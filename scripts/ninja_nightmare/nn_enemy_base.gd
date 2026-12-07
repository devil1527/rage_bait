class_name NinjaEnemyBase
extends CharacterBody2D

## Base enemy controller for Ninja Nightmare (Stage 1: Moonlit Rooftops).
## Enforces shuriken-only combat (zero swords), shared kinematic rooftop jump
## pathfinding (with Layer 2 obstacle-clear arc solver and landing settle lock),
## airborne & grounded shuriken throwing with readable windup telegraphs,
## safe projectile spawn validation, inert corpses, and clean respawn/retry resets.

signal eliminated(enemy: NinjaEnemyBase)
signal shuriken_thrown(proj: Area2D)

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

# Rooftop jump / navigation parameters
@export var jump_enabled: bool = false
@export var jump_cooldown: float = 2.0
@export var jump_windup_duration: float = 0.24
@export var landing_settle_duration: float = 0.44
@export var max_jump_speed: float = 520.0
@export var max_leap_vx: float = 268.0
@export var max_jump_horizontal_reach: float = 205.0
@export var max_jump_climb_height: float = 112.0
@export var leash_from_spawn: float = 420.0

var current_health: int = 1
var is_dead: bool = false

# Respawn-safe home vs dynamic roof patrol anchor
var _spawn_pos: Vector2 = Vector2.ZERO
var _origin_x: float = 0.0
var _patrol_center_x: float = 0.0
var _initial_facing: int = -1

var _base_body_layer: int = 16
var _base_body_mask: int = 3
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
	_spawn_pos = global_position
	_origin_x = global_position.x
	_patrol_center_x = global_position.x
	_initial_facing = facing_direction
	_base_body_layer = collision_layer
	_base_body_mask = collision_mask
	if hurtbox:
		_base_hurt_layer = hurtbox.collision_layer
		_base_hurt_mask = hurtbox.collision_mask
	current_health = max_health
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
		# Base sprites face RIGHT; flip horizontally when facing LEFT
		sprite.flip_h = (facing_direction < 0)
	if muzzle_pos:
		muzzle_pos.position.x = 18.0 * facing_direction
	if ledge_check:
		ledge_check.position.x = 13.0 * facing_direction


func _turn_around() -> void:
	if _turn_lock_timer > 0.0:
		return
	facing_direction = -facing_direction
	_turn_lock_timer = 0.14
	_update_facing()


func _tick_shared_timers(delta: float) -> bool:
	## Updates timers and detects rooftop landing transitions. Returns true if on floor.
	_peace_timer = maxf(0.0, _peace_timer - delta)
	_throw_cooldown_timer = maxf(0.0, _throw_cooldown_timer - delta)
	_jump_cooldown_timer = maxf(0.0, _jump_cooldown_timer - delta)
	_landing_settle_timer = maxf(0.0, _landing_settle_timer - delta)
	_turn_lock_timer = maxf(0.0, _turn_lock_timer - delta)

	var on_floor_now := is_on_floor()
	if not on_floor_now:
		velocity.y += gravity * delta
	else:
		if _is_airborne_jump and not _was_on_floor:
			_is_airborne_jump = false
			_landing_settle_timer = landing_settle_duration
			_jump_cooldown_timer = jump_cooldown
			velocity.x = 0.0
			_patrol_center_x = global_position.x
		velocity.y = 0.0
	_was_on_floor = on_floor_now
	return on_floor_now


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

	# Face shot direction smoothly (when grounded or initiating throw)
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

	# Bounded diagonal cone so overhead/elevated marksmen aim naturally without vertical spam
	var angle_rad := atan2(diff.y, absf(diff.x))
	var max_rad := deg_to_rad(max_diagonal_deg)
	var clamped_rad := clampf(angle_rad, -max_rad, max_rad)
	return Vector2(cos(clamped_rad) * horiz_dir, sin(clamped_rad)).normalized()


