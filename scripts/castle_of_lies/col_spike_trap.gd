class_name ColSpikeTrap
extends Node2D

## Concealed medieval castle floor spike trap.
## Completely invisible in idle state so floor looks completely seamless.
## Erupts suddenly when the player steps across its trigger band, with zero advance warnings,
## and resets deterministically back to concealed state on retry.

signal trap_sprung(trap: ColSpikeTrap)

@export var trigger_width: float = 42.0
@export var trigger_height: float = 20.0

var _sprung: bool = false
var _emerged_tween: Tween = null

@onready var sprite: Sprite2D = get_node_or_null("SpikeSprite")
@onready var trigger_area: Area2D = get_node_or_null("TriggerArea")
@onready var trigger_shape: CollisionShape2D = get_node_or_null("TriggerArea/CollisionShape2D")
@onready var hazard_area: Area2D = get_node_or_null("HazardArea")
@onready var hazard_shape: CollisionShape2D = get_node_or_null("HazardArea/CollisionShape2D")


func _ready() -> void:
	add_to_group("col_spike_traps")
	if trigger_shape and trigger_shape.shape is RectangleShape2D:
		(trigger_shape.shape as RectangleShape2D).size = Vector2(trigger_width, trigger_height)
	if trigger_shape:
		trigger_shape.position = Vector2(0.0, -trigger_height * 0.5)
	if trigger_area and not trigger_area.body_entered.is_connected(_on_trigger_body_entered):
		trigger_area.body_entered.connect(_on_trigger_body_entered)
	if hazard_area:
		hazard_area.add_to_group("col_hazard")
		if not hazard_area.body_entered.is_connected(_on_hazard_body_entered):
			hazard_area.body_entered.connect(_on_hazard_body_entered)
	reset_trap()


func is_active() -> bool:
	return _sprung


func _physics_process(_delta: float) -> void:
	if not _sprung and trigger_area and trigger_area.monitoring:
		for body in trigger_area.get_overlapping_bodies():
			if _is_valid_living_player(body):
				trigger_spikes()
				break


func _on_trigger_body_entered(body: Node2D) -> void:
	if _is_valid_living_player(body):
		trigger_spikes()


func _on_hazard_body_entered(body: Node2D) -> void:
	if _sprung and _is_valid_living_player(body):
		(body as ColPlayer).die("Hidden floor spikes")


func _is_valid_living_player(body: Node) -> bool:
	if not is_instance_valid(body) or not (body is ColPlayer):
		return false
	var player := body as ColPlayer
	if not player.is_alive:
		return false
	# Guard against stale broadphase overlaps on the exact frame a player teleports on retry.
	return absf(player.global_position.x - global_position.x) <= trigger_width * 0.85 and absf(player.global_position.y - global_position.y) <= 48.0


func trigger_spikes() -> void:
	if _sprung:
		return
	_sprung = true
	if AudioManager:
		AudioManager.play_sfx("col_spikes")

	if _emerged_tween:
		_emerged_tween.kill()
		_emerged_tween = null

	if sprite:
		sprite.visible = true
		sprite.position = Vector2(0.0, 6.0)
		_emerged_tween = create_tween()
		_emerged_tween.tween_property(sprite, "position:y", -12.0, 0.04)

	if hazard_area:
		hazard_area.collision_layer = 4
		hazard_area.set_deferred("monitoring", true)
		hazard_area.set_deferred("monitorable", true)
	if hazard_shape:
		hazard_shape.set_deferred("disabled", false)

	trap_sprung.emit(self)

	# Immediate lethal check against players already atop the trap
	if trigger_area and trigger_area.monitoring:
		for body in trigger_area.get_overlapping_bodies():
			if _is_valid_living_player(body):
				(body as ColPlayer).die("Hidden floor spikes")
				break
	if hazard_area and hazard_area.monitoring:
		for body in hazard_area.get_overlapping_bodies():
			if _is_valid_living_player(body):
				(body as ColPlayer).die("Hidden floor spikes")
				break


func reset_trap() -> void:
	_sprung = false
	if _emerged_tween:
		_emerged_tween.kill()
		_emerged_tween = null
	if sprite:
		sprite.visible = false
		sprite.position = Vector2(0.0, 12.0)
	if hazard_area:
		hazard_area.collision_layer = 0
		hazard_area.set_deferred("monitoring", false)
		hazard_area.set_deferred("monitorable", false)
	if hazard_shape:
		hazard_shape.set_deferred("disabled", true)
