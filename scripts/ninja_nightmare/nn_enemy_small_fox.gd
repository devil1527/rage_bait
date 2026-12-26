class_name NinjaEnemySmallFox
extends NinjaEnemyBase

## World 4 Small Nine-Tailed Fox (Kitsune Scout) for Ninja Nightmare Stage 16: The Cursed Gate.
## Original supernatural quadruped nine-tailed fox creature (NOT a ninja in disguise).
## Mechanics for Stage 16 (initial introduction — simple single-shot ranged hunter):
## - Jumps cleanly: leaps toward the player, retreats away to reposition, and hops between
##   reachable solid platforms via physics-validated ballistic arcs (NO teleportation).
## - Excludes all hazard zones (blade traps, fire vents, swinging blades) and collapsing platforms
##   from both grounded patrol edges and jump landing destinations.
## - Attacks BOTH while grounded and while mid-air: detects -> aims -> charges dark-crimson energy
##   at its mouth -> fires STRICTLY ONE straight-line NinjaFoxCrimsonOrb aimed at the player's
##   position at release (no post-release homing/tracking) -> brief recovery.
## - Strictly 1-hit kill immediately whenever alive and visible (killable before 1st attack,
##   between attacks, mid-jump, while charging, or after attacking; zero artificial immunity).

signal fox_state_changed(new_state: int)
signal fox_charge_started(enemy: NinjaEnemySmallFox, is_airborne: bool)
signal fox_orb_fired(orb: Area2D, is_airborne: bool)
signal fox_jump_launched(enemy: NinjaEnemySmallFox, jump_kind: String, target_pos: Vector2)

enum FoxState {
	PATROL = 0,
	JUMP_WINDUP = 1,
	AIRBORNE = 2,
	LAND = 3,
	CHARGE = 4,
	FIRE = 5,
	RECOVER = 6,
}

@export var patrol_speed: float = 96.0
@export var patrol_distance: float = 94.0
@export var charge_duration: float = 0.44
@export var air_charge_duration: float = 0.30
@export var fire_duration: float = 0.14
@export var recover_duration: float = 0.56
@export var land_duration: float = 0.14
@export var fox_windup_duration: float = 0.13
@export var jump_cooldown_duration: float = 0.85
@export var attack_cooldown_duration: float = 0.95
@export var orb_speed: float = 282.0
@export var can_jump_platforms: bool = true
@export var can_attack_in_air: bool = true
@export var retreat_distance: float = 108.0
@export var start_delay: float = 0.0

const FOX_ORB_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_fox_crimson_orb.tscn")
const BODY_HALF_WIDTH: float = 12.0
const FOOT_OFFSET_Y: float = 17.0
const MAX_JUMP_APEX_GAIN: float = 152.0
const MAX_JUMP_DROP: float = 185.0
const MIN_HORIZ_SPEED: float = 140.0
const MAX_HORIZ_SPEED: float = 340.0
const MIN_JUMP_DY_CLEARANCE: float = 28.0

var current_state: FoxState = FoxState.PATROL
var last_jump_kind: String = ""
var total_orbs_fired: int = 0
var grounded_attacks_fired: int = 0
var airborne_attacks_fired: int = 0
var total_jumps_launched: int = 0

var _state_timer: float = 0.0
var _fox_jump_cd: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _patrol_dir: int = -1
var _walk_timer: float = 0.0
var _walk_frame: int = 1
var _charge_pulse: float = 0.0
var _gravity: float = 980.0
var _shot_fired_this_cycle: bool = false
var _fox_airborne_elapsed: float = 0.0
var _airborne_started_attack: bool = false
var _planned_jump_velocity: Vector2 = Vector2.ZERO
var _fox_jump_target: Vector2 = Vector2.ZERO
var _planned_jump_kind: String = ""
var _shot_origin_airborne: bool = false

var _tex_idle: Texture2D
var _tex_walk1: Texture2D
var _tex_walk2: Texture2D
var _tex_jump: Texture2D
var _tex_land: Texture2D
var _tex_charge: Texture2D
var _tex_fire: Texture2D

@onready var mouth_aura: Polygon2D = get_node_or_null("MouthChargeAura")
@onready var mouth_core: Polygon2D = get_node_or_null("MouthChargeCore")


