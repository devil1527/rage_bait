class_name NinjaEnemySmallFox
extends NinjaEnemyBase

## World 4 Small Nine-Tailed Fox (Kitsune Scout) for Ninja Nightmare Stages 16 & 17.
## Original supernatural quadruped nine-tailed fox creature (NOT a ninja in disguise).
## Movement & combat design:
## - Continuously patrols left and right across safe platform decks within [center - d .. + d],
##   turning smoothly at boundaries, hazards, collapsing decks, and walls while always facing
##   the direction of travel (and aiming toward the player when charging/firing).
## - Jumps purposefully via physics-validated ballistic arcs: hops toward the player, retreats
##   when crowded, and navigates across reachable elevated/lower platforms (never teleports
##   and never lands inside hazards or on collapsing platforms).
## - Re-centers patrol anchors upon landing on a new platform so it stays active there too.
## - Attacks both grounded and airborne via readable crimson mouth-charge glow -> fires
##   STRICTLY ONE straight-line NinjaFoxCrimsonOrb aimed at the player's position at release.
## - Strictly 1-hit kill immediately whenever alive and visible (zero pre-attack immunity).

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

@export var patrol_speed: float = 100.0
@export var patrol_distance: float = 94.0
@export var patrol_duration_min: float = 0.78
@export var patrol_duration_max: float = 1.25
@export var turn_pause_duration: float = 0.08
@export var charge_duration: float = 0.44
@export var air_charge_duration: float = 0.30
@export var fire_duration: float = 0.14
@export var recover_duration: float = 0.22
@export var land_duration: float = 0.11
@export var fox_windup_duration: float = 0.12
@export var jump_cooldown_duration: float = 1.00
@export var attack_cooldown_duration: float = 0.95
@export var jump_aggressiveness: float = 0.42
@export var direction_variation_enabled: bool = false
@export var orb_speed: float = 282.0
@export var fireballs_per_attack: int = 1
@export var second_fireball_delay: float = 0.28
@export var third_fireball_delay: float = 0.0
@export var can_jump_platforms: bool = true
@export var can_attack_in_air: bool = true
@export var retreat_distance: float = 108.0
@export var start_delay: float = 0.0

const FOX_ORB_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_fox_crimson_orb.tscn")
const BODY_HALF_WIDTH: float = 12.0
const FOOT_OFFSET_Y: float = 17.0
const MAX_JUMP_APEX_GAIN: float = 152.0
const MAX_JUMP_DROP: float = 195.0
const MIN_HORIZ_SPEED: float = 140.0
const MAX_HORIZ_SPEED: float = 355.0
const MIN_JUMP_DY_CLEARANCE: float = 28.0
const ACTIVE_ENGAGE_WAKE_X: float = 860.0
const CANDIDATE_X_OFFSETS: Array[float] = [-235.0, -185.0, -138.0, -94.0, -58.0, 58.0, 94.0, 138.0, 185.0, 235.0]

var current_state: FoxState = FoxState.PATROL
var last_jump_kind: String = ""
var total_orbs_fired: int = 0
var grounded_attacks_fired: int = 0
var airborne_attacks_fired: int = 0
var total_jumps_launched: int = 0
var total_patrol_turns: int = 0

var _state_timer: float = 0.0
var _fox_jump_cd: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _patrol_dir: int = -1
var _turn_pause_timer: float = 0.0
var _variation_timer: float = 0.0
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
var _rng_seed_val: int = 0
var _decision_cycle_count: int = 0
var _shots_fired_in_volley: int = 0
var _volley_delay_timer: float = 0.0
var _second_shot_recharge_mode: bool = false

