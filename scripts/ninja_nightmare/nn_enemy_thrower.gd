class_name NinjaEnemyThrower
extends NinjaEnemyBase

## Ordinary Gable Marksman / Thrower archetype for Ninja Nightmare.
## Holds elevated rooftop ridges within strict ledge bounds, aims horizontal &
## bounded diagonal crimson shurikens (zero swords), and clearly telegraphs every shot.

@export var move_speed: float = 52.0
@export var patrol_distance: float = 24.0

var _anim_timer: float = 0.0
var _tex_idle: Texture2D
var _tex_run1: Texture2D
var _tex_jump: Texture2D
var _tex_windup: Texture2D


func _ready() -> void:
	throw_enabled = true
	if not use_custom_combat_stats:
		throw_cooldown = 1.90
		throw_windup_duration = 0.42
		shuriken_speed = 250.0
	allow_diagonal_aim = true
	max_diagonal_deg = 38.0
	allow_airborne_throw = true
	super._ready()
	_tex_idle = load("res://assets/sprites/nn_enemy_thrower_idle.png")
	_tex_run1 = load("res://assets/sprites/nn_enemy_thrower_run_1.png")
	_tex_jump = load("res://assets/sprites/nn_enemy_thrower_jump.png")
	_tex_windup = load("res://assets/sprites/nn_enemy_thrower_windup.png")


func _on_alive_respawn_reset() -> void:
	if sprite and _tex_idle:
		sprite.texture = _tex_idle


func _on_full_run_reset() -> void:
	_on_alive_respawn_reset()


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var on_floor_now := _tick_shared_timers(delta)
	var player := _get_active_player()
	_process_shuriken_combat(delta, player)

	if _is_airborne_jump:
		_maintain_airborne_arc(delta)
	elif _is_throw_winding_up:
		if on_floor_now:
			velocity.x = 0.0
	elif _step_planned_jump_windup(delta):
		pass
	elif _landing_settle_timer > 0.0:
		velocity.x = 0.0
	else:
		if patrol_distance > 4.0 and on_floor_now:
			if ledge_check and is_instance_valid(ledge_check):
				ledge_check.force_raycast_update()
				if not ledge_check.is_colliding() or not _can_step_in_direction(facing_direction):
					_turn_around(true)
			elif not _can_step_in_direction(facing_direction):
				_turn_around(true)

			var offset := global_position.x - _patrol_center_x
			if facing_direction > 0 and offset >= patrol_distance:
				_turn_around()
			elif facing_direction < 0 and offset <= -patrol_distance:
				_turn_around()

			if is_on_wall():
				_turn_around(true)

			if not _can_step_in_direction(facing_direction):
				velocity.x = 0.0
			else:
				velocity.x = facing_direction * move_speed
		else:
			velocity.x = 0.0
			if player and on_floor_now:
				var desired := 1 if player.global_position.x >= global_position.x else -1
				if desired != facing_direction and _turn_lock_timer <= 0.0:
					facing_direction = desired
					_turn_lock_timer = 0.18
					_update_facing()

	_finalize_enemy_movement(delta)
	_update_anim(delta)


func _update_anim(delta: float) -> void:
	if not sprite:
		return
	if _is_throw_winding_up and _tex_windup:
		sprite.texture = _tex_windup
	elif not is_on_floor() and _tex_jump:
		sprite.texture = _tex_jump
	elif absf(velocity.x) > 10.0:
		_anim_timer += delta
		if _anim_timer >= 0.18:
			_anim_timer = 0.0
		if _tex_run1 and int(Time.get_ticks_msec() / 180) % 2 == 0:
			sprite.texture = _tex_run1
		elif _tex_idle:
			sprite.texture = _tex_idle
	elif _tex_idle:
		sprite.texture = _tex_idle
