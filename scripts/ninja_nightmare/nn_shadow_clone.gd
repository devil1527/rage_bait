class_name NinjaShadowClone
extends Node2D

## Deceptive Shadow Clone summoned by Shadow Master in Phases 2 and 3 (Stage 15).
## Strict gameplay rules:
## - NOT an extra enemy (never joins "enemies" group; never counts toward TARGETS).
## - Distinguishable from the real boss by ghostly translucent silhouette tint, subtle flicker,
##   and absence of the real boss's golden recover vulnerability seal / transition aura.
## - Consumes a carelessly thrown player Shuriken cleanly without hurting the boss or dropping free ammo.
## - Either fires 1 avoidable shadowy Shuriken or executes a harmless feint dissolve puff.

signal clone_shattered(clone: NinjaShadowClone)

const ENEMY_SHURIKEN_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_enemy_shuriken.tscn")

@export var facing_direction: int = -1
@export var telegraph_duration: float = 0.44
@export var lifetime: float = 1.65
@export var is_feint_clone: bool = false
@export var projectile_speed: float = 228.0
@export var allow_diagonal_aim: bool = false

var _age: float = 0.0
var _fired: bool = false
var _shattered: bool = false
var _target_player: Node2D = null

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var hurtbox: Area2D = get_node_or_null("Hurtbox")
@onready var hurtbox_col: CollisionShape2D = get_node_or_null("Hurtbox/CollisionShape2D")
@onready var telegraph_ring: Line2D = get_node_or_null("TelegraphRing")

var _tex_prepare: Texture2D
var _tex_throw: Texture2D


func _ready() -> void:
	add_to_group("nn_shadow_clones")
	_tex_prepare = load("res://assets/sprites/nn_boss_shadow_prepare.png")
	_tex_throw = load("res://assets/sprites/nn_boss_shadow_throw.png")
	if sprite:
		if _tex_prepare:
			sprite.texture = _tex_prepare
		sprite.flip_h = (facing_direction < 0)
		sprite.modulate = Color(0.84, 0.42, 0.62, 0.64)
	if telegraph_ring:
		telegraph_ring.visible = true
		telegraph_ring.scale = Vector2(0.75, 0.75)


func setup_clone(pos: Vector2, player: Node2D, feint_only: bool = false, shot_speed: float = 228.0, diagonal_ok: bool = false) -> void:
	global_position = pos
	_target_player = player
	is_feint_clone = feint_only
	projectile_speed = shot_speed
	allow_diagonal_aim = diagonal_ok
	if player and is_instance_valid(player):
		facing_direction = 1 if player.global_position.x >= global_position.x else -1
	if sprite:
		sprite.flip_h = (facing_direction < 0)


func is_real_boss() -> bool:
	return false


func is_shattered() -> bool:
	return _shattered


func _physics_process(delta: float) -> void:
	if _shattered:
		return
	_age += delta
	if sprite:
		sprite.position.x = sin(_age * 32.0) * 1.4
		var base_a := 0.64 if _age < lifetime - 0.25 else clampf((lifetime - _age) / 0.25, 0.0, 1.0) * 0.64
		sprite.modulate = Color(0.84, 0.42, 0.62, base_a)
	if telegraph_ring and not _fired:
		var t := clampf(_age / maxf(0.1, telegraph_duration), 0.0, 1.0)
		telegraph_ring.scale = Vector2(lerpf(0.72, 1.12, t), lerpf(0.72, 1.12, t))

	if not _fired and _age >= telegraph_duration:
		_fired = true
		if telegraph_ring:
			telegraph_ring.visible = false
		if is_feint_clone:
			_dissolve_vanish("FEINT")
			return
		_fire_phantom_shuriken()

	if _age >= lifetime:
		_dissolve_vanish("")


func _fire_phantom_shuriken() -> void:
	if _shattered or not ENEMY_SHURIKEN_SCENE or not get_parent():
		return
	var dir_x := float(facing_direction if facing_direction != 0 else -1)
	var aim := Vector2(dir_x, 0.0)
	var origin := global_position + Vector2(22.0 * dir_x, -4.0)
	if allow_diagonal_aim and _target_player and is_instance_valid(_target_player):
		var diff := _target_player.global_position - origin
		if absf(diff.x) > 55.0:
			var ang := clampf(atan2(diff.y, absf(diff.x)), deg_to_rad(-24.0), deg_to_rad(24.0))
			aim = Vector2(cos(ang) * dir_x, sin(ang)).normalized()

	var proj := ENEMY_SHURIKEN_SCENE.instantiate() as Area2D
	if not proj:
		return
	if "speed" in proj:
		proj.speed = projectile_speed
	get_parent().add_child(proj)
	var psp := proj.get_node_or_null("Sprite2D") as Sprite2D
	if psp:
		psp.modulate = Color(0.84, 0.44, 0.96, 0.92)
	if proj.has_method("setup"):
		proj.setup(aim, origin)
	if sprite and _tex_throw:
		sprite.texture = _tex_throw


func on_hit_by_player_shuriken() -> void:
	## Called cleanly by NinjaShuriken: wastes shot on illusion, never drops ammo, never hurts boss.
	if _shattered:
		return
	_shattered = true
	if AudioManager:
		AudioManager.play_sfx("dry_fire")
	clone_shattered.emit(self)
	_dissolve_vanish("ILLUSION!")


func _dissolve_vanish(callout_text: String) -> void:
	_shattered = true
	if telegraph_ring:
		telegraph_ring.visible = false
	if hurtbox:
		hurtbox.collision_layer = 0
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", true)

	var host := get_parent()
	if host and is_inside_tree():
		var puff := Line2D.new()
		puff.z_index = 4
		puff.closed = true
		puff.width = 2.4
		puff.global_position = global_position
		puff.default_color = Color(0.84, 0.36, 0.56, 0.82)
		puff.points = PackedVector2Array([
			Vector2(-16, 0), Vector2(-11, -11), Vector2(0, -16), Vector2(11, -11),
			Vector2(16, 0), Vector2(11, 11), Vector2(0, 16), Vector2(-11, 11),
		])
		host.add_child(puff)
		var tw := puff.create_tween()
		tw.tween_property(puff, "scale", Vector2(2.1, 2.1), 0.20)
		tw.parallel().tween_property(puff, "modulate:a", 0.0, 0.20)
		tw.tween_callback(puff.queue_free)

		if callout_text != "":
			var lbl := Label.new()
			lbl.z_index = 6
			lbl.text = callout_text
			lbl.global_position = global_position + Vector2(-26, -42)
			lbl.add_theme_font_size_override("font_size", 11)
			lbl.add_theme_color_override("font_color", Color(0.92, 0.52, 0.72, 1.0))
			host.add_child(lbl)
			var ltw := lbl.create_tween()
			ltw.tween_property(lbl, "global_position:y", lbl.global_position.y - 16.0, 0.38)
			ltw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.38)
			ltw.tween_callback(lbl.queue_free)

	queue_free()
