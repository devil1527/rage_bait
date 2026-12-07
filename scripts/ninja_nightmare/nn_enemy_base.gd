class_name NinjaEnemyBase
extends CharacterBody2D

## Base enemy controller for Ninja Nightmare (Stage 1: Moonlit Rooftops).
## Enforces shuriken-only combat (zero swords), strict grounded edge containment
## (cannot walk off roofs or into hazards), full-hitbox obstacle-clear ballistic jump
## planning (never leaps into walls, ceilings, or unreachable gaps), airborne & grounded
## shuriken throwing with telegraphs, and last-resort safe rooftop fall recovery.

signal eliminated(enemy: NinjaEnemyBase)
signal shuriken_thrown(proj: Area2D)
signal fallback_recovered(enemy: NinjaEnemyBase, recovery_pos: Vector2)

const ENEMY_SHURIKEN_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_enemy_shuriken.tscn")

@export var max_health: int = 1
@export var gravity: float = 1120.0
@export var detection_range: float = 360.0
@export var facing_direction: int = -1

# Combat parameters (shared shuriken system across all archetypes)
@export var throw_enabled: bool = true
@export var throw_cooldown: float = 2.0
@export var throw_windup_duration: float = 0.38
@export var shuriken_speed: float = 240.0
@export var vertical_aggro_tolerance: float = 145.0
@export var allow_diagonal_aim: bool = false
@export var max_diagonal_deg: float = 34.0
@export var allow_airborne_throw: bool = true
@export var use_custom_combat_stats: bool = false

# Rooftop jump / navigation parameters
@export var jump_enabled: bool = false
@export var jump_cooldown: float = 2.1
@export var jump_windup_duration: float = 0.24
@export var landing_settle_duration: float = 0.45
@export var max_jump_speed: float = 520.0
@export var max_leap_vx: float = 260.0
@export var max_jump_horizontal_reach: float = 200.0
@export var max_jump_climb_height: float = 112.0
@export var leash_from_spawn: float = 420.0

# Safeguard bounds for last-resort recovery if unexpected physics occur
@export var safe_fall_recovery_y: float = 468.0
@export var max_continuous_air_time: float = 1.85

var current_health: int = 1
var is_dead: bool = false
var recovery_count: int = 0

# Respawn-safe home vs dynamic roof patrol anchor & safe recovery tracking
var _spawn_pos: Vector2 = Vector2.ZERO
var _origin_x: float = 0.0
var _patrol_center_x: float = 0.0
var _last_safe_rooftop_pos: Vector2 = Vector2.ZERO
var _initial_facing: int = -1

var _base_body_layer: int = 16
var _base_body_mask: int = 2
var _base_hurt_layer: int = 16
var _base_hurt_mask: int = 1153

# Shared AI timers & states
var _peace_timer: float = 0.85
var _throw_cooldown_timer: float = 0.9
var _throw_windup_timer: float = 0.0
var _is_throw_winding_up: bool = false
var _queued_aim_dir: Vector2 = Vector2.LEFT

var _jump_cooldown_timer: float = 1.1
var _jump_windup_timer: float = 0.0
var _is_jump_winding_up: bool = false
var _is_airborne_jump: bool = false
var _landing_settle_timer: float = 0.0
var _was_on_floor: bool = true
var _airborne_elapsed: float = 0.0
var _planned_jump_vel: Vector2 = Vector2.ZERO
var _planned_jump_target: Vector2 = Vector2.ZERO
var _planned_jump_dir: int = -1
var _turn_lock_timer: float = 0.0

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D")
@onready var hurtbox: Area2D = get_node_or_null("Hurtbox")
@onready var hurtbox_col: CollisionShape2D = get_node_or_null("Hurtbox/CollisionShape2D")
@onready var alert_icon: Label = get_node_or_null("AlertIcon")
@onready var muzzle_pos: Marker2D = get_node_or_null("MuzzlePos")
@onready var ledge_check: RayCast2D = get_node_or_null("LedgeCheck")


