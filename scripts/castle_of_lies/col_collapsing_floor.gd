class_name ColCollapsingFloor
extends StaticBody2D

## Deterministic ordinary-looking medieval castle flagstone slab that collapses
## immediately underfoot with zero advance warning text, countdown, or visible gap underneath.
## Includes UnderneathMask masonry matching adjacent foundations until the exact moment of collapse.
## Resets identically on retry so players learn and memorize exact slab locations.

signal floor_collapsed(slab: ColCollapsingFloor)

@export var slab_width: float = 96.0
@export var slab_height: float = 32.0
@export var underneath_height: float = 116.0
@export var collapse_delay: float = 0.0
@export var fall_speed: float = 780.0

var _initial_pos: Vector2 = Vector2.ZERO
var _is_triggered: bool = false
var _is_falling: bool = false
var _delay_timer: float = 0.0

@onready var visual_rect: TextureRect = get_node_or_null("Visual")
@onready var underneath_mask: TextureRect = get_node_or_null("UnderneathMask")
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D")
@onready var step_detector: Area2D = get_node_or_null("StepDetector")
@onready var step_shape: CollisionShape2D = get_node_or_null("StepDetector/CollisionShape2D")


func _ready() -> void:
	add_to_group("col_collapsing_floors")
	collision_layer = 2
	collision_mask = 0
	_initial_pos = position
	_configure_geometry()
	if step_detector and not step_detector.body_entered.is_connected(_on_step_body_entered):
		step_detector.body_entered.connect(_on_step_body_entered)


func configure_dimensions(w: float, h: float = 32.0, under_h: float = 116.0) -> void:
	slab_width = w
	slab_height = h
	underneath_height = under_h
	_configure_geometry()


func _configure_geometry() -> void:
	if visual_rect:
		visual_rect.offset_left = -slab_width * 0.5
		visual_rect.offset_top = -slab_height * 0.5
		visual_rect.offset_right = slab_width * 0.5
		visual_rect.offset_bottom = slab_height * 0.5
	if underneath_mask:
		underneath_mask.offset_left = -slab_width * 0.5
		underneath_mask.offset_top = slab_height * 0.5
		underneath_mask.offset_right = slab_width * 0.5
		underneath_mask.offset_bottom = slab_height * 0.5 + underneath_height
		underneath_mask.visible = not _is_falling
	if collision_shape and collision_shape.shape is RectangleShape2D:
		(collision_shape.shape as RectangleShape2D).size = Vector2(slab_width, slab_height)
	if step_shape and step_shape.shape is RectangleShape2D:
		(step_shape.shape as RectangleShape2D).size = Vector2(maxf(24.0, slab_width - 12.0), 12.0)
	if step_shape:
		step_shape.position = Vector2(0.0, -slab_height * 0.5 - 4.0)


func is_collapsed() -> bool:
	return _is_falling or _is_triggered


func _physics_process(delta: float) -> void:
	if not _is_triggered and step_detector and step_detector.monitoring:
		for body in step_detector.get_overlapping_bodies():
			if _should_trigger_for_body(body):
				trigger_collapse()
				break

	if _is_triggered and not _is_falling:
		_delay_timer -= delta
		if visual_rect:
			visual_rect.position.x = -slab_width * 0.5 + sin(_delay_timer * 90.0) * 2.5
		if _delay_timer <= 0.0:
			_drop_slab()
	elif _is_falling:
		position.y += fall_speed * delta
		if position.y > _initial_pos.y + 42.0:
			modulate.a = maxf(0.0, modulate.a - delta * 4.5)
			if modulate.a <= 0.02:
				visible = false


func _on_step_body_entered(body: Node2D) -> void:
	if _should_trigger_for_body(body):
		trigger_collapse()


func _should_trigger_for_body(body: Node) -> bool:
	if _is_triggered or not is_instance_valid(body):
		return false
	if not (body is CharacterBody2D) or not (body.is_in_group("col_player") or body.is_in_group("player")):
		return false
	if "is_alive" in body and not body.is_alive:
		return false
	var player := body as CharacterBody2D
	var slab_top := global_position.y - slab_height * 0.5
	return player.global_position.y <= slab_top + 6.0 and player.velocity.y >= -40.0


func trigger_collapse() -> void:
	if _is_triggered:
		return
	_is_triggered = true
	_delay_timer = maxf(0.0, collapse_delay)
	if AudioManager:
		AudioManager.play_sfx("col_stone_collapse")
	if _delay_timer <= 0.0:
		_drop_slab()


func _drop_slab() -> void:
	if _is_falling:
		return
	_is_falling = true
	collision_layer = 0
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if step_detector:
		step_detector.set_deferred("monitoring", false)
	if visual_rect:
		visual_rect.position.x = -slab_width * 0.5
	# Reveal pit opening below only as the floor breaks away underfoot
	if underneath_mask:
		underneath_mask.visible = false
	floor_collapsed.emit(self)


func reset_trap() -> void:
	_is_triggered = false
	_is_falling = false
	_delay_timer = 0.0
	position = _initial_pos
	visible = true
	modulate = Color.WHITE
	collision_layer = 2
	if visual_rect:
		visual_rect.position.x = -slab_width * 0.5
	if underneath_mask:
		underneath_mask.visible = true
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if step_detector:
		step_detector.set_deferred("monitoring", true)
