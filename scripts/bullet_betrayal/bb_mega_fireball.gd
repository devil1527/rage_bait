class_name BulletBetrayalMegaFireball
extends Area2D

## Multi-pattern Dragon Fireball projectile for Bullet Betrayal Stage 20.
## Supports normal straight shots (Mega-Drakes & Phase 1/4/8) plus specialized
## Giant Dragon escalation patterns: ZIGZAG, SPIRAL, HOMING, REBOUND, METEOR, VORTEX.

enum MotionMode {
	STRAIGHT = 0,
	ZIGZAG = 1,
	SPIRAL = 2,
	HOMING = 3,
	REBOUND = 4,
	METEOR = 5,
	VORTEX = 6,
}

const TEX_STANDARD: Texture2D = preload("res://assets/sprites/bb_mega_fireball.png")
const TEX_HUNTER: Texture2D = preload("res://assets/sprites/bb_fireball_hunter.png")
const TEX_REBOUND: Texture2D = preload("res://assets/sprites/bb_fireball_rebound.png")
const TEX_METEOR: Texture2D = preload("res://assets/sprites/bb_fireball_meteor.png")
const TEX_VORTEX: Texture2D = preload("res://assets/sprites/bb_fireball_vortex.png")

@export var speed: float = 250.0
@export var damage: int = 1
@export var max_lifetime: float = 4.6
@export var level_min_x: float = -120.0
@export var level_max_x: float = 1600.0
@export var level_min_y: float = -140.0
@export var level_max_y: float = 960.0

var motion_mode: int = MotionMode.STRAIGHT
var direction: Vector2 = Vector2.LEFT
var source_dragon: Node = null
var target_node: Node2D = null

# Pattern parameters
var wave_amplitude: float = 68.0
var wave_frequency: float = 6.2
var wave_phase: float = 0.0
var angular_turn_rate: float = 0.0
var homing_turn_rate: float = 1.35
var homing_duration: float = 1.65
var max_bounces: int = 2
var bounce_count: int = 0
var arena_bounce_min_x: float = 42.0
var arena_bounce_max_x: float = 1438.0
var arena_bounce_min_y: float = 40.0
var arena_bounce_max_y: float = 814.0

# Vortex orbital tracking
var vortex_origin: Vector2 = Vector2.ZERO
var vortex_radius: float = 34.0
var vortex_radial_speed: float = 145.0
var vortex_angle: float = 0.0

var _lifetime: float = 0.0
var _has_impacted: bool = false
var _pulse_time: float = 0.0
var _prev_wave_offset: float = 0.0
var _spin_visual_speed: float = 0.0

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
	_apply_mode_visuals()
	_update_orientation()

func setup(dir: Vector2, start_pos: Vector2, projectile_speed: float = -1.0, owner_dragon: Node = null) -> void:
	motion_mode = MotionMode.STRAIGHT
	direction = dir.normalized() if dir.length_squared() > 0.001 else Vector2.LEFT
	if projectile_speed > 0.0:
		speed = projectile_speed
	source_dragon = owner_dragon
	target_node = null
	global_position = start_pos
	_lifetime = 0.0
	_has_impacted = false
	bounce_count = 0
	_prev_wave_offset = 0.0
	angular_turn_rate = 0.0
	_apply_mode_visuals()
	_update_orientation()

