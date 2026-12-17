class_name NinjaShurikenPickup
extends Area2D

## Recoverable collectible Shuriken pickup for the Stage 10 Dragon Ninja boss fight.
## Spawns strictly on a successful boss hit (or recovers a missed shot on arena bounds),
## bounces safely to the accessible arena floor, pulses brightly against the night shrine,
## and restores strictly +1 Shuriken on pickup with single-collection protection.

signal collected

@export var fall_gravity: float = 920.0
@export var floor_y: float = 412.0
@export var arena_left_x: float = 42.0
@export var arena_right_x: float = 918.0
@export var pickup_radius: float = 28.0

var _vel: Vector2 = Vector2.ZERO
var _grounded: bool = false
var _collected: bool = false
var _bob_phase: float = 0.0
var _spawn_grace: float = 0.14
var _beacon: Polygon2D = null

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var halo: Sprite2D = get_node_or_null("Halo")


func _ready() -> void:
	add_to_group("nn_shuriken_pickups")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	# Subtle vertical light beacon makes dropped Shuriken immediately readable across the shrine arena
	var beam := Polygon2D.new()
	beam.name = "PickupBeacon"
	beam.z_index = -2
	beam.color = Color(0.42, 0.96, 1.0, 0.28)
	beam.polygon = PackedVector2Array([Vector2(-4.5, 12), Vector2(4.5, 12), Vector2(2, -56), Vector2(-2, -56)])
	beam.visible = false
	add_child(beam)
	_beacon = beam


func setup(start_pos: Vector2, initial_vel: Vector2, p_floor_y: float = 412.0, left_x: float = 42.0, right_x: float = 918.0) -> void:
	floor_y = p_floor_y
	arena_left_x = left_x
	arena_right_x = right_x
	global_position = Vector2(clampf(start_pos.x, arena_left_x, arena_right_x), minf(start_pos.y, floor_y - 16.0))
	_vel = initial_vel
	_grounded = false
	_spawn_grace = 0.14
	if _beacon:
		_beacon.visible = false
	# Brief crisp spawn burst ring so player tracks drop immediately from boss impact
	var ring := Line2D.new()
	ring.z_index = -1
	ring.closed = true
	ring.width = 2.6
	ring.default_color = Color(0.45, 0.98, 1.0, 0.85)
	ring.points = PackedVector2Array([
		Vector2(-12, 0), Vector2(-8, -8), Vector2(0, -12), Vector2(8, -8),
		Vector2(12, 0), Vector2(8, 8), Vector2(0, 12), Vector2(-8, 8),
	])
	add_child(ring)
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector2(2.6, 2.6), 0.24)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.24)
	tw.tween_callback(ring.queue_free)


static func get_barrier_intervals(tree: SceneTree, pad: float = 20.0) -> Array[Vector3]:
	## Returns Vector3(min_x, max_x, top_y) for every arena barrier in group "nn_arena_barriers".
	var intervals: Array[Vector3] = []
	if not tree:
		return intervals
	for b in tree.get_nodes_in_group("nn_arena_barriers"):
		if not is_instance_valid(b) or not (b is Node2D):
			continue
		var col := b.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if not col or not (col.shape is RectangleShape2D):
			continue
		var sz := (col.shape as RectangleShape2D).size
		var cx := (b as Node2D).global_position.x + col.position.x
		var cy := (b as Node2D).global_position.y + col.position.y
		intervals.append(Vector3(cx - sz.x * 0.5 - pad, cx + sz.x * 0.5 + pad, cy - sz.y * 0.5))
	return intervals


static func is_x_inside_barrier(x: float, intervals: Array[Vector3]) -> bool:
	for iv in intervals:
		if x > iv.x and x < iv.y:
			return true
	return false


static func resolve_safe_arena_x(
	tree: SceneTree,
	desired_x: float,
	player_x: float,
	left_x: float = 42.0,
	right_x: float = 918.0,
	min_dist_from_player: float = 0.0,
	pad: float = 20.0
) -> float:
	## Projects X strictly inside playable arena bounds, clear of all shrine barrier X-spans,
	## and at least min_dist_from_player away from the player when requested.
	var lo := left_x + 26.0
	var hi := right_x - 26.0
	var intervals := get_barrier_intervals(tree, pad)

	var target_x := clampf(desired_x, lo, hi)
	if min_dist_from_player > 0.0 and absf(target_x - player_x) < min_dist_from_player:
		var push_right := player_x + min_dist_from_player + 36.0
		var push_left := player_x - min_dist_from_player - 36.0
		var right_ok := push_right <= hi
		var left_ok := push_left >= lo
		if right_ok and left_ok:
			# Favor the longer open side (or away from player impact side)
			target_x = push_right if (hi - player_x) >= (player_x - lo) else push_left
		elif right_ok:
			target_x = push_right
		elif left_ok:
			target_x = push_left
		else:
			target_x = hi if (hi - player_x) >= (player_x - lo) else lo
	target_x = clampf(target_x, lo, hi)

	if not is_x_inside_barrier(target_x, intervals) and (min_dist_from_player <= 0.0 or absf(target_x - player_x) >= min_dist_from_player):
		return target_x

	# Build deterministic open candidate spots (interval edges + open lane midpoints)
	var candidates: Array[float] = [lo, hi, target_x]
	var sorted_ivs := intervals.duplicate()
	sorted_ivs.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	var cursor := lo
	for iv in sorted_ivs:
		if iv.x > cursor + 2.0:
			candidates.append((cursor + minf(iv.x, hi)) * 0.5)
		candidates.append(clampf(iv.x - 1.0, lo, hi))
		candidates.append(clampf(iv.y + 1.0, lo, hi))
		cursor = maxf(cursor, iv.y)
	if cursor < hi - 2.0:
		candidates.append((cursor + hi) * 0.5)

	var best_x := target_x
	var best_score := INF
	var found_far := false
	for c in candidates:
		var cx := clampf(c, lo, hi)
		if is_x_inside_barrier(cx, intervals):
			continue
		var pdist := absf(cx - player_x)
		if min_dist_from_player > 0.0 and pdist < min_dist_from_player:
			continue
		found_far = true
		var score := absf(cx - target_x)
		if score < best_score:
			best_score = score
			best_x = cx

	if found_far:
		return best_x

	# Fallback: nearest barrier-clear point maximizing distance from player
	var fallback_x := lo if (lo - player_x) * (lo - player_x) >= (hi - player_x) * (hi - player_x) else hi
	var best_pdist := -1.0
	for c in candidates:
		var cx := clampf(c, lo, hi)
		if is_x_inside_barrier(cx, intervals):
			continue
		var pdist := absf(cx - player_x)
		if pdist > best_pdist:
			best_pdist = pdist
			fallback_x = cx
	return fallback_x


