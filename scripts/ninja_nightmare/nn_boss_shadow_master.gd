class_name NinjaBossShadowMaster
extends NinjaEnemyBase

## World 3 Final Boss — SHADOW MASTER (Stage 15).
## Bespoke 3-phase Imperial Grandmaster opponent (`max_health = 12`, 4 HP per phase):
##   Phase 1 — THE MASTER (12..9 HP): Disciplined pursuit, katana cleave, forward lunge, spread stars.
##   Phase 2 — SHADOW TECHNIQUE (8..5 HP): Deceptive Shadow Clones, shadow-step flanks, 2-step combos.
##   Phase 3 — UNLEASHED SHADOW MASTER (4..1 HP): Fast multi-pattern pressure + clone crossfire + tight windows.
## Combat & fairness rules:
## - Vulnerable strictly during deliberate RECOVER openings (is_vulnerable_now() == true), NOT permanently.
## - Blindly spamming Shurikens into Guard/Parry consumes ammo cleanly (return 0, 0 drops, 0 damage).
## - Protected (return -1, 0 damage) and strictly harmless during INTRO & PHASE_TRANSITION animations.
## - SwordHitbox enabled ONLY during active slash/lunge swing frames matching blade art.
## - Hitting a vulnerable real Shadow Master deals 1 HP damage & emits 1 drop request (if still alive).

signal boss_health_changed(current_hp: int, max_hp: int)
signal boss_phase_changed(new_phase: int)
signal boss_hit_drop_requested(origin: Vector2, prefer_dir: float)
signal boss_defeated
signal clone_summoned(clones: Array)
signal attack_parried(enemy: NinjaBossShadowMaster)

const SHADOW_CLONE_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_shadow_clone.tscn")
const PLATFORM_GRAVITY: float = 1120.0
const MIN_FIGHT_DIST: float = 136.0
const IDEAL_FIGHT_DIST: float = 228.0
const MAX_FIGHT_DIST: float = 345.0
const OPEN_GROUND_CENTERS: Array[float] = [140.0, 290.0, 440.0, 560.0, 680.0, 830.0, 980.0]

enum BossState {
	INTRO = 0,
	PURSUE = 1,
	PLATFORM_JUMP = 2,
	PLATFORM_DROP = 3,
	PREPARE = 4,
	SWORD_SLASH = 5,
	SHADOW_LUNGE = 6,
	RANGED_VOLLEY = 7,
	CLONE_SUMMON = 8,
	SHADOW_STEP = 9,
	RECOVER = 10,
	HURT = 11,
	PHASE_TRANSITION = 12,
	DEFEATED = 13,
}

@export var arena_floor_y: float = 412.0
@export var arena_left_x: float = 44.0
@export var arena_right_x: float = 1076.0
@export var boss_half_height: float = 26.0

var current_state: BossState = BossState.INTRO
var current_phase: int = 1
var stations: Dictionary = {}
var current_station_id: String = "Ground"
var target_station_id: String = ""
var visited_stations: Array[String] = []

var _state_timer: float = 0.78
var _action_elapsed: float = 0.0
var _pending_action: BossState = BossState.SHADOW_LUNGE
var _queued_followup: int = -1
var _pattern_step: int = 0
var _volley_shots_left: int = 0
var _volley_index: int = 0
var _volley_timer: float = 0.0
var _hurt_invuln_timer: float = 0.0
var _lunge_dir: int = -1
var _anim_timer: float = 0.0
var _defeat_emitted: bool = false
var _last_phase_seen: int = 1
var _pending_phase_transition: int = -1
var _camp_timer: float = 0.0
var _last_player_x: float = 164.0
var _last_player_station: String = "Ground"
var _last_attack_type: int = -1
var _nav_target_x: float = 890.0
var _jump_elapsed: float = 0.0
var _jump_flight_time: float = 0.54
var _jump_vx: float = 0.0
var _jump_target_pos: Vector2 = Vector2.ZERO
var _jump_target_surface_y: float = 412.0
var _drop_origin_surface_y: float = 412.0
var _drop_elapsed: float = 0.0
var _shadow_step_purpose: int = 0  # 0=reposition->prepare, 1=clone_summon
var _forced_next_action: int = -1
var _windup_ring: Line2D = null

var _tex_idle: Texture2D
var _tex_prepare: Texture2D
var _tex_lunge: Texture2D
var _tex_slash: Texture2D
var _tex_throw: Texture2D
var _tex_clone_cast: Texture2D
var _tex_recover: Texture2D
var _tex_hurt: Texture2D
var _tex_phase: Texture2D
var _tex_defeat: Texture2D

@onready var aura_ring: Polygon2D = get_node_or_null("AuraRing")
@onready var sword_hitbox: Area2D = get_node_or_null("SwordHitbox")
@onready var sword_col: CollisionShape2D = get_node_or_null("SwordHitbox/CollisionShape2D")


func _ready() -> void:
	max_health = 12
	gravity = PLATFORM_GRAVITY
	jump_enabled = false
	throw_enabled = false
	allow_airborne_throw = false
	collision_mask = 2
	motion_mode = CharacterBody2D.MOTION_MODE_GROUNDED
	floor_snap_length = 8.0
	facing_direction = -1
	super._ready()
	_base_body_mask = 2
	current_health = 12
	current_phase = 1
	_last_phase_seen = 1
	_pending_phase_transition = -1
	_defeat_emitted = false
	_queued_followup = -1

	_tex_idle = load("res://assets/sprites/nn_boss_shadow_idle.png")
	_tex_prepare = load("res://assets/sprites/nn_boss_shadow_prepare.png")
	_tex_lunge = load("res://assets/sprites/nn_boss_shadow_lunge.png")
	_tex_slash = load("res://assets/sprites/nn_boss_shadow_slash.png")
	_tex_throw = load("res://assets/sprites/nn_boss_shadow_throw.png")
	_tex_clone_cast = load("res://assets/sprites/nn_boss_shadow_clone_cast.png")
	_tex_recover = load("res://assets/sprites/nn_boss_shadow_recover.png")
	_tex_hurt = load("res://assets/sprites/nn_boss_shadow_hurt.png")
	_tex_phase = load("res://assets/sprites/nn_boss_shadow_phase.png")
	_tex_defeat = load("res://assets/sprites/nn_boss_shadow_defeat.png")

	_build_platform_stations()
	current_station_id = _detect_station_for_point(global_position)
	visited_stations = [current_station_id]
	_ensure_windup_ring()
	_set_sword_active(false)
	_enter_intro_state()
	call_deferred("_emit_boss_health")


