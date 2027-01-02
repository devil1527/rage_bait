class_name ColPlayer
extends CharacterBody2D

## Small Devil Warrior — playable survival swordfighter for Castle of Lies (2D Side-Scrolling Arcade).
## Features responsive horizontal movement, coyote time, jump buffering, normal jump + strictly
## 1 mid-air double jump (reset on landing), active-window Shadow Blade melee swing (only weapon),
## instant 1-hit death upon touching enemies or traps, and zero shield or deflection mechanics.

signal player_died(cause: String)
signal jumped(is_double_jump: bool)
signal landed
signal blade_attacked
signal blade_hit_enemy(enemy: Node)

const TEX_IDLE: Texture2D = preload("res://assets/sprites/col_devil_idle.png")
const TEX_RUN_1: Texture2D = preload("res://assets/sprites/col_devil_run_1.png")
const TEX_RUN_2: Texture2D = preload("res://assets/sprites/col_devil_run_2.png")
const TEX_RUN_3: Texture2D = preload("res://assets/sprites/col_devil_run_3.png")
const TEX_RUN_4: Texture2D = preload("res://assets/sprites/col_devil_run_4.png")
const TEX_JUMP: Texture2D = preload("res://assets/sprites/col_devil_jump.png")
const TEX_DOUBLE_JUMP: Texture2D = preload("res://assets/sprites/col_devil_double_jump.png")
const TEX_FALL: Texture2D = preload("res://assets/sprites/col_devil_fall.png")
const TEX_ATTACK_1: Texture2D = preload("res://assets/sprites/col_devil_attack_1.png")
const TEX_ATTACK_2: Texture2D = preload("res://assets/sprites/col_devil_attack_2.png")
const TEX_HIT: Texture2D = preload("res://assets/sprites/col_devil_hit.png")
const TEX_DEATH: Texture2D = preload("res://assets/sprites/col_devil_death.png")

const RUN_FRAMES: Array[Texture2D] = [TEX_RUN_1, TEX_RUN_2, TEX_RUN_3, TEX_RUN_4]

const BASE_SPRITE_WIDTH: float = 44.0
const BLADE_WINDUP_DURATION: float = 0.045
const BLADE_ACTIVE_END_TIME: float = 0.165
const BLADE_ATTACK_DURATION: float = 0.21
const BLADE_ATTACK_COOLDOWN: float = 0.30
const BLADE_REACH_FORWARD: float = 54.0
const BLADE_REACH_BEHIND: float = 0.0
const BLADE_REACH_VERTICAL: float = 34.0
const DEATH_HIT_FLASH_DURATION: float = 0.11
const REVIVE_PROTECTION_DURATION: float = 1.5
const MIN_SAFE_ANCHOR_SPACING: float = 40.0
const MAX_SAFE_ANCHORS: int = 16

@export var move_speed: float = 248.0
@export var acceleration: float = 1800.0
@export var friction: float = 1950.0
@export var jump_velocity: float = -470.0
@export var double_jump_velocity: float = -440.0
@export var jump_cut_velocity: float = -165.0
@export var gravity: float = 1120.0
@export var coyote_time_duration: float = 0.14
@export var jump_buffer_duration: float = 0.12
@export var max_air_jumps: int = 1
@export var void_kill_y: float = 552.0
@export var revive_min_x: float = 48.0
@export var revive_max_x: float = 3300.0
@export var revive_min_y: float = 64.0
@export var revive_max_y: float = 472.0

var is_alive: bool = true
var is_dead: bool:
	get: return not is_alive
var input_disabled: bool = false
var facing_direction: int = 1
var air_jumps_remaining: int = 1
var last_death_cause: String = ""
var last_death_position: Vector2 = Vector2.ZERO
var is_revive_protected: bool = false

# Touch input latches (TouchButton action_name="" so zero duplicate triggers)
var touch_left: bool = false
var touch_right: bool = false
var touch_jump: bool = false
var touch_jump_just_pressed: bool = false
var touch_jump_just_released: bool = false
var touch_attack_just_pressed: bool = false