func _ready() -> void:
	throw_enabled = false
	jump_enabled = false
	allow_airborne_throw = false
	max_health = 1
	if not use_custom_combat_stats:
		detection_range = 430.0
		vertical_aggro_tolerance = 225.0
		shuriken_speed = orb_speed
	_gravity = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
	super._ready()
	_patrol_dir = facing_direction if facing_direction != 0 else -1

	_tex_idle = load("res://assets/sprites/nn_fox_small_idle.png")
	_tex_walk1 = load("res://assets/sprites/nn_fox_small_walk_1.png")
	_tex_walk2 = load("res://assets/sprites/nn_fox_small_walk_2.png")
	_tex_jump = load("res://assets/sprites/nn_fox_small_jump.png")
	_tex_land = load("res://assets/sprites/nn_fox_small_land.png")
	_tex_charge = load("res://assets/sprites/nn_fox_small_charge.png")
	_tex_fire = load("res://assets/sprites/nn_fox_small_fire.png")

	_enter_patrol(0.24 + maxf(0.0, start_delay))
	_update_facing()
	_sync_mouth_vfx(false, 0.0)


func get_state_name() -> String:
	match current_state:
		FoxState.PATROL: return "PATROL"
		FoxState.JUMP_WINDUP: return "JUMP_WINDUP"
		FoxState.AIRBORNE: return "AIRBORNE"
		FoxState.LAND: return "LAND"
		FoxState.CHARGE: return "CHARGE"
		FoxState.FIRE: return "FIRE"
		FoxState.RECOVER: return "RECOVER"
	return "PATROL"


func is_vulnerable_now() -> bool:
	return not is_dead


func try_receive_shuriken_hit(damage: int = 1, hit_part: Node = null) -> int:
	if not is_vulnerable_now():
		return -1
	return super.try_receive_shuriken_hit(damage, hit_part)


func take_hit(damage: int = 1) -> void:
	if not is_vulnerable_now():
		return
	super.take_hit(damage)


func _on_alive_respawn_reset() -> void:
	velocity = Vector2.ZERO
	_fox_jump_cd = 0.25
	_attack_cooldown_timer = 0.22
	_charge_pulse = 0.0
	_shot_fired_this_cycle = false
	_fox_airborne_elapsed = 0.0
	_airborne_started_attack = false
	_shot_origin_airborne = false
	_patrol_dir = facing_direction if facing_direction != 0 else -1
	_enter_patrol(0.24 + maxf(0.0, start_delay))
	_update_facing()
	_sync_mouth_vfx(false, 0.0)


func _on_full_run_reset() -> void:
	total_orbs_fired = 0
	grounded_attacks_fired = 0
	airborne_attacks_fired = 0
	total_jumps_launched = 0
	last_jump_kind = ""
	_on_alive_respawn_reset()


func _update_facing() -> void:
	super._update_facing()
	var dir_sign := 1.0 if facing_direction >= 0 else -1.0
	if muzzle_pos:
		muzzle_pos.position = Vector2(18.0 * dir_sign, 1.0)
	_position_mouth_vfx()


func _position_mouth_vfx() -> void:
	var dir_sign := 1.0 if facing_direction >= 0 else -1.0
	var local_mouth := Vector2(18.0 * dir_sign, 1.0)
	if mouth_aura:
		mouth_aura.position = local_mouth
	if mouth_core:
		mouth_core.position = local_mouth


func _sync_mouth_vfx(charging: bool, pulse_val: float) -> void:
	_position_mouth_vfx()
	if mouth_aura:
		mouth_aura.visible = charging
		if charging:
			var sc := 0.85 + 0.35 * sin(pulse_val * 26.0)
			mouth_aura.scale = Vector2(sc, sc)
			mouth_aura.color = Color(0.92, 0.08, 0.22, 0.52 + 0.28 * cos(pulse_val * 18.0))
	if mouth_core:
		mouth_core.visible = charging
		if charging:
			var csc := 0.80 + 0.28 * cos(pulse_val * 26.0)
			mouth_core.scale = Vector2(csc, csc)


