class_name ColEnemyHazardGuard
extends RefCounted

## Shared hazard-avoidance and obstacle-aware navigation helper for Castle of Lies enemies.
## Prevents any grounded patrol, pursuit, dash, knockback, or aerial dive landing
## from entering floor spikes, collapsing slabs, or unguarded chasm drop-offs,
## validates unobstructed melee attack paths, and resolves either safe alternate routes
## or the nearest safe navigation point + alert guard span when blocked by hazards.

const DEFAULT_ENEMY_HALF_W: float = 10.0
const SPIKE_EXTRA_CLEARANCE: float = 19.0
const COLLAPSE_EXTRA_CLEARANCE: float = 8.0
const SURFACE_Y_TOLERANCE: float = 28.0


static func get_hazard_intervals(
	enemy: Node2D,
	surface_y: float,
	enemy_half_w: float = DEFAULT_ENEMY_HALF_W
) -> Array[Vector2]:
	var intervals: Array[Vector2] = []
	if not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return intervals
	var tree := enemy.get_tree()
	if not tree:
		return intervals
	var level_root := _find_level_root(enemy)

	for trap in tree.get_nodes_in_group("col_spike_traps"):
		if not is_instance_valid(trap) or not (trap is Node2D):
			continue
		if level_root and not level_root.is_ancestor_of(trap):
			continue
		var t_pos := (trap as Node2D).global_position
		if absf(t_pos.y - surface_y) > SURFACE_Y_TOLERANCE:
			continue
		var trig_w: float = 42.0
		if "trigger_width" in trap:
			trig_w = float(trap.trigger_width)
		var blocked_half: float = trig_w * 0.5 + enemy_half_w + SPIKE_EXTRA_CLEARANCE
		intervals.append(Vector2(t_pos.x - blocked_half, t_pos.x + blocked_half))

	for slab in tree.get_nodes_in_group("col_collapsing_floors"):
		if not is_instance_valid(slab) or not (slab is Node2D):
			continue
		if level_root and not level_root.is_ancestor_of(slab):
			continue
		var slab_h: float = float(slab.slab_height) if "slab_height" in slab else 32.0
		var slab_w: float = float(slab.slab_width) if "slab_width" in slab else 96.0
		var slab_pos := (slab as Node2D).global_position
		var slab_top_y := slab_pos.y - slab_h * 0.5
		if absf(slab_top_y - surface_y) > SURFACE_Y_TOLERANCE:
			continue
		var blocked_half: float = slab_w * 0.5 + enemy_half_w + COLLAPSE_EXTRA_CLEARANCE
		intervals.append(Vector2(slab_pos.x - blocked_half, slab_pos.x + blocked_half))

	return intervals


static func _find_level_root(node: Node) -> Node:
	var cur := node.get_parent()
	while cur and cur.get_parent() and not (cur is ColLevelBase):
		cur = cur.get_parent()
	return cur


static func has_solid_ground_at(enemy: Node2D, world_x: float, surface_y: float) -> bool:
	if not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return true
	var w2d := enemy.get_world_2d()
	if not w2d:
		return true
	var space := w2d.direct_space_state
	if not space:
		return true
	var ray := PhysicsRayQueryParameters2D.create(
		Vector2(world_x, surface_y - 12.0),
		Vector2(world_x, surface_y + 20.0),
		2
	)
	var hit := space.intersect_ray(ray)
	if hit.is_empty():
		return false
	var collider: Variant = hit.get("collider")
	if collider is ColCollapsingFloor:
		return false
	if collider is Node and ((collider as Node).is_in_group("col_hazard") or (collider as Node).is_in_group("hazard")):
		return false
	return true


static func is_x_hazard_free(
	enemy: Node2D,
	test_x: float,
	surface_y: float,
	enemy_half_w: float = DEFAULT_ENEMY_HALF_W
) -> bool:
	for iv in get_hazard_intervals(enemy, surface_y, enemy_half_w):
		if test_x > iv.x + 0.5 and test_x < iv.y - 0.5:
			return false
	return has_solid_ground_at(enemy, test_x, surface_y)