# Performance caches (zero recursive tree walks, zero group allocs, zero RID churn)
var _hazards_cached: bool = false
var _cached_hazard_rects: Array[Rect2] = []
var _cached_player: Node2D = null
var _safe_anchor_tick_accum: float = 0.0
var _last_pose_tex: Texture2D = null
var _last_sprite_y_off: float = 0.0
var _mouth_vfx_active: bool = false
var _reusable_ray_q: PhysicsRayQueryParameters2D
var _reusable_shape_q: PhysicsShapeQueryParameters2D
var _reusable_body_shape: RectangleShape2D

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

	_reusable_ray_q = PhysicsRayQueryParameters2D.new()
	_reusable_ray_q.collision_mask = 2
	_reusable_ray_q.exclude = [get_rid()]

	_reusable_body_shape = RectangleShape2D.new()
	_reusable_body_shape.size = Vector2(24.0, 29.0)
	_reusable_shape_q = PhysicsShapeQueryParameters2D.new()
	_reusable_shape_q.shape = _reusable_body_shape
	_reusable_shape_q.collision_mask = 2
	_reusable_shape_q.exclude = [get_rid()]

	super._ready()
	if ledge_check and is_instance_valid(ledge_check):
		ledge_check.position = Vector2(14.0 * float(facing_direction if facing_direction != 0 else -1), 11.0)
		ledge_check.target_position = Vector2(0.0, 26.0)

	_patrol_dir = facing_direction if facing_direction != 0 else -1
	_rng_seed_val = int(absf(_spawn_pos.x)) % 17 + 1

	_tex_idle = load("res://assets/sprites/nn_fox_small_idle.png")
	_tex_walk1 = load("res://assets/sprites/nn_fox_small_walk_1.png")
	_tex_walk2 = load("res://assets/sprites/nn_fox_small_walk_2.png")
	_tex_jump = load("res://assets/sprites/nn_fox_small_jump.png")
	_tex_land = load("res://assets/sprites/nn_fox_small_land.png")
	_tex_charge = load("res://assets/sprites/nn_fox_small_charge.png")
	_tex_fire = load("res://assets/sprites/nn_fox_small_fire.png")

	_enter_patrol(_next_patrol_duration() + maxf(0.0, start_delay))
	_update_facing()
	_sync_mouth_vfx(false, 0.0)
	call_deferred("_ensure_hazard_cache")


func _next_patrol_duration() -> float:
	if patrol_duration_max <= patrol_duration_min:
		return maxf(0.30, patrol_duration_min)
	var frac := float(((_decision_cycle_count * 7 + _rng_seed_val) % 11)) / 10.0
	return lerpf(patrol_duration_min, patrol_duration_max, frac)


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
	_turn_pause_timer = 0.0
	_variation_timer = 0.45 + float(_rng_seed_val % 5) * 0.14
	_decision_cycle_count = 0
	_shot_fired_this_cycle = false
	_shots_fired_in_volley = 0
	_volley_delay_timer = 0.0
	_second_shot_recharge_mode = false
	_fox_airborne_elapsed = 0.0
	_airborne_started_attack = false
	_shot_origin_airborne = false
	_patrol_dir = _initial_facing if _initial_facing != 0 else -1
	_enter_patrol(_next_patrol_duration() + maxf(0.0, start_delay))
	_update_facing()
	_sync_mouth_vfx(false, 0.0)


func _on_full_run_reset() -> void:
	total_orbs_fired = 0
	grounded_attacks_fired = 0
	airborne_attacks_fired = 0
	total_jumps_launched = 0
	total_patrol_turns = 0
	last_jump_kind = ""
	_cached_player = null
	_hazards_cached = false
	_ensure_hazard_cache()
	_on_alive_respawn_reset()


func _update_facing() -> void:
	super._update_facing()
	var dir_sign := 1.0 if facing_direction >= 0 else -1.0
	if muzzle_pos:
		muzzle_pos.position = Vector2(18.0 * dir_sign, 1.0)
	if ledge_check:
		ledge_check.position = Vector2(14.0 * dir_sign, 11.0)
	_position_mouth_vfx()


func _position_mouth_vfx() -> void:
	var dir_sign := 1.0 if facing_direction >= 0 else -1.0
	var local_mouth := Vector2(18.0 * dir_sign, 1.0)
	if mouth_aura:
		mouth_aura.position = local_mouth
	if mouth_core:
		mouth_core.position = local_mouth


func _sync_mouth_vfx(charging: bool, pulse_val: float) -> void:
	if not charging and not _mouth_vfx_active:
		return
	_mouth_vfx_active = charging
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


