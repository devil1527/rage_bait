extends Node2D
class_name BulletBetrayalArtilleryStrike
## Repeating timed cliffside mortar strike zone for Bullet Betrayal Stage 12.
## Features a clear ~1.0s incoming shell + target reticle warning, ~0.28s lethal explosion
## on a ~3.0s deterministic cycle, zero enemy damage, and zero bullet collision blocking.

signal warning_started
signal detonation_started
signal cycle_completed

enum State {
	IDLE,
	WARNING,
	EXPLODING,
}

@export var cycle_duration: float = 3.0
@export var phase_offset: float = 0.0
@export var warning_duration: float = 1.0
@export var active_blast_duration: float = 0.28
@export var blast_radius: float = 42.0
@export var shell_drop_height: float = 200.0
@export var active: bool = true

var state: State = State.IDLE
var _elapsed: float = 0.0
var _pulse_time: float = 0.0
var _blast_hit_emitted: bool = false

@onready var reticle_plate: Sprite2D = $ReticlePlate
@onready var danger_beam: ColorRect = $DangerBeam
@onready var blast_ring: Sprite2D = $BlastRing
@onready var warning_glow: Sprite2D = $WarningGlow
@onready var incoming_shell: Sprite2D = $IncomingShell
@onready var explosion_fx: Node2D = $ExplosionFX
@onready var scorch_mark: Sprite2D = $ExplosionFX/ScorchMark
@onready var fire_core: Sprite2D = $ExplosionFX/FireCore
@onready var shockwave: Sprite2D = $ExplosionFX/Shockwave
@onready var shrapnel_particles: CPUParticles2D = $ExplosionFX/ShrapnelParticles

func _ready() -> void:
	add_to_group("artillery_strikes")
	add_to_group("hazards")
	_elapsed = fmod(maxf(0.0, phase_offset), maxf(0.5, cycle_duration))
	_sync_state_visuals(0.0)

func reset() -> void:
	_elapsed = fmod(maxf(0.0, phase_offset), maxf(0.5, cycle_duration))
	_pulse_time = 0.0
	_blast_hit_emitted = false
	_sync_state_visuals(0.0)

func _physics_process(delta: float) -> void:
	if not active:
		return
	var total := maxf(0.5, cycle_duration)
	_elapsed = fmod(_elapsed + delta, total)
	_sync_state_visuals(delta)

	if state == State.EXPLODING:
		_check_player_blast_hit()

