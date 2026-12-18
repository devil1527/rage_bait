class_name NinjaEnemySpearNinja
extends NinjaEnemyBase

## World 3 Spear Ninja (Yari-Shinobi) for Ninja Nightmare (Stage 13+).
## Original horned-kabuto imperial pikeman carrying a long crimson-tasseled yari spear.
## State machine:
##   PATROL -> DETECT -> REPOSITION -> PREPARE_THRUST -> THRUST -> RECOVER -> PATROL
##                                  \-> PREPARE_SWEEP  -> SWEEP  -> RECOVER -> PATROL
## Combat rules:
## - Strictly 1-hit Shuriken kill (no armor, no shield, no multi-hit HP).
## - Zero movement-direction arrows / zero ChargeTelegraph indicators.
## - Long-reaching horizontal THRUST and wide sweeping SWEEP use clearly readable
##   preparation postures and glint cues, with active Layer-4 SpearHitbox enabled ONLY
##   during THRUST and SWEEP. Avoidable via normal movement or double jump.
## - Tactical REPOSITION keeps the Spear Ninja at effective spear-control distance
##   while strictly contained within its assigned platform boundaries.

signal state_changed(new_state: int)
signal spear_attack_started(attack_kind: String)

enum SpearState {
	PATROL = 0,
	DETECT = 1,
	REPOSITION = 2,
	PREPARE_THRUST = 3,
	THRUST = 4,
	PREPARE_SWEEP = 5,
	SWEEP = 6,
	RECOVER = 7,
}

enum AttackPattern {
	THRUST_ONLY = 0,
	SWEEP_ONLY = 1,
	MIXED = 2,
}

@export_enum("THRUST_ONLY", "SWEEP_ONLY", "MIXED") var attack_pattern: int = AttackPattern.MIXED
@export var patrol_speed: float = 118.0
@export var reposition_speed: float = 148.0
@export var patrol_distance: float = 112.0
@export var preferred_range: float = 112.0
@export var thrust_trigger_range: float = 175.0
@export var sweep_trigger_range: float = 128.0
@export var thrust_lunge_speed: float = 112.0
@export var detect_duration: float = 0.18
@export var reposition_duration: float = 0.42
@export var prep_thrust_duration: float = 0.46
@export var thrust_duration: float = 0.28
@export var prep_sweep_duration: float = 0.52
@export var sweep_duration: float = 0.34
@export var recover_duration: float = 0.56
@export var start_delay: float = 0.0

var current_state: SpearState = SpearState.PATROL
var last_attack_kind: String = ""
var thrust_count: int = 0
var sweep_count: int = 0

var _state_timer: float = 0.0
var _patrol_dir: int = -1
var _walk_timer: float = 0.0
var _walk_frame: int = 1
var _spear_active: bool = false
var _last_mixed_was_sweep: bool = false
var _prep_pulse: float = 0.0

var _tex_idle: Texture2D
var _tex_walk1: Texture2D
var _tex_walk2: Texture2D
var _tex_prep_thrust: Texture2D
var _tex_thrust: Texture2D
var _tex_prep_sweep: Texture2D
var _tex_sweep: Texture2D
var _tex_recover: Texture2D

@onready var spear_hitbox: Area2D = get_node_or_null("SpearHitbox")
@onready var spear_col: CollisionShape2D = get_node_or_null("SpearHitbox/CollisionShape2D")
@onready var spear_flash: Line2D = get_node_or_null("SpearFlash")


func _ready() -> void:
	throw_enabled = false
	jump_enabled = false
	allow_airborne_throw = false
	allow_diagonal_aim = false
	if not use_custom_combat_stats:
		detection_range = 340.0
		vertical_aggro_tolerance = 105.0
	super._ready()
	_patrol_dir = facing_direction if facing_direction != 0 else -1

	_tex_idle = load("res://assets/sprites/nn_spear_ninja_idle.png")
	_tex_walk1 = load("res://assets/sprites/nn_spear_ninja_walk_1.png")
	_tex_walk2 = load("res://assets/sprites/nn_spear_ninja_walk_2.png")
	_tex_prep_thrust = load("res://assets/sprites/nn_spear_ninja_prep_thrust.png")
	_tex_thrust = load("res://assets/sprites/nn_spear_ninja_thrust.png")
	_tex_prep_sweep = load("res://assets/sprites/nn_spear_ninja_prep_sweep.png")
	_tex_sweep = load("res://assets/sprites/nn_spear_ninja_sweep.png")
	_tex_recover = load("res://assets/sprites/nn_spear_ninja_recover.png")

	if spear_col and spear_col.shape:
		spear_col.shape = spear_col.shape.duplicate()
	_set_spear_hitbox_active(false, "none")
	_enter_patrol(0.45 + maxf(0.0, start_delay))
	_update_facing()


