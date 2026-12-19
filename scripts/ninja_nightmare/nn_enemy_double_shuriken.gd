class_name NinjaEnemyDoubleShuriken
extends NinjaEnemyBase

## World 3 Double Shuriken Ninja (Twin-Star Shinobi) for Ninja Nightmare (Stage 13: Twin Stars).
## Original kitsune-hooded shadow acrobat wielding two oversized distinct stars:
##   1st throw: CRIMSON hostile Shuriken
##   2nd throw: GOLD hostile Shuriken (after a deliberate readable interval)
## State machine:
##   PATROL -> DETECT -> PREPARE -> THROW_1 -> INTERVAL -> THROW_2 -> RECOVER -> PATROL
## Combat & fairness rules:
## - Protected from damage ONLY until its initial signature double-throw sequence completes
##   (has_completed_first_double_throw == false); tied strictly to completing both throws.
## - After the 2nd throw, immediately enters a clearly visible empty-handed RECOVER opening
##   where strictly 1 player Shuriken defeats it (no permanent armor, no multi-hit HP).
## - Hostile projectiles are visually distinct (crimson vs gold, scale/speed/height contrast),
##   stop cleanly on walls/platforms, and NEVER modify player ammunition.
## - Zero movement-direction arrows or destination previews.

signal state_changed(new_state: int)
signal throw_fired(proj: Area2D, shot_index: int)
signal first_double_throw_completed(enemy: NinjaEnemyDoubleShuriken)

enum DoubleState {
	PATROL = 0,
	DETECT = 1,
	PREPARE = 2,
	THROW_1 = 3,
	INTERVAL = 4,
	THROW_2 = 5,
	RECOVER = 6,
}

@export var patrol_speed: float = 112.0
@export var patrol_distance: float = 96.0
@export var patrol_cycle_duration: float = 0.62
@export var detect_duration: float = 0.18
@export var prepare_duration: float = 0.48
@export var throw1_duration: float = 0.14
@export var double_throw_interval: float = 0.44
@export var throw2_duration: float = 0.16
@export var recover_duration: float = 0.82
@export var first_shuriken_speed: float = 252.0
@export var second_shuriken_speed: float = 278.0
@export var second_throw_y_offset: float = -6.0
@export var elevated_aim_enabled: bool = false
@export var start_delay: float = 0.0

var current_state: DoubleState = DoubleState.PATROL
var has_completed_first_double_throw: bool = false
var throws_fired_this_cycle: int = 0
var total_throws_fired: int = 0

var _state_timer: float = 0.0
var _patrol_dir: int = -1
var _walk_timer: float = 0.0
var _walk_frame: int = 1
var _prep_pulse: float = 0.0
var _volley_dir: Vector2 = Vector2.LEFT
var _throw1_done: bool = false
var _throw2_done: bool = false

var _tex_idle: Texture2D
var _tex_walk1: Texture2D
var _tex_walk2: Texture2D
var _tex_prep: Texture2D
var _tex_throw1: Texture2D
var _tex_throw2: Texture2D
var _tex_recover: Texture2D


func _ready() -> void:
	throw_enabled = false
	jump_enabled = false
	allow_airborne_throw = false
	allow_diagonal_aim = elevated_aim_enabled
	if not use_custom_combat_stats:
		detection_range = 415.0
		vertical_aggro_tolerance = 140.0
		shuriken_speed = first_shuriken_speed
	super._ready()
	_patrol_dir = facing_direction if facing_direction != 0 else -1

	_tex_idle = load("res://assets/sprites/nn_double_shuriken_idle.png")
	_tex_walk1 = load("res://assets/sprites/nn_double_shuriken_walk_1.png")
	_tex_walk2 = load("res://assets/sprites/nn_double_shuriken_walk_2.png")
	_tex_prep = load("res://assets/sprites/nn_double_shuriken_prep.png")
	_tex_throw1 = load("res://assets/sprites/nn_double_shuriken_throw_1.png")
	_tex_throw2 = load("res://assets/sprites/nn_double_shuriken_throw_2.png")
	_tex_recover = load("res://assets/sprites/nn_double_shuriken_recover.png")

	_enter_patrol(patrol_cycle_duration + maxf(0.0, start_delay))
	_update_facing()


