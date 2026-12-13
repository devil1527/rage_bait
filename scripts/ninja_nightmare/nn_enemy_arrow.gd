class_name NinjaEnemyArrow
extends Area2D

## Curved ballistic bamboo arrow fired by Bamboo Archers in World 2 Stage 7.
## Collision layer 256 -> masks Player (1) + Terrain (2).
## Player Shurikens pass cleanly past arrows without wasting ammunition.

@export var arrow_gravity: float = 390.0
@export var max_lifetime: float = 3.8
@export var void_limit_y: float = 640.0

var velocity: Vector2 = Vector2.ZERO
var _life_timer: float = 0.0
var _consumed: bool = false

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")


func _ready() -> void:
	add_to_group("nn_enemy_projectiles")
	add_to_group("nn_enemy_arrows")
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	_update_arrow_angle()


func setup(initial_velocity: Vector2, start_pos: Vector2, grav: float = 390.0) -> void:
	velocity = initial_velocity
	global_position = start_pos
	arrow_gravity = grav
	_life_timer = 0.0
	_consumed = false
	_update_arrow_angle()


func _update_arrow_angle() -> void:
	if velocity.length_squared() > 0.01:
		rotation = velocity.angle()


func _physics_process(delta: float) -> void:
	if _consumed:
		return
	_life_timer += delta
	if _life_timer >= max_lifetime or global_position.y > void_limit_y:
		queue_free()
		return
	velocity.y += arrow_gravity * delta
	global_position += velocity * delta
	_update_arrow_angle()


func _on_area_entered(area: Area2D) -> void:
	if _consumed or not is_instance_valid(area):
		return
	if area.is_in_group("player_hurtbox"):
		var p := area.get_parent()
		if p and p.has_method("take_damage"):
			_consumed = true
			p.take_damage(1)
			queue_free()


func _on_body_entered(body: Node) -> void:
	if _consumed or not is_instance_valid(body):
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		_consumed = true
		body.take_damage(1)
		queue_free()
	elif body is StaticBody2D or body is TileMapLayer or body is TileMap:
		_consumed = true
		queue_free()
