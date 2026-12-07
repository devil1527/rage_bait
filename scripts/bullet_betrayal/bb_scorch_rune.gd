extends Node2D
class_name BulletBetrayalScorchRune

## Embedded volcanic hellfire rune plate for Bullet Betrayal World 4 (Stage 16).
## Detects approaching players, flashes a readable 0.38s crimson telegraph before
## igniting a narrow vertical fire flare, then rests in COOLDOWN (1.30s).
## Never blocks player bullets, never harms enemies, and excludes revive positions while warning/active.

signal warning_started
signal rune_erupted
signal cooldown_finished

enum State {
	DORMANT,
	WARNING,
	ACTIVE,
	COOLDOWN,
}

@export var warning_duration: float = 0.38
@export var active_duration: float = 0.60
@export var cooldown_duration: float = 1.30
@export var trigger_width: float = 56.0
@export var trigger_height: float = 24.0
@export var active: bool = true

var state: State = State.DORMANT
var _state_timer: float = 0.0
var _pulse_time: float = 0.0

@onready var rune_plate: Sprite2D = $RunePlate
@onready var warning_glow: ColorRect = $WarningGlow
@onready var flame_burst: Sprite2D = $FlameBurst
@onready var step_area: Area2D = $StepArea
@onready var step_shape: CollisionShape2D = $StepArea/CollisionShape2D
@onready var hazard_area: Area2D = $HazardArea
@onready var hazard_shape: CollisionShape2D = $HazardArea/CollisionShape2D
@onready var warning_particles: CPUParticles2D = $WarningParticles

var _tex_dormant: Texture2D = preload("res://assets/sprites/hell_rune.png")
var _tex_active: Texture2D = preload("res://assets/sprites/hell_rune_active.png")

func _ready() -> void:
	add_to_group("scorch_runes")
	add_to_group("hazards")
	if step_area:
		step_area.collision_layer = 0
		step_area.collision_mask = 1
		step_area.monitoring = true
		step_area.monitorable = false
		step_area.body_entered.connect(_on_step_body_entered)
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
	if step_shape:
		var srect := RectangleShape2D.new()
		srect.size = Vector2(maxf(24.0, trigger_width), maxf(16.0, trigger_height))
		step_shape.shape = srect
		step_shape.position = Vector2(0.0, -srect.size.y * 0.5)
	if hazard_shape:
		var hrect := RectangleShape2D.new()
		hrect.size = Vector2(26.0, 44.0)
		hazard_shape.shape = hrect
		hazard_shape.position = Vector2(0.0, -22.0)

func reset() -> void:
	state = State.DORMANT
	_state_timer = 0.0
	_pulse_time = 0.0
	_apply_visuals(0.0)

func trigger_warning() -> void:
	if not active or state != State.DORMANT:
		return
	state = State.WARNING
	_state_timer = maxf(0.15, warning_duration)
	_pulse_time = 0.0
	_apply_visuals(0.0)
	if AudioManager:
		AudioManager.play_sfx("warning")
	warning_started.emit()

func _on_step_body_entered(body: Node2D) -> void:
	if not active or state != State.DORMANT:
		return
	if body is BulletBetrayalPlayer or body.is_in_group("player"):
		if "is_alive" in body and not body.is_alive:
			return
		call_deferred("trigger_warning")

func _on_hazard_body_entered(body: Node2D) -> void:
	if not active or state != State.ACTIVE:
		return
	_check_hit_player(body)

func _check_hit_player(body: Node) -> void:
	if body is BulletBetrayalPlayer or (body and body.is_in_group("player")):
		if "is_alive" in body and not body.is_alive:
			return
		if body.has_method("take_damage"):
			body.take_damage(1)

func _physics_process(delta: float) -> void:
	if not active:
		return

	if state == State.DORMANT and step_area:
		for b in step_area.get_overlapping_bodies():
			if (b is BulletBetrayalPlayer or b.is_in_group("player")) and (not ("is_alive" in b) or b.is_alive):
				trigger_warning()
				break

	_pulse_time += delta * 24.0
	match state:
		State.WARNING:
			_state_timer -= delta
			_apply_visuals(0.5 + 0.5 * sin(_pulse_time))
			if _state_timer <= 0.0:
				state = State.ACTIVE
				_state_timer = maxf(0.15, active_duration)
				_apply_visuals(1.0)
				if AudioManager:
					AudioManager.play_sfx("explosion")
				rune_erupted.emit()
		State.ACTIVE:
			_state_timer -= delta
			_apply_visuals(0.5 + 0.5 * sin(_pulse_time))
			if hazard_area:
				for body in hazard_area.get_overlapping_bodies():
					_check_hit_player(body)
			if _state_timer <= 0.0:
				state = State.COOLDOWN
				_state_timer = maxf(0.3, cooldown_duration)
				_apply_visuals(0.0)
		State.COOLDOWN:
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = State.DORMANT
				_apply_visuals(0.0)
				cooldown_finished.emit()

func _apply_visuals(pulse: float) -> void:
	match state:
		State.DORMANT:
			if hazard_shape:
				hazard_shape.disabled = true
			if rune_plate:
				rune_plate.texture = _tex_dormant
				rune_plate.modulate = Color(1.0, 0.72, 0.65, 0.95)
			if warning_glow:
				warning_glow.visible = false
			if flame_burst:
				flame_burst.visible = false
			if warning_particles:
				warning_particles.emitting = false
		State.WARNING:
			if hazard_shape:
				hazard_shape.disabled = true
			if rune_plate:
				rune_plate.texture = _tex_dormant
				rune_plate.modulate = Color(1.6, 0.55 + 0.4 * pulse, 0.2, 1.0)
			if warning_glow:
				warning_glow.visible = true
				warning_glow.color = Color(1.0, 0.35, 0.12, 0.35 + 0.45 * pulse)
			if flame_burst:
				flame_burst.visible = false
			if warning_particles:
				warning_particles.emitting = true
		State.ACTIVE:
			if hazard_shape:
				hazard_shape.disabled = false
			if rune_plate:
				rune_plate.texture = _tex_active
				rune_plate.modulate = Color(1.4, 0.95, 0.65, 1.0)
			if warning_glow:
				warning_glow.visible = true
				warning_glow.color = Color(1.0, 0.52, 0.15, 0.65)
			if flame_burst:
				flame_burst.visible = true
				flame_burst.modulate = Color(1.25, 0.85 + 0.25 * pulse, 0.55, 0.92)
			if warning_particles:
				warning_particles.emitting = true
		State.COOLDOWN:
			if hazard_shape:
				hazard_shape.disabled = true
			if rune_plate:
				rune_plate.texture = _tex_dormant
				rune_plate.modulate = Color(0.45, 0.38, 0.42, 0.85)
			if warning_glow:
				warning_glow.visible = false
			if flame_burst:
				flame_burst.visible = false
			if warning_particles:
				warning_particles.emitting = false

func is_rune_threatening_at(pos: Vector2) -> bool:
	if not active:
		return false
	if state != State.WARNING and state != State.ACTIVE:
		return false
	return absf(pos.x - global_position.x) < 42.0 and absf(pos.y - global_position.y) < 58.0