static func get_safe_segment_bounds(
	enemy: Node2D,
	current_x: float,
	patrol_min_x: float,
	patrol_max_x: float,
	surface_y: float,
	enemy_half_w: float = DEFAULT_ENEMY_HALF_W
) -> Vector2:
	var seg_min := patrol_min_x
	var seg_max := patrol_max_x
	for iv in get_hazard_intervals(enemy, surface_y, enemy_half_w):
		if current_x <= iv.x + 0.5 and iv.x < seg_max:
			seg_max = maxf(seg_min, iv.x)
		elif current_x >= iv.y - 0.5 and iv.y > seg_min:
			seg_min = minf(seg_max, iv.y)
		elif current_x > iv.x + 0.5 and current_x < iv.y - 0.5:
			var dist_lo := absf(current_x - iv.x)
			var dist_hi := absf(iv.y - current_x)
			if iv.x >= patrol_min_x and (iv.y > patrol_max_x or dist_lo <= dist_hi):
				seg_max = iv.x
			elif iv.y <= patrol_max_x:
				seg_min = iv.y

	# Also ensure segment ends cleanly on solid ground (prevent walking over pits even if bounds overlap)
	if is_instance_valid(enemy) and enemy.is_inside_tree() and enemy.get_world_2d():
		if not has_solid_ground_at(enemy, seg_min, surface_y):
			var probe := current_x
			while probe - 8.0 >= seg_min and has_solid_ground_at(enemy, probe - 8.0, surface_y):
				probe -= 8.0
			seg_min = probe
		if not has_solid_ground_at(enemy, seg_max, surface_y):
			var probe_r := current_x
			while probe_r + 8.0 <= seg_max and has_solid_ground_at(enemy, probe_r + 8.0, surface_y):
				probe_r += 8.0
			seg_max = probe_r

	if seg_min > seg_max:
		var mid := clampf(current_x, patrol_min_x, patrol_max_x)
		return Vector2(mid, mid)
	return Vector2(seg_min, seg_max)


static func clamp_safe_move_x(
	enemy: Node2D,
	current_x: float,
	desired_x: float,
	patrol_min_x: float,
	patrol_max_x: float,
	surface_y: float,
	enemy_half_w: float = DEFAULT_ENEMY_HALF_W
) -> float:
	var result := clampf(desired_x, patrol_min_x, patrol_max_x)
	var intervals := get_hazard_intervals(enemy, surface_y, enemy_half_w)
	for iv in intervals:
		var lo := iv.x
		var hi := iv.y
		if result <= lo + 0.1 or result >= hi - 0.1:
			continue
		if current_x <= lo + 0.5:
			result = clampf(lo, patrol_min_x, patrol_max_x)
		elif current_x >= hi - 0.5:
			result = clampf(hi, patrol_min_x, patrol_max_x)
		else:
			var dist_lo := absf(current_x - lo)
			var dist_hi := absf(hi - current_x)
			if lo >= patrol_min_x and (hi > patrol_max_x or dist_lo <= dist_hi):
				result = lo
			elif hi <= patrol_max_x:
				result = hi

	result = clampf(result, patrol_min_x, patrol_max_x)
	# Stop before unguarded void drop if step would leave solid ground
	if absf(result - current_x) > 0.05 and not has_solid_ground_at(enemy, result, surface_y):
		return clampf(current_x, patrol_min_x, patrol_max_x)
	return result