# Active-window Shadow Blade swing state
var is_attacking: bool = false
var _attack_elapsed: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _slash_arc_spawned: bool = false
var _hit_enemies_this_swing: Array[int] = []

var _death_hit_timer: float = 0.0
var _revive_protection_timer: float = 0.0
var _grounded_safety_timer: float = 0.0
var _safe_anchors: Array[Vector2] = []
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _double_jump_anim_timer: float = 0.0
var _land_anim_timer: float = 0.0
var _run_anim_timer: float = 0.0
var _run_frame_idx: int = 0
var _was_on_floor: bool = true
var _pre_move_y_vel: float = 0.0

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D")
@onready var hurtbox: Area2D = get_node_or_null("Hurtbox")
@onready var sword_hitbox: Area2D = get_node_or_null("SwordHitbox")
@onready var sword_shape: CollisionShape2D = get_node_or_null("SwordHitbox/CollisionShape2D")
@onready var camera: Camera2D = get_node_or_null("Camera2D")


func _ready() -> void:
	add_to_group("player")
	add_to_group("col_player")
	floor_snap_length = 10.0
	floor_stop_on_slope = true
	if hurtbox:
		if not hurtbox.area_entered.is_connected(_on_hurtbox_area_entered):
			hurtbox.area_entered.connect(_on_hurtbox_area_entered)
		if not hurtbox.body_entered.is_connected(_on_hurtbox_body_entered):
			hurtbox.body_entered.connect(_on_hurtbox_body_entered)
	reset_for_spawn(global_position)


func reset_for_spawn(spawn_pos: Vector2) -> void:
	_safe_anchors.clear()
	_restore_living_at_position(spawn_pos, 0.0, true)
	if is_inside_tree() and is_position_safe_for_rescue(spawn_pos):
		_push_safe_anchor(spawn_pos)


func revive_near_death(safe_position: Vector2 = Vector2.ZERO, protection_seconds: float = REVIVE_PROTECTION_DURATION) -> void:
	var target_pos: Vector2 = safe_position
	if target_pos == Vector2.ZERO:
		target_pos = get_safe_rescue_position_near(last_death_position)
	_restore_living_at_position(target_pos, protection_seconds, false)


func _restore_living_at_position(target_pos: Vector2, protection_seconds: float, reset_facing_flag: bool) -> void:
	global_position = target_pos
	velocity = Vector2.ZERO
	is_alive = true
	input_disabled = false
	if reset_facing_flag:
		facing_direction = 1
	air_jumps_remaining = max_air_jumps
	last_death_cause = ""
	is_attacking = false
	_attack_elapsed = 0.0
	_attack_cooldown_timer = 0.0
	_slash_arc_spawned = false
	_hit_enemies_this_swing.clear()
	_death_hit_timer = 0.0
	_grounded_safety_timer = 0.0
	_coyote_timer = coyote_time_duration
	_jump_buffer_timer = 0.0
	_double_jump_anim_timer = 0.0
	_land_anim_timer = 0.0
	_run_anim_timer = 0.0
	_run_frame_idx = 0
	_was_on_floor = true
	_pre_move_y_vel = 0.0
	clear_touch_inputs()
	_set_sword_hitbox_enabled(false)
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if sprite:
		_set_sprite_texture(TEX_IDLE)
		sprite.flip_h = (facing_direction < 0)
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
	if protection_seconds > 0.0:
		is_revive_protected = true
		_revive_protection_timer = protection_seconds
	else:
		is_revive_protected = false
		_revive_protection_timer = 0.0
	if camera:
		camera.reset_smoothing()


func clear_touch_inputs() -> void:
	touch_left = false
	touch_right = false
	touch_jump = false
	touch_jump_just_pressed = false
	touch_jump_just_released = false
	touch_attack_just_pressed = false
	_jump_buffer_timer = 0.0
	for act in ["move_left", "move_right", "jump", "col_attack"]:
		if InputMap.has_action(act) and Input.is_action_pressed(act):
			Input.action_release(act)