func get_state_name() -> String:
	match current_state:
		SpearState.PATROL: return "PATROL"
		SpearState.DETECT: return "DETECT"
		SpearState.REPOSITION: return "REPOSITION"
		SpearState.PREPARE_THRUST: return "PREPARE_THRUST"
		SpearState.THRUST: return "THRUST"
		SpearState.PREPARE_SWEEP: return "PREPARE_SWEEP"
		SpearState.SWEEP: return "SWEEP"
		SpearState.RECOVER: return "RECOVER"
	return "PATROL"


func is_spear_hitbox_active() -> bool:
	return (not is_dead) and _spear_active


func _apply_sprite_pose(tex: Texture2D, off_x_right: float, off_y: float = 0.0) -> void:
	if not sprite:
		return
	if tex:
		sprite.texture = tex
	var fx := float(facing_direction if facing_direction != 0 else 1)
	sprite.offset = Vector2(off_x_right * fx, off_y)


func _update_facing() -> void:
	super._update_facing()
	if sprite and sprite.texture:
		var ox := 3.0
		var oy := 0.0
		if sprite.texture == _tex_prep_thrust:
			ox = 2.0
		elif sprite.texture == _tex_thrust:
			ox = 15.0
		elif sprite.texture == _tex_prep_sweep:
			ox = 3.0
			oy = -2.0
		elif sprite.texture == _tex_sweep:
			ox = 5.0
			oy = -2.0
		var fx := float(facing_direction if facing_direction != 0 else 1)
		sprite.offset = Vector2(ox * fx, oy)


func _set_spear_hitbox_active(active: bool, kind: String, deferred: bool = false) -> void:
	_spear_active = active and not is_dead
	var fx := float(facing_direction if facing_direction != 0 else 1)
	if spear_hitbox:
		spear_hitbox.collision_layer = 4 if _spear_active else 0
		if deferred:
			spear_hitbox.set_deferred("monitoring", _spear_active)
			spear_hitbox.set_deferred("monitorable", _spear_active)
		else:
			spear_hitbox.monitoring = _spear_active
			spear_hitbox.monitorable = _spear_active
	if spear_col:
		var rect := spear_col.shape as RectangleShape2D
		if rect:
			if kind == "thrust":
				rect.size = Vector2(58.0, 12.0)
				spear_hitbox.position = Vector2(38.0 * fx, 2.0)
			elif kind == "sweep":
				rect.size = Vector2(88.0, 22.0)
				spear_hitbox.position = Vector2(10.0 * fx, 4.0)
		if deferred:
			spear_col.set_deferred("disabled", not _spear_active)
		else:
			spear_col.disabled = not _spear_active
	if spear_flash:
		if _spear_active and kind == "thrust":
			spear_flash.visible = true
			spear_flash.default_color = Color(1.0, 0.42, 0.48, 0.90)
			spear_flash.width = 3.2
			spear_flash.points = PackedVector2Array([
				Vector2(14.0 * fx, 2.0),
				Vector2(64.0 * fx, 2.0),
			])
		elif _spear_active and kind == "sweep":
			spear_flash.visible = true
			spear_flash.default_color = Color(1.0, 0.62, 0.36, 0.88)
			spear_flash.width = 4.0
			spear_flash.points = PackedVector2Array([
				Vector2(-32.0 * fx, 10.0),
				Vector2(-10.0 * fx, -2.0),
				Vector2(18.0 * fx, -4.0),
				Vector2(42.0 * fx, 2.0),
				Vector2(54.0 * fx, 10.0),
			])
		else:
			spear_flash.visible = false


func take_hit(damage: int = 1) -> void:
	if is_dead:
		return
	_set_spear_hitbox_active(false, "none", true)
	super.take_hit(damage)


func _on_alive_respawn_reset() -> void:
	_patrol_dir = facing_direction if facing_direction != 0 else -1
	_last_mixed_was_sweep = false
	_prep_pulse = 0.0
	_set_spear_hitbox_active(false, "none", true)
	velocity.x = 0.0
	_enter_patrol(0.45 + maxf(0.0, start_delay))
	_update_facing()


func _on_full_run_reset() -> void:
	thrust_count = 0
	sweep_count = 0
	last_attack_kind = ""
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
		ledge_check.position.x = 16.0 * float(dir)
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


