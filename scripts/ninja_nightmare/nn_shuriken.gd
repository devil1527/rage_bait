class_name NinjaShuriken
extends Area2D

## Fast horizontal shuriken thrown by the Ninja Nightmare protagonist.
## One hit kills one ordinary enemy; destroyed cleanly on solid terrain or first living target.

const PICKUP_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_shuriken_pickup.tscn")

@export var speed: float = 660.0
@export var damage: int = 1
@export var max_lifetime: float = 2.0

var direction: Vector2 = Vector2.RIGHT
var recoverable_on_miss: bool = false
var arena_floor_y: float = 412.0
var arena_left_x: float = 42.0
var arena_right_x: float = 918.0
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
		if recoverable_on_miss:
			_spawn_recovery_pickup()
		queue_free()
		return

	global_position += direction * speed * delta
	if recoverable_on_miss and (global_position.x <= arena_left_x - 10.0 or global_position.x >= arena_right_x + 10.0):
		_spawn_recovery_pickup()
		_has_impacted = true
		queue_free()
		return
	if sprite:
		var dir_sign := 1.0 if direction.x >= 0.0 else -1.0
		sprite.rotation += 22.0 * dir_sign * delta


func _spawn_recovery_pickup() -> void:
	if _has_impacted or not recoverable_on_miss or not PICKUP_SCENE or not get_parent():
		return
	_has_impacted = true
	var parent_node := get_parent()
	var pk := PICKUP_SCENE.instantiate() as Area2D
	if not pk:
		return
	var bounce_dir := -1.0 if direction.x >= 0.0 else 1.0
	var raw_sx := clampf(global_position.x + bounce_dir * 26.0, arena_left_x + 26.0, arena_right_x - 26.0)
	var sx := NinjaShurikenPickup.resolve_safe_arena_x(get_tree(), raw_sx, -9999.0, arena_left_x, arena_right_x, 0.0, 22.0)
	var sy := minf(global_position.y, arena_floor_y - 20.0)
	parent_node.call_deferred("add_child", pk)
	pk.call_deferred("setup", Vector2(sx, sy), Vector2(bounce_dir * 65.0, -165.0), arena_floor_y, arena_left_x, arena_right_x)


func _resolve_enemy_and_part(node: Node) -> Array:
	if not is_instance_valid(node):
		return [null, null]
	var candidate: Node = node
	var hit_part: Node = node
	if (candidate.is_in_group("enemy_hurtbox") or candidate.is_in_group("ambusher_face_hurtbox") or candidate.is_in_group("ambusher_protected_body")) and candidate.get_parent():
		candidate = candidate.get_parent()
	if candidate and is_instance_valid(candidate) and candidate.is_in_group("enemies"):
		if "is_dead" in candidate and candidate.is_dead:
			return [null, null]
		if candidate.has_method("try_receive_shuriken_hit") or candidate.has_method("take_hit"):
			return [candidate, hit_part]
	return [null, null]


func _on_area_entered(area: Area2D) -> void:
	if _has_impacted:
		return
	if is_instance_valid(area) and area.is_in_group("nn_shadow_clone_hurtbox"):
		var clone := area.get_parent()
		if clone and is_instance_valid(clone) and clone.has_method("on_hit_by_player_shuriken"):
			if clone.has_method("is_shattered") and clone.is_shattered():
				return
			clone.on_hit_by_player_shuriken()
			_has_impacted = true
			queue_free()
		return
	var resolved := _resolve_enemy_and_part(area)
	var enemy: Node = resolved[0]
	var hit_part: Node = resolved[1]
	if enemy:
		if enemy.has_method("try_receive_shuriken_hit"):
			var res: int = enemy.try_receive_shuriken_hit(damage, hit_part)
			if res < 0:
				return
			# res == 0 means deflected/blocked without dealing damage -> recover missed shot in boss arena
			if res == 0 and recoverable_on_miss:
				_spawn_recovery_pickup()
			else:
				_has_impacted = true
			queue_free()
		else:
			_has_impacted = true
			enemy.take_hit(damage)
			queue_free()


func _on_body_entered(body: Node) -> void:
	if _has_impacted:
		return
	var resolved := _resolve_enemy_and_part(body)
	var enemy: Node = resolved[0]
	var hit_part: Node = resolved[1]
	if enemy:
		if enemy.has_method("try_receive_shuriken_hit"):
			var res: int = enemy.try_receive_shuriken_hit(damage, hit_part)
			if res < 0:
				return
			if res == 0 and recoverable_on_miss:
				_spawn_recovery_pickup()
			else:
				_has_impacted = true
			queue_free()
		else:
			_has_impacted = true
			enemy.take_hit(damage)
			queue_free()
		return

	if body is StaticBody2D or body is TileMapLayer or body is TileMap:
		if recoverable_on_miss:
			_spawn_recovery_pickup()
		else:
			_has_impacted = true
		queue_free()
