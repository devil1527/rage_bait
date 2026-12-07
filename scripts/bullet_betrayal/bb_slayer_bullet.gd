class_name BulletBetrayalSlayerBullet
extends Area2D

## Special 11th Dragon-Slayer projectile for Bullet Betrayal Stage 20.
## Collision-isolated onto Layer 11 (1024), masking Layer 2 terrain (2) and
## Layer 13 Giant Dragon Hurtbox (4096). Cannot damage mini-dragons or regular enemies.

@export var speed: float = 760.0
@export var damage: int = 1
@export var max_lifetime: float = 2.2

var direction: Vector2 = Vector2.RIGHT
var _lifetime: float = 0.0
var _has_impacted: bool = false
var _pulse_time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var halo_rect: ColorRect = get_node_or_null("HaloRect")
@onready var trail_particles: CPUParticles2D = get_node_or_null("TrailParticles")

func _ready() -> void:
	z_index = 4
	add_to_group("slayer_bullets")
	collision_layer = 1024
	collision_mask = 4098 # 2 (Terrain) | 4096 (Giant Dragon Hurtbox)
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_update_rotation()

func setup(dir: Vector2, start_pos: Vector2) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	global_position = start_pos
	_lifetime = 0.0
	_has_impacted = false
	_update_rotation()

func _update_rotation() -> void:
	if sprite:
		sprite.flip_h = (direction.x < 0.0)
	if trail_particles:
		trail_particles.direction = -direction
		trail_particles.emitting = true

func _physics_process(delta: float) -> void:
	if _has_impacted:
		return
	_pulse_time += delta * 26.0
	if halo_rect:
		var pulse := 0.5 + 0.5 * sin(_pulse_time)
		halo_rect.color = Color(0.28, 0.92 + 0.08 * pulse, 1.0, 0.34 + 0.20 * pulse)

	global_position += direction * speed * delta
	_lifetime += delta
	if _lifetime >= max_lifetime or global_position.x < -80.0 or global_position.x > 1620.0:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if _has_impacted or not body:
		return
	# Never strike player or mini dragons/enemies, nor pass-through boss scale ward once exposed.
	if body.is_in_group("player") or body.is_in_group("enemies") or body.is_in_group("fire_drakes") or body.is_in_group("mega_drakes"):
		return
	if body.is_in_group("boss_armor_collider"):
		return
	if body is StaticBody2D or body is TileMap:
		_impact_and_free()

func _on_area_entered(area: Area2D) -> void:
	if _has_impacted or not area:
		return
	# Strict Rule 8: Slayer bullet damages ONLY the Giant Final Dragon's weak-point hurtbox.
	if area.is_in_group("enemy_hurtbox") or area.is_in_group("mega_drake_hurtbox"):
		return
	if area.owner and area.owner.is_in_group("enemies"):
		return
	if not area.is_in_group("giant_dragon_hurtbox"):
		return

	var boss: Node = area.owner if area.owner else area.get_parent()
	if boss and boss.has_method("take_slayer_hit"):
		if "is_shield_broken" in boss and not bool(boss.is_shield_broken):
			_impact_and_free()
			return
		_has_impacted = true
		boss.take_slayer_hit(damage)
		_impact_and_free()

func _impact_and_free() -> void:
	_has_impacted = true
	set_physics_process(false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if trail_particles:
		trail_particles.emitting = false
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.75, 1.75), 0.06)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.06)
	tween.tween_callback(queue_free)