func _emit_boss_health() -> void:
	boss_health_changed.emit(current_health, max_health)


func _ground_y() -> float:
	return arena_floor_y - boss_half_height


func get_hits_taken() -> int:
	return max_health - current_health


func get_phase() -> int:
	if current_health >= 9:
		return 1
	if current_health >= 5:
		return 2
	return 3


func get_phase_name() -> String:
	match get_phase():
		1: return "THE MASTER"
		2: return "SHADOW TECHNIQUE"
		_: return "UNLEASHED SHADOW MASTER"


func get_boss_state() -> int:
	return int(current_state)


func get_state_name() -> String:
	match current_state:
		BossState.INTRO: return "INTRO"
		BossState.PURSUE: return "PURSUE"
		BossState.PLATFORM_JUMP: return "PLATFORM_JUMP"
		BossState.PLATFORM_DROP: return "PLATFORM_DROP"
		BossState.PREPARE: return "PREPARE"
		BossState.SWORD_SLASH: return "SWORD_SLASH"
		BossState.SHADOW_LUNGE: return "SHADOW_LUNGE"
		BossState.RANGED_VOLLEY: return "RANGED_VOLLEY"
		BossState.CLONE_SUMMON: return "CLONE_SUMMON"
		BossState.SHADOW_STEP: return "SHADOW_STEP"
		BossState.RECOVER: return "RECOVER"
		BossState.HURT: return "HURT"
		BossState.PHASE_TRANSITION: return "PHASE_TRANSITION"
		BossState.DEFEATED: return "DEFEATED"
	return "UNKNOWN"


func is_real_boss() -> bool:
	return true


func is_vulnerable_now() -> bool:
	## Vulnerable strictly during deliberate RECOVER retaliation windows (not permanently).
	return (not is_dead) and (current_state == BossState.RECOVER) and (_hurt_invuln_timer <= 0.0)


func is_in_protected_transition() -> bool:
	return current_state == BossState.INTRO or current_state == BossState.PHASE_TRANSITION or current_state == BossState.SHADOW_STEP or current_state == BossState.DEFEATED


func get_active_clones_count() -> int:
	var tree := get_tree()
	return tree.get_nodes_in_group("nn_shadow_clones").size() if tree else 0


func get_phase_windup_time() -> float:
	match get_phase():
		1: return 0.54
		2: return 0.45
		_: return 0.38


func get_phase_recover_time() -> float:
	match get_phase():
		1: return 0.90
		2: return 0.76
		_: return 0.64


func get_pursue_speed() -> float:
	match get_phase():
		1: return 172.0
		2: return 208.0
		_: return 242.0


func get_lunge_speed() -> float:
	match get_phase():
		1: return 365.0
		2: return 405.0
		_: return 440.0


func get_projectile_speed() -> float:
	match get_phase():
		1: return 258.0
		2: return 282.0
		_: return 304.0


