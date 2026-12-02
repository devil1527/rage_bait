extends StaticBody2D
class_name BulletBetrayalCrumblingLedge

## Crumbling obsidian bridge platform for Bullet Betrayal World 4 (Stage 16).
## Shakes and glows with molten cracks upon player landing, collapses cleanly
## with immediate collision removal, then regenerates deterministically after
## regen_delay so players never suffer unfair permanent softlocks.
## Tagged in "unstable_platforms" so BulletBetrayalPlayer never stores or selects
## revive anchors on top of it.

signal ledge_shaking
signal ledge_collapsed
signal ledge_restored

enum State {
	INTACT,
	SHAKING,
	COLLAPSED,
}

@export var platform_width: float = 90.0
@export var platform_height: float = 20.0
@export var collapse_delay: float = 0.55
@export var regen_delay: float = 3.0
@export var active: bool = true

var state: State = State.INTACT
var _initial_pos: Vector2 = Vector2.ZERO
var _state_timer: float = 0.0
var _pulse_time: float = 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var deck_sprite: Sprite2D = $DeckSprite
@onready var fissure_glow: ColorRect = $FissureGlow
@onready var ghost_outline: ColorRect = $GhostOutline
@onready var step_area: Area2D = $StepArea
@onready var step_col: CollisionShape2D = $StepArea/CollisionShape2D
@onready var debris_particles: CPUParticles2D = $DebrisParticles

func _ready() -> void:
	add_to_group("crumbling_ledges")
	add_to_group("unstable_platforms")
	collision_layer = 2
	collision_mask = 0
	_initial_pos = position
	_apply_dimensions()
	if step_area:
		step_area.collision_layer = 0
		step_area.collision_mask = 1
		step_area.monitoring = true
		step_area.monitorable = false
		step_area.body_entered.connect(_on_step_body_entered)
	reset()

func _apply_dimensions() -> void:
	var w := maxf(40.0, platform_width)
	var h := maxf(16.0, platform_height)
	if collision_shape:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w, h)
		collision_shape.shape = rect
	if deck_sprite:
		deck_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		deck_sprite.region_enabled = true
		deck_sprite.region_rect = Rect2(0.0, 0.0, w, h)
	if fissure_glow:
		fissure_glow.offset_left = -w * 0.5 + 3.0
		fissure_glow.offset_right = w * 0.5 - 3.0
		fissure_glow.offset_top = -h * 0.5 + 1.0
		fissure_glow.offset_bottom = -h * 0.5 + 4.0
	if ghost_outline:
		ghost_outline.offset_left = -w * 0.5
		ghost_outline.offset_right = w * 0.5
		ghost_outline.offset_top = -h * 0.5
		ghost_outline.offset_bottom = h * 0.5
	if step_col:
		var srect := RectangleShape2D.new()
		srect.size = Vector2(maxf(24.0, w - 4.0), 16.0)
		step_col.shape = srect
		step_col.position = Vector2(0.0, -h * 0.5 - 4.0)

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
	if fissure_glow:
		fissure_glow.visible = true
		fissure_glow.color = Color(1.0, 0.36, 0.12, 0.55)
	if ghost_outline:
		ghost_outline.visible = false
	if debris_particles:
		debris_particles.emitting = false

func trigger_collapse() -> void:
	if not active or state != State.INTACT:
		return
	state = State.SHAKING
	_state_timer = maxf(0.15, collapse_delay)
	_pulse_time = 0.0
	if debris_particles:
		debris_particles.restart()
		debris_particles.emitting = true
	if AudioManager:
		AudioManager.play_sfx("warning")
	ledge_shaking.emit()

func _on_step_body_entered(body: Node2D) -> void:
	if not active or state != State.INTACT:
		return
	if not (body is BulletBetrayalPlayer or body.is_in_group("player")):
		return
	if "is_alive" in body and not body.is_alive:
		return
	# Only collapse when player lands on/above top surface, not brushing underside
	if body.global_position.y <= global_position.y + 4.0:
		call_deferred("trigger_collapse")

func _physics_process(delta: float) -> void:
	if not active:
		return

	if state == State.INTACT:
		if step_area:
			for body in step_area.get_overlapping_bodies():
				if (body is BulletBetrayalPlayer or body.is_in_group("player")) and (not ("is_alive" in body) or body.is_alive):
					if body.global_position.y <= global_position.y + 4.0:
						trigger_collapse()
						break
		return

	_pulse_time += delta * 28.0
	var pulse := 0.5 + 0.5 * sin(_pulse_time)

	match state:
		State.SHAKING:
			_state_timer -= delta
			var shake_x := sin(_pulse_time * 2.2) * 3.0
			if deck_sprite:
				deck_sprite.position = Vector2(shake_x, 0.0)
				deck_sprite.modulate = Color(1.2 + 0.3 * pulse, 0.65 + 0.25 * pulse, 0.42, 1.0)
			if fissure_glow:
				fissure_glow.color = Color(1.0, 0.48 + 0.35 * pulse, 0.14, 0.85 + 0.15 * pulse)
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
				var shimmer := 0.18 + 0.22 * (0.5 + 0.5 * sin(_pulse_time * 0.4))
				if _state_timer < 0.7:
					shimmer = 0.45 + 0.35 * pulse
				ghost_outline.color = Color(1.0, 0.35, 0.15, shimmer)
			if _state_timer <= 0.0:
				reset()
				ledge_restored.emit()

func _collapse_now() -> void:
	state = State.COLLAPSED
	_state_timer = maxf(0.6, regen_delay)
	if collision_shape:
		collision_shape.disabled = true
	if fissure_glow:
		fissure_glow.visible = false
	if ghost_outline:
		ghost_outline.visible = true
	if AudioManager:
		AudioManager.play_sfx("land")
	ledge_collapsed.emit()
