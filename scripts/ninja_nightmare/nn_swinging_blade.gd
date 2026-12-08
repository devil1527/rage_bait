class_name NinjaSwingingBlade
extends Node2D

## Swinging crescent blade hazard anchored to an overhead beam.
## Node origin sits cleanly on the overhead support beam anchor; the steel crescent
## blade swings beneath it on a visible chain. Only the crescent blade itself deals
## damage (layer 4 / group "hazard"), never invisible air above or beside the arc.

@export var chain_length: float = 92.0
@export var max_swing_angle_deg: float = 48.0
@export var swing_frequency: float = 2.05
@export var initial_phase_rad: float = 0.0

var _elapsed: float = 0.0
var _current_angle_rad: float = 0.0

@onready var chain_line: Line2D = get_node_or_null("ChainLine")
@onready var blade_area: Area2D = get_node_or_null("BladeHazard")


func _ready() -> void:
	reset_hazard()


func reset_hazard() -> void:
	_elapsed = 0.0
	_update_pendulum_blade()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_update_pendulum_blade()


func _update_pendulum_blade() -> void:
	var max_rad := deg_to_rad(clampf(absf(max_swing_angle_deg), 10.0, 72.0))
	var phase := initial_phase_rad + (_elapsed * swing_frequency)
	_current_angle_rad = sin(phase) * max_rad

	var blade_local := Vector2(
		sin(_current_angle_rad) * chain_length,
		cos(_current_angle_rad) * chain_length
	)
	if blade_area:
		blade_area.position = blade_local
		blade_area.rotation = -_current_angle_rad * 0.85
	if chain_line:
		chain_line.points = PackedVector2Array([Vector2.ZERO, blade_local])


func get_blade_world_position() -> Vector2:
	if blade_area:
		return blade_area.global_position
	return global_position + Vector2(0.0, chain_length)


func get_current_angle_rad() -> float:
	return _current_angle_rad