func _ready() -> void:
	add_to_group("enemies")
	floor_snap_length = 8.0
	floor_stop_on_slope = true
	_spawn_pos = global_position
	_origin_x = global_position.x
	_patrol_center_x = global_position.x
	_last_safe_rooftop_pos = global_position
	_initial_facing = facing_direction
	_base_body_layer = collision_layer
	_base_body_mask = collision_mask
	if hurtbox:
		_base_hurt_layer = hurtbox.collision_layer
		_base_hurt_mask = hurtbox.collision_mask
	current_health = max_health
	recovery_count = 0
	_reset_shared_ai_state(0.85)
	_update_facing()


func _reset_shared_ai_state(peace_seconds: float) -> void:
	_peace_timer = peace_seconds
	_throw_cooldown_timer = 0.75 + randf_range(0.0, 0.35)
	_throw_windup_timer = 0.0
	_is_throw_winding_up = false
	_jump_cooldown_timer = 1.0 + randf_range(0.0, 0.4)
	_jump_windup_timer = 0.0
	_is_jump_winding_up = false
	_is_airborne_jump = false
	_landing_settle_timer = 0.0
	_was_on_floor = true
	_airborne_elapsed = 0.0
	_turn_lock_timer = 0.0
	_patrol_center_x = global_position.x
	if alert_icon:
		alert_icon.visible = false


func _get_active_player() -> Node2D:
	var tree := get_tree()
	if not tree:
		return null
	var players := tree.get_nodes_in_group("player")
	for p in players:
		if is_instance_valid(p) and p is Node2D and p.is_inside_tree():
			if "is_alive" in p and p.is_alive:
				return p
	return null


func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction < 0)
	if muzzle_pos:
		muzzle_pos.position.x = 18.0 * facing_direction
	if ledge_check:
		ledge_check.position.x = 14.0 * facing_direction


func _turn_around(force: bool = false) -> void:
	if not force and _turn_lock_timer > 0.0:
		return
	facing_direction = -facing_direction
	_turn_lock_timer = 0.16
	_update_facing()


func _tick_shared_timers(delta: float) -> bool:
	## Updates timers, records validated grounded anchors, and snaps airborne transitions.
	_peace_timer = maxf(0.0, _peace_timer - delta)
	_throw_cooldown_timer = maxf(0.0, _throw_cooldown_timer - delta)
	_jump_cooldown_timer = maxf(0.0, _jump_cooldown_timer - delta)
	_landing_settle_timer = maxf(0.0, _landing_settle_timer - delta)
	_turn_lock_timer = maxf(0.0, _turn_lock_timer - delta)

	var on_floor_now := is_on_floor()
	if not on_floor_now:
		velocity.y += gravity * delta
		_airborne_elapsed += delta
	else:
		_airborne_elapsed = 0.0
		if _is_airborne_jump and not _was_on_floor:
			_is_airborne_jump = false
			_landing_settle_timer = landing_settle_duration
			_jump_cooldown_timer = jump_cooldown
			velocity.x = 0.0
			_update_safe_patrol_anchor_on_current_roof()
		velocity.y = 0.0

		var space := get_world_2d().direct_space_state if get_world_2d() else null
		if space and _has_standing_margin(space, global_position + Vector2(0.0, 17.0), 16.0):
			_last_safe_rooftop_pos = global_position

	_was_on_floor = on_floor_now
	return on_floor_now


func _update_safe_patrol_anchor_on_current_roof() -> void:
	## Recenters dynamic patrol anchor away from immediate drop-off edges upon landing.
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if not space:
		_patrol_center_x = global_position.x
		return
	var foot_y := global_position.y + 17.0
	var left_clear := _has_walkable_floor_at(space, global_position.x - 28.0, foot_y)
	var right_clear := _has_walkable_floor_at(space, global_position.x + 28.0, foot_y)
	if not left_clear and right_clear:
		_patrol_center_x = global_position.x + 28.0
	elif not right_clear and left_clear:
		_patrol_center_x = global_position.x - 28.0
	else:
		_patrol_center_x = global_position.x


