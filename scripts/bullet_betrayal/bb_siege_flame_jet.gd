class_name BulletBetrayalSiegeFlameJet
extends Area2D

## Bronze Dragon-Head Sconce Sweeper for Stage 19 (Dragon's Wrath).
## Fires horizontal dragonfire jets RIGHT or LEFT across gaps and fortress battlements.
## Cycles: COOLING -> IGNITE_WARN (ember muzzle charge + beam guide, non-lethal)
## -> BLAZE (horizontal dragonfire gout, 1-hit lethal) -> COOLING.
## Keeps Layer 4 collider active during IGNITE_WARN and BLAZE for safe-revive exclusion,
## while never blocking player bullets.

signal warning_started
signal jet_blazed
signal jet_cooled

enum JetDirection {
	RIGHT = 0,
	LEFT = 1,
}

enum State {
	COOLING = 0,
	IGNITE_WARN = 1,
	BLAZE = 2,
}

@export var jet_direction: JetDirection = JetDirection.RIGHT
@export var jet_length: float = 95.0
@export var jet_height: float = 20.0
@export var cooldown_duration: float = 0.90
@export var warn_duration: float = 0.68
@export var active_duration: float = 0.85
@export var phase_offset: float = 0.0
@export var auto_cycle: bool = true
@export var active: bool = true:
	set(val):
		active = val
		if is_node_ready():
			_sync_active_colliders()

var state: State = State.COOLING
var _timer: float = 0.0
var _pulse_time: float = 0.0

@onready var sconce_sprite: Sprite2D = $SconceSprite
@onready var nozzle_glow: ColorRect = $NozzleGlow
@onready var warn_beam: ColorRect = $WarnBeam
@onready var flame_sprite: Sprite2D = $FlameSprite
@onready var flame_particles: CPUParticles2D = $FlameParticles
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	z_index = 2
	add_to_group("siege_flame_jets")
	add_to_group("hazards")
	collision_layer = 4
	collision_mask = 1
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	_configure_geometry()
	reset()

func _configure_geometry() -> void:
	var d: float = 1.0 if jet_direction == JetDirection.RIGHT else -1.0
	var len_px := maxf(48.0, jet_length)
	var h_px := maxf(14.0, jet_height)

	if sconce_sprite:
		sconce_sprite.flip_h = (jet_direction == JetDirection.LEFT)
		sconce_sprite.position = Vector2(d * 8.0, 0.0)
	if nozzle_glow:
		if d > 0.0:
			nozzle_glow.offset_left = 10.0
			nozzle_glow.offset_right = 24.0
		else:
			nozzle_glow.offset_left = -24.0
			nozzle_glow.offset_right = -10.0
		nozzle_glow.offset_top = -7.0
		nozzle_glow.offset_bottom = 7.0
	if warn_beam:
		if d > 0.0:
			warn_beam.offset_left = 14.0
			warn_beam.offset_right = len_px
		else:
			warn_beam.offset_left = -len_px
			warn_beam.offset_right = -14.0
		warn_beam.offset_top = -3.0
		warn_beam.offset_bottom = 3.0
	if flame_sprite:
		flame_sprite.flip_h = (jet_direction == JetDirection.LEFT)
		var stream_span := maxf(32.0, len_px - 10.0)
		flame_sprite.scale = Vector2(stream_span / 96.0, h_px / 20.0)
		flame_sprite.position = Vector2(d * (10.0 + stream_span * 0.5), 0.0)
	if flame_particles:
		flame_particles.position = Vector2(d * 18.0, 0.0)
		flame_particles.direction = Vector2(d, 0.0)
	if collision_shape:
		var rect := RectangleShape2D.new()
		var hit_len := maxf(30.0, len_px - 12.0)
		rect.size = Vector2(hit_len, maxf(12.0, h_px - 4.0))
		collision_shape.shape = rect
		collision_shape.position = Vector2(d * (10.0 + hit_len * 0.5), 0.0)

