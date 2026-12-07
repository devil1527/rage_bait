extends Area2D
class_name BulletBetrayalCableLaser

## Timed fortress defense laser gate for Bullet Betrayal World 3 (Stage 13).
## Deterministic SAFE -> CHARGING -> ACTIVE cycle with thin targeting preview
## before lethal beam ignition. Kills only the living player, never harms enemies,
## and never blocks player bullets.

signal charging_started
signal beam_activated
signal beam_deactivated

enum State {
	SAFE,
	CHARGING,
	ACTIVE,
}

@export var cycle_duration: float = 3.2
@export var phase_offset: float = 0.0
@export var warning_duration: float = 0.95
@export var active_duration: float = 1.0
@export var beam_length: float = 180.0
@export var beam_thickness: float = 12.0
@export var active: bool = true

var state: State = State.SAFE
var _elapsed: float = 0.0
var _pulse_time: float = 0.0

@onready var emitter_sprite: Sprite2D = $EmitterSprite
@onready var warning_line: ColorRect = $WarningLine
@onready var beam_outer: ColorRect = $BeamOuter
@onready var beam_core: ColorRect = $BeamCore
@onready var impact_cap: ColorRect = $ImpactCap
@onready var charge_glow: ColorRect = $ChargeGlow
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("cable_lasers")
	add_to_group("hazards")
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	_apply_geometry()
	body_entered.connect(_on_body_entered)
	reset()

func _apply_geometry() -> void:
	var length := maxf(32.0, beam_length)
	var thick := maxf(6.0, beam_thickness)
	var start_y := 11.0
	if collision_shape:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(thick, maxf(16.0, length - start_y))
		collision_shape.shape = rect
		collision_shape.position = Vector2(0.0, start_y + rect.size.y * 0.5)
	if warning_line:
		warning_line.offset_left = -1.5
		warning_line.offset_right = 1.5
		warning_line.offset_top = start_y
		warning_line.offset_bottom = length
	if beam_outer:
		beam_outer.offset_left = -thick * 0.65
		beam_outer.offset_right = thick * 0.65
		beam_outer.offset_top = start_y
		beam_outer.offset_bottom = length
	if beam_core:
		beam_core.offset_left = -maxf(2.0, thick * 0.25)
		beam_core.offset_right = maxf(2.0, thick * 0.25)
		beam_core.offset_top = start_y
		beam_core.offset_bottom = length
	if impact_cap:
		impact_cap.offset_left = -thick
		impact_cap.offset_right = thick
		impact_cap.offset_top = length - 5.0
		impact_cap.offset_bottom = length + 3.0

func reset() -> void:
	_elapsed = fmod(maxf(0.0, phase_offset), maxf(0.6, cycle_duration))
	_pulse_time = 0.0
	_sync_state(0.0)

func _physics_process(delta: float) -> void:
	if not active:
		return
	var total := maxf(0.6, cycle_duration)
	_elapsed = fmod(_elapsed + delta, total)
	_sync_state(delta)

	if state == State.ACTIVE:
		for body in get_overlapping_bodies():
			_check_hit_player(body)

func _sync_state(delta: float) -> void:
	var total := maxf(0.6, cycle_duration)
	var act_t := clampf(active_duration, 0.2, total * 0.5)
	var warn_t := clampf(warning_duration, 0.25, total - act_t - 0.2)
	var safe_t := maxf(0.2, total - warn_t - act_t)

	var prev := state
	var t_in := fmod(_elapsed, total)
	if t_in < safe_t:
		state = State.SAFE
	elif t_in < safe_t + warn_t:
		state = State.CHARGING
	else:
		state = State.ACTIVE

	if state != prev:
		if state == State.CHARGING:
			charging_started.emit()
		elif state == State.ACTIVE:
			beam_activated.emit()
		elif prev == State.ACTIVE:
			beam_deactivated.emit()

	_pulse_time += delta * (14.0 if state == State.CHARGING else 8.0)
	var pulse := 0.5 + 0.5 * sin(_pulse_time)

	match state:
		State.SAFE:
			if collision_shape:
				collision_shape.disabled = true
			if emitter_sprite:
				emitter_sprite.modulate = Color(0.75, 0.85, 0.96, 1.0)
			if warning_line:
				warning_line.visible = false
			if beam_outer:
				beam_outer.visible = false
			if beam_core:
				beam_core.visible = false
			if impact_cap:
				impact_cap.visible = false
			if charge_glow:
				charge_glow.visible = false
		State.CHARGING:
			if collision_shape:
				collision_shape.disabled = true
			if emitter_sprite:
				emitter_sprite.modulate = Color(1.25, 0.72 + 0.35 * pulse, 0.72, 1.0)
			if warning_line:
				warning_line.visible = true
				warning_line.color = Color(1.0, 0.42, 0.26, 0.30 + 0.55 * pulse)
			if beam_outer:
				beam_outer.visible = false
			if beam_core:
				beam_core.visible = false
			if impact_cap:
				impact_cap.visible = false
			if charge_glow:
				charge_glow.visible = true
				charge_glow.color = Color(1.0, 0.55, 0.25, 0.55 + 0.45 * pulse)
		State.ACTIVE:
			if collision_shape:
				collision_shape.disabled = false
			if emitter_sprite:
				emitter_sprite.modulate = Color(1.45, 0.65, 0.65, 1.0)
			if warning_line:
				warning_line.visible = false
			if beam_outer:
				beam_outer.visible = true
				beam_outer.color = Color(1.0, 0.14, 0.24, 0.78 + 0.18 * pulse)
			if beam_core:
				beam_core.visible = true
				beam_core.color = Color(1.0, 0.92, 0.94, 0.96)
			if impact_cap:
				impact_cap.visible = true
				impact_cap.color = Color(1.0, 0.42, 0.28, 0.75 + 0.25 * pulse)
			if charge_glow:
				charge_glow.visible = true
				charge_glow.color = Color(1.0, 0.22, 0.28, 0.92)

func is_beam_threatening_at(pos: Vector2) -> bool:
	if state == State.SAFE:
		return false
	var start_y := global_position.y + 8.0
	var end_y := global_position.y + beam_length + 14.0
	var horiz_margin := maxf(20.0, beam_thickness * 0.65 + 18.0)
	return absf(pos.x - global_position.x) <= horiz_margin and pos.y >= start_y - 16.0 and pos.y <= end_y

func _on_body_entered(body: Node2D) -> void:
	if state == State.ACTIVE:
		_check_hit_player(body)

func _check_hit_player(body: Node) -> void:
	if not is_instance_valid(body) or not body.is_in_group("player"):
		return
	if "is_alive" in body and not body.is_alive:
		return
	if "is_invulnerable" in body and body.is_invulnerable:
		return
	if body.has_method("take_damage"):
		body.call("take_damage", 1)
	elif body.has_method("die"):
		body.call("die")