func _build_platform_stations() -> void:
	stations = {
		"Ground": {
			"surface_y": arena_floor_y,
			"center_y": arena_floor_y - boss_half_height,
			"min_x": arena_left_x + 4.0,
			"max_x": arena_right_x - 4.0,
			"center_x": 560.0,
			"connections": ["LowLeft", "LowRight"],
		},
		"LowLeft": {
			"surface_y": 328.0,
			"center_y": 328.0 - boss_half_height,
			"min_x": 134.0,
			"max_x": 286.0,
			"center_x": 210.0,
			"connections": ["Ground", "MidLeft"],
		},
		"LowRight": {
			"surface_y": 328.0,
			"center_y": 328.0 - boss_half_height,
			"min_x": 834.0,
			"max_x": 986.0,
			"center_x": 910.0,
			"connections": ["Ground", "MidRight"],
		},
		"MidLeft": {
			"surface_y": 248.0,
			"center_y": 248.0 - boss_half_height,
			"min_x": 324.0,
			"max_x": 466.0,
			"center_x": 395.0,
			"connections": ["LowLeft", "HighCenter", "MidRight", "Ground"],
		},
		"MidRight": {
			"surface_y": 248.0,
			"center_y": 248.0 - boss_half_height,
			"min_x": 654.0,
			"max_x": 796.0,
			"center_x": 725.0,
			"connections": ["LowRight", "HighCenter", "MidLeft", "Ground"],
		},
		"HighCenter": {
			"surface_y": 172.0,
			"center_y": 172.0 - boss_half_height,
			"min_x": 479.0,
			"max_x": 641.0,
			"center_x": 560.0,
			"connections": ["MidLeft", "MidRight"],
		},
	}

	var tree := get_tree()
	if not tree:
		return
	for node in tree.get_nodes_in_group("nn_jumpable_platforms"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var col := node.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if not col or not (col.shape is RectangleShape2D):
			continue
		var sz := (col.shape as RectangleShape2D).size
		var cx := (node as Node2D).global_position.x + col.position.x
		var top_y := (node as Node2D).global_position.y + col.position.y - sz.y * 0.5
		var key := ""
		if "LowLeft" in node.name: key = "LowLeft"
		elif "LowRight" in node.name: key = "LowRight"
		elif "MidLeft" in node.name: key = "MidLeft"
		elif "MidRight" in node.name: key = "MidRight"
		elif "HighCenter" in node.name: key = "HighCenter"
		if key != "" and stations.has(key):
			stations[key]["surface_y"] = top_y
			stations[key]["center_y"] = top_y - boss_half_height
			stations[key]["min_x"] = cx - sz.x * 0.5 + 14.0
			stations[key]["max_x"] = cx + sz.x * 0.5 - 14.0
			stations[key]["center_x"] = cx


func _detect_station_for_point(pt: Vector2) -> String:
	var best_key := "Ground"
	var best_score := INF
	for key in ["HighCenter", "MidLeft", "MidRight", "LowLeft", "LowRight"]:
		var st: Dictionary = stations[key]
		var min_x: float = float(st["min_x"]) - 20.0
		var max_x: float = float(st["max_x"]) + 20.0
		var surf_y: float = float(st["surface_y"])
		if pt.x >= min_x and pt.x <= max_x and pt.y <= surf_y + 8.0:
			var dy := absf((surf_y - 20.0) - pt.y)
			if dy < 38.0 and dy < best_score:
				best_score = dy
				best_key = key
	return best_key


func _update_facing() -> void:
	super._update_facing()
	if sword_hitbox:
		var fx := float(facing_direction if facing_direction != 0 else 1)
		sword_hitbox.position = Vector2(26.0 * fx, 0.0)


func _set_sword_active(active: bool) -> void:
	var allow := active and (not is_dead)
	if sword_hitbox:
		sword_hitbox.collision_layer = 4 if allow else 0
		if allow:
			sword_hitbox.add_to_group("hazard")
		elif sword_hitbox.is_in_group("hazard"):
			sword_hitbox.remove_from_group("hazard")
		sword_hitbox.set_deferred("monitoring", allow)
		sword_hitbox.set_deferred("monitorable", allow)
	if sword_col:
		sword_col.set_deferred("disabled", not allow)


func _set_collisions_active(active: bool) -> void:
	var allow := active and (not is_dead)
	if allow:
		collision_layer = _base_body_layer
		collision_mask = 2
	else:
		collision_layer = 0
		collision_mask = 2 if current_state == BossState.PHASE_TRANSITION else 0
		_set_sword_active(false)
	if collision_shape:
		collision_shape.set_deferred("disabled", is_dead)
	if hurtbox:
		hurtbox.collision_layer = _base_hurt_layer if allow else 0
		hurtbox.collision_mask = _base_hurt_mask if allow else 0
		hurtbox.set_deferred("monitoring", allow)
		hurtbox.set_deferred("monitorable", allow)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", not allow)


func _ensure_windup_ring() -> void:
	if _windup_ring:
		return
	_windup_ring = Line2D.new()
	_windup_ring.name = "WindupRing"
	_windup_ring.z_index = -1
	_windup_ring.closed = true
	_windup_ring.width = 2.6
	_windup_ring.visible = false
	_windup_ring.points = PackedVector2Array([
		Vector2(-24, 0), Vector2(-17, -17), Vector2(0, -24), Vector2(17, -17),
		Vector2(24, 0), Vector2(17, 17), Vector2(0, 24), Vector2(-17, 17),
	])
	add_child(_windup_ring)


func _show_windup_ring(col: Color) -> void:
	_ensure_windup_ring()
	_windup_ring.default_color = col
	_windup_ring.scale = Vector2(0.76, 0.76)
	_windup_ring.visible = true


func _hide_windup_ring() -> void:
	if _windup_ring:
		_windup_ring.visible = false


func _spawn_ring_burst(world_pos: Vector2, col: Color, end_scale: float = 2.4, dur: float = 0.24) -> void:
	var host := get_parent()
	if not host or not is_inside_tree() or not host.is_node_ready():
		return
	var ring := Line2D.new()
	ring.z_index = 5
	ring.closed = true
	ring.width = 2.6
	ring.global_position = world_pos
	ring.default_color = col
	ring.points = PackedVector2Array([
		Vector2(-15, 0), Vector2(-10, -10), Vector2(0, -15), Vector2(10, -10),
		Vector2(15, 0), Vector2(10, 10), Vector2(0, 15), Vector2(-10, 10),
	])
	host.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2(end_scale, end_scale), dur)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, dur)
	tw.tween_callback(ring.queue_free)


func _spawn_callout(txt: String, col: Color) -> void:
	var host := get_parent()
	if not host or not is_inside_tree():
		return
	if not host.is_node_ready():
		call_deferred("_spawn_callout", txt, col)
		return
	var lbl := Label.new()
	lbl.z_index = 7
	lbl.text = txt
	lbl.global_position = global_position + Vector2(-46.0, -56.0)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", col)
	host.add_child(lbl)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y - 24.0, 0.72)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.72)
	tw.tween_callback(lbl.queue_free)


func clear_clones_and_projectiles() -> void:
	var tree := get_tree()
	if not tree:
		return
	for c in tree.get_nodes_in_group("nn_shadow_clones"):
		if is_instance_valid(c):
			c.queue_free()
	for p in tree.get_nodes_in_group("nn_enemy_projectiles"):
		if is_instance_valid(p):
			p.queue_free()


func try_receive_shuriken_hit(_damage: int = 1, _hit_part: Node = null) -> int:
	## Return codes:
	##   1  = vulnerable real hit -> deals 1 HP damage + drops 1 Shuriken pickup
	##   0  = deflected by katana guard/parry -> consumes ammo, 0 damage, 0 drops
	##  -1  = invulnerable protected state (INTRO, PHASE_TRANSITION, SHADOW_STEP, DEFEATED)
	if is_dead or is_in_protected_transition():
		return -1
	if _hurt_invuln_timer > 0.0:
		return 0
	if not is_vulnerable_now():
		# Parry! Consumes player's carelessly spammed Shuriken with 0 damage & 0 free drops.
		if AudioManager:
			AudioManager.play_sfx("dry_fire")
		_spawn_ring_burst(global_position + Vector2(18.0 * float(facing_direction), -4.0), Color(1.0, 0.84, 0.36, 0.90), 1.5, 0.16)
		_spawn_callout("PARRY!", Color(1.0, 0.82, 0.34, 1.0))
		attack_parried.emit(self)
		return 0
	take_hit(1)
	return 1


func take_hit(_damage: int = 1) -> void:
	if is_dead or is_in_protected_transition() or _hurt_invuln_timer > 0.0:
		return
	if not is_vulnerable_now():
		return

	current_health = maxi(0, current_health - 1)
	_hurt_invuln_timer = 0.28
	_set_sword_active(false)
	boss_health_changed.emit(current_health, max_health)

	if current_health <= 0:
		_trigger_defeat()
		return

	if AudioManager:
		AudioManager.play_sfx("enemy_hit")

	var player := _get_active_player()
	var drop_dir := 1.0
	if player and is_instance_valid(player):
		drop_dir = 1.0 if global_position.x >= player.global_position.x else -1.0
	elif global_position.x > (arena_left_x + arena_right_x) * 0.5:
		drop_dir = -1.0
	boss_hit_drop_requested.emit(global_position + Vector2(drop_dir * 12.0, -8.0), drop_dir)

	velocity = Vector2.ZERO
	_queued_followup = -1
	_hide_windup_ring()
	_spawn_ring_burst(global_position, Color(1.0, 0.94, 0.82, 0.92), 2.6, 0.26)

	var new_phase := get_phase()
	if new_phase != _last_phase_seen:
		_last_phase_seen = new_phase
		current_phase = new_phase
		_enter_phase_transition(new_phase)
		return

	current_state = BossState.HURT
	_state_timer = 0.26
	if sprite:
		if _tex_hurt:
			sprite.texture = _tex_hurt
		sprite.modulate = Color(1.0, 0.82, 0.88, 1.0)
		sprite.scale = Vector2(1.22, 0.80)
		var stw := create_tween()
		stw.tween_property(sprite, "scale", Vector2.ONE, 0.16)


