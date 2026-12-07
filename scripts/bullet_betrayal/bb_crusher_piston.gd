extends Node2D
class_name BulletBetrayalCrusherPiston

## Hydraulic bunker ceiling crusher press for Bullet Betrayal World 3 (Stage 14).
## Deterministic IDLE -> WARNING -> SLAMMING -> HOLD -> RETRACTING cycle with
## floor footprint telegraph, strobe beacon, and Layer 4 crush hazard.
## Never blocks player bullets and never harms enemies.

signal warning_started
signal slam_impacted
signal cycle_completed

enum State {
	IDLE,
	WARNING,
	SLAMMING,
	HOLD,
	RETRACTING,
}

@export var travel_distance: float = 165.0
@export var piston_width: float = 56.0
@export var idle_duration: float = 1.20
@export var warning_duration: float = 0.75
@export var slam_duration: float = 0.16
@export var hold_duration: float = 0.65
@export var retract_duration: float = 0.75
@export var phase_offset: float = 0.0
@export var active: bool = true

var state: State = State.IDLE
var _elapsed: float = 0.0
var _pulse_time: float = 0.0
var _head_y: float = 0.0

@onready var stem_sprite: Sprite2D = $StemSprite
@onready var floor_marker: ColorRect = $FloorMarker
@onready var head_node: Node2D = $HeadNode
@onready var head_sprite: Sprite2D = $HeadNode/HeadSprite
@onready var warning_led: ColorRect = $HeadNode/WarningLED
@onready var hazard_area: Area2D = $HeadNode/HazardArea
@onready var hazard_col: CollisionShape2D = $HeadNode/HazardArea/CollisionShape2D

func _ready() -> void:
	add_to_group("crusher_pistons")
	add_to_group("hazards")
	if hazard_area:
		hazard_area.add_to_group("hazards")
		hazard_area.collision_layer = 4
		hazard_area.collision_mask = 1
		hazard_area.monitoring = true
		hazard_area.monitorable = true
		hazard_area.body_entered.connect(_on_hazard_body_entered)
	_apply_dimensions()
	reset()

func _apply_dimensions() -> void:
	var w := maxf(32.0, piston_width)
	var dist := maxf(48.0, travel_distance)
	if hazard_col:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w - 6.0, 22.0)
		hazard_col.shape = rect
		hazard_col.position = Vector2(0.0, 3.0)
	if floor_marker:
		floor_marker.offset_left = -w * 0.5
		floor_marker.offset_right = w * 0.5
		floor_marker.offset_top = dist + 11.0
		floor_marker.offset_bottom = dist + 15.0

func _total_cycle() -> float:
	return maxf(0.8, idle_duration + warning_duration + slam_duration + hold_duration + retract_duration)

func reset() -> void:
	_elapsed = fmod(maxf(0.0, phase_offset), _total_cycle())
	_pulse_time = 0.0
	_sync_state(0.0)

func _physics_process(delta: float) -> void:
	if not active:
		return
	var total := _total_cycle()
	_elapsed = fmod(_elapsed + delta, total)
	_sync_state(delta)

	if state == State.SLAMMING or state == State.HOLD:
		if hazard_area:
			for body in hazard_area.get_overlapping_bodies():
				_check_hit_player(body)

func _sync_state(delta: float) -> void:
	var total := _total_cycle()
	var t_in := fmod(_elapsed, total)
	var t_idle := maxf(0.2, idle_duration)
	var t_warn := t_idle + maxf(0.25, warning_duration)
	var t_slam := t_warn + maxf(0.08, slam_duration)
	var t_hold := t_slam + maxf(0.15, hold_duration)

	var prev := state
	var dist := maxf(48.0, travel_distance)
	var ratio := 0.0

	if t_in < t_idle:
		state = State.IDLE
		ratio = 0.0
	elif t_in < t_warn:
		state = State.WARNING
		ratio = 0.0
	elif t_in < t_slam:
		state = State.SLAMMING
		var p := clampf((t_in - t_warn) / maxf(0.01, slam_duration), 0.0, 1.0)
		ratio = p * p
	elif t_in < t_hold:
		state = State.HOLD
		ratio = 1.0
	else:
		state = State.RETRACTING
		var p := clampf((t_in - t_hold) / maxf(0.01, retract_duration), 0.0, 1.0)
		ratio = 1.0 - p

	if state != prev:
		if state == State.WARNING:
			warning_started.emit()
		elif state == State.HOLD and prev == State.SLAMMING:
			if AudioManager:
				AudioManager.play_sfx("land")
			slam_impacted.emit()
		elif state == State.IDLE and prev == State.RETRACTING:
			cycle_completed.emit()

	_pulse_time += delta * (18.0 if state == State.WARNING else 6.0)
	var pulse := 0.5 + 0.5 * sin(_pulse_time)
	_head_y = dist * ratio

	if head_node:
		var shake_x := (sin(_pulse_time * 3.1) * 1.8) if state == State.WARNING else 0.0
		head_node.position = Vector2(shake_x, _head_y)

	if stem_sprite:
		var stem_span := maxf(16.0, _head_y + 16.0)
		stem_sprite.scale.y = stem_span / 32.0
		stem_sprite.position = Vector2(0.0, (stem_span * 0.5) - 16.0)

	var lethal := (state == State.SLAMMING or state == State.HOLD)
	if hazard_col:
		hazard_col.disabled = not lethal

	if floor_marker:
		if state == State.IDLE:
			floor_marker.color = Color(1.0, 0.72, 0.22, 0.16)
		elif state == State.WARNING:
			floor_marker.color = Color(1.0, 0.42, 0.14, 0.45 + 0.45 * pulse)
		elif lethal:
			floor_marker.color = Color(1.0, 0.2, 0.18, 0.85)
		else:
			floor_marker.color = Color(1.0, 0.72, 0.22, 0.25)

	if warning_led:
		if state == State.WARNING:
			warning_led.color = Color(1.0, 0.55 + 0.35 * pulse, 0.15, 1.0)
		elif lethal:
			warning_led.color = Color(1.0, 0.18, 0.18, 1.0)
		else:
			warning_led.color = Color(0.3, 0.55, 0.75, 0.65)

	if head_sprite:
		if state == State.WARNING:
			head_sprite.modulate = Color(1.18, 0.92 + 0.12 * pulse, 0.86, 1.0)
		elif lethal:
			head_sprite.modulate = Color(1.15, 0.88, 0.88, 1.0)
		else:
			head_sprite.modulate = Color.WHITE

func is_crusher_threatening_at(pos: Vector2) -> bool:
	if state == State.IDLE:
		return false
	var horiz := maxf(34.0, piston_width * 0.5 + 16.0)
	var max_y := global_position.y + maxf(48.0, travel_distance) + 26.0
	return absf(pos.x - global_position.x) <= horiz and pos.y >= global_position.y - 16.0 and pos.y <= max_y

func _on_hazard_body_entered(body: Node2D) -> void:
	if state == State.SLAMMING or state == State.HOLD:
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
