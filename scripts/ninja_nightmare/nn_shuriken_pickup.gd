class_name NinjaShurikenPickup
extends Area2D

## Recoverable collectible Shuriken pickup for the Stage 10 Dragon Ninja boss fight.
## Spawns strictly on a successful boss hit (or recovers a missed shot on arena bounds),
## bounces safely to the accessible arena floor, pulses brightly against the night shrine,
## and restores strictly +1 Shuriken on pickup with single-collection protection.

signal collected

@export var fall_gravity: float = 920.0
@export var floor_y: float = 412.0
@export var arena_left_x: float = 42.0
@export var arena_right_x: float = 918.0
@export var pickup_radius: float = 28.0

var _vel: Vector2 = Vector2.ZERO
var _grounded: bool = false
var _collected: bool = false
var _bob_phase: float = 0.0
var _spawn_grace: float = 0.14

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var halo: Sprite2D = get_node_or_null("Halo")


func _ready() -> void:
	add_to_group("nn_shuriken_pickups")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func setup(start_pos: Vector2, initial_vel: Vector2, p_floor_y: float = 412.0, left_x: float = 42.0, right_x: float = 918.0) -> void:
	floor_y = p_floor_y
	arena_left_x = left_x
	arena_right_x = right_x
	global_position = Vector2(clampf(start_pos.x, arena_left_x, arena_right_x), minf(start_pos.y, floor_y - 16.0))
	_vel = initial_vel
	_grounded = false
	_spawn_grace = 0.14


func _physics_process(delta: float) -> void:
	if _collected:
		return

	_spawn_grace = maxf(0.0, _spawn_grace - delta)
	_bob_phase += delta

	if not _grounded:
		_vel.y += fall_gravity * delta
		global_position += _vel * delta
		if global_position.x <= arena_left_x:
			global_position.x = arena_left_x
			_vel.x = absf(_vel.x) * 0.45
		elif global_position.x >= arena_right_x:
			global_position.x = arena_right_x
			_vel.x = -absf(_vel.x) * 0.45
		if global_position.y >= floor_y - 16.0:
			global_position.y = floor_y - 16.0
			if absf(_vel.y) > 150.0:
				_vel.y = -absf(_vel.y) * 0.38
				_vel.x *= 0.60
			else:
				_vel = Vector2.ZERO
				_grounded = true
	else:
		# Subtle floating bob on safe arena floor so pickup stands out instantly
		if sprite:
			sprite.position.y = sin(_bob_phase * 5.0) * 3.0
		if halo:
			halo.position.y = sin(_bob_phase * 5.0) * 3.0

	if sprite:
		sprite.rotation += 7.5 * delta
	if halo:
		var pulse := 0.90 + 0.18 * sin(_bob_phase * 7.0)
		halo.scale = Vector2(pulse, pulse)

	# Safety overlap polling guarantees pickup never gets missed due to spawn overlap
	if _spawn_grace <= 0.0:
		var tree := get_tree()
		if tree:
			for p in tree.get_nodes_in_group("player"):
				if is_instance_valid(p) and p is Node2D and "is_alive" in p and p.is_alive:
					if global_position.distance_to((p as Node2D).global_position) <= pickup_radius:
						_try_collect(p)
						return


func _on_body_entered(body: Node) -> void:
	if _spawn_grace <= 0.0:
		_try_collect(body)


func _on_area_entered(area: Area2D) -> void:
	if _spawn_grace <= 0.0 and is_instance_valid(area) and area.is_in_group("player_hurtbox"):
		_try_collect(area.get_parent())


func _try_collect(node: Node) -> void:
	if _collected or not is_instance_valid(node) or not node.is_in_group("player"):
		return
	if "is_alive" in node and not node.is_alive:
		return
	if not node.has_method("restore_shuriken"):
		return
	if not node.restore_shuriken(1):
		return
	_collected = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	collected.emit()
	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "scale", Vector2(1.7, 1.7), 0.10)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.12)
		tw.tween_callback(queue_free)
	else:
		queue_free()
