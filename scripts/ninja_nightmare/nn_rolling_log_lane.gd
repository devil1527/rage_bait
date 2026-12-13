class_name NinjaRollingLogLane
extends Node2D

## Rolling Bamboo Log environmental hazard lane for World 2 Stage 6 (Bamboo Crossing).
## Dispatches readable rotating bamboo logs along [lane_left_x .. lane_right_x] with an
## unmistakable pre-entry WarningIcon cue, player-safe spawn protection, boundary exits,
## exact circular collision matching the log sprite, and clean reset_hazard() support.

@export var lane_left_x: float = -120.0
@export var lane_right_x: float = 120.0
@export var roll_direction: int = -1
@export var roll_speed: float = 128.0
@export var spawn_interval: float = 3.10
@export var warning_lead_time: float = 0.85
@export var initial_delay: float = 0.55
@export var max_active_logs: int = 1

var _time_until_spawn: float = 1.40
var _warning_active: bool = false
var _warn_sfx_played: bool = false
var _warn_pulse_time: float = 0.0
var _active_logs: Array[Area2D] = []

var _tex_log: Texture2D
var _tex_warn: Texture2D

@onready var warning_icon: Sprite2D = get_node_or_null("WarningIcon")
@onready var entry_post: Polygon2D = get_node_or_null("EntryPost")
@onready var exit_post: Polygon2D = get_node_or_null("ExitPost")


func _ready() -> void:
	_tex_log = load("res://assets/sprites/nn_rolling_log.png")
	_tex_warn = load("res://assets/sprites/nn_log_warning.png")
	reset_hazard()


func reset_hazard() -> void:
	for log_area in _active_logs:
		if is_instance_valid(log_area):
			log_area.queue_free()
	_active_logs.clear()

	_time_until_spawn = maxf(0.15, initial_delay) + maxf(0.25, warning_lead_time)
	_warning_active = false
	_warn_sfx_played = false
	_warn_pulse_time = 0.0
	_sync_lane_markers()
	if warning_icon:
		warning_icon.visible = false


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
	if warning_icon:
		warning_icon.position = Vector2(entry_x, -38.0)


func _physics_process(delta: float) -> void:
	_warn_pulse_time += delta
	_step_active_logs(delta)

	if _active_logs.size() < maxi(1, max_active_logs):
		_time_until_spawn = maxf(0.0, _time_until_spawn - delta)

	var in_warn := (_time_until_spawn <= warning_lead_time) and (_active_logs.size() < maxi(1, max_active_logs))
	if in_warn != _warning_active:
		_warning_active = in_warn
		if _warning_active and not _warn_sfx_played:
			_warn_sfx_played = true
			_play_nearby_warning_sfx()
		elif not _warning_active:
			_warn_sfx_played = false

	if warning_icon:
		warning_icon.visible = _warning_active
		if _warning_active:
			var sc := 0.92 + 0.18 * absf(sin(_warn_pulse_time * 12.0))
			warning_icon.scale = Vector2(sc, sc)

	if _time_until_spawn <= 0.0 and _active_logs.size() < maxi(1, max_active_logs):
		if not _is_player_blocking_entry():
			_spawn_rolling_log()
			_time_until_spawn = maxf(warning_lead_time + 0.45, spawn_interval)
			_warning_active = false
			_warn_sfx_played = false
			if warning_icon:
				warning_icon.visible = false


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


func _play_nearby_warning_sfx() -> void:
	if not AudioManager:
		return
	var tree := get_tree()
	if not tree:
		return
	for p in tree.get_nodes_in_group("player"):
		if p is Node2D and is_instance_valid(p):
			if absf((p as Node2D).global_position.x - get_entry_world_position().x) <= 460.0:
				AudioManager.play_sfx("warning")
			break


func is_warning_active() -> bool:
	return _warning_active


func get_active_log_count() -> int:
	return _active_logs.size()


func get_active_logs() -> Array[Area2D]:
	return _active_logs.duplicate()


func get_entry_world_position() -> Vector2:
	return global_position + Vector2(_get_entry_local_x(), -15.0)


func get_exit_world_position() -> Vector2:
	return global_position + Vector2(_get_exit_local_x(), -15.0)