func _apply_pose(tex: Texture2D) -> void:
	if sprite and tex:
		sprite.texture = tex


func _face_player(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		return
	var desired := 1 if player.global_position.x >= global_position.x else -1
	if desired != facing_direction:
		facing_direction = desired
		_update_facing()


func _player_in_detection_range(player: Node2D) -> bool:
	if not player or not is_instance_valid(player) or _peace_timer > 0.0:
		return false
	if "is_alive" in player and not player.is_alive:
		return false
	var dx := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)
	return dx <= detection_range and dy <= vertical_aggro_tolerance


func _scan_hazards_near_point(node: Node, pt: Vector2) -> bool:
	if node is NinjaCollapsingPlatform:
		var pnode := node as Node2D
		if absf(pt.x - pnode.global_position.x) <= 68.0 and absf(pt.y - pnode.global_position.y) <= 34.0:
			return true
	elif node is NinjaFortressBladeTrap:
		var btrap := node as Node2D
		if absf(pt.x - btrap.global_position.x) <= 40.0 and absf(pt.y - btrap.global_position.y) <= 30.0:
			return true
	elif node is NinjaFireVent:
		var vent := node as Node2D
		if absf(pt.x - vent.global_position.x) <= 38.0 and absf(pt.y - vent.global_position.y) <= 34.0:
			return true
	elif node is NinjaSwingingBlade:
		var swing := node as NinjaSwingingBlade
		var max_sway := sin(deg_to_rad(clampf(absf(swing.max_swing_angle_deg), 10.0, 72.0))) * swing.chain_length + 34.0
		var low_y := swing.global_position.y + swing.chain_length + 28.0
		if absf(pt.x - swing.global_position.x) <= max_sway and pt.y >= swing.global_position.y - 12.0 and pt.y <= low_y:
			return true
	elif node is Area2D and (node as Area2D).is_in_group("hazard"):
		var hz := node as Node2D
		if absf(pt.x - hz.global_position.x) <= 30.0 and absf(pt.y - hz.global_position.y) <= 28.0:
			return true

	for child in node.get_children():
		if _scan_hazards_near_point(child, pt):
			return true
	return false


func is_landing_position_safe(landing_pos: Vector2) -> bool:
	if landing_pos.x < 64.0 or landing_pos.y > 515.0 or landing_pos.y < 60.0:
		return false
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if space == null:
		return false

	# Require a continuous solid non-collapsing Layer 2 deck across [-13, 0, +13] at the exact foot level
	var foot_y := landing_pos.y + FOOT_OFFSET_Y
	for dx in [-13.0, 0.0, 13.0]:
		var rq := PhysicsRayQueryParameters2D.create(
			Vector2(landing_pos.x + dx, foot_y - 12.0),
			Vector2(landing_pos.x + dx, foot_y + 10.0),
			2,
			[get_rid()]
		)
		var hit := space.intersect_ray(rq)
		if hit.is_empty():
			return false
		var hit_pos: Vector2 = hit.get("position", Vector2.ZERO)
		if absf(hit_pos.y - foot_y) > 8.0:
			return false
		var col: Object = hit.get("collider")
		if col is Node:
			var cn := col as Node
			if cn.is_in_group("unstable_platforms") or cn.is_in_group("collapsing_platform"):
				return false
			if cn.get_parent() and cn.get_parent() is NinjaCollapsingPlatform:
				return false

	# Require headroom for the fox body (so it never lands jammed into a ceiling)
	var head_q := PhysicsRayQueryParameters2D.create(
		landing_pos,
		Vector2(landing_pos.x, landing_pos.y - 26.0),
		2,
		[get_rid()]
	)
	if not space.intersect_ray(head_q).is_empty():
		return false

	if _scan_hazards_near_point(get_tree().current_scene, Vector2(landing_pos.x, foot_y)) if get_tree() and get_tree().current_scene else false:
		return false

	return true


func _can_move_dir_safely(dir: int) -> bool:
	if dir == 0:
		return false
	if not _can_step_in_direction(dir):
		return false
	var step_foot := Vector2(global_position.x + float(dir) * 26.0, global_position.y + FOOT_OFFSET_Y)
	if _scan_hazards_near_point(get_tree().current_scene, step_foot) if get_tree() and get_tree().current_scene else false:
		return false
	return true


