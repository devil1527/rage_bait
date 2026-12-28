class_name ColLevelBase
extends Node2D

## Base controller for Castle of Lies isometric levels.
## Manages deterministic floor/wall/pillar grids, stacked masonry depth sorting,
## immediate collapsing floors, sudden hidden spike traps, atmospheric fog/torch lighting,
## death & instant full retry, and SaveManager isolated col_* completion.

const MENU_SCENE: String = "res://scenes/castle_of_lies/col_menu.tscn"
const ARCADE_SCENE: String = "res://scenes/ui/main_menu.tscn"

const TEX_STONE_0: Texture2D = preload("res://assets/sprites/col_tile_stone_0.png")
const TEX_STONE_1: Texture2D = preload("res://assets/sprites/col_tile_stone_1.png")
const TEX_RAMPART: Texture2D = preload("res://assets/sprites/col_tile_rampart.png")
const TEX_SANCTUM: Texture2D = preload("res://assets/sprites/col_tile_sanctum.png")
const TEX_WALL: Texture2D = preload("res://assets/sprites/col_wall_block.png")
const TEX_PILLAR: Texture2D = preload("res://assets/sprites/col_pillar.png")
const TEX_TORCH: Texture2D = preload("res://assets/sprites/col_torch_sconce.png")
const TEX_BANNER: Texture2D = preload("res://assets/sprites/col_banner_tattered.png")

const STAGE_SFX_PALETTE: Array[String] = [
	"click", "jump", "col_double_jump", "land",
	"col_stone_collapse", "col_spikes", "col_shield",
	"death", "complete", "warning",
]

const FLOOR_SUPPORT_HALF_EXTENT: float = 0.14

@export var stage_id: int = 1
@export var stage_title: String = "W1-1: FORGOTTEN ENTRANCE"
@export var spawn_world_pos: Vector3 = Vector3(2.5, 16.5, 0.0)
@export var exit_world_pos: Vector3 = Vector3(3.5, 1.55, 66.0)
@export var exit_trigger_radius: float = 0.68

var attempts_count: int = 1
var level_completed: bool = false
var _death_seq_token: int = 0
var _ambient_time: float = 0.0

# Deterministic spatial lookups keyed by Vector2i(ix, iy)
var _solid_floors: Dictionary = {}       # Vector2i -> float (elevation z)
var _solid_walls: Dictionary = {}        # Vector2i -> float (top blocker z)
var _collapsing_floors: Dictionary = {}  # Vector2i -> ColCollapsingFloor
var _spike_traps: Array[ColSpikeTrap] = []
var _torch_glows: Array[Polygon2D] = []
var _mist_wisps: Array[Dictionary] = []

@onready var world_iso: Node2D = $WorldIso
@onready var floor_layer: Node2D = $WorldIso/FloorLayer
@onready var props_layer: Node2D = $WorldIso/PropsLayer
@onready var traps_layer: Node2D = $WorldIso/TrapsLayer
@onready var fog_layer: Node2D = $WorldIso/FogLayer
@onready var player: ColPlayer = $WorldIso/ColPlayer
@onready var hud: ColHUD = $ColHUD


func _ready() -> void:
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.set_stage_sfx_allowlist(PackedStringArray(STAGE_SFX_PALETTE), get_instance_id())
	if GameManager:
		GameManager.start_new_run()
		GameManager.is_gameplay_active = true

	_build_castle_layout()
	_configure_player_and_hud()


func _exit_tree() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())
	if get_tree():
		get_tree().paused = false


func _build_castle_layout() -> void:
	## Override in subclasses to register deterministic floors, walls, traps & castle props.
	pass


func _configure_player_and_hud() -> void:
	if player:
		player.level_ref = self
		player.reset_for_spawn(spawn_world_pos)
		if not player.player_died.is_connected(_on_player_died):
			player.player_died.connect(_on_player_died)
		if player.camera_node:
			player.camera_node.reset_smoothing()

	if hud:
		hud.current_stage_id = stage_id
		hud.set_stage_title(stage_title)
		hud.set_attempts_count(attempts_count)
		hud.set_stage_cleared(false)
		hud.hide_all_overlays()
		hud.connect_player(player)
		if not hud.full_retry_requested.is_connected(full_retry_level):
			hud.full_retry_requested.connect(full_retry_level)
		if not hud.menu_requested.is_connected(return_to_menu):
			hud.menu_requested.connect(return_to_menu)
		if not hud.arcade_requested.is_connected(return_to_arcade):
			hud.arcade_requested.connect(return_to_arcade)


