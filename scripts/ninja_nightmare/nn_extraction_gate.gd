class_name NinjaExtractionGate
extends Area2D

## Torii Shrine Extraction Gate for Ninja Nightmare.
## Unlocks once all required stage enemies are eliminated.

signal extraction_reached

@export var required_enemies: int = 10

var is_unlocked: bool = false
var _eliminated: int = 0

var _tex_locked: Texture2D
var _tex_open: Texture2D

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var hint_label: Label = get_node_or_null("HintLabel")


func _ready() -> void:
	_tex_locked = load("res://assets/sprites/nn_torii_locked.png")
	_tex_open = load("res://assets/sprites/nn_torii_open.png")
	body_entered.connect(_on_body_entered)
	update_progress(0, required_enemies)


func update_progress(eliminated: int, total: int) -> void:
	_eliminated = eliminated
	required_enemies = maxi(1, total)
	is_unlocked = (_eliminated >= required_enemies)
	if sprite:
		sprite.texture = _tex_open if is_unlocked else _tex_locked
	if hint_label:
		if is_unlocked:
			hint_label.text = "EXIT OPEN"
			hint_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.9, 1.0))
		else:
			hint_label.text = "%d / %d" % [_eliminated, required_enemies]
			hint_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.55, 0.95))


func reset_gate() -> void:
	is_unlocked = false
	update_progress(0, required_enemies)


func _on_body_entered(body: Node) -> void:
	if not is_instance_valid(body) or not body.is_in_group("player"):
		return
	if body.get("is_alive") != true:
		return
	if is_unlocked:
		extraction_reached.emit()
	else:
		if AudioManager:
			AudioManager.play_sfx("warning")
