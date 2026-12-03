class_name BulletBetrayalBoilingLava
extends Node2D

## Volcanic Boiling Lava Basin Hazard for Bullet Betrayal World 4 (Stage 16).
## Cycles deterministically through SIMMERING -> SWELL_WARNING -> OVERFLOW -> RECEDING.
## Unified vertical coordinate rule (smaller Y = higher):
##   base_surface_y       = global_position.y (low simmering surface, dry below stones)
##   warning_surface_y    = global_position.y - 6.0  (frothing warning swell, non-lethal above stone)
##   overflow_surface_y   = global_position.y - surge_height (24.0 default -> submerges stone by 10px)
## Active Area2D overlap sweep kills any living player whose body enters the swollen magma crest.

signal warning_started
signal overflow_started
signal overflow_ended

enum State {
	SIMMERING,
	SWELL_WARNING,
	OVERFLOW,
	RECEDING,
}

@export var pool_width: float = 125.0
@export var pool_depth: float = 48.0
@export var surge_height: float = 24.0
@export var simmer_duration: float = 1.60
@export var warning_duration: float = 0.90
@export var overflow_duration: float = 1.05
@export var recede_duration: float = 0.60
@export var phase_offset: float = 0.0
@export var active: bool = true

var state: State = State.SIMMERING
var current_surface_y: float = 0.0
var _elapsed: float = 0.0
var _rise_offset: float = 0.0
var _wave_phase: float = 0.0

@onready var hazard_area: Area2D = $HazardArea
@onready var collision_shape: CollisionShape2D = $HazardArea/CollisionShape2D
@onready var lava_body: ColorRect = $Visuals/LavaBody
@onready var lava_crest: ColorRect = $Visuals/LavaCrest
@onready var tide_marker: ColorRect = $Visuals/TideMarker
@onready var bubble_particles: CPUParticles2D = $Visuals/BubbleParticles

func _ready() -> void:
	z_index = 1
	add_to_group("boiling_pools")
	add_to_group("hazards")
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
	var w := maxf(48.0, pool_width)
	var d := maxf(24.0, pool_depth)
	if collision_shape:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w - 4.0, d)
		collision_shape.shape = rect
	if lava_body:
		lava_body.offset_left = -w * 0.5
		lava_body.offset_right = w * 0.5
		lava_body.offset_bottom = d
	if lava_crest:
		lava_crest.offset_left = -w * 0.5
		lava_crest.offset_right = w * 0.5
	if tide_marker:
		tide_marker.offset_left = -w * 0.5 + 2.0
		tide_marker.offset_right = w * 0.5 - 2.0
		tide_marker.offset_top = -surge_height
		tide_marker.offset_bottom = -surge_height + 2.0
	if bubble_particles:
		bubble_particles.emission_rect_extents = Vector2(maxf(12.0, w * 0.44), 4.0)

func _total_cycle() -> float:
	return maxf(1.2, simmer_duration + warning_duration + overflow_duration + recede_duration)

func reset() -> void:
	_elapsed = fmod(maxf(0.0, phase_offset), _total_cycle())
	_wave_phase = 0.0
	_sync_state(0.0)

func _physics_process(delta: float) -> void:
	if not active:
		return
	_wave_phase += delta * 6.5
	_elapsed = fmod(_elapsed + delta, _total_cycle())
	_sync_state(delta)

	if hazard_area:
		for body in hazard_area.get_overlapping_bodies():
			_check_hit_player(body)

	# Direct geometric body sweep so standing players on submerged stones never miss trigger frames
	var tree := get_tree()
	if tree:
		var half_w := maxf(48.0, pool_width) * 0.5 - 2.0
		for p in tree.get_nodes_in_group("player"):
			if is_instance_valid(p) and ("is_alive" in p and p.is_alive):
				var px: float = p.global_position.x
				var pfeet: float = p.global_position.y + 16.0
				var phead: float = p.global_position.y - 12.0
				if (px + 8.0) > (global_position.x - half_w) and (px - 8.0) < (global_position.x + half_w):
					if pfeet > current_surface_y + 1.0 and phead < (global_position.y + pool_depth):
						_check_hit_player(p)

