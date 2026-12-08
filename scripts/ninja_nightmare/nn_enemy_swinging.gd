class_name NinjaEnemySwinging
extends NinjaEnemyBase

## Swinging Ninja enemy archetype for Ninja Nightmare Stage 5 (Shadow Gauntlet).
## Hangs by a taut rope from an overhead anchor bracket and swings smoothly through
## a controlled pendulum arc without teleporting or detaching. Enters the player's
## jump Shuriken altitude across the lower swing arc, telegraphs shuriken throws
## cleanly, and is defeated in 1 airborne Shuriken hit.

@export var rope_length: float = 86.0
@export var max_swing_angle_deg: float = 42.0
@export var swing_frequency: float = 1.85
@export var initial_phase_rad: float = 0.0
@export var attack_speed_scale: float = 0.45

var _anchor_world_pos: Vector2 = Vector2.ZERO
var _swing_time: float = 0.0
var _current_angle_rad: float = 0.0
var _encounter_min_x: float = 24.0
var _encounter_max_x: float = 5620.0
var _encounter_min_y: float = -180.0
var _encounter_max_y: float = 520.0

var _tex_idle: Texture2D
var _tex_swing: Texture2D
var _tex_windup: Texture2D

@onready var rope_line: Line2D = get_node_or_null("RopeLine")
@onready var anchor_sprite: Sprite2D = get_node_or_null("AnchorSprite")


func _ready() -> void:
	gravity = 0.0
	jump_enabled = false
	throw_enabled = true
	allow_airborne_throw = true
	allow_diagonal_aim = true
	if max_diagonal_deg == 34.0:
		max_diagonal_deg = 44.0
	if detection_range == 360.0:
		detection_range = 390.0
	if vertical_aggro_tolerance == 145.0:
		vertical_aggro_tolerance = 240.0
	if not use_custom_combat_stats:
		throw_cooldown = 2.05
		throw_windup_duration = 0.48
		shuriken_speed = 236.0

	collision_mask = 0
	floor_snap_length = 0.0
	super._ready()

	_anchor_world_pos = _spawn_pos - Vector2(0.0, rope_length)
	_tex_idle = load("res://assets/sprites/nn_enemy_swinging_idle.png")
	_tex_swing = load("res://assets/sprites/nn_enemy_swinging_swing.png")
	_tex_windup = load("res://assets/sprites/nn_enemy_swinging_windup.png")

	_compute_swing_bounds()
	_reset_swing_cycle()


func _compute_swing_bounds() -> void:
	var max_rad := deg_to_rad(clampf(absf(max_swing_angle_deg), 8.0, 68.0))
	var half_w := sin(max_rad) * rope_length
	var min_dy := cos(max_rad) * rope_length
	_encounter_min_x = _anchor_world_pos.x - half_w
	_encounter_max_x = _anchor_world_pos.x + half_w
	_encounter_min_y = _anchor_world_pos.y + min_dy
	_encounter_max_y = _anchor_world_pos.y + rope_length


func _reset_swing_cycle() -> void:
	_swing_time = 0.0
	velocity = Vector2.ZERO
	_apply_pendulum_pose(0.0)
	if sprite:
		sprite.modulate = Color.WHITE
		if _tex_idle:
			sprite.texture = _tex_idle


func _on_alive_respawn_reset() -> void:
	_reset_swing_cycle()


func _on_full_run_reset() -> void:
	_reset_swing_cycle()


func get_anchor_world_position() -> Vector2:
	return _anchor_world_pos


func get_current_angle_rad() -> float:
	return _current_angle_rad


