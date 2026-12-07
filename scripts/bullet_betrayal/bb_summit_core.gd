extends Node2D
class_name BulletBetrayalSummitCore

## Multi-phase Citadel Defense Pylon for Bullet Betrayal World 3 Finale (Stage 15).
## Escalates Citadel hazards across Phase I -> Phase II -> Phase III as kills advance
## toward 10/10, and shuts down cleanly upon the 10th kill so Extraction opens safely.
## Never consumes bullets and never modifies global 10-enemy / 10-bullet rules.

signal phase_changed(new_phase: int)
signal shutdown_completed

enum Phase {
	PHASE_1 = 1,
	PHASE_2 = 2,
	PHASE_3 = 3,
	SHUTDOWN = 4,
}

@export var mortar_west_path: NodePath
@export var mortar_east_path: NodePath
@export var cannon_citadel_path: NodePath
@export var laser_east_path: NodePath
@export var cryo_core_path: NodePath
@export var commander_path: NodePath

var phase: Phase = Phase.PHASE_1
var _phase2_forced: bool = false
var _pulse_time: float = 0.0
var _base_y: float = 0.0

@onready var core_sprite: Sprite2D = $CoreSprite
@onready var core_crystal: ColorRect = $CoreCrystal
@onready var halo_glow: Sprite2D = $HaloGlow
@onready var status_label: Label = $StatusLabel

func _ready() -> void:
	add_to_group("summit_cores")
	_base_y = position.y
	set_phase(Phase.PHASE_1, true)

func _process(delta: float) -> void:
	var spd := 3.5
	match phase:
		Phase.PHASE_2:
			spd = 7.0
		Phase.PHASE_3:
			spd = 13.0
		Phase.SHUTDOWN:
			spd = 1.5
	_pulse_time += delta * spd
	var pulse := 0.5 + 0.5 * sin(_pulse_time)

	# Subtle hovering float while active; settles when offline
	if phase == Phase.SHUTDOWN:
		position.y = lerpf(position.y, _base_y + 4.0, clampf(delta * 4.0, 0.0, 1.0))
	else:
		position.y = _base_y + sin(_pulse_time * 0.75) * 3.0

	_update_visuals(pulse)

func _update_visuals(pulse: float) -> void:
	var c := Color(0.25, 0.90, 1.0, 1.0)
	var label_txt := "CITADEL CORE: PHASE I"
	match phase:
		Phase.PHASE_1:
			c = Color(0.25, 0.90, 1.0, 0.85 + 0.15 * pulse)
			label_txt = "CORE · PHASE I"
		Phase.PHASE_2:
			c = Color(1.0, 0.65, 0.16, 0.85 + 0.15 * pulse)
			label_txt = "CORE · PHASE II"
		Phase.PHASE_3:
			c = Color(1.0, 0.22, 0.28, 0.88 + 0.12 * pulse)
			label_txt = "CORE · FINAL PROTOCOL"
		Phase.SHUTDOWN:
			c = Color(0.22, 0.95, 0.52, 0.55)
			label_txt = "CORE OFFLINE"

	if core_crystal:
		core_crystal.color = c
	if halo_glow:
		var s := 1.0 + 0.25 * pulse if phase != Phase.SHUTDOWN else 0.7
		halo_glow.scale = Vector2(s, s)
		halo_glow.modulate = Color(c.r, c.g, c.b, 0.35 + 0.35 * pulse if phase != Phase.SHUTDOWN else 0.18)
	if core_sprite:
		core_sprite.modulate = Color(0.85, 0.92, 0.95, 1.0) if phase == Phase.SHUTDOWN else Color(1.0 + 0.12 * c.r, 1.0 + 0.10 * c.g, 1.0 + 0.12 * c.b, 1.0)
	if status_label:
		status_label.text = label_txt
		status_label.modulate = c

func force_phase_2() -> void:
	if phase >= Phase.PHASE_3 or phase == Phase.SHUTDOWN:
		return
	_phase2_forced = true
	if phase < Phase.PHASE_2:
		set_phase(Phase.PHASE_2)

func apply_kill_count(kills: int) -> void:
	if kills >= 10:
		set_phase(Phase.SHUTDOWN)
	elif kills >= 9:
		set_phase(Phase.PHASE_3)
	elif kills >= 8 or _phase2_forced:
		set_phase(Phase.PHASE_2)
	else:
		set_phase(Phase.PHASE_1)

func reset() -> void:
	_phase2_forced = false
	_pulse_time = 0.0
	set_phase(Phase.PHASE_1, true)

func set_phase(new_phase: Phase, silent: bool = false) -> void:
	var changed := (new_phase != phase)
	phase = new_phase
	_apply_citadel_hazards()
	_update_visuals(0.5)
	if changed or silent:
		if changed and not silent:
			if AudioManager and phase != Phase.PHASE_1:
				AudioManager.play_sfx("warning")
			phase_changed.emit(int(phase))
		if phase == Phase.SHUTDOWN and changed:
			shutdown_completed.emit()

func _apply_citadel_hazards() -> void:
	var m_west := get_node_or_null(mortar_west_path)
	var m_east := get_node_or_null(mortar_east_path)
	var cannon := get_node_or_null(cannon_citadel_path)
	var laser := get_node_or_null(laser_east_path)
	var cryo := get_node_or_null(cryo_core_path)
	var commander := get_node_or_null(commander_path)

	match phase:
		Phase.PHASE_1:
			_set_hazard_active(m_west, true, 3.4)
			_set_hazard_active(m_east, false, 3.4)
			_set_hazard_active(cannon, false, 3.3)
			_set_hazard_active(laser, false, 3.0)
			_set_hazard_active(cryo, true, -1.0)
			if commander and "shoot_interval" in commander:
				commander.shoot_interval = 1.80
		Phase.PHASE_2:
			_set_hazard_active(m_west, true, 3.3)
			_set_hazard_active(m_east, true, 3.3)
			_set_hazard_active(cannon, true, 3.2)
			_set_hazard_active(laser, true, 3.0)
			_set_hazard_active(cryo, true, -1.0)
			if commander and "shoot_interval" in commander:
				commander.shoot_interval = 1.65
		Phase.PHASE_3:
			_set_hazard_active(m_west, true, 3.0)
			_set_hazard_active(m_east, true, 3.0)
			_set_hazard_active(cannon, true, 3.0)
			_set_hazard_active(laser, true, 2.9)
			_set_hazard_active(cryo, true, -1.0)
			if commander and "shoot_interval" in commander:
				commander.shoot_interval = 1.35
		Phase.SHUTDOWN:
			_set_hazard_active(m_west, false, 3.4)
			_set_hazard_active(m_east, false, 3.4)
			_set_hazard_active(cannon, false, 3.3)
			_set_hazard_active(laser, false, 3.0)
			_set_hazard_active(cryo, false, -1.0)

func _set_hazard_active(node: Node, enabled: bool, cycle_dur: float) -> void:
	if not node or not is_instance_valid(node):
		return
	if cycle_dur > 0.0 and "cycle_duration" in node:
		node.set("cycle_duration", cycle_dur)
	if "active" in node:
		var was_active := bool(node.get("active"))
		node.set("active", enabled)
		if not enabled and node.has_method("reset"):
			node.call("reset")
		elif enabled and not was_active and node.has_method("reset"):
			node.call("reset")
