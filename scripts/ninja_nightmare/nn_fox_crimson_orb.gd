class_name NinjaFoxCrimsonOrb
extends Area2D

## Straight-line supernatural crimson energy projectile fired by Nine-Tailed Foxes.
## Travels along the exact direction computed toward the player's position at the moment
## of release (no post-release homing/curvature), renders a matching dark-crimson glow
## and smoky wake, hits player/terrain cleanly, and never counts as player ammunition.

@export var speed: float = 285.0
@export var max_lifetime: float = 4.2

const TRAIL_CAP: int = 8
const TEXTURE_PRIMARY_ORB: Texture2D = preload("res://assets/sprites/nn_fox_crimson_orb.png")
const TEXTURE_SECONDARY_ORB: Texture2D = preload("res://assets/sprites/nn_fox_blazing_orb_2.png")
const TEXTURE_TERTIARY_ORB: Texture2D = preload("res://assets/sprites/nn_fox_inferno_orb_3.png")

const ORB_TEXTURES: Array[Texture2D] = [TEXTURE_PRIMARY_ORB, TEXTURE_SECONDARY_ORB, TEXTURE_TERTIARY_ORB]
const ORB_TRAIL_MODULATES: Array[Color] = [Color.WHITE, Color(1.0, 0.84, 0.56, 1.0), Color(1.0, 0.62, 0.92, 1.0)]
const ORB_TRAIL_WIDTHS: Array[float] = [8.0, 9.5, 11.0]
const ORB_TRAIL_MAX_LENS: Array[float] = [44.0, 52.0, 60.0]
const ORB_SPIN_RATES: Array[float] = [7.5, -10.5, 14.0]
const ORB_BASE_SCALES: Array[float] = [1.0, 1.10, 1.20]
const ORB_PULSE_SPEEDS: Array[float] = [18.0, 22.0, 26.0]
const ORB_AURA_BASE_COLORS: Array[Color] = [
	Color(0.95, 0.12, 0.24, 0.36),
	Color(1.0, 0.34, 0.14, 0.42),
	Color(1.0, 0.16, 0.52, 0.48),
]

@export var fireball_variant: int = 0

var direction: Vector2 = Vector2.RIGHT
var age: float = 0.0
var _active: bool = true
var _pulse: float = 0.0
var _variant_idx: int = 0
var _trail_locked: bool = false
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
	_apply_variant_visuals()
	_sync_straight_trail(0.0)
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func set_fireball_variant(variant: int) -> void:
	fireball_variant = variant
	_apply_variant_visuals()


func _apply_variant_visuals() -> void:
	_variant_idx = clampi(fireball_variant, 0, ORB_TEXTURES.size() - 1)
	_trail_locked = false
	if orb_sprite:
		orb_sprite.texture = ORB_TEXTURES[_variant_idx]
	if trail_line:
		trail_line.modulate = ORB_TRAIL_MODULATES[_variant_idx]
		trail_line.width = ORB_TRAIL_WIDTHS[_variant_idx]


func set_initial_velocity(aim_dir: Vector2, projectile_speed: float = 285.0) -> void:
	_trail_locked = false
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
	if global_position.x < -120.0 or global_position.x > 5800.0 or global_position.y < -360.0 or global_position.y > 680.0:
		queue_free()
		return

	_pulse += delta * ORB_PULSE_SPEEDS[_variant_idx]
	var base_scale: float = ORB_BASE_SCALES[_variant_idx]
	if orb_sprite:
		orb_sprite.rotation += delta * ORB_SPIN_RATES[_variant_idx]
		var s := base_scale + 0.09 * sin(_pulse)
		orb_sprite.scale = Vector2(s, s)
	if outer_aura:
		var base_col: Color = ORB_AURA_BASE_COLORS[_variant_idx]
		outer_aura.color = Color(base_col.r, base_col.g, base_col.b, base_col.a + 0.14 * sin(_pulse * 1.3))
		var ascl := base_scale + 0.06 + 0.14 * cos(_pulse)
		outer_aura.scale = Vector2(ascl, ascl)

	if not _trail_locked:
		var max_tail: float = ORB_TRAIL_MAX_LENS[_variant_idx]
		var tail_len: float = minf(max_tail, age * speed * 0.45)
		_sync_straight_trail(tail_len)
		if tail_len >= max_tail:
			_trail_locked = true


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
