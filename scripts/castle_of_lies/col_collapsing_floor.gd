class_name ColCollapsingFloor
extends Node2D

## Deterministic ordinary-looking stone floor slab that collapses IMMEDIATELY when stepped on.
## Zero glowing outlines, zero warning animations, zero artificial countdowns before failing.
## Resets identically on every attempt/retry.

enum FloorState {
	INTACT = 0,
	COLLAPSED = 1,
}

const TEX_STONE_0: Texture2D = preload("res://assets/sprites/col_tile_stone_0.png")
const TEX_STONE_1: Texture2D = preload("res://assets/sprites/col_tile_stone_1.png")
const TEX_RAMPART: Texture2D = preload("res://assets/sprites/col_tile_rampart.png")

@export var grid_coord: Vector2i = Vector2i.ZERO
@export var elevation_z: float = 0.0
@export var stone_variant: int = 0
@export var use_rampart_look: bool = false

var state: FloorState = FloorState.INTACT
var fall_offset_z: float = 0.0
var _fall_speed: float = 0.0
var _base_screen_pos: Vector2 = Vector2.ZERO
var _sprite: Sprite2D = null


func _ready() -> void:
	_ensure_visual()
	reset_trap()


func _ensure_visual() -> void:
	if _sprite:
		return
	_sprite = Sprite2D.new()
	_sprite.name = "TileSprite"
	_sprite.centered = false
	# Diamond top center is (32, 16) in the 64x60 stone sprite
	_sprite.offset = Vector2(-32.0, -16.0)
	if use_rampart_look:
		_sprite.texture = TEX_RAMPART
	else:
		_sprite.texture = TEX_STONE_1 if (stone_variant % 2 == 1) else TEX_STONE_0
	add_child(_sprite)


func configure(coord: Vector2i, elev_z: float, variant: int = 0, rampart_style: bool = false) -> void:
	grid_coord = coord
	elevation_z = elev_z
	stone_variant = variant
	use_rampart_look = rampart_style
	_ensure_visual()
	if use_rampart_look:
		_sprite.texture = TEX_RAMPART
	else:
		_sprite.texture = TEX_STONE_1 if (stone_variant % 2 == 1) else TEX_STONE_0
	reset_trap()


func reset_trap() -> void:
	state = FloorState.INTACT
	fall_offset_z = 0.0
	_fall_speed = 0.0
	var tile_center_x := float(grid_coord.x) + 0.5
	var tile_center_y := float(grid_coord.y) + 0.5
	_base_screen_pos = ColIsoUtils.iso_to_screen(tile_center_x, tile_center_y, elevation_z)
	position = _base_screen_pos
	z_index = ColIsoUtils.depth_sort_key(tile_center_x, tile_center_y, -1.0 + elevation_z * 0.02)
	visible = true
	if _sprite:
		_sprite.modulate = Color.WHITE
		_sprite.rotation = 0.0


func is_intact() -> bool:
	return state == FloorState.INTACT


func is_point_inside(wx: float, wy: float, margin: float = 0.44) -> bool:
	var cx := float(grid_coord.x) + 0.5
	var cy := float(grid_coord.y) + 0.5
	return absf(wx - cx) <= margin and absf(wy - cy) <= margin


func try_trigger_on_step(player_pos: Vector3, player_grounded: bool) -> bool:
	if state != FloorState.INTACT or not player_grounded:
		return false
	if absf(player_pos.z - elevation_z) > 4.0:
		return false
	if not is_point_inside(player_pos.x, player_pos.y, 0.42):
		return false

	# Immediate collapse — NO warning animation, NO countdown timer!
	state = FloorState.COLLAPSED
	_fall_speed = 90.0
	_spawn_collapse_dust()
	if AudioManager:
		AudioManager.play_sfx("col_stone_collapse")
	return true


func _physics_process(delta: float) -> void:
	if state != FloorState.COLLAPSED:
		return
	if not visible:
		return
	_fall_speed += 680.0 * delta
	fall_offset_z += _fall_speed * delta
	position = _base_screen_pos + Vector2(0.0, fall_offset_z)
	if _sprite:
		_sprite.modulate.a = clampf(1.0 - (fall_offset_z / 110.0), 0.0, 1.0)
	if fall_offset_z >= 115.0:
		visible = false


func _spawn_collapse_dust() -> void:
	var host := get_parent()
	if not host:
		return
	for i in range(4):
		var crumb := Polygon2D.new()
		crumb.add_to_group("col_vfx")
		crumb.z_index = z_index + 2
		crumb.position = _base_screen_pos + Vector2(randf_range(-12.0, 12.0), randf_range(-4.0, 6.0))
		crumb.color = Color(0.28, 0.30, 0.38, 0.85)
		crumb.polygon = PackedVector2Array([Vector2(-4, -3), Vector2(4, -3), Vector2(3, 4), Vector2(-3, 4)])
		host.add_child(crumb)
		var tw := crumb.create_tween()
		tw.set_parallel(true)
		tw.tween_property(crumb, "position", crumb.position + Vector2(randf_range(-14.0, 14.0), 26.0), 0.32)
		tw.tween_property(crumb, "modulate:a", 0.0, 0.32)
		tw.chain().tween_callback(crumb.queue_free)
