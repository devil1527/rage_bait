class_name BulletBetrayalWyrmMeteor
extends Area2D

## Sky-Siege Meteor Bombardment Hazard for Stage 19 (Dragon's Wrath).
## Origin sits at deck surface center (global_position = Vector2(x, top_y)).
## Cycles: DORMANT -> AIM_TELEGRAPH (glowing crimson-amber reticle & sky pillar, non-lethal)
## -> METEOR_IMPACT (rapid plunging magma core + blast flash, 1-hit lethal)
## -> SCORCH_LINGER (ember blast zone, 1-hit lethal) -> DORMANT.
## Keeps Layer 4 collider enabled from AIM_TELEGRAPH through SCORCH_LINGER so safe-revive
## automatically excludes bomb-targeted pads, while never obstructing player bullets.

signal telegraph_started
signal meteor_impacted
signal blast_cleared

enum State {
	DORMANT = 0,
	AIM_TELEGRAPH = 1,
	METEOR_IMPACT = 2,
	SCORCH_LINGER = 3,
}

@export var strike_width: float = 68.0
@export var drop_height: float = 205.0
@export var dormant_duration: float = 1.25
@export var warn_duration: float = 0.72
@export var impact_duration: float = 0.20
@export var linger_duration: float = 0.26
@export var phase_offset: float = 0.0
@export var auto_cycle: bool = true
@export var active: bool = true:
	set(val):
		active = val
		if is_node_ready():
			_sync_active_colliders()

var state: State = State.DORMANT
var _timer: float = 0.0
var _pulse_time: float = 0.0
var _fall_progress: float = 0.0

@onready var aim_column: ColorRect = $AimColumn
@onready var reticle_bar: ColorRect = $ReticleBar
@onready var blast_flash: ColorRect = $BlastFlash
@onready var scorch_glow: ColorRect = $ScorchGlow
@onready var meteor_sprite: Sprite2D = $MeteorSprite
@onready var ember_particles: CPUParticles2D = $EmberParticles
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	z_index = 2
	add_to_group("wyrm_meteors")
	add_to_group("hazards")
	collision_layer = 4
	collision_mask = 1
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	_configure_geometry()
	reset()

func _configure_geometry() -> void:
	var w := maxf(40.0, strike_width)
	var h := maxf(100.0, drop_height)
	if reticle_bar:
		reticle_bar.offset_left = -w * 0.5
		reticle_bar.offset_right = w * 0.5
		reticle_bar.offset_top = -5.0
		reticle_bar.offset_bottom = 2.0
	if aim_column:
		aim_column.offset_left = -w * 0.26
		aim_column.offset_right = w * 0.26
		aim_column.offset_top = -h
		aim_column.offset_bottom = -2.0
	if blast_flash:
		blast_flash.offset_left = -w * 0.52
		blast_flash.offset_right = w * 0.52
		blast_flash.offset_top = -58.0
		blast_flash.offset_bottom = 2.0
	if scorch_glow:
		scorch_glow.offset_left = -w * 0.46
		scorch_glow.offset_right = w * 0.46
		scorch_glow.offset_top = -22.0
		scorch_glow.offset_bottom = 3.0
	if ember_particles:
		ember_particles.emission_rect_extents = Vector2(w * 0.36, 4.0)
	if collision_shape:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(maxf(30.0, w - 10.0), 48.0)
		collision_shape.shape = rect
		collision_shape.position = Vector2(0.0, -24.0)

func reset() -> void:
	_pulse_time = 0.0
	_fall_progress = 0.0
	var total := maxf(0.4, dormant_duration + warn_duration + impact_duration + linger_duration)
	var t := fposmod(phase_offset, total)
	if t < dormant_duration:
		_enter_dormant(dormant_duration - t)
	elif t < dormant_duration + warn_duration:
		_enter_warning(warn_duration - (t - dormant_duration))
	elif t < dormant_duration + warn_duration + impact_duration:
		_enter_impact(impact_duration - (t - dormant_duration - warn_duration))
	else:
		_enter_linger(linger_duration - (t - dormant_duration - warn_duration - impact_duration))

func _physics_process(delta: float) -> void:
	_pulse_time += delta * 26.0
	if not active:
		return

	if auto_cycle:
		_timer -= delta
		if _timer <= 0.0:
			match state:
				State.DORMANT:
					_enter_warning(warn_duration)
				State.AIM_TELEGRAPH:
					_enter_impact(impact_duration)
				State.METEOR_IMPACT:
					_enter_linger(linger_duration)
				State.SCORCH_LINGER:
					_enter_dormant(dormant_duration)

	if state == State.METEOR_IMPACT:
		_fall_progress = minf(1.0, 1.0 - (_timer / maxf(0.02, impact_duration)))
		_check_overlapping_players()
	elif state == State.SCORCH_LINGER:
		_check_overlapping_players()

	_update_visuals()