func reset() -> void:
	_pulse_time = 0.0
	var total := maxf(0.2, cooldown_duration + warn_duration + active_duration)
	var t := fposmod(phase_offset, total)
	if t < cooldown_duration:
		_enter_cooling(cooldown_duration - t)
	elif t < cooldown_duration + warn_duration:
		_enter_warning(warn_duration - (t - cooldown_duration))
	else:
		_enter_blaze(active_duration - (t - cooldown_duration - warn_duration))

func _physics_process(delta: float) -> void:
	_pulse_time += delta * 26.0
	if not active:
		return

	if auto_cycle:
		_timer -= delta
		if _timer <= 0.0:
			match state:
				State.COOLING:
					_enter_warning(warn_duration)
				State.IGNITE_WARN:
					_enter_blaze(active_duration)
				State.BLAZE:
					_enter_cooling(cooldown_duration)

	if state == State.BLAZE:
		_check_overlapping_players()

	_update_visuals()

func _sync_active_colliders() -> void:
	if not collision_shape:
		return
	var enable_col := active and state != State.COOLING
	collision_shape.set_deferred("disabled", not enable_col)

func _enter_cooling(dur: float) -> void:
	state = State.COOLING
	_timer = maxf(0.05, dur)
	_sync_active_colliders()
	_update_visuals()
	jet_cooled.emit()

func _enter_warning(dur: float) -> void:
	state = State.IGNITE_WARN
	_timer = maxf(0.05, dur)
	_sync_active_colliders()
	_update_visuals()
	warning_started.emit()

func _enter_blaze(dur: float) -> void:
	state = State.BLAZE
	_timer = maxf(0.05, dur)
	_sync_active_colliders()
	if flame_particles:
		flame_particles.restart()
		flame_particles.emitting = true
	_update_visuals()
	_check_overlapping_players()
	jet_blazed.emit()

func _update_visuals() -> void:
	var flicker := 0.5 + 0.5 * sin(_pulse_time * 1.4)
	if nozzle_glow:
		nozzle_glow.visible = (state != State.COOLING)
		if state == State.IGNITE_WARN:
			nozzle_glow.color = Color(1.0, 0.42 + 0.34 * flicker, 0.12, 0.40 + 0.45 * flicker)
		else:
			nozzle_glow.color = Color(1.0, 0.74, 0.22, 0.90)
	if warn_beam:
		warn_beam.visible = (state == State.IGNITE_WARN)
		if warn_beam.visible:
			warn_beam.color = Color(1.0, 0.48 + 0.26 * flicker, 0.14, 0.28 + 0.42 * flicker)
	if flame_sprite:
		flame_sprite.visible = (state == State.BLAZE)
		if flame_sprite.visible:
			flame_sprite.modulate = Color(1.0 + 0.12 * flicker, 0.92 + 0.08 * flicker, 0.82, 0.96)
	if flame_particles and state != State.BLAZE:
		flame_particles.emitting = false

func _check_overlapping_players() -> void:
	if not active or state != State.BLAZE:
		return
	for body in get_overlapping_bodies():
		_on_body_entered(body)

func _on_body_entered(body: Node2D) -> void:
	if not active or state != State.BLAZE:
		return
	if body and (body is BulletBetrayalPlayer or body.is_in_group("player")):
		if "is_alive" in body and body.is_alive and body.has_method("take_damage"):
			body.take_damage(1)

func is_jet_threatening_at(pos: Vector2) -> bool:
	if not active or state == State.COOLING:
		return false
	var d: float = 1.0 if jet_direction == JetDirection.RIGHT else -1.0
	var local_dx := (pos.x - global_position.x) * d
	if local_dx < -8.0 or local_dx > jet_length + 14.0:
		return false
	return absf(pos.y - global_position.y) <= (jet_height * 0.5 + 18.0)
