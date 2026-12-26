class_name NinjaFoxCrimsonOrb
extends Area2D

## Straight-line supernatural crimson energy projectile fired by Nine-Tailed Foxes.
## Travels along the exact direction computed toward the player's position at the moment
## of release (no post-release homing/curvature), renders a matching dark-crimson glow
## and smoky wake, hits player/terrain cleanly, and never counts as player ammunition.

@export var speed: float = 285.0
@export var max_lifetime: float = 4.2

const TRAIL_CAP: int = 8

var direction: Vector2 = Vector2.RIGHT
var age: float = 0.0
var _active: bool = true
var _pulse: float = 0.0
var _trail_local_pts: PackedVector2Array = PackedVector2Array()

@onready var orb_sprite: Sprite2D = get_node_or_null("OrbSprite")
@onready var outer_aura: Polygon2D = get_node_or_null("OuterAura")
@onready var trail_line: Line2D = get_node_or_null("TrailLine")


func _ready() -> void:
	add_to_group("nn_enemy_projectiles")
	collision_layer = 256
	collision_mask = 3
	if direction.length_squared() < 0.0001:
		direction = Vector2.RIGHT
	else:
		direction = direction.normalized()
	_sync_straight_trail(0.0)
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func set_initial_velocity(aim_dir: Vector2, projectile_speed: float = 285.0) -> void:
	if aim_dir.length_squared() > 0.0001:
		direction = aim_dir.normalized()
	else:
		direction = Vector2.RIGHT
	speed = maxf(60.0, projectile_speed)


func _physics_process(delta: float) -> void:
	if not _active:
		return
	age += delta
	if age >= max_lifetime:
		queue_free()
		return

	# Constant straight-line velocity locked at release (never tracks player mid-flight)
	position += direction * speed * delta
	if global_position.x < -120.0 or global_position.x > 4750.0 or global_position.y < -360.0 or global_position.y > 680.0:
		queue_free()
		return

	_pulse += delta * 18.0
	if orb_sprite:
		orb_sprite.rotation += delta * 7.5
		var s := 1.0 + 0.08 * sin(_pulse)
		orb_sprite.scale = Vector2(s, s)
	if outer_aura:
		var a := 0.36 + 0.14 * sin(_pulse * 1.3)
		outer_aura.color = Color(0.95, 0.12, 0.24, a)
		var ascl := 1.0 + 0.14 * cos(_pulse)
		outer_aura.scale = Vector2(ascl, ascl)

	_sync_straight_trail(minf(44.0, age * speed * 0.45))


func _sync_straight_trail(tail_len: float) -> void:
	if not trail_line:
		return
	# Straight-line wake requires just evenly spaced points back along -direction (zero heap churn)
	if tail_len <= 1.0:
		_trail_local_pts.resize(2)
		_trail_local_pts[0] = Vector2.ZERO
		_trail_local_pts[1] = -direction * 2.0
	else:
		_trail_local_pts.resize(TRAIL_CAP)
		var inv := 1.0 / float(TRAIL_CAP - 1)
		for i in range(TRAIL_CAP):
			_trail_local_pts[i] = -direction * (tail_len * float(i) * inv)
	trail_line.points = _trail_local_pts


func _on_area_entered(area: Area2D) -> void:
	if not _active or area == null:
		return
	if area.is_in_group("player_hurtbox"):
		var parent := area.get_parent()
		if parent and parent.has_method("take_damage"):
			parent.take_damage(1)
		_consume()


func _on_body_entered(body: Node) -> void:
	if not _active or body == null:
		return
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(1)
		_consume()
	elif body is StaticBody2D or body is TileMapLayer or body is TileMap:
		_consume()


func _consume() -> void:
	if not _active:
		return
	_active = false
	collision_layer = 0
	collision_mask = 0
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	queue_free()
