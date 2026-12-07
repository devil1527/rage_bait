class_name NinjaEnemyLeaper
extends NinjaEnemyBase

## Agile Rooftop Acrobat / Leaper archetype for Ninja Nightmare.
## Patrols bounded rooftops, uses the shared obstacle-free ballistic arc planner
## to deliberately jump onto valid higher/lower/adjacent roofs without random hopping,
## settles cleanly upon landing, and throws shurikens both grounded and airborne.

@export var move_speed: float = 92.0
@export var patrol_distance: float = 82.0

var _anim_timer: float = 0.0
var _run_frame: int = 1

var _tex_idle: Texture2D
var _tex_run1: Texture2D
var _tex_run2: Texture2D
var _tex_jump: Texture2D
var _tex_windup: Texture2D


func _ready() -> void:
	jump_enabled = true
	jump_cooldown = 1.90
	jump_windup_duration = 0.25
	landing_settle_duration = 0.45
	throw_enabled = true
	throw_cooldown = 2.05
	throw_windup_duration = 0.34
	shuriken_speed = 242.0
	allow_diagonal_aim = true
	max_diagonal_deg = 28.0
	allow_airborne_throw = true
	super._ready()
	_tex_idle = load("res://assets/sprites/nn_enemy_leaper_idle.png")
	_tex_run1 = load("res://assets/sprites/nn_enemy_leaper_run_1.png")
	_tex_run2 = load("res://assets/sprites/nn_enemy_leaper_run_2.png")
	_tex_jump = load("res://assets/sprites/nn_enemy_leaper_jump.png")
	_tex_windup = load("res://assets/sprites/nn_enemy_leaper_windup.png")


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
		var jumped := false
		var engage_dir := 0
		if on_floor_now and player and _peace_timer <= 0.0:
			var diff := player.global_position - global_position
			var in_engage := absf(diff.x) <= detection_range and absf(diff.y) <= 155.0
			if in_engage:
				engage_dir = 1 if diff.x >= 0.0 else -1
				if jump_enabled and _jump_cooldown_timer <= 0.0 and (absf(diff.x) > 52.0 or absf(diff.y) > 36.0):
					var plan := find_valid_rooftop_jump(engage_dir)
					if not plan.is_empty():
						begin_planned_jump(plan)
						jumped = true

		if not jumped:
			_patrol_rooftop(on_floor_now, engage_dir)

	move_and_slide()
	_update_anim(delta)


func _patrol_rooftop(on_floor_now: bool, bias_dir: int = 0) -> void:
	if patrol_distance <= 0.0:
		velocity.x = 0.0
		return

	if on_floor_now and ledge_check and is_instance_valid(ledge_check):
		ledge_check.force_raycast_update()
		if not ledge_check.is_colliding():
			if bias_dir != 0 and facing_direction == bias_dir:
				# Wait poised at the roof edge facing the player until jump cooldown or attack clears
				velocity.x = 0.0
				return
			_turn_around()

	if bias_dir != 0 and bias_dir != facing_direction and _turn_lock_timer <= 0.0:
		facing_direction = bias_dir
		_turn_lock_timer = 0.16
		_update_facing()
		if on_floor_now and ledge_check and is_instance_valid(ledge_check):
			ledge_check.force_raycast_update()
			if not ledge_check.is_colliding():
				velocity.x = 0.0
				return

	var offset := global_position.x - _patrol_center_x
	if bias_dir == 0:
		if facing_direction > 0 and offset >= patrol_distance and _turn_lock_timer <= 0.0:
			facing_direction = -1
			_turn_lock_timer = 0.14
			_update_facing()
		elif facing_direction < 0 and offset <= -patrol_distance and _turn_lock_timer <= 0.0:
			facing_direction = 1
			_turn_lock_timer = 0.14
			_update_facing()
	elif absf(global_position.x - _origin_x) >= leash_from_spawn and (facing_direction * (global_position.x - _origin_x)) > 0.0:
		velocity.x = 0.0
		return

	if is_on_wall():
		if bias_dir != 0 and facing_direction == bias_dir:
			velocity.x = 0.0
			return
		_turn_around()

	velocity.x = facing_direction * move_speed


func _update_anim(delta: float) -> void:
	if not sprite:
		return
	if _is_throw_winding_up and _tex_windup:
		sprite.texture = _tex_windup
	elif not is_on_floor() and _tex_jump:
		sprite.texture = _tex_jump
	elif absf(velocity.x) > 10.0:
		_anim_timer += delta
		if _anim_timer >= 0.14:
			_anim_timer = 0.0
			_run_frame = 2 if _run_frame == 1 else 1
		var tex := _tex_run2 if _run_frame == 2 else _tex_run1
		if tex:
			sprite.texture = tex
	elif _tex_idle:
		sprite.texture = _tex_idle