func _choose_next_attack(player: Node2D) -> SpearState:
	if attack_pattern == AttackPattern.THRUST_ONLY:
		return SpearState.PREPARE_THRUST
	if attack_pattern == AttackPattern.SWEEP_ONLY:
		return SpearState.PREPARE_SWEEP
	# MIXED tactical selection: close distance favors SWEEP, mid-range favors long THRUST, alternating cleanly
	var dist := absf(player.global_position.x - global_position.x) if (player and is_instance_valid(player)) else 120.0
	if dist <= 82.0:
		return SpearState.PREPARE_SWEEP if (not _last_mixed_was_sweep or dist < 56.0) else SpearState.PREPARE_THRUST
	if dist <= thrust_trigger_range:
		return SpearState.PREPARE_THRUST if _last_mixed_was_sweep else SpearState.PREPARE_SWEEP
	return SpearState.PREPARE_THRUST


func _enter_patrol(dur: float) -> void:
	current_state = SpearState.PATROL
	_state_timer = maxf(0.20, dur)
	_set_spear_hitbox_active(false, "none")
	if alert_icon:
		alert_icon.visible = false
	if sprite:
		sprite.modulate = Color.WHITE
	_apply_sprite_pose(_tex_idle, 3.0)
	state_changed.emit(current_state)


func _enter_detect(player: Node2D) -> void:
	current_state = SpearState.DETECT
	_state_timer = detect_duration
	velocity.x = 0.0
	_face_player(player)
	_set_spear_hitbox_active(false, "none")
	if sprite:
		sprite.modulate = Color(1.0, 0.92, 0.86, 1.0)
	_apply_sprite_pose(_tex_idle, 3.0)
	state_changed.emit(current_state)


func _enter_reposition() -> void:
	current_state = SpearState.REPOSITION
	_state_timer = reposition_duration
	_set_spear_hitbox_active(false, "none")
	if sprite:
		sprite.modulate = Color.WHITE
	state_changed.emit(current_state)


func _enter_prepare_thrust(player: Node2D) -> void:
	current_state = SpearState.PREPARE_THRUST
	_state_timer = prep_thrust_duration
	_prep_pulse = 0.0
	velocity.x = 0.0
	_face_player(player)
	_set_spear_hitbox_active(false, "none")
	_apply_sprite_pose(_tex_prep_thrust, 2.0)
	state_changed.emit(current_state)


func _enter_thrust() -> void:
	current_state = SpearState.THRUST
	_state_timer = thrust_duration
	last_attack_kind = "thrust"
	thrust_count += 1
	_last_mixed_was_sweep = false
	if sprite:
		sprite.modulate = Color.WHITE
	_apply_sprite_pose(_tex_thrust, 15.0)
	_set_spear_hitbox_active(true, "thrust")
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")
	spear_attack_started.emit("thrust")
	state_changed.emit(current_state)


func _enter_prepare_sweep(player: Node2D) -> void:
	current_state = SpearState.PREPARE_SWEEP
	_state_timer = prep_sweep_duration
	_prep_pulse = 0.0
	velocity.x = 0.0
	_face_player(player)
	_set_spear_hitbox_active(false, "none")
	_apply_sprite_pose(_tex_prep_sweep, 3.0, -2.0)
	state_changed.emit(current_state)


func _enter_sweep() -> void:
	current_state = SpearState.SWEEP
	_state_timer = sweep_duration
	last_attack_kind = "sweep"
	sweep_count += 1
	_last_mixed_was_sweep = true
	velocity.x = 0.0
	if sprite:
		sprite.modulate = Color.WHITE
	_apply_sprite_pose(_tex_sweep, 5.0, -2.0)
	_set_spear_hitbox_active(true, "sweep")
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")
	spear_attack_started.emit("sweep")
	state_changed.emit(current_state)


func _enter_recover() -> void:
	current_state = SpearState.RECOVER
	_state_timer = recover_duration
	velocity.x = 0.0
	_set_spear_hitbox_active(false, "none")
	if sprite:
		sprite.modulate = Color(0.95, 0.92, 0.94, 1.0)
	_apply_sprite_pose(_tex_recover, 3.0)
	state_changed.emit(current_state)