func _sync_state(_delta: float) -> void:
	var total := _total_cycle()
	var t_in := fmod(_elapsed, total)
	var t_sim := maxf(0.25, simmer_duration)
	var t_warn := t_sim + maxf(0.25, warning_duration)
	var t_over := t_warn + maxf(0.25, overflow_duration)

	var prev := state
	var warn_cap := minf(6.0, surge_height * 0.35)

	if t_in < t_sim:
		state = State.SIMMERING
		_rise_offset = sin(_wave_phase * 0.6) * 1.0
	elif t_in < t_warn:
		state = State.SWELL_WARNING
		var p := clampf((t_in - t_sim) / maxf(0.01, warning_duration), 0.0, 1.0)
		_rise_offset = lerpf(0.0, warn_cap, p)
	elif t_in < t_over:
		state = State.OVERFLOW
		var over_elapsed := t_in - t_warn
		var ramp_p := clampf(over_elapsed / 0.14, 0.0, 1.0)
		_rise_offset = lerpf(warn_cap, surge_height, ramp_p)
	else:
		state = State.RECEDING
		var p := clampf((t_in - t_over) / maxf(0.01, recede_duration), 0.0, 1.0)
		_rise_offset = lerpf(surge_height, 0.0, p)

	current_surface_y = global_position.y - _rise_offset

	if state != prev:
		if state == State.SWELL_WARNING:
			if AudioManager:
				AudioManager.play_sfx("warning")
			warning_started.emit()
		elif state == State.OVERFLOW:
			if AudioManager:
				AudioManager.play_sfx("explosion")
			overflow_started.emit()
		elif prev == State.OVERFLOW:
			overflow_ended.emit()

	if hazard_area:
		hazard_area.position.y = -_rise_offset + pool_depth * 0.5

	_sync_visuals()

func _sync_visuals() -> void:
	var pulse := 0.5 + 0.5 * sin(_wave_phase * 2.2)
	if lava_body:
		lava_body.offset_top = -_rise_offset
		match state:
			State.SIMMERING, State.RECEDING:
				lava_body.color = Color(0.68, 0.12, 0.04, 0.68)
			State.SWELL_WARNING:
				lava_body.color = Color(0.84, 0.18 + 0.08 * pulse, 0.05, 0.72)
			State.OVERFLOW:
				lava_body.color = Color(0.96, 0.24, 0.06, 0.76)
	if lava_crest:
		lava_crest.offset_top = -_rise_offset - 2.0
		lava_crest.offset_bottom = -_rise_offset + 5.0
		lava_crest.color = Color(1.0, 0.45 + 0.25 * pulse, 0.08, 0.95)
	if tide_marker:
		tide_marker.visible = (state == State.SWELL_WARNING or state == State.OVERFLOW)
		if state == State.SWELL_WARNING:
			tide_marker.color = Color(1.0, 0.62, 0.18, 0.35 + 0.45 * pulse)
		else:
			tide_marker.color = Color(1.0, 0.36, 0.10, 0.45)
	if bubble_particles:
		bubble_particles.position.y = -_rise_offset
		bubble_particles.emitting = (state == State.SWELL_WARNING or state == State.OVERFLOW)

func _on_hazard_body_entered(body: Node2D) -> void:
	_check_hit_player(body)

func _check_hit_player(body: Node) -> void:
	if not active:
		return
	if body is BulletBetrayalPlayer or (body and body.is_in_group("player")):
		if "is_alive" in body and not body.is_alive:
			return
		if body.has_method("take_damage"):
			body.take_damage(1)

func is_pool_threatening_at(pos: Vector2) -> bool:
	if not active:
		return false
	var half_w := maxf(48.0, pool_width) * 0.5 + 18.0
	if absf(pos.x - global_position.x) > half_w:
		return false
	if state == State.SWELL_WARNING or state == State.OVERFLOW:
		return pos.y >= (global_position.y - surge_height - 42.0) and pos.y <= (global_position.y + pool_depth + 16.0)
	return pos.y >= (global_position.y - 22.0)