func _solve_fox_ballistic_jump(target_pos: Vector2) -> Dictionary:
	var dx := target_pos.x - global_position.x
	var dy := target_pos.y - global_position.y
	if absf(dx) < 38.0 and absf(dy) < 28.0:
		return {}

	var min_y := minf(global_position.y, target_pos.y)
	var apex_y := min_y - maxf(MIN_JUMP_DY_CLEARANCE, clampf(absf(dx) * 0.24, 34.0, 96.0))
	if global_position.y - apex_y > MAX_JUMP_APEX_GAIN + 18.0:
		return {}
	if target_pos.y - global_position.y > MAX_JUMP_DROP:
		return {}

	var vy0 := -sqrt(maxf(1.0, 2.0 * _gravity * maxf(24.0, global_position.y - apex_y)))
	var t_up := -vy0 / _gravity
	var fall_dist := maxf(4.0, target_pos.y - apex_y)
	var t_down := sqrt((2.0 * fall_dist) / _gravity)
	var total_t := t_up + t_down
	if total_t <= 0.16:
		return {}

	var vx := dx / total_t
	if absf(vx) > MAX_HORIZ_SPEED:
		return {}
	if absf(dx) >= 48.0 and absf(vx) < 75.0:
		return {}

	# Check full-body sampled parabola corridor against Layer 2 geometry (prevents ceiling/ledge clips)
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if space:
		var steps := 12
		var prev := global_position
		var shape_check := RectangleShape2D.new()
		shape_check.size = Vector2(24.0, 29.0)
		var sq := PhysicsShapeQueryParameters2D.new()
		sq.shape = shape_check
		sq.collision_mask = 2
		sq.exclude = [get_rid()]
		for i in range(1, steps):
			var frac := float(i) / float(steps)
			var t := total_t * frac
			var pt := Vector2(
				global_position.x + vx * t,
				global_position.y + vy0 * t + 0.5 * _gravity * t * t
			)
			if i >= 2 and i <= steps - 1:
				var arc_q := PhysicsRayQueryParameters2D.create(prev, pt, 2, [get_rid()])
				if not space.intersect_ray(arc_q).is_empty():
					return {}
				if pt.y + FOOT_OFFSET_Y < target_pos.y + FOOT_OFFSET_Y - 2.0 and absf(pt.x - global_position.x) > 8.0:
					sq.transform = Transform2D(0.0, pt + Vector2(0.0, 2.0))
					if not space.intersect_shape(sq, 1).is_empty():
						return {}
			prev = pt

	return {
		"target": target_pos,
		"velocity": Vector2(vx, vy0),
		"flight_time": total_t,
	}


