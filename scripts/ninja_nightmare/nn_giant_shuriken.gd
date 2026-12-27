class_name NinjaGiantShuriken
extends Area2D

## The 11th & final Giant Shuriken unlocked strictly after 10 valid small-Shuriken hits.
## Strikes weakened Kyuubi cleanly with a dramatic visual impact burst to trigger the final collapse.
## Emits giant_shuriken_missed if thrown away from the boss so finale re-arms cleanly without softlock.

signal giant_shuriken_missed

@export var speed: float = 820.0
@export var max_lifetime: float = 2.4

var direction: Vector2 = Vector2.RIGHT
var _life_timer: float = 0.0
var _has_impacted: bool = false

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var halo: Polygon2D = get_node_or_null("Halo")


func _ready() -> void:
	add_to_group("nn_player_projectiles")
	add_to_group("nn_giant_shuriken")
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func setup(dir: Vector2, start_pos: Vector2) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.0 else Vector2.RIGHT
	global_position = start_pos + Vector2(0.0, -10.0)


func _physics_process(delta: float) -> void:
	if _has_impacted:
		return
	_life_timer += delta
	if _life_timer >= max_lifetime:
		_finish_miss()
		return
	global_position += direction * speed * delta
	if sprite:
		var dir_sign := 1.0 if direction.x >= 0.0 else -1.0
		sprite.rotation += 22.0 * dir_sign * delta
	if halo:
		var pulse := 1.0 + 0.18 * sin(_life_timer * 24.0)
		halo.scale = Vector2(pulse, pulse)


func _resolve_boss(node: Node) -> Node:
	if not is_instance_valid(node):
		return null
	var candidate: Node = node
	if candidate.is_in_group("enemy_hurtbox") and candidate.get_parent():
		candidate = candidate.get_parent()
	if candidate and is_instance_valid(candidate) and candidate.has_method("try_receive_giant_shuriken_hit"):
		return candidate
	return null


func _on_area_entered(area: Area2D) -> void:
	if _has_impacted:
		return
	var boss := _resolve_boss(area)
	if boss:
		_strike_boss(boss)


func _on_body_entered(body: Node) -> void:
	if _has_impacted:
		return
	var boss := _resolve_boss(body)
	if boss:
		_strike_boss(boss)
		return
	if body is StaticBody2D or body is TileMapLayer or body is TileMap:
		# Fly freely across arena floors/ledges; only miss against vertical boundary walls
		if "BoundWall" in body.name:
			_finish_miss()


func _spawn_impact_burst(hit_pos: Vector2) -> void:
	var host := get_parent()
	if not host:
		return
	var fx := Node2D.new()
	fx.z_index = 9
	fx.global_position = hit_pos
	host.add_child(fx)

	var flash := Polygon2D.new()
	flash.color = Color(0.45, 0.96, 1.0, 0.90)
	flash.polygon = PackedVector2Array([
		Vector2(-38, -8), Vector2(-12, -12), Vector2(0, -44), Vector2(12, -12),
		Vector2(38, 0), Vector2(12, 12), Vector2(0, 44), Vector2(-12, 12),
	])
	fx.add_child(flash)

	var core := Polygon2D.new()
	core.color = Color(1.0, 0.24, 0.42, 0.85)
	core.polygon = PackedVector2Array([
		Vector2(-18, -6), Vector2(-6, -18), Vector2(6, -18), Vector2(18, -6),
		Vector2(18, 6), Vector2(6, 18), Vector2(-6, 18), Vector2(-18, 6),
	])
	fx.add_child(core)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(2.2, 2.2), 0.36)
	tw.tween_property(fx, "modulate:a", 0.0, 0.36)
	tw.chain().tween_callback(fx.queue_free)


func _strike_boss(boss: Node) -> void:
	var res: int = boss.try_receive_giant_shuriken_hit()
	if res <= 0:
		return
	_has_impacted = true
	_spawn_impact_burst(global_position)
	collision_layer = 0
	collision_mask = 0
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	queue_free()


func _finish_miss() -> void:
	if _has_impacted:
		return
	_has_impacted = true
	giant_shuriken_missed.emit()
	queue_free()
