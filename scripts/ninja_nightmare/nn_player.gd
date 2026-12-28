class_name NinjaNightmarePlayer
extends CharacterBody2D

## Independent player controller for Ninja Nightmare (World 1: Moonlit Rooftops).
## Features responsive horizontal movement, coyote time, jump buffering, variable jump height,
## 1 mid-air double jump (same Jump input), 10 Shurikens (standing, running, or jumping),
## consistent animations (idle, run, jump, double jump, throw, land), 1-hit death,
## safe-anchor sampling near death, and 3.0s rewarded revive invulnerability.
## Shadow Burst remains reserved for future dragon encounters (disabled by default).

signal shuriken_ammo_updated(current: int, max_amount: int)
signal shadow_burst_ammo_updated(current: int, max_amount: int)
signal health_updated(current: int, max_amount: int)
signal dry_fire
signal player_died
signal shuriken_fired(proj: Area2D)
signal shadow_burst_fired(proj: Area2D)

const SHURIKEN_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_shuriken.tscn")
const SHADOW_BURST_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_shadow_burst.tscn")

const INITIAL_SHURIKENS: int = 10
const INITIAL_SHADOW_BURSTS: int = 2
const MAX_SAFE_ANCHORS: int = 15
const MIN_ANCHOR_SPACING: float = 40.0
const REVIVE_INVULN_DURATION: float = 3.0

@export var move_speed: float = 245.0
@export var acceleration: float = 1750.0
@export var friction: float = 1950.0
@export var jump_velocity: float = -465.0
@export var double_jump_velocity: float = -435.0
@export var jump_cut_velocity: float = -165.0
@export var gravity: float = 1120.0
@export var coyote_time_duration: float = 0.14
@export var jump_buffer_duration: float = 0.12
@export var shuriken_cooldown: float = 0.18
@export var enforce_throw_cooldown_in_attempt: bool = false
@export var shadow_burst_cooldown: float = 0.25
@export var max_air_jumps: int = 1
## Reserved strictly for future dragon boss encounters; disabled in ordinary gameplay.
@export var allow_shadow_burst: bool = false

@export var max_health: int = 1
@export var initial_shuriken_count: int = INITIAL_SHURIKENS
@export var max_shuriken_ammo: int = INITIAL_SHURIKENS
@export var allow_shuriken_recovery: bool = false
@export var arena_floor_y: float = 412.0
@export var arena_left_x: float = 42.0
@export var arena_right_x: float = 918.0
@export var next_shuriken_override_scene: PackedScene = null
@export var revive_min_x: float = 40.0
@export var revive_max_x: float = 3200.0
@export var revive_min_y: float = -40.0
@export var revive_max_y: float = 510.0

var current_health: int = 1
var shuriken_ammo: int = INITIAL_SHURIKENS
var shadow_burst_ammo: int = 0
var air_jumps_remaining: int = 1
var facing_direction: int = 1
var is_alive: bool = true
var is_dead: bool:
	get: return not is_alive
var is_invulnerable: bool = false
var input_disabled: bool = false
var last_death_position: Vector2 = Vector2.ZERO

# Independent mobile touch latches (paired with TouchButton action_name="" to prevent double triggers)
var touch_left: bool = false
var touch_right: bool = false
var touch_jump: bool = false
var touch_jump_just_pressed: bool = false
var touch_jump_just_released: bool = false
var touch_shuriken: bool = false
var touch_shuriken_just_pressed: bool = false
var touch_shadow_burst: bool = false
var touch_shadow_burst_just_pressed: bool = false

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _shuriken_timer: float = 0.0
var _shadow_burst_timer: float = 0.0
var _invulnerability_timer: float = 0.0
var _grounded_safety_timer: float = 0.0
var _anim_timer: float = 0.0
var _run_frame: int = 1
var _throw_anim_timer: float = 0.0
var _double_jump_anim_timer: float = 0.0
var _land_anim_timer: float = 0.0
var _was_on_floor: bool = true
var _pre_move_y_vel: float = 0.0
var _safe_anchors: Array[Vector2] = []

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var hurtbox_col: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var muzzle_pos: Marker2D = $MuzzlePos

