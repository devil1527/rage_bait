class_name NinjaEnemyArcher
extends NinjaEnemyBase

## World 2 Bamboo Archer enemy for Stage 7 (Archer's Ambush).
## Executes a clear, readable state machine:
##   PATROL -> DETECT -> AIM -> ATTACK -> RECOVER -> REPEAT
## Fires curved ballistic arrows with visible bow draw telegraphs while staying
## strictly grounded within safe platform bounds (never jumps/walks off ledges)
## and remaining vulnerable to 1 accurately placed player Shuriken in every state.

signal arrow_fired(arrow: Area2D)

const ENEMY_ARROW_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_enemy_arrow.tscn")

enum ArcherState {
	PATROL = 0,
	DETECT = 1,
	AIM = 2,
	ATTACK = 3,
	RECOVER = 4,
}

@export var patrol_speed: float = 68.0
@export var patrol_distance: float = 76.0
@export var detect_duration: float = 0.24
@export var aim_duration: float = 0.64
@export var attack_flash_duration: float = 0.10
@export var recover_duration: float = 0.96
@export var attack_cooldown: float = 0.90
@export var arrow_flight_speed: float = 285.0
@export var arrow_gravity: float = 390.0
@export var start_delay: float = 0.0

var current_state: ArcherState = ArcherState.PATROL
var _state_timer: float = 0.0
var _attack_cooldown_timer: float = 0.75
var _anim_timer: float = 0.0
var _patrol_frame: int = 1
var _locked_target_pos: Vector2 = Vector2.ZERO
var _queued_arrow_vel: Vector2 = Vector2.ZERO

var _tex_patrol_1: Texture2D
var _tex_patrol_2: Texture2D
var _tex_detect: Texture2D
var _tex_aim: Texture2D
var _tex_recover: Texture2D

@onready var bow_glint: Polygon2D = get_node_or_null("BowGlint")


func _ready() -> void:
	throw_enabled = false
	jump_enabled = false
	allow_diagonal_aim = true
	allow_airborne_throw = false
	if not use_custom_combat_stats:
		detection_range = 440.0
		vertical_aggro_tolerance = 220.0
	super._ready()

	_tex_patrol_1 = load("res://assets/sprites/nn_enemy_archer_patrol_1.png")
	_tex_patrol_2 = load("res://assets/sprites/nn_enemy_archer_patrol_2.png")
	_tex_detect = load("res://assets/sprites/nn_enemy_archer_detect.png")
	_tex_aim = load("res://assets/sprites/nn_enemy_archer_aim.png")
	_tex_recover = load("res://assets/sprites/nn_enemy_archer_recover.png")

	_enter_patrol_state()
	_attack_cooldown_timer = 0.65 + maxf(0.0, start_delay)


func _on_alive_respawn_reset() -> void:
	_attack_cooldown_timer = 0.85 + maxf(0.0, start_delay)
	_queued_arrow_vel = Vector2.ZERO
	_locked_target_pos = Vector2.ZERO
	velocity.x = 0.0
	_enter_patrol_state()


func _on_full_run_reset() -> void:
	_on_alive_respawn_reset()


func get_patrol_bounds_x() -> Vector2:
	return Vector2(_patrol_center_x - patrol_distance, _patrol_center_x + patrol_distance)


func get_archer_state() -> int:
	return int(current_state)


