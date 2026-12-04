class_name BulletBetrayalMegaFireball
extends Area2D

## 5x Giant Fireball projectile launched by Mega-Drakes and the Infernal Dragon Archon in Stage 20.
## Renders crisp 120x80 fire artwork around a fair 22px radius molten core hitbox so
## players retain ~40px jump clearance on the caldera deck and headroom under upper shots.

@export var speed: float = 250.0
@export var damage: int = 1
@export var max_lifetime: float = 4.2
@export var level_min_x: float = -80.0
@export var level_max_x: float = 1440.0
@export var level_min_y: float = -80.0
@export var level_max_y: float = 560.0

var direction: Vector2 = Vector2.LEFT
var source_dragon: Node = null
var _lifetime: float = 0.0
var _has_impacted: bool = false
var _pulse_time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var glow_aura: ColorRect = $GlowAura
@onready var trail_particles: CPUParticles2D = $TrailParticles
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	z_index = 2
	add_to_group("dragon_fireballs")
	add_to_group("mega_fireballs")
	add_to_group("hazards")
	collision_layer = 256
	collision_mask = 3
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_update_orientation()

func setup(dir: Vector2, start_pos: Vector2, projectile_speed: float = -1.0, owner_dragon: Node = null) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.001 else Vector2.LEFT
	if projectile_speed > 0.0:
		speed = projectile_speed
	source_dragon = owner_dragon
	global_position = start_pos
	_lifetime = 0.0
	_has_impacted = false
	_update_orientation()

func _update_orientation() -> void:
	var ang := direction.angle()
	if sprite:
		sprite.rotation = ang
	if trail_particles:
		trail_particles.direction = -direction
		trail_particles.emitting = true

func _physics_process(delta: float) -> void:
	if _has_impacted:
		return
	_pulse_time += delta * 22.0
	if glow_aura:
		var pulse := 0.5 + 0.5 * sin(_pulse_time)
		glow_aura.color = Color(1.0, 0.42 + 0.22 * pulse, 0.08, 0.10 + 0.10 * pulse)

	global_position += direction * speed * delta
	_lifetime += delta
	if _lifetime >= max_lifetime or _is_out_of_bounds():
		cleanup_immediately()

func _is_out_of_bounds() -> bool:
	return (
		global_position.x <= level_min_x
		or global_position.x >= level_max_x
		or global_position.y <= level_min_y
		or global_position.y >= level_max_y
	)

func _on_body_entered(body: Node2D) -> void:
	if _has_impacted or not body:
		return
	if body == source_dragon or body is BulletBetrayalEnemySoldier or body.is_in_group("enemies") or body.is_in_group("fire_drakes") or body.is_in_group("mega_drakes") or body.is_in_group("boss_armor_collider"):
		return
	if body is BulletBetrayalPlayer or body.is_in_group("player"):
		if "is_alive" in body and not body.is_alive:
			return
		if body.has_method("take_damage"):
			body.take_damage(damage)
		_impact_and_free()
	elif body is StaticBody2D or body is TileMap:
		_impact_and_free()

func _on_area_entered(area: Area2D) -> void:
	if _has_impacted or not area:
		return
	if area.is_in_group("enemy_hurtbox") or area.is_in_group("mega_drake_hurtbox") or area.is_in_group("giant_dragon_hurtbox"):
		return
	if area.is_in_group("player_hurtbox"):
		var player_node := area.get_parent()
		if player_node and player_node.has_method("take_damage"):
			if "is_alive" in player_node and not player_node.is_alive:
				return
			player_node.take_damage(damage)
		_impact_and_free()

func _impact_and_free() -> void:
	if _has_impacted:
		return
	_has_impacted = true
	set_physics_process(false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if trail_particles:
		trail_particles.emitting = false
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.32, 1.32), 0.06)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.06)
	tween.tween_callback(queue_free)

func cleanup_immediately() -> void:
	_has_impacted = true
	set_physics_process(false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	queue_free()
