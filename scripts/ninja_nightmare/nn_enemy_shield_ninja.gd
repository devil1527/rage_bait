class_name NinjaEnemyShieldNinja
extends NinjaEnemyBase

## World 3 Shield Ninja (Tate-Shinobi) for Ninja Nightmare (Stage 11: Shield Ninja).
## Carries a physical full-height iron tower shield that blocks frontal Shurikens.
## Blocked Shurikens are permanently consumed (return 0 -> no refund).
## Exposed hits during OPENING / ATTACKING / early RECOVERING, OR flanking hits
## from behind the shield, defeat the Shield Ninja in strictly 1 hit.
## Uses NO rush attacks and NO predicted movement/charge arrows — communicates intent
## strictly through posture, shield placement, and glowing weak-point animation.

signal state_changed(new_state: int)
signal shuriken_blocked(enemy: NinjaEnemyShieldNinja)

enum ShieldState {
	GUARDING = 0,
	DETECTING = 1,
	REPOSITIONING = 2,
	OPENING = 3,
	ATTACKING = 4,
	RECOVERING = 5,
}

@export var guard_duration: float = 0.64
@export var guard_patrol_speed: float = 102.0
@export var guard_patrol_enabled: bool = true
@export var detect_duration: float = 0.16
@export var reposition_duration: float = 0.46
@export var reposition_speed: float = 162.0
@export var preferred_range: float = 200.0
@export var open_duration: float = 0.66
@export var attack_duration: float = 0.36
@export var throw_release_delay: float = 0.10
@export var recover_duration: float = 0.28
@export var turn_delay: float = 0.28
@export var cycle_delay: float = 0.0
@export var patrol_distance: float = 78.0
@export var elevated_aim_enabled: bool = false
@export var track_player_in_guard: bool = true

var current_state: ShieldState = ShieldState.GUARDING
var blocked_count: int = 0

var _state_timer: float = 0.0
var _turn_timer: float = 0.0
var _pending_facing: int = 0
var _attack_has_fired: bool = false
var _move_timer: float = 0.0
var _walk_frame: int = 1
var _patrol_dir: int = -1
var _shield_open: bool = false

var _tex_guard: Texture2D
var _tex_move1: Texture2D
var _tex_move2: Texture2D
var _tex_opening: Texture2D
var _tex_attack: Texture2D
var _tex_recover: Texture2D

@onready var shield_front: Area2D = get_node_or_null("ShieldFront")
@onready var shield_col: CollisionShape2D = get_node_or_null("ShieldFront/CollisionShape2D")


func _ready() -> void:
	throw_enabled = false
	jump_enabled = false
	allow_airborne_throw = false
	allow_diagonal_aim = elevated_aim_enabled
	if not use_custom_combat_stats:
		detection_range = 370.0
		vertical_aggro_tolerance = 120.0
		shuriken_speed = 276.0
	super._ready()
	_patrol_dir = facing_direction if facing_direction != 0 else -1

	_tex_guard = load("res://assets/sprites/nn_shield_ninja_guard.png")
	_tex_move1 = load("res://assets/sprites/nn_shield_ninja_move_1.png")
	_tex_move2 = load("res://assets/sprites/nn_shield_ninja_move_2.png")
	_tex_opening = load("res://assets/sprites/nn_shield_ninja_opening.png")
	_tex_attack = load("res://assets/sprites/nn_shield_ninja_attack.png")
	_tex_recover = load("res://assets/sprites/nn_shield_ninja_recover.png")

	_enter_guarding(guard_duration + maxf(0.0, cycle_delay))
	_update_facing()


func get_state_name() -> String:
	match current_state:
		ShieldState.GUARDING: return "GUARDING"
		ShieldState.DETECTING: return "DETECTING"
		ShieldState.REPOSITIONING: return "REPOSITIONING"
		ShieldState.OPENING: return "OPENING"
		ShieldState.ATTACKING: return "ATTACKING"
		ShieldState.RECOVERING: return "RECOVERING"
	return "GUARDING"


func is_shield_blocking() -> bool:
	return (not is_dead) and (not _shield_open)


func _set_shield_active(active: bool, deferred: bool = false) -> void:
	_shield_open = not active
	var allow := active and not is_dead
	if shield_front:
		shield_front.collision_layer = _base_hurt_layer if allow else 0
		if deferred:
			shield_front.set_deferred("monitoring", allow)
			shield_front.set_deferred("monitorable", allow)
		else:
			shield_front.monitoring = allow
			shield_front.monitorable = allow
	if shield_col:
		if deferred:
			shield_col.set_deferred("disabled", not allow)
		else:
			shield_col.disabled = not allow


