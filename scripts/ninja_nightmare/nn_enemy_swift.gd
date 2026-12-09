class_name NinjaEnemySwift
extends NinjaEnemyBase

## World 2 Swift Ninja archetype for Ninja Nightmare (Stage 6: Bamboo Crossing).
## Faster grounded shinobi who patrols bounded bamboo platforms briskly, changes
## direction and repositions quickly after throws without jumping off cliffs or
## leaving assigned walkways, telegraphs attacks cleanly with golden-star windup
## and AlertIcon ("!"), and dies to 1 accurately placed Shuriken hit.

@export var patrol_speed: float = 148.0
@export var dash_reposition_speed: float = 186.0
@export var patrol_distance: float = 88.0
@export var reposition_duration: float = 0.34
@export var turn_pause_duration: float = 0.14

var _anim_timer: float = 0.0
var _run_frame: int = 1
var _reposition_timer: float = 0.0
var _turn_pause_timer: float = 0.0
var _was_winding_up: bool = false

var _tex_idle: Texture2D
var _tex_run1: Texture2D
var _tex_run2: Texture2D
var _tex_dash: Texture2D
var _tex_windup: Texture2D


func _ready() -> void:
	throw_enabled = true
	jump_enabled = false
	allow_diagonal_aim = false
	allow_airborne_throw = true
	if not use_custom_combat_stats:
		throw_cooldown = 1.65
		throw_windup_duration = 0.42
		shuriken_speed = 256.0
	super._ready()

	_tex_idle = load("res://assets/sprites/nn_enemy_swift_idle.png")
	_tex_run1 = load("res://assets/sprites/nn_enemy_swift_run_1.png")
	_tex_run2 = load("res://assets/sprites/nn_enemy_swift_run_2.png")
	_tex_dash = load("res://assets/sprites/nn_enemy_swift_dash.png")
	_tex_windup = load("res://assets/sprites/nn_enemy_swift_windup.png")


func _on_alive_respawn_reset() -> void:
	_reposition_timer = 0.0
	_turn_pause_timer = 0.0
	_was_winding_up = false
	velocity.x = 0.0
	if sprite and _tex_idle:
		sprite.texture = _tex_idle


func _on_full_run_reset() -> void:
	_on_alive_respawn_reset()


func get_patrol_bounds_x() -> Vector2:
	return Vector2(_patrol_center_x - patrol_distance, _patrol_center_x + patrol_distance)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var on_floor_now := _tick_shared_timers(delta)
	_reposition_timer = maxf(0.0, _reposition_timer - delta)
	_turn_pause_timer = maxf(0.0, _turn_pause_timer - delta)

	var player := _get_active_player()
	var prev_winding := _is_throw_winding_up
	_process_shuriken_combat(delta, player)

	# Trigger brisk tactical reposition glide right after releasing a shuriken
	if prev_winding and not _is_throw_winding_up and patrol_distance > 16.0:
		_trigger_post_attack_reposition(player)

	if _is_throw_winding_up:
		if on_floor_now:
			velocity.x = 0.0
	elif _turn_pause_timer > 0.0:
		velocity.x = 0.0
	else:
		_patrol_swiftly(on_floor_now)

	_finalize_enemy_movement(delta)
	_update_swift_anim(delta)
	_was_winding_up = _is_throw_winding_up


func _trigger_post_attack_reposition(player: Node2D) -> void:
	_reposition_timer = reposition_duration
	var current_offset := global_position.x - _patrol_center_x
	if player and is_instance_valid(player):
		# Flip quickly toward open half of assigned platform to keep player shifting aim cleanly
		var prefer_dir := -1 if current_offset > 12.0 else 1
		if absf(current_offset) <= 12.0:
			prefer_dir = -1 if (player.global_position.x >= global_position.x) else 1
		if prefer_dir != facing_direction and _can_step_in_direction(prefer_dir):
			facing_direction = prefer_dir
			_turn_lock_timer = 0.12
			_update_facing()


func _patrol_swiftly(on_floor_now: bool) -> void:
	if patrol_distance <= 0.0:
		velocity.x = 0.0
		return

	if on_floor_now:
		if ledge_check and is_instance_valid(ledge_check):
			ledge_check.force_raycast_update()
			if not ledge_check.is_colliding() or not _can_step_in_direction(facing_direction):
				_turn_around(true)
				_turn_pause_timer = turn_pause_duration
				velocity.x = 0.0
				return
		elif not _can_step_in_direction(facing_direction):
			_turn_around(true)
			_turn_pause_timer = turn_pause_duration
			velocity.x = 0.0
			return

		var offset: float = global_position.x - _patrol_center_x
		if facing_direction > 0 and offset >= patrol_distance:
			_turn_around()
			_turn_pause_timer = turn_pause_duration
			velocity.x = 0.0
			return
		elif facing_direction < 0 and offset <= -patrol_distance:
			_turn_around()
			_turn_pause_timer = turn_pause_duration
			velocity.x = 0.0
			return

		if is_on_wall():
			_turn_around(true)
			_turn_pause_timer = turn_pause_duration
			velocity.x = 0.0
			return

		if not _can_step_in_direction(facing_direction):
			velocity.x = 0.0
			return

	var active_speed := dash_reposition_speed if _reposition_timer > 0.0 else patrol_speed
	velocity.x = facing_direction * active_speed


func _update_swift_anim(delta: float) -> void:
	if not sprite:
		return
	if _is_throw_winding_up and _tex_windup:
		sprite.texture = _tex_windup
	elif (_reposition_timer > 0.0 or _turn_pause_timer > 0.0) and _tex_dash:
		sprite.texture = _tex_dash
	elif absf(velocity.x) > 10.0:
		_anim_timer += delta
		if _anim_timer >= 0.10:
			_anim_timer = 0.0
			_run_frame = 2 if _run_frame == 1 else 1
		var tex := _tex_run2 if _run_frame == 2 else _tex_run1
		if tex:
			sprite.texture = tex
	elif _tex_idle:
		sprite.texture = _tex_idle