func _physics_process(delta: float) -> void:
	_process_combat_timers(delta)

	if not is_alive:
		touch_jump_just_pressed = false
		touch_jump_just_released = false
		touch_attack_just_pressed = false
		_death_hit_timer = maxf(0.0, _death_hit_timer - delta)
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.y += gravity * delta
		move_and_slide()
		if sprite:
			if _death_hit_timer > 0.0:
				_set_sprite_texture(TEX_HIT)
				sprite.modulate = Color(1.0, 0.85, 0.85, 1.0)
			else:
				_set_sprite_texture(TEX_DEATH)
				sprite.modulate = Color(1.0, 0.78, 0.82, 1.0)
		return

	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_double_jump_anim_timer = maxf(0.0, _double_jump_anim_timer - delta)
	_land_anim_timer = maxf(0.0, _land_anim_timer - delta)

	if is_on_floor():
		_coyote_timer = coyote_time_duration
		air_jumps_remaining = max_air_jumps
		if velocity.y > 0.0:
			velocity.y = 0.0
	else:
		velocity.y += gravity * delta
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if not input_disabled:
		_handle_input(delta)
	else:
		touch_jump_just_pressed = false
		touch_jump_just_released = false
		touch_attack_just_pressed = false
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	_pre_move_y_vel = velocity.y
	move_and_slide()

	if is_blade_hitbox_active():
		_process_active_sword_hitbox()

	var on_floor_now := is_on_floor()
	if on_floor_now:
		if not _was_on_floor and _pre_move_y_vel > 120.0:
			_land_anim_timer = 0.10
			if sprite:
				sprite.scale = Vector2(1.12, 0.88)
			if AudioManager and _pre_move_y_vel > 240.0:
				AudioManager.play_sfx("land")
			landed.emit()
		_coyote_timer = coyote_time_duration
		air_jumps_remaining = max_air_jumps
		_double_jump_anim_timer = 0.0
	_was_on_floor = on_floor_now

	if global_position.y > void_kill_y:
		die("Fell into castle chasm")
		return

	_process_revive_protection(delta)
	_check_and_record_safe_anchor(delta)
	_check_floor_collapse_contacts()
	_update_animation(delta)


func _handle_input(delta: float) -> void:
	var move_dir := 0.0
	if Input.is_action_pressed("move_left") or touch_left:
		move_dir -= 1.0
	if Input.is_action_pressed("move_right") or touch_right:
		move_dir += 1.0

	if move_dir != 0.0:
		velocity.x = move_toward(velocity.x, move_dir * move_speed, acceleration * delta)
		var next_facing := 1 if move_dir > 0.0 else -1
		if next_facing != facing_direction and not is_attacking:
			facing_direction = next_facing
			_update_facing()
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	# Shadow Blade close-range melee swing (unlimited usage, no overlapping button spam)
	var attack_pressed := Input.is_action_just_pressed("col_attack") or touch_attack_just_pressed
	touch_attack_just_pressed = false
	if attack_pressed:
		try_attack_blade()

	# Jump + strictly 1 Double Jump
	var jump_pressed := Input.is_action_just_pressed("jump") or touch_jump_just_pressed
	touch_jump_just_pressed = false
	if jump_pressed:
		_jump_buffer_timer = jump_buffer_duration

	if _jump_buffer_timer > 0.0:
		if is_on_floor() or _coyote_timer > 0.0:
			velocity.y = jump_velocity
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			_double_jump_anim_timer = 0.0
			if sprite:
				sprite.scale = Vector2(0.90, 1.12)
			if AudioManager:
				AudioManager.play_sfx("jump")
			jumped.emit(false)
		elif air_jumps_remaining > 0:
			air_jumps_remaining -= 1
			velocity.y = double_jump_velocity
			_jump_buffer_timer = 0.0
			_double_jump_anim_timer = 0.24
			if sprite:
				sprite.scale = Vector2(0.92, 1.12)
			_spawn_double_jump_puff()
			if AudioManager:
				AudioManager.play_sfx("col_double_jump")
			jumped.emit(true)

	# Variable jump height on early release
	var jump_released := Input.is_action_just_released("jump") or touch_jump_just_released
	touch_jump_just_released = false
	if jump_released and velocity.y < jump_cut_velocity:
		velocity.y = jump_cut_velocity