func _update_facing() -> void:
	super._update_facing()
	if shield_front:
		shield_front.position = Vector2(12.0 * float(facing_direction), 0.0)
	if hurtbox:
		hurtbox.position = Vector2(-2.0 * float(facing_direction), 1.0)


func _is_frontal_projectile_hitting_shield() -> bool:
	var tree := get_tree()
	if not tree:
		return false
	var closest_dir_x := 0.0
	var closest_dist := 60.0
	for proj in tree.get_nodes_in_group("nn_player_projectiles"):
		if not is_instance_valid(proj) or not (proj is Node2D):
			continue
		var d := (proj as Node2D).global_position.distance_to(global_position)
		if d < closest_dist and "direction" in proj:
			closest_dist = d
			closest_dir_x = (proj.direction as Vector2).x
	if closest_dir_x == 0.0:
		return false
	# Projectile moving opposite to our facing_direction approaches from the FRONT (into the shield)
	return (closest_dir_x * float(facing_direction)) < 0.0


func try_receive_shuriken_hit(damage: int = 1, hit_part: Node = null) -> int:
	## 1 = killed in 1 hit (exposed opening OR flanked from behind shield),
	## 0 = blocked by active frontal tower shield (Shuriken permanently consumed),
	## -1 = already dead.
	if is_dead:
		return -1
	if not is_shield_blocking():
		take_hit(damage)
		return 1
	if hit_part == shield_front or (hit_part == hurtbox and _is_frontal_projectile_hitting_shield()) or (hit_part == self and _is_frontal_projectile_hitting_shield()):
		blocked_count += 1
		_flash_shield_block()
		shuriken_blocked.emit(self)
		return 0
	# Flanked from behind the shield (hit Hurtbox from rear / exposed back)!
	take_hit(damage)
	return 1


func take_hit(damage: int = 1) -> void:
	if is_dead:
		return
	_set_shield_active(false, true)
	super.take_hit(damage)


func _flash_shield_block() -> void:
	if AudioManager:
		AudioManager.play_sfx("dry_fire")
	if sprite:
		sprite.modulate = Color(0.84, 0.94, 1.0, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.14)
	# Metallic spark cross-burst right on the shield face (no movement arrow!)
	var parent_node := get_parent()
	if parent_node and is_inside_tree():
		var fx := float(facing_direction)
		var spark_pos := global_position + Vector2(14.0 * fx, -1.0)
		var burst := Line2D.new()
		burst.z_index = 5
		burst.width = 2.4
		burst.default_color = Color(0.92, 0.96, 1.0, 0.95)
		burst.global_position = spark_pos
		burst.points = PackedVector2Array([
			Vector2(-8, -8), Vector2(8, 8), Vector2(0, 0), Vector2(-8, 8), Vector2(8, -8),
		])
		parent_node.add_child(burst)
		var btw := parent_node.create_tween()
		btw.tween_property(burst, "scale", Vector2(1.9, 1.9), 0.18)
		btw.parallel().tween_property(burst, "modulate:a", 0.0, 0.18)
		btw.tween_callback(burst.queue_free)

		var lbl := Label.new()
		lbl.z_index = 6
		lbl.text = "BLOCKED"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0, 1.0))
		lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.08, 0.95))
		lbl.add_theme_constant_override("outline_size", 3)
		lbl.global_position = global_position + Vector2(-32.0, -44.0)
		lbl.size = Vector2(64.0, 16.0)
		parent_node.add_child(lbl)
		var ltw := parent_node.create_tween()
		ltw.tween_property(lbl, "global_position:y", lbl.global_position.y - 20.0, 0.55)
		ltw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.55)
		ltw.tween_callback(lbl.queue_free)


func _on_alive_respawn_reset() -> void:
	_turn_timer = 0.0
	_pending_facing = 0
	_attack_has_fired = false
	_patrol_dir = facing_direction if facing_direction != 0 else -1
	velocity.x = 0.0
	_enter_guarding(guard_duration + maxf(0.0, cycle_delay))
	_update_facing()


func _on_full_run_reset() -> void:
	blocked_count = 0
	if shield_front:
		shield_front.collision_layer = _base_hurt_layer
		shield_front.collision_mask = _base_hurt_mask
	if shield_col:
		shield_col.set_deferred("disabled", false)
	_on_alive_respawn_reset()


func _enter_guarding(dur: float) -> void:
	current_state = ShieldState.GUARDING
	_state_timer = maxf(0.25, dur)
	_attack_has_fired = false
	velocity.x = 0.0
	_set_shield_active(true)
	if alert_icon:
		alert_icon.visible = false
	if sprite and _tex_guard:
		sprite.texture = _tex_guard
	state_changed.emit(current_state)


