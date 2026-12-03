class_name BulletBetrayalRoarSlab
extends StaticBody2D

## Roar-Triggered Fracturing Spine/Basalt Slab for Bullet Betrayal Stage 16 Zone 3.
## Reacts to abyssal dragon roar triggers (trigger_roar_wave):
##   INTACT -> CRACKING (glowing fissures) -> SHAKING -> COLLAPSED -> REFORMS cleanly.
## Tagged in "unstable_platforms" and "roar_slabs" so players never record or receive
## revive anchors on top of it, and auto-reforms after regen_delay for zero softlocks.

signal slab_cracking
signal slab_shaking
signal slab_collapsed
signal slab_restored

enum State {
	INTACT,
	CRACKING,
	SHAKING,
	COLLAPSED,
}

@export var slab_width: float = 95.0
@export var slab_height: float = 20.0
@export var regen_delay: float = 2.80
@export var active: bool = true

var state: State = State.INTACT
var _initial_pos: Vector2 = Vector2.ZERO
var _state_timer: float = 0.0
var _shake_window: float = 0.78
var _pulse_time: float = 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var deck_sprite: Sprite2D = $DeckSprite
@onready var cracks_glow: ColorRect = $CracksGlow
@onready var ghost_outline: ColorRect = $GhostOutline
@onready var debris_particles: CPUParticles2D = $DebrisParticles

func _ready() -> void:
	add_to_group("roar_slabs")
	add_to_group("unstable_platforms")
	collision_layer = 2
	collision_mask = 0
	_initial_pos = position
	_apply_dimensions()
	reset()

func _apply_dimensions() -> void:
	var w := maxf(48.0, slab_width)
	var h := maxf(16.0, slab_height)
	if collision_shape:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w, h)
		collision_shape.shape = rect
	if deck_sprite:
		deck_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		deck_sprite.region_enabled = true
		deck_sprite.region_rect = Rect2(0.0, 0.0, w, h)
	if cracks_glow:
		cracks_glow.offset_left = -w * 0.5 + 3.0
		cracks_glow.offset_right = w * 0.5 - 3.0
		cracks_glow.offset_top = -h * 0.5 + 1.0
		cracks_glow.offset_bottom = h * 0.5 - 2.0
	if ghost_outline:
		ghost_outline.offset_left = -w * 0.5
		ghost_outline.offset_right = w * 0.5
		ghost_outline.offset_top = -h * 0.5
		ghost_outline.offset_bottom = h * 0.5
	if debris_particles:
		debris_particles.emission_rect_extents = Vector2(w * 0.45, 4.0)

func reset() -> void:
	state = State.INTACT
	_state_timer = 0.0
	_pulse_time = 0.0
	position = _initial_pos
	if collision_shape:
		collision_shape.disabled = false
	if deck_sprite:
		deck_sprite.visible = true
		deck_sprite.position = Vector2.ZERO
		deck_sprite.modulate = Color.WHITE
	if cracks_glow:
		cracks_glow.visible = false
	if ghost_outline:
		ghost_outline.visible = false
	if debris_particles:
		debris_particles.emitting = false

func trigger_roar_wave(collapse_delay: float, shake_window: float = 0.78) -> bool:
	if not active or state != State.INTACT:
		return false
	var total := maxf(0.45, collapse_delay)
	_shake_window = clampf(shake_window, 0.30, total)
	var crack_wait := total - _shake_window
	_pulse_time = 0.0
	if crack_wait > 0.02:
		state = State.CRACKING
		_state_timer = crack_wait
		if cracks_glow:
			cracks_glow.visible = true
		slab_cracking.emit()
	else:
		_enter_shaking()
	return true

func _enter_shaking() -> void:
	state = State.SHAKING
	_state_timer = maxf(0.20, _shake_window)
	if cracks_glow:
		cracks_glow.visible = true
	if debris_particles:
		debris_particles.restart()
		debris_particles.emitting = true
	if AudioManager:
		AudioManager.play_sfx("warning")
	slab_shaking.emit()

func _collapse_now() -> void:
	state = State.COLLAPSED
	_state_timer = maxf(0.8, regen_delay)
	if collision_shape:
		collision_shape.disabled = true
	if cracks_glow:
		cracks_glow.visible = false
	if ghost_outline:
		ghost_outline.visible = true
	if AudioManager:
		AudioManager.play_sfx("land")
	slab_collapsed.emit()

func _physics_process(delta: float) -> void:
	if not active or state == State.INTACT:
		return

	_pulse_time += delta * 26.0
	var pulse := 0.5 + 0.5 * sin(_pulse_time)

	match state:
		State.CRACKING:
			_state_timer -= delta
			if deck_sprite:
				deck_sprite.modulate = Color(1.12, 0.86 - 0.14 * pulse, 0.78, 1.0)
			if cracks_glow:
				cracks_glow.color = Color(1.0, 0.28 + 0.24 * pulse, 0.08, 0.30 + 0.32 * pulse)
			if _state_timer <= 0.0:
				_enter_shaking()
		State.SHAKING:
			_state_timer -= delta
			var shake_x := sin(_pulse_time * 2.4) * 3.5
			if deck_sprite:
				deck_sprite.position = Vector2(shake_x, 0.0)
				deck_sprite.modulate = Color(1.25 + 0.25 * pulse, 0.62 + 0.22 * pulse, 0.36, 1.0)
			if cracks_glow:
				cracks_glow.color = Color(1.0, 0.52 + 0.32 * pulse, 0.14, 0.65 + 0.25 * pulse)
			if _state_timer <= 0.0:
				_collapse_now()
		State.COLLAPSED:
			_state_timer -= delta
			if deck_sprite and deck_sprite.visible:
				deck_sprite.position.y += 280.0 * delta
				deck_sprite.modulate.a = maxf(0.0, deck_sprite.modulate.a - delta * 4.5)
				if deck_sprite.modulate.a <= 0.01:
					deck_sprite.visible = false
			if ghost_outline:
				var shimmer := 0.20 + 0.20 * (0.5 + 0.5 * sin(_pulse_time * 0.35))
				if _state_timer < 0.75:
					shimmer = 0.45 + 0.35 * pulse
				ghost_outline.color = Color(1.0, 0.36, 0.14, shimmer)
			if _state_timer <= 0.0:
				reset()
				slab_restored.emit()