static func has_clear_melee_path(
	enemy: Node2D,
	player_pos: Vector2,
	surface_y: float,
	max_reach_x: float,
	max_dy: float = 34.0,
	enemy_half_w: float = DEFAULT_ENEMY_HALF_W
) -> bool:
	if not is_instance_valid(enemy):
		return false
	var dx := player_pos.x - enemy.global_position.x
	var dy := absf(player_pos.y - enemy.global_position.y)
	if absf(dx) > max_reach_x or dy > max_dy:
		return false

	# Reject strikes across same-elevation spike/collapsing hazards separating enemy and player
	var min_x := minf(enemy.global_position.x, player_pos.x)
	var max_x := maxf(enemy.global_position.x, player_pos.x)
	for iv in get_hazard_intervals(enemy, surface_y, enemy_half_w):
		if iv.y > min_x + 4.0 and iv.x < max_x - 4.0:
			return false

	# Reject strikes through solid stone walls/blocks
	var w2d := enemy.get_world_2d()
	if w2d and w2d.direct_space_state:
		var ray := PhysicsRayQueryParameters2D.create(
			enemy.global_position + Vector2(0.0, -4.0),
			player_pos + Vector2(0.0, -4.0),
			2
		)
		var hit := w2d.direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			return false

	return true


static func resolve_ground_navigation(
	enemy: Node2D,
	patrol_min_x: float,
	patrol_max_x: float,
	surface_y: float,
	player_pos: Vector2,
	route_waypoints: PackedVector2Array = PackedVector2Array(),
	enemy_half_w: float = DEFAULT_ENEMY_HALF_W
) -> Dictionary:
	var seg := get_safe_segment_bounds(
		enemy, enemy.position.x, patrol_min_x, patrol_max_x, surface_y, enemy_half_w
	)
	var seg_min := seg.x
	var seg_max := seg.y
	var same_elevation := absf(player_pos.y - enemy.global_position.y) <= 44.0
	var player_on_seg := same_elevation and player_pos.x >= seg_min - 12.0 and player_pos.x <= seg_max + 12.0

	var blocked := not player_on_seg
	if not blocked:
		var w2d := enemy.get_world_2d()
		if w2d and w2d.direct_space_state:
			var wall_ray := PhysicsRayQueryParameters2D.create(
				enemy.global_position + Vector2(0.0, -4.0),
				player_pos + Vector2(0.0, -4.0),
				2
			)
			if not w2d.direct_space_state.intersect_ray(wall_ray).is_empty():
				blocked = true

	var target_x := clampf(player_pos.x, seg_min, seg_max)
	var using_alt := false

	# Check if an alternate safe detour chain reaches meaningfully closer to player without entering hazards
	if blocked and not route_waypoints.is_empty():
		var direct_best_dist := Vector2(target_x, enemy.global_position.y).distance_to(player_pos)
		var route_end := route_waypoints[route_waypoints.size() - 1]
		if route_end.distance_to(player_pos) + 8.0 < direct_best_dist:
			for wp in route_waypoints:
				if absf(wp.y - enemy.global_position.y) <= 48.0 and wp.x >= seg_min and wp.x <= seg_max:
					if is_x_hazard_free(enemy, wp.x, surface_y, enemy_half_w):
						target_x = wp.x
						using_alt = true
						break

	return {
		"seg_min": seg_min,
		"seg_max": seg_max,
		"target_x": target_x,
		"blocked_by_hazard": blocked,
		"using_alternate_route": using_alt,
	}


static func pick_safe_landing_x(
	enemy: Node2D,
	preferred_x: float,
	patrol_min_x: float,
	patrol_max_x: float,
	surface_y: float,
	enemy_half_w: float = DEFAULT_ENEMY_HALF_W
) -> float:
	var base := clampf(preferred_x, patrol_min_x, patrol_max_x)
	if is_x_hazard_free(enemy, base, surface_y, enemy_half_w):
		return base
	var best_x := base
	var best_dist := INF
	for step in range(1, 36):
		var offset := float(step) * 8.0
		for dir in [-1.0, 1.0]:
			var cand := clampf(base + dir * offset, patrol_min_x, patrol_max_x)
			if is_x_hazard_free(enemy, cand, surface_y, enemy_half_w):
				var d := absf(cand - base)
				if d < best_dist:
					best_dist = d
					best_x = cand
		if best_dist < INF:
			return best_x
	return base