var _tex_idle: Texture2D
var _tex_run1: Texture2D
var _tex_run2: Texture2D
var _tex_jump: Texture2D
var _tex_double_jump: Texture2D
var _tex_throw: Texture2D
var _tex_land: Texture2D


func _ready() -> void:
	add_to_group("player")
	floor_snap_length = 10.0
	floor_stop_on_slope = true

	_tex_idle = load("res://assets/sprites/nn_ninja_idle.png")
	_tex_run1 = load("res://assets/sprites/nn_ninja_run_1.png")
	_tex_run2 = load("res://assets/sprites/nn_ninja_run_2.png")
	_tex_jump = load("res://assets/sprites/nn_ninja_jump.png")
	_tex_double_jump = load("res://assets/sprites/nn_ninja_double_jump.png")
	_tex_throw = load("res://assets/sprites/nn_ninja_throw.png")
	_tex_land = load("res://assets/sprites/nn_ninja_land.png")

	if hurtbox:
		if not hurtbox.area_entered.is_connected(_on_hurtbox_area_entered):
			hurtbox.area_entered.connect(_on_hurtbox_area_entered)
		if not hurtbox.body_entered.is_connected(_on_hurtbox_body_entered):
			hurtbox.body_entered.connect(_on_hurtbox_body_entered)

	current_health = max_health
	shuriken_ammo = initial_shuriken_count
	shadow_burst_ammo = INITIAL_SHADOW_BURSTS if allow_shadow_burst else 0
	air_jumps_remaining = max_air_jumps
	_was_on_floor = true
	_update_facing()
	_safe_anchors.clear()
	call_deferred("_emit_initial_stats")
	call_deferred("_record_initial_anchor")


func _emit_initial_stats() -> void:
	health_updated.emit(current_health, max_health)
	shuriken_ammo_updated.emit(shuriken_ammo, max_shuriken_ammo)
	shadow_burst_ammo_updated.emit(shadow_burst_ammo, INITIAL_SHADOW_BURSTS if allow_shadow_burst else 0)


func _record_initial_anchor() -> void:
	if is_inside_tree() and is_position_safe_for_rescue(global_position):
		_push_safe_anchor(global_position)