func get_state_name() -> String:
	match current_state:
		ArcherState.PATROL: return "PATROL"
		ArcherState.DETECT: return "DETECT"
		ArcherState.AIM: return "AIM"
		ArcherState.ATTACK: return "ATTACK"
		ArcherState.RECOVER: return "RECOVER"
	return "UNKNOWN"


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var on_floor_now := _tick_shared_timers(delta)
	_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	_state_timer = maxf(0.0, _state_timer - delta)
	_anim_timer += delta

	var player := _get_active_player()

	match current_state:
		ArcherState.PATROL:
			_step_patrol_state(delta, on_floor_now, player)
		ArcherState.DETECT:
			velocity.x = 0.0
			_face_player(player)
			if player and is_instance_valid(player):
				_locked_target_pos = player.global_position
			if _state_timer <= 0.0:
				if _can_engage_player(player):
					_enter_aim_state(player)
				else:
					_enter_patrol_state()
		ArcherState.AIM:
			velocity.x = 0.0
			# Track player gently early in draw; lock final aim trajectory in last 0.22s so jumps dodge cleanly
			if player and is_instance_valid(player) and _state_timer > 0.22:
				_face_player(player)
				_locked_target_pos = player.global_position
			if bow_glint:
				var pulse := 0.85 + 0.25 * absf(sin(_anim_timer * 18.0))
				bow_glint.visible = true
				bow_glint.scale = Vector2(pulse, pulse)
				bow_glint.position = Vector2(14.0 * facing_direction, -2.0)
			if _state_timer <= 0.0:
				var solved_vel := solve_curved_arrow_velocity(_locked_target_pos)
				if solved_vel != Vector2.ZERO:
					_queued_arrow_vel = solved_vel
					_enter_attack_state()
				else:
					_enter_recover_state()
		ArcherState.ATTACK:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_enter_recover_state()
		ArcherState.RECOVER:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_enter_patrol_state()

	_finalize_enemy_movement(delta)


func _step_patrol_state(_delta: float, on_floor_now: bool, player: Node2D) -> void:
	if bow_glint:
		bow_glint.visible = false
	if alert_icon:
		alert_icon.visible = false

	if not on_floor_now or patrol_distance <= 4.0:
		velocity.x = 0.0
		if player and is_instance_valid(player) and absf(player.global_position.x - global_position.x) <= detection_range:
			_face_player(player)
	else:
		var left_bound: float = _patrol_center_x - patrol_distance
		var right_bound: float = _patrol_center_x + patrol_distance
		if is_on_wall():
			_turn_around(true)
		elif facing_direction < 0 and (global_position.x <= left_bound or not _can_step_in_direction(-1)):
			_turn_around(true)
		elif facing_direction > 0 and (global_position.x >= right_bound or not _can_step_in_direction(1)):
			_turn_around(true)
		velocity.x = float(facing_direction) * patrol_speed if _can_step_in_direction(facing_direction) else 0.0

	if _anim_timer >= 0.20:
		_anim_timer = 0.0
		_patrol_frame = 2 if _patrol_frame == 1 else 1
	if sprite:
		var target_tex := (_tex_patrol_1 if _patrol_frame == 1 else _tex_patrol_2)
		if target_tex and (absf(velocity.x) > 4.0 or _patrol_frame == 1):
			sprite.texture = target_tex
		elif _tex_patrol_1:
			sprite.texture = _tex_patrol_1

	if _peace_timer <= 0.0 and _attack_cooldown_timer <= 0.0 and _can_engage_player(player):
		_enter_detect_state(player)


func _can_engage_player(player: Node2D) -> bool:
	if not player or not is_instance_valid(player):
		return false
	var diff := player.global_position - global_position
	if absf(diff.x) > detection_range or absf(diff.y) > vertical_aggro_tolerance:
		return false
	if absf(diff.x) < 28.0:
		return false
	return solve_curved_arrow_velocity(player.global_position) != Vector2.ZERO


