extends Node2D
class_name BulletBetrayalArtilleryCannon
## Armored cliffside battery turret firing slow, clearly telegraphed horizontal shells
## across exposed Stage 12 corridors on a ~3.4s deterministic cycle.

signal charging_started
signal shell_fired(shell: Node2D)

enum State {
	IDLE,
	CHARGING,
}

const SHELL_SCENE: PackedScene = preload("res://scenes/bullet_betrayal/bb_artillery_shell.tscn")

@export var fire_direction: int = -1 # -1 = Left, 1 = Right
@export var cycle_duration: float = 3.4
@export var phase_offset: float = 0.0
@export var charge_duration: float = 0.95
@export var shell_speed: float = 195.0
@export var max_shell_distance: float = 480.0
@export var active: bool = true

var state: State = State.IDLE
var _elapsed: float = 0.0
var _pulse_time: float = 0.0

@onready var body_sprite: Sprite2D = $BodySprite
@onready var muzzle_pos: Marker2D = $MuzzlePos
@onready var charge_glow: Sprite2D = $ChargeGlow
@onready var trajectory_line: Line2D = $TrajectoryLine

func _ready() -> void:
	add_to_group("artillery_cannons")
	_elapsed = fmod(maxf(0.0, phase_offset), maxf(0.6, cycle_duration))
	_update_facing()
	_sync_state(0.0)

func _update_facing() -> void:
	var dir := -1 if fire_direction < 0 else 1
	if body_sprite:
		# Base cannon sprite points left
		body_sprite.flip_h = (dir > 0)
	if muzzle_pos:
		muzzle_pos.position = Vector2(24.0 * dir, -18.0)
	if charge_glow:
		charge_glow.position = Vector2(24.0 * dir, -18.0)
	if trajectory_line:
		trajectory_line.position = Vector2(24.0 * dir, -18.0)
		var line_dist := _compute_effective_preview_range(dir)
		trajectory_line.points = PackedVector2Array([Vector2.ZERO, Vector2(line_dist * dir, 0.0)])

func _compute_effective_preview_range(dir: int) -> float:
	var range_px := maxf(32.0, max_shell_distance)
	if not get_world_2d():
		return range_px
	var space := get_world_2d().direct_space_state
	if not space or not muzzle_pos:
		return range_px
	var start := muzzle_pos.global_position
	var end := start + Vector2(dir * range_px, 0.0)
	var query := PhysicsRayQueryParameters2D.create(start, end, 2)
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		return maxf(16.0, start.distance_to(hit.get("position", end)))
	return range_px

func reset() -> void:
	_elapsed = fmod(maxf(0.0, phase_offset), maxf(0.6, cycle_duration))
	_pulse_time = 0.0
	_sync_state(0.0)

func _physics_process(delta: float) -> void:
	if not active:
		return
	var total := maxf(0.6, cycle_duration)
	var prev_elapsed := _elapsed
	_elapsed += delta
	if _elapsed >= total:
		_elapsed = fmod(_elapsed, total)
		if prev_elapsed < total:
			_fire_shell()
	_sync_state(delta)

func _sync_state(delta: float) -> void:
	var total := maxf(0.6, cycle_duration)
	var chg_t := clampf(charge_duration, 0.25, total - 0.35)
	var safe_t := maxf(0.25, total - chg_t)

	var prev_state := state
	if _elapsed >= safe_t:
		state = State.CHARGING
	else:
		state = State.IDLE

	if state == State.CHARGING and prev_state != State.CHARGING:
		charging_started.emit()

	_pulse_time += delta * (18.0 if state == State.CHARGING else 4.0)
	var pulse := 0.5 + 0.5 * sin(_pulse_time)

	if state == State.CHARGING:
		var chg_prog := clampf((_elapsed - safe_t) / maxf(0.01, chg_t), 0.0, 1.0)
		if charge_glow:
			charge_glow.visible = true
			var s := lerpf(0.6, 1.25, chg_prog) + 0.15 * pulse
			charge_glow.scale = Vector2(s, s)
			charge_glow.modulate = Color(1.0, lerpf(0.7, 0.24, chg_prog), 0.16, 0.65 + 0.3 * pulse)
		if trajectory_line:
			trajectory_line.visible = true
			trajectory_line.default_color = Color(1.0, lerpf(0.62, 0.24, chg_prog), 0.18, lerpf(0.28, 0.72, chg_prog) + 0.16 * pulse)
		if body_sprite:
			body_sprite.modulate = Color(1.0 + 0.18 * pulse, 0.96, 0.94, 1.0)
	else:
		if charge_glow:
			charge_glow.visible = false
		if trajectory_line:
			trajectory_line.visible = false
		if body_sprite:
			body_sprite.modulate = Color.WHITE

func _fire_shell() -> void:
	var dir := -1 if fire_direction < 0 else 1
	var shell := SHELL_SCENE.instantiate() as BulletBetrayalArtilleryShell
	if not shell:
		return
	var parent_node := get_parent() if get_parent() else self
	parent_node.add_child(shell)
	var start_pos := muzzle_pos.global_position if muzzle_pos else global_position + Vector2(24.0 * dir, -18.0)
	shell.setup(Vector2(dir, 0.0), start_pos, shell_speed, max_shell_distance)
	if AudioManager:
		AudioManager.play_sfx("explosion")
	shell_fired.emit(shell)
