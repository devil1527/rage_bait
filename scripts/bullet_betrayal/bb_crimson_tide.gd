class_name BulletBetrayalCrimsonTide
extends Node2D

## Sacrificial Blood Basin / Surging Channel Hazard for Stage 18 (Blood Temple).
## Origin sits at simmer surface Y (global_position.y); during BLOOD_SURGE the crest rises upward
## by surge_height pixels across the depressed channel floor.
## Keeps Layer 4 HazardArea enabled during SWELL_WARNING, BLOOD_SURGE, and RECEDING so safe-revive
## automatically excludes surging channels, while dealing 1-hit damage strictly during BLOOD_SURGE.

signal surge_warning_started
signal surge_started
signal surge_ended

enum State {
	SIMMERING = 0,
	SWELL_WARNING = 1,
	BLOOD_SURGE = 2,
	RECEDING = 3,
}

@export var pool_width: float = 160.0
@export var pool_depth: float = 44.0
@export var surge_height: float = 30.0
@export var simmer_duration: float = 1.35
@export var warn_duration: float = 0.85
@export var active_duration: float = 1.10
@export var recede_duration: float = 0.60
@export var phase_offset: float = 0.0
@export var auto_cycle: bool = true
@export var active: bool = true

var state: State = State.SIMMERING
var current_surface_y: float = 0.0
var _timer: float = 0.0
var _rise_offset: float = 0.0
var _pulse_time: float = 0.0

@onready var hazard_area: Area2D = $HazardArea
@onready var hazard_col: CollisionShape2D = $HazardArea/CollisionShape2D
@onready var blood_body: ColorRect = $Visuals/BloodBody
@onready var blood_crest: ColorRect = $Visuals/BloodCrest
@onready var tide_marker: ColorRect = $Visuals/TideMarker
@onready var mist_particles: CPUParticles2D = $Visuals/MistParticles

func _ready() -> void:
	z_index = 1
	add_to_group("crimson_tides")
	add_to_group("hazards")
	if hazard_area:
		hazard_area.add_to_group("hazards")
		hazard_area.collision_layer = 4
		hazard_area.collision_mask = 1
		hazard_area.monitoring = true
		hazard_area.monitorable = true
		hazard_area.body_entered.connect(_on_body_entered)
	_configure_dimensions()
	reset()

func _configure_dimensions() -> void:
	var w := maxf(64.0, pool_width)
	var d := maxf(24.0, pool_depth)
	if blood_body:
		blood_body.offset_left = -w * 0.5
		blood_body.offset_right = w * 0.5
		blood_body.offset_top = 0.0
		blood_body.offset_bottom = d
	if blood_crest:
		blood_crest.offset_left = -w * 0.5
		blood_crest.offset_right = w * 0.5
		blood_crest.offset_top = -3.0
		blood_crest.offset_bottom = 4.0
	if tide_marker:
		tide_marker.offset_left = -w * 0.5
		tide_marker.offset_right = w * 0.5
		tide_marker.offset_top = -surge_height
		tide_marker.offset_bottom = -surge_height + 3.0
	if mist_particles:
		mist_particles.emission_rect_extents = Vector2(w * 0.44, 3.0)
		mist_particles.position = Vector2(0.0, 2.0)
	_sync_hitbox()

func reset() -> void:
	_pulse_time = 0.0
	var total := maxf(0.4, simmer_duration + warn_duration + active_duration + recede_duration)
	var t := fposmod(phase_offset, total)
	if t < simmer_duration:
		_enter_simmering(simmer_duration - t)
	elif t < simmer_duration + warn_duration:
		_enter_warning(warn_duration - (t - simmer_duration))
	elif t < simmer_duration + warn_duration + active_duration:
		_enter_surge(active_duration - (t - simmer_duration - warn_duration))
	else:
		_enter_receding(recede_duration - (t - simmer_duration - warn_duration - active_duration))

