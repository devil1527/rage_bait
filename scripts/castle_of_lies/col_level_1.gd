class_name ColLevel1
extends ColLevelBase

## World 1: Castle of Shadows — Stage 1: FORGOTTEN ENTRANCE.
## Medieval fortress gatehouse interior with continuous stone walls, pillars, sconces,
## ordinary-looking collapsing stone slabs, sudden concealed spikes, a mandatory double-jump
## ruined bastion breach (z=24 -> z=66 over a 2-tile abyss), and the Sanctum Exit Gate.

const TEX_GATEHOUSE: Texture2D = preload("res://assets/sprites/col_gatehouse_arch.png")
const TEX_EXIT_GATE: Texture2D = preload("res://assets/sprites/col_sanctum_exit_gate.png")

var trap_collapse_threshold: ColCollapsingFloor = null
var trap_collapse_right_nave: ColCollapsingFloor = null
var trap_collapse_rampart: ColCollapsingFloor = null
var trap_spike_left_nave: ColSpikeTrap = null
var trap_spike_right_lane: ColSpikeTrap = null
var trap_spike_sanctum: ColSpikeTrap = null


func _build_castle_layout() -> void:
	stage_id = 1
	stage_title = "W1-1: FORGOTTEN ENTRANCE"
	spawn_world_pos = Vector3(2.5, 16.4, 0.0)
	exit_world_pos = Vector3(3.5, 1.55, ColIsoUtils.BASTION_Z)
	exit_trigger_radius = 0.68

	_build_outer_fortress_walls()
	_build_entrance_vestibule()
	_build_pillar_colonnade()
	_build_rampart_and_bastion()
	_build_architectural_props()
	spawn_ambient_mist_field([
		Vector2(2.5, 15.5),
		Vector2(3.5, 10.5),
		Vector2(3.5, 5.8),
		Vector2(3.5, 2.2),
	])


func _build_outer_fortress_walls() -> void:
	# Continuous rear-left stone bastion wall (ix = 0, iy = 0..17) & north keep wall (iy = 0, ix = 1..5)
	for iy in range(0, 18):
		var wall_z := ColIsoUtils.BASTION_Z if iy <= 4 else (ColIsoUtils.RAMPART_Z if iy == 7 else 0.0)
		add_wall_column(Vector2i(0, iy), wall_z, 1, true)
	for ix in range(1, 6):
		var wall_z := ColIsoUtils.BASTION_Z if ix <= 5 else 0.0
		add_wall_column(Vector2i(ix, 0), wall_z, 1, true)
	# Invisible southern entrance boundary wall behind Spawn & outer courtyard rail (ix = 6) keep player inside hall
	for ix_s in range(0, 7):
		_solid_walls[Vector2i(ix_s, 18)] = 120.0
	for iy_e in range(1, 18):
		_solid_walls[Vector2i(6, iy_e)] = 120.0


func _build_entrance_vestibule() -> void:
	# Wide Entrance Gatehouse Courtyard (ix = 1..5, iy = 14..17, z = 0)
	for iy in range(14, 18):
		for ix in range(1, 6):
			add_solid_floor_tile(Vector2i(ix, iy), ColIsoUtils.FLOOR_Z, "stone")

	# Narrowed Gatehouse Portal Stonework (iy = 12..13): tall wall left (ix=1), low parapet curb right (ix=5) for clear sightlines
	for iy_n in [12, 13]:
		add_wall_column(Vector2i(1, iy_n), ColIsoUtils.FLOOR_Z, 1, true)
		_solid_walls[Vector2i(5, iy_n)] = 90.0
		add_solid_floor_tile(Vector2i(5, iy_n), ColIsoUtils.FLOOR_Z + 12.0, "rampart")
		add_solid_floor_tile(Vector2i(2, iy_n), ColIsoUtils.FLOOR_Z, "stone")
		add_solid_floor_tile(Vector2i(4, iy_n), ColIsoUtils.FLOOR_Z, "stone")

	add_solid_floor_tile(Vector2i(3, 12), ColIsoUtils.FLOOR_Z, "stone")
	# Trap 1: Center stone of Gatehouse Portal (3, 13) looks ordinary & collapses immediately
	trap_collapse_threshold = add_collapsing_floor(Vector2i(3, 13), ColIsoUtils.FLOOR_Z, false)


func _build_pillar_colonnade() -> void:
	# Main Inner Colonnade (ix = 1..5, iy = 8..11, z = 0)
	for iy in range(8, 12):
		for ix in range(1, 6):
			# Skip Trap 3 slot so collapsing floor provides the visual & support
			if ix == 4 and iy == 10:
				continue
			# Trap 2: Concealed sudden spikes at Left Nave (2, 10)
			if ix == 2 and iy == 10:
				trap_spike_left_nave = add_hidden_spike_trap(Vector2i(2, 10), ColIsoUtils.FLOOR_Z, false)
				continue
			# Trap 4: Concealed sudden spikes at North-East Nave (4, 9)
			if ix == 4 and iy == 9:
				trap_spike_right_lane = add_hidden_spike_trap(Vector2i(4, 9), ColIsoUtils.FLOOR_Z, false)
				continue
			add_solid_floor_tile(Vector2i(ix, iy), ColIsoUtils.FLOOR_Z, "stone")

	# Trap 3: Ordinary-looking collapsing stone at Right Nave (4, 10)
	trap_collapse_right_nave = add_collapsing_floor(Vector2i(4, 10), ColIsoUtils.FLOOR_Z, false)

	# Heavy central nave columns dividing Left & Right corridors
	add_pillar_prop(Vector2i(3, 10), ColIsoUtils.FLOOR_Z, true)
	add_pillar_prop(Vector2i(3, 9), ColIsoUtils.FLOOR_Z, true)


