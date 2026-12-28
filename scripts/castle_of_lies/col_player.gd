class_name ColPlayer
extends Node2D

## The Shadow — playable survival adventurer for Castle of Lies.
## Operates in continuous 3D isometric space (wx, wy in tile units, wz in vertical pixels)
## with grounded shadow tracking, responsive 8-dir movement, 1 jump + strictly 1 double jump,
## and a single-click non-hold tactical Shield defense foundation. Zero dashes or fire attacks.

signal player_died(cause: String)
signal jumped(is_double_jump: bool)
signal landed(landing_z: float)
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
const TEX_DEATH: Texture2D = preload("res://assets/sprites/col_shadow_death.png")

const RUN_FRAMES: Array[Texture2D] = [TEX_RUN_1, TEX_RUN_2, TEX_RUN_3, TEX_RUN_4]

const MOVE_SPEED: float = 3.75
const GROUND_ACCEL: float = 28.0
const GROUND_DECEL: float = 30.0
const AIR_ACCEL: float = 18.0
const AIR_DECEL: float = 8.0

const JUMP_VELOCITY: float = 232.0
const DOUBLE_JUMP_VELOCITY: float = 212.0
const GRAVITY: float = 735.0
const VOID_DEATH_Z: float = -68.0
const COLLISION_HALF_EXTENT: float = 0.24

const COYOTE_DURATION: float = 0.09
const JUMP_BUFFER_DURATION: float = 0.11
const SHIELD_ACTIVE_DURATION: float = 0.34
const SHIELD_COOLDOWN_DURATION: float = 1.15

var world_pos: Vector3 = Vector3(1.5, 3.0, 0.0)
var world_vel: Vector3 = Vector3.ZERO
var level_ref: Node = null

var is_alive: bool = true
var is_grounded: bool = true
var input_disabled: bool = false
var facing_left: bool = false
var max_air_jumps: int = 1
var air_jumps_remaining: int = 1
var last_death_cause: String = ""

# Touch input hooks (set by ColHUD D-pad / Shield / Jump buttons)
var touch_move_vec: Vector2 = Vector2.ZERO
var touch_jump_just_pressed: bool = false
var touch_shield_just_pressed: bool = false

# Single-click tactical Shield state (Stages 2+ defensive architecture)
var is_shield_active: bool = false
var _shield_active_timer: float = 0.0
var _shield_cooldown_timer: float = 0.0

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _double_jump_anim_timer: float = 0.0
var _run_anim_timer: float = 0.0
var _run_frame_idx: int = 0
var _wisp_timer: float = 0.0
var _idle_sway_time: float = 0.0
var _ground_floor_z: float = 0.0

@onready var ground_shadow: Sprite2D = get_node_or_null("GroundShadow")
@onready var body_visual: Node2D = get_node_or_null("BodyVisual")
@onready var body_sprite: Sprite2D = get_node_or_null("BodyVisual/BodySprite")
@onready var shield_aura: Node2D = get_node_or_null("BodyVisual/ShieldAura")
@onready var camera_node: Camera2D = get_node_or_null("Camera2D")


func _ready() -> void:
	add_to_group("col_player")
	_sync_visual_transform(0.0)


func reset_for_spawn(spawn_world_pos: Vector3) -> void:
	world_pos = spawn_world_pos
	world_vel = Vector3.ZERO
	is_alive = true
	is_grounded = true
	input_disabled = false
	facing_left = false
	air_jumps_remaining = max_air_jumps
	last_death_cause = ""
	touch_move_vec = Vector2.ZERO
	touch_jump_just_pressed = false
	touch_shield_just_pressed = false
	is_shield_active = false
	_shield_active_timer = 0.0
	_shield_cooldown_timer = 0.0
	_coyote_timer = COYOTE_DURATION
	_jump_buffer_timer = 0.0
	_double_jump_anim_timer = 0.0
	_run_anim_timer = 0.0
	_run_frame_idx = 0
	_wisp_timer = 0.0
	_ground_floor_z = spawn_world_pos.z
	if body_sprite:
		body_sprite.texture = TEX_IDLE
		body_sprite.flip_h = false
		body_sprite.position = Vector2(0.0, -24.0)
		body_sprite.scale = Vector2.ONE
		body_sprite.modulate = Color.WHITE
	if shield_aura:
		shield_aura.visible = false
	_sync_visual_transform(0.0)