func _physics_process(delta: float) -> void:
	_pulse_time += delta * 18.0
	if not active:
		return

	if auto_cycle:
		_timer -= delta
		if _timer <= 0.0:
			match state:
				State.SIMMERING:
					_enter_warning(warn_duration)
				State.SWELL_WARNING:
					_enter_surge(active_duration)
				State.BLOOD_SURGE:
					_enter_receding(recede_duration)
				State.RECEDING:
					_enter_simmering(simmer_duration)

	match state:
		State.SIMMERING:
			_rise_offset = lerpf(_rise_offset, 0.0, clampf(delta * 10.0, 0.0, 1.0))
		State.SWELL_WARNING:
			_rise_offset = lerpf(_rise_offset, 6.0, clampf(delta * 8.0, 0.0, 1.0))
		State.BLOOD_SURGE:
			_rise_offset = lerpf(_rise_offset, surge_height, clampf(delta * 14.0, 0.0, 1.0))
			_check_overlapping_players()
		State.RECEDING:
			_rise_offset = lerpf(_rise_offset, 0.0, clampf(delta * 7.0, 0.0, 1.0))

	_sync_hitbox()
	_update_visuals()

func _enter_simmering(dur: float) -> void:
	state = State.SIMMERING
	_timer = dur
	_rise_offset = 0.0
	if hazard_col:
		hazard_col.set_deferred("disabled", true)
	_sync_hitbox()
	_update_visuals()

func _enter_warning(dur: float) -> void:
	state = State.SWELL_WARNING
	_timer = dur
	if hazard_col:
		hazard_col.set_deferred("disabled", false)
	_sync_hitbox()
	_update_visuals()
	surge_warning_started.emit()

func _enter_surge(dur: float) -> void:
	state = State.BLOOD_SURGE
	_timer = dur
	_rise_offset = surge_height
	if hazard_col:
		hazard_col.set_deferred("disabled", false)
	_sync_hitbox()
	_update_visuals()
	_check_overlapping_players()
	surge_started.emit()

func _enter_receding(dur: float) -> void:
	state = State.RECEDING
	_timer = dur
	if hazard_col:
		hazard_col.set_deferred("disabled", false)
	_sync_hitbox()
	_update_visuals()
	surge_ended.emit()

func _sync_hitbox() -> void:
	current_surface_y = global_position.y - _rise_offset
	var w := maxf(64.0, pool_width)
	var active_rise := surge_height if state == State.SWELL_WARNING else _rise_offset
	if hazard_col:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w - 8.0, maxf(18.0, pool_depth + active_rise))
		hazard_col.shape = rect
		hazard_col.position = Vector2(0.0, (pool_depth - active_rise) * 0.5)

func _update_visuals() -> void:
	var wave := sin(_pulse_time * 0.5) * 1.4
	if blood_body:
		blood_body.offset_top = -_rise_offset + wave
		blood_body.color = Color(0.55, 0.04, 0.10, 0.86) if state != State.BLOOD_SURGE else Color(0.76, 0.06, 0.14, 0.94)
	if blood_crest:
		blood_crest.offset_top = -_rise_offset - 3.0 + wave
		blood_crest.offset_bottom = -_rise_offset + 4.0 + wave
		if state == State.SWELL_WARNING:
			var pulse := 0.5 + 0.5 * sin(_pulse_time * 1.4)
			blood_crest.color = Color(1.0, 0.25 + 0.25 * pulse, 0.35, 0.92)
		elif state == State.BLOOD_SURGE:
			blood_crest.color = Color(1.0, 0.22, 0.30, 0.98)
		else:
			blood_crest.color = Color(0.84, 0.12, 0.20, 0.78)
	if tide_marker:
		tide_marker.visible = (state == State.SWELL_WARNING or state == State.BLOOD_SURGE)
		var pulse := 0.5 + 0.5 * sin(_pulse_time * 1.3)
		tide_marker.color = Color(1.0, 0.18, 0.28, 0.32 + 0.48 * pulse)
	if mist_particles:
		mist_particles.position = Vector2(0.0, -_rise_offset)
		mist_particles.emitting = (state == State.SWELL_WARNING or state == State.BLOOD_SURGE)

func _check_overlapping_players() -> void:
	if not active or state != State.BLOOD_SURGE or not hazard_area:
		return
	for body in hazard_area.get_overlapping_bodies():
		_on_body_entered(body)

func _on_body_entered(body: Node2D) -> void:
	if not active or state != State.BLOOD_SURGE:
		return
	if body and (body is BulletBetrayalPlayer or body.is_in_group("player")):
		if "is_alive" in body and body.is_alive and body.has_method("take_damage"):
			body.take_damage(1)

func is_tide_threatening_at(pos: Vector2) -> bool:
	if not active or state == State.SIMMERING:
		return false
	var half_w := maxf(64.0, pool_width) * 0.5 + 14.0
	return absf(pos.x - global_position.x) <= half_w and pos.y >= global_position.y - surge_height - 16.0 and pos.y <= global_position.y + pool_depth
