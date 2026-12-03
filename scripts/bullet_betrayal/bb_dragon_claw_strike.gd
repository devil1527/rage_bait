class_name BulletBetrayalDragonClawStrike
extends Area2D

## Giant Abyssal Dragon Claw Environmental Strike for Bullet Betrayal Stage 16 Zone 4.
## Cycles deterministically through:
##   DORMANT -> SHADOW_WARNING (looming talon shadow + scratch scars) -> SLASHING -> EMBEDDED -> RETRACTING
## Slashes diagonally down from background shadows onto the marked 90px strike zone,
## never blocks bullets, and excludes revive anchors during warning/slash/embedded phases.

signal shadow_warning_started
signal claw_struck
signal claw_retracted

enum State {
	DORMANT,
	SHADOW_WARNING,
	SLASHING,
	EMBEDDED,
	RETRACTING,
}

@export var strike_width: float = 90.0
@export var dormant_duration: float = 1.75
@export var warning_duration: float = 1.05
@export var slash_duration: float = 0.16
@export var embedded_duration: float = 0.38
@export var retract_duration: float = 0.45
@export var phase_offset: float = 0.0
@export var active: bool = true

var state: State = State.DORMANT
var _elapsed: float = 0.0
var _pulse_time: float = 0.0

@onready var floor_shadow: Sprite2D = $FloorShadow
@onready var warning_band: ColorRect = $WarningBand
@onready var claw_sprite: Sprite2D = $ClawSprite
@onready var impact_particles: CPUParticles2D = $ImpactParticles
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	z_index = 2
	add_to_group("dragon_claw_strikes")
	add_to_group("hazards")
	collision_layer = 4
	collision_mask = 1
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	_apply_dimensions()
	reset()

func _apply_dimensions() -> void:
	var w := maxf(48.0, strike_width)
	if collision_shape:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w - 6.0, 46.0)
		collision_shape.shape = rect
		collision_shape.position = Vector2(0.0, -23.0)
	if floor_shadow:
		floor_shadow.scale = Vector2(w / 96.0, 1.0)
	if warning_band:
		warning_band.offset_left = -w * 0.5
		warning_band.offset_right = w * 0.5
		warning_band.offset_top = -125.0
		warning_band.offset_bottom = 0.0

func _total_cycle() -> float:
	return maxf(1.2, dormant_duration + warning_duration + slash_duration + embedded_duration + retract_duration)

func reset() -> void:
	_elapsed = fmod(maxf(0.0, phase_offset), _total_cycle())
	_pulse_time = 0.0
	_sync_state(0.0)

func _physics_process(delta: float) -> void:
	if not active:
		return
	_pulse_time += delta * 24.0
	_elapsed = fmod(_elapsed + delta, _total_cycle())
	_sync_state(delta)

	if state == State.SLASHING or state == State.EMBEDDED:
		for body in get_overlapping_bodies():
			_check_hit_player(body)
		var tree := get_tree()
		if tree and collision_shape and collision_shape.shape is RectangleShape2D:
			var rsize := (collision_shape.shape as RectangleShape2D).size
			var cpos := global_position + collision_shape.position
			for p in tree.get_nodes_in_group("player"):
				if is_instance_valid(p) and ("is_alive" in p and p.is_alive):
					var px: float = p.global_position.x
					var phead: float = p.global_position.y - 12.0
					var pfeet: float = p.global_position.y + 16.0
					if (px + 8.0) > (cpos.x - rsize.x * 0.5) and (px - 8.0) < (cpos.x + rsize.x * 0.5):
						if pfeet > (cpos.y - rsize.y * 0.5) and phead < (cpos.y + rsize.y * 0.5):
							_check_hit_player(p)

