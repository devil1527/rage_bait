class_name NinjaShadowBurst
extends Area2D

## Piercing horizontal Shadow Burst energy wave for Ninja Nightmare.
## Passes through living enemies hitting each distinct enemy at most once,
## and stops cleanly upon hitting solid terrain or expiring at max range.

@export var speed: float = 540.0
@export var damage: int = 1
@export var max_range: float = 480.0
@export var max_lifetime: float = 1.1

var direction: Vector2 = Vector2.RIGHT
var _travelled_distance: float = 0.0
var _life_timer: float = 0.0
var _stopped: bool = false
var _hit_enemy_ids: Dictionary = {}

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")


func _ready() -> void:
	add_to_group("nn_player_projectiles")
	add_to_group("nn_shadow_bursts")
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func setup(dir: Vector2, start_pos: Vector2) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.0 else Vector2.RIGHT
	global_position = start_pos
	if sprite:
		sprite.flip_h = (direction.x < 0.0)


func get_hit_count() -> int:
	return _hit_enemy_ids.size()


func _physics_process(delta: float) -> void:
	if _stopped:
		return

	_life_timer += delta
	var step_dist: float = speed * delta
	_travelled_distance += step_dist
	global_position += direction * step_dist

	if sprite:
		sprite.modulate.a = clampf(1.0 - (_travelled_distance / max_range) * 0.25, 0.7, 1.0)

	# Process active overlaps each step in addition to enter signals so spawned-on-target enemies register deterministically
	for area in get_overlapping_areas():
		_try_hit_target(area)
	for body in get_overlapping_bodies():
		if _stopped:
			return
		_handle_body_contact(body)

	if _life_timer >= max_lifetime or _travelled_distance >= max_range:
		_despawn()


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


func _try_hit_target(node: Node) -> void:
	if _stopped:
		return
	var enemy := _resolve_living_enemy(node)
	if not enemy:
		return
	var eid: int = enemy.get_instance_id()
	if _hit_enemy_ids.has(eid):
		return
	_hit_enemy_ids[eid] = true
	enemy.take_hit(damage)


func _handle_body_contact(body: Node) -> void:
	if _stopped:
		return
	var enemy := _resolve_living_enemy(body)
	if enemy:
		_try_hit_target(enemy)
		return
	if body is StaticBody2D or body is TileMapLayer or body is TileMap:
		_despawn()


func _on_area_entered(area: Area2D) -> void:
	_try_hit_target(area)


func _on_body_entered(body: Node) -> void:
	_handle_body_contact(body)


func _despawn() -> void:
	if _stopped:
		return
	_stopped = true
	queue_free()