func _step_walk_visual(delta: float, moving: bool) -> void:
	if moving:
		_walk_timer += delta
		if _walk_timer >= 0.11:
			_walk_timer = 0.0
			_walk_frame = 2 if _walk_frame == 1 else 1
		_apply_sprite_pose(_tex_walk2 if _walk_frame == 2 else _tex_walk1, 3.0)
	else:
		_apply_sprite_pose(_tex_idle, 3.0)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var on_floor_now := _tick_shared_timers(delta)
	_state_timer = maxf(0.0, _state_timer - delta)
	var player := _get_active_player()
	var in_range := _player_in_range(player)

	match current_state:
		SpearState.PATROL:
			var off := global_position.x - _patrol_center_x
			if off >= patrol_distance or not _can_move_dir_safely(1):
				_patrol_dir = -1
			elif off <= -patrol_distance or not _can_move_dir_safely(-1):
				_patrol_dir = 1
			var moved := false
			if _patrol_dir != 0 and on_floor_now and _can_move_dir_safely(_patrol_dir) and not is_on_wall():
				velocity.x = float(_patrol_dir) * patrol_speed
				facing_direction = _patrol_dir
				_update_facing()
				moved = true
			else:
				velocity.x = 0.0
			_step_walk_visual(delta, moved)
			if _state_timer <= 0.0:
				if in_range:
					_enter_detect(player)
				else:
					_enter_patrol(0.45)

		SpearState.DETECT:
			velocity.x = 0.0
			_face_player(player)
			if _state_timer <= 0.0:
				if in_range:
					_enter_reposition()
				else:
					_enter_patrol(0.45)

		SpearState.REPOSITION:
			var moved := false
			if in_range and player and is_instance_valid(player):
				_face_player(player)
				var dx := player.global_position.x - global_position.x
				var dist := absf(dx)
				var desired_range := preferred_range
				if attack_pattern == AttackPattern.THRUST_ONLY:
					desired_range = 128.0
				elif attack_pattern == AttackPattern.SWEEP_ONLY:
					desired_range = 86.0
				var move_dir := 0
				if dist > desired_range + 22.0:
					move_dir = 1 if dx >= 0.0 else -1
				elif dist < maxf(46.0, desired_range - 34.0):
					move_dir = -1 if dx >= 0.0 else 1
				var off := global_position.x - _patrol_center_x
				if move_dir > 0 and off >= patrol_distance:
					move_dir = 0
				elif move_dir < 0 and off <= -patrol_distance:
					move_dir = 0
				if move_dir != 0 and on_floor_now and _can_move_dir_safely(move_dir) and not is_on_wall():
					velocity.x = float(move_dir) * reposition_speed
					moved = true
				else:
					velocity.x = 0.0
				_step_walk_visual(delta, moved)
				var in_strike_band := dist <= (thrust_trigger_range if attack_pattern != AttackPattern.SWEEP_ONLY else sweep_trigger_range)
				if _state_timer <= 0.0 or (in_strike_band and dist >= 44.0 and _state_timer <= reposition_duration * 0.45):
					var next_atk := _choose_next_attack(player)
					if next_atk == SpearState.PREPARE_SWEEP:
						_enter_prepare_sweep(player)
					else:
						_enter_prepare_thrust(player)
			else:
				velocity.x = 0.0
				_step_walk_visual(delta, false)
				if _state_timer <= 0.0:
					_enter_patrol(0.45)

		SpearState.PREPARE_THRUST:
			velocity.x = 0.0
			_prep_pulse += delta
			if sprite:
				var glow := 0.85 + 0.15 * sin(_prep_pulse * 32.0)
				sprite.modulate = Color(1.0, glow, glow * 0.78, 1.0)
			if _state_timer <= 0.0:
				_enter_thrust()

		SpearState.THRUST:
			if on_floor_now and _can_move_dir_safely(facing_direction) and not is_on_wall():
				velocity.x = float(facing_direction) * thrust_lunge_speed
			else:
				velocity.x = 0.0
			if _state_timer <= 0.0:
				_enter_recover()

		SpearState.PREPARE_SWEEP:
			velocity.x = 0.0
			_prep_pulse += delta
			if sprite:
				var sglow := 0.84 + 0.16 * sin(_prep_pulse * 28.0)
				sprite.modulate = Color(1.0, sglow * 0.88, sglow * 0.70, 1.0)
			if _state_timer <= 0.0:
				_enter_sweep()

		SpearState.SWEEP:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_enter_recover()

		SpearState.RECOVER:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				if in_range:
					_enter_reposition()
				else:
					_enter_patrol(0.45)

	_finalize_enemy_movement(delta)


func advance_state_for_test(target_state: SpearState, player: Node2D = null) -> void:
	match target_state:
		SpearState.PATROL:
			_enter_patrol(0.45)
		SpearState.DETECT:
			_enter_detect(player)
		SpearState.REPOSITION:
			_enter_reposition()
		SpearState.PREPARE_THRUST:
			_enter_prepare_thrust(player)
		SpearState.THRUST:
			_enter_thrust()
		SpearState.PREPARE_SWEEP:
			_enter_prepare_sweep(player)
		SpearState.SWEEP:
			_enter_sweep()
		SpearState.RECOVER:
			_enter_recover()