func _physics_process(delta: float) -> void:
	if not is_alive:
		_sync_visual_transform(delta)
		return

	_update_shield_timers(delta)
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_double_jump_anim_timer = maxf(0.0, _double_jump_anim_timer - delta)

	_handle_movement_input(delta)
	_handle_action_inputs()
	_integrate_world_physics(delta)
	_sync_visual_transform(delta)
	_update_animation(delta)


func _update_shield_timers(delta: float) -> void:
	if _shield_cooldown_timer > 0.0:
		_shield_cooldown_timer = maxf(0.0, _shield_cooldown_timer - delta)
	if is_shield_active:
		_shield_active_timer = maxf(0.0, _shield_active_timer - delta)
		if _shield_active_timer <= 0.0:
			is_shield_active = false
			if shield_aura:
				shield_aura.visible = false
			shield_expired.emit()


func _gather_screen_move_input() -> Vector2:
	if input_disabled:
		return Vector2.ZERO
	var screen_dir := touch_move_vec
	if Input.is_action_pressed("col_move_left"):
		screen_dir.x -= 1.0
	if Input.is_action_pressed("col_move_right"):
		screen_dir.x += 1.0
	if Input.is_action_pressed("col_move_up"):
		screen_dir.y -= 1.0
	if Input.is_action_pressed("col_move_down"):
		screen_dir.y += 1.0
	if screen_dir.length_squared() > 1.0:
		screen_dir = screen_dir.normalized()
	return screen_dir


func _handle_movement_input(delta: float) -> void:
	var screen_dir := _gather_screen_move_input()
	var iso_dir := ColIsoUtils.screen_dir_to_iso_ground(screen_dir)
	var accel := GROUND_ACCEL if is_grounded else AIR_ACCEL
	var decel := GROUND_DECEL if is_grounded else AIR_DECEL

	if iso_dir.length_squared() > 0.0001:
		var target_vx := iso_dir.x * MOVE_SPEED
		var target_vy := iso_dir.y * MOVE_SPEED
		world_vel.x = move_toward(world_vel.x, target_vx, accel * delta)
		world_vel.y = move_toward(world_vel.y, target_vy, accel * delta)
		if absf(screen_dir.x) > 0.08:
			facing_left = screen_dir.x < 0.0
	else:
		world_vel.x = move_toward(world_vel.x, 0.0, decel * delta)
		world_vel.y = move_toward(world_vel.y, 0.0, decel * delta)


func _handle_action_inputs() -> void:
	var jump_pressed := (not input_disabled and Input.is_action_just_pressed("col_jump")) or touch_jump_just_pressed
	touch_jump_just_pressed = false

	if jump_pressed and not input_disabled:
		if is_grounded or _coyote_timer > 0.0:
			_execute_normal_jump()
		elif air_jumps_remaining > 0:
			_execute_double_jump()
		else:
			_jump_buffer_timer = JUMP_BUFFER_DURATION

	var shield_pressed := (not input_disabled and Input.is_action_just_pressed("col_shield")) or touch_shield_just_pressed
	touch_shield_just_pressed = false
	if shield_pressed and not input_disabled:
		activate_shield()


func _execute_normal_jump() -> void:
	world_vel.z = JUMP_VELOCITY
	is_grounded = false
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_double_jump_anim_timer = 0.0
	air_jumps_remaining = max_air_jumps
	if AudioManager:
		AudioManager.play_sfx("jump")
	if body_sprite:
		body_sprite.scale = Vector2(0.88, 1.14)
	jumped.emit(false)


func _execute_double_jump() -> void:
	if air_jumps_remaining <= 0:
		return
	air_jumps_remaining -= 1
	world_vel.z = DOUBLE_JUMP_VELOCITY
	is_grounded = false
	_jump_buffer_timer = 0.0
	_double_jump_anim_timer = 0.32
	if AudioManager:
		AudioManager.play_sfx("col_double_jump")
	if body_sprite:
		body_sprite.scale = Vector2(1.16, 0.86)
	_spawn_shadow_wisp(Color(0.58, 0.50, 0.92, 0.72), 16.0)
	jumped.emit(true)


