extends Area2D
class_name BulletBetrayalAlpineGale

## Exposed alpine canyon crosswind hazard for Bullet Betrayal World 3 (Stage 13).
## Operates on a deterministic CALM -> WARNING -> GUSTING cycle with visible
## snow streaks and directional banner cue before applying bounded horizontal wind
## strictly to overlapping living players (never pushing enemies).

signal warning_started
signal gust_started
signal gust_ended

enum State {
	CALM,
	WARNING,
	GUSTING,
}

@export var cycle_duration: float = 3.3
@export var phase_offset: float = 0.0
@export var warning_duration: float = 0.85
@export var gust_duration: float = 1.30
@export var wind_direction: float = -1.0 # -1 = Westward headwind, 1 = Eastward tailwind
@export var max_wind_speed: float = 65.0
@export var zone_size: Vector2 = Vector2(300.0, 220.0)
@export var active: bool = true

var state: State = State.CALM
var current_wind_velocity: float = 0.0
var _elapsed: float = 0.0
var _pulse_time: float = 0.0
var _tracked_players: Array[Node2D] = []

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var aura_rect: ColorRect = $AuraRect
@onready var wind_particles: CPUParticles2D = $WindParticles
@onready var cue_label: Label = $CueLabel

func _ready() -> void:
	add_to_group("alpine_gales")
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	_apply_dimensions()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	reset()

func _exit_tree() -> void:
	_clear_all_players()

func _apply_dimensions() -> void:
	var s := Vector2(maxf(48.0, zone_size.x), maxf(48.0, zone_size.y))
	if collision_shape:
		var rect := RectangleShape2D.new()
		rect.size = s
		collision_shape.shape = rect
	if aura_rect:
		aura_rect.offset_left = -s.x * 0.5
		aura_rect.offset_right = s.x * 0.5
		aura_rect.offset_top = -s.y * 0.5
		aura_rect.offset_bottom = s.y * 0.5
	if wind_particles:
		wind_particles.emission_rect_extents = s * 0.45
		var dir_x := -1.0 if wind_direction < 0.0 else 1.0
		wind_particles.direction = Vector2(dir_x, 0.08)
	if cue_label:
		cue_label.offset_left = -76.0
		cue_label.offset_right = 76.0
		cue_label.offset_top = -s.y * 0.5 + 4.0
		cue_label.offset_bottom = -s.y * 0.5 + 22.0

func reset() -> void:
	_elapsed = fmod(maxf(0.0, phase_offset), maxf(0.8, cycle_duration))
	_pulse_time = 0.0
	_clear_all_players()
	_sync_state(0.0)

func _physics_process(delta: float) -> void:
	if not active:
		current_wind_velocity = 0.0
		_clear_all_players()
		return
	var total := maxf(0.8, cycle_duration)
	_elapsed = fmod(_elapsed + delta, total)
	_sync_state(delta)
	_apply_wind_to_players()

func _sync_state(delta: float) -> void:
	var total := maxf(0.8, cycle_duration)
	var gust_t := clampf(gust_duration, 0.3, total * 0.55)
	var warn_t := clampf(warning_duration, 0.25, total - gust_t - 0.25)
	var calm_t := maxf(0.25, total - warn_t - gust_t)

	var prev := state
	var t_in := fmod(_elapsed, total)
	if t_in < calm_t:
		state = State.CALM
	elif t_in < calm_t + warn_t:
		state = State.WARNING
	else:
		state = State.GUSTING

	if state != prev:
		if state == State.WARNING:
			warning_started.emit()
		elif state == State.GUSTING:
			gust_started.emit()
		elif prev == State.GUSTING:
			gust_ended.emit()

	_pulse_time += delta * 12.0
	var pulse := 0.5 + 0.5 * sin(_pulse_time)
	var dir_sign := -1.0 if wind_direction < 0.0 else 1.0
	var capped_speed := clampf(max_wind_speed, 0.0, 72.0)

	match state:
		State.CALM:
			current_wind_velocity = 0.0
			if aura_rect:
				aura_rect.color = Color(0.55, 0.82, 1.0, 0.03)
			if wind_particles:
				wind_particles.initial_velocity_min = 24.0
				wind_particles.initial_velocity_max = 40.0
				wind_particles.color = Color(0.82, 0.94, 1.0, 0.24)
			if cue_label:
				cue_label.visible = false
		State.WARNING:
			current_wind_velocity = 0.0
			if aura_rect:
				aura_rect.color = Color(0.55, 0.88, 1.0, 0.08 + 0.06 * pulse)
			if wind_particles:
				wind_particles.initial_velocity_min = 90.0
				wind_particles.initial_velocity_max = 135.0
				wind_particles.color = Color(0.75, 0.95, 1.0, 0.55)
			if cue_label:
				cue_label.visible = true
				cue_label.text = "<< GALE WARNING <<" if dir_sign < 0.0 else ">> GALE WARNING >>"
				cue_label.modulate = Color(1.0, 0.84, 0.35, 0.65 + 0.35 * pulse)
		State.GUSTING:
			current_wind_velocity = dir_sign * capped_speed
			if aura_rect:
				aura_rect.color = Color(0.42, 0.86, 1.0, 0.14 + 0.05 * pulse)
			if wind_particles:
				wind_particles.initial_velocity_min = 190.0
				wind_particles.initial_velocity_max = 260.0
				wind_particles.color = Color(0.90, 0.98, 1.0, 0.85)
			if cue_label:
				cue_label.visible = true
				cue_label.text = "<<< STRONG GALE" if dir_sign < 0.0 else "STRONG GALE >>>"
				cue_label.modulate = Color(0.55, 0.96, 1.0, 0.95)

func _apply_wind_to_players() -> void:
	for body in get_overlapping_bodies():
		if body and body.is_in_group("player") and body is Node2D and not _tracked_players.has(body):
			_tracked_players.append(body)
	for i in range(_tracked_players.size() - 1, -1, -1):
		var p := _tracked_players[i]
		if not is_instance_valid(p):
			_tracked_players.remove_at(i)
			continue
		if not overlaps_body(p) or ("is_alive" in p and not p.is_alive):
			if "external_wind_velocity" in p:
				p.external_wind_velocity = 0.0
			_tracked_players.remove_at(i)
		elif "external_wind_velocity" in p:
			p.external_wind_velocity = current_wind_velocity

func _clear_all_players() -> void:
	for p in _tracked_players:
		if is_instance_valid(p) and "external_wind_velocity" in p:
			p.external_wind_velocity = 0.0
	_tracked_players.clear()

func _on_body_entered(body: Node2D) -> void:
	if body and body.is_in_group("player") and not _tracked_players.has(body):
		_tracked_players.append(body)
		if "external_wind_velocity" in body:
			body.external_wind_velocity = current_wind_velocity

func _on_body_exited(body: Node2D) -> void:
	if body and _tracked_players.has(body):
		_tracked_players.erase(body)
		if "external_wind_velocity" in body:
			body.external_wind_velocity = 0.0