func _enter_phase_transition(new_phase: int) -> void:
	## Protected dramatic transition between phases: invulnerable, zero sword/contact hazard, clears clones.
	current_state = BossState.PHASE_TRANSITION
	_pending_phase_transition = new_phase
	_state_timer = 1.05
	velocity = Vector2.ZERO
	_queued_followup = -1
	clear_clones_and_projectiles()
	_set_collisions_active(false)
	_hide_windup_ring()
	if sprite:
		sprite.visible = true
		sprite.scale = Vector2.ONE
		sprite.modulate = Color(1.0, 0.42, 0.52, 1.0)
		if _tex_phase:
			sprite.texture = _tex_phase
	_spawn_ring_burst(global_position, Color(1.0, 0.18, 0.36, 0.96), 3.4, 0.42)
	_spawn_callout("PHASE %s: %s!" % ["II" if new_phase == 2 else "III", get_phase_name()], Color(1.0, 0.36, 0.46, 1.0))
	if AudioManager:
		AudioManager.play_sfx("nn_shadow_burst")
	boss_phase_changed.emit(new_phase)


func _trigger_defeat() -> void:
	if _defeat_emitted:
		return
	_defeat_emitted = true
	is_dead = true
	current_state = BossState.DEFEATED
	velocity = Vector2.ZERO
	clear_clones_and_projectiles()
	_set_collisions_active(false)
	set_physics_process(false)
	global_position.y = minf(global_position.y, _ground_y())

	_hide_windup_ring()
	_spawn_ring_burst(global_position, Color(1.0, 0.28, 0.42, 0.95), 3.8, 0.42)
	_spawn_ring_burst(global_position, Color(1.0, 0.88, 0.42, 0.86), 2.8, 0.48)
	if aura_ring:
		aura_ring.visible = false
	if sprite:
		sprite.visible = true
		if _tex_defeat:
			sprite.texture = _tex_defeat
		sprite.modulate = Color(1.0, 0.88, 0.90, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(1.0, 0.24, 0.38, 1.0), 0.18)
		tw.tween_property(self, "global_position:y", _ground_y(), 0.22)
		tw.tween_property(sprite, "scale", Vector2(1.18, 0.72), 0.36)
		tw.parallel().tween_property(sprite, "modulate:a", 0.0, 0.50)
		tw.tween_callback(func() -> void:
			visible = false
			eliminated.emit(self)
			boss_defeated.emit()
		)
	else:
		visible = false
		eliminated.emit(self)
		boss_defeated.emit()

	if AudioManager:
		AudioManager.play_sfx("enemy_kill")


func _on_alive_respawn_reset() -> void:
	var player := _get_active_player()
	var px := player.global_position.x if (player and is_instance_valid(player)) else 164.0
	var safe_x := 890.0 if px < (arena_left_x + arena_right_x) * 0.5 else 210.0
	global_position = Vector2(safe_x, _ground_y())
	velocity = Vector2.ZERO
	_hurt_invuln_timer = 0.0
	_queued_followup = -1
	_camp_timer = 0.0
	clear_clones_and_projectiles()
	_hide_windup_ring()
	current_station_id = "Ground"
	_set_sword_active(false)
	_set_collisions_active(true)
	if sprite:
		sprite.visible = true
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
	_enter_pursue_state(0.62)


func _on_full_run_reset() -> void:
	is_dead = false
	_defeat_emitted = false
	current_health = max_health
	current_phase = 1
	_last_phase_seen = 1
	_pending_phase_transition = -1
	_pattern_step = 0
	_queued_followup = -1
	_hurt_invuln_timer = 0.0
	_volley_shots_left = 0
	_volley_index = 0
	_camp_timer = 0.0
	_last_attack_type = -1
	_forced_next_action = -1
	clear_clones_and_projectiles()
	global_position = Vector2(_spawn_pos.x, _ground_y())
	velocity = Vector2.ZERO
	current_station_id = _detect_station_for_point(global_position)
	visited_stations = [current_station_id]
	_hide_windup_ring()
	_set_sword_active(false)
	visible = true
	_set_collisions_active(true)
	set_physics_process(true)
	if sprite:
		sprite.visible = true
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
	_enter_intro_state()
	boss_health_changed.emit(current_health, max_health)
	boss_phase_changed.emit(1)


func _enter_intro_state() -> void:
	current_state = BossState.INTRO
	_state_timer = 0.85
	_set_collisions_active(false)
	_hide_windup_ring()
	if sprite:
		sprite.visible = true
		sprite.modulate = Color.WHITE
		if _tex_idle:
			sprite.texture = _tex_idle
	_spawn_callout("SHADOW MASTER", Color(1.0, 0.34, 0.44, 1.0))


func _enter_pursue_state(dur: float = 0.68) -> void:
	current_state = BossState.PURSUE
	_state_timer = dur
	_set_sword_active(false)
	_set_collisions_active(true)
	_hide_windup_ring()
	if sprite:
		sprite.visible = true
		sprite.modulate = Color.WHITE
		if _tex_idle:
			sprite.texture = _tex_idle


func _enter_recover_state(dur: float = -1.0) -> void:
	current_state = BossState.RECOVER
	_state_timer = dur if dur > 0.0 else get_phase_recover_time()
	velocity.x = 0.0
	_set_sword_active(false)
	_set_collisions_active(true)
	_hide_windup_ring()
	if aura_ring:
		aura_ring.visible = true
		aura_ring.color = Color(1.0, 0.86, 0.24, 0.28)
		aura_ring.scale = Vector2(0.95, 0.95)
	if sprite:
		sprite.visible = true
		sprite.modulate = Color(1.0, 0.96, 0.82, 1.0)
		if _tex_recover:
			sprite.texture = _tex_recover