func _sync_state_visuals(delta: float) -> void:
	var total := maxf(0.5, cycle_duration)
	var blast_t := clampf(active_blast_duration, 0.10, total * 0.4)
	var warn_t := clampf(warning_duration, 0.25, total - blast_t - 0.2)
	var safe_t := maxf(0.2, total - warn_t - blast_t)

	var prev_state := state
	var t_in_cycle := fmod(_elapsed, total)

	if t_in_cycle < safe_t:
		state = State.IDLE
	elif t_in_cycle < safe_t + warn_t:
		state = State.WARNING
	else:
		state = State.EXPLODING

	if state != prev_state:
		if state == State.WARNING:
			warning_started.emit()
		elif state == State.EXPLODING:
			_blast_hit_emitted = false
			if explosion_fx:
				explosion_fx.visible = true
			if shrapnel_particles:
				shrapnel_particles.restart()
				shrapnel_particles.emitting = true
			if AudioManager:
				AudioManager.play_sfx("explosion")
			detonation_started.emit()
		elif state == State.IDLE and prev_state == State.EXPLODING:
			cycle_completed.emit()

	_pulse_time += delta * (14.0 if state == State.WARNING else 4.0)
	var pulse := 0.5 + 0.5 * sin(_pulse_time)

	match state:
		State.IDLE:
			if reticle_plate:
				reticle_plate.modulate = Color(0.85, 0.85, 0.85, 0.65)
			if danger_beam:
				danger_beam.visible = false
			if blast_ring:
				blast_ring.visible = false
			if warning_glow:
				warning_glow.visible = false
			if incoming_shell:
				incoming_shell.visible = false
			if explosion_fx:
				explosion_fx.visible = false

		State.WARNING:
			var warn_prog := clampf((t_in_cycle - safe_t) / maxf(0.01, warn_t), 0.0, 1.0)
			if reticle_plate:
				reticle_plate.modulate = Color(1.3, 0.75 + 0.45 * pulse, 0.5, 0.98)
			if danger_beam:
				danger_beam.visible = true
				danger_beam.offset_left = -blast_radius * 0.36
				danger_beam.offset_right = blast_radius * 0.36
				danger_beam.offset_top = -shell_drop_height
				danger_beam.offset_bottom = 0.0
				danger_beam.color = Color(1.0, 0.32, 0.16, lerpf(0.10, 0.28, warn_prog) + 0.08 * pulse)
			if blast_ring:
				blast_ring.visible = true
				var ring_s := lerpf(1.35, 0.58, warn_prog) * (blast_radius / 32.0)
				blast_ring.scale = Vector2(ring_s, ring_s * 0.42)
				blast_ring.modulate = Color(1.0, lerpf(0.75, 0.22, warn_prog), 0.18, lerpf(0.45, 0.92, warn_prog))
			if warning_glow:
				warning_glow.visible = true
				var gs := 0.85 + 0.35 * pulse
				warning_glow.scale = Vector2(gs, gs * 0.65)
				warning_glow.modulate = Color(1.0, 0.35, 0.18, 0.45 + 0.40 * pulse)
			if incoming_shell:
				incoming_shell.visible = true
				incoming_shell.position = Vector2(0.0, lerpf(-shell_drop_height, -10.0, warn_prog * warn_prog))
			if explosion_fx:
				explosion_fx.visible = false

		State.EXPLODING:
			var exp_prog := clampf((t_in_cycle - safe_t - warn_t) / maxf(0.01, blast_t), 0.0, 1.0)
			if reticle_plate:
				reticle_plate.modulate = Color(1.4, 0.5, 0.3, 1.0 - exp_prog * 0.4)
			if danger_beam:
				danger_beam.visible = false
			if blast_ring:
				blast_ring.visible = false
			if warning_glow:
				warning_glow.visible = false
			if incoming_shell:
				incoming_shell.visible = false
			if explosion_fx:
				explosion_fx.visible = true
				if fire_core:
					var fs := (blast_radius / 26.0) * lerpf(0.85, 1.35, sin(exp_prog * PI))
					fire_core.scale = Vector2(maxf(0.4, fs), maxf(0.4, fs))
					fire_core.modulate = Color(1.3, 0.9, 0.6, 1.0 - exp_prog * 0.65)
				if shockwave:
					var sw := (blast_radius / 22.0) * lerpf(0.45, 1.45, exp_prog)
					shockwave.scale = Vector2(sw, sw * 0.72)
					shockwave.modulate = Color(1.0, 0.68, 0.28, 1.0 - exp_prog)
				if scorch_mark:
					scorch_mark.modulate = Color(1.0, 1.0, 1.0, 0.85 * (1.0 - exp_prog * 0.5))

func _check_player_blast_hit() -> void:
	var tree := get_tree()
	if not tree:
		return
	for p in tree.get_nodes_in_group("player"):
		if not is_instance_valid(p) or not p is Node2D:
			continue
		if "is_alive" in p and not p.is_alive:
			continue
		if _is_player_inside_blast(p.global_position):
			if p.has_method("take_damage"):
				p.call("take_damage", 1)

func _is_player_inside_blast(pos: Vector2) -> bool:
	var dx := absf(pos.x - global_position.x)
	var dy := global_position.y - pos.y
	return dx <= blast_radius and dy >= -20.0 and dy <= blast_radius + 18.0

func get_time_until_blast() -> float:
	var total := maxf(0.5, cycle_duration)
	var blast_t := clampf(active_blast_duration, 0.10, total * 0.4)
	var warn_t := clampf(warning_duration, 0.25, total - blast_t - 0.2)
	var safe_t := maxf(0.2, total - warn_t - blast_t)
	var t_in_cycle := fmod(_elapsed, total)
	if t_in_cycle >= safe_t + warn_t:
		return 0.0
	return (safe_t + warn_t) - t_in_cycle

func is_blast_threatening_at(pos: Vector2) -> bool:
	if not active:
		return false
	var dx := absf(pos.x - global_position.x)
	var dy := global_position.y - pos.y
	if dx > blast_radius + 14.0 or dy < -24.0 or dy > blast_radius + 26.0:
		return false
	return state == State.EXPLODING or state == State.WARNING
