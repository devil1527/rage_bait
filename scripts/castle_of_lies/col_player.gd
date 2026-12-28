class_name ColPlayer
extends CharacterBody2D

## The Shadow — playable survival adventurer for Castle of Lies (2D Side-Scrolling Arcade).
## Matches Retro Rage Arcade character scale, camera flow, responsive horizontal acceleration,
## coyote time, jump buffer, normal jump + strictly 1 mid-air double jump (reset on landing),
## and a single-click non-hold tactical Shield defense (NO Shuriken/Fire attack, NO dash).

signal player_died(cause: String)
signal jumped(is_double_jump: bool)
signal landed
signal shield_state_changed(is_active: bool, cooldown_remaining: float)
signal shield_activated
signal shield_expired
signal shield_blocked_attack(attack_id: String)

const TEX_IDLE: Texture2D = preload("res://assets/sprites/col_shadow_idle.png")
const TEX_RUN_1: Texture2D = preload("res://assets/sprites/col_shadow_run_1.png")
const TEX_RUN_2: Texture2D = preload("res://assets/sprites/col_shadow_run_2.png")
const TEX_RUN_3: Texture2D = preload("res://assets/sprites/col_shadow_run_3.png")
const TEX_RUN_4: Texture2D = preload("res://assets/sprites/col_shadow_run_4.png")
const TEX_JUMP: Texture2D = preload("res://assets/sprites/col_shadow_jump.png")
const TEX_DOUBLE_JUMP: Texture2D = preload("res://assets/sprites/col_shadow_double_jump.png")
const TEX_FALL: Texture2D = preload("res://assets/sprites/col_shadow_fall.png")
const TEX_SHIELD: Texture2D = preload("res://assets/sprites/col_shadow_shield.png")
const TEX_DEATH: Texture2D = preload("res://assets/sprites/col_shadow_death.png")

const RUN_FRAMES: Array[Texture2D] = [TEX_RUN_1, TEX_RUN_2, TEX_RUN_3, TEX_RUN_4]

const SHIELD_ACTIVE_DURATION: float = 0.35
const SHIELD_COOLDOWN_DURATION: float = 1.15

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

# 4-button touch arcade latches (paired with TouchButton action_name="" so zero double triggers)
var touch_left: bool = false
var touch_right: bool = false
var touch_jump: bool = false
var touch_jump_just_pressed: bool = false
var touch_jump_just_released: bool = false
var touch_shield_just_pressed: bool = false

# Single-click tactical Shield defense (active for Stage 2+ enemies & attacks)
var is_shield_active: bool = false
var _shield_active_timer: float = 0.0
var _shield_cooldown_timer: float = 0.0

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
@onready var shield_aura: Polygon2D = get_node_or_null("ShieldAura")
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
	is_shield_active = false
	_shield_active_timer = 0.0
	_shield_cooldown_timer = 0.0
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
		sprite.texture = TEX_IDLE
		sprite.flip_h = false
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
	if shield_aura:
		shield_aura.visible = false
	if camera:
		camera.reset_smoothing()
	shield_state_changed.emit(false, 0.0)


func clear_touch_inputs() -> void:
	touch_left = false
	touch_right = false
	touch_jump = false
	touch_jump_just_pressed = false
	touch_jump_just_released = false
	touch_shield_just_pressed = false


func _physics_process(delta: float) -> void:
	_process_shield_timers(delta)

	if not is_alive:
		touch_jump_just_pressed = false
		touch_jump_just_released = false
		touch_shield_just_pressed = false
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.y += gravity * delta
		move_and_slide()
		if sprite:
			sprite.texture = TEX_DEATH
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
		touch_shield_just_pressed = false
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

	# Single-click tactical Shield (no hold-to-block, zero retroactive block)
	var shield_pressed := Input.is_action_just_pressed("col_shield") or touch_shield_just_pressed
	touch_shield_just_pressed = false
	if shield_pressed:
		try_activate_shield()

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

	# Variable jump height on early button release
	var jump_released := Input.is_action_just_released("jump") or touch_jump_just_released
	touch_jump_just_released = false
	if jump_released and velocity.y < jump_cut_velocity:
		velocity.y = jump_cut_velocity