func _has_clear_throw_corridor(aim_dir: Vector2) -> bool:
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if not space:
		return true
	var horiz := 1.0 if aim_dir.x >= 0.0 else -1.0
	var shoulder := global_position + Vector2(0.0, -4.0)
	var spawn_world := shoulder + Vector2(18.0 * horiz, 0.0)
	# Reject firing directly into a solid tile wall right in front of muzzle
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

	var spawn_pos: Vector2 = global_position + Vector2(18.0 * horiz, -4.0)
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
	## Searches Layer 2 rooftops ahead in prefer_dir (then fallback opposite if blocked/near pit)
	## and solves an obstacle-free parabolic jump trajectory before committing.
	if not jump_enabled or not is_on_floor() or _landing_settle_timer > 0.0 or _jump_cooldown_timer > 0.0:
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
	var probe_dists: Array[float] = [64.0, 96.0, 128.0, 160.0, 192.0]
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
			var ray_end := Vector2(target_x, minf(510.0, foot_pos.y + top_off + 150.0))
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
			# Never bunny-hop along the exact same unbroken roof unless vaulting an alley gap or hazard
			if absf(rise_up) < 16.0 and not _has_gap_or_hazard_between(space, foot_pos, hit_pos):
				continue
			if not _has_safe_landing_deck(space, hit_pos):
				continue

			var vel := _solve_ballistic_jump(foot_pos, hit_pos)
			if vel == Vector2.ZERO:
				continue
			if not _is_arc_clear(space, foot_pos, hit_pos, vel):
				continue

			# Score favors closing toward player vertically & horizontally without needless backtracks
			var score := dist * 0.4
			if active_player:
				var after_dist := absf(active_player.global_position.x - hit_pos.x) + absf(active_player.global_position.y - (hit_pos.y - 17.0)) * 0.8
				var cur_dist := absf(active_player.global_position.x - global_position.x) + absf(active_player.global_position.y - global_position.y) * 0.8
				score += (cur_dist - after_dist) * 1.6
			if absf(rise_up) > 22.0:
				score += 24.0  # encourage purposeful multi-storey rooftop traversal!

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
	# Verify surface exists across full 20px stance width
	for dx in [-10.0, 10.0]:
		var s_check := PhysicsRayQueryParameters2D.create(
			Vector2(surface_pos.x + dx, surface_pos.y - 8.0),
			Vector2(surface_pos.x + dx, surface_pos.y + 12.0),
			2
		)
		var sh := space.intersect_ray(s_check)
		if sh.is_empty() or absf(sh.get("position", surface_pos).y - surface_pos.y) > 8.0:
			return false

	# Verify enemy torso headroom & absence of spike hazards at landing
	var body_box := RectangleShape2D.new()
	body_box.size = Vector2(18.0, 28.0)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body_box
	query.transform = Transform2D(0.0, Vector2(surface_pos.x, surface_pos.y - 18.0))
	query.collision_mask = 2
	query.collide_with_bodies = true
	query.collide_with_areas = false
	if not space.intersect_shape(query, 1).is_empty():
		return false

	query.collision_mask = 4  # Layer 4 hazards
	query.collide_with_areas = true
	if not space.intersect_shape(query, 1).is_empty():
		return false

	return true


func _solve_ballistic_jump(start_foot: Vector2, target_foot: Vector2) -> Vector2:
	var dy := target_foot.y - start_foot.y
	var min_roof_y := minf(start_foot.y, target_foot.y)
	var apex_clearance := 46.0 if absf(dy) <= 18.0 else (28.0 if dy < 0.0 else 32.0)
	var apex_y := min_roof_y - apex_clearance
	var rise := maxf(24.0, start_foot.y - apex_y)
	var vy := -sqrt(2.0 * gravity * rise)
	if absf(vy) > max_jump_speed:
		return Vector2.ZERO

	var t_up := -vy / gravity
	var fall := maxf(8.0, target_foot.y - apex_y)
	var t_down := sqrt(2.0 * fall / gravity)
	var t_total := t_up + t_down
	if t_total <= 0.1:
		return Vector2.ZERO

	var vx := (target_foot.x - start_foot.x) / t_total
	if absf(vx) > max_leap_vx:
		return Vector2.ZERO
	return Vector2(vx, vy)


func _is_arc_clear(space: PhysicsDirectSpaceState2D, start_foot: Vector2, target_foot: Vector2, vel: Vector2) -> bool:
	var apex_y := start_foot.y - (vel.y * vel.y) / (2.0 * gravity)
	var t_up := -vel.y / gravity
	var t_down := sqrt(2.0 * maxf(8.0, target_foot.y - apex_y) / gravity)
	var t_total := t_up + t_down

	var body_center_off := Vector2(0.0, -16.0)
	var prev_pt := start_foot + body_center_off + vel * (0.08 * t_total) + Vector2(0.0, 0.5 * gravity * pow(0.08 * t_total, 2.0))
	var steps := 9
	for i in range(1, steps):
		var frac := 0.08 + (float(i) / float(steps)) * 0.80
		var t := frac * t_total
		var pt := start_foot + body_center_off + vel * t + Vector2(0.0, 0.5 * gravity * t * t)
		var sweep := PhysicsRayQueryParameters2D.create(prev_pt, pt, 2)
		if not space.intersect_ray(sweep).is_empty():
			return false
		# Also check head clearance
		var head_sweep := PhysicsRayQueryParameters2D.create(prev_pt + Vector2(0.0, -10.0), pt + Vector2(0.0, -10.0), 2)
		if not space.intersect_ray(head_sweep).is_empty():
			return false
		prev_pt = pt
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


func _maintain_airborne_arc() -> void:
	if not _is_airborne_jump:
		return
	# Clamp horizontal drift near target roof landing once descending past apex
	var foot_pos := global_position + Vector2(0.0, 17.0)
	if velocity.y > 0.0 and (_planned_jump_dir * (foot_pos.x - _planned_jump_target.x)) >= -4.0:
		velocity.x = move_toward(velocity.x, 0.0, 48.0)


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
	## Called on living enemies when player respawns/revives so enemies return safely home.
	if is_dead:
		return
	global_position = _spawn_pos
	_origin_x = _spawn_pos.x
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
	global_position = _spawn_pos
	_origin_x = _spawn_pos.x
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
