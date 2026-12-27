class_name NinjaGiantShuriken
extends Area2D

## The 11th & final Giant Shuriken unlocked strictly after landing 10 small Shurikens on Kyuubi.
## Strikes weakened Kyuubi cleanly to trigger the final collapse & World 4 Clear animation.
## Zero effect on Levels 1-19. Emits giant_shuriken_missed if thrown into empty air/walls so stage
## can cleanly re-arm the final blow without softlocking.

signal giant_shuriken_missed

@export var speed: float = 760.0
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
		sprite.rotation += 20.0 * dir_sign * delta
	if halo:
		var pulse := 1.0 + 0.16 * sin(_life_timer * 24.0)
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
		# Never shatter against the horizontal ground beneath a grounded throw
		if body.name == "SanctuaryFloor":
			return
		_finish_miss()


func _strike_boss(boss: Node) -> void:
	var res: int = boss.try_receive_giant_shuriken_hit()
	if res <= 0:
		return
	_has_impacted = true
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