func _apply_pose(tex: Texture2D, bob_y: float = 0.0) -> void:
	if sprite and tex:
		if _last_pose_tex != tex:
			_last_pose_tex = tex
			sprite.texture = tex
		if absf(_last_sprite_y_off - bob_y) > 0.05:
			_last_sprite_y_off = bob_y
			sprite.position.y = bob_y


func _face_player(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		return
	var desired := 1 if player.global_position.x >= global_position.x else -1
	if desired != facing_direction:
		facing_direction = desired
		_update_facing()


func _get_fox_active_player() -> Node2D:
	if _cached_player and is_instance_valid(_cached_player) and _cached_player.is_inside_tree():
		if not ("is_alive" in _cached_player) or _cached_player.is_alive:
			return _cached_player
	var p := super._get_active_player()
	if p:
		_cached_player = p
	return p


func _player_in_detection_range(player: Node2D) -> bool:
	if not player or not is_instance_valid(player) or _peace_timer > 0.0:
		return false
	if "is_alive" in player and not player.is_alive:
		return false
	var dx := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)
	return dx <= detection_range and dy <= vertical_aggro_tolerance


func _find_level_scope_root() -> Node:
	var anc := get_parent()
	while anc:
		if anc is NinjaNightmareLevelBase:
			return anc
		anc = anc.get_parent()
	var tree := get_tree()
	if tree and tree.current_scene:
		return tree.current_scene
	return null


func _ensure_hazard_cache() -> void:
	if _hazards_cached:
		return
	_cached_hazard_rects.clear()
	var root := _find_level_scope_root()
	if not root:
		return
	var hazards_root := root.get_node_or_null("Hazards")
	if hazards_root:
		_collect_hazards_into_cache(hazards_root)
	else:
		_collect_hazards_into_cache(root)
	_hazards_cached = true


func _collect_hazards_into_cache(node: Node) -> void:
	if node is NinjaCollapsingPlatform:
		var pnode := (node as Node2D).global_position
		_cached_hazard_rects.append(Rect2(pnode.x - 68.0, pnode.y - 34.0, 136.0, 68.0))
		return
	elif node is NinjaFortressBladeTrap:
		var bpos := (node as Node2D).global_position
		_cached_hazard_rects.append(Rect2(bpos.x - 40.0, bpos.y - 30.0, 80.0, 60.0))
		return
	elif node is NinjaFireVent:
		var vpos := (node as Node2D).global_position
		_cached_hazard_rects.append(Rect2(vpos.x - 38.0, vpos.y - 34.0, 76.0, 68.0))
		return
	elif node is NinjaSwingingBlade:
		var swing := node as NinjaSwingingBlade
		var max_sway := sin(deg_to_rad(clampf(absf(swing.max_swing_angle_deg), 10.0, 72.0))) * swing.chain_length + 34.0
		var top_y := swing.global_position.y - 12.0
		var bot_y := swing.global_position.y + swing.chain_length + 28.0
		_cached_hazard_rects.append(Rect2(swing.global_position.x - max_sway, top_y, max_sway * 2.0, bot_y - top_y))
		return
	elif node is Area2D and (node as Area2D).is_in_group("hazard"):
		var hz := (node as Node2D).global_position
		_cached_hazard_rects.append(Rect2(hz.x - 30.0, hz.y - 28.0, 60.0, 56.0))
		return

	for child in node.get_children():
		_collect_hazards_into_cache(child)


func _is_point_in_cached_hazards(pt: Vector2) -> bool:
	_ensure_hazard_cache()
	for rect in _cached_hazard_rects:
		if rect.has_point(pt):
			return true
	return false