func _integrate_world_physics(delta: float) -> void:
	# Resolve X and Y separately against walls/high ledges for smooth isometric sliding
	var next_x := world_pos.x + world_vel.x * delta
	if _can_occupy_footprint(next_x, world_pos.y, world_pos.z):
		world_pos.x = next_x
	else:
		world_vel.x = 0.0

	var next_y := world_pos.y + world_vel.y * delta
	if _can_occupy_footprint(world_pos.x, next_y, world_pos.z):
		world_pos.y = next_y
	else:
		world_vel.y = 0.0

	# Integrate vertical jump/gravity
	var prev_z := world_pos.z
	world_vel.z -= GRAVITY * delta
	var next_z := prev_z + world_vel.z * delta
	var floor_z := _query_supporting_floor_z(world_pos.x, world_pos.y, prev_z)

	if floor_z > ColIsoUtils.VOID_ELEVATION and next_z <= floor_z and world_vel.z <= 0.0 and prev_z >= floor_z - ColIsoUtils.MAX_STEP_CLIMB:
		var was_airborne := not is_grounded
		world_pos.z = floor_z
		world_vel.z = 0.0
		is_grounded = true
		_coyote_timer = COYOTE_DURATION
		air_jumps_remaining = max_air_jumps
		_ground_floor_z = floor_z
		if was_airborne:
			_double_jump_anim_timer = 0.0
			if AudioManager:
				AudioManager.play_sfx("land")
			if body_sprite:
				body_sprite.scale = Vector2(1.12, 0.88)
			landed.emit(floor_z)
		if _jump_buffer_timer > 0.0:
			_execute_normal_jump()
	else:
		world_pos.z = next_z
		is_grounded = false
		_ground_floor_z = floor_z if floor_z > ColIsoUtils.VOID_ELEVATION else world_pos.z - 220.0

	if world_pos.z <= VOID_DEATH_Z:
		die("abyss")


func _can_occupy_footprint(wx: float, wy: float, wz: float) -> bool:
	if not level_ref or not level_ref.has_method("is_footprint_walkable_at"):
		return true
	return level_ref.is_footprint_walkable_at(wx, wy, wz, COLLISION_HALF_EXTENT)


func _query_supporting_floor_z(wx: float, wy: float, cur_z: float) -> float:
	if not level_ref or not level_ref.has_method("get_supporting_floor_z_at"):
		return 0.0
	return level_ref.get_supporting_floor_z_at(wx, wy, cur_z, COLLISION_HALF_EXTENT)


func activate_shield() -> bool:
	## Single-click defensive ability (does NOT require holding button and never saves after hit).
	if not is_alive or input_disabled:
		return false
	if is_shield_active or _shield_cooldown_timer > 0.0:
		return false
	is_shield_active = true
	_shield_active_timer = SHIELD_ACTIVE_DURATION
	_shield_cooldown_timer = SHIELD_COOLDOWN_DURATION
	if shield_aura:
		shield_aura.visible = true
		shield_aura.scale = Vector2(0.85, 0.85)
		shield_aura.modulate.a = 0.95
	if AudioManager:
		AudioManager.play_sfx("col_shield")
	shield_activated.emit()
	return true


func is_shield_ready() -> bool:
	return is_alive and not is_shield_active and _shield_cooldown_timer <= 0.0


func get_shield_cooldown_remaining() -> float:
	return maxf(0.0, _shield_cooldown_timer)


func can_block_incoming_attack(damage_already_landed: bool = false) -> bool:
	return is_alive and not damage_already_landed and is_shield_active and _shield_active_timer > 0.0


func try_absorb_incoming_attack(attack_id: String = "", damage_already_landed: bool = false) -> bool:
	if not can_block_incoming_attack(damage_already_landed):
		return false
	if AudioManager:
		AudioManager.play_sfx("col_shield")
	shield_blocked_attack.emit(attack_id)
	return true


func die(cause: String = "trap") -> void:
	if not is_alive:
		return
	is_alive = false
	input_disabled = true
	last_death_cause = cause
	is_shield_active = false
	_shield_active_timer = 0.0
	world_vel = Vector3.ZERO
	if shield_aura:
		shield_aura.visible = false
	if body_sprite:
		body_sprite.texture = TEX_DEATH
		body_sprite.position = Vector2(0.0, -24.0)
		body_sprite.scale = Vector2.ONE
	_spawn_shadow_wisp(Color(0.32, 0.28, 0.48, 0.85), 22.0)
	if AudioManager:
		AudioManager.play_sfx("death")
	player_died.emit(cause)