func get_state_name() -> String:
	match current_state:
		DoubleState.PATROL: return "PATROL"
		DoubleState.DETECT: return "DETECT"
		DoubleState.PREPARE: return "PREPARE"
		DoubleState.THROW_1: return "THROW_1"
		DoubleState.INTERVAL: return "INTERVAL"
		DoubleState.THROW_2: return "THROW_2"
		DoubleState.RECOVER: return "RECOVER"
	return "PATROL"


func is_vulnerable_now() -> bool:
	return (not is_dead) and has_completed_first_double_throw


func _apply_pose(tex: Texture2D, off_x_right: float = 0.0) -> void:
	if not sprite:
		return
	if tex:
		sprite.texture = tex
	var fx := float(facing_direction if facing_direction != 0 else 1)
	sprite.offset = Vector2(off_x_right * fx, 0.0)


func _update_facing() -> void:
	super._update_facing()
	if sprite and sprite.texture:
		var ox := 0.0
		if sprite.texture == _tex_throw1 or sprite.texture == _tex_throw2:
			ox = 2.0
		var fx := float(facing_direction if facing_direction != 0 else 1)
		sprite.offset = Vector2(ox * fx, 0.0)


func _set_hitbox_active(active: bool, deferred: bool = false) -> void:
	var allow := active and not is_dead
	# Keep CharacterBody2D collision_shape ENABLED against Layer 2 floors at all times while alive
	# so the protected opening sequence never sinks through platforms!
	collision_layer = _base_body_layer if allow else 0
	if collision_shape:
		if deferred:
			collision_shape.set_deferred("disabled", is_dead)
		else:
			collision_shape.disabled = is_dead
	if hurtbox:
		hurtbox.collision_layer = _base_hurt_layer if allow else 0
		hurtbox.collision_mask = _base_hurt_mask if allow else 0
		if deferred:
			hurtbox.set_deferred("monitoring", allow)
			hurtbox.set_deferred("monitorable", allow)
		else:
			hurtbox.monitoring = allow
			hurtbox.monitorable = allow
	if hurtbox_col:
		if deferred:
			hurtbox_col.set_deferred("disabled", not allow)
		else:
			hurtbox_col.disabled = not allow


func try_receive_shuriken_hit(damage: int = 1, hit_part: Node = null) -> int:
	## Protected strictly until the initial double-throw completes;
	## thereafter dies in strictly 1 player Shuriken hit.
	if not is_vulnerable_now():
		return -1
	return super.try_receive_shuriken_hit(damage, hit_part)


func take_hit(damage: int = 1) -> void:
	if not is_vulnerable_now():
		return
	super.take_hit(damage)


func _on_alive_respawn_reset() -> void:
	has_completed_first_double_throw = false
	throws_fired_this_cycle = 0
	_throw1_done = false
	_throw2_done = false
	_prep_pulse = 0.0
	_patrol_dir = facing_direction if facing_direction != 0 else -1
	velocity.x = 0.0
	_set_hitbox_active(false, true)
	_enter_patrol(patrol_cycle_duration + maxf(0.0, start_delay))
	_update_facing()


func _on_full_run_reset() -> void:
	total_throws_fired = 0
	_on_alive_respawn_reset()


func _player_in_range(player: Node2D) -> bool:
	if not player or not is_instance_valid(player) or _peace_timer > 0.0:
		return false
	var dx := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)
	return dx <= detection_range and dy <= vertical_aggro_tolerance


func _can_move_dir_safely(dir: int) -> bool:
	if dir == 0:
		return false
	if ledge_check and is_instance_valid(ledge_check):
		var old_x := ledge_check.position.x
		ledge_check.position.x = 15.0 * float(dir)
		ledge_check.force_raycast_update()
		var ok := ledge_check.is_colliding()
		ledge_check.position.x = old_x
		if not ok:
			return false
	return _can_step_in_direction(dir)