func _enter_detecting() -> void:
	current_state = ShieldState.DETECTING
	_state_timer = detect_duration
	velocity.x = 0.0
	_set_shield_active(true)
	if sprite and _tex_guard:
		sprite.texture = _tex_guard
		sprite.modulate = Color(1.0, 0.90, 0.92, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.18)
	if alert_icon:
		alert_icon.visible = false
	state_changed.emit(current_state)


func _enter_repositioning() -> void:
	current_state = ShieldState.REPOSITIONING
	_state_timer = reposition_duration
	_set_shield_active(true)
	if alert_icon:
		alert_icon.visible = false
	state_changed.emit(current_state)


func _enter_opening(player: Node2D) -> void:
	current_state = ShieldState.OPENING
	_state_timer = open_duration
	_attack_has_fired = false
	velocity.x = 0.0
	if player and is_instance_valid(player):
		facing_direction = 1 if player.global_position.x >= global_position.x else -1
		_update_facing()
	_set_shield_active(false)
	if alert_icon:
		alert_icon.visible = false
	if sprite and _tex_opening:
		sprite.texture = _tex_opening
	state_changed.emit(current_state)


func _enter_attacking() -> void:
	current_state = ShieldState.ATTACKING
	_state_timer = attack_duration
	_attack_has_fired = false
	velocity.x = 0.0
	_set_shield_active(false)
	if alert_icon:
		alert_icon.visible = false
	if sprite and _tex_attack:
		sprite.texture = _tex_attack
	state_changed.emit(current_state)


func _enter_recovering() -> void:
	current_state = ShieldState.RECOVERING
	_state_timer = recover_duration
	velocity.x = 0.0
	# First half of recovery remains exposed while raising the heavy shield back up
	_set_shield_active(false)
	if alert_icon:
		alert_icon.visible = false
	if sprite and _tex_recover:
		sprite.texture = _tex_recover
	state_changed.emit(current_state)


func _player_in_range(player: Node2D) -> bool:
	if not player or not is_instance_valid(player) or _peace_timer > 0.0:
		return false
	var dx := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)
	return dx <= detection_range and dy <= vertical_aggro_tolerance


func _step_shield_turn_toward(player: Node2D, delta: float) -> void:
	if not track_player_in_guard or not player or not is_instance_valid(player):
		_turn_timer = 0.0
		_pending_facing = 0
		return
	var desired := 1 if player.global_position.x >= global_position.x else -1
	if desired == facing_direction:
		_turn_timer = 0.0
		_pending_facing = 0
		return
	# Deliberate heavy-shield turn delay rewards jumping behind for a fair backstab!
	if _pending_facing != desired:
		_pending_facing = desired
		_turn_timer = turn_delay
	else:
		_turn_timer -= delta
		if _turn_timer <= 0.0:
			facing_direction = desired
			_pending_facing = 0
			_update_facing()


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


func _compute_shield_aim(player: Node2D) -> Vector2:
	var dir_x := float(facing_direction)
	if not elevated_aim_enabled or not player or not is_instance_valid(player):
		return Vector2(dir_x, 0.0)
	var diff := player.global_position - _get_throw_origin()
	if absf(diff.x) < 36.0:
		return Vector2(dir_x, 0.0)
	var max_rad := deg_to_rad(28.0)
	var ang := clampf(atan2(diff.y, absf(diff.x)), -max_rad, max_rad)
	return Vector2(cos(ang) * dir_x, sin(ang)).normalized()


func _step_shield_walk_visual(delta: float, is_moving: bool) -> void:
	if not sprite:
		return
	if is_moving:
		_move_timer += delta
		if _move_timer >= 0.10:
			_move_timer = 0.0
			_walk_frame = 2 if _walk_frame == 1 else 1
		sprite.texture = _tex_move2 if _walk_frame == 2 else _tex_move1
	elif _tex_guard:
		sprite.texture = _tex_guard