func _sync_visual_transform(delta: float) -> void:
	var base_screen := ColIsoUtils.iso_to_screen(world_pos.x, world_pos.y, 0.0)
	position = base_screen
	var jump_lift := maxf(0.0, world_pos.z)
	z_index = ColIsoUtils.depth_sort_key(world_pos.x, world_pos.y, 12.0 + jump_lift * 0.08)

	if body_visual:
		body_visual.position = Vector2(0.0, -world_pos.z)
	if body_sprite:
		body_sprite.flip_h = facing_left
		body_sprite.scale = body_sprite.scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))

	if ground_shadow:
		if _ground_floor_z <= ColIsoUtils.VOID_ELEVATION or not is_alive:
			ground_shadow.visible = false
		else:
			ground_shadow.visible = true
			ground_shadow.position = Vector2(0.0, -_ground_floor_z)
			var height_above_floor := maxf(0.0, world_pos.z - _ground_floor_z)
			var shadow_s := clampf(1.0 - height_above_floor / 130.0, 0.42, 1.0)
			ground_shadow.scale = Vector2(shadow_s, shadow_s)
			ground_shadow.modulate.a = clampf(0.82 - height_above_floor / 160.0, 0.24, 0.82)

	if shield_aura and shield_aura.visible:
		var pulse := 1.0 + 0.10 * sin(Time.get_ticks_msec() * 0.025)
		shield_aura.scale = shield_aura.scale.lerp(Vector2(pulse, pulse), minf(1.0, delta * 16.0))


func _update_animation(delta: float) -> void:
	if not body_sprite or not is_alive:
		return
	var speed_sq := world_vel.x * world_vel.x + world_vel.y * world_vel.y

	if not is_grounded:
		body_sprite.position = Vector2(0.0, -24.0)
		if _double_jump_anim_timer > 0.0:
			body_sprite.texture = TEX_DOUBLE_JUMP
		elif world_vel.z >= 0.0:
			body_sprite.texture = TEX_JUMP
		else:
			body_sprite.texture = TEX_FALL
		return

	if speed_sq > 0.15:
		body_sprite.position = Vector2(0.0, -24.0)
		_run_anim_timer += delta
		if _run_anim_timer >= 0.10:
			_run_anim_timer = 0.0
			_run_frame_idx = (_run_frame_idx + 1) % RUN_FRAMES.size()
		body_sprite.texture = RUN_FRAMES[_run_frame_idx]
		_wisp_timer += delta
		if _wisp_timer >= 0.14:
			_wisp_timer = 0.0
			_spawn_shadow_wisp(Color(0.22, 0.20, 0.34, 0.50), 10.0)
	else:
		_idle_sway_time += delta
		body_sprite.texture = TEX_IDLE
		body_sprite.position.y = -24.0 + sin(_idle_sway_time * 3.0) * 0.7


func _spawn_shadow_wisp(col: Color, spread: float) -> void:
	var host := get_parent()
	if not host:
		return
	var wisp := Polygon2D.new()
	wisp.add_to_group("col_vfx")
	wisp.z_index = z_index - 1
	wisp.position = position + Vector2(randf_range(-4.0, 4.0), -world_pos.z - 8.0)
	wisp.color = col
	wisp.polygon = PackedVector2Array([
		Vector2(-6, -2), Vector2(-2, -6), Vector2(2, -6), Vector2(6, -2),
		Vector2(6, 2), Vector2(2, 6), Vector2(-2, 6), Vector2(-6, 2),
	])
	host.add_child(wisp)
	var tw := wisp.create_tween()
	tw.set_parallel(true)
	tw.tween_property(wisp, "position", wisp.position + Vector2(randf_range(-spread, spread) * 0.4, -14.0), 0.28)
	tw.tween_property(wisp, "scale", Vector2(1.45, 1.45), 0.28)
	tw.tween_property(wisp, "modulate:a", 0.0, 0.28)
	tw.chain().tween_callback(wisp.queue_free)
