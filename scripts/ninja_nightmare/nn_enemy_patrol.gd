class_name NinjaEnemyPatrol
extends NinjaEnemyBase

## Ordinary Patrol Skirmisher archetype for Ninja Nightmare.
## Uses shuriken throwing only (NO swords), patrols bounded rooftop spans with ledge
## & wall awareness, can occasionally hop adjacent reachable rooftops when tracking,
## and throws horizontal shurikens with clear telegraph whether standing or leaping.

@export var patrol_speed: float = 76.0
@export var patrol_distance: float = 84.0

var _anim_timer: float = 0.0
var _run_frame: int = 1

var _tex_idle: Texture2D
var _tex_run1: Texture2D
var _tex_run2: Texture2D
var _tex_jump: Texture2D
var _tex_windup: Texture2D


func _ready() -> void:
	throw_enabled = true
	throw_cooldown = 2.25
	throw_windup_duration = 0.40
	shuriken_speed = 232.0
	allow_diagonal_aim = false
	allow_airborne_throw = true
	super._ready()
	_tex_idle = load("res://assets/sprites/nn_enemy_patrol_idle.png")
	_tex_run1 = load("res://assets/sprites/nn_enemy_patrol_run_1.png")
	_tex_run2 = load("res://assets/sprites/nn_enemy_patrol_run_2.png")
	_tex_jump = load("res://assets/sprites/nn_enemy_patrol_jump.png")
	_tex_windup = load("res://assets/sprites/nn_enemy_patrol_windup.png")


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

	if _is_throw_winding_up:
		if on_floor_now:
			velocity.x = 0.0
	elif _step_planned_jump_windup(delta):
		pass
	elif _is_airborne_jump:
		_maintain_airborne_arc()
	elif _landing_settle_timer > 0.0:
		velocity.x = 0.0
	else:
		# Opportunistic rooftop traversal ONLY if configured on this Patrol node (jump_enabled)
		var started_jump := false
		if jump_enabled and on_floor_now and _jump_cooldown_timer <= 0.0 and player and _peace_timer <= 0.0:
			var diff := player.global_position - global_position
			if absf(diff.x) <= detection_range and (absf(diff.y) > 48.0 or absf(diff.x) > patrol_distance + 40.0):
				var desired := 1 if diff.x >= 0.0 else -1
				var plan := find_valid_rooftop_jump(desired)
				if not plan.is_empty():
					begin_planned_jump(plan)
					started_jump = true

		if not started_jump:
			_patrol_rooftop(on_floor_now)

	move_and_slide()
	_update_anim(delta)


func _patrol_rooftop(on_floor_now: bool) -> void:
	if patrol_distance <= 0.0:
		velocity.x = 0.0
		return

	if on_floor_now and ledge_check and is_instance_valid(ledge_check):
		ledge_check.force_raycast_update()
		if not ledge_check.is_colliding():
			_turn_around()

	var offset: float = global_position.x - _patrol_center_x
	if facing_direction > 0 and offset >= patrol_distance and _turn_lock_timer <= 0.0:
		facing_direction = -1
		_turn_lock_timer = 0.14
		_update_facing()
	elif facing_direction < 0 and offset <= -patrol_distance and _turn_lock_timer <= 0.0:
		facing_direction = 1
		_turn_lock_timer = 0.14
		_update_facing()

	if is_on_wall():
		_turn_around()

	velocity.x = facing_direction * patrol_speed


func _update_anim(delta: float) -> void:
	if not sprite:
		return
	if _is_throw_winding_up and _tex_windup:
		sprite.texture = _tex_windup
	elif not is_on_floor() and _tex_jump:
		sprite.texture = _tex_jump
	elif absf(velocity.x) > 10.0:
		_anim_timer += delta
		if _anim_timer >= 0.15:
			_anim_timer = 0.0
			_run_frame = 2 if _run_frame == 1 else 1
		var tex := _tex_run2 if _run_frame == 2 else _tex_run1
		if tex:
			sprite.texture = tex
	elif _tex_idle:
		sprite.texture = _tex_idle
