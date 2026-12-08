class_name NinjaCollapsingPlatform
extends Node2D

## Collapsing cracked rooftop bridge for Ninja Nightmare Stage 5.
## Stays solid until the player lands cleanly atop the platform surface, trembles
## visibly with an amber warning sprite for warning_duration seconds, then drops
## solidity cleanly for respawn_duration before reforming once clear.

enum PlatformState { INTACT, WARNING, COLLAPSED }

@export var warning_duration: float = 0.65
@export var respawn_duration: float = 2.40

var _state: int = PlatformState.INTACT
var _state_timer: float = 0.0
var _shake_time: float = 0.0

var _tex_intact: Texture2D
var _tex_warn: Texture2D

@onready var deck_body: StaticBody2D = get_node_or_null("DeckBody")
@onready var deck_shape: CollisionShape2D = get_node_or_null("DeckBody/CollisionShape2D")
@onready var deck_sprite: Sprite2D = get_node_or_null("DeckSprite")
@onready var step_detector: Area2D = get_node_or_null("StepDetector")


func _ready() -> void:
	_tex_intact = load("res://assets/sprites/nn_collapsing_intact.png")
	_tex_warn = load("res://assets/sprites/nn_collapsing_warn.png")
	reset_hazard()


func reset_hazard() -> void:
	_state = PlatformState.INTACT
	_state_timer = 0.0
	_shake_time = 0.0
	_apply_intact_visuals()


func _apply_intact_visuals() -> void:
	if deck_body:
		deck_body.collision_layer = 2
	if deck_shape:
		deck_shape.disabled = false
	if deck_sprite:
		deck_sprite.position = Vector2.ZERO
		deck_sprite.modulate = Color.WHITE
		if _tex_intact:
			deck_sprite.texture = _tex_intact


func _physics_process(delta: float) -> void:
	match _state:
		PlatformState.INTACT:
			if _is_player_standing_on_deck():
				_enter_warning_state()
		PlatformState.WARNING:
			_state_timer -= delta
			_shake_time += delta * 46.0
			if deck_sprite:
				deck_sprite.position = Vector2(sin(_shake_time) * 2.4, cos(_shake_time * 1.3) * 1.0)
			if _state_timer <= 0.0:
				_enter_collapsed_state()
		PlatformState.COLLAPSED:
			_state_timer -= delta
			if _state_timer <= 0.0 and not _is_player_inside_deck_volume():
				reset_hazard()


func _is_player_standing_on_deck() -> bool:
	if not step_detector:
		return false
	for body in step_detector.get_overlapping_bodies():
		if body is CharacterBody2D and body.is_in_group("player"):
			if "is_alive" in body and not body.is_alive:
				continue
			# Require player standing atop the deck (feet near or above deck top, not jumping up from under)
			if body.is_on_floor() and body.global_position.y <= global_position.y - 12.0:
				return true
	return false


func _is_player_inside_deck_volume() -> bool:
	if not step_detector:
		return false
	for body in step_detector.get_overlapping_bodies():
		if body is Node and body.is_in_group("player"):
			return true
	return false


func _enter_warning_state() -> void:
	_state = PlatformState.WARNING
	_state_timer = warning_duration
	_shake_time = 0.0
	if deck_sprite and _tex_warn:
		deck_sprite.texture = _tex_warn
	if AudioManager:
		AudioManager.play_sfx("warning")


func _enter_collapsed_state() -> void:
	_state = PlatformState.COLLAPSED
	_state_timer = respawn_duration
	if deck_body:
		deck_body.collision_layer = 0
	if deck_shape:
		deck_shape.disabled = true
	if deck_sprite:
		deck_sprite.position = Vector2(0.0, 5.0)
		deck_sprite.modulate = Color(1.0, 0.72, 0.62, 0.24)


func get_platform_state() -> int:
	return _state


func is_platform_solid() -> bool:
	return _state != PlatformState.COLLAPSED
