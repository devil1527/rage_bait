extends Area2D
class_name BulletBetrayalMagmaGeyser

## Timed volcanic magma vent fissure for Bullet Betrayal World 4 (Stage 16).
## Deterministic DORMANT -> WARNING -> ERUPTING cycle with glowing fissure
## telegraph and vertical warning jet before erupting.
## Kills only the living player, never blocks bullets, and supports safe-revive exclusion.

signal warning_started
signal eruption_started
signal eruption_ended

enum State {
	DORMANT,
	WARNING,
	ERUPTING,
}

@export var dormant_duration: float = 1.25
@export var warning_duration: float = 0.80
@export var erupting_duration: float = 0.95
@export var phase_offset: float = 0.0
@export var blast_direction: Vector2 = Vector2.UP
@export var blast_length: float = 115.0
@export var blast_width: float = 22.0
@export var active: bool = true

var state: State = State.DORMANT
var _elapsed: float = 0.0
var _pulse_time: float = 0.0

@onready var emitter_rig: Node2D = $EmitterRig
@onready var nozzle_sprite: Sprite2D = $EmitterRig/NozzleSprite
@onready var warning_line: ColorRect = $EmitterRig/WarningLine
@onready var plume_sprite: Sprite2D = $EmitterRig/PlumeSprite
@onready var magma_particles: CPUParticles2D = $EmitterRig/MagmaParticles
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("magma_geysers")
	add_to_group("hazards")
	collision_layer = 4
	collision_mask = 1
	monitoring = true
	monitorable = true
	_apply_geometry()
	body_entered.connect(_on_body_entered)
	reset()

func _direction_angle() -> float:
	var dir := blast_direction.normalized() if blast_direction.length_squared() > 0.001 else Vector2.UP
	return Vector2.UP.angle_to(dir)

func _apply_geometry() -> void:
	var length := maxf(32.0, blast_length)
	var width := maxf(14.0, blast_width)
	var angle := _direction_angle()
	var dir := blast_direction.normalized() if blast_direction.length_squared() > 0.001 else Vector2.UP

	if emitter_rig:
		emitter_rig.rotation = angle
	if nozzle_sprite:
		nozzle_sprite.position = Vector2(0.0, -5.0)
	if warning_line:
		warning_line.offset_left = -2.0
		warning_line.offset_right = 2.0
		warning_line.offset_top = -10.0 - length
		warning_line.offset_bottom = -10.0
	if plume_sprite:
		plume_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		plume_sprite.region_enabled = true
		plume_sprite.region_rect = Rect2(0.0, 0.0, 36.0, length)
		plume_sprite.position = Vector2(0.0, -10.0 - length * 0.5)
		plume_sprite.scale = Vector2(width / 26.0, 1.0)
	if magma_particles:
		magma_particles.position = Vector2(0.0, -10.0)
		magma_particles.initial_velocity_min = length * 0.85
		magma_particles.initial_velocity_max = length * 1.18
	if collision_shape:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(width - 4.0, length)
		collision_shape.shape = rect
		collision_shape.rotation = angle
		collision_shape.position = dir * (10.0 + length * 0.5)

func _total_cycle() -> float:
	return maxf(0.8, dormant_duration + warning_duration + erupting_duration)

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

	if state == State.ERUPTING:
		for body in get_overlapping_bodies():
			_check_hit_player(body)

func _sync_state(delta: float) -> void:
	var total := _total_cycle()
	var t_in := fmod(_elapsed, total)
	var t_dormant := maxf(0.25, dormant_duration)
	var t_warn := t_dormant + maxf(0.25, warning_duration)

	var prev := state
	if t_in < t_dormant:
		state = State.DORMANT
	elif t_in < t_warn:
		state = State.WARNING
	else:
		state = State.ERUPTING

	if state != prev:
		if state == State.WARNING:
			warning_started.emit()
		elif state == State.ERUPTING:
			if AudioManager:
				AudioManager.play_sfx("warning")
			eruption_started.emit()
		elif prev == State.ERUPTING:
			eruption_ended.emit()

	_pulse_time += delta * (22.0 if state == State.WARNING else 10.0)
	var pulse := 0.5 + 0.5 * sin(_pulse_time)

	match state:
		State.DORMANT:
			if collision_shape:
				collision_shape.disabled = true
			if nozzle_sprite:
				nozzle_sprite.position = Vector2(0.0, -5.0)
				nozzle_sprite.modulate = Color(0.85, 0.58, 0.50, 1.0)
			if warning_line:
				warning_line.visible = false
			if plume_sprite:
				plume_sprite.visible = false
			if magma_particles:
				magma_particles.emitting = false
		State.WARNING:
			if collision_shape:
				collision_shape.disabled = true
			if nozzle_sprite:
				nozzle_sprite.position = Vector2(sin(_pulse_time * 3.2) * 1.8, -5.0)
				nozzle_sprite.modulate = Color(1.4, 0.65 + 0.35 * pulse, 0.25, 1.0)
			if warning_line:
				warning_line.visible = true
				warning_line.color = Color(1.0, 0.45, 0.14, 0.32 + 0.52 * pulse)
			if plume_sprite:
				plume_sprite.visible = false
			if magma_particles:
				magma_particles.emitting = true
		State.ERUPTING:
			if collision_shape:
				collision_shape.disabled = false
			if nozzle_sprite:
				nozzle_sprite.position = Vector2(0.0, -5.0)
				nozzle_sprite.modulate = Color(1.5, 0.9, 0.45, 1.0)
			if warning_line:
				warning_line.visible = false
			if plume_sprite:
				plume_sprite.visible = true
				plume_sprite.modulate = Color(1.25, 0.85 + 0.25 * pulse, 0.55, 0.88 + 0.12 * pulse)
			if magma_particles:
				magma_particles.emitting = true

func is_geyser_threatening_at(pos: Vector2) -> bool:
	if not active or state == State.DORMANT:
		return false
	var dir := blast_direction.normalized() if blast_direction.length_squared() > 0.001 else Vector2.UP
	var d := pos - global_position
	var along := d.dot(dir)
	var perp := absf(d.cross(dir))
	var half_w := maxf(18.0, blast_width * 0.5 + 18.0)
	return perp <= half_w and along >= -12.0 and along <= blast_length + 28.0

func _on_body_entered(body: Node2D) -> void:
	if not active or state != State.ERUPTING:
		return
	_check_hit_player(body)

func _check_hit_player(body: Node) -> void:
	if body is BulletBetrayalPlayer or (body and body.is_in_group("player")):
		if "is_alive" in body and not body.is_alive:
			return
		if body.has_method("take_damage"):
			body.take_damage(1)