func _has_walkable_floor_at(space: PhysicsDirectSpaceState2D, world_x: float, foot_y: float) -> bool:
	var hit := space.intersect_ray(
		PhysicsRayQueryParameters2D.create(Vector2(world_x, foot_y - 10.0), Vector2(world_x, foot_y + 18.0), 2)
	)
	if hit.is_empty():
		return false
	var n: Vector2 = hit.get("normal", Vector2.ZERO)
	if n.y > -0.75:
		return false
	var hy: float = hit.get("position", Vector2(world_x, foot_y)).y
	if absf(hy - foot_y) > 10.0:
		return false

	var hz := PhysicsShapeQueryParameters2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20.0, 24.0)
	hz.shape = rect
	hz.transform = Transform2D(0.0, Vector2(world_x, foot_y - 12.0))
	hz.collision_mask = 4
	hz.collide_with_areas = true
	hz.collide_with_bodies = false
	if not space.intersect_shape(hz, 1).is_empty():
		return false
	return true


func _has_standing_margin(space: PhysicsDirectSpaceState2D, foot_pos: Vector2, half_span: float) -> bool:
	for dx in [-half_span, 0.0, half_span]:
		if not _has_walkable_floor_at(space, foot_pos.x + dx, foot_pos.y):
			return false
	return true


func _can_step_in_direction(dir: int) -> bool:
	if dir == 0:
		return false
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if not space:
		return true
	var foot_y := global_position.y + 17.0
	# Require safe floor both 14px and 20px ahead so no walk momentum can slip over an edge or into spikes
	return _has_walkable_floor_at(space, global_position.x + float(dir) * 14.0, foot_y) and _has_walkable_floor_at(space, global_position.x + float(dir) * 20.0, foot_y)


func _enforce_grounded_rooftop_containment(delta: float) -> void:
	## Hard safety guard executed right before move_and_slide(): when grounded and NOT
	## launching a planned jump, forbids any horizontal velocity moving off a ledge or into spikes.
	if _is_airborne_jump or not is_on_floor():
		return
	if absf(velocity.x) <= 0.1:
		return
	var move_dir := 1 if velocity.x > 0.0 else -1
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if not space:
		return
	var next_step_dist := absf(velocity.x) * delta + 16.0
	var foot_y := global_position.y + 17.0
	if not _has_walkable_floor_at(space, global_position.x + float(move_dir) * 14.0, foot_y) or not _has_walkable_floor_at(space, global_position.x + float(move_dir) * next_step_dist, foot_y):
		velocity.x = 0.0


func _check_and_recover_from_unexpected_fall() -> void:
	## Last-resort safeguard if unexpected physics ever puts a living enemy below rooftops
	## or falling indefinitely in an alley gap: restores safely onto valid rooftop away from player.
	if is_dead:
		return
	var fell_below_roofs := global_position.y > safe_fall_recovery_y
	var fell_too_long := not is_on_floor() and _airborne_elapsed > max_continuous_air_time
	if not fell_below_roofs and not fell_too_long:
		return

	var recovery_pos := _select_safe_recovery_position()
	global_position = recovery_pos
	velocity = Vector2.ZERO
	_is_airborne_jump = false
	_is_jump_winding_up = false
	_is_throw_winding_up = false
	_throw_windup_timer = 0.0
	_jump_windup_timer = 0.0
	_airborne_elapsed = 0.0
	_landing_settle_timer = landing_settle_duration
	_jump_cooldown_timer = jump_cooldown
	_peace_timer = maxf(_peace_timer, 1.0)
	_patrol_center_x = recovery_pos.x
	recovery_count += 1
	if alert_icon:
		alert_icon.visible = false
	_update_facing()
	if sprite:
		sprite.modulate = Color(1.0, 1.0, 1.0, 0.3)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate:a", 1.0, 0.22)
	fallback_recovered.emit(self, recovery_pos)


func _select_safe_recovery_position() -> Vector2:
	var player := _get_active_player()
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	var candidates: Array[Vector2] = []
	if _last_safe_rooftop_pos != Vector2.ZERO:
		candidates.append(_last_safe_rooftop_pos)
	candidates.append(_spawn_pos)

	for cand in candidates:
		if player and cand.distance_to(player.global_position) < 76.0:
			continue
		if not space or _has_safe_landing_deck(space, cand + Vector2(0.0, 17.0)):
			return cand

	# Fallback even if near player: keep enemy inside playable level on spawn anchor with full peace delay
	return _spawn_pos