func configure_pattern(mode: int, params: Dictionary = {}) -> void:
	motion_mode = mode
	if params.has("speed"):
		speed = float(params["speed"])
	if params.has("max_lifetime"):
		max_lifetime = float(params["max_lifetime"])
	if params.has("target"):
		target_node = params["target"] as Node2D
	if params.has("wave_amplitude"):
		wave_amplitude = float(params["wave_amplitude"])
	if params.has("wave_frequency"):
		wave_frequency = float(params["wave_frequency"])
	if params.has("wave_phase"):
		wave_phase = float(params["wave_phase"])
	if params.has("angular_turn_rate"):
		angular_turn_rate = float(params["angular_turn_rate"])
	if params.has("homing_turn_rate"):
		homing_turn_rate = float(params["homing_turn_rate"])
	if params.has("homing_duration"):
		homing_duration = float(params["homing_duration"])
	if params.has("max_bounces"):
		max_bounces = int(params["max_bounces"])
	if params.has("vortex_origin"):
		vortex_origin = params["vortex_origin"]
	if params.has("vortex_radius"):
		vortex_radius = float(params["vortex_radius"])
	if params.has("vortex_radial_speed"):
		vortex_radial_speed = float(params["vortex_radial_speed"])
	if params.has("vortex_angle"):
		vortex_angle = float(params["vortex_angle"])
	bounce_count = 0
	_prev_wave_offset = 0.0
	if motion_mode == MotionMode.VORTEX and vortex_origin != Vector2.ZERO:
		global_position = vortex_origin + Vector2.from_angle(vortex_angle) * vortex_radius
		direction = Vector2.from_angle(vortex_angle)
	_apply_mode_visuals()
	_update_orientation()

func _apply_mode_visuals() -> void:
	if not sprite:
		return
	sprite.scale = Vector2(0.70, 0.70)
	_spin_visual_speed = 0.0
	match motion_mode:
		MotionMode.HOMING:
			sprite.texture = TEX_HUNTER
			if glow_aura:
				glow_aura.color = Color(1.0, 0.16, 0.56, 0.16)
			if trail_particles:
				trail_particles.color = Color(1.0, 0.24, 0.62, 0.90)
		MotionMode.REBOUND:
			sprite.texture = TEX_REBOUND
			sprite.scale = Vector2(0.74, 0.74)
			_spin_visual_speed = 7.5
			if glow_aura:
				glow_aura.color = Color(0.26, 0.92, 1.0, 0.14)
			if trail_particles:
				trail_particles.color = Color(1.0, 0.72, 0.18, 0.90)
		MotionMode.METEOR:
			sprite.texture = TEX_METEOR
			sprite.scale = Vector2(0.74, 0.74)
			if glow_aura:
				glow_aura.color = Color(1.0, 0.28, 0.08, 0.16)
			if trail_particles:
				trail_particles.color = Color(1.0, 0.36, 0.10, 0.92)
		MotionMode.VORTEX:
			sprite.texture = TEX_VORTEX
			sprite.scale = Vector2(0.74, 0.74)
			_spin_visual_speed = 9.0
			if glow_aura:
				glow_aura.color = Color(1.0, 0.56, 0.14, 0.16)
			if trail_particles:
				trail_particles.color = Color(1.0, 0.64, 0.18, 0.92)
		_:
			sprite.texture = TEX_STANDARD
			sprite.scale = Vector2(0.64, 0.64)
			if glow_aura:
				glow_aura.color = Color(1.0, 0.42, 0.08, 0.14)
			if trail_particles:
				trail_particles.color = Color(1.0, 0.52, 0.14, 0.88)