func try_activate_shield() -> bool:
	if not is_alive or input_disabled:
		return false
	if is_shield_active or _shield_cooldown_timer > 0.0:
		return false
	is_shield_active = true
	_shield_active_timer = SHIELD_ACTIVE_DURATION
	if shield_aura:
		shield_aura.visible = true
		shield_aura.scale = Vector2(facing_direction, 1.0)
	if AudioManager:
		AudioManager.play_sfx("col_shield")
	shield_activated.emit()
	shield_state_changed.emit(true, 0.0)
	return true


func is_shield_ready() -> bool:
	return is_alive and not is_shield_active and _shield_cooldown_timer <= 0.0


func get_shield_cooldown_remaining() -> float:
	return _shield_cooldown_timer


func try_absorb_incoming_attack(attack_id: String = "enemy_attack") -> bool:
	if not is_alive or not is_shield_active:
		return false
	is_shield_active = false
	_shield_active_timer = 0.0
	_shield_cooldown_timer = SHIELD_COOLDOWN_DURATION
	if shield_aura:
		shield_aura.visible = false
	if AudioManager:
		AudioManager.play_sfx("col_shield")
	shield_blocked_attack.emit(attack_id)
	shield_expired.emit()
	shield_state_changed.emit(false, _shield_cooldown_timer)
	return true


func _process_shield_timers(delta: float) -> void:
	if is_shield_active:
		_shield_active_timer = maxf(0.0, _shield_active_timer - delta)
		if shield_aura:
			shield_aura.visible = true
			shield_aura.scale = Vector2(facing_direction, 1.0)
			var pulse := 0.56 + 0.28 * sin(_shield_active_timer * 24.0)
			shield_aura.color = Color(0.68, 0.56, 1.0, pulse)
		shield_state_changed.emit(true, _shield_active_timer)
		if _shield_active_timer <= 0.0:
			is_shield_active = false
			_shield_cooldown_timer = SHIELD_COOLDOWN_DURATION
			if shield_aura:
				shield_aura.visible = false
			shield_expired.emit()
			shield_state_changed.emit(false, _shield_cooldown_timer)
	elif _shield_cooldown_timer > 0.0:
		_shield_cooldown_timer = maxf(0.0, _shield_cooldown_timer - delta)
		shield_state_changed.emit(false, _shield_cooldown_timer)


func die(cause: String = "Struck by castle trap") -> void:
	if not is_alive:
		return
	is_alive = false
	input_disabled = true
	last_death_cause = cause
	is_shield_active = false
	_shield_active_timer = 0.0
	_shield_cooldown_timer = 0.0
	clear_touch_inputs()
	if shield_aura:
		shield_aura.visible = false
	velocity = Vector2(0.0, -190.0)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if sprite:
		sprite.texture = TEX_DEATH
		sprite.scale = Vector2.ONE
		sprite.modulate = Color(1.0, 0.72, 0.78, 1.0)
	if AudioManager:
		AudioManager.play_sfx("death")
	shield_state_changed.emit(false, 0.0)
	player_died.emit(cause)


func disable_input() -> void:
	input_disabled = true
	clear_touch_inputs()
	velocity.x = 0.0


func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction < 0)
	if shield_aura:
		shield_aura.scale = Vector2(facing_direction, 1.0)


func _update_animation(delta: float) -> void:
	if not sprite:
		return
	sprite.scale = sprite.scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))

	if is_shield_active:
		sprite.texture = TEX_SHIELD
	elif _double_jump_anim_timer > 0.0:
		sprite.texture = TEX_DOUBLE_JUMP
	elif not is_on_floor():
		sprite.texture = TEX_JUMP if velocity.y < 10.0 else TEX_FALL
	elif absf(velocity.x) > 14.0:
		_run_anim_timer += delta * (absf(velocity.x) / move_speed) * 10.0
		if _run_anim_timer >= 1.0:
			_run_anim_timer = 0.0
			_run_frame_idx = (_run_frame_idx + 1) % RUN_FRAMES.size()
		sprite.texture = RUN_FRAMES[_run_frame_idx]
	else:
		_run_anim_timer = 0.0
		_run_frame_idx = 0
		sprite.texture = TEX_IDLE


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