func try_attack_blade() -> bool:
	if not is_alive or input_disabled:
		return false
	# Block overlapping button presses while swing or recovery cooldown is active
	if is_attacking or _attack_cooldown_timer > 0.0:
		return false

	is_attacking = true
	_attack_elapsed = 0.0
	_attack_cooldown_timer = BLADE_ATTACK_COOLDOWN
	_slash_arc_spawned = false
	_hit_enemies_this_swing.clear()
	if sprite:
		_set_sprite_texture(TEX_ATTACK_1)
		sprite.scale = Vector2(1.06, 0.94)
	if AudioManager:
		AudioManager.play_sfx("col_blade_slash")
	blade_attacked.emit()
	return true


func is_blade_hitbox_active() -> bool:
	return is_alive and is_attacking and _attack_elapsed >= BLADE_WINDUP_DURATION and _attack_elapsed <= BLADE_ACTIVE_END_TIME


func get_sword_hitbox_rect() -> Rect2:
	var half_h := BLADE_REACH_VERTICAL
	var min_x := 0.0 if facing_direction > 0 else -BLADE_REACH_FORWARD
	var max_x := BLADE_REACH_FORWARD if facing_direction > 0 else 0.0
	return Rect2(global_position.x + min_x, global_position.y - half_h, max_x - min_x, half_h * 2.0)


func _process_combat_timers(delta: float) -> void:
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)

	if not is_attacking:
		_set_sword_hitbox_enabled(false)
		return

	_attack_elapsed += delta
	if _attack_elapsed >= BLADE_WINDUP_DURATION and not _slash_arc_spawned:
		_slash_arc_spawned = true
		_spawn_blade_slash_arc()

	_set_sword_hitbox_enabled(is_blade_hitbox_active())

	if _attack_elapsed >= BLADE_ATTACK_DURATION:
		is_attacking = false
		_attack_elapsed = 0.0
		_hit_enemies_this_swing.clear()
		_set_sword_hitbox_enabled(false)


func _set_sword_hitbox_enabled(enabled: bool) -> void:
	if sword_hitbox:
		sword_hitbox.set_deferred("monitoring", enabled)
		sword_hitbox.set_deferred("monitorable", enabled)
	if sword_shape:
		sword_shape.set_deferred("disabled", not enabled)
		sword_shape.set_deferred("position", Vector2(31.0 * float(facing_direction), 0.0))


func _process_active_sword_hitbox() -> int:
	if not is_blade_hitbox_active():
		return 0
	var tree := get_tree()
	if not tree:
		return 0
	var hits := 0
	for enemy in tree.get_nodes_in_group("col_enemies"):
		if not is_instance_valid(enemy) or not enemy.has_method("is_enemy_alive"):
			continue
		if enemy.has_method("is_targetable"):
			if not enemy.call("is_targetable"):
				continue
		elif not enemy.call("is_enemy_alive"):
			continue

		var eid := enemy.get_instance_id()
		if eid in _hit_enemies_this_swing:
			continue

		var overlaps_area := false
		if sword_hitbox and sword_hitbox.monitoring:
			for area in sword_hitbox.get_overlapping_areas():
				if area and (area == enemy or area.get_parent() == enemy):
					overlaps_area = true
					break

		if not overlaps_area and sword_shape and sword_shape.shape:
			var space := get_world_2d().direct_space_state if get_world_2d() else null
			if space:
				var q := PhysicsShapeQueryParameters2D.new()
				q.shape = sword_shape.shape
				q.transform = Transform2D(0.0, sword_hitbox.global_position + sword_shape.position)
				q.collision_mask = sword_hitbox.collision_mask
				q.collide_with_areas = true
				q.collide_with_bodies = false
				for hit_item in space.intersect_shape(q, 12):
					var area: Variant = hit_item.get("collider")
					if area is Area2D and (area == enemy or area.get_parent() == enemy):
						overlaps_area = true
						break

		var delta_vec := (enemy as Node2D).global_position - global_position
		var forward_dist := delta_vec.x * float(facing_direction)
		var in_melee_box := false
		if not (enemy is ColEnemyGargoyle):
			in_melee_box = (
				forward_dist >= -BLADE_REACH_BEHIND
				and forward_dist <= BLADE_REACH_FORWARD
				and absf(delta_vec.y) <= BLADE_REACH_VERTICAL
			)
		# Require real facing + close melee range; Gargoyle Hunter uses genuine Area2D SwordHitbox <-> Hurtbox overlap
		if (overlaps_area and forward_dist >= -4.0 and absf(delta_vec.y) <= BLADE_REACH_VERTICAL + 4.0) or in_melee_box:
			_hit_enemies_this_swing.append(eid)
			if enemy.has_method("is_vulnerable_to_blade") and not bool(enemy.call("is_vulnerable_to_blade")):
				if enemy.has_method("on_blocked_blade_hit"):
					enemy.call("on_blocked_blade_hit", facing_direction)
				else:
					if AudioManager:
						AudioManager.play_sfx("col_stone_clang")
				_spawn_stone_clang_sparks((enemy as Node2D).global_position)
				continue
			if enemy.has_method("take_blade_hit"):
				enemy.call("take_blade_hit", facing_direction)
			if AudioManager:
				AudioManager.play_sfx("col_blade_hit")
			_spawn_impact_sparks((enemy as Node2D).global_position)
			blade_hit_enemy.emit(enemy)
			hits += 1
	return hits