func _physics_process(delta: float) -> void:
	if _collected:
		return

	_spawn_grace = maxf(0.0, _spawn_grace - delta)
	_bob_phase += delta

	if not _grounded:
		var prev_x := global_position.x
		_vel.y += fall_gravity * delta
		global_position += _vel * delta
		if global_position.x <= arena_left_x + 12.0:
			global_position.x = arena_left_x + 12.0
			_vel.x = absf(_vel.x) * 0.45
		elif global_position.x >= arena_right_x - 12.0:
			global_position.x = arena_right_x - 12.0
			_vel.x = -absf(_vel.x) * 0.45

		# Prevent bouncing pickups from clipping inside shrine barriers
		var intervals := get_barrier_intervals(get_tree(), 14.0)
		for iv in intervals:
			if global_position.y > iv.z - 8.0 and global_position.x > iv.x and global_position.x < iv.y:
				if absf(prev_x - iv.x) <= absf(prev_x - iv.y):
					global_position.x = iv.x
					_vel.x = -absf(_vel.x) * 0.35
				else:
					global_position.x = iv.y
					_vel.x = absf(_vel.x) * 0.35

		if global_position.y >= floor_y - 16.0:
			global_position.y = floor_y - 16.0
			if absf(_vel.y) > 150.0:
				_vel.y = -absf(_vel.y) * 0.38
				_vel.x *= 0.60
			else:
				_vel = Vector2.ZERO
				global_position.x = resolve_safe_arena_x(get_tree(), global_position.x, -9999.0, arena_left_x, arena_right_x, 0.0, 20.0)
				_grounded = true
	else:
		# Subtle floating bob & vertical light beacon on safe arena floor so pickup stands out instantly
		if sprite:
			sprite.position.y = sin(_bob_phase * 5.0) * 3.0
		if halo:
			halo.position.y = sin(_bob_phase * 5.0) * 3.0
		if _beacon:
			_beacon.visible = true
			_beacon.color.a = 0.18 + 0.16 * absf(sin(_bob_phase * 4.5))

	if sprite:
		sprite.rotation += 7.5 * delta
	if halo:
		var pulse := 0.90 + 0.18 * sin(_bob_phase * 7.0)
		halo.scale = Vector2(pulse, pulse)

	# Safety overlap polling guarantees pickup never gets missed due to spawn overlap
	if _spawn_grace <= 0.0:
		var tree := get_tree()
		if tree:
			for p in tree.get_nodes_in_group("player"):
				if is_instance_valid(p) and p is Node2D and "is_alive" in p and p.is_alive:
					if global_position.distance_to((p as Node2D).global_position) <= pickup_radius:
						_try_collect(p)
						return


func _on_body_entered(body: Node) -> void:
	if _spawn_grace <= 0.0:
		_try_collect(body)


func _on_area_entered(area: Area2D) -> void:
	if _spawn_grace <= 0.0 and is_instance_valid(area) and area.is_in_group("player_hurtbox"):
		_try_collect(area.get_parent())


func _try_collect(node: Node) -> void:
	if _collected or not is_instance_valid(node) or not node.is_in_group("player"):
		return
	if "is_alive" in node and not node.is_alive:
		return
	if not node.has_method("restore_shuriken"):
		return
	if not node.restore_shuriken(1):
		return
	_collected = true
	if _beacon:
		_beacon.visible = false
	if AudioManager:
		AudioManager.play_sfx("ammo_pickup")
	var host := get_parent()
	if host and is_inside_tree():
		var burst := Line2D.new()
		burst.name = "PickupCollectBurst"
		burst.z_index = 5
		burst.closed = true
		burst.width = 2.8
		burst.global_position = global_position
		burst.default_color = Color(0.55, 1.0, 1.0, 0.95)
		burst.points = PackedVector2Array([
			Vector2(-12, 0), Vector2(-8, -8), Vector2(0, -12), Vector2(8, -8),
			Vector2(12, 0), Vector2(8, 8), Vector2(0, 12), Vector2(-8, 8),
		])
		host.add_child(burst)
		var ctw := host.create_tween()
		ctw.tween_property(burst, "scale", Vector2(2.9, 2.9), 0.22)
		ctw.parallel().tween_property(burst, "modulate:a", 0.0, 0.22)
		ctw.tween_callback(burst.queue_free)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	collected.emit()
	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "scale", Vector2(1.7, 1.7), 0.10)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.12)
		tw.tween_callback(queue_free)
	else:
		queue_free()