func find_valid_fox_jump(mode: String, player: Node2D = null) -> Dictionary:
	if not can_jump_platforms:
		return {}
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if not space:
		return {}

	var candidates: Array[Vector2] = []
	for ox: float in [-240.0, -200.0, -165.0, -130.0, -96.0, -64.0, 64.0, 96.0, 130.0, 165.0, 200.0, 240.0]:
		var cx := global_position.x + ox
		if cx < 72.0 or cx > 3760.0:
			continue
		for scan_top in [maxf(64.0, global_position.y - 165.0), global_position.y - 16.0]:
			var rq := PhysicsRayQueryParameters2D.create(
				Vector2(cx, scan_top),
				Vector2(cx, minf(518.0, global_position.y + 195.0)),
				2,
				[get_rid()]
			)
			var hit := space.intersect_ray(rq)
			if hit.is_empty():
				continue
			var hit_pos: Vector2 = hit.get("position", Vector2.ZERO)
			var cand_center := Vector2(cx, hit_pos.y - FOOT_OFFSET_Y)
			if absf(cand_center.x - global_position.x) < 48.0 and absf(cand_center.y - global_position.y) < 18.0:
				continue
			var dup := false
			for ex in candidates:
				if ex.distance_to(cand_center) < 18.0:
					dup = true
					break
			if not dup:
				candidates.append(cand_center)

	var best_choice: Dictionary = {}
	var best_score: float = -INF
	var ppos := player.global_position if player and is_instance_valid(player) else global_position

	for cand in candidates:
		if not is_landing_position_safe(cand):
			continue
		# Avoid landing right on top of the player (fair combat spacing)
		if player and absf(cand.x - ppos.x) < 76.0 and absf(cand.y - ppos.y) < 42.0:
			continue
		var arc := _solve_fox_ballistic_jump(cand)
		if arc.is_empty():
			continue

		var cur_dist := absf(ppos.x - global_position.x)
		var new_dist := absf(ppos.x - cand.x)
		var height_diff := absf(cand.y - global_position.y)
		var score := 0.0
		match mode:
			"toward":
				# Moves significantly closer to player or onto player's elevation without overlap
				if new_dist >= cur_dist - 24.0:
					continue
				score = (cur_dist - new_dist) * 1.4 - absf(cand.y - ppos.y) * 0.45
				if new_dist >= 110.0 and new_dist <= 230.0:
					score += 60.0
			"away":
				# Jumps further away from an encroaching player to gain safe firing distance
				if new_dist <= cur_dist + 26.0:
					continue
				score = (new_dist - cur_dist) * 1.3 + (28.0 if height_diff > 24.0 else 0.0)
			"platform_hop":
				# Changes platform/elevation cleanly to reposition dynamically
				if height_diff < 22.0 and absf(cand.x - global_position.x) < 110.0:
					continue
				score = height_diff * 1.2 + (45.0 if new_dist <= 340.0 else -80.0)
			_:
				score = -absf(new_dist - 180.0)

		if score > best_score:
			best_score = score
			best_choice = arc
			best_choice["kind"] = mode

	return best_choice


func trigger_fox_jump(arc: Dictionary, kind: String = "") -> bool:
	if arc.is_empty() or not arc.has("velocity"):
		return false
	_planned_jump_velocity = arc["velocity"]
	_fox_jump_target = arc.get("target", global_position)
	_planned_jump_kind = kind if kind != "" else String(arc.get("kind", "platform_hop"))
	last_jump_kind = _planned_jump_kind
	var dx := _planned_jump_velocity.x
	if absf(dx) > 4.0:
		facing_direction = 1 if dx > 0.0 else -1
		_update_facing()
	_enter_jump_windup()
	return true


func _enter_patrol(dur: float) -> void:
	current_state = FoxState.PATROL
	_state_timer = maxf(0.18, dur)
	_sync_mouth_vfx(false, 0.0)
	_apply_pose(_tex_idle)
	fox_state_changed.emit(current_state)


func _enter_jump_windup() -> void:
	current_state = FoxState.JUMP_WINDUP
	_state_timer = fox_windup_duration
	velocity = Vector2.ZERO
	_sync_mouth_vfx(false, 0.0)
	_apply_pose(_tex_land)
	fox_state_changed.emit(current_state)


func _launch_airborne_jump() -> void:
	current_state = FoxState.AIRBORNE
	velocity = _planned_jump_velocity
	_fox_airborne_elapsed = 0.0
	_airborne_started_attack = false
	_shot_fired_this_cycle = false
	_fox_jump_cd = jump_cooldown_duration
	total_jumps_launched += 1
	_sync_mouth_vfx(false, 0.0)
	_apply_pose(_tex_jump)
	fox_state_changed.emit(current_state)
	fox_jump_launched.emit(self, _planned_jump_kind, _fox_jump_target)


func _enter_land() -> void:
	current_state = FoxState.LAND
	_state_timer = land_duration
	velocity.x = 0.0
	_sync_mouth_vfx(false, 0.0)
	_apply_pose(_tex_land)
	fox_state_changed.emit(current_state)


func _enter_charge(player: Node2D, airborne: bool = false) -> void:
	current_state = FoxState.CHARGE
	_shot_origin_airborne = airborne
	_state_timer = air_charge_duration if airborne else charge_duration
	_charge_pulse = 0.0
	_shot_fired_this_cycle = false
	if not airborne:
		velocity.x = 0.0
	_face_player(player)
	_apply_pose(_tex_charge)
	_sync_mouth_vfx(true, 0.0)
	fox_state_changed.emit(current_state)
	fox_charge_started.emit(self, airborne)