func die(cause: String = "Struck in the Castle") -> void:
	if not is_alive:
		return
	last_death_position = global_position
	is_alive = false
	input_disabled = true
	is_revive_protected = false
	_revive_protection_timer = 0.0
	last_death_cause = cause
	is_attacking = false
	_attack_elapsed = 0.0
	_attack_cooldown_timer = 0.0
	_hit_enemies_this_swing.clear()
	_death_hit_timer = DEATH_HIT_FLASH_DURATION
	clear_touch_inputs()
	_set_sword_hitbox_enabled(false)
	velocity = Vector2(-float(facing_direction) * 65.0, -195.0)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if sprite:
		_set_sprite_texture(TEX_HIT)
		sprite.scale = Vector2(1.12, 0.90)
		sprite.modulate = Color(1.0, 0.85, 0.85, 1.0)
	if AudioManager:
		AudioManager.play_sfx("death")
	player_died.emit(cause)


func disable_input() -> void:
	input_disabled = true
	clear_touch_inputs()
	velocity.x = 0.0


func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction < 0)
		if sprite.texture:
			_set_sprite_texture(sprite.texture)
	if sword_shape:
		sword_shape.position = Vector2(31.0 * float(facing_direction), 0.0)


func _set_sprite_texture(tex: Texture2D) -> void:
	if not sprite or not tex:
		return
	sprite.texture = tex
	var extra_w := float(tex.get_width()) - BASE_SPRITE_WIDTH
	sprite.offset.x = (extra_w * 0.5) * float(facing_direction) if extra_w > 0.5 else 0.0


func _update_animation(delta: float) -> void:
	if not sprite:
		return
	sprite.scale = sprite.scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))

	if is_attacking:
		_set_sprite_texture(TEX_ATTACK_1 if _attack_elapsed < BLADE_WINDUP_DURATION else TEX_ATTACK_2)
	elif _double_jump_anim_timer > 0.0:
		_set_sprite_texture(TEX_DOUBLE_JUMP)
	elif not is_on_floor():
		_set_sprite_texture(TEX_JUMP if velocity.y < 10.0 else TEX_FALL)
	elif absf(velocity.x) > 14.0:
		_run_anim_timer += delta * (absf(velocity.x) / move_speed) * 10.0
		if _run_anim_timer >= 1.0:
			_run_anim_timer = 0.0
			_run_frame_idx = (_run_anim_timer_next_idx())
		_set_sprite_texture(RUN_FRAMES[_run_frame_idx])
	else:
		_run_anim_timer = 0.0
		_run_frame_idx = 0
		_set_sprite_texture(TEX_IDLE)


func _run_anim_timer_next_idx() -> int:
	return (_run_frame_idx + 1) % RUN_FRAMES.size()