func _physics_process(delta: float) -> void:
	_process_invulnerability(delta)

	if not is_alive:
		return

	_shuriken_timer = maxf(0.0, _shuriken_timer - delta)
	_shadow_burst_timer = maxf(0.0, _shadow_burst_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_throw_anim_timer = maxf(0.0, _throw_anim_timer - delta)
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
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	_pre_move_y_vel = velocity.y
	move_and_slide()

	var on_floor_now := is_on_floor()
	if on_floor_now:
		if not _was_on_floor and _pre_move_y_vel > 120.0:
			_land_anim_timer = 0.11
			if sprite:
				sprite.scale = Vector2(1.12, 0.88)
			if AudioManager and _pre_move_y_vel > 240.0:
				AudioManager.play_sfx("land")
		_coyote_timer = coyote_time_duration
		air_jumps_remaining = max_air_jumps
		_double_jump_anim_timer = 0.0
	_was_on_floor = on_floor_now

	_check_and_record_safe_anchor(delta)
	_update_animation(delta)


func _process_invulnerability(delta: float) -> void:
	if _invulnerability_timer <= 0.0:
		return
	_invulnerability_timer = maxf(0.0, _invulnerability_timer - delta)
	if _invulnerability_timer <= 0.0:
		is_invulnerable = false
		if sprite:
			sprite.modulate.a = 1.0
		_check_post_invuln_overlaps()
	elif sprite:
		sprite.modulate.a = 0.35 if int(_invulnerability_timer * 18.0) % 2 == 0 else 0.95


func _check_post_invuln_overlaps() -> void:
	if not is_alive or is_invulnerable or not hurtbox:
		return
	for area in hurtbox.get_overlapping_areas():
		_on_hurtbox_area_entered(area)
		if not is_alive:
			return
	for body in hurtbox.get_overlapping_bodies():
		_on_hurtbox_body_entered(body)
		if not is_alive:
			return


func _handle_input(delta: float) -> void:
	var move_dir := 0.0
	if Input.is_action_pressed("move_left") or touch_left:
		move_dir -= 1.0
	if Input.is_action_pressed("move_right") or touch_right:
		move_dir += 1.0

	if move_dir != 0.0:
		velocity.x = move_toward(velocity.x, move_dir * move_speed, acceleration * delta)
		var new_facing := 1 if move_dir > 0.0 else -1
		if new_facing != facing_direction:
			facing_direction = new_facing
			_update_facing()
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	# Jump & Double Jump (both share the Jump button/action)
	var fresh_jump := Input.is_action_just_pressed("jump") or touch_jump_just_pressed
	touch_jump_just_pressed = false

	if fresh_jump:
		if _coyote_timer > 0.0:
			_execute_ground_jump()
		elif air_jumps_remaining > 0:
			_execute_double_jump()
		else:
			_jump_buffer_timer = jump_buffer_duration
	elif _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		_execute_ground_jump()

	var released_jump := Input.is_action_just_released("jump") or touch_jump_just_released
	touch_jump_just_released = false
	if released_jump and velocity.y < jump_cut_velocity:
		velocity.y = jump_cut_velocity

	# Shuriken attack (horizontal, works standing, running, jumping)
	var fresh_shuriken := Input.is_action_just_pressed("shoot") or touch_shuriken_just_pressed
	var holding_shuriken := fresh_shuriken or Input.is_action_pressed("shoot") or touch_shuriken
	touch_shuriken_just_pressed = false
	if holding_shuriken and _shuriken_timer <= 0.0:
		_attempt_throw_shuriken()

	# Shadow Burst reserved strictly for future dragon encounters (disabled in ordinary combat)
	var fresh_shadow_burst := Input.is_action_just_pressed("nn_shadow_burst") or touch_shadow_burst_just_pressed
	touch_shadow_burst_just_pressed = false
	if allow_shadow_burst and fresh_shadow_burst and _shadow_burst_timer <= 0.0:
		_attempt_shadow_burst()


func _execute_ground_jump() -> void:
	velocity.y = jump_velocity
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_double_jump_anim_timer = 0.0
	_land_anim_timer = 0.0
	air_jumps_remaining = max_air_jumps
	if sprite:
		sprite.scale = Vector2(0.92, 1.10)
	if AudioManager:
		AudioManager.play_sfx("jump")


func _execute_double_jump() -> void:
	velocity.y = double_jump_velocity
	air_jumps_remaining = maxi(0, air_jumps_remaining - 1)
	_jump_buffer_timer = 0.0
	_land_anim_timer = 0.0
	_double_jump_anim_timer = 0.30
	if AudioManager:
		AudioManager.play_sfx("nn_double_jump")
	if sprite:
		sprite.scale = Vector2(1.14, 0.88)


func _attempt_throw_shuriken() -> void:
	if enforce_throw_cooldown_in_attempt and _shuriken_timer > 0.0:
		dry_fire.emit()
		return
	if shuriken_ammo <= 0:
		if not enforce_throw_cooldown_in_attempt:
			_shuriken_timer = shuriken_cooldown
		if AudioManager:
			AudioManager.play_sfx("dry_fire")
		dry_fire.emit()
		return

	_shuriken_timer = shuriken_cooldown
	shuriken_ammo -= 1
	shuriken_ammo_updated.emit(shuriken_ammo, max_shuriken_ammo)
	_throw_anim_timer = 0.16
	if sprite:
		sprite.scale = Vector2(1.10, 0.94)
	var proj_scene: PackedScene = next_shuriken_override_scene if next_shuriken_override_scene else SHURIKEN_SCENE
	if next_shuriken_override_scene:
		next_shuriken_override_scene = null
	var proj := _spawn_projectile(proj_scene)
	if AudioManager:
		AudioManager.play_sfx("nn_shuriken")
	if proj:
		shuriken_fired.emit(proj)


func restore_shuriken(amount: int = 1) -> bool:
	if shuriken_ammo >= max_shuriken_ammo:
		return false
	shuriken_ammo = mini(max_shuriken_ammo, shuriken_ammo + maxi(1, amount))
	shuriken_ammo_updated.emit(shuriken_ammo, max_shuriken_ammo)
	if AudioManager:
		AudioManager.play_sfx("ammo_pickup")
	return true


func is_shuriken_ready() -> bool:
	return _shuriken_timer <= 0.0 and shuriken_ammo > 0


func get_shuriken_cooldown_remaining() -> float:
	return maxf(0.0, _shuriken_timer)


func _attempt_shadow_burst() -> void:
	if not allow_shadow_burst:
		return
	_shadow_burst_timer = shadow_burst_cooldown
	if shadow_burst_ammo <= 0:
		if AudioManager:
			AudioManager.play_sfx("dry_fire")
		dry_fire.emit()
		return

	shadow_burst_ammo -= 1
	shadow_burst_ammo_updated.emit(shadow_burst_ammo, INITIAL_SHADOW_BURSTS)
	var proj := _spawn_projectile(SHADOW_BURST_SCENE)
	if AudioManager:
		AudioManager.play_sfx("nn_shadow_burst")
	if sprite:
		sprite.modulate = Color(0.85, 0.72, 1.0, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0, sprite.modulate.a), 0.14)
	if proj:
		shadow_burst_fired.emit(proj)


