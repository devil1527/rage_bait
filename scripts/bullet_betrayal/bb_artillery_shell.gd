extends Area2D
class_name BulletBetrayalArtilleryShell
## Heavy cliffside artillery projectile for Stage 12.
## Travels across exposed lanes (~195 px/s), kills only living players,
## stops cleanly on solid terrain or max_distance, and never hurts enemies or blocks player bullets.

signal exploded(pos: Vector2)

@export var speed: float = 195.0
@export var max_distance: float = 480.0

var direction: Vector2 = Vector2.LEFT
var traveled_distance: float = 0.0
var _has_exploded: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var trail_particles: CPUParticles2D = $TrailParticles
@onready var burst_sprite: Sprite2D = $BurstSprite

func _ready() -> void:
	collision_layer = 0
	collision_mask = 3 # Player (1) + Solid Terrain (2) ONLY; immune to enemies & player bullets
	add_to_group("artillery_shells")
	add_to_group("hazards")
	body_entered.connect(_on_body_entered)
	_update_visual_direction()

func setup(dir: Vector2, start_pos: Vector2, shell_speed: float = 195.0, shell_max_dist: float = 480.0) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.001 else Vector2.LEFT
	global_position = start_pos
	speed = maxf(20.0, shell_speed)
	max_distance = maxf(32.0, shell_max_dist)
	traveled_distance = 0.0
	_update_visual_direction()

func _update_visual_direction() -> void:
	if sprite:
		# Default sprite faces right
		sprite.flip_h = (direction.x < 0.0)
	if trail_particles:
		trail_particles.position.x = -11.0 * signf(direction.x) if direction.x != 0.0 else 11.0
		trail_particles.direction = Vector2(-direction.x, -0.15).normalized()

func _physics_process(delta: float) -> void:
	if _has_exploded:
		return
	var step := direction * speed * delta
	global_position += step
	traveled_distance += step.length()

	for body in get_overlapping_bodies():
		if _handle_body_hit(body):
			return

	if traveled_distance >= max_distance or global_position.x < -60.0 or global_position.x > 2960.0:
		_impact_and_free()

func _handle_body_hit(body: Node) -> bool:
	if _has_exploded or not is_instance_valid(body):
		return false
	if body.is_in_group("player"):
		if "is_alive" in body and not body.is_alive:
			return false
		if body.has_method("take_damage"):
			body.call("take_damage", 1)
		_impact_and_free()
		return true
	if body is StaticBody2D or body is TileMap or body is TileMapLayer:
		_impact_and_free()
		return true
	return false

func _on_body_entered(body: Node2D) -> void:
	_handle_body_hit(body)

func _impact_and_free() -> void:
	if _has_exploded:
		return
	_has_exploded = true
	set_physics_process(false)
	set_deferred("monitoring", false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if sprite:
		sprite.visible = false
	if trail_particles:
		trail_particles.emitting = false
	if burst_sprite:
		burst_sprite.visible = true
	exploded.emit(global_position)
	var tw := create_tween()
	if burst_sprite:
		tw.tween_property(burst_sprite, "scale", Vector2(1.2, 1.2), 0.12)
		tw.parallel().tween_property(burst_sprite, "modulate:a", 0.0, 0.16)
	else:
		tw.tween_interval(0.12)
	tw.tween_callback(queue_free)
