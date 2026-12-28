class_name ColPlayer
extends CharacterBody2D

## The Shadow — playable survival swordfighter for Castle of Lies (2D Side-Scrolling Arcade).
## Features responsive horizontal movement, coyote time, jump buffering, normal jump + strictly
## 1 mid-air double jump (reset on landing), close-range Shadow Blade melee slash (only weapon),
## and timed Blade Deflection parry (replaces physical shield cleanly). No guns/shurikens/dash.

signal player_died(cause: String)
signal jumped(is_double_jump: bool)
signal landed
signal blade_attacked
signal deflect_state_changed(is_active: bool, cooldown_remaining: float)
signal deflect_activated
signal deflect_expired
signal blade_deflected_attack(attacker: Node)

const TEX_IDLE: Texture2D = preload("res://assets/sprites/col_shadow_idle.png")
const TEX_RUN_1: Texture2D = preload("res://assets/sprites/col_shadow_run_1.png")
const TEX_RUN_2: Texture2D = preload("res://assets/sprites/col_shadow_run_2.png")
const TEX_RUN_3: Texture2D = preload("res://assets/sprites/col_shadow_run_3.png")
const TEX_RUN_4: Texture2D = preload("res://assets/sprites/col_shadow_run_4.png")
const TEX_JUMP: Texture2D = preload("res://assets/sprites/col_shadow_jump.png")
const TEX_DOUBLE_JUMP: Texture2D = preload("res://assets/sprites/col_shadow_double_jump.png")
const TEX_FALL: Texture2D = preload("res://assets/sprites/col_shadow_fall.png")
const TEX_ATTACK: Texture2D = preload("res://assets/sprites/col_shadow_attack.png")
const TEX_DEFLECT: Texture2D = preload("res://assets/sprites/col_shadow_deflect.png")
const TEX_DEATH: Texture2D = preload("res://assets/sprites/col_shadow_death.png")

const RUN_FRAMES: Array[Texture2D] = [TEX_RUN_1, TEX_RUN_2, TEX_RUN_3, TEX_RUN_4]

const BASE_SPRITE_WIDTH: float = 36.0
const BLADE_ATTACK_DURATION: float = 0.16
const BLADE_ATTACK_COOLDOWN: float = 0.28
const BLADE_REACH_FORWARD: float = 50.0
const BLADE_REACH_BEHIND: float = 0.0
const BLADE_REACH_VERTICAL: float = 36.0

const DEFLECT_ACTIVE_DURATION: float = 0.34
const DEFLECT_COOLDOWN_DURATION: float = 0.90
const DEFLECT_PARRY_COOLDOWN: float = 0.45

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

var is_alive: bool = true
var is_dead: bool:
	get: return not is_alive
var input_disabled: bool = false
var facing_direction: int = 1
var air_jumps_remaining: int = 1
var last_death_cause: String = ""

# Touch input latches (TouchButton action_name="" so zero duplicate triggers)
var touch_left: bool = false
var touch_right: bool = false
var touch_jump: bool = false
var touch_jump_just_pressed: bool = false
var touch_jump_just_released: bool = false
var touch_attack_just_pressed: bool = false
var touch_deflect_just_pressed: bool = false

# Close-range Shadow Blade melee state
var is_attacking: bool = false
var _attack_anim_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0

# Responsive Blade Deflection parry state
var is_deflect_active: bool = false
var _deflect_active_timer: float = 0.0
var _deflect_cooldown_timer: float = 0.0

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
@onready var deflect_glint: Polygon2D = get_node_or_null("DeflectGlint")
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
	global_position = spawn_pos
	velocity = Vector2.ZERO
	is_alive = true
	input_disabled = false
	facing_direction = 1
	air_jumps_remaining = max_air_jumps
	last_death_cause = ""
	is_attacking = false
	_attack_anim_timer = 0.0
	_attack_cooldown_timer = 0.0
	is_deflect_active = false
	_deflect_active_timer = 0.0
	_deflect_cooldown_timer = 0.0
	_coyote_timer = coyote_time_duration
	_jump_buffer_timer = 0.0
	_double_jump_anim_timer = 0.0
	_land_anim_timer = 0.0
	_run_anim_timer = 0.0
	_run_frame_idx = 0
	_was_on_floor = true
	_pre_move_y_vel = 0.0
	clear_touch_inputs()
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if sprite:
		_set_sprite_texture(TEX_IDLE)
		sprite.flip_h = false
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
	if deflect_glint:
		deflect_glint.visible = false
	if camera:
		camera.reset_smoothing()
	deflect_state_changed.emit(false, 0.0)


func clear_touch_inputs() -> void:
	touch_left = false
	touch_right = false
	touch_jump = false
	touch_jump_just_pressed = false
	touch_jump_just_released = false
	touch_attack_just_pressed = false
	touch_deflect_just_pressed = false