func _has_fox_solid_floor_at(space: PhysicsDirectSpaceState2D, world_x: float, foot_y: float) -> bool:
	_reusable_ray_q.from = Vector2(world_x, foot_y - 10.0)
	_reusable_ray_q.to = Vector2(world_x, foot_y + 18.0)
	var hit := space.intersect_ray(_reusable_ray_q)
	if hit.is_empty():
		return false
	var n: Vector2 = hit.get("normal", Vector2.ZERO)
	if n.y > -0.75:
		return false
	var hy: float = hit.get("position", Vector2(world_x, foot_y)).y
	if absf(hy - foot_y) > 10.0:
		return false
	var col: Object = hit.get("collider")
	if col is Node:
		var cn := col as Node
		if cn.is_in_group("unstable_platforms") or cn.is_in_group("collapsing_platform"):
			return false
		if cn.get_parent() and cn.get_parent() is NinjaCollapsingPlatform:
			return false
	return not _is_point_in_cached_hazards(Vector2(world_x, foot_y))


func _recenter_patrol_anchor_on_current_platform() -> void:
	## Recenters _patrol_center_x cleanly onto safe walkable space of whatever roof/bridge the Fox just landed on.
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if not space:
		_patrol_center_x = global_position.x
		return
	var foot_y := global_position.y + FOOT_OFFSET_Y
	var min_safe := global_position.x
	var max_safe := global_position.x
	var probe := maxf(36.0, patrol_distance)
	var step_fracs: Array[float] = [0.25, 0.50, 0.75, 1.0]
	for step_frac in step_fracs:
		var lx: float = global_position.x - probe * step_frac
		if _has_fox_solid_floor_at(space, lx, foot_y):
			min_safe = lx
		else:
			break
	for step_frac in step_fracs:
		var rx: float = global_position.x + probe * step_frac
		if _has_fox_solid_floor_at(space, rx, foot_y):
			max_safe = rx
		else:
			break
	if max_safe - min_safe >= 24.0:
		_patrol_center_x = (min_safe + max_safe) * 0.5
		if _patrol_dir > 0 and global_position.x >= max_safe - 18.0:
			_patrol_dir = -1
		elif _patrol_dir < 0 and global_position.x <= min_safe + 18.0:
			_patrol_dir = 1
	else:
		_patrol_center_x = global_position.x


func _tick_fox_timers(delta: float) -> bool:
	_peace_timer = maxf(0.0, _peace_timer - delta)
	_throw_cooldown_timer = maxf(0.0, _throw_cooldown_timer - delta)
	_turn_lock_timer = maxf(0.0, _turn_lock_timer - delta)

	var on_floor_now := is_on_floor()
	var actively_airborne := (current_state == FoxState.AIRBORNE) or (_shot_origin_airborne and (current_state == FoxState.CHARGE or current_state == FoxState.FIRE))
	if not on_floor_now or actively_airborne:
		velocity.y += _gravity * delta
		_airborne_elapsed += delta
	else:
		_airborne_elapsed = 0.0
		velocity.y = 0.0
		_safe_anchor_tick_accum += delta
		if _safe_anchor_tick_accum >= 0.25:
			_safe_anchor_tick_accum = 0.0
			var space := get_world_2d().direct_space_state if get_world_2d() else null
			if space:
				var foot_y := global_position.y + FOOT_OFFSET_Y
				if (
					_has_fox_solid_floor_at(space, global_position.x - 14.0, foot_y)
					and _has_fox_solid_floor_at(space, global_position.x, foot_y)
					and _has_fox_solid_floor_at(space, global_position.x + 14.0, foot_y)
				):
					_last_safe_rooftop_pos = global_position

	_was_on_floor = on_floor_now
	return on_floor_now


func is_landing_position_safe(landing_pos: Vector2) -> bool:
	if landing_pos.x < 64.0 or landing_pos.y > 515.0 or landing_pos.y < 60.0:
		return false
	var foot_y := landing_pos.y + FOOT_OFFSET_Y
	if _is_point_in_cached_hazards(Vector2(landing_pos.x, foot_y)):
		return false

	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if space == null:
		return false

	for dx in [-13.0, 0.0, 13.0]:
		_reusable_ray_q.from = Vector2(landing_pos.x + dx, foot_y - 12.0)
		_reusable_ray_q.to = Vector2(landing_pos.x + dx, foot_y + 10.0)
		var hit := space.intersect_ray(_reusable_ray_q)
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

	_reusable_ray_q.from = landing_pos
	_reusable_ray_q.to = Vector2(landing_pos.x, landing_pos.y - 26.0)
	if not space.intersect_ray(_reusable_ray_q).is_empty():
		return false

	return true