func _enter_fire(player: Node2D) -> void:
	current_state = FoxState.FIRE
	_state_timer = fire_duration
	if is_on_floor():
		velocity.x = 0.0
	_face_player(player)
	_apply_pose(_tex_fire)
	_sync_mouth_vfx(false, 0.0)
	if not _shot_fired_this_cycle:
		_shot_fired_this_cycle = true
		_spawn_single_crimson_orb(player)
	fox_state_changed.emit(current_state)


func _enter_recover() -> void:
	current_state = FoxState.RECOVER
	_state_timer = recover_duration
	velocity.x = 0.0
	_attack_cooldown_timer = attack_cooldown_duration
	_sync_mouth_vfx(false, 0.0)
	_apply_pose(_tex_idle)
	fox_state_changed.emit(current_state)


func _spawn_single_crimson_orb(player: Node2D) -> Area2D:
	if is_dead or not FOX_ORB_SCENE or not get_parent():
		return null
	var spawn_pos := muzzle_pos.global_position if muzzle_pos else (global_position + Vector2(18.0 * float(facing_direction), 1.0))
	var aim_target := player.global_position if player and is_instance_valid(player) else (spawn_pos + Vector2(float(facing_direction) * 160.0, 0.0))
	var raw_dir := aim_target - spawn_pos
	if raw_dir.length_squared() < 4.0:
		raw_dir = Vector2(float(facing_direction), 0.0)
	var orb := FOX_ORB_SCENE.instantiate() as Area2D
	if not orb:
		return null
	get_parent().add_child(orb)
	orb.global_position = spawn_pos
	if orb.has_method("set_initial_velocity"):
		orb.set_initial_velocity(raw_dir.normalized(), orb_speed)
	elif "direction" in orb:
		orb.direction = raw_dir.normalized()
		if "speed" in orb:
			orb.speed = orb_speed
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")

	total_orbs_fired += 1
	if _shot_origin_airborne:
		airborne_attacks_fired += 1
	else:
		grounded_attacks_fired += 1
	shuriken_thrown.emit(orb)
	fox_orb_fired.emit(orb, _shot_origin_airborne)
	return orb


