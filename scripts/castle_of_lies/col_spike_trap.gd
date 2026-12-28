class_name ColSpikeTrap
extends Node2D

## Deterministic hidden medieval floor spike trap.
## Visually indistinguishable from ordinary stone before activation (no glow, no warning, no countdown).
## When stepped on or entered at trap height, spikes emerge suddenly and kill the player.
## Resets cleanly to HIDDEN on stage retry.

enum SpikeState {
	HIDDEN = 0,
	ACTIVE = 1,
}

const TEX_SPIKES_EMERGED: Texture2D = preload("res://assets/sprites/col_spikes_emerged.png")

@export var grid_coord: Vector2i = Vector2i.ZERO
@export var elevation_z: float = 0.0

var state: SpikeState = SpikeState.HIDDEN

var _base_screen_pos: Vector2 = Vector2.ZERO
var _spike_sprite: Sprite2D = null
var _emerge_progress: float = 0.0


func _ready() -> void:
	_ensure_visual()
	reset_trap()


func _ensure_visual() -> void:
	if _spike_sprite:
		return
	_spike_sprite = Sprite2D.new()
	_spike_sprite.name = "SpikeSprite"
	_spike_sprite.centered = false
	_spike_sprite.texture = TEX_SPIKES_EMERGED
	# Base diamond center is at (32, 34) in the 64x54 spike texture
	_spike_sprite.offset = Vector2(-32.0, -34.0)
	_spike_sprite.visible = false
	add_child(_spike_sprite)


func configure(coord: Vector2i, elev_z: float) -> void:
	grid_coord = coord
	elevation_z = elev_z
	_ensure_visual()
	reset_trap()


func reset_trap() -> void:
	state = SpikeState.HIDDEN
	_emerge_progress = 0.0
	var cx := float(grid_coord.x) + 0.5
	var cy := float(grid_coord.y) + 0.5
	_base_screen_pos = ColIsoUtils.iso_to_screen(cx, cy, elevation_z)
	position = _base_screen_pos
	z_index = ColIsoUtils.depth_sort_key(cx, cy, 4.0 + elevation_z * 0.02)
	if _spike_sprite:
		_spike_sprite.visible = false
		_spike_sprite.scale = Vector2(1.0, 0.2)


func is_active() -> bool:
	return state == SpikeState.ACTIVE


func is_player_in_trigger_zone(player_pos: Vector3) -> bool:
	var cx := float(grid_coord.x) + 0.5
	var cy := float(grid_coord.y) + 0.5
	if absf(player_pos.x - cx) > 0.42 or absf(player_pos.y - cy) > 0.42:
		return false
	return player_pos.z >= elevation_z - 8.0 and player_pos.z <= elevation_z + 20.0


func check_and_trigger(player: ColPlayer) -> bool:
	if not player or not player.is_alive:
		return false
	if not is_player_in_trigger_zone(player.world_pos):
		return false

	if state == SpikeState.HIDDEN:
		# Sudden emergence with zero pre-warning or countdown!
		state = SpikeState.ACTIVE
		_emerge_progress = 0.55
		z_index = ColIsoUtils.depth_sort_key(float(grid_coord.x) + 0.5, float(grid_coord.y) + 0.5, 14.0 + elevation_z * 0.02)
		if _spike_sprite:
			_spike_sprite.visible = true
			_spike_sprite.scale = Vector2(1.0, 0.55)
		if AudioManager:
			AudioManager.play_sfx("col_spikes")

	# Emerged spikes are immediately lethal at floor level (high jumps above +20px clear cleanly)
	if state == SpikeState.ACTIVE:
		player.die("spikes")
		return true
	return false


func _physics_process(delta: float) -> void:
	if state == SpikeState.ACTIVE and _emerge_progress < 1.0:
		# Snappy 0.05s emergence animation after instant trigger
		_emerge_progress = minf(1.0, _emerge_progress + delta * 14.0)
		if _spike_sprite:
			_spike_sprite.scale = Vector2(1.0, _emerge_progress)