func _face_player(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		return
	var desired := 1 if (player.global_position.x - global_position.x) >= 0.0 else -1
	if desired != facing_direction:
		facing_direction = desired
		_update_facing()


func _enter_patrol_state() -> void:
	current_state = ArcherState.PATROL
	_state_timer = 0.0
	if bow_glint:
		bow_glint.visible = false
	if alert_icon:
		alert_icon.visible = false
	if sprite and _tex_patrol_1:
		sprite.texture = _tex_patrol_1


func _enter_detect_state(player: Node2D) -> void:
	current_state = ArcherState.DETECT
	_state_timer = detect_duration
	velocity.x = 0.0
	_face_player(player)
	if player and is_instance_valid(player):
		_locked_target_pos = player.global_position
	if alert_icon:
		alert_icon.visible = true
	if bow_glint:
		bow_glint.visible = false
	if sprite and _tex_detect:
		sprite.texture = _tex_detect


func _enter_aim_state(player: Node2D) -> void:
	current_state = ArcherState.AIM
	_state_timer = aim_duration
	velocity.x = 0.0
	_face_player(player)
	if player and is_instance_valid(player):
		_locked_target_pos = player.global_position
	if alert_icon:
		alert_icon.visible = true
	if bow_glint:
		bow_glint.visible = true
		bow_glint.position = Vector2(14.0 * facing_direction, -2.0)
	if sprite and _tex_aim:
		sprite.texture = _tex_aim


func _enter_attack_state() -> void:
	current_state = ArcherState.ATTACK
	_state_timer = attack_flash_duration
	velocity.x = 0.0
	if bow_glint:
		bow_glint.visible = false
	if alert_icon:
		alert_icon.visible = false
	if sprite and _tex_recover:
		sprite.texture = _tex_recover
	_fire_arrow(_queued_arrow_vel)


func _enter_recover_state() -> void:
	current_state = ArcherState.RECOVER
	_state_timer = recover_duration
	_attack_cooldown_timer = attack_cooldown
	velocity.x = 0.0
	if bow_glint:
		bow_glint.visible = false
	if alert_icon:
		alert_icon.visible = false
	if sprite and _tex_recover:
		sprite.texture = _tex_recover


func solve_curved_arrow_velocity(target_pos: Vector2) -> Vector2:
	var aim_sign: float = 1.0 if (target_pos.x - global_position.x) >= 0.0 else -1.0
	var start_pos: Vector2 = global_position + Vector2(18.0 * aim_sign, -2.0)
	var delta_vec := target_pos - start_pos
	var dist := clampf(delta_vec.length(), 72.0, 520.0)
	var base_t := clampf(dist / maxf(180.0, arrow_flight_speed), 0.44, 1.32)
	var space := get_world_2d().direct_space_state if get_world_2d() else null

	for mult in [1.0, 0.80, 1.20]:
		var t_flight: float = clampf(base_t * mult, 0.36, 1.48)
		var vx: float = delta_vec.x / t_flight
		var vy: float = (delta_vec.y - 0.5 * arrow_gravity * t_flight * t_flight) / t_flight
		var vel := Vector2(vx, vy)
		if vel.length() > 460.0:
			continue
		if not space or _is_arrow_arc_clear(space, start_pos, vel, t_flight):
			return vel
	return Vector2.ZERO


func _is_arrow_arc_clear(space: PhysicsDirectSpaceState2D, start_pos: Vector2, v0: Vector2, flight_time: float) -> bool:
	var prev_pt := start_pos
	var samples := 6
	for i in range(1, samples + 1):
		var frac := (float(i) / float(samples)) * 0.82
		var t := flight_time * frac
		var pt := start_pos + Vector2(v0.x * t, v0.y * t + 0.5 * arrow_gravity * t * t)
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(prev_pt, pt, 2))
		if not hit.is_empty():
			return false
		prev_pt = pt
	return true


func _fire_arrow(launch_vel: Vector2) -> NinjaEnemyArrow:
	if is_dead or not ENEMY_ARROW_SCENE:
		return null
	var spawn_pos: Vector2 = muzzle_pos.global_position if muzzle_pos else (global_position + Vector2(18.0 * facing_direction, -2.0))
	var vel := launch_vel if launch_vel != Vector2.ZERO else Vector2(float(facing_direction) * arrow_flight_speed, -150.0)

	# Guard against spawning inside terrain
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if space:
		var wall_hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, spawn_pos, 2))
		if not wall_hit.is_empty():
			return null

	var arrow := ENEMY_ARROW_SCENE.instantiate() as NinjaEnemyArrow
	var container: Node = get_parent().get_parent() if get_parent() else get_tree().current_scene
	if container:
		container.add_child(arrow)
	if arrow:
		arrow.setup(vel, spawn_pos, arrow_gravity)
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")
	arrow_fired.emit(arrow)
	shuriken_thrown.emit(arrow)
	return arrow