func _spawn_projectile(scene: PackedScene) -> Area2D:
	if not scene or not get_parent():
		return null
	var proj := scene.instantiate() as Area2D
	if not proj:
		return null
	if allow_shuriken_recovery and "recoverable_on_miss" in proj:
		proj.recoverable_on_miss = true
		proj.arena_floor_y = arena_floor_y
		proj.arena_left_x = arena_left_x
		proj.arena_right_x = arena_right_x
	var spawn_pos: Vector2 = muzzle_pos.global_position if muzzle_pos else global_position + Vector2(16.0 * facing_direction, 0.0)
	get_parent().add_child(proj)
	if proj.has_method("setup"):
		proj.setup(Vector2(facing_direction, 0.0), spawn_pos)
	return proj


func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction < 0)
	if muzzle_pos:
		muzzle_pos.position.x = 18.0 * facing_direction


func _update_animation(delta: float) -> void:
	if not sprite:
		return
	sprite.scale = sprite.scale.lerp(Vector2.ONE, minf(1.0, delta * 15.0))

	if _throw_anim_timer > 0.0 and _tex_throw:
		sprite.texture = _tex_throw
		return

	if not is_on_floor():
		if _double_jump_anim_timer > 0.0 and _tex_double_jump:
			sprite.texture = _tex_double_jump
		elif _tex_jump:
			sprite.texture = _tex_jump
	elif _land_anim_timer > 0.0 and absf(velocity.x) < 90.0 and _tex_land:
		sprite.texture = _tex_land
	elif absf(velocity.x) > 15.0:
		_anim_timer += delta
		if _anim_timer >= 0.12:
			_anim_timer = 0.0
			_run_frame = 2 if _run_frame == 1 else 1
		var tex := _tex_run2 if _run_frame == 2 else _tex_run1
		if tex:
			sprite.texture = tex
	else:
		if _tex_idle:
			sprite.texture = _tex_idle


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if not is_alive or is_invulnerable or not is_instance_valid(area):
		return
	if (area.collision_layer & 4) != 0 or area.is_in_group("hazard") or area.is_in_group("nn_enemy_projectiles") or (area.collision_layer & 256) != 0:
		take_damage(1)
		return
	if area.is_in_group("enemy_hurtbox") or area.is_in_group("enemies"):
		var enemy := area.get_parent() if area.is_in_group("enemy_hurtbox") else area
		if enemy and ("is_dead" in enemy and not enemy.is_dead):
			if "is_passive_contact_safe" in enemy and enemy.is_passive_contact_safe:
				return
			take_damage(1)