func _can_move_dir_safely(dir: int) -> bool:
	if dir == 0:
		return false
	var step_foot_y := global_position.y + FOOT_OFFSET_Y
	if _is_point_in_cached_hazards(Vector2(global_position.x + float(dir) * 26.0, step_foot_y)):
		return false
	if ledge_check and is_instance_valid(ledge_check):
		var old_x := ledge_check.position.x
		var old_y := ledge_check.position.y
		ledge_check.position = Vector2(14.0 * float(dir), 11.0)
		ledge_check.force_raycast_update()
		var ok := ledge_check.is_colliding()
		ledge_check.position = Vector2(old_x, old_y)
		if not ok:
			return false
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if space:
		return _has_fox_solid_floor_at(space, global_position.x + float(dir) * 20.0, step_foot_y)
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

	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if space and _reusable_shape_q:
		var steps := 9
		for i in range(2, steps):
			var frac := float(i) / float(steps)
			var t := total_t * frac
			var pt := Vector2(
				global_position.x + vx * t,
				global_position.y + vy0 * t + 0.5 * _gravity * t * t
			)
			if pt.y + FOOT_OFFSET_Y < target_pos.y + FOOT_OFFSET_Y - 2.0 and absf(pt.x - global_position.x) > 8.0:
				_reusable_shape_q.transform = Transform2D(0.0, pt + Vector2(0.0, 2.0))
				if not space.intersect_shape(_reusable_shape_q, 1).is_empty():
					return {}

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

	var level_node := get_parent().get_parent() if get_parent() else null
	var arena_max_x: float = float(level_node.get("camera_limit_right")) - 48.0 if (level_node and "camera_limit_right" in level_node) else 4840.0
	var candidates: Array[Vector2] = []
	for ox: float in CANDIDATE_X_OFFSETS:
		var cx := global_position.x + ox
		if cx < 72.0 or cx > arena_max_x:
			continue
		for scan_top in [maxf(40.0, global_position.y - 165.0), global_position.y - 16.0]:
			_reusable_ray_q.from = Vector2(cx, scan_top)
			_reusable_ray_q.to = Vector2(cx, minf(518.0, global_position.y + 195.0))
			var hit := space.intersect_ray(_reusable_ray_q)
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

	var ppos := player.global_position if player and is_instance_valid(player) else global_position
	var cur_dist := absf(ppos.x - global_position.x)
	var parent_enemies := get_parent()
	var scored: Array[Dictionary] = []

	for cand in candidates:
		if _is_point_in_cached_hazards(Vector2(cand.x, cand.y + FOOT_OFFSET_Y)):
			continue
		if player and absf(cand.x - ppos.x) < 76.0 and absf(cand.y - ppos.y) < 42.0:
			continue

		var new_dist := absf(ppos.x - cand.x)
		var height_diff := absf(cand.y - global_position.y)
		var crowd_pen := 0.0
		if parent_enemies:
			for ally in parent_enemies.get_children():
				if ally != self and ally is NinjaEnemySmallFox and not ally.is_dead:
					if (ally as Node2D).global_position.distance_to(cand) < 44.0:
						crowd_pen = 70.0
						break

		var score := 0.0
		match mode:
			"toward":
				if new_dist >= cur_dist - 24.0:
					continue
				score = (cur_dist - new_dist) * 1.4 - absf(cand.y - ppos.y) * 0.45 - crowd_pen
				if new_dist >= 110.0 and new_dist <= 230.0:
					score += 60.0
			"away":
				if new_dist <= cur_dist + 26.0:
					continue
				score = (new_dist - cur_dist) * 1.3 + (28.0 if height_diff > 24.0 else 0.0) - crowd_pen
			"platform_hop":
				if height_diff < 22.0 and absf(cand.x - global_position.x) < 110.0:
					continue
				score = height_diff * 1.25 + (45.0 if new_dist <= 340.0 else -80.0) - crowd_pen
			_:
				score = -absf(new_dist - 180.0) - crowd_pen

		scored.append({"cand": cand, "score": score})

	if scored.is_empty():
		return {}

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])

	for item in scored:
		var cand: Vector2 = item["cand"]
		if not is_landing_position_safe(cand):
			continue
		var arc := _solve_fox_ballistic_jump(cand)
		if not arc.is_empty():
			arc["kind"] = mode
			return arc

	return {}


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
	_state_timer = maxf(0.24, dur)
	_sync_mouth_vfx(false, 0.0)
	_apply_pose(_tex_idle, 0.0)
	fox_state_changed.emit(current_state)


