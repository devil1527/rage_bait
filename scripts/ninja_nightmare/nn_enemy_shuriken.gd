class_name NinjaEnemyShuriken
extends Area2D

## Enemy projectile for Ninja Nightmare (collision layer 256 -> masks Player 1 + Terrain 2).

@export var speed: float = 250.0
@export var max_lifetime: float = 3.2

var direction: Vector2 = Vector2.LEFT
var _life_timer: float = 0.0
var _consumed: bool = false

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")


func _ready() -> void:
	add_to_group("nn_enemy_projectiles")
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func setup(dir: Vector2, start_pos: Vector2) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.0 else Vector2.LEFT
	global_position = start_pos


func _physics_process(delta: float) -> void:
	if _consumed:
		return
	_life_timer += delta
	if _life_timer >= max_lifetime:
		queue_free()
		return
	global_position += direction * speed * delta
	if sprite:
		var sgn := 1.0 if direction.x >= 0.0 else -1.0
		sprite.rotation += 16.0 * sgn * delta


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