func _update_orientation() -> void:
	var ang := direction.angle()
	if sprite:
		if motion_mode == MotionMode.METEOR:
			sprite.rotation = ang - PI * 0.5
		elif motion_mode != MotionMode.REBOUND and motion_mode != MotionMode.VORTEX:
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
		glow_aura.color.a = 0.11 + 0.10 * pulse

	_lifetime += delta
	if _spin_visual_speed != 0.0 and sprite:
		sprite.rotation += _spin_visual_speed * delta

	match motion_mode:
		MotionMode.ZIGZAG:
			var perp := Vector2(-direction.y, direction.x).normalized()
			var curr_wave := sin(wave_phase + _lifetime * wave_frequency) * wave_amplitude
			var wave_delta := curr_wave - _prev_wave_offset
			_prev_wave_offset = curr_wave
			global_position += direction * speed * delta + perp * wave_delta
			var effective_vel := (direction * speed) + perp * (cos(wave_phase + _lifetime * wave_frequency) * wave_frequency * wave_amplitude)
			if sprite and effective_vel.length_squared() > 1.0:
				sprite.rotation = effective_vel.angle()
		MotionMode.SPIRAL:
			direction = direction.rotated(angular_turn_rate * delta).normalized()
			global_position += direction * speed * delta
			_update_orientation()
		MotionMode.HOMING:
			if target_node and is_instance_valid(target_node) and _lifetime <= homing_duration:
				var alive_ok := true
				if "is_alive" in target_node:
					alive_ok = bool(target_node.get("is_alive"))
				if alive_ok:
					var desired := (target_node.global_position - global_position).normalized()
					var angle_diff := wrapf(desired.angle() - direction.angle(), -PI, PI)
					var max_step := homing_turn_rate * delta
					direction = direction.rotated(clampf(angle_diff, -max_step, max_step)).normalized()
			global_position += direction * speed * delta
			_update_orientation()
		MotionMode.REBOUND:
			global_position += direction * speed * delta
			_handle_rebound_walls()
		MotionMode.VORTEX:
			vortex_radius += vortex_radial_speed * delta
			vortex_angle += angular_turn_rate * delta
			var prev_pos := global_position
			global_position = vortex_origin + Vector2.from_angle(vortex_angle) * vortex_radius
			var move_vec := global_position - prev_pos
			if move_vec.length_squared() > 0.001:
				direction = move_vec.normalized()
		_:
			global_position += direction * speed * delta

	if _lifetime >= max_lifetime or _is_out_of_bounds():
		cleanup_immediately()

func _handle_rebound_walls() -> void:
	var bounced := false
	if global_position.x <= arena_bounce_min_x and direction.x < 0.0:
		global_position.x = arena_bounce_min_x
		direction.x = -direction.x
		bounced = true
	elif global_position.x >= arena_bounce_max_x and direction.x > 0.0:
		global_position.x = arena_bounce_max_x
		direction.x = -direction.x
		bounced = true

	if global_position.y <= arena_bounce_min_y and direction.y < 0.0:
		global_position.y = arena_bounce_min_y
		direction.y = -direction.y
		bounced = true
	elif global_position.y >= arena_bounce_max_y and direction.y > 0.0:
		global_position.y = arena_bounce_max_y
		direction.y = -direction.y
		bounced = true

	if bounced:
		bounce_count += 1
		direction = direction.normalized()
		if bounce_count > max_bounces:
			_impact_and_free()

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
		if "is_invulnerable" in body and bool(body.is_invulnerable):
			return
		if body.has_method("take_damage"):
			body.take_damage(damage)
		_impact_and_free()
	elif body is StaticBody2D or body is TileMap:
		if motion_mode == MotionMode.REBOUND and bounce_count < max_bounces:
			# Reflect off floor/slab/wall predictably instead of immediately despawning
			if absf(direction.y) >= absf(direction.x) or global_position.y >= arena_bounce_max_y - 24.0 or global_position.y <= arena_bounce_min_y + 24.0:
				direction.y = -direction.y
			else:
				direction.x = -direction.x
			bounce_count += 1
			direction = direction.normalized()
			global_position += direction * 10.0
			return
		# Aerial dragon patterns pass cleanly over thin jump ledges (still stopped by walls, ceiling, MainDeck)
		if body.name.begins_with("BasaltSlab") or body.name == "CalderaCrownPerch":
			return
		_impact_and_free()

func _on_area_entered(area: Area2D) -> void:
	if _has_impacted or not area:
		return
	if area.is_in_group("enemy_hurtbox") or area.is_in_group("mega_drake_hurtbox") or area.is_in_group("giant_dragon_hurtbox") or area.is_in_group("boss_armor_shield"):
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
	remove_from_group("dragon_fireballs")
	remove_from_group("mega_fireballs")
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
	remove_from_group("dragon_fireballs")
	remove_from_group("mega_fireballs")
	set_physics_process(false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	queue_free()