func _sync_active_colliders() -> void:
	if not collision_shape:
		return
	var enable_col := active and state != State.DORMANT
	collision_shape.set_deferred("disabled", not enable_col)

func _enter_dormant(dur: float) -> void:
	state = State.DORMANT
	_timer = maxf(0.1, dur)
	_fall_progress = 0.0
	_sync_active_colliders()
	_update_visuals()
	blast_cleared.emit()

func _enter_warning(dur: float) -> void:
	state = State.AIM_TELEGRAPH
	_timer = maxf(0.1, dur)
	_fall_progress = 0.0
	_sync_active_colliders()
	_update_visuals()
	telegraph_started.emit()

func _enter_impact(dur: float) -> void:
	state = State.METEOR_IMPACT
	_timer = maxf(0.06, dur)
	_fall_progress = 0.15
	_sync_active_colliders()
	if ember_particles:
		ember_particles.restart()
		ember_particles.emitting = true
	_update_visuals()
	_check_overlapping_players()
	meteor_impacted.emit()

func _enter_linger(dur: float) -> void:
	state = State.SCORCH_LINGER
	_timer = maxf(0.06, dur)
	_fall_progress = 1.0
	_sync_active_colliders()
	_update_visuals()
	_check_overlapping_players()

func _update_visuals() -> void:
	var flicker := 0.5 + 0.5 * sin(_pulse_time * 1.4)
	var warn_prog := 0.0
	if state == State.AIM_TELEGRAPH:
		warn_prog = clampf(1.0 - (_timer / maxf(0.05, warn_duration)), 0.0, 1.0)

	if reticle_bar:
		reticle_bar.visible = (state != State.DORMANT)
		if state == State.AIM_TELEGRAPH:
			reticle_bar.color = Color(1.0, 0.34 + 0.30 * flicker, 0.10, 0.45 + 0.48 * warn_prog)
		else:
			reticle_bar.color = Color(1.0, 0.72, 0.22, 0.95)
	if aim_column:
		aim_column.visible = (state == State.AIM_TELEGRAPH)
		if aim_column.visible:
			var col_w := lerpf(strike_width * 0.65, 10.0, warn_prog)
			aim_column.offset_left = -col_w * 0.5
			aim_column.offset_right = col_w * 0.5
			aim_column.color = Color(1.0, 0.42 + 0.26 * flicker, 0.12, 0.18 + 0.36 * warn_prog)
	if meteor_sprite:
		meteor_sprite.visible = (state == State.AIM_TELEGRAPH or state == State.METEOR_IMPACT)
		if state == State.AIM_TELEGRAPH:
			meteor_sprite.position = Vector2(0.0, -drop_height + 24.0 + warn_prog * 22.0)
			meteor_sprite.modulate = Color(1.0, 0.75, 0.55, 0.35 + 0.45 * warn_prog)
		elif state == State.METEOR_IMPACT:
			var dive := _fall_progress * _fall_progress
			meteor_sprite.position = Vector2(0.0, lerpf(-drop_height + 46.0, -22.0, dive))
			meteor_sprite.modulate = Color(1.15, 0.96, 0.85, 1.0)
	if blast_flash:
		blast_flash.visible = (state == State.METEOR_IMPACT and _fall_progress >= 0.45)
		if blast_flash.visible:
			blast_flash.color = Color(1.0, 0.58 + 0.28 * flicker, 0.16, 0.55 + 0.30 * flicker)
	if scorch_glow:
		scorch_glow.visible = (state == State.SCORCH_LINGER)
		if scorch_glow.visible:
			var linger_frac := clampf(_timer / maxf(0.05, linger_duration), 0.0, 1.0)
			scorch_glow.color = Color(1.0, 0.32 + 0.22 * flicker, 0.08, 0.75 * linger_frac)

func _check_overlapping_players() -> void:
	if not active or (state != State.METEOR_IMPACT and state != State.SCORCH_LINGER):
		return
	for body in get_overlapping_bodies():
		_on_body_entered(body)

func _on_body_entered(body: Node2D) -> void:
	if not active or (state != State.METEOR_IMPACT and state != State.SCORCH_LINGER):
		return
	if body and (body is BulletBetrayalPlayer or body.is_in_group("player")):
		if "is_alive" in body and body.is_alive and body.has_method("take_damage"):
			body.take_damage(1)

func is_meteor_threatening_at(pos: Vector2) -> bool:
	if not active or state == State.DORMANT:
		return false
	var half_w := maxf(24.0, strike_width * 0.5) + 12.0
	return absf(pos.x - global_position.x) <= half_w and pos.y >= global_position.y - 68.0 and pos.y <= global_position.y + 18.0
