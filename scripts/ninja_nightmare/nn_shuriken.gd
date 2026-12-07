class_name NinjaShuriken
extends Area2D

## Fast horizontal shuriken thrown by the Ninja Nightmare protagonist.
## One hit kills one ordinary enemy; destroyed cleanly on solid terrain or first living target.

@export var speed: float = 660.0
@export var damage: int = 1
@export var max_lifetime: float = 2.0

var direction: Vector2 = Vector2.RIGHT
var _life_timer: float = 0.0
var _has_impacted: bool = false

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")


func _ready() -> void:
	add_to_group("nn_player_projectiles")
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func setup(dir: Vector2, start_pos: Vector2) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.0 else Vector2.RIGHT
	global_position = start_pos


func _physics_process(delta: float) -> void:
	if _has_impacted:
		return

	_life_timer += delta
	if _life_timer >= max_lifetime:
		queue_free()
		return

	global_position += direction * speed * delta
	if sprite:
		var dir_sign := 1.0 if direction.x >= 0.0 else -1.0
		sprite.rotation += 22.0 * dir_sign * delta


func _resolve_living_enemy(node: Node) -> Node:
	if not is_instance_valid(node):
		return null
	var candidate: Node = node
	if candidate.is_in_group("enemy_hurtbox") and candidate.get_parent():
		candidate = candidate.get_parent()
	if candidate and is_instance_valid(candidate) and candidate.is_in_group("enemies"):
		if "is_dead" in candidate and candidate.is_dead:
			return null
		if candidate.has_method("take_hit"):
			return candidate
	return null


func _on_area_entered(area: Area2D) -> void:
	if _has_impacted:
		return
	var enemy := _resolve_living_enemy(area)
	if enemy:
		_has_impacted = true
		enemy.take_hit(damage)
		queue_free()


func _on_body_entered(body: Node) -> void:
	if _has_impacted:
		return
	var enemy := _resolve_living_enemy(body)
	if enemy:
		_has_impacted = true
		enemy.take_hit(damage)
		queue_free()
		return

	if body is StaticBody2D or body is TileMapLayer or body is TileMap:
		_has_impacted = true
		queue_free()