func _on_hurtbox_body_entered(body: Node) -> void:
	if not is_alive or is_invulnerable or not is_instance_valid(body):
		return
	if body.is_in_group("enemies"):
		if "is_dead" in body and body.is_dead:
			return
		if "is_passive_contact_safe" in body and body.is_passive_contact_safe:
			return
		take_damage(1)
	elif (body is CollisionObject2D and (body.collision_layer & 4) != 0) or body.is_in_group("hazard"):
		take_damage(1)


func take_damage(_amount: int = 1) -> void:
	if not is_alive or is_invulnerable:
		return
	current_health = 0
	health_updated.emit(current_health, max_health)
	if AudioManager:
		AudioManager.play_sfx("player_hit")
	die()


func die() -> void:
	if not is_alive:
		return
	is_alive = false
	input_disabled = true
	velocity = Vector2.ZERO
	last_death_position = global_position
	_grounded_safety_timer = 0.0
	_throw_anim_timer = 0.0
	_double_jump_anim_timer = 0.0
	_land_anim_timer = 0.0
	reset_touch_inputs()

	if AudioManager:
		AudioManager.play_sfx("death")
	player_died.emit()

	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", true)

	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(1.0, 0.25, 0.35, 1.0), 0.08)
		tw.tween_property(sprite, "scale", Vector2(1.2, 0.55), 0.10)
		tw.parallel().tween_property(sprite, "modulate:a", 0.0, 0.22)


func revive_near_death(safe_position: Vector2 = Vector2.ZERO, invuln_seconds: float = REVIVE_INVULN_DURATION) -> void:
	## Rewarded-ad revive rescue near death location with initial Shurikens (10 ordinary, 1 boss) and 3.0s shield.
	var target_pos: Vector2 = safe_position
	if target_pos == Vector2.ZERO:
		target_pos = get_safe_rescue_position_near(last_death_position)
	if target_pos != Vector2.ZERO:
		global_position = target_pos
	shuriken_ammo = initial_shuriken_count
	shadow_burst_ammo = INITIAL_SHADOW_BURSTS if allow_shadow_burst else 0
	_restore_living_state(invuln_seconds)


func reset_full_run(spawn_pos: Vector2) -> void:
	## Full stage retry: restores position, initial Shurikens, and clears anchor history.
	global_position = spawn_pos
	shuriken_ammo = initial_shuriken_count
	shadow_burst_ammo = INITIAL_SHADOW_BURSTS if allow_shadow_burst else 0
	_safe_anchors.clear()
	facing_direction = 1
	_update_facing()
	_restore_living_state(0.0)
	if is_inside_tree() and is_position_safe_for_rescue(spawn_pos):
		_push_safe_anchor(spawn_pos)


func _restore_living_state(invuln_seconds: float) -> void:
	is_alive = true
	input_disabled = false
	current_health = 1
	velocity = Vector2.ZERO
	air_jumps_remaining = max_air_jumps
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_shuriken_timer = 0.0
	_shadow_burst_timer = 0.0
	_throw_anim_timer = 0.0
	_double_jump_anim_timer = 0.0
	_land_anim_timer = 0.0
	_was_on_floor = false
	reset_touch_inputs()

	if sprite:
		sprite.modulate = Color.WHITE
		sprite.scale = Vector2.ONE
		sprite.position = Vector2.ZERO
		sprite.visible = true
		if _tex_idle:
			sprite.texture = _tex_idle

	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", false)

	if invuln_seconds > 0.0:
		apply_spawn_protection(invuln_seconds)
	else:
		is_invulnerable = false
		_invulnerability_timer = 0.0

	health_updated.emit(current_health, max_health)
	shuriken_ammo_updated.emit(shuriken_ammo, max_shuriken_ammo)
	shadow_burst_ammo_updated.emit(shadow_burst_ammo, INITIAL_SHADOW_BURSTS if allow_shadow_burst else 0)


