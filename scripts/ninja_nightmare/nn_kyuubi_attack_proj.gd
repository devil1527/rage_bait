class_name NinjaKyuubiAttackProj
extends Area2D

## Fixed-direction boss projectile for Kyuubi's Crimson Fireballs (compact orbs) and Earthbreaker Shockwaves.
## NO long lasers. Zero post-release homing or directional arrows.
## Mode 0 (ENERGY_BALL): Compact dark-crimson sphere with glowing center and dark smoke wake along locked trajectory.
## Mode 1 (EARTHBREAKER_WAVE): Ground eruption shockwave skimming horizontally along floor_y.
## Belongs to group "nn_enemy_projectiles"; never generates or modifies player ammunition.

enum ProjKind {
	CRIMSON_ENERGY_BALL = 0,
	EARTHBREAKER_WAVE = 1,
}

const TEX_ORB: Texture2D = preload("res://assets/sprites/nn_kyuubi_energy_ball.png")
const TEX_WAVE: Texture2D = preload("res://assets/sprites/nn_kyuubi_shockwave.png")

@export var kind: ProjKind = ProjKind.CRIMSON_ENERGY_BALL
@export var speed: float = 330.0
@export var max_lifetime: float = 5.0

var direction: Vector2 = Vector2.LEFT
var age: float = 0.0
var _active: bool = true
var _arena_left: float = -40.0
var _arena_right: float = 1320.0

var _sprite: Sprite2D = null
var _col: CollisionShape2D = null
var _aura: Polygon2D = null
var _smoke_wake: Line2D = null


func _ready() -> void:
	add_to_group("nn_enemy_projectiles")
	collision_layer = 256
	collision_mask = 3
	_ensure_visuals()
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _ensure_visuals() -> void:
	if _sprite:
		return
	z_index = 5
	_smoke_wake = Line2D.new()
	_smoke_wake.z_index = -1
	_smoke_wake.width = 10.0
	_smoke_wake.default_color = Color(0.18, 0.03, 0.07, 0.65)
	_smoke_wake.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_smoke_wake.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_smoke_wake)

	_aura = Polygon2D.new()
	_aura.color = Color(0.88, 0.10, 0.24, 0.44)
	add_child(_aura)

	_sprite = Sprite2D.new()
	add_child(_sprite)

	_col = CollisionShape2D.new()
	add_child(_col)
	_apply_kind_setup()


func configure(proj_kind: ProjKind, aim_dir: Vector2, move_speed: float, left_limit: float = -40.0, right_limit: float = 1320.0) -> void:
	kind = proj_kind
	speed = maxf(60.0, move_speed)
	_arena_left = left_limit
	_arena_right = right_limit
	if aim_dir.length_squared() > 0.0001:
		direction = aim_dir.normalized()
	else:
		direction = Vector2.LEFT
	_ensure_visuals()
	_apply_kind_setup()


func _apply_kind_setup() -> void:
	if kind == ProjKind.CRIMSON_ENERGY_BALL:
		_sprite.texture = TEX_ORB
		_sprite.position = Vector2.ZERO
		rotation = 0.0
		var circ := CircleShape2D.new()
		circ.radius = 10.5
		_col.shape = circ
		_col.position = Vector2.ZERO
		_aura.polygon = PackedVector2Array([
			Vector2(-15, -6), Vector2(-6, -15), Vector2(6, -15), Vector2(15, -6),
			Vector2(15, 6), Vector2(6, 15), Vector2(-6, 15), Vector2(-15, 6),
		])
		if _smoke_wake:
			_smoke_wake.visible = true
			_smoke_wake.width = 13.0
			_smoke_wake.points = PackedVector2Array([Vector2.ZERO, -direction * 42.0])
		collision_mask = 1
	else:
		_sprite.texture = TEX_WAVE
		_sprite.position = Vector2(0.0, -20.0)
		_sprite.flip_h = (direction.x < 0.0)
		rotation = 0.0
		var rect := RectangleShape2D.new()
		rect.size = Vector2(44.0, 34.0)
		_col.shape = rect
		_col.position = Vector2(0.0, -17.0)
		_aura.polygon = PackedVector2Array([
			Vector2(-32, 0), Vector2(-18, -36), Vector2(0, -44), Vector2(18, -36), Vector2(32, 0),
		])
		if _smoke_wake:
			_smoke_wake.visible = false
		# Shockwave skims across floor unobstructed by terrain tiles (hits player Hurtbox only)
		collision_mask = 1


func _physics_process(delta: float) -> void:
	if not _active:
		return
	age += delta
	if age >= max_lifetime:
		queue_free()
		return
	# Strictly straight non-homing fixed velocity locked on release
	position += direction * speed * delta
	if global_position.x < _arena_left - 80.0 or global_position.x > _arena_right + 80.0 or global_position.y < -300.0 or global_position.y > 680.0:
		queue_free()
		return
	if kind == ProjKind.CRIMSON_ENERGY_BALL and _sprite:
		_sprite.rotation += 11.0 * delta
	if _aura:
		_aura.color.a = 0.28 + 0.22 * absf(sin(age * 20.0))


func _on_area_entered(area: Area2D) -> void:
	if not _active or area == null:
		return
	if area.is_in_group("player_hurtbox"):
		var parent := area.get_parent()
		if parent and parent.has_method("take_damage"):
			parent.take_damage(1)
		if kind == ProjKind.CRIMSON_ENERGY_BALL:
			_consume()


func _on_body_entered(body: Node) -> void:
	if not _active or body == null:
		return
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(1)
		if kind == ProjKind.CRIMSON_ENERGY_BALL:
			_consume()
	elif kind == ProjKind.CRIMSON_ENERGY_BALL and (body is StaticBody2D or body is TileMapLayer or body is TileMap):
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
