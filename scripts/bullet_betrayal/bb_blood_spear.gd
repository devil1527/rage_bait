class_name BulletBetrayalBloodSpear
extends Area2D

## Carved obsidian-blood spear shrine for Stage 18 (Blood Temple).
## Supports FLOOR_UP (emerging upward from floor plinth) and CEILING_DOWN (descending from lintel).
## Cycles deterministically: COOLDOWN -> SIGIL_CHARGE (crimson glyph warning) -> STRIKE (lethal) -> RETRACT.
## Keeps Layer 4 shape active during SIGIL_CHARGE, STRIKE, and RETRACT so revive checks skip threatened steps.

signal warning_started
signal spear_struck
signal spear_retracted

enum SpearOrientation {
	FLOOR_UP = 0,
	CEILING_DOWN = 1,
}

enum State {
	COOLDOWN = 0,
	SIGIL_CHARGE = 1,
	STRIKE = 2,
	RETRACT = 3,
}

@export var orientation: SpearOrientation = SpearOrientation.FLOOR_UP
@export var spear_height: float = 70.0
@export var spear_width: float = 28.0
@export var cooldown_duration: float = 0.90
@export var warn_duration: float = 0.70
@export var active_duration: float = 0.95
@export var retract_duration: float = 0.25
@export var phase_offset: float = 0.0
@export var auto_cycle: bool = true
@export var active: bool = true

var state: State = State.COOLDOWN
var _timer: float = 0.0
var _extension: float = 0.0
var _pulse_time: float = 0.0

@onready var plinth_sprite: Sprite2D = $PlinthSprite
@onready var sigil_glow: ColorRect = $SigilGlow
@onready var warning_shaft: ColorRect = $WarningShaft
@onready var spear_clip: Control = $SpearClip
@onready var spear_sprite: Sprite2D = $SpearClip/SpearSprite
@onready var blood_particles: CPUParticles2D = $BloodParticles
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	z_index = 2
	add_to_group("blood_spears")
	add_to_group("hazards")
	collision_layer = 4
	collision_mask = 1
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	_configure_geometry()
	reset()

func _configure_geometry() -> void:
	var h := maxf(40.0, spear_height)
	var w := maxf(20.0, spear_width)
	var is_up := (orientation == SpearOrientation.FLOOR_UP)

	if plinth_sprite:
		plinth_sprite.flip_v = not is_up
		plinth_sprite.position = Vector2(0.0, -7.0 if is_up else 7.0)
		plinth_sprite.scale = Vector2(maxf(0.8, w / 34.0), 1.0)
	if sigil_glow:
		sigil_glow.offset_left = -w * 0.62
		sigil_glow.offset_right = w * 0.62
		sigil_glow.offset_top = -14.0 if is_up else 0.0
		sigil_glow.offset_bottom = 0.0 if is_up else 14.0
	if warning_shaft:
		warning_shaft.offset_left = -3.0
		warning_shaft.offset_right = 3.0
		warning_shaft.offset_top = -h if is_up else 6.0
		warning_shaft.offset_bottom = -6.0 if is_up else h
	if spear_clip:
		spear_clip.offset_left = -w * 0.5
		spear_clip.offset_right = w * 0.5
		if is_up:
			spear_clip.offset_top = -h - 4.0
			spear_clip.offset_bottom = -6.0
		else:
			spear_clip.offset_top = 6.0
			spear_clip.offset_bottom = h + 4.0
	if spear_sprite:
		spear_sprite.flip_v = not is_up
		spear_sprite.scale = Vector2(w / 28.0, h / 72.0)
	if blood_particles:
		blood_particles.position = Vector2(0.0, -10.0 if is_up else 10.0)
		blood_particles.direction = Vector2(0.0, -1.0 if is_up else 1.0)
	if collision_shape:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(maxf(14.0, w - 6.0), h - 6.0)
		collision_shape.shape = rect
		collision_shape.position = Vector2(0.0, -(h - 6.0) * 0.5 if is_up else (h - 6.0) * 0.5)

func reset() -> void:
	_pulse_time = 0.0
	var total := maxf(0.2, cooldown_duration + warn_duration + active_duration + retract_duration)
	var t := fposmod(phase_offset, total)
	if t < cooldown_duration:
		_enter_cooldown(cooldown_duration - t)
	elif t < cooldown_duration + warn_duration:
		_enter_warning(warn_duration - (t - cooldown_duration))
	elif t < cooldown_duration + warn_duration + active_duration:
		_enter_strike(active_duration - (t - cooldown_duration - warn_duration))
	else:
		_enter_retract(retract_duration - (t - cooldown_duration - warn_duration - active_duration))