func _choose_active_guard_dir(player: Node2D, in_range: bool) -> int:
	if not guard_patrol_enabled:
		return 0
	var off := global_position.x - _patrol_center_x
	if in_range and player and is_instance_valid(player):
		var dx := player.global_position.x - global_position.x
		var dist := absf(dx)
		var move_dir := 0
		if dist > preferred_range + 20.0:
			move_dir = 1 if dx >= 0.0 else -1
		elif dist < preferred_range - 40.0:
			move_dir = -1 if dx >= 0.0 else 1
		else:
			# Active guard pacing keeps the shield mobile instead of freezing in place
			move_dir = _patrol_dir
		if move_dir > 0 and (off >= patrol_distance or not _can_move_dir_safely(1)):
			_patrol_dir = -1
			move_dir = -1 if (off > -patrol_distance and _can_move_dir_safely(-1)) else 0
		elif move_dir < 0 and (off <= -patrol_distance or not _can_move_dir_safely(-1)):
			_patrol_dir = 1
			move_dir = 1 if (off < patrol_distance and _can_move_dir_safely(1)) else 0
		return move_dir

	# Patrol back and forth actively with shield raised while scanning for the player
	if off >= patrol_distance or not _can_move_dir_safely(1):
		_patrol_dir = -1
	elif off <= -patrol_distance or not _can_move_dir_safely(-1):
		_patrol_dir = 1
	if _patrol_dir != 0 and _can_move_dir_safely(_patrol_dir):
		return _patrol_dir
	return 0


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var on_floor_now := _tick_shared_timers(delta)
	_state_timer = maxf(0.0, _state_timer - delta)
	var player := _get_active_player()
	var in_range := _player_in_range(player)
	var moving_with_shield := false

	match current_state:
		ShieldState.GUARDING:
			if in_range:
				_step_shield_turn_toward(player, delta)
			var g_dir := _choose_active_guard_dir(player, in_range)
			if g_dir != 0 and on_floor_now and _can_move_dir_safely(g_dir) and not is_on_wall():
				velocity.x = float(g_dir) * guard_patrol_speed
				moving_with_shield = true
				# When player is out of range, face patrol direction; in range, _step_shield_turn_toward owns shield facing
				if not in_range and facing_direction != g_dir:
					facing_direction = g_dir
					_update_facing()
			else:
				velocity.x = 0.0
			_step_shield_walk_visual(delta, moving_with_shield)
			if _state_timer <= 0.0 and in_range:
				_enter_detecting()
			elif _state_timer <= 0.0:
				_enter_guarding(guard_duration)

		ShieldState.DETECTING:
			velocity.x = 0.0
			if in_range:
				_step_shield_turn_toward(player, delta)
			if _state_timer <= 0.0:
				if in_range:
					_enter_repositioning()
				else:
					_enter_guarding(guard_duration)

		ShieldState.REPOSITIONING:
			if in_range and player and is_instance_valid(player):
				_step_shield_turn_toward(player, delta)
				var dx := player.global_position.x - global_position.x
				var dist := absf(dx)
				var move_dir := 0
				if dist > preferred_range + 18.0:
					move_dir = 1 if dx >= 0.0 else -1
				elif dist < preferred_range - 40.0:
					move_dir = -1 if dx >= 0.0 else 1
				var off := global_position.x - _patrol_center_x
				if move_dir > 0 and off >= patrol_distance:
					move_dir = 0
				elif move_dir < 0 and off <= -patrol_distance:
					move_dir = 0
				if move_dir != 0 and on_floor_now and _can_move_dir_safely(move_dir) and not is_on_wall():
					velocity.x = float(move_dir) * reposition_speed
					moving_with_shield = true
				else:
					velocity.x = 0.0
				_step_shield_walk_visual(delta, moving_with_shield)
			else:
				velocity.x = 0.0
				_step_shield_walk_visual(delta, false)
			if _state_timer <= 0.0:
				if in_range:
					_enter_opening(player)
				else:
					_enter_guarding(guard_duration)

		ShieldState.OPENING:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_enter_attacking()

		ShieldState.ATTACKING:
			velocity.x = 0.0
			if not _attack_has_fired and (attack_duration - _state_timer) >= throw_release_delay:
				_attack_has_fired = true
				var aim := _compute_shield_aim(player)
				if _has_clear_throw_corridor(aim):
					_fire_enemy_shuriken(aim)
			if _state_timer <= 0.0:
				_enter_recovering()

		ShieldState.RECOVERING:
			velocity.x = 0.0
			# Shield snaps back to active guard for the final half of recovery
			if _state_timer <= recover_duration * 0.5 and _shield_open:
				_set_shield_active(true)
				if sprite and _tex_guard:
					sprite.texture = _tex_guard
			if _state_timer <= 0.0:
				_enter_guarding(guard_duration)

	_finalize_enemy_movement(delta)
	if sprite and current_state == ShieldState.DETECTING:
		if _tex_guard and sprite.texture != _tex_guard:
			sprite.texture = _tex_guard


# Deterministic synchronous helper for focused unit tests alongside real physics stepping
func advance_state_for_test(target_state: ShieldState, player: Node2D = null) -> void:
	match target_state:
		ShieldState.GUARDING:
			_enter_guarding(guard_duration)
		ShieldState.DETECTING:
			_enter_detecting()
		ShieldState.REPOSITIONING:
			_enter_repositioning()
		ShieldState.OPENING:
			_enter_opening(player)
		ShieldState.ATTACKING:
			_enter_attacking()
		ShieldState.RECOVERING:
			_enter_recovering()