func _choose_combat_decision(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		_enter_patrol(0.32)
		return
	var dist := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)

	# 1) Too close -> prioritize leaping away cleanly to maintain ranged combat distance
	if dist < retreat_distance and _fox_jump_cd <= 0.0 and can_jump_platforms:
		var retreat_arc := find_valid_fox_jump("away", player)
		if not retreat_arc.is_empty():
			trigger_fox_jump(retreat_arc, "away")
			return

	# 2) Farther / on different elevation -> leap toward or hop platforms first occasionally
	if (dist > 280.0 or dy > 65.0) and _fox_jump_cd <= 0.0 and can_jump_platforms:
		var mode := "toward" if dist > 235.0 else "platform_hop"
		var arc := find_valid_fox_jump(mode, player)
		if not arc.is_empty():
			trigger_fox_jump(arc, mode)
			return

	# 3) Attack with single Crimson Orb when cooldown is ready
	if _attack_cooldown_timer <= 0.0:
		_enter_charge(player, false)
		return

	# 4) Otherwise hop platforms or keep patrolling cleanly
	if _fox_jump_cd <= 0.0 and can_jump_platforms:
		var hop := find_valid_fox_jump("platform_hop", player)
		if not hop.is_empty():
			trigger_fox_jump(hop, "platform_hop")
			return

	_enter_patrol(0.28)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var saved_vel := velocity
	var on_floor_now := _tick_shared_timers(delta)
	if current_state == FoxState.AIRBORNE or (_shot_origin_airborne and (current_state == FoxState.CHARGE or current_state == FoxState.FIRE)):
		velocity = saved_vel
	_state_timer = maxf(0.0, _state_timer - delta)
	_fox_jump_cd = maxf(0.0, _fox_jump_cd - delta)
	_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	var player := _get_active_player()
	var in_range := _player_in_detection_range(player)

	match current_state:
		FoxState.PATROL:
			var off := global_position.x - _patrol_center_x
			if off >= patrol_distance or not _can_move_dir_safely(1):
				_patrol_dir = -1
			elif off <= -patrol_distance or not _can_move_dir_safely(-1):
				_patrol_dir = 1
			if _patrol_dir != 0 and on_floor_now and _can_move_dir_safely(_patrol_dir) and not is_on_wall():
				velocity.x = float(_patrol_dir) * patrol_speed
				facing_direction = _patrol_dir
				_update_facing()
				_walk_timer += delta
				if _walk_timer >= 0.12:
					_walk_timer = 0.0
					_walk_frame = 2 if _walk_frame == 1 else 1
				_apply_pose(_tex_walk2 if _walk_frame == 2 else _tex_walk1)
			else:
				velocity.x = 0.0
				_apply_pose(_tex_idle)

			if _state_timer <= 0.0:
				if in_range:
					_choose_combat_decision(player)
				else:
					_enter_patrol(0.32)

			if on_floor_now:
				_enforce_grounded_rooftop_containment(on_floor_now)
			_finalize_enemy_movement(delta)

		FoxState.JUMP_WINDUP:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_launch_airborne_jump()
			else:
				_finalize_enemy_movement(delta)

		FoxState.AIRBORNE:
			_fox_airborne_elapsed += delta
			velocity.y += _gravity * delta
			move_and_slide()

			if global_position.y > 540.0:
				_check_and_recover_from_unexpected_fall()
				return

			if is_on_floor() and _fox_airborne_elapsed > 0.06:
				_enter_land()
				return
			if _fox_airborne_elapsed > 2.8:
				_enter_patrol(0.24)
				return

			# Airborne Fox can seamlessly initiate Charge -> Fire -> Airborne while gliding over a gap!
			if (
				can_attack_in_air
				and not _airborne_started_attack
				and _attack_cooldown_timer <= 0.0
				and _fox_airborne_elapsed >= 0.10
				and velocity.y <= 140.0
				and in_range
			):
				_airborne_started_attack = true
				_enter_charge(player, true)

		FoxState.LAND:
			velocity.x = 0.0
			_finalize_enemy_movement(delta)
			if _state_timer <= 0.0:
				if in_range and _attack_cooldown_timer <= 0.0:
					_enter_charge(player, false)
				else:
					_enter_patrol(0.28)

		FoxState.CHARGE:
			_charge_pulse += delta
			_sync_mouth_vfx(true, _charge_pulse)
			if _shot_origin_airborne and not is_on_floor():
				velocity.y += _gravity * delta
				move_and_slide()
				if global_position.y > 540.0:
					_check_and_recover_from_unexpected_fall()
					return
			else:
				velocity.x = 0.0
				_finalize_enemy_movement(delta)

			if _state_timer <= 0.0:
				_enter_fire(player)

		FoxState.FIRE:
			if _shot_origin_airborne and not is_on_floor():
				velocity.y += _gravity * delta
				move_and_slide()
				if global_position.y > 540.0:
					_check_and_recover_from_unexpected_fall()
					return
			else:
				velocity.x = 0.0
				_finalize_enemy_movement(delta)

			if _state_timer <= 0.0:
				if not is_on_floor():
					current_state = FoxState.AIRBORNE
					_attack_cooldown_timer = attack_cooldown_duration
					_apply_pose(_tex_jump)
					fox_state_changed.emit(current_state)
				else:
					_enter_recover()

		FoxState.RECOVER:
			velocity.x = 0.0
			_finalize_enemy_movement(delta)
			if _state_timer <= 0.0:
				if in_range:
					_choose_combat_decision(player)
				else:
					_enter_patrol(0.32)


func force_state_for_test(target_state: FoxState, player: Node2D = null, airborne: bool = false) -> void:
	match target_state:
		FoxState.PATROL:
			_enter_patrol(0.30)
		FoxState.JUMP_WINDUP:
			_enter_jump_windup()
		FoxState.AIRBORNE:
			_launch_airborne_jump()
		FoxState.LAND:
			_enter_land()
		FoxState.CHARGE:
			_enter_charge(player, airborne)
		FoxState.FIRE:
			_enter_fire(player)
		FoxState.RECOVER:
			_enter_recover()