func _check_floor_collapse_contacts() -> void:
	if not is_on_floor():
		return
	for i in range(get_slide_collision_count()):
		var coll := get_slide_collision(i)
		if coll.get_normal().y < -0.7:
			var collider := coll.get_collider()
			if collider is ColCollapsingFloor:
				(collider as ColCollapsingFloor).trigger_collapse()


func _spawn_double_jump_puff() -> void:
	var parent_node := get_parent()
	if not parent_node:
		return
	var ring := Polygon2D.new()
	ring.polygon = PackedVector2Array([
		Vector2(-15, -2), Vector2(-6, -5), Vector2(6, -5), Vector2(15, -2),
		Vector2(11, 3), Vector2(0, 5), Vector2(-11, 3),
	])
	ring.color = Color(0.86, 0.34, 0.56, 0.78)
	ring.global_position = global_position + Vector2(0, 14)
	ring.z_index = 2
	parent_node.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2(1.48, 0.8), 0.22)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.22)
	tw.tween_callback(ring.queue_free)


func _spawn_blade_slash_arc() -> void:
	var parent_node := get_parent()
	if not parent_node:
		return
	var dir := float(facing_direction)

	# Outer fiery-violet cleave smear
	var outer := Polygon2D.new()
	outer.polygon = PackedVector2Array([
		Vector2(8 * dir, -20), Vector2(40 * dir, -10), Vector2(48 * dir, 0),
		Vector2(40 * dir, 12), Vector2(8 * dir, 18), Vector2(28 * dir, 1),
	])
	outer.color = Color(0.82, 0.30, 0.62, 0.78)
	outer.global_position = global_position
	outer.z_index = 5
	parent_node.add_child(outer)
	var tw1 := outer.create_tween()
	tw1.tween_property(outer, "scale", Vector2(1.22, 1.12), 0.14)
	tw1.parallel().tween_property(outer, "modulate:a", 0.0, 0.14)
	tw1.tween_callback(outer.queue_free)

	# Bright razor inner trail
	var inner := Polygon2D.new()
	inner.polygon = PackedVector2Array([
		Vector2(14 * dir, -14), Vector2(42 * dir, -5), Vector2(49 * dir, 0),
		Vector2(42 * dir, 7), Vector2(14 * dir, 12), Vector2(31 * dir, 0),
	])
	inner.color = Color(0.95, 0.84, 1.0, 0.92)
	inner.global_position = global_position
	inner.z_index = 6
	parent_node.add_child(inner)
	var tw2 := inner.create_tween()
	tw2.tween_property(inner, "scale", Vector2(1.16, 1.05), 0.11)
	tw2.parallel().tween_property(inner, "modulate:a", 0.0, 0.11)
	tw2.tween_callback(inner.queue_free)


func _spawn_impact_sparks(impact_pos: Vector2) -> void:
	var parent_node := get_parent()
	if not parent_node:
		return
	var spark := Polygon2D.new()
	spark.polygon = PackedVector2Array([
		Vector2(-12, -3), Vector2(-3, -12), Vector2(4, -4), Vector2(14, -10),
		Vector2(5, 0), Vector2(12, 10), Vector2(2, 4), Vector2(-6, 12),
	])
	spark.color = Color(1.0, 0.88, 0.56, 0.96)
	spark.global_position = impact_pos + Vector2(0, -4)
	spark.z_index = 7
	parent_node.add_child(spark)
	var tw := spark.create_tween()
	tw.tween_property(spark, "scale", Vector2(1.45, 1.45), 0.16)
	tw.parallel().tween_property(spark, "modulate:a", 0.0, 0.16)
	tw.tween_callback(spark.queue_free)


func _spawn_stone_clang_sparks(impact_pos: Vector2) -> void:
	var parent_node := get_parent()
	if not parent_node:
		return
	var spark := Polygon2D.new()
	spark.polygon = PackedVector2Array([
		Vector2(-10, -2), Vector2(-2, -10), Vector2(3, -3), Vector2(10, -8),
		Vector2(4, 0), Vector2(10, 8), Vector2(2, 3), Vector2(-5, 10),
	])
	spark.color = Color(0.68, 0.84, 1.0, 0.94)
	spark.global_position = impact_pos + Vector2(-float(facing_direction) * 6.0, -4.0)
	spark.z_index = 7
	parent_node.add_child(spark)
	var tw := spark.create_tween()
	tw.tween_property(spark, "scale", Vector2(1.25, 1.25), 0.14)
	tw.parallel().tween_property(spark, "modulate:a", 0.0, 0.14)
	tw.tween_callback(spark.queue_free)