func _process_shuriken_combat(delta: float, player: Node2D) -> void:
	if not throw_enabled or _peace_timer > 0.0:
		return
	if not player:
		if _is_throw_winding_up:
			_cancel_throw_windup()
		return

	if not allow_airborne_throw and not is_on_floor() and not _is_throw_winding_up:
		return

	var diff: Vector2 = player.global_position - global_position
	var in_range := absf(diff.x) <= detection_range and absf(diff.y) <= vertical_aggro_tolerance

	if _is_throw_winding_up:
		_throw_windup_timer -= delta
		if _throw_windup_timer <= 0.0:
			_fire_enemy_shuriken(_queued_aim_dir)
		return

	if not in_range or _throw_cooldown_timer > 0.0 or _is_jump_winding_up:
		return

	var aim_dir := _compute_aim_direction(player)
	if aim_dir == Vector2.ZERO:
		return
	if not _has_clear_throw_corridor(aim_dir):
		return

	var desired_dir := 1 if diff.x >= 0.0 else -1
	if desired_dir != facing_direction and not _is_airborne_jump:
		facing_direction = desired_dir
		_update_facing()

	_queued_aim_dir = aim_dir
	_is_throw_winding_up = true
	_throw_windup_timer = throw_windup_duration
	if alert_icon:
		alert_icon.visible = true


func _compute_aim_direction(player: Node2D) -> Vector2:
	var diff := player.global_position - global_position
	var horiz_dir := 1.0 if diff.x >= 0.0 else -1.0
	if not allow_diagonal_aim or absf(diff.x) < 28.0:
		return Vector2(horiz_dir, 0.0)

	var angle_rad := atan2(diff.y, absf(diff.x))
	var max_rad := deg_to_rad(max_diagonal_deg)
	var clamped_rad := clampf(angle_rad, -max_rad, max_rad)
	return Vector2(cos(clamped_rad) * horiz_dir, sin(clamped_rad)).normalized()


func _get_throw_origin() -> Vector2:
	return global_position + Vector2(0.0, -4.0)


func _has_clear_throw_corridor(aim_dir: Vector2) -> bool:
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if not space:
		return true
	var horiz := 1.0 if aim_dir.x >= 0.0 else -1.0
	var shoulder := _get_throw_origin()
	var spawn_world := shoulder + Vector2(18.0 * horiz, 0.0)
	var wall_check := PhysicsRayQueryParameters2D.create(shoulder, spawn_world + aim_dir * 20.0, 2)
	var hit := space.intersect_ray(wall_check)
	return hit.is_empty()


func _cancel_throw_windup() -> void:
	_is_throw_winding_up = false
	_throw_windup_timer = 0.0
	if alert_icon and not _is_jump_winding_up:
		alert_icon.visible = false


func _fire_enemy_shuriken(aim_dir: Vector2) -> Area2D:
	_is_throw_winding_up = false
	_throw_windup_timer = 0.0
	_throw_cooldown_timer = throw_cooldown
	if alert_icon and not _is_jump_winding_up:
		alert_icon.visible = false

	if is_dead or not ENEMY_SHURIKEN_SCENE or not get_parent():
		return null

	var horiz := 1 if aim_dir.x >= 0.0 else -1
	if not _is_airborne_jump:
		facing_direction = horiz
		_update_facing()

	var spawn_pos: Vector2 = _get_throw_origin() + Vector2(18.0 * horiz, 0.0)
	if not _has_clear_throw_corridor(aim_dir):
		return null

	var proj := ENEMY_SHURIKEN_SCENE.instantiate() as Area2D
	if not proj:
		return null
	if "speed" in proj:
		proj.speed = shuriken_speed
	get_parent().add_child(proj)
	if proj.has_method("setup"):
		proj.setup(aim_dir, spawn_pos)
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")
	shuriken_thrown.emit(proj)
	return proj


