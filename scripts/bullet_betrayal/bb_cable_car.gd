extends AnimatableBody2D
class_name BulletBetrayalCableCar

## Suspended alpine cableway gondola platform for Bullet Betrayal World 3 (Stage 13).
## Moves predictably along a linear cable track with clear endpoint dwell pauses,
## carries the player smoothly via Godot physics sync, and supports optional icy decking.

signal direction_changed(dir_sign: float)
signal arrived_at_endpoint(is_end: bool)

@export var move_direction: Vector2 = Vector2.RIGHT
@export var travel_distance: float = 155.0
@export var move_speed: float = 80.0
@export var dwell_duration: float = 0.65
@export var deck_width: float = 110.0
@export var deck_height: float = 20.0
@export var cable_drop_height: float = 72.0
@export var icy_surface: bool = false
@export var initial_phase: float = 0.0
@export var active: bool = true

var _origin_pos: Vector2 = Vector2.ZERO
var _travelled: float = 0.0
var _dir_sign: float = 1.0
var _dwell_timer: float = 0.0
var _current_velocity: Vector2 = Vector2.ZERO
var _pulse_time: float = 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var deck_sprite: Sprite2D = $DeckSprite
@onready var car_sprite: Sprite2D = $CarSprite
@onready var hanger_rod: ColorRect = $HangerRod
@onready var pulley_clamp: ColorRect = $PulleyClamp
@onready var left_led: ColorRect = $LeftLED
@onready var right_led: ColorRect = $RightLED
@onready var ice_patch: BulletBetrayalIcePatch = get_node_or_null("IcePatch")

func _ready() -> void:
	add_to_group("moving_platforms")
	add_to_group("cable_cars")
	collision_layer = 2
	collision_mask = 0
	sync_to_physics = true
	_origin_pos = position
	_apply_dimensions()
	reset()

func _apply_dimensions() -> void:
	var w := maxf(48.0, deck_width)
	var h := maxf(16.0, deck_height)
	if collision_shape:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w, h)
		collision_shape.shape = rect
	if deck_sprite:
		deck_sprite.region_enabled = true
		deck_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		deck_sprite.region_rect = Rect2(0.0, 0.0, w, h)
	if car_sprite:
		car_sprite.position = Vector2(0.0, -4.0)
	if hanger_rod:
		var drop := maxf(24.0, cable_drop_height)
		hanger_rod.offset_left = -2.0
		hanger_rod.offset_right = 2.0
		hanger_rod.offset_top = -drop
		hanger_rod.offset_bottom = -h * 0.5
	if pulley_clamp:
		var drop := maxf(24.0, cable_drop_height)
		pulley_clamp.offset_left = -10.0
		pulley_clamp.offset_right = 10.0
		pulley_clamp.offset_top = -drop - 6.0
		pulley_clamp.offset_bottom = -drop + 4.0
	if left_led:
		left_led.offset_left = -w * 0.5 + 3.0
		left_led.offset_right = -w * 0.5 + 8.0
	if right_led:
		right_led.offset_left = w * 0.5 - 8.0
		right_led.offset_right = w * 0.5 - 3.0
	if ice_patch:
		ice_patch.visible = icy_surface
		ice_patch.monitoring = icy_surface
		ice_patch.monitorable = icy_surface
		ice_patch.set_physics_process(icy_surface)
		ice_patch.patch_width = maxf(32.0, w - 14.0)
		ice_patch.position = Vector2(0.0, -h * 0.5)
		if ice_patch.has_method("_apply_dimensions"):
			ice_patch.call("_apply_dimensions")

func reset() -> void:
	set_phase_immediate(initial_phase)

func set_phase_immediate(phase: float) -> void:
	var clamped_dist := maxf(0.0, travel_distance)
	var p := clampf(phase, 0.0, 1.0)
	_travelled = clamped_dist * p
	_dir_sign = -1.0 if p >= 1.0 else 1.0
	_dwell_timer = 0.0
	_current_velocity = Vector2.ZERO
	var dir_norm := move_direction.normalized() if move_direction.length_squared() > 0.001 else Vector2.RIGHT
	var prev_sync := sync_to_physics
	sync_to_physics = false
	position = _origin_pos + dir_norm * _travelled
	force_update_transform()
	sync_to_physics = prev_sync
	_update_leds()

func get_current_velocity() -> Vector2:
	return _current_velocity

func _physics_process(delta: float) -> void:
	_pulse_time += delta * 6.0
	if not active or travel_distance <= 0.0:
		_current_velocity = Vector2.ZERO
		_update_leds()
		return

	if _dwell_timer > 0.0:
		_dwell_timer = maxf(0.0, _dwell_timer - delta)
		_current_velocity = Vector2.ZERO
		_update_leds()
		return

	var dir_norm := move_direction.normalized() if move_direction.length_squared() > 0.001 else Vector2.RIGHT
	var step := move_speed * delta
	var next_travel := _travelled + (_dir_sign * step)

	if next_travel >= travel_distance:
		var clamped_step := travel_distance - _travelled
		_travelled = travel_distance
		position = _origin_pos + dir_norm * _travelled
		_current_velocity = (dir_norm * clamped_step / maxf(delta, 0.0001)) if clamped_step > 0.0 else Vector2.ZERO
		_dir_sign = -1.0
		_dwell_timer = maxf(0.0, dwell_duration)
		arrived_at_endpoint.emit(true)
		direction_changed.emit(_dir_sign)
	elif next_travel <= 0.0:
		var clamped_step := _travelled
		_travelled = 0.0
		position = _origin_pos
		_current_velocity = (-dir_norm * clamped_step / maxf(delta, 0.0001)) if clamped_step > 0.0 else Vector2.ZERO
		_dir_sign = 1.0
		_dwell_timer = maxf(0.0, dwell_duration)
		arrived_at_endpoint.emit(false)
		direction_changed.emit(_dir_sign)
	else:
		_travelled = next_travel
		position = _origin_pos + dir_norm * _travelled
		_current_velocity = dir_norm * (_dir_sign * move_speed)

	_update_leds()

func _update_leds() -> void:
	var blink := 0.55 + 0.45 * sin(_pulse_time)
	var dwell_color := Color(1.0, 0.72, 0.18, 0.95)
	var go_color := Color(0.18, 0.96, 0.88, 0.65 + 0.35 * blink)
	var dim_color := Color(0.24, 0.34, 0.48, 0.45)
	if left_led:
		left_led.color = dwell_color if _dwell_timer > 0.0 else (go_color if _dir_sign < 0.0 else dim_color)
	if right_led:
		right_led.color = dwell_color if _dwell_timer > 0.0 else (go_color if _dir_sign > 0.0 else dim_color)