func _face_player(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		return
	var desired := 1 if player.global_position.x >= global_position.x else -1
	if desired != facing_direction:
		facing_direction = desired
		_update_facing()


func _compute_volley_dir(player: Node2D) -> Vector2:
	var dir_x := float(facing_direction if facing_direction != 0 else -1)
	if not elevated_aim_enabled or not player or not is_instance_valid(player):
		return Vector2(dir_x, 0.0)
	var diff := player.global_position - _get_throw_origin()
	if absf(diff.x) < 40.0:
		return Vector2(dir_x, 0.0)
	var max_rad := deg_to_rad(28.0)
	var ang := clampf(atan2(diff.y, absf(diff.x)), -max_rad, max_rad)
	return Vector2(cos(ang) * dir_x, sin(ang)).normalized()


func _spawn_double_projectile(shot_index: int) -> Area2D:
	if is_dead or not ENEMY_SHURIKEN_SCENE or not get_parent():
		return null
	var aim := _volley_dir if _volley_dir.length_squared() > 0.01 else Vector2(float(facing_direction), 0.0)
	var horiz := 1.0 if aim.x >= 0.0 else -1.0
	var y_off := 0.0 if shot_index == 1 else second_throw_y_offset
	var spawn_pos := _get_throw_origin() + Vector2(20.0 * horiz, y_off)
	if not _has_clear_throw_corridor(aim):
		return null
	var proj := ENEMY_SHURIKEN_SCENE.instantiate() as Area2D
	if not proj:
		return null
	var spd := first_shuriken_speed if shot_index == 1 else second_shuriken_speed
	if "speed" in proj:
		proj.speed = spd
	proj.scale = Vector2(1.18, 1.18) if shot_index == 1 else Vector2(1.26, 1.26)
	proj.set_meta("double_shuriken_index", shot_index)
	get_parent().add_child(proj)
	var sp := proj.get_node_or_null("Sprite2D") as Sprite2D
	if sp:
		# Visually distinguish 1st (crimson-scarlet) vs 2nd (bright amber-gold) hostile star!
		sp.modulate = Color(1.0, 0.34, 0.42, 1.0) if shot_index == 1 else Color(1.0, 0.86, 0.28, 1.0)
	if proj.has_method("setup"):
		proj.setup(aim, spawn_pos)
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")
	throws_fired_this_cycle += 1
	total_throws_fired += 1
	shuriken_thrown.emit(proj)
	throw_fired.emit(proj, shot_index)
	return proj


func _enter_patrol(dur: float) -> void:
	current_state = DoubleState.PATROL
	_state_timer = maxf(0.20, dur)
	_set_hitbox_active(is_vulnerable_now())
	if alert_icon:
		alert_icon.visible = false
	if sprite:
		sprite.modulate = Color.WHITE if has_completed_first_double_throw else Color(0.86, 0.88, 1.0, 0.94)
	_apply_pose(_tex_idle, 0.0)
	state_changed.emit(current_state)


func _enter_detect(player: Node2D) -> void:
	current_state = DoubleState.DETECT
	_state_timer = detect_duration
	velocity.x = 0.0
	_face_player(player)
	_set_hitbox_active(is_vulnerable_now())
	if sprite:
		sprite.modulate = Color(1.0, 0.92, 0.86, 1.0) if has_completed_first_double_throw else Color(0.90, 0.90, 1.0, 0.96)
	_apply_pose(_tex_idle, 0.0)
	state_changed.emit(current_state)


func _enter_prepare(player: Node2D) -> void:
	current_state = DoubleState.PREPARE
	_state_timer = prepare_duration
	_prep_pulse = 0.0
	throws_fired_this_cycle = 0
	_throw1_done = false
	_throw2_done = false
	velocity.x = 0.0
	_face_player(player)
	_volley_dir = _compute_volley_dir(player)
	_set_hitbox_active(is_vulnerable_now())
	_apply_pose(_tex_prep, 0.0)
	state_changed.emit(current_state)


func _enter_throw_1() -> void:
	current_state = DoubleState.THROW_1
	_state_timer = throw1_duration
	velocity.x = 0.0
	_set_hitbox_active(is_vulnerable_now())
	if sprite:
		sprite.modulate = Color.WHITE
	_apply_pose(_tex_throw1, 2.0)
	if not _throw1_done:
		_throw1_done = true
		_spawn_double_projectile(1)
	state_changed.emit(current_state)


func _enter_interval() -> void:
	current_state = DoubleState.INTERVAL
	_state_timer = double_throw_interval
	_prep_pulse = 0.0
	velocity.x = 0.0
	_set_hitbox_active(is_vulnerable_now())
	# Keep rear gold star visibly cocked back during the deliberate interval!
	_apply_pose(_tex_throw1, 2.0)
	state_changed.emit(current_state)


func _enter_throw_2() -> void:
	current_state = DoubleState.THROW_2
	_state_timer = throw2_duration
	velocity.x = 0.0
	_apply_pose(_tex_throw2, 2.0)
	if not _throw2_done:
		_throw2_done = true
		_spawn_double_projectile(2)
	if not has_completed_first_double_throw:
		has_completed_first_double_throw = true
		first_double_throw_completed.emit(self)
	_set_hitbox_active(is_vulnerable_now())
	if sprite:
		sprite.modulate = Color.WHITE
	state_changed.emit(current_state)


func _enter_recover() -> void:
	current_state = DoubleState.RECOVER
	_state_timer = recover_duration
	velocity.x = 0.0
	_set_hitbox_active(is_vulnerable_now())
	if sprite:
		sprite.modulate = Color(1.0, 0.96, 0.92, 1.0)
	_apply_pose(_tex_recover, 0.0)
	state_changed.emit(current_state)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var on_floor_now := _tick_shared_timers(delta)
	_state_timer = maxf(0.0, _state_timer - delta)
	var player := _get_active_player()
	var in_range := _player_in_range(player)

	match current_state:
		DoubleState.PATROL:
			var off := global_position.x - _patrol_center_x
			if off >= patrol_distance or not _can_move_dir_safely(1):
				_patrol_dir = -1
			elif off <= -patrol_distance or not _can_move_dir_safely(-1):
				_patrol_dir = 1
			if _patrol_dir != 0 and on_floor_now and _can_move_dir_safely(_patrol_dir) and not is_on_wall():
				velocity.x = float(_patrol_dir) * patrol_speed
				facing_direction = _patrol_dir
				_update_facing()
				_walk_timer += delta
				if _walk_timer >= 0.11:
					_walk_timer = 0.0
					_walk_frame = 2 if _walk_frame == 1 else 1
				_apply_pose(_tex_walk2 if _walk_frame == 2 else _tex_walk1, 0.0)
			else:
				velocity.x = 0.0
				_apply_pose(_tex_idle, 0.0)
			if _state_timer <= 0.0:
				if in_range:
					_enter_detect(player)
				else:
					_enter_patrol(patrol_cycle_duration)

		DoubleState.DETECT:
			velocity.x = 0.0
			_face_player(player)
			if _state_timer <= 0.0:
				if in_range:
					_enter_prepare(player)
				else:
					_enter_patrol(patrol_cycle_duration)

		DoubleState.PREPARE:
			velocity.x = 0.0
			_prep_pulse += delta
			if sprite:
				var glow := 0.86 + 0.14 * sin(_prep_pulse * 30.0)
				sprite.modulate = Color(1.0, glow, glow * 0.78, 1.0)
			if _state_timer <= 0.0:
				_enter_throw_1()

		DoubleState.THROW_1:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_enter_interval()

		DoubleState.INTERVAL:
			velocity.x = 0.0
			_prep_pulse += delta
			if sprite:
				var g2 := 0.88 + 0.12 * sin(_prep_pulse * 36.0)
				sprite.modulate = Color(1.0, g2, 0.66, 1.0)
			if _state_timer <= 0.0:
				_enter_throw_2()

		DoubleState.THROW_2:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_enter_recover()

		DoubleState.RECOVER:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_enter_patrol(patrol_cycle_duration)

	_finalize_enemy_movement(delta)


func advance_state_for_test(target_state: DoubleState, player: Node2D = null) -> void:
	match target_state:
		DoubleState.PATROL:
			_enter_patrol(patrol_cycle_duration)
		DoubleState.DETECT:
			_enter_detect(player)
		DoubleState.PREPARE:
			_enter_prepare(player)
		DoubleState.THROW_1:
			_enter_throw_1()
		DoubleState.INTERVAL:
			_enter_interval()
		DoubleState.THROW_2:
			_enter_throw_2()
		DoubleState.RECOVER:
			_enter_recover()