func _physics_process(delta: float) -> void:
	_pulse_time += delta * 26.0
	if not active:
		return

	if auto_cycle:
		_timer -= delta
		if _timer <= 0.0:
			match state:
				State.COOLDOWN:
					_enter_warning(warn_duration)
				State.SIGIL_CHARGE:
					_enter_strike(active_duration)
				State.STRIKE:
					_enter_retract(retract_duration)
				State.RETRACT:
					_enter_cooldown(cooldown_duration)

	match state:
		State.COOLDOWN:
			_extension = 0.0
		State.SIGIL_CHARGE:
			_extension = 0.08
		State.STRIKE:
			_extension = minf(1.0, _extension + delta * 14.0)
			_check_overlapping_players()
		State.RETRACT:
			_extension = maxf(0.0, _extension - delta * 6.5)

	_update_visuals()

func _enter_cooldown(dur: float) -> void:
	state = State.COOLDOWN
	_timer = dur
	_extension = 0.0
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	_update_visuals()

func _enter_warning(dur: float) -> void:
	state = State.SIGIL_CHARGE
	_timer = dur
	_extension = 0.08
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	_update_visuals()
	warning_started.emit()

func _enter_strike(dur: float) -> void:
	state = State.STRIKE
	_timer = dur
	_extension = 1.0
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if blood_particles:
		blood_particles.restart()
		blood_particles.emitting = true
	_update_visuals()
	_check_overlapping_players()
	spear_struck.emit()

func _enter_retract(dur: float) -> void:
	state = State.RETRACT
	_timer = dur
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	_update_visuals()
	spear_retracted.emit()

func _update_visuals() -> void:
	var h := maxf(40.0, spear_height)
	var is_up := (orientation == SpearOrientation.FLOOR_UP)
	if sigil_glow:
		sigil_glow.visible = (state != State.COOLDOWN)
		if state == State.SIGIL_CHARGE:
			var flicker := 0.5 + 0.5 * sin(_pulse_time * 1.4)
			sigil_glow.color = Color(1.0, 0.14 + 0.14 * flicker, 0.24, 0.35 + 0.45 * flicker)
		elif state == State.STRIKE:
			sigil_glow.color = Color(1.0, 0.20, 0.30, 0.85)
		else:
			sigil_glow.color = Color(0.75, 0.10, 0.18, 0.30)
	if warning_shaft:
		warning_shaft.visible = (state == State.SIGIL_CHARGE)
		if warning_shaft.visible:
			var pulse := 0.5 + 0.5 * sin(_pulse_time * 1.6)
			warning_shaft.color = Color(1.0, 0.18, 0.32, 0.25 + 0.45 * pulse)
	if spear_sprite and spear_clip:
		spear_sprite.visible = (_extension > 0.02)
		var w_half := spear_clip.size.x * 0.5
		if is_up:
			spear_sprite.position = Vector2(w_half, spear_clip.size.y + (h * 0.5) - (h * _extension))
		else:
			spear_sprite.position = Vector2(w_half, -(h * 0.5) + (h * _extension))

func _check_overlapping_players() -> void:
	if not active or state != State.STRIKE:
		return
	for body in get_overlapping_bodies():
		_on_body_entered(body)

func _on_body_entered(body: Node2D) -> void:
	if not active or state != State.STRIKE:
		return
	if body and (body is BulletBetrayalPlayer or body.is_in_group("player")):
		if "is_alive" in body and body.is_alive and body.has_method("take_damage"):
			body.take_damage(1)

func is_spear_threatening_at(pos: Vector2) -> bool:
	if not active or state == State.COOLDOWN:
		return false
	var half_w := maxf(14.0, spear_width * 0.5) + 16.0
	if absf(pos.x - global_position.x) > half_w:
		return false
	var h := maxf(40.0, spear_height) + 12.0
	if orientation == SpearOrientation.FLOOR_UP:
		return pos.y >= global_position.y - h and pos.y <= global_position.y + 18.0
	return pos.y >= global_position.y - 18.0 and pos.y <= global_position.y + h