func find_valid_rooftop_jump(prefer_dir: int) -> Dictionary:
	## Searches Layer 2 rooftops ahead in prefer_dir (and fallback opposite if needed),
	## verifying complete collision-body landing width & unobstructed parabolic trajectory.
	if not jump_enabled or not is_on_floor() or _is_airborne_jump or _is_jump_winding_up or _is_throw_winding_up or _landing_settle_timer > 0.0 or _jump_cooldown_timer > 0.0:
		return {}

	var dirs := [prefer_dir, -prefer_dir]
	for d in dirs:
		if d == 0:
			continue
		var plan := _search_rooftop_jumps_in_dir(d)
		if not plan.is_empty():
			return plan
	return {}


func _search_rooftop_jumps_in_dir(dir: int) -> Dictionary:
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if not space:
		return {}

	var foot_pos := global_position + Vector2(0.0, 17.0)
	var probe_dists: Array[float] = [64.0, 96.0, 128.0, 160.0, 188.0]
	var scan_tops: Array[float] = [-135.0, -75.0, -24.0, 14.0]
	var best_plan := {}
	var best_score := -INF

	var active_player := _get_active_player()

	for dist in probe_dists:
		if dist > max_jump_horizontal_reach:
			continue
		var target_x: float = foot_pos.x + float(dir) * dist
		if absf(target_x - _origin_x) > leash_from_spawn:
			continue

		var seen_ys: Array[float] = []
		for top_off in scan_tops:
			var ray_start := Vector2(target_x, foot_pos.y + top_off)
			var ray_end := Vector2(target_x, minf(455.0, foot_pos.y + top_off + 150.0))
			var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(ray_start, ray_end, 2))
			if hit.is_empty():
				continue
			var normal: Vector2 = hit.get("normal", Vector2.ZERO)
			if normal.y > -0.75:
				continue
			var hit_pos: Vector2 = hit.get("position", Vector2.ZERO)

			var already_tested := false
			for sy in seen_ys:
				if absf(sy - hit_pos.y) < 10.0:
					already_tested = true
					break
			if already_tested:
				continue
			seen_ys.append(hit_pos.y)

			var rise_up := foot_pos.y - hit_pos.y
			if rise_up > max_jump_climb_height or rise_up < -140.0:
				continue
			if absf(hit_pos.x - foot_pos.x) < 42.0 and absf(rise_up) < 16.0:
				continue
			if absf(rise_up) < 16.0 and not _has_gap_or_hazard_between(space, foot_pos, hit_pos):
				continue
			if not _has_safe_landing_deck(space, hit_pos):
				continue

			var vel := _solve_ballistic_jump(foot_pos, hit_pos)
			if vel == Vector2.ZERO:
				continue
			if not _is_arc_clear(space, foot_pos, hit_pos, vel):
				continue

			var score := dist * 0.4
			if active_player:
				var after_dist := absf(active_player.global_position.x - hit_pos.x) + absf(active_player.global_position.y - (hit_pos.y - 17.0)) * 0.8
				var cur_dist := absf(active_player.global_position.x - global_position.x) + absf(active_player.global_position.y - global_position.y) * 0.8
				score += (cur_dist - after_dist) * 1.6
			if absf(rise_up) > 22.0:
				score += 24.0

			if score > best_score:
				best_score = score
				best_plan = {
					"velocity": vel,
					"target": hit_pos,
					"dir": dir,
					"score": score,
				}
	return best_plan


func _has_gap_or_hazard_between(space: PhysicsDirectSpaceState2D, start_foot: Vector2, target_foot: Vector2) -> bool:
	var min_x := minf(start_foot.x, target_foot.x) + 18.0
	var max_x := maxf(start_foot.x, target_foot.x) - 18.0
	if max_x <= min_x:
		return false
	for frac in [0.3, 0.5, 0.7]:
		var mx := lerpf(min_x, max_x, frac)
		var g_hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(mx, start_foot.y - 6.0), Vector2(mx, start_foot.y + 18.0), 2))
		if g_hit.is_empty():
			return true
		var h_query := PhysicsShapeQueryParameters2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(22.0, 22.0)
		h_query.shape = rect
		h_query.transform = Transform2D(0.0, Vector2(mx, start_foot.y - 10.0))
		h_query.collision_mask = 4
		h_query.collide_with_areas = true
		h_query.collide_with_bodies = false
		if not space.intersect_shape(h_query, 1).is_empty():
			return true
	return false