func _face_player(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		return
	var desired := 1 if (player.global_position.x - global_position.x) >= 0.0 else -1
	if desired != facing_direction:
		facing_direction = desired
		_update_facing()


func _has_lunge_room_toward(player: Node2D) -> bool:
	if not stations.has(current_station_id) or not player or not is_instance_valid(player):
		return false
	var st: Dictionary = stations[current_station_id]
	var dir := 1.0 if player.global_position.x >= global_position.x else -1.0
	var room := (float(st["max_x"]) - global_position.x) if dir > 0.0 else (global_position.x - float(st["min_x"]))
	return room >= 120.0


func _select_next_station_toward(dest_station: String) -> String:
	if current_station_id == dest_station:
		return dest_station
	var cur_st: Dictionary = stations.get(current_station_id, stations["Ground"])
	var dst_st: Dictionary = stations.get(dest_station, stations["Ground"])
	var conns: Array = cur_st["connections"]
	if conns.has(dest_station):
		return dest_station
	var target_pt := Vector2(float(dst_st["center_x"]), float(dst_st["center_y"]))
	var best := str(conns[0])
	var best_d := INF
	for cid_var in conns:
		var cid := str(cid_var)
		var cst: Dictionary = stations[cid]
		var d := Vector2(float(cst["center_x"]), float(cst["center_y"])).distance_to(target_pt)
		if d < best_d:
			best_d = d
			best = cid
	return best


func start_jump_to_station(dest_id: String, player: Node2D = null) -> void:
	if not stations.has(dest_id) or dest_id == current_station_id:
		return
	target_station_id = dest_id
	var dest: Dictionary = stations[dest_id]
	var px := player.global_position.x if (player and is_instance_valid(player)) else float(dest["center_x"])
	var tx := clampf(px, float(dest["min_x"]), float(dest["max_x"]))
	_jump_target_pos = Vector2(tx, float(dest["center_y"]))
	_jump_target_surface_y = float(dest["surface_y"])
	_jump_elapsed = 0.0
	_set_sword_active(false)

	if _jump_target_pos.y > global_position.y + 12.0:
		current_state = BossState.PLATFORM_DROP
		_drop_origin_surface_y = float(stations[current_station_id]["surface_y"])
		_drop_elapsed = 0.0
		collision_mask = 0
		velocity = Vector2(clampf((_jump_target_pos.x - global_position.x) * 1.4, -220.0, 220.0), 90.0)
	else:
		var apex_above := 42.0
		var highest_y := minf(global_position.y, _jump_target_pos.y) - apex_above
		var rise := maxf(24.0, global_position.y - highest_y)
		var fall := maxf(16.0, _jump_target_pos.y - highest_y)
		var t_up := sqrt(2.0 * rise / PLATFORM_GRAVITY)
		var t_dn := sqrt(2.0 * fall / PLATFORM_GRAVITY)
		_jump_flight_time = maxf(0.32, t_up + t_dn)
		_jump_vx = (_jump_target_pos.x - global_position.x) / _jump_flight_time
		velocity = Vector2(_jump_vx, -PLATFORM_GRAVITY * t_up)
		facing_direction = 1 if _jump_vx >= 0.0 else -1
		_update_facing()
		collision_mask = 2
		current_state = BossState.PLATFORM_JUMP
		if sprite and _tex_lunge:
			sprite.texture = _tex_lunge


func _schedule_next_attack(player: Node2D) -> void:
	var ph := get_phase()
	var pdist := absf(player.global_position.x - global_position.x) if (player and is_instance_valid(player)) else IDEAL_FIGHT_DIST
	var dy := absf(player.global_position.y - global_position.y) if (player and is_instance_valid(player)) else 0.0
	var same_tier := dy <= 56.0
	var lunge_room := _has_lunge_room_toward(player)
	var chosen: BossState = BossState.RANGED_VOLLEY
	_queued_followup = -1

	if _forced_next_action >= 0:
		chosen = _forced_next_action as BossState
		_forced_next_action = -1
	else:
		var pool: Array[BossState] = []
		if pdist < MIN_FIGHT_DIST and same_tier:
			pool = [BossState.SWORD_SLASH, BossState.SHADOW_STEP]
			if ph >= 2:
				pool.append(BossState.CLONE_SUMMON)
		elif pdist > MAX_FIGHT_DIST or _camp_timer >= (1.6 if ph == 1 else 1.25):
			_camp_timer = 0.0
			pool = [BossState.SHADOW_STEP, BossState.RANGED_VOLLEY]
			if ph >= 2:
				pool.append(BossState.CLONE_SUMMON)
		else:
			if ph == 1:
				pool = [BossState.SHADOW_LUNGE, BossState.RANGED_VOLLEY, BossState.SHADOW_STEP]
				if pdist < 170.0 and same_tier:
					pool.append(BossState.SWORD_SLASH)
			elif ph == 2:
				pool = [BossState.CLONE_SUMMON, BossState.SHADOW_LUNGE, BossState.RANGED_VOLLEY, BossState.SHADOW_STEP]
				if pdist < 175.0 and same_tier:
					pool.append(BossState.SWORD_SLASH)
			else:
				pool = [BossState.CLONE_SUMMON, BossState.SHADOW_LUNGE, BossState.RANGED_VOLLEY, BossState.SHADOW_STEP, BossState.CLONE_SUMMON]
				if pdist < 185.0 and same_tier:
					pool.append(BossState.SWORD_SLASH)
		chosen = pool[_pattern_step % pool.size()]
		if pool.size() > 1 and int(chosen) == _last_attack_type:
			chosen = pool[(_pattern_step + 1) % pool.size()]
		_pattern_step += 1

	if (chosen == BossState.SHADOW_LUNGE or chosen == BossState.SWORD_SLASH) and (not same_tier or (chosen == BossState.SHADOW_LUNGE and not lunge_room)):
		chosen = BossState.SHADOW_STEP if ph >= 2 else BossState.RANGED_VOLLEY

	# Chained combinations in Phase 2 and Phase 3 (always punctuated by clear windup + RECOVER)
	if ph == 2:
		if chosen == BossState.SHADOW_STEP:
			_queued_followup = int(BossState.SHADOW_LUNGE)
		elif chosen == BossState.CLONE_SUMMON:
			_queued_followup = int(BossState.RANGED_VOLLEY)
	elif ph == 3:
		if chosen == BossState.SHADOW_STEP:
			_queued_followup = int(BossState.SHADOW_LUNGE)
		elif chosen == BossState.CLONE_SUMMON:
			_queued_followup = int(BossState.SHADOW_LUNGE if (_pattern_step % 2 == 0) else BossState.RANGED_VOLLEY)
		elif chosen == BossState.RANGED_VOLLEY:
			_queued_followup = int(BossState.SHADOW_STEP)

	_last_attack_type = int(chosen)
	_begin_prepare(chosen, get_phase_windup_time())


func _begin_prepare(action: BossState, dur: float) -> void:
	_pending_action = action
	current_state = BossState.PREPARE
	_state_timer = maxf(0.28, dur)
	velocity.x = 0.0
	_set_sword_active(false)
	_set_collisions_active(true)
	_face_player(_get_active_player())

	var ring_col := Color(1.0, 0.24, 0.36, 0.92)
	if action == BossState.CLONE_SUMMON:
		ring_col = Color(0.86, 0.32, 0.96, 0.94)
	elif action == BossState.RANGED_VOLLEY:
		ring_col = Color(1.0, 0.48, 0.22, 0.92)
	elif action == BossState.SHADOW_STEP:
		ring_col = Color(0.72, 0.24, 0.56, 0.90)
	_show_windup_ring(ring_col)
	if sprite:
		var t_use := _tex_clone_cast if action == BossState.CLONE_SUMMON else _tex_prepare
		if t_use:
			sprite.texture = t_use
		sprite.modulate = Color.WHITE


func _execute_prepared_action(player: Node2D) -> void:
	_hide_windup_ring()
	_action_elapsed = 0.0
	_face_player(player)
	var ph := get_phase()

	match _pending_action:
		BossState.SWORD_SLASH:
			current_state = BossState.SWORD_SLASH
			_state_timer = 0.22
			velocity.x = float(facing_direction) * 95.0
			if sprite and _tex_slash:
				sprite.texture = _tex_slash
			if AudioManager:
				AudioManager.play_sfx("nn_shuriken")

		BossState.SHADOW_LUNGE:
			current_state = BossState.SHADOW_LUNGE
			_lunge_dir = facing_direction if facing_direction != 0 else -1
			_state_timer = 0.30 if ph == 1 else (0.27 if ph == 2 else 0.25)
			velocity.x = float(_lunge_dir) * get_lunge_speed()
			if sprite and _tex_lunge:
				sprite.texture = _tex_lunge
			if AudioManager:
				AudioManager.play_sfx("nn_shadow_burst")

		BossState.RANGED_VOLLEY:
			current_state = BossState.RANGED_VOLLEY
			_volley_index = 0
			_volley_timer = 0.0
			_volley_shots_left = 2 if ph == 1 else (3 if ph == 2 else 4)
			_state_timer = 0.34 if ph == 1 else (0.42 if ph == 2 else 0.48)
			velocity.x = 0.0
			if sprite and _tex_throw:
				sprite.texture = _tex_throw

		BossState.SHADOW_STEP:
			current_state = BossState.SHADOW_STEP
			_shadow_step_purpose = 0
			_state_timer = 0.24
			velocity = Vector2.ZERO
			_set_collisions_active(false)
			if sprite:
				sprite.visible = false
			_spawn_ring_burst(global_position, Color(0.84, 0.22, 0.44, 0.88), 2.2, 0.22)

		BossState.CLONE_SUMMON:
			current_state = BossState.SHADOW_STEP
			_shadow_step_purpose = 1
			_state_timer = 0.22
			velocity = Vector2.ZERO
			_set_collisions_active(false)
			if sprite:
				sprite.visible = false
			_spawn_ring_burst(global_position, Color(0.88, 0.30, 0.94, 0.92), 2.5, 0.24)


func _complete_shadow_step(player: Node2D) -> void:
	var px := player.global_position.x if (player and is_instance_valid(player)) else 560.0
	var py := player.global_position.y if (player and is_instance_valid(player)) else 395.0
	var candidates: Array[Dictionary] = []
	for cx in OPEN_GROUND_CENTERS:
		candidates.append({"station": "Ground", "pos": Vector2(cx, _ground_y())})
	for key in ["LowLeft", "LowRight", "MidLeft", "MidRight", "HighCenter"]:
		var st: Dictionary = stations[key]
		candidates.append({"station": key, "pos": Vector2(float(st["center_x"]), float(st["center_y"]))})

	var best_pos := Vector2(830.0, _ground_y())
	var best_station := "Ground"
	var best_score := -INF
	for cand in candidates:
		var cid: String = str(cand["station"])
		var cpos: Vector2 = cand["pos"]
		var pdist := absf(cpos.x - px)
		if pdist < 155.0:
			continue
		var moved := cpos.distance_to(global_position)
		if moved < 115.0:
			continue
		var score := -absf(pdist - 235.0) + moved * 0.14
		if absf(cpos.y - py) < 85.0:
			score += 32.0
		if cid != current_station_id:
			score += 24.0
		if score > best_score:
			best_score = score
			best_pos = cpos
			best_station = cid

	global_position = best_pos
	current_station_id = best_station
	if not visited_stations.has(best_station):
		visited_stations.append(best_station)
	velocity = Vector2.ZERO
	_face_player(player)
	_set_collisions_active(true)
	if sprite:
		sprite.visible = true
		sprite.modulate = Color.WHITE
		if _tex_idle:
			sprite.texture = _tex_idle
	_spawn_ring_burst(best_pos, Color(0.95, 0.24, 0.42, 0.88), 2.2, 0.22)

	if _shadow_step_purpose == 1:
		_spawn_shadow_clones(player)
		if _queued_followup >= 0:
			var act := _queued_followup as BossState
			_queued_followup = -1
			_begin_prepare(act, get_phase_windup_time() * 0.92)
		else:
			_enter_recover_state()
		return

	if _queued_followup >= 0:
		var act2 := _queued_followup as BossState
		_queued_followup = -1
		if (act2 == BossState.SHADOW_LUNGE or act2 == BossState.SWORD_SLASH) and (absf(py - best_pos.y) > 58.0 or not _has_lunge_room_toward(player)):
			act2 = BossState.RANGED_VOLLEY
		_begin_prepare(act2, get_phase_windup_time() * 0.85)
	else:
		_enter_recover_state()


func _spawn_shadow_clones(player: Node2D) -> void:
	if not SHADOW_CLONE_SCENE or not get_parent():
		return
	var ph := get_phase()
	var clone_count := 1 if (ph == 2 and current_health >= 7) else 2
	var px := player.global_position.x if (player and is_instance_valid(player)) else 560.0

	var spot_pool: Array[Vector2] = []
	for key in ["MidLeft", "MidRight", "LowLeft", "LowRight", "HighCenter"]:
		var st: Dictionary = stations[key]
		spot_pool.append(Vector2(float(st["center_x"]), float(st["center_y"])))
	spot_pool.append(Vector2(180.0, _ground_y()))
	spot_pool.append(Vector2(940.0, _ground_y()))

	var chosen_spots: Array[Vector2] = []
	for pt in spot_pool:
		if chosen_spots.size() >= clone_count:
			break
		if absf(pt.x - px) < 150.0:
			continue
		if pt.distance_to(global_position) < 110.0:
			continue
		var too_close := false
		for used in chosen_spots:
			if used.distance_to(pt) < 120.0:
				too_close = true
				break
		if not too_close:
			chosen_spots.append(pt)

	var spawned: Array = []
	for i in range(chosen_spots.size()):
		var cl := SHADOW_CLONE_SCENE.instantiate() as NinjaShadowClone
		if not cl:
			continue
		get_parent().add_child(cl)
		var feint := (clone_count == 2 and i == 1 and ph == 2)
		cl.setup_clone(chosen_spots[i], player, feint, 224.0 if ph == 2 else 242.0, ph >= 3)
		spawned.append(cl)
	if not spawned.is_empty():
		clone_summoned.emit(spawned)


func _emit_volley_shot(player: Node2D) -> void:
	if not ENEMY_SHURIKEN_SCENE or not get_parent():
		return
	var dir_x := float(facing_direction if facing_direction != 0 else -1)
	if player and is_instance_valid(player):
		dir_x = 1.0 if player.global_position.x >= global_position.x else -1.0
	var ph := get_phase()
	var origin := global_position + Vector2(22.0 * dir_x, -4.0)
	var deg := 0.0
	if ph == 1:
		deg = 0.0 if _volley_index == 0 else -11.0
	elif ph == 2:
		deg = [-12.0, 0.0, 12.0][_volley_index % 3]
	else:
		deg = [-15.0, 0.0, 13.0, -7.0][_volley_index % 4]
	var ang := deg_to_rad(deg)
	var dir_vec := Vector2(cos(ang) * dir_x, sin(ang)).normalized()

	var proj := ENEMY_SHURIKEN_SCENE.instantiate() as Area2D
	if not proj:
		return
	if "speed" in proj:
		proj.speed = get_projectile_speed()
	get_parent().add_child(proj)
	var psp := proj.get_node_or_null("Sprite2D") as Sprite2D
	if psp:
		psp.modulate = Color(1.0, 0.28, 0.42, 1.0)
	if proj.has_method("setup"):
		proj.setup(dir_vec, origin)
	shuriken_thrown.emit(proj)
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")


func _finish_attack_step() -> void:
	_set_sword_active(false)
	if _queued_followup >= 0:
		var next_act := _queued_followup as BossState
		_queued_followup = -1
		_begin_prepare(next_act, get_phase_windup_time() * 0.88)
		return
	_enter_recover_state()


func _apply_gravity_and_clamp(delta: float, clamp_station: bool = true) -> void:
	if not is_on_floor():
		velocity.y += PLATFORM_GRAVITY * delta
	else:
		velocity.y = maxf(0.0, velocity.y)
	move_and_slide()
	if clamp_station and is_on_floor() and stations.has(current_station_id):
		var st: Dictionary = stations[current_station_id]
		global_position.x = clampf(global_position.x, float(st["min_x"]), float(st["max_x"]))
	if global_position.y >= _ground_y():
		global_position.y = _ground_y()
		velocity.y = 0.0
		if current_station_id != "Ground" and current_state != BossState.PLATFORM_JUMP:
			current_station_id = "Ground"
	global_position.x = clampf(global_position.x, arena_left_x + 4.0, arena_right_x - 4.0)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_anim_timer += delta
	_hurt_invuln_timer = maxf(0.0, _hurt_invuln_timer - delta)
	_state_timer = maxf(0.0, _state_timer - delta)
	_action_elapsed += delta

	var player := _get_active_player()
	if player and is_instance_valid(player):
		if absf(player.global_position.x - _last_player_x) < 16.0:
			_camp_timer += delta
		else:
			_camp_timer = 0.0
			_last_player_x = player.global_position.x
		_last_player_station = _detect_station_for_point(player.global_position)

	if aura_ring:
		if current_state == BossState.RECOVER:
			aura_ring.visible = true
			aura_ring.color = Color(1.0, 0.86, 0.24, 0.28)
			var gsc := 0.90 + 0.14 * absf(sin(_anim_timer * 12.0))
			aura_ring.scale = Vector2(gsc, gsc)
		else:
			var show_aura := (get_phase() >= 2 and current_state != BossState.SHADOW_STEP and current_state != BossState.INTRO and current_state != BossState.DEFEATED)
			aura_ring.visible = show_aura
			if show_aura:
				aura_ring.color = Color(0.92, 0.14, 0.30, 0.32)
				var sc := 0.94 + 0.14 * absf(sin(_anim_timer * (7.0 + float(get_phase()) * 2.5)))
				aura_ring.scale = Vector2(sc, sc)

	match current_state:
		BossState.INTRO:
			velocity = Vector2.ZERO
			_apply_gravity_and_clamp(delta, true)
			if _state_timer <= 0.0:
				_set_collisions_active(true)
				_enter_pursue_state(0.42)

		BossState.PHASE_TRANSITION:
			velocity = Vector2.ZERO
			_apply_gravity_and_clamp(delta, true)
			if _state_timer <= 0.0:
				_pending_phase_transition = -1
				_set_collisions_active(true)
				if get_phase() >= 2:
					_pending_action = BossState.CLONE_SUMMON
					_begin_prepare(BossState.CLONE_SUMMON, get_phase_windup_time())
				else:
					_enter_pursue_state(0.35)

		BossState.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 950.0 * delta)
			_apply_gravity_and_clamp(delta, true)
			if _state_timer <= 0.0:
				if get_phase() >= 2 and (_pattern_step % 2 == 0):
					_begin_prepare(BossState.SHADOW_STEP, get_phase_windup_time() * 0.85)
				else:
					_enter_pursue_state(0.36)

		BossState.RECOVER:
			velocity.x = 0.0
			_set_sword_active(false)
			_apply_gravity_and_clamp(delta, true)
			if sprite:
				var glint := 0.88 + 0.12 * sin(_anim_timer * 20.0)
				sprite.modulate = Color(1.0, glint, 0.72, 1.0)
			if _state_timer <= 0.0:
				_enter_pursue_state(0.38 if get_phase() == 1 else 0.28)

		BossState.PURSUE:
			_face_player(player)
			if player and is_instance_valid(player):
				var p_stat := _last_player_station
				if p_stat != current_station_id and _state_timer <= 0.18:
					var hop := _select_next_station_toward(p_stat)
					start_jump_to_station(hop, player)
					return
				var dx := player.global_position.x - global_position.x
				if absf(dx) > IDEAL_FIGHT_DIST:
					velocity.x = signf(dx) * get_pursue_speed()
				elif absf(dx) < MIN_FIGHT_DIST * 0.85:
					velocity.x = -signf(dx) * (get_pursue_speed() * 0.70)
				else:
					velocity.x = 0.0
			_apply_gravity_and_clamp(delta, true)
			if _state_timer <= 0.0:
				_schedule_next_attack(player)

		BossState.PLATFORM_JUMP:
			_jump_elapsed += delta
			velocity.y += PLATFORM_GRAVITY * delta
			velocity.x = _jump_vx
			move_and_slide()
			var reached := (velocity.y >= 0.0 and is_on_floor() and absf((global_position.y + boss_half_height) - _jump_target_surface_y) <= 14.0) or _jump_elapsed >= (_jump_flight_time + 0.26)
			if reached:
				var st: Dictionary = stations[target_station_id]
				current_station_id = target_station_id
				if not visited_stations.has(current_station_id):
					visited_stations.append(current_station_id)
				global_position.y = float(st["center_y"])
				global_position.x = clampf(global_position.x, float(st["min_x"]), float(st["max_x"]))
				velocity = Vector2.ZERO
				_face_player(player)
				_schedule_next_attack(player)

		BossState.PLATFORM_DROP:
			_drop_elapsed += delta
			velocity.y += PLATFORM_GRAVITY * delta
			move_and_slide()
			if collision_mask == 0 and (global_position.y + boss_half_height) > _drop_origin_surface_y + 16.0:
				collision_mask = 2
			if collision_mask == 2 and (is_on_floor() or global_position.y >= _ground_y() or _drop_elapsed >= 0.75):
				var land_id := target_station_id if (is_on_floor() and global_position.y < _ground_y() - 12.0) else "Ground"
				var st2: Dictionary = stations[land_id]
				current_station_id = land_id
				global_position.y = float(st2["center_y"])
				global_position.x = clampf(global_position.x, float(st2["min_x"]), float(st2["max_x"]))
				velocity = Vector2.ZERO
				collision_mask = 2
				_face_player(player)
				_schedule_next_attack(player)

		BossState.PREPARE:
			velocity.x = 0.0
			_face_player(player)
			_apply_gravity_and_clamp(delta, true)
			if _windup_ring:
				var pscale := 0.92 + 0.16 * absf(sin(_anim_timer * 24.0))
				_windup_ring.scale = Vector2(pscale, pscale)
			if _state_timer <= 0.0:
				_execute_prepared_action(player)

		BossState.SWORD_SLASH:
			_set_sword_active(_action_elapsed >= 0.03 and _action_elapsed <= 0.18)
			velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
			_apply_gravity_and_clamp(delta, true)
			if _state_timer <= 0.0:
				_finish_attack_step()

		BossState.SHADOW_LUNGE:
			_set_sword_active(_action_elapsed >= 0.02 and _action_elapsed <= 0.25)
			velocity.x = float(_lunge_dir) * get_lunge_speed()
			_apply_gravity_and_clamp(delta, true)
			if _state_timer <= 0.0 or is_on_wall():
				velocity.x = 0.0
				_finish_attack_step()

		BossState.RANGED_VOLLEY:
			velocity.x = 0.0
			_apply_gravity_and_clamp(delta, true)
			_volley_timer -= delta
			if _volley_shots_left > 0 and _volley_timer <= 0.0:
				_emit_volley_shot(player)
				_volley_index += 1
				_volley_shots_left -= 1
				_volley_timer = 0.14 if get_phase() == 1 else (0.11 if get_phase() == 2 else 0.09)
			if _state_timer <= 0.0 and _volley_shots_left <= 0:
				_finish_attack_step()

		BossState.SHADOW_STEP:
			if _state_timer <= 0.0:
				_complete_shadow_step(player)


func force_state_for_test(target: BossState, player: Node2D = null) -> void:
	_action_elapsed = 0.0
	match target:
		BossState.INTRO:
			_enter_intro_state()
		BossState.PURSUE:
			_enter_pursue_state(0.6)
		BossState.PREPARE:
			_begin_prepare(BossState.SHADOW_LUNGE, get_phase_windup_time())
		BossState.SWORD_SLASH:
			_pending_action = BossState.SWORD_SLASH
			_execute_prepared_action(player)
		BossState.SHADOW_LUNGE:
			_pending_action = BossState.SHADOW_LUNGE
			_execute_prepared_action(player)
		BossState.RANGED_VOLLEY:
			_pending_action = BossState.RANGED_VOLLEY
			_execute_prepared_action(player)
		BossState.CLONE_SUMMON:
			_pending_action = BossState.CLONE_SUMMON
			_execute_prepared_action(player)
		BossState.RECOVER:
			_enter_recover_state(get_phase_recover_time())
		BossState.PHASE_TRANSITION:
			_enter_phase_transition(get_phase())
