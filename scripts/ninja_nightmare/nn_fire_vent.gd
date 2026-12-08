class_name NinjaFireVent
extends Node2D

## Timed rooftop fire vent with deterministic safe / warning / active flame cycle.
## Placed with origin flush on the top surface of a rooftop. Damage hitbox is strictly
## disabled during IDLE and WARNING phases so players always get a crisp visual
## ember warning before the flame jet erupts.

enum VentPhase { IDLE, WARNING, ACTIVE_FLAME }

@export var idle_duration: float = 1.45
@export var warning_duration: float = 0.85
@export var active_duration: float = 0.90
@export var start_offset_seconds: float = 0.0

var _cycle_timer: float = 0.0
var _phase: int = VentPhase.IDLE
var _anim_timer: float = 0.0
var _flame_frame: int = 1
var _warning_sfx_played: bool = false

var _tex_vent_idle: Texture2D
var _tex_vent_warn: Texture2D
var _tex_fire_1: Texture2D
var _tex_fire_2: Texture2D

@onready var vent_sprite: Sprite2D = get_node_or_null("VentSprite")
@onready var warning_glow: Polygon2D = get_node_or_null("WarningGlow")
@onready var flame_sprite: Sprite2D = get_node_or_null("FlameSprite")
@onready var flame_hazard: Area2D = get_node_or_null("FlameHazard")
@onready var flame_shape: CollisionShape2D = get_node_or_null("FlameHazard/CollisionShape2D")


func _ready() -> void:
	_tex_vent_idle = load("res://assets/sprites/nn_trap_vent_idle.png")
	_tex_vent_warn = load("res://assets/sprites/nn_trap_vent_warn.png")
	_tex_fire_1 = load("res://assets/sprites/nn_trap_fire_1.png")
	_tex_fire_2 = load("res://assets/sprites/nn_trap_fire_2.png")
	reset_hazard()


func reset_hazard() -> void:
	var period := maxf(0.2, idle_duration + warning_duration + active_duration)
	_cycle_timer = fposmod(maxf(0.0, start_offset_seconds), period)
	_anim_timer = 0.0
	_flame_frame = 1
	_warning_sfx_played = false
	_evaluate_phase(false)


func _physics_process(delta: float) -> void:
	var period := maxf(0.2, idle_duration + warning_duration + active_duration)
	_cycle_timer = fposmod(_cycle_timer + delta, period)
	var prev_phase := _phase
	_evaluate_phase(prev_phase != _compute_phase_for_time(_cycle_timer))

	if _phase == VentPhase.ACTIVE_FLAME:
		_anim_timer += delta
		if _anim_timer >= 0.08:
			_anim_timer = 0.0
			_flame_frame = 2 if _flame_frame == 1 else 1
			if flame_sprite:
				flame_sprite.texture = _tex_fire_2 if _flame_frame == 2 else _tex_fire_1
	elif _phase == VentPhase.WARNING and warning_glow:
		var warn_t := clampf((_cycle_timer - idle_duration) / maxf(0.1, warning_duration), 0.0, 1.0)
		var pulse := 0.55 + 0.45 * absf(sin(warn_t * PI * 4.0))
		warning_glow.color = Color(1.0, 0.52, 0.14, 0.25 + 0.40 * pulse)


func _compute_phase_for_time(t: float) -> int:
	if t < idle_duration:
		return VentPhase.IDLE
	if t < idle_duration + warning_duration:
		return VentPhase.WARNING
	return VentPhase.ACTIVE_FLAME


func _evaluate_phase(on_transition: bool) -> void:
	_phase = _compute_phase_for_time(_cycle_timer)
	var is_active := (_phase == VentPhase.ACTIVE_FLAME)
	var is_warn := (_phase == VentPhase.WARNING)

	if vent_sprite:
		if is_warn or is_active:
			if _tex_vent_warn:
				vent_sprite.texture = _tex_vent_warn
		else:
			if _tex_vent_idle:
				vent_sprite.texture = _tex_vent_idle

	if warning_glow:
		warning_glow.visible = is_warn

	if flame_sprite:
		flame_sprite.visible = is_active
		if is_active:
			flame_sprite.texture = _tex_fire_2 if _flame_frame == 2 else _tex_fire_1

	if flame_hazard:
		flame_hazard.monitoring = is_active
		flame_hazard.monitorable = is_active
		flame_hazard.collision_layer = 4 if is_active else 0
	if flame_shape:
		flame_shape.disabled = not is_active

	if is_warn:
		if on_transition and not _warning_sfx_played:
			_warning_sfx_played = true
			_play_nearby_warning_sfx()
	else:
		_warning_sfx_played = false


func _play_nearby_warning_sfx() -> void:
	if not AudioManager:
		return
	var tree := get_tree()
	if not tree:
		return
	for p in tree.get_nodes_in_group("player"):
		if p is Node2D and is_instance_valid(p):
			if absf((p as Node2D).global_position.x - global_position.x) <= 460.0:
				AudioManager.play_sfx("warning")
			break


func get_phase() -> int:
	return _phase


func is_flame_active() -> bool:
	return _phase == VentPhase.ACTIVE_FLAME


func is_warning_active() -> bool:
	return _phase == VentPhase.WARNING
