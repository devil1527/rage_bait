class_name NinjaEnemyLeaper
extends NinjaEnemyBase

## Ordinary Rooftop Leaper archetype for Ninja Nightmare.
## Patrols safely within a bounded span and executes telegraphed horizontal leaps toward the
## player only when landing support is detected ahead, pausing briefly after landing.

@export var move_speed: float = 90.0
@export var patrol_distance: float = 110.0
@export var leap_x_speed: float = 165.0
@export var leap_y_velocity: float = -355.0
@export var leap_cooldown: float = 1.9
@export var windup_duration: float = 0.28
@export var landing_pause_duration: float = 0.45

var _cooldown_timer: float = 0.85
var _windup_timer: float = 0.0
var _land_recover_timer: float = 0.0
var _is_winding_up: bool = false
var _is_leaping: bool = false
var _was_on_floor: bool = false

var _tex_idle: Texture2D
var _tex_jump: Texture2D

@onready var ledge_check: RayCast2D = get_node_or_null("LedgeCheck")


func _ready() -> void:
	super._ready()
	_tex_idle = load("res://assets/sprites/nn_enemy_leaper_idle.png")
	_tex_jump = load("res://assets/sprites/nn_enemy_leaper_jump.png")


func _update_facing() -> void:
	super._update_facing()
	if ledge_check:
		ledge_check.position.x = 12.0 * facing_direction


func _on_alive_respawn_reset() -> void:
	_is_winding_up = false
	_is_leaping = false
	_windup_timer = 0.0
	_land_recover_timer = 0.0
	_cooldown_timer = 0.9
	if sprite and _tex_idle:
		sprite.texture = _tex_idle


func _on_full_run_reset() -> void:
	_on_alive_respawn_reset()


func _has_landing_support(dir: int) -> bool:
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if not space:
		return true
	# Probe near expected landing peak distance (~90px ahead) downward onto Layer 2 rooftops
	var probe_start := global_position + Vector2(float(dir) * 86.0, -28.0)
	var probe_end := global_position + Vector2(float(dir) * 86.0, 96.0)
	var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(probe_start, probe_end, 2))
	return not hit.is_empty()


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var on_floor_now := is_on_floor()
	if not on_floor_now:
		velocity.y += gravity * delta
	else:
		if _is_leaping and not _was_on_floor:
			_is_leaping = false
			_land_recover_timer = landing_pause_duration
			_cooldown_timer = leap_cooldown
		velocity.y = 0.0
	_was_on_floor = on_floor_now

	_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
	_land_recover_timer = maxf(0.0, _land_recover_timer - delta)

	if _land_recover_timer > 0.0:
		velocity.x = 0.0
	elif _is_winding_up:
		velocity.x = 0.0
		_windup_timer -= delta
		if _windup_timer <= 0.0:
			_execute_leap()
	elif _is_leaping:
		# Keep bounded horizontal leash while airborne
		if absf(global_position.x - _origin_x) > patrol_distance + 135.0:
			velocity.x = 0.0
	else:
		var player := _get_active_player()
		var can_engage := false
		if player:
			var diff := player.global_position - global_position
			if absf(diff.x) <= detection_range and absf(diff.y) <= 130.0:
				can_engage = true
				var desired := 1 if diff.x >= 0.0 else -1
				if desired != facing_direction:
					facing_direction = desired
					_update_facing()
		if can_engage and on_floor_now and _cooldown_timer <= 0.0 and _has_landing_support(facing_direction):
			_is_winding_up = true
			_windup_timer = windup_duration
			if alert_icon:
				alert_icon.visible = true
			velocity.x = 0.0
		else:
			_patrol_rooftop()

	move_and_slide()
	if sprite:
		if not is_on_floor() and _tex_jump:
			sprite.texture = _tex_jump
		elif _tex_idle:
			sprite.texture = _tex_idle


func _patrol_rooftop() -> void:
	if patrol_distance <= 0.0:
		velocity.x = 0.0
		return
	if is_on_floor() and ledge_check and is_instance_valid(ledge_check):
		ledge_check.force_raycast_update()
		if not ledge_check.is_colliding():
			facing_direction = -facing_direction
			_update_facing()
	var offset: float = global_position.x - _origin_x
	if facing_direction > 0 and offset >= patrol_distance:
		facing_direction = -1
		_update_facing()
	elif facing_direction < 0 and offset <= -patrol_distance:
		facing_direction = 1
		_update_facing()
	if is_on_wall():
		facing_direction = -facing_direction
		_update_facing()
	velocity.x = facing_direction * move_speed


func _execute_leap() -> void:
	_is_winding_up = false
	if alert_icon:
		alert_icon.visible = false
	_is_leaping = true
	velocity = Vector2(facing_direction * leap_x_speed, leap_y_velocity)
