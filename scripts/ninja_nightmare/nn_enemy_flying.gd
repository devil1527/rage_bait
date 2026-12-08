class_name NinjaEnemyFlying
extends NinjaEnemyBase

## Sky Assassin aerial enemy archetype for Ninja Nightmare Stage 4.
## Glides smoothly between bounded aerial patrol waypoints without falling or
## leaping between roofs, telegraphs shuriken attacks clearly with a visible pose
## and AlertIcon ("!"), and is defeated in 1 hit when the player jumps to its
## altitude and throws a horizontal Shuriken mid-air.

@export var patrol_offset_x: float = 72.0
@export var patrol_offset_y: float = 14.0
@export var fly_speed: float = 78.0
@export var hover_amplitude_y: float = 10.0
@export var hover_frequency: float = 2.4
@export var attack_speed_scale: float = 0.35
@export var encounter_margin_x: float = 16.0
@export var min_flight_y: float = -120.0
@export var max_flight_y: float = 420.0

var _flight_time: float = 0.0
var _patrol_t: float = 0.5
var _patrol_dir: int = -1
var _anim_timer: float = 0.0
var _glide_frame: int = 1
var _encounter_min_x: float = 24.0
var _encounter_max_x: float = 5200.0
var _encounter_min_y: float = -120.0
var _encounter_max_y: float = 420.0

var _tex_idle: Texture2D
var _tex_glide1: Texture2D
var _tex_glide2: Texture2D
var _tex_windup: Texture2D


func _ready() -> void:
	gravity = 0.0
	jump_enabled = false
	throw_enabled = true
	allow_airborne_throw = true
	allow_diagonal_aim = true
	if max_diagonal_deg == 34.0:
		max_diagonal_deg = 42.0
	if detection_range == 360.0:
		detection_range = 390.0
	if vertical_aggro_tolerance == 145.0:
		vertical_aggro_tolerance = 240.0
	if not use_custom_combat_stats:
		throw_cooldown = 1.85
		throw_windup_duration = 0.44
		shuriken_speed = 232.0

	collision_mask = 0
	floor_snap_length = 0.0
	super._ready()

	_tex_idle = load("res://assets/sprites/nn_enemy_flying_idle.png")
	_tex_glide1 = load("res://assets/sprites/nn_enemy_flying_glide1.png")
	_tex_glide2 = load("res://assets/sprites/nn_enemy_flying_glide2.png")
	_tex_windup = load("res://assets/sprites/nn_enemy_flying_windup.png")

	_compute_encounter_bounds()
	_reset_flight_cycle()
	if sprite and _tex_glide1:
		sprite.texture = _tex_glide1


func _compute_encounter_bounds() -> void:
	var span_x := absf(patrol_offset_x) + maxf(0.0, encounter_margin_x)
	var span_y := absf(patrol_offset_y) + absf(hover_amplitude_y) + 8.0
	_encounter_min_x = maxf(24.0, _spawn_pos.x - span_x)
	_encounter_max_x = _spawn_pos.x + span_x
	_encounter_min_y = maxf(min_flight_y, _spawn_pos.y - span_y)
	_encounter_max_y = minf(max_flight_y, _spawn_pos.y + span_y)

	var parent_lvl := get_parent().get_parent() if get_parent() else null
	if parent_lvl and "camera_limit_right" in parent_lvl:
		_encounter_max_x = minf(_encounter_max_x, float(parent_lvl.camera_limit_right) - 24.0)
	if parent_lvl and "camera_limit_top" in parent_lvl:
		_encounter_min_y = maxf(_encounter_min_y, float(parent_lvl.camera_limit_top) + 22.0)


func _reset_flight_cycle() -> void:
	_flight_time = 0.0
	_patrol_t = 0.5
	_patrol_dir = -1 if _initial_facing < 0 else 1
	_anim_timer = 0.0
	_glide_frame = 1
	velocity = Vector2.ZERO
	if sprite:
		sprite.modulate = Color.WHITE


func _on_alive_respawn_reset() -> void:
	_reset_flight_cycle()
	if sprite and _tex_glide1:
		sprite.texture = _tex_glide1


func _on_full_run_reset() -> void:
	_reset_flight_cycle()
	if sprite and _tex_glide1:
		sprite.texture = _tex_glide1


func get_patrol_bounds() -> Rect2:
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
	_advance_aerial_flight(delta)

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
		_evaluate_flying_attack(player)

	_update_flying_animation(delta)


func _advance_aerial_flight(delta: float) -> void:
	_flight_time += delta
	var speed_scale := attack_speed_scale if _is_throw_winding_up else 1.0
	var span_dist := maxf(24.0, Vector2(patrol_offset_x * 2.0, patrol_offset_y * 2.0).length())

	_patrol_t += float(_patrol_dir) * ((fly_speed * speed_scale) / span_dist) * delta
	if _patrol_t >= 1.0:
		_patrol_t = 1.0
		_patrol_dir = -1
	elif _patrol_t <= 0.0:
		_patrol_t = 0.0
		_patrol_dir = 1

	# Smooth eased turnaround near endpoints with steady predictable mid-span glide
	var eased_t := _patrol_t * _patrol_t * (3.0 - 2.0 * _patrol_t)
	var offset_factor := lerpf(-1.0, 1.0, eased_t)
	var bob_y := sin(_flight_time * hover_frequency) * hover_amplitude_y

	var target_x := clampf(_spawn_pos.x + patrol_offset_x * offset_factor, _encounter_min_x, _encounter_max_x)
	var target_y := clampf(_spawn_pos.y + patrol_offset_y * offset_factor + bob_y, _encounter_min_y, _encounter_max_y)

	if delta > 0.0001:
		velocity = (Vector2(target_x, target_y) - global_position) / delta
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	global_position.x = clampf(global_position.x, _encounter_min_x, _encounter_max_x)
	global_position.y = clampf(global_position.y, _encounter_min_y, _encounter_max_y)


func _evaluate_flying_attack(player: Node2D) -> void:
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


func _update_flying_animation(delta: float) -> void:
	if not sprite:
		return
	if _is_throw_winding_up:
		if _tex_windup:
			sprite.texture = _tex_windup
		sprite.modulate = Color(1.0, 0.86, 0.88, 1.0)
		return

	sprite.modulate = Color.WHITE
	_anim_timer += delta
	if _anim_timer >= 0.18:
		_anim_timer = 0.0
		_glide_frame = 2 if _glide_frame == 1 else 1
	var tex := _tex_glide2 if _glide_frame == 2 else _tex_glide1
	if tex:
		sprite.texture = tex
