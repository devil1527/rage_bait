class_name ColEnemyHazardGuard
extends RefCounted

## Shared hazard-avoidance helper for Castle of Lies enemies.
## Prevents any grounded patrol, pursuit, dash, knockback, or aerial dive landing
## from stepping onto, idling beside, or occupying lethal floor spikes or collapsing slabs
## on the enemy's current platform elevation.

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
	var level_root := enemy.get_parent()
	while level_root and level_root.get_parent() and not (level_root is ColLevelBase):
		level_root = level_root.get_parent()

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


static func is_x_hazard_free(
	enemy: Node2D,
	test_x: float,
	surface_y: float,
	enemy_half_w: float = DEFAULT_ENEMY_HALF_W
) -> bool:
	for iv in get_hazard_intervals(enemy, surface_y, enemy_half_w):
		if test_x > iv.x + 0.5 and test_x < iv.y - 0.5:
			return false
	return true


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
			# Current point somehow fell inside hazard interval: eject toward nearest valid side
			var dist_lo := absf(current_x - lo)
			var dist_hi := absf(hi - current_x)
			if lo >= patrol_min_x and (hi > patrol_max_x or dist_lo <= dist_hi):
				result = lo
			elif hi <= patrol_max_x:
				result = hi
	return clampf(result, patrol_min_x, patrol_max_x)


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