func _enter_jump_windup() -> void:
	current_state = FoxState.JUMP_WINDUP
	_state_timer = fox_windup_duration
	velocity = Vector2.ZERO
	_sync_mouth_vfx(false, 0.0)
	_apply_pose(_tex_land, 0.0)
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
	_apply_pose(_tex_jump, 0.0)
	fox_state_changed.emit(current_state)
	fox_jump_launched.emit(self, _planned_jump_kind, _fox_jump_target)


func _enter_land() -> void:
	current_state = FoxState.LAND
	_state_timer = land_duration
	velocity.x = 0.0
	_recenter_patrol_anchor_on_current_platform()
	_sync_mouth_vfx(false, 0.0)
	_apply_pose(_tex_land, 0.0)
	fox_state_changed.emit(current_state)


func _enter_charge(player: Node2D, airborne: bool = false) -> void:
	current_state = FoxState.CHARGE
	_shot_origin_airborne = airborne
	_state_timer = air_charge_duration if airborne else charge_duration
	_charge_pulse = 0.0
	_shot_fired_this_cycle = false
	_shots_fired_in_volley = 0
	_volley_delay_timer = 0.0
	_second_shot_recharge_mode = false
	if not airborne:
		velocity.x = 0.0
	_face_player(player)
	_apply_pose(_tex_charge, 0.0)
	_sync_mouth_vfx(true, 0.0)
	fox_state_changed.emit(current_state)
	fox_charge_started.emit(self, airborne)


func _enter_fire(player: Node2D) -> void:
	current_state = FoxState.FIRE
	if is_on_floor():
		velocity.x = 0.0
	_fire_volley_shot(player)
	fox_state_changed.emit(current_state)


func _fire_volley_shot(player: Node2D) -> void:
	_face_player(player)
	var target_shots := maxi(1, fireballs_per_attack)
	var variant := _shots_fired_in_volley
	_shots_fired_in_volley += 1
	_spawn_single_crimson_orb(player, variant)

	if _shots_fired_in_volley < target_shots:
		_shot_fired_this_cycle = false
		_second_shot_recharge_mode = true
		var next_gap := third_fireball_delay if (_shots_fired_in_volley >= 2 and third_fireball_delay > 0.0) else second_fireball_delay
		_state_timer = maxf(0.18, next_gap)
		_volley_delay_timer = 0.08
		_apply_pose(_tex_fire, 0.0)
		_sync_mouth_vfx(false, 0.0)
	else:
		_shot_fired_this_cycle = true
		_second_shot_recharge_mode = false
		_state_timer = fire_duration
		_apply_pose(_tex_fire, 0.0)
		_sync_mouth_vfx(false, 0.0)


func _enter_recover() -> void:
	current_state = FoxState.RECOVER
	_state_timer = recover_duration
	_second_shot_recharge_mode = false
	velocity.x = 0.0
	_attack_cooldown_timer = attack_cooldown_duration
	_sync_mouth_vfx(false, 0.0)
	_apply_pose(_tex_idle, 0.0)
	fox_state_changed.emit(current_state)


func _spawn_single_crimson_orb(player: Node2D, orb_variant: int = 0) -> Area2D:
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
	if orb.has_method("set_fireball_variant"):
		orb.set_fireball_variant(orb_variant)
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