func _process_revive_protection(delta: float) -> void:
	if _revive_protection_timer <= 0.0:
		is_revive_protected = false
		return
	_revive_protection_timer = maxf(0.0, _revive_protection_timer - delta)
	if _revive_protection_timer <= 0.0:
		is_revive_protected = false
		if sprite:
			sprite.modulate = Color.WHITE
		_check_post_protection_overlaps()
	elif sprite:
		sprite.modulate = Color(1.0, 1.0, 1.0, 0.42 if int(_revive_protection_timer * 16.0) % 2 == 0 else 0.95)


func _check_post_protection_overlaps() -> void:
	if not is_alive or is_revive_protected or not hurtbox:
		return
	for area in hurtbox.get_overlapping_areas():
		_on_hurtbox_area_entered(area)
		if not is_alive:
			return
	for body in hurtbox.get_overlapping_bodies():
		_on_hurtbox_body_entered(body)
		if not is_alive:
			return


func _check_and_record_safe_anchor(delta: float) -> void:
	if not is_alive or not is_on_floor():
		_grounded_safety_timer = 0.0
		return
	if get_floor_normal().y > -0.7:
		_grounded_safety_timer = 0.0
		return
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider is ColCollapsingFloor:
			_grounded_safety_timer = 0.0
			return
		if collider is Node and ((collider as Node).is_in_group("col_hazard") or (collider as Node).is_in_group("hazard")):
			_grounded_safety_timer = 0.0
			return

	_grounded_safety_timer += delta
	if _grounded_safety_timer >= 0.08 and is_position_safe_for_rescue(global_position):
		_push_safe_anchor(global_position)


func _push_safe_anchor(pos: Vector2) -> void:
	if not _safe_anchors.is_empty() and _safe_anchors.back().distance_to(pos) < MIN_SAFE_ANCHOR_SPACING:
		return
	_safe_anchors.append(pos)
	if _safe_anchors.size() > MAX_SAFE_ANCHORS:
		_safe_anchors.pop_front()


func is_position_safe_for_rescue(pos: Vector2) -> bool:
	if pos.y > revive_max_y or pos.y < revive_min_y:
		return false
	if pos.x < revive_min_x or pos.x > revive_max_x:
		return false

	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if space and collision_shape and collision_shape.shape:
		# 1. Must have permanent non-collapsing stone floor directly below
		var ray := PhysicsRayQueryParameters2D.create(pos, pos + Vector2(0.0, 42.0), 2)
		var ground_hit := space.intersect_ray(ray)
		if ground_hit.is_empty():
			return false
		var collider: Variant = ground_hit.get("collider")
		if collider is ColCollapsingFloor:
			return false
		if collider is Node and ((collider as Node).is_in_group("col_hazard") or (collider as Node).is_in_group("hazard")):
			return false
		var ground_y: float = ground_hit.get("position", Vector2.ZERO).y
		if ground_y - pos.y < 12.0 or ground_y - pos.y > 28.0:
			return false

		# 2. Must not intersect solid walls
		var test_shape := RectangleShape2D.new()
		var base_rect := collision_shape.shape as RectangleShape2D
		test_shape.size = (base_rect.size - Vector2(2.0, 4.0)) if base_rect else Vector2(16.0, 32.0)

		var shape_query := PhysicsShapeQueryParameters2D.new()
		shape_query.shape = test_shape
		shape_query.transform = Transform2D(0.0, pos + collision_shape.position - Vector2(0.0, 2.0))
		shape_query.collision_mask = 2
		shape_query.collide_with_areas = false
		shape_query.collide_with_bodies = true
		if not space.intersect_shape(shape_query, 1).is_empty():
			return false

		# 3. Must not intersect any emerged hazard / trap area
		shape_query.collision_mask = 20
		shape_query.collide_with_areas = true
		shape_query.collide_with_bodies = true
		if not space.intersect_shape(shape_query, 1).is_empty():
			return false

	# 4. Reject proximity to any floor spike trap (even hidden or active) or living targetable enemy
	var tree := get_tree()
	if tree:
		for trap in tree.get_nodes_in_group("col_spike_traps"):
			if is_instance_valid(trap) and trap is Node2D:
				if absf(trap.global_position.x - pos.x) <= 44.0 and absf(trap.global_position.y - pos.y) <= 52.0:
					return false
		for ctrap in tree.get_nodes_in_group("col_collapsing_floors"):
			if is_instance_valid(ctrap) and ctrap is Node2D:
				if absf(ctrap.global_position.x - pos.x) <= 56.0 and absf(ctrap.global_position.y - pos.y) <= 56.0:
					return false
		for enemy in tree.get_nodes_in_group("col_enemies"):
			if is_instance_valid(enemy) and enemy is Node2D:
				var targetable := true
				if enemy.has_method("is_targetable"):
					targetable = bool(enemy.call("is_targetable"))
				elif enemy.has_method("is_enemy_alive"):
					targetable = bool(enemy.call("is_enemy_alive"))
				if not targetable:
					continue
				if absf(enemy.global_position.x - pos.x) < 60.0 and absf(enemy.global_position.y - pos.y) < 56.0:
					return false
	return true