func apply_spawn_protection(duration: float = REVIVE_INVULN_DURATION) -> void:
	is_invulnerable = true
	_invulnerability_timer = duration
	if sprite:
		sprite.visible = true
		sprite.modulate = Color.WHITE


func reset_touch_inputs() -> void:
	touch_left = false
	touch_right = false
	touch_jump = false
	touch_jump_just_pressed = false
	touch_jump_just_released = false
	touch_shuriken = false
	touch_shuriken_just_pressed = false
	touch_shadow_burst = false
	touch_shadow_burst_just_pressed = false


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
		if collider is Node and ((collider as Node).is_in_group("unstable_platforms") or (collider as Node).is_in_group("hazard")):
			_grounded_safety_timer = 0.0
			return

	_grounded_safety_timer += delta
	if _grounded_safety_timer >= 0.12:
		if is_position_safe_for_rescue(global_position):
			_push_safe_anchor(global_position)


func _push_safe_anchor(pos: Vector2) -> void:
	if not _safe_anchors.is_empty() and _safe_anchors.back().distance_to(pos) < MIN_ANCHOR_SPACING:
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
	if not space or not collision_shape or not collision_shape.shape:
		return true

	# 1. Solid rooftop terrain beneath position (Layer 2)
	var ray := PhysicsRayQueryParameters2D.create(pos, pos + Vector2(0.0, 42.0), 2)
	var ground_hit := space.intersect_ray(ray)
	if ground_hit.is_empty():
		return false
	var collider: Variant = ground_hit.get("collider")
	if collider is Node and ((collider as Node).is_in_group("unstable_platforms") or (collider as Node).is_in_group("hazard")):
		return false
	var ground_y: float = ground_hit.get("position", Vector2.ZERO).y
	if ground_y - pos.y < 10.0 or ground_y - pos.y > 30.0:
		return false

	# 2. Wall / ceiling clearance (Layer 2)
	var test_shape := RectangleShape2D.new()
	var base_rect := collision_shape.shape as RectangleShape2D
	test_shape.size = (base_rect.size - Vector2(2.0, 4.0)) if base_rect else Vector2(14.0, 24.0)

	var shape_query := PhysicsShapeQueryParameters2D.new()
	shape_query.shape = test_shape
	shape_query.transform = Transform2D(0.0, pos + collision_shape.position - Vector2(0.0, 2.0))
	shape_query.collision_mask = 2
	shape_query.collide_with_areas = false
	shape_query.collide_with_bodies = true
	if not space.intersect_shape(shape_query, 1).is_empty():
		return false

	# 3. Hazard clearance (Layer 4)
	shape_query.collision_mask = 4
	shape_query.collide_with_areas = true
	shape_query.collide_with_bodies = true
	if not space.intersect_shape(shape_query, 1).is_empty():
		return false

	# 4. Enemy & projectile proximity clearance
	var tree := get_tree()
	if tree:
		for enemy in tree.get_nodes_in_group("enemies"):
			if is_instance_valid(enemy) and enemy is Node2D:
				if "is_dead" in enemy and enemy.is_dead:
					continue
				if enemy.global_position.distance_to(pos) < 52.0:
					return false
		for proj in tree.get_nodes_in_group("nn_enemy_projectiles"):
			if is_instance_valid(proj) and proj is Node2D:
				if absf(proj.global_position.x - pos.x) < 42.0 and absf(proj.global_position.y - pos.y) < 30.0:
					return false

	return true


func get_safe_rescue_position_near(death_pos: Vector2) -> Vector2:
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

	for dx in [0.0, -32.0, 32.0, -64.0, 64.0, -96.0, 96.0]:
		for dy in [0.0, -24.0, 24.0]:
			var probe := Vector2(death_pos.x + dx, death_pos.y + dy)
			if is_position_safe_for_rescue(probe):
				return probe

	if get_parent():
		var spawn_node := get_parent().get_node_or_null("SpawnPoint") as Node2D
		if spawn_node and is_position_safe_for_rescue(spawn_node.global_position):
			return spawn_node.global_position
		if spawn_node:
			return spawn_node.global_position

	return Vector2(120.0, 380.0)
