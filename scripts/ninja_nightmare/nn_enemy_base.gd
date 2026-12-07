class_name NinjaEnemyBase
extends CharacterBody2D

## Base enemy class for Ninja Nightmare.
## Handles 1-hit elimination (or configurable elite max_health), inert corpse cleanup
## so dead enemies never collide/block/re-count, safe re-homing on respawn/revive,
## and full reset on stage retry.

signal eliminated(enemy: NinjaEnemyBase)

@export var max_health: int = 1
@export var gravity: float = 1120.0
@export var detection_range: float = 340.0
@export var facing_direction: int = -1

var current_health: int = 1
var is_dead: bool = false

var _spawn_pos: Vector2 = Vector2.ZERO
var _origin_x: float = 0.0
var _initial_facing: int = -1
var _base_body_layer: int = 16
var _base_body_mask: int = 3
var _base_hurt_layer: int = 16
var _base_hurt_mask: int = 1153

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D")
@onready var hurtbox: Area2D = get_node_or_null("Hurtbox")
@onready var hurtbox_col: CollisionShape2D = get_node_or_null("Hurtbox/CollisionShape2D")
@onready var alert_icon: Label = get_node_or_null("AlertIcon")


func _ready() -> void:
	add_to_group("enemies")
	_spawn_pos = global_position
	_origin_x = global_position.x
	_initial_facing = facing_direction
	_base_body_layer = collision_layer
	_base_body_mask = collision_mask
	if hurtbox:
		_base_hurt_layer = hurtbox.collision_layer
		_base_hurt_mask = hurtbox.collision_mask
	current_health = max_health
	if alert_icon:
		alert_icon.visible = false
	_update_facing()


func _get_active_player() -> Node2D:
	var tree := get_tree()
	if not tree:
		return null
	var players := tree.get_nodes_in_group("player")
	for p in players:
		if is_instance_valid(p) and p is Node2D and p.is_inside_tree():
			if "is_alive" in p and p.is_alive:
				return p
	return null


func _update_facing() -> void:
	if sprite:
		# Base sprites face RIGHT; flip horizontally when facing LEFT
		sprite.flip_h = (facing_direction < 0)


func take_hit(damage: int = 1) -> void:
	if is_dead:
		return
	current_health -= maxi(1, damage)
	if current_health > 0:
		if AudioManager:
			AudioManager.play_sfx("enemy_hit")
		if sprite:
			sprite.modulate = Color(1.0, 0.4, 0.4, 1.0)
			var tw := create_tween()
			tw.tween_property(sprite, "modulate", Color.WHITE, 0.14)
		return

	is_dead = true
	visible = false
	velocity = Vector2.ZERO
	# Clear layers immediately so same-frame projectiles/hurtboxes cannot hit or collide with dead corpses
	collision_layer = 0
	collision_mask = 0
	if hurtbox:
		hurtbox.collision_layer = 0
		hurtbox.collision_mask = 0
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", true)
	if alert_icon:
		alert_icon.visible = false
	set_physics_process(false)

	if AudioManager:
		AudioManager.play_sfx("enemy_kill")
	eliminated.emit(self)


func reset_alive_after_player_respawn() -> void:
	## Called on living enemies when player respawns or revives so enemies do not camp on player.
	if is_dead:
		return
	global_position = _spawn_pos
	_origin_x = _spawn_pos.x
	velocity = Vector2.ZERO
	facing_direction = _initial_facing
	if alert_icon:
		alert_icon.visible = false
	_update_facing()
	_on_alive_respawn_reset()


func _on_alive_respawn_reset() -> void:
	pass


func reset_full_run() -> void:
	## Full stage retry: revives enemy cleanly at initial spawn state.
	is_dead = false
	current_health = max_health
	global_position = _spawn_pos
	_origin_x = _spawn_pos.x
	velocity = Vector2.ZERO
	facing_direction = _initial_facing
	visible = true
	collision_layer = _base_body_layer
	collision_mask = _base_body_mask
	if hurtbox:
		hurtbox.collision_layer = _base_hurt_layer
		hurtbox.collision_mask = _base_hurt_mask
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", false)
	if alert_icon:
		alert_icon.visible = false
	if sprite:
		sprite.modulate = Color.WHITE
	set_physics_process(true)
	_update_facing()
	_on_full_run_reset()


func _on_full_run_reset() -> void:
	pass