func _has_safe_landing_deck(space: PhysicsDirectSpaceState2D, surface_pos: Vector2) -> bool:
	# Verify continuous flat roof surface across 32px standing width (full 18px body + 7px margin each side)
	for dx in [-16.0, -8.0, 0.0, 8.0, 16.0]:
		var s_check := PhysicsRayQueryParameters2D.create(
			Vector2(surface_pos.x + dx, surface_pos.y - 8.0),
			Vector2(surface_pos.x + dx, surface_pos.y + 12.0),
			2
		)
		var sh := space.intersect_ray(s_check)
		if sh.is_empty():
			return false
		var n: Vector2 = sh.get("normal", Vector2.ZERO)
		if n.y > -0.75:
			return false
		if absf(sh.get("position", surface_pos).y - surface_pos.y) > 5.0:
			return false

	# Verify full inflated collision body headroom (22x32) free of Layer 2 walls and Layer 4 spikes
	var body_box := RectangleShape2D.new()
	body_box.size = Vector2(22.0, 30.0)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body_box
	query.transform = Transform2D(0.0, Vector2(surface_pos.x, surface_pos.y - 18.0))
	query.collision_mask = 2
	query.collide_with_bodies = true
	query.collide_with_areas = false
	if not space.intersect_shape(query, 1).is_empty():
		return false

	var hazard_box := RectangleShape2D.new()
	hazard_box.size = Vector2(36.0, 28.0)
	query.shape = hazard_box
	query.collision_mask = 4
	query.collide_with_areas = true
	if not space.intersect_shape(query, 1).is_empty():
		return false

	return true


func _solve_ballistic_jump(start_foot: Vector2, target_foot: Vector2) -> Vector2:
	var dy := target_foot.y - start_foot.y
	var min_roof_y := minf(start_foot.y, target_foot.y)
	# Generous vertical clearance on climbs keeps lower feet above roof corners
	var apex_clearance := 46.0 if absf(dy) <= 18.0 else (38.0 if dy < 0.0 else 36.0)
	var apex_y := min_roof_y - apex_clearance
	var rise := maxf(28.0, start_foot.y - apex_y)
	var vy := -sqrt(2.0 * gravity * rise)
	if absf(vy) > max_jump_speed:
		return Vector2.ZERO

	var t_up := -vy / gravity
	var fall := maxf(10.0, target_foot.y - apex_y)
	var t_down := sqrt(2.0 * fall / gravity)
	var t_total := t_up + t_down
	if t_total <= 0.12:
		return Vector2.ZERO

	var vx := (target_foot.x - start_foot.x) / t_total
	if absf(vx) > max_leap_vx:
		return Vector2.ZERO
	return Vector2(vx, vy)


func _is_arc_clear(space: PhysicsDirectSpaceState2D, start_foot: Vector2, target_foot: Vector2, vel: Vector2) -> bool:
	## Sweeps the full enemy collision rectangle along the entire ballistic parabola
	## so head, torso, and feet never clip an overhanging roof lip or building wall.
	var apex_y := start_foot.y - (vel.y * vel.y) / (2.0 * gravity)
	var t_up := -vel.y / gravity
	var t_down := sqrt(2.0 * maxf(10.0, target_foot.y - apex_y) / gravity)
	var t_total := t_up + t_down

	var sweep_shape := RectangleShape2D.new()
	sweep_shape.size = Vector2(20.0, 28.0)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = sweep_shape
	query.collision_mask = 2
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var steps := 11
	for i in range(1, steps + 1):
		var frac := 0.08 + (float(i) / float(steps)) * 0.80
		var t := frac * t_total
		var foot_pt := start_foot + vel * t + Vector2(0.0, 0.5 * gravity * t * t)
		# Node center is at foot_y - 17; CollisionShape2D center is at +2 -> foot_y - 15 (check slightly raised -16.5 for crisp margin)
		query.transform = Transform2D(0.0, foot_pt + Vector2(0.0, -16.5))
		if not space.intersect_shape(query, 1).is_empty():
			return false
	return true


