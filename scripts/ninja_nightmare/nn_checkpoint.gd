class_name NinjaCheckpoint
extends Area2D

## Moonlit Lantern Checkpoint for Ninja Nightmare.
## Activates once on player touch, saving the active respawn coordinates while preserving
## progress across normal checkpoint respawns. Resets only on full stage retry.

signal activated(checkpoint: NinjaCheckpoint)

var is_activated: bool = false

var _tex_off: Texture2D
var _tex_on: Texture2D

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var status_label: Label = get_node_or_null("StatusLabel")
@onready var respawn_marker: Marker2D = get_node_or_null("RespawnMarker")


func _ready() -> void:
	add_to_group("nn_checkpoints")
	_tex_off = load("res://assets/sprites/nn_lantern_off.png")
	_tex_on = load("res://assets/sprites/nn_lantern_on.png")
	body_entered.connect(_on_body_entered)
	_refresh_visuals()


func get_respawn_position() -> Vector2:
	if respawn_marker:
		return respawn_marker.global_position
	return global_position + Vector2(0.0, -6.0)


func activate() -> void:
	if is_activated:
		return
	is_activated = true
	_refresh_visuals()
	if AudioManager:
		AudioManager.play_sfx("nn_checkpoint")
	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "scale", Vector2(1.22, 1.22), 0.1)
		tw.tween_property(sprite, "scale", Vector2.ONE, 0.14)
	if status_label:
		status_label.visible = true
		status_label.modulate.a = 1.0
		var lbl_tw := create_tween()
		lbl_tw.tween_interval(1.1)
		lbl_tw.tween_property(status_label, "modulate:a", 0.0, 0.35)
		lbl_tw.tween_callback(func(): if is_instance_valid(status_label): status_label.visible = false)
	activated.emit(self)


func reset_checkpoint() -> void:
	is_activated = false
	if status_label:
		status_label.visible = false
		status_label.modulate.a = 1.0
	_refresh_visuals()


func _refresh_visuals() -> void:
	if sprite:
		sprite.texture = _tex_on if is_activated else _tex_off


func _on_body_entered(body: Node) -> void:
	if is_activated or not is_instance_valid(body):
		return
	if body.is_in_group("player") and body.get("is_alive") == true:
		activate()