func _reverse_patrol_smoothly() -> void:
	_patrol_dir = -_patrol_dir
	_turn_pause_timer = turn_pause_duration
	total_patrol_turns += 1
	if facing_direction != _patrol_dir:
		facing_direction = _patrol_dir
		_update_facing()


func _should_jump_this_cycle() -> bool:
	_decision_cycle_count += 1
	var roll := float(((_decision_cycle_count * 13 + _rng_seed_val * 3) % 100)) / 100.0
	return roll < clampf(jump_aggressiveness, 0.0, 1.0)


func _choose_combat_decision(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		_enter_patrol(_next_patrol_duration())
		return
	var dist := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)

	# 1) Too close -> prioritize leaping away cleanly to maintain ranged combat distance
	if dist < retreat_distance and _fox_jump_cd <= 0.0 and can_jump_platforms:
		var retreat_arc := find_valid_fox_jump("away", player)
		if not retreat_arc.is_empty():
			trigger_fox_jump(retreat_arc, "away")
			return
		_fox_jump_cd = 0.35

	# 2) Farther, elevation gap, or scheduled repositioning leap -> jump toward or across platforms
	var want_jump := (dist > 275.0 or dy > 58.0 or _should_jump_this_cycle())
	if want_jump and _fox_jump_cd <= 0.0 and can_jump_platforms:
		var mode := "toward" if dist > 235.0 else "platform_hop"
		var arc := find_valid_fox_jump(mode, player)
		if not arc.is_empty():
			trigger_fox_jump(arc, mode)
			return
		_fox_jump_cd = 0.35

	# 3) Attack with single Crimson Orb when cooldown is ready
	if _attack_cooldown_timer <= 0.0:
		_enter_charge(player, false)
		return

	# 4) Keep prowling smoothly until next opportunity
	_enter_patrol(_next_patrol_duration())


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var player := _get_fox_active_player()

	# Off-screen grounded patrol sleep: foxes far outside active camera corridor pause patrol physics
	# while keeping readiness; wake cleanly well outside detection_range.
	if current_state == FoxState.PATROL and is_on_floor() and player != null:
		if absf(player.global_position.x - global_position.x) > ACTIVE_ENGAGE_WAKE_X:
			_peace_timer = maxf(0.0, _peace_timer - delta)
			_state_timer = maxf(0.0, _state_timer - delta)
			_fox_jump_cd = maxf(0.0, _fox_jump_cd - delta)
			_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
			velocity.x = 0.0
			_apply_pose(_tex_idle, 0.0)
			return

	var on_floor_now := _tick_fox_timers(delta)
	_state_timer = maxf(0.0, _state_timer - delta)
	_fox_jump_cd = maxf(0.0, _fox_jump_cd - delta)
	_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	var in_range := _player_in_detection_range(player)

	match current_state:
		FoxState.PATROL:
			if _patrol_dir == 0:
				_patrol_dir = -1

			if _turn_pause_timer > 0.0:
				_turn_pause_timer = maxf(0.0, _turn_pause_timer - delta)
				velocity.x = 0.0
				_apply_pose(_tex_idle, 0.0)
			elif on_floor_now:
				if direction_variation_enabled:
					_variation_timer -= delta
					if _variation_timer <= 0.0:
						_variation_timer = clampf(patrol_duration_min * 1.15, 0.34, 0.72) + float((_decision_cycle_count + _rng_seed_val) % 4) * 0.14
						if _can_move_dir_safely(-_patrol_dir):
							_reverse_patrol_smoothly()

				var off := global_position.x - _patrol_center_x
				var hit_bound := (off >= patrol_distance and _patrol_dir > 0) or (off <= -patrol_distance and _patrol_dir < 0)
				if hit_bound or is_on_wall():
					if _can_move_dir_safely(-_patrol_dir):
						_reverse_patrol_smoothly()
						velocity.x = 0.0
						_apply_pose(_tex_idle, 0.0)
					else:
						velocity.x = 0.0
						_apply_pose(_tex_idle, 0.0)
				elif _can_move_dir_safely(_patrol_dir):
					velocity.x = float(_patrol_dir) * patrol_speed
					if facing_direction != _patrol_dir:
						facing_direction = _patrol_dir
						_update_facing()
					_walk_timer += delta
					var anim_step := clampf(9.6 / maxf(40.0, patrol_speed), 0.075, 0.12)
					if _walk_timer >= anim_step:
						_walk_timer = 0.0
						_walk_frame = 2 if _walk_frame == 1 else 1
					_apply_pose(_tex_walk2 if _walk_frame == 2 else _tex_walk1, -1.0 if _walk_frame == 1 else 0.0)
				elif _can_move_dir_safely(-_patrol_dir):
					_reverse_patrol_smoothly()
					velocity.x = 0.0
					_apply_pose(_tex_idle, 0.0)
				else:
					# Fallback for ultra-narrow perch: jump off safely rather than standing frozen
					velocity.x = 0.0
					_apply_pose(_tex_idle, 0.0)
					if can_jump_platforms and _fox_jump_cd <= 0.0:
						var escape_arc := find_valid_fox_jump("platform_hop", player)
						if not escape_arc.is_empty():
							trigger_fox_jump(escape_arc, "platform_hop")
							move_and_slide()
							return
			else:
				velocity.x = 0.0
				_apply_pose(_tex_idle, 0.0)

			if _state_timer <= 0.0:
				if in_range:
					_choose_combat_decision(player)
				else:
					_enter_patrol(_next_patrol_duration())

			move_and_slide()
			_check_and_recover_from_unexpected_fall()

		FoxState.JUMP_WINDUP:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_launch_airborne_jump()
			else:
				move_and_slide()

		FoxState.AIRBORNE:
			_fox_airborne_elapsed += delta
			move_and_slide()

			if global_position.y > 540.0:
				_check_and_recover_from_unexpected_fall()
				return

			if is_on_floor() and _fox_airborne_elapsed > 0.06:
				_enter_land()
				return
			if _fox_airborne_elapsed > 2.8:
				_enter_patrol(_next_patrol_duration())
				return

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
			move_and_slide()
			if _state_timer <= 0.0:
				if in_range and _attack_cooldown_timer <= 0.0:
					_enter_charge(player, false)
				else:
					_enter_patrol(_next_patrol_duration())

		FoxState.CHARGE:
			_charge_pulse += delta
			_sync_mouth_vfx(true, _charge_pulse)
			if _shot_origin_airborne and not is_on_floor():
				move_and_slide()
				if global_position.y > 540.0:
					_check_and_recover_from_unexpected_fall()
					return
			else:
				velocity.x = 0.0
				move_and_slide()

			if _state_timer <= 0.0:
				_enter_fire(player)

		FoxState.FIRE:
			if _shot_origin_airborne and not is_on_floor():
				move_and_slide()
				if global_position.y > 540.0:
					_check_and_recover_from_unexpected_fall()
					return
			else:
				if is_on_floor():
					_shot_origin_airborne = false
				velocity.x = 0.0
				move_and_slide()

			if _second_shot_recharge_mode:
				_volley_delay_timer -= delta
				if _volley_delay_timer <= 0.0:
					_face_player(player)
					_apply_pose(_tex_charge, 0.0)
					_charge_pulse += delta * 1.45
					_sync_mouth_vfx(true, _charge_pulse)

			if _state_timer <= 0.0:
				if _shots_fired_in_volley < maxi(1, fireballs_per_attack):
					_fire_volley_shot(player)
				elif not is_on_floor():
					current_state = FoxState.AIRBORNE
					_attack_cooldown_timer = attack_cooldown_duration
					_apply_pose(_tex_jump, 0.0)
					fox_state_changed.emit(current_state)
				else:
					_enter_recover()

		FoxState.RECOVER:
			velocity.x = 0.0
			move_and_slide()
			if _state_timer <= 0.0:
				# Resume active prowling immediately between attacks (never camp still)
				_enter_patrol(_next_patrol_duration())


func force_state_for_test(target_state: FoxState, player: Node2D = null, airborne: bool = false) -> void:
	match target_state:
		FoxState.PATROL:
			_enter_patrol(_next_patrol_duration())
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