func get_swing_bounds() -> Rect2:
	return Rect2(
		Vector2(_encounter_min_x, _encounter_min_y),
		Vector2(_encounter_max_x - _encounter_min_x, _encounter_max_y - _encounter_min_y)
	)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_peace_timer = maxf(0.0, _peace_timer - delta)
	_throw_cooldown_timer = maxf(0.0, _throw_cooldown_timer - delta)
	_turn_lock_timer = maxf(0.0, _turn_lock_timer - delta)

	var player := _get_active_player()
	var prev_x := global_position.x
	_advance_pendulum_swing(delta)

	if _is_throw_winding_up:
		_throw_windup_timer -= delta
		if player and is_instance_valid(player):
			var face_sign := 1 if (player.global_position.x - global_position.x) >= 0.0 else -1
			if face_sign != facing_direction:
				facing_direction = face_sign
				_update_facing()
		if _throw_windup_timer <= 0.0:
			var aim_to_fire := _compute_aim_direction(player) if (player and is_instance_valid(player)) else _queued_aim_dir
			_fire_enemy_shuriken(aim_to_fire)
	else:
		if absf(global_position.x - prev_x) > 0.05:
			var move_sign := 1 if (global_position.x - prev_x) > 0.0 else -1
			if move_sign != facing_direction:
				_turn_around()
		elif player and is_instance_valid(player):
			var face_sign := 1 if (player.global_position.x - global_position.x) >= 0.0 else -1
			if face_sign != facing_direction:
				facing_direction = face_sign
				_update_facing()
		_evaluate_swinging_attack(player)

	_update_swinging_visuals()


func _advance_pendulum_swing(delta: float) -> void:
	var speed_scale := attack_speed_scale if _is_throw_winding_up else 1.0
	_swing_time += delta * speed_scale
	_apply_pendulum_pose(delta)


func _apply_pendulum_pose(delta: float) -> void:
	var max_rad := deg_to_rad(clampf(absf(max_swing_angle_deg), 8.0, 68.0))
	var phase := initial_phase_rad + (_swing_time * swing_frequency)
	_current_angle_rad = sin(phase) * max_rad

	var target := _anchor_world_pos + Vector2(
		sin(_current_angle_rad) * rope_length,
		cos(_current_angle_rad) * rope_length
	)
	if delta > 0.0001:
		velocity = (target - global_position) / delta
	else:
		velocity = Vector2.ZERO
	global_position = target
	_update_rope_and_anchor()


func _update_rope_and_anchor() -> void:
	if anchor_sprite:
		anchor_sprite.global_position = _anchor_world_pos
	if rope_line:
		var grip_local := Vector2(1.0 * float(facing_direction), -14.0)
		rope_line.points = PackedVector2Array([to_local(_anchor_world_pos), grip_local])


func _evaluate_swinging_attack(player: Node2D) -> void:
	if not throw_enabled or _peace_timer > 0.0 or _throw_cooldown_timer > 0.0 or _is_throw_winding_up:
		return
	if not player or not is_instance_valid(player):
		return

	var diff := player.global_position - global_position
	if absf(diff.x) > detection_range or absf(diff.y) > vertical_aggro_tolerance:
		return

	var aim_dir := _compute_aim_direction(player)
	if aim_dir == Vector2.ZERO or not _has_clear_throw_corridor(aim_dir):
		return

	var desired_dir := 1 if diff.x >= 0.0 else -1
	if desired_dir != facing_direction:
		facing_direction = desired_dir
		_update_facing()

	_queued_aim_dir = aim_dir
	_is_throw_winding_up = true
	_throw_windup_timer = throw_windup_duration
	if alert_icon:
		alert_icon.visible = true


func _update_swinging_visuals() -> void:
	if not sprite:
		return
	sprite.rotation = clampf(-_current_angle_rad * 0.16, -0.14, 0.14)
	if _is_throw_winding_up:
		if _tex_windup:
			sprite.texture = _tex_windup
		sprite.modulate = Color(1.0, 0.88, 0.84, 1.0)
		return

	sprite.modulate = Color.WHITE
	if absf(sin(_current_angle_rad)) > 0.24 and _tex_swing:
		sprite.texture = _tex_swing
	elif _tex_idle:
		sprite.texture = _tex_idle