func _physics_process(delta: float) -> void:
	_process_combat_timers(delta)

	if not is_alive:
		touch_jump_just_pressed = false
		touch_jump_just_released = false
		touch_attack_just_pressed = false
		touch_deflect_just_pressed = false
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.y += gravity * delta
		move_and_slide()
		if sprite:
			_set_sprite_texture(TEX_DEATH)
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
		touch_deflect_just_pressed = false
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	_pre_move_y_vel = velocity.y
	move_and_slide()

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
		if next_facing != facing_direction:
			facing_direction = next_facing
			_update_facing()
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	# Blade Deflection (skill-timed parry; takes priority over starting slash when tapped)
	var deflect_pressed := Input.is_action_just_pressed("col_deflect") or touch_deflect_just_pressed
	touch_deflect_just_pressed = false
	if deflect_pressed:
		try_activate_deflect()

	# Shadow Blade close-range melee slash (unlimited usage, no projectile)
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


func try_attack_blade() -> int:
	if not is_alive or input_disabled:
		return 0
	if _attack_cooldown_timer > 0.0:
		return 0
	# Cancel lingering active deflect smoothly if player commits cleanly to an offensive slash
	if is_deflect_active:
		is_deflect_active = false
		_deflect_active_timer = 0.0
		_deflect_cooldown_timer = DEFLECT_COOLDOWN_DURATION
		if deflect_glint:
			deflect_glint.visible = false
		deflect_expired.emit()
		deflect_state_changed.emit(false, _deflect_cooldown_timer)

	is_attacking = true
	_attack_anim_timer = BLADE_ATTACK_DURATION
	_attack_cooldown_timer = BLADE_ATTACK_COOLDOWN
	if sprite:
		_set_sprite_texture(TEX_ATTACK)
	if AudioManager:
		AudioManager.play_sfx("col_blade_slash")
	_spawn_blade_slash_arc()
	blade_attacked.emit()

	var hits := _hit_enemies_in_blade_reach()
	return hits


func _hit_enemies_in_blade_reach() -> int:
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
		var delta_vec := (enemy as Node2D).global_position - global_position
		var forward_dist := delta_vec.x * float(facing_direction)
		# Strictly requires proper facing & close melee proximity
		if forward_dist >= -BLADE_REACH_BEHIND and forward_dist <= BLADE_REACH_FORWARD:
			if absf(delta_vec.y) <= BLADE_REACH_VERTICAL:
				if enemy.has_method("take_blade_hit"):
					enemy.call("take_blade_hit", facing_direction)
					hits += 1
	return hits


func try_activate_deflect() -> bool:
	if not is_alive or input_disabled:
		return false
	if is_deflect_active or _deflect_cooldown_timer > 0.0:
		return false
	is_deflect_active = true
	_deflect_active_timer = DEFLECT_ACTIVE_DURATION
	if sprite:
		_set_sprite_texture(TEX_DEFLECT)
	if deflect_glint:
		deflect_glint.visible = true
		deflect_glint.scale = Vector2(facing_direction, 1.0)
	if AudioManager:
		AudioManager.play_sfx("col_blade_slash")
	deflect_activated.emit()
	deflect_state_changed.emit(true, _deflect_active_timer)
	return true


func is_deflect_ready() -> bool:
	return is_alive and not is_deflect_active and _deflect_cooldown_timer <= 0.0


func get_deflect_cooldown_remaining() -> float:
	return _deflect_cooldown_timer


func try_deflect_incoming_attack(attacker: Node = null) -> bool:
	if not is_alive or not is_deflect_active:
		return false
	# Facing requirement for attacker strikes (allows overlapping clashes inside 16px, blocks blind backstabs)
	if attacker is Node2D:
		var dx := ((attacker as Node2D).global_position.x - global_position.x) * float(facing_direction)
		if dx < -16.0:
			return false

	is_deflect_active = false
	_deflect_active_timer = 0.0
	_deflect_cooldown_timer = DEFLECT_PARRY_COOLDOWN
	if deflect_glint:
		deflect_glint.visible = false
	if AudioManager:
		AudioManager.play_sfx("col_blade_deflect")
	_spawn_deflect_sparks()
	if attacker and is_instance_valid(attacker) and attacker.has_method("on_parried"):
		attacker.call("on_parried", facing_direction)
	blade_deflected_attack.emit(attacker)
	deflect_expired.emit()
	deflect_state_changed.emit(false, _deflect_cooldown_timer)
	return true


func _process_combat_timers(delta: float) -> void:
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	if _attack_anim_timer > 0.0:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
		if _attack_anim_timer <= 0.0:
			is_attacking = false

	if is_deflect_active:
		_deflect_active_timer = maxf(0.0, _deflect_active_timer - delta)
		if deflect_glint:
			deflect_glint.visible = true
			deflect_glint.scale = Vector2(facing_direction, 1.0)
			deflect_glint.color.a = 0.55 + 0.35 * absf(sin(_deflect_active_timer * 28.0))
		deflect_state_changed.emit(true, _deflect_active_timer)
		if _deflect_active_timer <= 0.0:
			is_deflect_active = false
			_deflect_cooldown_timer = DEFLECT_COOLDOWN_DURATION
			if deflect_glint:
				deflect_glint.visible = false
			deflect_expired.emit()
			deflect_state_changed.emit(false, _deflect_cooldown_timer)
	elif _deflect_cooldown_timer > 0.0:
		_deflect_cooldown_timer = maxf(0.0, _deflect_cooldown_timer - delta)
		deflect_state_changed.emit(false, _deflect_cooldown_timer)