func _sync_state(_delta: float) -> void:
	var total := _total_cycle()
	var t_in := fmod(_elapsed, total)
	var t_dorm := maxf(0.25, dormant_duration)
	var t_warn := t_dorm + maxf(0.25, warning_duration)
	var t_slash := t_warn + maxf(0.08, slash_duration)
	var t_emb := t_slash + maxf(0.15, embedded_duration)

	var prev := state
	var warn_prog := 0.0
	var strike_prog := 0.0

	if t_in < t_dorm:
		state = State.DORMANT
	elif t_in < t_warn:
		state = State.SHADOW_WARNING
		warn_prog = clampf((t_in - t_dorm) / maxf(0.01, warning_duration), 0.0, 1.0)
	elif t_in < t_slash:
		state = State.SLASHING
		strike_prog = clampf((t_in - t_warn) / maxf(0.01, slash_duration), 0.0, 1.0)
	elif t_in < t_emb:
		state = State.EMBEDDED
		strike_prog = 1.0
	else:
		state = State.RETRACTING
		strike_prog = 1.0 - clampf((t_in - t_emb) / maxf(0.01, retract_duration), 0.0, 1.0)

	if state != prev:
		if state == State.SHADOW_WARNING:
			if AudioManager:
				AudioManager.play_sfx("warning")
			shadow_warning_started.emit()
		elif state == State.SLASHING:
			if AudioManager:
				AudioManager.play_sfx("claw_slash")
			if impact_particles:
				impact_particles.restart()
				impact_particles.emitting = true
			claw_struck.emit()
		elif state == State.DORMANT and prev == State.RETRACTING:
			claw_retracted.emit()

	_sync_visuals_and_hitbox(warn_prog, strike_prog)

func _sync_visuals_and_hitbox(warn_prog: float, strike_prog: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_pulse_time)
	var lethal := (state == State.SLASHING or state == State.EMBEDDED)

	if collision_shape:
		collision_shape.disabled = not lethal

	if floor_shadow:
		match state:
			State.DORMANT:
				floor_shadow.visible = false
			State.SHADOW_WARNING:
				floor_shadow.visible = true
				var w_scale := (strike_width / 96.0) * lerpf(1.25, 0.96, warn_prog)
				floor_shadow.scale = Vector2(w_scale, lerpf(0.65, 1.05, warn_prog))
				floor_shadow.modulate = Color(1.0, 0.85, 0.85, 0.35 + 0.55 * warn_prog)
			State.SLASHING, State.EMBEDDED:
				floor_shadow.visible = true
				floor_shadow.scale = Vector2(strike_width / 96.0, 1.05)
				floor_shadow.modulate = Color(1.2, 0.65, 0.55, 0.95)
			State.RETRACTING:
				floor_shadow.visible = true
				floor_shadow.modulate = Color(0.8, 0.4, 0.4, strike_prog * 0.7)

	if warning_band:
		warning_band.visible = false

	if claw_sprite:
		match state:
			State.DORMANT:
				claw_sprite.visible = false
			State.SHADOW_WARNING:
				claw_sprite.visible = true
				claw_sprite.position = Vector2(lerpf(38.0, 28.0, warn_prog), lerpf(-132.0, -96.0, warn_prog))
				claw_sprite.modulate = Color(0.7, 0.35, 0.35, 0.20 + 0.42 * warn_prog)
			State.SLASHING:
				claw_sprite.visible = true
				var p := strike_prog * strike_prog
				claw_sprite.position = Vector2(lerpf(28.0, 0.0, p), lerpf(-96.0, -34.0, p))
				claw_sprite.modulate = Color(1.15, 0.9, 0.88, 1.0)
			State.EMBEDDED:
				claw_sprite.visible = true
				claw_sprite.position = Vector2(0.0, -34.0)
				claw_sprite.modulate = Color(1.1, 0.85, 0.85, 1.0)
			State.RETRACTING:
				claw_sprite.visible = true
				claw_sprite.position = Vector2(lerpf(32.0, 0.0, strike_prog), lerpf(-124.0, -34.0, strike_prog))
				claw_sprite.modulate = Color(0.9, 0.65, 0.65, strike_prog)

func _on_body_entered(body: Node2D) -> void:
	if state == State.SLASHING or state == State.EMBEDDED:
		_check_hit_player(body)

func _check_hit_player(body: Node) -> void:
	if not active:
		return
	if body is BulletBetrayalPlayer or (body and body.is_in_group("player")):
		if "is_alive" in body and not body.is_alive:
			return
		if body.has_method("take_damage"):
			body.take_damage(1)

func is_claw_threatening_at(pos: Vector2) -> bool:
	if not active:
		return false
	if state != State.SHADOW_WARNING and state != State.SLASHING and state != State.EMBEDDED:
		return false
	return absf(pos.x - global_position.x) <= (strike_width * 0.5 + 14.0) and pos.y >= (global_position.y - 80.0) and pos.y <= (global_position.y + 22.0)
