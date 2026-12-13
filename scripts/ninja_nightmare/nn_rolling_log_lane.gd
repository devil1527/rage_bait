class_name NinjaRollingLogLane
extends Node2D

## Rolling Bamboo Log environmental hazard lane for World 2 (Bamboo Shrine).
## Dispatches readable rotating bamboo logs along [lane_left_x .. lane_right_x] naturally
## from their designated entry side without warning alerts, with player-safe entry clearance,
## exact circular collision matching the log sprite, boundary exit, and clean reset_hazard().

@export var lane_left_x: float = -120.0
@export var lane_right_x: float = 120.0
@export var roll_direction: int = -1
@export var roll_speed: float = 128.0
@export var spawn_interval: float = 3.10
@export var warning_lead_time: float = 0.0
@export var initial_delay: float = 0.55
@export var max_active_logs: int = 1

var _time_until_spawn: float = 0.55
var _active_logs: Array[Area2D] = []

var _tex_log: Texture2D

@onready var entry_post: Polygon2D = get_node_or_null("EntryPost")
@onready var exit_post: Polygon2D = get_node_or_null("ExitPost")


func _ready() -> void:
	_tex_log = load("res://assets/sprites/nn_rolling_log.png")
	reset_hazard()


func reset_hazard() -> void:
	for log_area in _active_logs:
		if is_instance_valid(log_area):
			log_area.queue_free()
	_active_logs.clear()

	_time_until_spawn = maxf(0.15, initial_delay)
	_sync_lane_markers()


func _get_entry_local_x() -> float:
	return lane_right_x if roll_direction < 0 else lane_left_x


func _get_exit_local_x() -> float:
	return lane_left_x if roll_direction < 0 else lane_right_x


func _sync_lane_markers() -> void:
	var entry_x := _get_entry_local_x()
	var exit_x := _get_exit_local_x()
	if entry_post:
		entry_post.position = Vector2(entry_x, 0.0)
	if exit_post:
		exit_post.position = Vector2(exit_x, 0.0)


func _physics_process(delta: float) -> void:
	_step_active_logs(delta)

	if _active_logs.size() < maxi(1, max_active_logs):
		_time_until_spawn = maxf(0.0, _time_until_spawn - delta)

	if _time_until_spawn <= 0.0 and _active_logs.size() < maxi(1, max_active_logs):
		if not _is_player_blocking_entry():
			_spawn_rolling_log()
			_time_until_spawn = maxf(1.2, spawn_interval)


func _step_active_logs(delta: float) -> void:
	var dir_f := float(-1 if roll_direction < 0 else 1)
	var exit_x := _get_exit_local_x()
	var kept: Array[Area2D] = []
	for log_area in _active_logs:
		if not is_instance_valid(log_area):
			continue
		log_area.position.x += dir_f * roll_speed * delta
		var spr := log_area.get_node_or_null("Sprite2D") as Sprite2D
		if spr:
			spr.rotation += dir_f * (roll_speed / 15.0) * delta
		var exited := (roll_direction < 0 and log_area.position.x <= exit_x) or (roll_direction > 0 and log_area.position.x >= exit_x)
		if exited:
			log_area.queue_free()
		else:
			kept.append(log_area)
	_active_logs = kept


func _spawn_rolling_log() -> void:
	var log_area := Area2D.new()
	log_area.name = "RollingLog_%d" % _active_logs.size()
	log_area.z_index = 3
	log_area.collision_layer = 4
	log_area.collision_mask = 1
	log_area.add_to_group("hazard")
	log_area.add_to_group("nn_rolling_log")
	log_area.position = Vector2(_get_entry_local_x(), -15.0)

	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	if _tex_log:
		spr.texture = _tex_log
	log_area.add_child(spr)

	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12.5
	col.shape = circle
	log_area.add_child(col)

	add_child(log_area)
	_active_logs.append(log_area)


func _is_player_blocking_entry() -> bool:
	var tree := get_tree()
	if not tree:
		return false
	var entry_world := get_entry_world_position()
	for p in tree.get_nodes_in_group("player"):
		if p is Node2D and is_instance_valid(p):
			if "is_alive" in p and not p.is_alive:
				continue
			var pos := (p as Node2D).global_position
			if absf(pos.x - entry_world.x) <= 46.0 and absf(pos.y - entry_world.y) <= 44.0:
				return true
	return false


func is_warning_active() -> bool:
	return false


func get_active_log_count() -> int:
	return _active_logs.size()


func get_active_logs() -> Array[Area2D]:
	return _active_logs.duplicate()


func get_entry_world_position() -> Vector2:
	return global_position + Vector2(_get_entry_local_x(), -15.0)


func get_exit_world_position() -> Vector2:
	return global_position + Vector2(_get_exit_local_x(), -15.0)
