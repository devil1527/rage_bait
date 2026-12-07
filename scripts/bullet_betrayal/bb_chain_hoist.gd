class_name BulletBetrayalChainHoist
extends AnimatableBody2D

## Volcanic chain-suspended industrial furnace platform for Bullet Betrayal Stage 17.
## Moves along horizontal trolley rails or vertical chain hoists with crisp dwell windows
## and warm amber/orange indicator LEDs, carrying the player smoothly via sync_to_physics.

@export var active: bool = true
@export var move_direction: Vector2 = Vector2.RIGHT
@export var travel_distance: float = 128.0
@export var move_speed: float = 72.0
@export var dwell_duration: float = 0.85
@export var start_progress: float = 0.0
@export var start_moving_forward: bool = true
@export var platform_width: float = 128.0
@export var platform_height: float = 20.0
@export var chain_height: float = 84.0
@export var show_guide_rail: bool = true

var _origin_pos: Vector2 = Vector2.ZERO
var _dir: Vector2 = Vector2.RIGHT
var _progress: float = 0.0
var _going_forward: bool = true
var _dwell_timer: float = 0.0
var _skip_sync_frames: int = 0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var deck_sprite: Sprite2D = $DeckSprite
@onready var left_chain: TextureRect = $LeftChain
@onready var right_chain: TextureRect = $RightChain
@onready var left_clevis: ColorRect = $LeftClevis
@onready var right_clevis: ColorRect = $RightClevis
@onready var guide_beam: ColorRect = $GuideBeam
@onready var left_led: ColorRect = $LeftLED
@onready var right_led: ColorRect = $RightLED

func _ready() -> void:
	sync_to_physics = false
	add_to_group("moving_platforms")
	add_to_group("chain_hoists")
	collision_layer = 2
	collision_mask = 0

	_origin_pos = global_position
	_dir = move_direction.normalized() if move_direction.length_squared() > 0.001 else Vector2.RIGHT

	_configure_geometry()
	reset_platform()

func _configure_geometry() -> void:
	var half_w := platform_width * 0.5
	var half_h := platform_height * 0.5
	if collision_shape:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(platform_width, platform_height)
		collision_shape.shape = shape
	if deck_sprite:
		deck_sprite.region_enabled = true
		deck_sprite.region_rect = Rect2(0.0, 0.0, platform_width, platform_height)

	var anchor_offset_x := maxf(12.0, half_w - 10.0)
	var chain_top := -half_h - maxf(20.0, chain_height)
	var chain_bot := -half_h + 2.0
	if left_chain:
		left_chain.position = Vector2(-anchor_offset_x - 4.0, chain_top)
		left_chain.size = Vector2(8.0, chain_bot - chain_top)
	if right_chain:
		right_chain.position = Vector2(anchor_offset_x - 4.0, chain_top)
		right_chain.size = Vector2(8.0, chain_bot - chain_top)
	if left_clevis:
		left_clevis.position = Vector2(-anchor_offset_x - 5.0, chain_top - 4.0)
	if right_clevis:
		right_clevis.position = Vector2(anchor_offset_x - 5.0, chain_top - 4.0)
	if guide_beam:
		guide_beam.visible = show_guide_rail
		guide_beam.position = Vector2(-half_w + 4.0, chain_top - 5.0)
		guide_beam.size = Vector2(platform_width - 8.0, 4.0)

	if left_led:
		left_led.offset_left = -half_w + 2.0
		left_led.offset_right = -half_w + 7.0
	if right_led:
		right_led.offset_left = half_w - 7.0
		right_led.offset_right = half_w - 2.0

func reset_platform() -> void:
	set_phase_immediate(start_progress, start_moving_forward)

func set_phase_immediate(phase: float, moving_forward: bool = true) -> void:
	_progress = clampf(phase, 0.0, 1.0)
	_going_forward = false if _progress >= 0.999 else (true if _progress <= 0.001 else moving_forward)
	_dwell_timer = dwell_duration if (_progress <= 0.001 or _progress >= 0.999) else 0.0
	var target_pos := _origin_pos + _dir * (travel_distance * _progress)
	sync_to_physics = false
	_skip_sync_frames = 2
	constant_linear_velocity = Vector2.ZERO
	global_position = target_pos
	force_update_transform()
	if is_inside_tree():
		# Briefly toggle STATIC -> KINEMATIC or update transform twice so PhysicsServer2D clears delta velocity
		PhysicsServer2D.body_set_mode(get_rid(), PhysicsServer2D.BODY_MODE_STATIC)
		PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, global_transform)
		PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)
		PhysicsServer2D.body_set_mode(get_rid(), PhysicsServer2D.BODY_MODE_KINEMATIC)
	_update_leds()

func _physics_process(delta: float) -> void:
	if _skip_sync_frames > 0:
		_skip_sync_frames -= 1
		if _skip_sync_frames == 0 and active:
			sync_to_physics = true
		return
	if not active or travel_distance <= 1.0 or move_speed <= 0.0:
		if sync_to_physics:
			sync_to_physics = false
		return
	if not sync_to_physics:
		sync_to_physics = true
		return

	if _dwell_timer > 0.0:
		_dwell_timer = maxf(0.0, _dwell_timer - delta)
		_update_leds()
		return

	var step_progress := (move_speed * delta) / travel_distance
	if _going_forward:
		_progress += step_progress
		if _progress >= 1.0:
			_progress = 1.0
			_going_forward = false
			_dwell_timer = dwell_duration
	else:
		_progress -= step_progress
		if _progress <= 0.0:
			_progress = 0.0
			_going_forward = true
			_dwell_timer = dwell_duration

	global_position = _origin_pos + _dir * (travel_distance * _progress)
	_update_leds()

func is_hoist_occupying_at(pos: Vector2) -> bool:
	return (
		absf(pos.x - global_position.x) <= platform_width * 0.5 + 12.0
		and pos.y >= global_position.y - platform_height * 0.5 - 24.0
		and pos.y <= global_position.y + platform_height * 0.5 + 16.0
	)

func _update_leds() -> void:
	var c := Color(1.0, 0.78, 0.24, 0.95) if _dwell_timer > 0.0 else Color(0.98, 0.36, 0.12, 0.90)
	if left_led:
		left_led.color = c
	if right_led:
		right_led.color = c