func die(cause: String = "Struck in the Castle") -> void:
	if not is_alive:
		return
	is_alive = false
	input_disabled = true
	last_death_cause = cause
	is_attacking = false
	_attack_anim_timer = 0.0
	is_deflect_active = false
	_deflect_active_timer = 0.0
	_deflect_cooldown_timer = 0.0
	clear_touch_inputs()
	if deflect_glint:
		deflect_glint.visible = false
	velocity = Vector2(0.0, -190.0)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if sprite:
		_set_sprite_texture(TEX_DEATH)
		sprite.scale = Vector2.ONE
		sprite.modulate = Color(1.0, 0.72, 0.78, 1.0)
	if AudioManager:
		AudioManager.play_sfx("death")
	deflect_state_changed.emit(false, 0.0)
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
	if deflect_glint:
		deflect_glint.scale = Vector2(facing_direction, 1.0)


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
		_set_sprite_texture(TEX_ATTACK)
	elif is_deflect_active:
		_set_sprite_texture(TEX_DEFLECT)
	elif _double_jump_anim_timer > 0.0:
		_set_sprite_texture(TEX_DOUBLE_JUMP)
	elif not is_on_floor():
		_set_sprite_texture(TEX_JUMP if velocity.y < 10.0 else TEX_FALL)
	elif absf(velocity.x) > 14.0:
		_run_anim_timer += delta * (absf(velocity.x) / move_speed) * 10.0
		if _run_anim_timer >= 1.0:
			_run_anim_timer = 0.0
			_run_frame_idx = (_run_frame_idx + 1) % RUN_FRAMES.size()
		_set_sprite_texture(RUN_FRAMES[_run_frame_idx])
	else:
		_run_anim_timer = 0.0
		_run_frame_idx = 0
		_set_sprite_texture(TEX_IDLE)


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
		Vector2(-14, -2), Vector2(-6, -5), Vector2(6, -5), Vector2(14, -2),
		Vector2(10, 3), Vector2(0, 5), Vector2(-10, 3),
	])
	ring.color = Color(0.68, 0.54, 1.0, 0.72)
	ring.global_position = global_position + Vector2(0, 14)
	ring.z_index = 2
	parent_node.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2(1.45, 0.8), 0.22)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.22)
	tw.tween_callback(ring.queue_free)


func _spawn_blade_slash_arc() -> void:
	var parent_node := get_parent()
	if not parent_node:
		return
	var arc := Polygon2D.new()
	var dir := float(facing_direction)
	arc.polygon = PackedVector2Array([
		Vector2(8 * dir, -16), Vector2(36 * dir, -8), Vector2(44 * dir, 0),
		Vector2(36 * dir, 10), Vector2(8 * dir, 14), Vector2(24 * dir, 2),
	])
	arc.color = Color(0.76, 0.60, 1.0, 0.78)
	arc.global_position = global_position
	arc.z_index = 5
	parent_node.add_child(arc)
	var tw := arc.create_tween()
	tw.tween_property(arc, "scale", Vector2(1.18, 1.08), 0.14)
	tw.parallel().tween_property(arc, "modulate:a", 0.0, 0.14)
	tw.tween_callback(arc.queue_free)


func _spawn_deflect_sparks() -> void:
	var parent_node := get_parent()
	if not parent_node:
		return
	var burst := Polygon2D.new()
	var dir := float(facing_direction)
	burst.polygon = PackedVector2Array([
		Vector2(14 * dir, -16), Vector2(28 * dir, -6), Vector2(20 * dir, 0),
		Vector2(30 * dir, 8), Vector2(14 * dir, 12), Vector2(10 * dir, 0),
	])
	burst.color = Color(1.0, 0.92, 0.56, 0.92)
	burst.global_position = global_position
	burst.z_index = 6
	parent_node.add_child(burst)
	var tw := burst.create_tween()
	tw.tween_property(burst, "scale", Vector2(1.45, 1.45), 0.18)
	tw.parallel().tween_property(burst, "modulate:a", 0.0, 0.18)
	tw.tween_callback(burst.queue_free)


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if not is_alive or not area:
		return
	if area.is_in_group("col_hazard") or area.is_in_group("hazard"):
		die("Hidden castle hazard")


func _on_hurtbox_body_entered(body: Node2D) -> void:
	if not is_alive or not body:
		return
	if body.is_in_group("col_hazard") or body.is_in_group("hazard"):
		die("Hidden castle hazard")