func _build_rampart_and_bastion() -> void:
	# Outer colonnade side pier (left tall wall ix=1; right low stone parapet ix=5 so view stays unobstructed)
	add_wall_column(Vector2i(1, 7), ColIsoUtils.FLOOR_Z, 1, true)
	_solid_walls[Vector2i(5, 7)] = 110.0
	add_solid_floor_tile(Vector2i(5, 7), ColIsoUtils.RAMPART_Z + 12.0, "rampart")

	# Raised Stone Rampart Step (iy = 7, ix = 2..4, z = 24.0): reachable via Single Jump
	add_solid_floor_tile(Vector2i(2, 7), ColIsoUtils.RAMPART_Z, "rampart")
	add_solid_floor_tile(Vector2i(4, 7), ColIsoUtils.RAMPART_Z, "rampart")
	# Trap 5: Center landing stone (3, 7) on Rampart collapses immediately underfoot
	trap_collapse_rampart = add_collapsing_floor(Vector2i(3, 7), ColIsoUtils.RAMPART_Z, true)

	# Rows iy = 5..6 are the open Broken Bridge Abyss (+42px elevation to z = 66) requiring Double Jump!
	# Frame Left Wall alongside the Abyss so the chasm stays grounded inside real fortress stone
	for iy_gap in [5, 6]:
		add_wall_column(Vector2i(1, iy_gap), ColIsoUtils.FLOOR_Z, 1, true)
		_solid_walls[Vector2i(5, iy_gap)] = 120.0

	# Upper Bastion & Sanctum Hall (iy = 1..4, ix = 2..4, z = 66.0)
	for iy_top in range(1, 5):
		add_wall_column(Vector2i(1, iy_top), ColIsoUtils.BASTION_Z, 1, true)
		_solid_walls[Vector2i(5, iy_top)] = ColIsoUtils.BASTION_Z + 40.0
		add_solid_floor_tile(Vector2i(5, iy_top), ColIsoUtils.BASTION_Z + 8.0, "rampart")
		for ix_top in range(2, 5):
			# Trap 6: Final hidden spike trap on centerline tile (3, 3) guarding the Sanctum Exit!
			if ix_top == 3 and iy_top == 3:
				trap_spike_sanctum = add_hidden_spike_trap(Vector2i(3, 3), ColIsoUtils.BASTION_Z, true)
				continue
			var tile_style := "sanctum" if iy_top <= 2 else "rampart"
			add_solid_floor_tile(Vector2i(ix_top, iy_top), ColIsoUtils.BASTION_Z, tile_style)


func _build_architectural_props() -> void:
	# Entrance Gatehouse Arch framing where the Shadow enters at left-wall vestibule (0.9, 16.4)
	var gate_in := Sprite2D.new()
	gate_in.name = "EntranceGatehouse"
	gate_in.centered = false
	gate_in.offset = Vector2(-72.0, -140.0)
	gate_in.texture = TEX_GATEHOUSE
	gate_in.position = ColIsoUtils.iso_to_screen(1.02, 16.45, ColIsoUtils.FLOOR_Z)
	gate_in.z_index = ColIsoUtils.depth_sort_key(1.02, 16.45, 8.0)
	if props_layer:
		props_layer.add_child(gate_in)

	# Flanking Vestibule Pillars
	add_pillar_prop(Vector2i(1, 14), ColIsoUtils.FLOOR_Z, false)
	add_pillar_prop(Vector2i(5, 14), ColIsoUtils.FLOOR_Z, false)

	# Wall Torch Sconces & Tattered Castle Banners along West Wall
	for torch_y in [15.4, 11.4, 8.6]:
		add_torch_sconce(1.04, torch_y, ColIsoUtils.FLOOR_Z + 12.0, 9.0)
	add_torch_sconce(1.12, 3.6, ColIsoUtils.BASTION_Z + 12.0, 9.0)
	add_torch_sconce(2.4, 1.05, ColIsoUtils.BASTION_Z + 14.0, 9.0)
	add_torch_sconce(4.6, 1.05, ColIsoUtils.BASTION_Z + 14.0, 9.0)

	add_banner_prop(1.05, 10.0, ColIsoUtils.FLOOR_Z + 18.0, 7.0)
	add_banner_prop(1.05, 2.2, ColIsoUtils.BASTION_Z + 18.0, 7.0)

	# Grand Illuminated Sanctum Exit Gate cleanly anchored on northern threshold (3.5, 1.15, z=66)
	var gate_out := Sprite2D.new()
	gate_out.name = "SanctumExitGate"
	gate_out.centered = false
	gate_out.offset = Vector2(-68.0, -140.0)
	gate_out.texture = TEX_EXIT_GATE
	gate_out.position = ColIsoUtils.iso_to_screen(3.5, 1.12, ColIsoUtils.BASTION_Z)
	gate_out.z_index = ColIsoUtils.depth_sort_key(3.5, 1.12, 10.0 + ColIsoUtils.BASTION_Z * 0.02)
	if props_layer:
		props_layer.add_child(gate_out)