func get_safe_rescue_position_near(death_pos: Vector2) -> Vector2:
	# Priority 1: nearest previously visited verified safe foothold
	var best_anchor := Vector2.ZERO
	var best_dist := INF
	for i in range(_safe_anchors.size() - 1, -1, -1):
		var candidate := _safe_anchors[i]
		if is_position_safe_for_rescue(candidate):
			var d := candidate.distance_to(death_pos)
			if d < best_dist:
				best_dist = d
				best_anchor = candidate
	if best_anchor != Vector2.ZERO:
		return best_anchor

	# Priority 2: Probe nearby solid ledges snapped cleanly to stone floor surface
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	for dx in [0.0, -48.0, 48.0, -96.0, 96.0, -144.0, 144.0]:
		for base_y in [death_pos.y, 414.0, 278.0, 286.0]:
			var probe := Vector2(clampf(death_pos.x + dx, revive_min_x, revive_max_x), base_y)
			if space:
				var ray := PhysicsRayQueryParameters2D.create(probe - Vector2(0.0, 20.0), probe + Vector2(0.0, 48.0), 2)
				var hit := space.intersect_ray(ray)
				if not hit.is_empty():
					probe.y = hit.get("position", Vector2.ZERO).y - 18.0
			if is_position_safe_for_rescue(probe):
				return probe

	# Priority 3: Level SpawnPoint fallback
	if get_parent():
		var spawn_node := get_parent().get_node_or_null("SpawnPoint") as Node2D
		if spawn_node and is_position_safe_for_rescue(spawn_node.global_position):
			return spawn_node.global_position
		if spawn_node:
			return spawn_node.global_position
	return Vector2(148.0, 412.0)


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if not is_alive or is_revive_protected or not area:
		return
	if area.name == "Hurtbox":
		return
	if area.is_in_group("col_hazard") or area.is_in_group("hazard"):
		die("Hidden castle hazard")
		return
	var parent := area.get_parent()
	if parent and parent.is_in_group("col_enemies"):
		if not parent.has_method("is_targetable") or parent.call("is_targetable"):
			var cause := "Touched Castle Blade Soldier"
			if parent is ColEnemyGargoyle:
				cause = "Touched Gargoyle Hunter"
			elif parent is ColEnemyAssassin:
				cause = "Touched Shadow Assassin"
			elif parent is ColEnemySentinel:
				cause = "Touched Cursed Sentinel"
			elif parent is ColEnemyWarden:
				cause = "Touched Iron Warden"
			die(cause)


func _on_hurtbox_body_entered(body: Node2D) -> void:
	if not is_alive or is_revive_protected or not body:
		return
	if body.is_in_group("col_hazard") or body.is_in_group("hazard"):
		die("Hidden castle hazard")