func begin_planned_jump(plan: Dictionary) -> void:
	if plan.is_empty():
		return
	_planned_jump_vel = plan["velocity"]
	_planned_jump_target = plan["target"]
	_planned_jump_dir = int(plan["dir"])
	facing_direction = _planned_jump_dir
	_update_facing()
	_is_jump_winding_up = true
	_jump_windup_timer = jump_windup_duration
	velocity.x = 0.0
	if alert_icon:
		alert_icon.visible = true


func _step_planned_jump_windup(delta: float) -> bool:
	if not _is_jump_winding_up:
		return false
	velocity.x = 0.0
	_jump_windup_timer -= delta
	if _jump_windup_timer <= 0.0:
		_is_jump_winding_up = false
		_is_airborne_jump = true
		velocity = _planned_jump_vel
		if alert_icon and not _is_throw_winding_up:
			alert_icon.visible = false
	return true


func _maintain_airborne_arc(delta: float) -> void:
	if not _is_airborne_jump:
		return
	# Clamp horizontal speed cleanly once reaching target X on descent so enemy lands square on the roof
	var foot_pos := global_position + Vector2(0.0, 17.0)
	var past_target := (_planned_jump_dir * (foot_pos.x - _planned_jump_target.x)) >= -4.0
	if velocity.y > 0.0 and past_target:
		velocity.x = move_toward(velocity.x, 0.0, maxf(240.0, 1800.0 * delta))
	elif is_on_wall():
		velocity.x = 0.0


func _finalize_enemy_movement(delta: float) -> void:
	_enforce_grounded_rooftop_containment(delta)
	move_and_slide()
	_check_and_recover_from_unexpected_fall()


func try_receive_shuriken_hit(damage: int = 1, _hit_part: Node = null) -> int:
	## Return codes: 1 = hit/killed enemy, 0 = blocked by cover/protected armor (stop shuriken), -1 = pass through.
	if is_dead:
		return -1
	take_hit(damage)
	return 1


func take_hit(damage: int = 1) -> void:
	if is_dead:
		return
	current_health -= maxi(1, damage)
	if current_health > 0:
		if AudioManager:
			AudioManager.play_sfx("enemy_hit")
		if sprite:
			sprite.modulate = Color(1.0, 0.4, 0.4, 1.0)
			var tw := create_tween()
			tw.tween_property(sprite, "modulate", Color.WHITE, 0.14)
		return

	is_dead = true
	visible = false
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	if hurtbox:
		hurtbox.collision_layer = 0
		hurtbox.collision_mask = 0
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", true)
	if alert_icon:
		alert_icon.visible = false
	set_physics_process(false)

	if AudioManager:
		AudioManager.play_sfx("enemy_kill")
	eliminated.emit(self)


func reset_alive_after_player_respawn() -> void:
	## Called on living enemies when player revives via rewarded ad so enemies return safely home.
	if is_dead:
		return
	global_position = _spawn_pos
	_origin_x = _spawn_pos.x
	_last_safe_rooftop_pos = _spawn_pos
	velocity = Vector2.ZERO
	facing_direction = _initial_facing
	_reset_shared_ai_state(1.05)
	_update_facing()
	_on_alive_respawn_reset()


func _on_alive_respawn_reset() -> void:
	pass


func reset_full_run() -> void:
	## Full stage retry: restores living enemy cleanly to initial spawn state.
	is_dead = false
	current_health = max_health
	recovery_count = 0
	global_position = _spawn_pos
	_origin_x = _spawn_pos.x
	_last_safe_rooftop_pos = _spawn_pos
	velocity = Vector2.ZERO
	facing_direction = _initial_facing
	visible = true
	collision_layer = _base_body_layer
	collision_mask = _base_body_mask
	if hurtbox:
		hurtbox.collision_layer = _base_hurt_layer
		hurtbox.collision_mask = _base_hurt_mask
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", false)
	if sprite:
		sprite.modulate = Color.WHITE
	set_physics_process(true)
	_reset_shared_ai_state(0.85)
	_update_facing()
	_on_full_run_reset()


func _on_full_run_reset() -> void:
	pass