func add_solid_floor_tile(coord: Vector2i, elev_z: float = 0.0, tex_kind: String = "stone") -> void:
	_solid_floors[coord] = elev_z
	# If elevated, build stacked stone substructure down to z=0 with 4px overlap (20px steps for 24px skirt)
	if elev_z > 6.0:
		var under_z := elev_z - 20.0
		while under_z >= 0.0:
			_spawn_floor_sprite(coord, under_z, "rampart" if elev_z >= 40.0 else "stone", -4.0)
			under_z -= 20.0
		if under_z > -20.0 and under_z < 0.0:
			_spawn_floor_sprite(coord, 0.0, "stone", -5.0)
	_spawn_floor_sprite(coord, elev_z, tex_kind, -1.0)


func _spawn_floor_sprite(coord: Vector2i, z_val: float, tex_kind: String, sort_bias: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.centered = false
	sp.offset = Vector2(-32.0, -16.0)
	if tex_kind == "rampart":
		sp.texture = TEX_RAMPART
	elif tex_kind == "sanctum":
		sp.texture = TEX_SANCTUM
	else:
		sp.texture = TEX_STONE_1 if ((coord.x * 7 + coord.y * 13) % 2 == 1) else TEX_STONE_0

	var cx := float(coord.x) + 0.5
	var cy := float(coord.y) + 0.5
	sp.position = ColIsoUtils.iso_to_screen(cx, cy, z_val)
	sp.z_index = ColIsoUtils.depth_sort_key(cx, cy, sort_bias + z_val * 0.02)
	if floor_layer:
		floor_layer.add_child(sp)
	return sp


func add_wall_column(coord: Vector2i, base_z: float = 0.0, tiers: int = 1, is_colliding: bool = true) -> void:
	if is_colliding:
		_solid_walls[coord] = base_z + float(tiers) * 72.0
	var cx := float(coord.x) + 0.5
	var cy := float(coord.y) + 0.5
	for t in range(tiers):
		var wall := Sprite2D.new()
		wall.centered = false
		wall.offset = Vector2(-32.0, -16.0)
		wall.texture = TEX_WALL
		var tier_z := base_z + float(t) * 68.0
		wall.position = ColIsoUtils.iso_to_screen(cx, cy, tier_z)
		wall.z_index = ColIsoUtils.depth_sort_key(cx, cy, 4.0 + tier_z * 0.02)
		if props_layer:
			props_layer.add_child(wall)


func add_pillar_prop(coord: Vector2i, elev_z: float = 0.0, block_movement: bool = true) -> void:
	if block_movement:
		_solid_walls[coord] = elev_z + 90.0
	var cx := float(coord.x) + 0.5
	var cy := float(coord.y) + 0.5
	var pil := Sprite2D.new()
	pil.centered = false
	pil.offset = Vector2(-28.0, -98.0)
	pil.texture = TEX_PILLAR
	pil.position = ColIsoUtils.iso_to_screen(cx, cy, elev_z)
	pil.z_index = ColIsoUtils.depth_sort_key(cx, cy, 6.0 + elev_z * 0.02)
	if props_layer:
		props_layer.add_child(pil)


func add_torch_sconce(wx: float, wy: float, wz: float, sort_bias: float = 8.0) -> void:
	var screen_p := ColIsoUtils.iso_to_screen(wx, wy, wz)
	var sp := Sprite2D.new()
	sp.centered = false
	sp.offset = Vector2(-12.0, -34.0)
	sp.texture = TEX_TORCH
	sp.position = screen_p
	sp.z_index = ColIsoUtils.depth_sort_key(wx, wy, sort_bias + wz * 0.02)
	if props_layer:
		props_layer.add_child(sp)

	var glow := Polygon2D.new()
	glow.position = screen_p + Vector2(0.0, -24.0)
	glow.z_index = sp.z_index - 1
	glow.color = Color(0.98, 0.58, 0.22, 0.09)
	var pts := PackedVector2Array()
	for i in range(16):
		var a := TAU * float(i) / 16.0
		pts.append(Vector2(cos(a) * 34.0, sin(a) * 26.0))
	glow.polygon = pts
	if props_layer:
		props_layer.add_child(glow)
	_torch_glows.append(glow)


func add_banner_prop(wx: float, wy: float, wz: float, sort_bias: float = 7.0) -> void:
	var sp := Sprite2D.new()
	sp.centered = false
	sp.offset = Vector2(-16.0, -60.0)
	sp.texture = TEX_BANNER
	sp.position = ColIsoUtils.iso_to_screen(wx, wy, wz)
	sp.z_index = ColIsoUtils.depth_sort_key(wx, wy, sort_bias + wz * 0.02)
	if props_layer:
		props_layer.add_child(sp)


func add_collapsing_floor(coord: Vector2i, elev_z: float = 0.0, rampart_style: bool = false) -> ColCollapsingFloor:
	var slab := ColCollapsingFloor.new()
	if traps_layer:
		traps_layer.add_child(slab)
	slab.configure(coord, elev_z, (coord.x * 5 + coord.y * 11) % 2, rampart_style)
	_collapsing_floors[coord] = slab
	return slab


func add_hidden_spike_trap(coord: Vector2i, elev_z: float = 0.0, rampart_style: bool = false) -> ColSpikeTrap:
	# Base floor underneath hidden spike pad looks 100% ordinary!
	add_solid_floor_tile(coord, elev_z, "rampart" if rampart_style else "stone")
	var trap := ColSpikeTrap.new()
	if traps_layer:
		traps_layer.add_child(trap)
	trap.configure(coord, elev_z)
	_spike_traps.append(trap)
	return trap


func spawn_ambient_mist_field(center_tiles: Array[Vector2]) -> void:
	if not fog_layer:
		return
	for idx in range(center_tiles.size()):
		var pt := center_tiles[idx]
		var wisp := Polygon2D.new()
		wisp.position = ColIsoUtils.iso_to_screen(pt.x, pt.y, -12.0)
		wisp.z_index = 260 + idx
		wisp.color = Color(0.18, 0.20, 0.32, 0.14)
		wisp.polygon = PackedVector2Array([
			Vector2(-78, 0), Vector2(-46, -18), Vector2(46, -18),
			Vector2(78, 0), Vector2(46, 18), Vector2(-46, 18),
		])
		fog_layer.add_child(wisp)
		_mist_wisps.append({"node": wisp, "base": wisp.position, "phase": float(idx) * 1.15})


func is_footprint_walkable_at(wx: float, wy: float, wz: float, half_ext: float) -> bool:
	var pts := [
		Vector2(wx - half_ext, wy - half_ext),
		Vector2(wx + half_ext, wy - half_ext),
		Vector2(wx - half_ext, wy + half_ext),
		Vector2(wx + half_ext, wy + half_ext),
	]
	for p in pts:
		var cell := Vector2i(int(floor(p.x)), int(floor(p.y)))
		if _solid_walls.has(cell):
			var wall_top: float = _solid_walls[cell]
			if wz < wall_top - 2.0:
				return false
		# Prevent walking horizontally into the side wall of an elevated stone terrace
		if _solid_floors.has(cell):
			var floor_elev: float = _solid_floors[cell]
			if floor_elev > wz + ColIsoUtils.MAX_STEP_CLIMB:
				return false
		elif _collapsing_floors.has(cell):
			var slab: ColCollapsingFloor = _collapsing_floors[cell]
			if slab.is_intact() and slab.elevation_z > wz + ColIsoUtils.MAX_STEP_CLIMB:
				return false
	return true


func get_supporting_floor_z_at(wx: float, wy: float, cur_z: float, _half_ext: float) -> float:
	var s := FLOOR_SUPPORT_HALF_EXTENT
	var pts := [
		Vector2(wx, wy),
		Vector2(wx - s, wy - s),
		Vector2(wx + s, wy - s),
		Vector2(wx - s, wy + s),
		Vector2(wx + s, wy + s),
	]
	var best_z := ColIsoUtils.VOID_ELEVATION
	for p in pts:
		var cell := Vector2i(int(floor(p.x)), int(floor(p.y)))
		var cand := ColIsoUtils.VOID_ELEVATION
		if _solid_floors.has(cell):
			cand = float(_solid_floors[cell])
		elif _collapsing_floors.has(cell):
			var slab: ColCollapsingFloor = _collapsing_floors[cell]
			if slab.is_intact():
				cand = slab.elevation_z
		if cand > ColIsoUtils.VOID_ELEVATION and cand <= cur_z + ColIsoUtils.MAX_STEP_CLIMB:
			if cand > best_z:
				best_z = cand
	return best_z


func _physics_process(delta: float) -> void:
	_ambient_time += delta
	_animate_atmosphere()

	if level_completed or not player or not player.is_alive:
		return

	# Check collapsing slabs underfoot (triggers immediately with zero warning)
	var player_cell := Vector2i(int(floor(player.world_pos.x)), int(floor(player.world_pos.y)))
	if _collapsing_floors.has(player_cell):
		var slab: ColCollapsingFloor = _collapsing_floors[player_cell]
		slab.try_trigger_on_step(player.world_pos, player.is_grounded)

	# Check hidden spike traps (emerge suddenly when stepped on)
	for trap in _spike_traps:
		if not player.is_alive:
			return
		trap.check_and_trigger(player)

	if player.is_alive and _is_at_exit_portal(player.world_pos):
		_on_exit_reached()


func _animate_atmosphere() -> void:
	for i in range(_torch_glows.size()):
		var g := _torch_glows[i]
		if is_instance_valid(g):
			g.color.a = 0.075 + 0.03 * sin(_ambient_time * 7.5 + float(i) * 1.9)
	for entry in _mist_wisps:
		var n := entry["node"] as Polygon2D
		var base: Vector2 = entry["base"]
		var ph: float = entry["phase"]
		if is_instance_valid(n):
			n.position = base + Vector2(sin(_ambient_time * 0.65 + ph) * 14.0, cos(_ambient_time * 0.45 + ph) * 4.0)


func _is_at_exit_portal(pos: Vector3) -> bool:
	var dx := absf(pos.x - exit_world_pos.x)
	var dy := absf(pos.y - exit_world_pos.y)
	var dz := absf(pos.z - exit_world_pos.z)
	return dx <= exit_trigger_radius and dy <= exit_trigger_radius and dz <= 22.0


func _on_player_died(cause: String) -> void:
	_death_seq_token += 1
	var token := _death_seq_token
	if hud:
		hud.reset_touch_controls()
	var tree := get_tree()
	if tree:
		await tree.create_timer(0.45).timeout
	if not is_inside_tree() or token != _death_seq_token:
		return
	if level_completed or not player or player.is_alive:
		return
	if hud:
		hud.show_death_overlay(cause)


func calculate_earned_stars() -> int:
	if attempts_count <= 1:
		return 3
	if attempts_count <= 4:
		return 2
	return 1


func _on_exit_reached() -> void:
	if level_completed:
		return
	level_completed = true
	if GameManager:
		GameManager.is_gameplay_active = false
	if player:
		player.input_disabled = true
		player.world_vel = Vector3.ZERO
	var earned := calculate_earned_stars()
	if SaveManager:
		SaveManager.complete_col_level(stage_id, earned)
	if AudioManager:
		AudioManager.play_sfx("complete")
	if hud:
		hud.show_victory_overlay(earned, attempts_count)


func full_retry_level() -> void:
	_death_seq_token += 1
	level_completed = false
	attempts_count += 1
	if GameManager:
		GameManager.start_new_run()
		GameManager.is_gameplay_active = true

	var tree := get_tree()
	if tree:
		for fx in tree.get_nodes_in_group("col_vfx"):
			if is_instance_valid(fx):
				fx.queue_free()

	for slab in _collapsing_floors.values():
		if is_instance_valid(slab):
			slab.reset_trap()

	for trap in _spike_traps:
		if is_instance_valid(trap):
			trap.reset_trap()

	if player:
		player.reset_for_spawn(spawn_world_pos)
		if player.camera_node:
			player.camera_node.reset_smoothing()

	if hud:
		hud.hide_all_overlays()
		hud.set_stage_cleared(false)
		hud.set_attempts_count(attempts_count)
		hud.reset_touch_controls()


func return_to_menu() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	get_tree().paused = false
	if get_tree().current_scene and ("TestRunner" in get_tree().current_scene.name):
		return
	get_tree().change_scene_to_file(MENU_SCENE)


func return_to_arcade() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	get_tree().paused = false
	if get_tree().current_scene and ("TestRunner" in get_tree().current_scene.name):
		return
	get_tree().change_scene_to_file(ARCADE_SCENE)
