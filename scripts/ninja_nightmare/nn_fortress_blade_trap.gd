class_name NinjaFortressBladeTrap
extends Node2D

## Shadow Empire retracting floor blade trap (Stage 11+).
## Learnable 4-state cycle: IDLE -> WARNING -> ACTIVE -> RETRACT.
## Uses explicit glowing crimson slit warning before snapping sharp steel
## floor blades upward. Does not consume player Shurikens.

enum TrapState {
	IDLE = 0,
	WARNING = 1,
	ACTIVE = 2,
	RETRACT = 3,
}

@export var idle_duration: float = 1.55
@export var warning_duration: float = 0.65
@export var active_duration: float = 0.72
@export var retract_duration: float = 0.25
@export var cycle_offset: float = 0.0

var current_state: TrapState = TrapState.IDLE
var _timer: float = 0.0
var _pulse_phase: float = 0.0

@onready var warning_glow: Polygon2D = get_node_or_null("WarningGlow")
@onready var blade_sprite: Sprite2D = get_node_or_null("BladeSprite")
@onready var blade_hazard: Area2D = get_node_or_null("BladeHazard")
@onready var blade_col: CollisionShape2D = get_node_or_null("BladeHazard/CollisionShape2D")


func _ready() -> void:
	if warning_glow:
		warning_glow.polygon = PackedVector2Array([
			Vector2(-22, -2), Vector2(22, -2), Vector2(18, -10), Vector2(-18, -10),
		])
	reset_hazard()


func reset_hazard() -> void:
	_pulse_phase = 0.0
	var total := idle_duration + warning_duration + active_duration + retract_duration
	var t := fposmod(cycle_offset, maxf(0.1, total))
	if t < idle_duration:
		_enter_state(TrapState.IDLE, idle_duration - t)
	elif t < idle_duration + warning_duration:
		_enter_state(TrapState.WARNING, (idle_duration + warning_duration) - t)
	elif t < idle_duration + warning_duration + active_duration:
		_enter_state(TrapState.ACTIVE, (idle_duration + warning_duration + active_duration) - t)
	else:
		_enter_state(TrapState.RETRACT, total - t)


func _enter_state(st: TrapState, dur: float) -> void:
	current_state = st
	_timer = dur
	var hazard_on := (st == TrapState.ACTIVE)
	if blade_hazard:
		blade_hazard.collision_layer = 4 if hazard_on else 0
		blade_hazard.set_deferred("monitoring", hazard_on)
		blade_hazard.set_deferred("monitorable", hazard_on)
	if blade_col:
		blade_col.set_deferred("disabled", not hazard_on)
	if warning_glow:
		warning_glow.visible = (st == TrapState.WARNING)
	if blade_sprite:
		blade_sprite.visible = (st == TrapState.ACTIVE or st == TrapState.RETRACT)
		blade_sprite.position.y = -18.0 if st == TrapState.ACTIVE else -8.0


func _physics_process(delta: float) -> void:
	_pulse_phase += delta
	_timer -= delta
	if current_state == TrapState.WARNING and warning_glow:
		warning_glow.color.a = 0.30 + 0.42 * absf(sin(_pulse_phase * 22.0))
	elif current_state == TrapState.RETRACT and blade_sprite:
		var frac := clampf(1.0 - (_timer / maxf(0.05, retract_duration)), 0.0, 1.0)
		blade_sprite.position.y = lerpf(-18.0, 0.0, frac)

	if _timer > 0.0:
		return

	match current_state:
		TrapState.IDLE:
			_enter_state(TrapState.WARNING, warning_duration)
		TrapState.WARNING:
			_enter_state(TrapState.ACTIVE, active_duration)
		TrapState.ACTIVE:
			_enter_state(TrapState.RETRACT, retract_duration)
		TrapState.RETRACT:
			_enter_state(TrapState.IDLE, idle_duration)
