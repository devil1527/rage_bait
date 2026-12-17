class_name NinjaBossDragonNinja
extends NinjaEnemyBase

## World 2 Final Boss — DRAGON NINJA (Stage 10: Dragon's Wrath).
## Corrupted 1.5x dark-dragon mirror of the playable ninja (42x51 sprites).
## Uses real CharacterBody2D platform physics (collision_mask=2, motion_mode=GROUNDED)
## to run, jump parabolically onto elevated one-way shrine platforms, drop cleanly down
## through them, actively pursue the player across all 6 arena stations, and maintain
## intelligent fighting distance without camping or blindly colliding into the player.
## Strictly 10 HP; damaged ONLY by player Shurikens (1 HP per hit, ignores contact/jumps).
## ALL 5 abilities are active from the start (10 HP) and escalate after EVERY hit (0..9).

signal boss_health_changed(current_hp: int, max_hp: int)
signal boss_phase_changed(new_phase: int)
signal boss_difficulty_escalated(hits_taken: int, pattern_name: String)
signal boss_hit_drop_requested(origin: Vector2, prefer_dir: float)
signal boss_defeated
signal boss_platform_changed(from_station: String, to_station: String)

const ENEMY_ARROW_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_enemy_arrow.tscn")
const OPEN_LANE_CENTERS: Array[float] = [118.0, 198.0, 340.0, 480.0, 620.0, 762.0, 842.0]
const PLATFORM_GRAVITY: float = 1120.0
const MIN_FIGHT_DIST: float = 148.0
const IDEAL_FIGHT_DIST: float = 240.0
const MAX_FIGHT_DIST: float = 340.0

enum BossState {
	INTRO = 0,
	RECOVER = 1,
	WINDUP = 2,
	SLASH_DASH = 3,
	TELEPORT_OUT = 4,
	THROW_VOLLEY = 5,
	ARROW_SHOT = 6,
	FLY_ASCEND = 7,
	FLY_ATTACK = 8,
	FLY_DESCEND = 9,
	HURT = 10,
	DEFEATED = 11,
	PLATFORM_MOVE = 12,
	PLATFORM_JUMP = 13,
	PLATFORM_DROP = 14,
}

@export var arena_floor_y: float = 412.0
@export var arena_left_x: float = 66.0
@export var arena_right_x: float = 894.0
@export var boss_half_height: float = 24.0
@export var fly_height_above_floor: float = 147.0

var current_state: BossState = BossState.INTRO
var current_phase: int = 1
var last_pattern_used: String = "SINGLE"

# Platform-aware navigation graph (synced dynamically with nn_jumpable_platforms in _ready)
var stations: Dictionary = {}
var current_station_id: String = "Ground"
var target_station_id: String = ""
var last_station_id: String = ""
var visited_stations: Array[String] = []

var _state_timer: float = 0.72
var _pending_action: BossState = BossState.THROW_VOLLEY
var _queued_followup: int = -1
var _pattern_step: int = 0
var _volley_shots_left: int = 0
var _volley_index: int = 0
var _volley_timer: float = 0.0
var _active_volley_mode: String = "SINGLE"
var _fly_shots_left: int = 0
var _fly_timer: float = 0.0
var _fly_drift_dir: float = -1.0
var _fly_target_y: float = 240.0
var _hurt_invuln_timer: float = 0.0
var _dash_dir: int = -1
var _anim_timer: float = 0.0
var _defeat_emitted: bool = false
var _last_phase_seen: int = 1
var _last_player_x: float = 164.0
var _camp_timer: float = 0.0
var _combo_toggle: int = 0
var _attacks_on_station: int = 0
var _nav_target_x: float = 762.0
var _jump_elapsed: float = 0.0
var _jump_flight_time: float = 0.55
var _jump_vx: float = 0.0
var _jump_target_pos: Vector2 = Vector2.ZERO
var _jump_target_surface_y: float = 412.0
var _drop_origin_surface_y: float = 412.0
var _drop_elapsed: float = 0.0
var _nav_after_recover: bool = true
var _recent_stations: Array[String] = []
var _windup_ring: Line2D = null
var _muzzle_flare: Line2D = null
var _last_player_station: String = "Ground"
var _player_station_changed_flag: bool = false
var _ai_decision_count: int = 0
var _last_attack_type: int = -1
var _first_engagement_pending: bool = true
var _forced_next_action: int = -1

var _tex_idle: Texture2D
var _tex_windup: Texture2D
var _tex_slash: Texture2D
var _tex_throw: Texture2D
var _tex_fly: Texture2D
var _tex_hurt: Texture2D
var _tex_enraged: Texture2D
var _tex_defeat: Texture2D

@onready var aura_ring: Polygon2D = get_node_or_null("AuraRing")


func _ready() -> void:
	max_health = 10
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
	current_health = 10
	current_phase = 1
	_last_phase_seen = 1
	_defeat_emitted = false
	_queued_followup = -1
	_camp_timer = 0.0
	_attacks_on_station = 0
	last_pattern_used = "SINGLE"

	_build_platform_stations()
	current_station_id = _detect_station_for_point(global_position)
	last_station_id = ""
	visited_stations = [current_station_id]
	_recent_stations = [current_station_id]
	_last_player_station = "Ground"
	_player_station_changed_flag = false
	_ai_decision_count = 0
	_last_attack_type = -1
	_first_engagement_pending = true
	_forced_next_action = -1
	_ensure_windup_ring()

	_tex_idle = load("res://assets/sprites/nn_boss_dragon_idle.png")
	_tex_windup = load("res://assets/sprites/nn_boss_dragon_windup.png")
	_tex_slash = load("res://assets/sprites/nn_boss_dragon_slash.png")
	_tex_throw = load("res://assets/sprites/nn_boss_dragon_throw.png")
	_tex_fly = load("res://assets/sprites/nn_boss_dragon_fly.png")
	_tex_hurt = load("res://assets/sprites/nn_boss_dragon_hurt.png")
	_tex_enraged = load("res://assets/sprites/nn_boss_dragon_enraged.png")
	_tex_defeat = load("res://assets/sprites/nn_boss_dragon_defeat.png")

	_enter_intro_state()
	call_deferred("_emit_boss_health")


func _build_platform_stations() -> void:
	## Mirrors Stage 10's verified ground + 5 one-way elevated platforms and syncs bounds dynamically.
	stations = {
		"Ground": {
			"surface_y": arena_floor_y,
			"center_y": arena_floor_y - boss_half_height,
			"min_x": arena_left_x + 4.0,
			"max_x": arena_right_x - 4.0,
			"center_x": 480.0,
			"connections": ["LowLeft", "LowRight"],
		},
		"LowLeft": {
			"surface_y": 333.0,
			"center_y": 333.0 - boss_half_height,
			"min_x": 126.0,
			"max_x": 258.0,
			"center_x": 192.0,
			"connections": ["Ground", "MidLeft"],
		},
		"LowRight": {
			"surface_y": 333.0,
			"center_y": 333.0 - boss_half_height,
			"min_x": 702.0,
			"max_x": 834.0,
			"center_x": 768.0,
			"connections": ["Ground", "MidRight"],
		},
		"MidLeft": {
			"surface_y": 257.0,
			"center_y": 257.0 - boss_half_height,
			"min_x": 304.0,
			"max_x": 424.0,
			"center_x": 364.0,
			"connections": ["LowLeft", "HighCenter", "MidRight", "Ground"],
		},
		"MidRight": {
			"surface_y": 257.0,
			"center_y": 257.0 - boss_half_height,
			"min_x": 536.0,
			"max_x": 656.0,
			"center_x": 596.0,
			"connections": ["LowRight", "HighCenter", "MidLeft", "Ground"],
		},
		"HighCenter": {
			"surface_y": 183.0,
			"center_y": 183.0 - boss_half_height,
			"min_x": 410.0,
			"max_x": 550.0,
			"center_x": 480.0,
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
	## Identifies which arena surface (Ground or elevated platform) a character sits on/near.
	var best_key := "Ground"
	var best_score := INF
	for key in ["HighCenter", "MidLeft", "MidRight", "LowLeft", "LowRight"]:
		var st: Dictionary = stations[key]
		var min_x: float = float(st["min_x"]) - 20.0
		var max_x: float = float(st["max_x"]) + 20.0
		var surf_y: float = float(st["surface_y"])
		if pt.x >= min_x and pt.x <= max_x and pt.y <= surf_y + 6.0:
			var dy := absf((surf_y - 20.0) - pt.y)
			if dy < 38.0 and dy < best_score:
				best_score = dy
				best_key = key
	return best_key


func _record_station(new_id: String) -> void:
	if new_id == "" or not stations.has(new_id):
		return
	if new_id != current_station_id:
		var prev := current_station_id
		last_station_id = prev
		current_station_id = new_id
		_attacks_on_station = 0
		if not visited_stations.has(new_id):
			visited_stations.append(new_id)
		_recent_stations.append(new_id)
		if _recent_stations.size() > 4:
			_recent_stations.pop_front()
		boss_platform_changed.emit(prev, new_id)


func _bfs_next_station(start_id: String, goal_id: String) -> String:
	if start_id == goal_id or not stations.has(start_id) or not stations.has(goal_id):
		return start_id
	var queue: Array[String] = [start_id]
	var parent_map: Dictionary = {start_id: ""}
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == goal_id:
			break
		var conns: Array = stations[cur]["connections"]
		for nxt in conns:
			var nxt_id := str(nxt)
			if not parent_map.has(nxt_id):
				parent_map[nxt_id] = cur
				queue.append(nxt_id)
	if not parent_map.has(goal_id):
		return start_id
	var step := goal_id
	while str(parent_map[step]) != start_id and str(parent_map[step]) != "":
		step = str(parent_map[step])
	return step


func _emit_boss_health() -> void:
	boss_health_changed.emit(current_health, max_health)


func _ground_y() -> float:
	return arena_floor_y - boss_half_height


func get_hits_taken() -> int:
	return clampi(max_health - current_health, 0, max_health)


func get_difficulty_level() -> int:
	return get_hits_taken()


func get_phase() -> int:
	if current_health >= 8:
		return 1
	if current_health >= 5:
		return 2
	if current_health >= 2:
		return 3
	return 4


func get_shuriken_pattern_name() -> String:
	var h := get_hits_taken()
	match h:
		0: return "SINGLE"
		1: return "SINGLE_FAST"
		2: return "DOUBLE_VOLLEY"
		3: return "DOUBLE_VOLLEY_TIGHT"
		4: return "TRIPLE_SPREAD"
		5: return "TRIPLE_SPREAD_FAST"
		6: return "TRIPLE_STACKED"
		7: return "TRIPLE_STACKED_ALT"
		8: return "TRIPLE_STACKED_COMBO"
		_: return "ENRAGED_TRIPLE_COMBO"


func get_available_abilities() -> Array[String]:
	## All 5 powers are active from the very start of the fight (10 HP).
	return ["TELEPORT", "SHURIKEN", "CURVED_ARROW", "FLY_AERIAL", "SLASH_DASH"]


func get_boss_state() -> int:
	return int(current_state)


func get_state_name() -> String:
	match current_state:
		BossState.INTRO: return "INTRO"
		BossState.RECOVER: return "RECOVER"
		BossState.WINDUP: return "WINDUP"
		BossState.SLASH_DASH: return "SLASH_DASH"
		BossState.TELEPORT_OUT: return "TELEPORT_OUT"
		BossState.THROW_VOLLEY: return "THROW_VOLLEY"
		BossState.ARROW_SHOT: return "ARROW_SHOT"
		BossState.FLY_ASCEND: return "FLY_ASCEND"
		BossState.FLY_ATTACK: return "FLY_ATTACK"
		BossState.FLY_DESCEND: return "FLY_DESCEND"
		BossState.HURT: return "HURT"
		BossState.DEFEATED: return "DEFEATED"
		BossState.PLATFORM_MOVE: return "PLATFORM_MOVE"
		BossState.PLATFORM_JUMP: return "PLATFORM_JUMP"
		BossState.PLATFORM_DROP: return "PLATFORM_DROP"
	return "UNKNOWN"


func is_vulnerable_now() -> bool:
	return not is_dead and current_state != BossState.TELEPORT_OUT and current_state != BossState.DEFEATED and _hurt_invuln_timer <= 0.0


func _set_collisions_active(active: bool) -> void:
	if active and not is_dead:
		collision_layer = _base_body_layer
		collision_mask = 2
		if collision_shape:
			collision_shape.set_deferred("disabled", false)
		if hurtbox:
			hurtbox.collision_layer = _base_hurt_layer
			hurtbox.collision_mask = _base_hurt_mask
			hurtbox.set_deferred("monitoring", true)
			hurtbox.set_deferred("monitorable", true)
		if hurtbox_col:
			hurtbox_col.set_deferred("disabled", false)
	else:
		collision_layer = 0
		collision_mask = 0
		if collision_shape:
			collision_shape.set_deferred("disabled", true)
		if hurtbox:
			hurtbox.collision_layer = 0
			hurtbox.collision_mask = 0
			hurtbox.set_deferred("monitoring", false)
			hurtbox.set_deferred("monitorable", false)
		if hurtbox_col:
			hurtbox_col.set_deferred("disabled", true)


func try_receive_shuriken_hit(_damage: int = 1, _hit_part: Node = null) -> int:
	## Return codes: 1 = dealt 1 HP damage, 0 = brief hurt-invuln deflection (shuriken recovers), -1 = vanished/dead.
	if is_dead or current_state == BossState.TELEPORT_OUT or current_state == BossState.DEFEATED:
		return -1
	if _hurt_invuln_timer > 0.0:
		return 0
	# Strictly 1 HP per Shuriken hit regardless of caller damage value
	take_hit(1)
	return 1


func take_hit(_damage: int = 1) -> void:
	if is_dead or current_state == BossState.DEFEATED:
		return
	if _hurt_invuln_timer > 0.0:
		return

	current_health = maxi(0, current_health - 1)
	_hurt_invuln_timer = 0.28
	boss_health_changed.emit(current_health, max_health)

	if current_health <= 0:
		_trigger_defeat()
		return

	var new_phase := get_phase()
	current_phase = new_phase
	if new_phase != _last_phase_seen:
		_last_phase_seen = new_phase
		boss_phase_changed.emit(new_phase)

	last_pattern_used = get_shuriken_pattern_name()
	boss_difficulty_escalated.emit(get_hits_taken(), last_pattern_used)

	if AudioManager:
		AudioManager.play_sfx("enemy_hit")

	# Emit strictly 1 collectible Shuriken drop anchored at boss impact away from player
	var player := _get_active_player()
	var drop_dir := 1.0
	if player and is_instance_valid(player):
		drop_dir = 1.0 if global_position.x >= player.global_position.x else -1.0
	elif global_position.x > (arena_left_x + arena_right_x) * 0.5:
		drop_dir = -1.0
	boss_hit_drop_requested.emit(global_position + Vector2(drop_dir * 12.0, -8.0), drop_dir)

	# Brief readable hurt stagger; after hurt, actively reposition/navigate platforms
	velocity = Vector2.ZERO
	_queued_followup = -1
	collision_mask = 2
	current_state = BossState.HURT
	_nav_after_recover = true
	_hide_windup_ring()
	_spawn_ring_burst(global_position, Color(1.0, 0.94, 0.82, 0.88), 2.5, 0.24)
	var ht := get_hits_taken()
	if ht in [2, 4, 6, 8, 9]:
		_spawn_ring_burst(global_position, Color(1.0, 0.62, 0.18, 0.78), 3.3, 0.34)
		var tag := "DOUBLE!"
		if ht == 4:
			tag = "TRIPLE!"
		elif ht == 6:
			tag = "AERIAL!"
		elif ht == 8:
			tag = "COMBO!"
		elif ht == 9:
			tag = "ENRAGED!"
		_spawn_callout(tag, Color(1.0, 0.86, 0.32, 1.0) if ht < 9 else Color(1.0, 0.34, 0.44, 1.0))
	_state_timer = maxf(0.18, 0.26 - float(get_hits_taken()) * 0.008)
	if alert_icon:
		alert_icon.visible = false
		alert_icon.text = "!"
	if sprite and _tex_hurt:
		sprite.texture = _tex_hurt
		sprite.modulate = Color(1.0, 0.86, 0.90, 1.0)
		sprite.scale = Vector2(1.26, 0.78)
		var stw := create_tween()
		stw.tween_property(sprite, "scale", Vector2.ONE, 0.18)


func _trigger_defeat() -> void:
	if _defeat_emitted:
		return
	_defeat_emitted = true
	is_dead = true
	current_state = BossState.DEFEATED
	velocity = Vector2.ZERO
	_set_collisions_active(false)
	set_physics_process(false)
	global_position.y = minf(global_position.y, _ground_y())

	_hide_windup_ring()
	_spawn_ring_burst(global_position, Color(1.0, 0.34, 0.44, 0.92), 3.6, 0.38)
	_spawn_ring_burst(global_position, Color(1.0, 0.88, 0.42, 0.84), 2.8, 0.46)
	_spawn_ring_burst(global_position, Color(1.0, 1.0, 1.0, 0.75), 2.0, 0.24)
	if alert_icon:
		alert_icon.visible = false
		alert_icon.text = "!"
	if aura_ring:
		aura_ring.visible = false
	if sprite:
		sprite.visible = true
		if _tex_defeat:
			sprite.texture = _tex_defeat
		sprite.modulate = Color(1.0, 0.90, 0.90, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(1.0, 0.25, 0.42, 1.0), 0.16)
		tw.tween_property(self, "global_position:y", _ground_y(), 0.22)
		tw.tween_property(sprite, "modulate", Color(1.0, 0.88, 0.52, 0.95), 0.24)
		tw.tween_property(sprite, "scale", Vector2(1.22, 0.72), 0.35)
		tw.parallel().tween_property(sprite, "modulate:a", 0.0, 0.48)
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
	## Rewarded revive preserves boss HP and per-hit escalation; moves boss safely onto opposite Ground lane.
	var player := _get_active_player()
	var px := player.global_position.x if (player and is_instance_valid(player)) else 164.0
	var safe_x := 762.0 if px < (arena_left_x + arena_right_x) * 0.5 else 198.0
	global_position = Vector2(safe_x, _ground_y())
	velocity = Vector2.ZERO
	_hurt_invuln_timer = 0.0
	_queued_followup = -1
	_camp_timer = 0.0
	_attacks_on_station = 0
	_last_player_station = "Ground"
	_player_station_changed_flag = false
	_forced_next_action = -1
	_first_engagement_pending = false
	_hide_windup_ring()
	current_station_id = "Ground"
	_set_collisions_active(true)
	if sprite:
		sprite.visible = true
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
	_nav_after_recover = true
	_enter_recover_state(1.05)


func _on_full_run_reset() -> void:
	is_dead = false
	_defeat_emitted = false
	current_health = max_health
	current_phase = 1
	_last_phase_seen = 1
	_pattern_step = 0
	_queued_followup = -1
	_hurt_invuln_timer = 0.0
	_volley_shots_left = 0
	_volley_index = 0
	_fly_shots_left = 0
	_camp_timer = 0.0
	_combo_toggle = 0
	_attacks_on_station = 0
	_last_player_station = "Ground"
	_player_station_changed_flag = false
	_ai_decision_count = 0
	_last_attack_type = -1
	_first_engagement_pending = true
	_forced_next_action = -1
	last_pattern_used = "SINGLE"
	global_position = Vector2(_spawn_pos.x, _ground_y())
	velocity = Vector2.ZERO
	current_station_id = _detect_station_for_point(global_position)
	last_station_id = ""
	visited_stations = [current_station_id]
	_recent_stations = [current_station_id]
	_hide_windup_ring()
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


func _apply_gravity_and_slide(delta: float, clamp_to_station: bool = true) -> void:
	if not is_on_floor():
		velocity.y += PLATFORM_GRAVITY * delta
	else:
		velocity.y = maxf(0.0, velocity.y)
	move_and_slide()
	if clamp_to_station and is_on_floor() and stations.has(current_station_id):
		var st: Dictionary = stations[current_station_id]
		global_position.x = clampf(global_position.x, float(st["min_x"]), float(st["max_x"]))
	# Absolute floor safeguard prevents falling out of arena under any circumstance
	if global_position.y >= _ground_y():
		global_position.y = _ground_y()
		velocity.y = 0.0
		if current_station_id != "Ground" and current_state != BossState.PLATFORM_JUMP:
			_record_station("Ground")
	global_position.x = clampf(global_position.x, arena_left_x + 4.0, arena_right_x - 4.0)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_anim_timer += delta
	_hurt_invuln_timer = maxf(0.0, _hurt_invuln_timer - delta)
	_state_timer = maxf(0.0, _state_timer - delta)

	var h := get_hits_taken()
	if aura_ring:
		aura_ring.visible = (h >= 5 and current_state != BossState.TELEPORT_OUT)
		if aura_ring.visible:
			var intensity := 0.88 + float(h - 5) * 0.05
			var p := intensity + 0.12 * absf(sin(_anim_timer * (8.0 + float(h))))
			aura_ring.scale = Vector2(p, p)
			aura_ring.color = Color(1.0, 0.34 if h >= 9 else 0.16, 0.34, 0.18 + float(h - 5) * 0.03)

	var player := _get_active_player()
	if player and is_instance_valid(player):
		if absf(player.global_position.x - _last_player_x) < 52.0:
			_camp_timer += delta
		else:
			_camp_timer = 0.0
			_last_player_x = player.global_position.x
		var cur_p_station := _detect_station_for_point(player.global_position)
		if cur_p_station != _last_player_station:
			_last_player_station = cur_p_station
			_player_station_changed_flag = true

	match current_state:
		BossState.INTRO:
			_face_player(player)
			velocity.x = 0.0
			_apply_gravity_and_slide(delta, false)
			if _state_timer <= 0.0:
				if _first_engagement_pending:
					_begin_opening_engagement(player)
				else:
					_begin_platform_navigation(player)
		BossState.RECOVER:
			_face_player(player)
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			_apply_gravity_and_slide(delta, true)
			_apply_idle_texture()
			if _state_timer <= 0.0:
				if _nav_after_recover:
					_begin_platform_navigation(player)
				else:
					_schedule_next_attack(player)
		BossState.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			_apply_gravity_and_slide(delta, true)
			if _state_timer <= 0.0:
				if sprite:
					sprite.modulate = Color.WHITE
				_nav_after_recover = true
				_enter_recover_state(_get_phase_recover_time() * 0.45)
		BossState.PLATFORM_MOVE:
			_process_platform_move(delta, player)
		BossState.PLATFORM_JUMP:
			_process_platform_jump(delta, player)
		BossState.PLATFORM_DROP:
			_process_platform_drop(delta, player)
		BossState.WINDUP:
			_face_player(player)
			velocity.x = 0.0
			_apply_gravity_and_slide(delta, true)
			if sprite:
				sprite.position.x = sin(_anim_timer * 48.0) * 1.9
			if _state_timer <= 0.0:
				if sprite:
					sprite.position = Vector2.ZERO
				_execute_pending_action(player)
		BossState.SLASH_DASH:
			velocity.x = float(_dash_dir) * _get_dash_speed()
			_apply_gravity_and_slide(delta, true)
			if _state_timer <= 0.0:
				velocity.x = 0.0
				_finish_action_or_followup(player)
		BossState.TELEPORT_OUT:
			if _state_timer <= 0.0:
				_complete_teleport(player)
		BossState.THROW_VOLLEY:
			_face_player(player)
			velocity.x = 0.0
			_apply_gravity_and_slide(delta, true)
			_volley_timer -= delta
			if _volley_shots_left > 0 and _volley_timer <= 0.0:
				_emit_volley_step(player)
			if _volley_shots_left <= 0 and _state_timer <= 0.0:
				_finish_action_or_followup(player)
		BossState.ARROW_SHOT:
			_face_player(player)
			velocity.x = 0.0
			_apply_gravity_and_slide(delta, true)
			if _state_timer <= 0.0:
				_fire_boss_arrow(player)
				_finish_action_or_followup(player)
		BossState.FLY_ASCEND:
			collision_mask = 0
			global_position.y = move_toward(global_position.y, _fly_target_y, 285.0 * delta)
			_face_player(player)
			if absf(global_position.y - _fly_target_y) <= 2.0:
				current_state = BossState.FLY_ATTACK
				var fly_shots := get_fly_shot_count()
				_fly_shots_left = fly_shots
				_fly_timer = 0.24
				_fly_drift_dir = -1.0 if global_position.x > 480.0 else 1.0
				_state_timer = 0.72 + float(fly_shots) * 0.28
		BossState.FLY_ATTACK:
			_face_player(player)
			var drift_spd := 78.0 + float(h) * 8.0
			global_position.x += _fly_drift_dir * drift_spd * delta
			if global_position.x <= 122.0:
				global_position.x = 122.0
				_fly_drift_dir = 1.0
			elif global_position.x >= 838.0:
				global_position.x = 838.0
				_fly_drift_dir = -1.0
			global_position.y = _fly_target_y + sin(_anim_timer * 6.5) * 6.0
			_fly_timer -= delta
			if _fly_shots_left > 0 and _fly_timer <= 0.0:
				if h >= 6 and _fly_shots_left % 2 == 0:
					_fire_boss_shuriken_at(player, global_position + Vector2(20.0 * float(facing_direction), 4.0), deg_to_rad(14.0))
				else:
					_fire_boss_arrow(player)
				_fly_shots_left -= 1
				_fly_timer = maxf(0.32, 0.46 - float(h) * 0.015)
			if _fly_shots_left <= 0 and _state_timer <= 0.0:
				var land_id := _pick_landing_station_after_fly(player)
				target_station_id = land_id
				_jump_target_pos = Vector2(
					clampf(global_position.x, float(stations[land_id]["min_x"]), float(stations[land_id]["max_x"])),
					float(stations[land_id]["center_y"])
				)
				_jump_target_surface_y = float(stations[land_id]["surface_y"])
				collision_mask = 2 if (global_position.y + boss_half_height <= _jump_target_surface_y + 4.0) else 0
				current_state = BossState.FLY_DESCEND
		BossState.FLY_DESCEND:
			global_position.x = move_toward(global_position.x, _jump_target_pos.x, 220.0 * delta)
			global_position.y = move_toward(global_position.y, _jump_target_pos.y, 295.0 * delta)
			if absf(global_position.y - _jump_target_pos.y) <= 3.0:
				global_position = _jump_target_pos
				velocity = Vector2.ZERO
				collision_mask = 2
				_record_station(target_station_id if target_station_id != "" else "Ground")
				_finish_action_or_followup(player)


func _pick_landing_station_after_fly(player: Node2D) -> String:
	## Land smoothly on a reachable elevated platform below the boss (or Ground) keeping safe spacing from player.
	var px := player.global_position.x if (player and is_instance_valid(player)) else 164.0
	var best_id := "Ground"
	var best_score := -INF
	for id in ["MidLeft", "MidRight", "LowLeft", "LowRight", "Ground"]:
		var st: Dictionary = stations[id]
		var surf_y: float = float(st["surface_y"])
		if surf_y < global_position.y + 12.0:
			continue
		var cx := clampf(global_position.x, float(st["min_x"]), float(st["max_x"]))
		var dist_x := absf(cx - global_position.x)
		var pdist := absf(cx - px)
		if pdist < 90.0:
			continue
		# Favor elevated platforms near boss so fight flows organically across tiers
		var elev_bonus := 95.0 if id != "Ground" else 0.0
		var score := elev_bonus - dist_x * 0.5 - absf(pdist - IDEAL_FIGHT_DIST) * 0.2
		if score > best_score:
			best_score = score
			best_id = id
	return best_id


func _get_move_speed() -> float:
	return 196.0 + float(get_hits_taken()) * 14.0


func _has_dash_room_toward(player: Node2D) -> bool:
	if not player or not is_instance_valid(player):
		return false
	var dir_x := 1.0 if player.global_position.x >= global_position.x else -1.0
	if current_station_id == "Ground" or not stations.has(current_station_id):
		var room := (arena_right_x - global_position.x) if dir_x > 0.0 else (global_position.x - arena_left_x)
		return room >= 88.0
	var st: Dictionary = stations[current_station_id]
	var edge_room := (float(st["max_x"]) - global_position.x) if dir_x > 0.0 else (global_position.x - float(st["min_x"]))
	return edge_room >= 88.0


func _begin_opening_engagement(player: Node2D) -> void:
	## Dynamic, fair opening: never passive-sniped, never instant unavoidable hit.
	_first_engagement_pending = false
	_spawn_ring_burst(global_position, Color(1.0, 0.28, 0.42, 0.85), 2.1, 0.24)
	if not player or not is_instance_valid(player):
		_schedule_next_attack(player)
		return
	var p_station := _detect_station_for_point(player.global_position)
	var pdist := absf(global_position.x - player.global_position.x)
	_last_player_station = p_station
	_player_station_changed_flag = false
	if p_station == "Ground" and pdist > 360.0:
		_forced_next_action = int(BossState.THROW_VOLLEY)
		_nav_target_x = clampf(player.global_position.x + 280.0, arena_left_x + 48.0, arena_right_x - 48.0)
		current_state = BossState.PLATFORM_MOVE
		_state_timer = 0.42
		_apply_idle_texture()
	else:
		_forced_next_action = int(BossState.ARROW_SHOT)
		var opener_dest := "LowRight" if player.global_position.x < 480.0 else "LowLeft"
		_start_station_transition(opener_dest, player)


func _compute_spacing_x_on_station(station_id: String, player_x: float) -> float:
	var st: Dictionary = stations[station_id]
	var min_x: float = float(st["min_x"])
	var max_x: float = float(st["max_x"])
	var side := 1.0 if global_position.x >= player_x else -1.0
	var desired := player_x + side * IDEAL_FIGHT_DIST
	if desired < min_x or desired > max_x:
		var alt := player_x - side * IDEAL_FIGHT_DIST
		if alt >= min_x and alt <= max_x:
			desired = alt
	return clampf(desired, min_x, max_x)


func _choose_next_station(player: Node2D) -> String:
	## Smart pursuit & anti-camping platform selection across the 6-station arena graph.
	var p_pos := player.global_position if (player and is_instance_valid(player)) else Vector2(164.0, 395.0)
	var player_station := _detect_station_for_point(p_pos)
	var cur_st: Dictionary = stations.get(current_station_id, stations["Ground"])
	var conns: Array = cur_st["connections"]

	var pdist := absf(global_position.x - p_pos.x)
	# 1. Pursue player across platforms while respecting flanking combat distance & occasional surprise angles!
	if player_station != current_station_id:
		var step := _bfs_next_station(current_station_id, player_station)
		var player_on_compact := (player_station != "Ground")
		var try_surprise := (get_hits_taken() >= 2 and current_station_id in ["Ground", "HighCenter"] and conns.size() > 1 and ((_ai_decision_count % 3 == 2) or _recent_stations.count(step) >= 2))
		# If next step would drop boss onto the player on a compact platform while close horizontally, OR boss chooses a surprise flank angle:
		if ((step == player_station and player_on_compact and pdist < MAX_FIGHT_DIST) or try_surprise) and conns.size() > 1:
			var flank_id := ""
			var flank_score := -INF
			for c in conns:
				var cid := str(c)
				if cid == player_station:
					continue
				if try_surprise and cid == step and conns.size() > 2:
					continue
				var cst: Dictionary = stations[cid]
				var fd := absf(float(cst["center_x"]) - p_pos.x)
				var fscore := -absf(fd - IDEAL_FIGHT_DIST) * 0.5
				if fd >= MIN_FIGHT_DIST:
					fscore += 65.0
				if cid != "Ground":
					fscore += 38.0
				if not _recent_stations.has(cid):
					fscore += 42.0
				elif _recent_stations.count(cid) >= 2:
					fscore -= 60.0
				if fscore > flank_score:
					flank_score = fscore
					flank_id = cid
			if flank_id != "" and flank_id != current_station_id:
				return flank_id
		if step != current_station_id:
			return step

	# 2. Anti-camp, platform-change reaction & fighting-distance reposition
	var too_far_ground := (current_station_id == "Ground" and pdist > MAX_FIGHT_DIST and (_ai_decision_count % 2 == 1))
	var should_relocate := (_attacks_on_station >= 1) or (_camp_timer >= 1.6) or (pdist < MIN_FIGHT_DIST and current_station_id != "Ground") or _player_station_changed_flag or too_far_ground
	if should_relocate and not conns.is_empty():
		var best_id := ""
		var best_score := -INF
		var idx := 0
		var surprise_idx := _ai_decision_count % conns.size()
		for c in conns:
			var cid := str(c)
			var cst: Dictionary = stations[cid]
			var cx := float(cst["center_x"])
			var cy := float(cst["center_y"])
			var d_player := absf(cx - p_pos.x)
			var score := -absf(d_player - IDEAL_FIGHT_DIST) * 0.45
			if d_player >= MIN_FIGHT_DIST:
				score += 42.0
			else:
				score -= 35.0
			if cid != last_station_id:
				score += 62.0
			else:
				score -= 45.0
			if _recent_stations.count(cid) >= 2:
				score -= 70.0
			# Encourage visiting elevated platforms instead of camping Ground
			if current_station_id == "Ground" and cid != "Ground":
				score += 92.0
			if cid == "HighCenter" and player_station in ["MidLeft", "MidRight", "HighCenter"]:
				score += 48.0
			if absf(cy - p_pos.y) < 110.0:
				score += 34.0
			if idx == surprise_idx:
				score += 24.0
			idx += 1
			if score > best_score:
				best_score = score
				best_id = cid
		if best_id != "":
			return best_id

	return current_station_id


func _begin_platform_navigation(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		_schedule_next_attack(player)
		return
	_ai_decision_count += 1
	var next_id := _choose_next_station(player)
	_player_station_changed_flag = false
	if next_id != current_station_id and stations.has(next_id):
		_start_station_transition(next_id, player)
		return

	# Stay on current station briefly to reposition at intelligent fighting spacing before attacking
	var target_x := _compute_spacing_x_on_station(current_station_id, player.global_position.x)
	if absf(target_x - global_position.x) > 28.0:
		_nav_target_x = target_x
		current_state = BossState.PLATFORM_MOVE
		_state_timer = maxf(0.28, 0.62 - float(get_hits_taken()) * 0.03)
		_apply_idle_texture()
	else:
		_schedule_next_attack(player)


func _start_station_transition(dest_id: String, player: Node2D) -> void:
	if not stations.has(dest_id):
		_schedule_next_attack(player)
		return
	var cur_surf: float = float(stations[current_station_id]["surface_y"])
	var dst_st: Dictionary = stations[dest_id]
	var dst_surf: float = float(dst_st["surface_y"])
	var p_x := player.global_position.x if (player and is_instance_valid(player)) else 164.0
	var land_x := _compute_spacing_x_on_station(dest_id, p_x)
	# Avoid jumping directly onto player's head if both share the target platform
	if _detect_station_for_point(player.global_position if (player and is_instance_valid(player)) else Vector2.ZERO) == dest_id:
		if absf(land_x - p_x) < 110.0:
			var push_r := float(dst_st["max_x"])
			var push_l := float(dst_st["min_x"])
			land_x = push_r if absf(push_r - p_x) >= absf(push_l - p_x) else push_l

	target_station_id = dest_id
	_jump_target_pos = Vector2(land_x, dst_surf - boss_half_height)
	_jump_target_surface_y = dst_surf

	# Moving DOWN onto a lower platform or Ground -> clean drop-through solved to land smoothly on target!
	if dst_surf > cur_surf + 16.0:
		current_state = BossState.PLATFORM_DROP
		_drop_origin_surface_y = cur_surf
		_drop_elapsed = 0.0
		collision_mask = 0
		var v0 := 90.0
		var dy_drop := maxf(16.0, dst_surf - cur_surf)
		var t_drop := maxf(0.22, (-v0 + sqrt(v0 * v0 + 2.0 * PLATFORM_GRAVITY * dy_drop)) / PLATFORM_GRAVITY)
		velocity = Vector2(clampf((land_x - global_position.x) / t_drop, -380.0, 380.0), v0)
		facing_direction = 1 if velocity.x >= 0.0 else -1
		_update_facing()
		if sprite and _tex_fly:
			sprite.texture = _tex_fly
		return

	# Jumping UP or across horizontally -> exact kinematic parabola with real gravity!
	var dy := _jump_target_pos.y - global_position.y
	var apex_above_highest := 42.0
	var highest_y := minf(global_position.y, _jump_target_pos.y) - apex_above_highest
	var rise := maxf(24.0, global_position.y - highest_y)
	var fall := maxf(16.0, _jump_target_pos.y - highest_y)
	var vy := -sqrt(2.0 * PLATFORM_GRAVITY * rise)
	var t_up := absf(vy) / PLATFORM_GRAVITY
	var t_down := sqrt(2.0 * fall / PLATFORM_GRAVITY)
	var total_t := maxf(0.32, t_up + t_down)
	var dx := _jump_target_pos.x - global_position.x

	_jump_elapsed = 0.0
	_jump_flight_time = total_t
	_jump_vx = clampf(dx / total_t, -420.0, 420.0)
	velocity = Vector2(_jump_vx, vy)
	facing_direction = 1 if dx >= 0.0 else -1
	_update_facing()
	collision_mask = 2
	current_state = BossState.PLATFORM_JUMP
	if sprite and _tex_fly:
		sprite.texture = _tex_fly


func start_jump_to_station(dest_id: String, player: Node2D = null) -> void:
	## Public helper (used by AI and automated tests) to trigger a physics jump/drop onto any valid station.
	_start_station_transition(dest_id, player if player else _get_active_player())


func _process_platform_move(delta: float, player: Node2D) -> void:
	var spd := _get_move_speed()
	var dx := _nav_target_x - global_position.x
	if absf(dx) > 10.0:
		velocity.x = signf(dx) * spd
		facing_direction = 1 if dx >= 0.0 else -1
		_update_facing()
	else:
		velocity.x = 0.0
		_face_player(player)
	_apply_gravity_and_slide(delta, true)
	if sprite:
		sprite.texture = _tex_enraged if (get_hits_taken() >= 8 and _tex_enraged) else _tex_idle
	if absf(dx) <= 10.0 or _state_timer <= 0.0:
		velocity.x = 0.0
		_schedule_next_attack(player)


func _process_platform_jump(delta: float, player: Node2D) -> void:
	_jump_elapsed += delta
	velocity.x = _jump_vx
	velocity.y += PLATFORM_GRAVITY * delta

	# Disable floor collision while rising or still above higher target to pass cleanly through one-way slabs
	if velocity.y < 0.0 or (global_position.y + boss_half_height) < (_jump_target_surface_y - 10.0):
		collision_mask = 0
	else:
		collision_mask = 2

	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left_x + 4.0, arena_right_x - 4.0)

	var landed := false
	if velocity.y >= 0.0 and _jump_elapsed >= _jump_flight_time * 0.45:
		if is_on_floor() and absf((global_position.y + boss_half_height) - _jump_target_surface_y) <= 14.0:
			landed = true
		elif (global_position.y + boss_half_height) >= _jump_target_surface_y and _jump_elapsed >= _jump_flight_time * 0.85:
			global_position.y = _jump_target_surface_y - boss_half_height
			landed = true
	if global_position.y >= _ground_y():
		global_position.y = _ground_y()
		velocity = Vector2.ZERO
		collision_mask = 2
		_record_station("Ground")
		_schedule_next_attack(player)
		return

	if landed:
		velocity = Vector2.ZERO
		collision_mask = 2
		var st: Dictionary = stations[target_station_id]
		global_position.x = clampf(global_position.x, float(st["min_x"]), float(st["max_x"]))
		global_position.y = float(st["center_y"])
		_record_station(target_station_id)
		_face_player(player)
		_schedule_next_attack(player)


func _process_platform_drop(delta: float, player: Node2D) -> void:
	_drop_elapsed += delta
	velocity.y += PLATFORM_GRAVITY * delta
	# Pass cleanly through origin and intermediate one-way slabs; re-enable collision right before target surface!
	if (global_position.y + boss_half_height) >= (_jump_target_surface_y - 18.0):
		collision_mask = 2
	else:
		collision_mask = 0
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left_x + 4.0, arena_right_x - 4.0)

	var landed := false
	if (is_on_floor() and (global_position.y + boss_half_height) >= _jump_target_surface_y - 10.0) or (global_position.y + boss_half_height) >= _jump_target_surface_y:
		landed = true
	if landed or global_position.y >= _ground_y():
		var land_id := "Ground" if global_position.y >= _ground_y() - 6.0 else target_station_id
		var st: Dictionary = stations[land_id]
		global_position.y = float(st["center_y"])
		global_position.x = clampf(global_position.x, float(st["min_x"]), float(st["max_x"]))
		velocity = Vector2.ZERO
		collision_mask = 2
		_record_station(land_id)
		_face_player(player)
		_schedule_next_attack(player)


func get_phase_recover_time() -> float:
	return _get_phase_recover_time()


func _get_phase_recover_time() -> float:
	# Strictly decreases on every hit with fair breathing room: 0.96s (10 HP) -> 0.42s (1 HP)
	return maxf(0.42, 0.96 - float(get_hits_taken()) * 0.060)


func get_phase_windup_time() -> float:
	return _get_phase_windup_time()


func _get_phase_windup_time() -> float:
	# Strictly decreases per hit while preserving crisp reaction time: 0.58s (10 HP) -> 0.382s (1 HP)
	return maxf(0.38, 0.58 - float(get_hits_taken()) * 0.022)


func get_dash_speed() -> float:
	return _get_dash_speed()


func _get_dash_speed() -> float:
	# Strictly increases per hit: 325 (10 HP) -> 442 (1 HP)
	return 325.0 + float(get_hits_taken()) * 13.0


func get_projectile_speed() -> float:
	# Modest fair scaling (+15% total) so difficulty comes from AI, patterns, & combos: 258 (10 HP) -> 298.5 (1 HP)
	return 258.0 + float(get_hits_taken()) * 4.5


func get_teleport_duration() -> float:
	return maxf(0.22, 0.34 - float(get_hits_taken()) * 0.013)


func get_fly_shot_count() -> int:
	var h := get_hits_taken()
	if h <= 2:
		return 1
	if h <= 7:
		return 2
	return 3


func _apply_idle_texture() -> void:
	if not sprite:
		return
	sprite.position = Vector2.ZERO
	sprite.texture = _tex_enraged if (get_hits_taken() >= 8 and _tex_enraged) else _tex_idle


func _face_player(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		return
	var desired := 1 if (player.global_position.x - global_position.x) >= 0.0 else -1
	if desired != facing_direction:
		facing_direction = desired
		_update_facing()


func _enter_intro_state() -> void:
	current_state = BossState.INTRO
	_state_timer = 0.62
	_set_collisions_active(true)
	if alert_icon:
		alert_icon.visible = false
	_apply_idle_texture()


func _enter_recover_state(duration: float) -> void:
	current_state = BossState.RECOVER
	_state_timer = duration
	_set_collisions_active(true)
	if alert_icon:
		alert_icon.visible = false
	_apply_idle_texture()


func _finish_action_or_followup(player: Node2D) -> void:
	_attacks_on_station += 1
	if _queued_followup >= 0:
		var next_act: BossState = _queued_followup as BossState
		_queued_followup = -1
		_begin_windup(next_act, _get_phase_windup_time() * 0.88)
		return
	_nav_after_recover = true
	_enter_recover_state(_get_phase_recover_time() * 0.72)


func _schedule_next_attack(player: Node2D = null) -> void:
	var h := get_hits_taken()
	var chosen: BossState = BossState.THROW_VOLLEY
	var used_forced := false

	if _forced_next_action >= 0:
		chosen = _forced_next_action as BossState
		_forced_next_action = -1
		used_forced = true
	else:
		var p_valid := (player != null and is_instance_valid(player))
		var pdist := absf(player.global_position.x - global_position.x) if p_valid else IDEAL_FIGHT_DIST
		var dy := absf(player.global_position.y - global_position.y) if p_valid else 0.0
		var same_tier := dy <= 58.0
		var dash_room := _has_dash_room_toward(player) if p_valid else false
		var pool: Array[BossState] = []

		if pdist < MIN_FIGHT_DIST:
			# Too close: punish with close-range slash (if aligned & room) or evade/elevate cleanly
			if same_tier and dash_room and _last_attack_type != int(BossState.SLASH_DASH):
				pool = [BossState.SLASH_DASH, BossState.TELEPORT_OUT]
			elif h >= 4:
				pool = [BossState.TELEPORT_OUT, BossState.FLY_ASCEND]
			else:
				pool = [BossState.TELEPORT_OUT, BossState.FLY_ASCEND]
		elif pdist > MAX_FIGHT_DIST:
			# Too far: pressure with arcing arrow or aerial gap-closer, or teleport closer
			if h >= 4:
				pool = [BossState.ARROW_SHOT, BossState.FLY_ASCEND, BossState.TELEPORT_OUT]
			else:
				pool = [BossState.ARROW_SHOT, BossState.TELEPORT_OUT, BossState.FLY_ASCEND]
		else:
			# Suitable fighting range: adapt to vertical alignment and hit-tier escalation
			if h <= 1:
				if same_tier:
					pool = [BossState.THROW_VOLLEY, BossState.ARROW_SHOT, BossState.FLY_ASCEND, BossState.TELEPORT_OUT]
				else:
					pool = [BossState.ARROW_SHOT, BossState.FLY_ASCEND, BossState.THROW_VOLLEY]
			elif h <= 3:
				pool = [BossState.THROW_VOLLEY, BossState.ARROW_SHOT, BossState.THROW_VOLLEY, BossState.FLY_ASCEND, BossState.TELEPORT_OUT]
			elif h <= 5:
				pool = [BossState.THROW_VOLLEY, BossState.ARROW_SHOT, BossState.FLY_ASCEND, BossState.THROW_VOLLEY, BossState.TELEPORT_OUT]
			elif h <= 7:
				pool = [BossState.FLY_ASCEND, BossState.THROW_VOLLEY, BossState.ARROW_SHOT, BossState.FLY_ASCEND, BossState.TELEPORT_OUT]
			else:
				pool = [BossState.THROW_VOLLEY, BossState.FLY_ASCEND, BossState.ARROW_SHOT, BossState.TELEPORT_OUT, BossState.FLY_ASCEND]
			if same_tier and dash_room and h >= 2:
				pool.append(BossState.SLASH_DASH)

		# Anti-camping override: punish stationary players with arcing arrow or aerial assault
		if _camp_timer >= 1.8 and p_valid:
			_camp_timer = 0.0
			chosen = BossState.ARROW_SHOT if (_pattern_step % 2 == 0) else BossState.FLY_ASCEND
		else:
			chosen = pool[_pattern_step % pool.size()]
			if pool.size() > 1 and int(chosen) == _last_attack_type:
				chosen = pool[(_pattern_step + 1) % pool.size()]
		_pattern_step += 1

	# Guard SLASH_DASH against cross-height whiffs or dashing into compact platform edges
	if chosen == BossState.SLASH_DASH and player and (absf(player.global_position.y - global_position.y) > 58.0 or not _has_dash_room_toward(player)):
		chosen = BossState.ARROW_SHOT if (_pattern_step % 2 == 0) else BossState.THROW_VOLLEY

	_last_attack_type = int(chosen)

	# Progressive chained combos across tiers 5-6, 7-8, and 9-10 (always separated by readable windup)
	_queued_followup = -1
	if not used_forced:
		if h == 5 and chosen == BossState.THROW_VOLLEY:
			_queued_followup = int(BossState.ARROW_SHOT)
		elif h in [6, 7] and chosen == BossState.ARROW_SHOT:
			_queued_followup = int(BossState.TELEPORT_OUT)
		elif h in [6, 7] and chosen == BossState.FLY_ASCEND:
			_queued_followup = int(BossState.THROW_VOLLEY)
		elif h >= 8 and chosen == BossState.THROW_VOLLEY:
			_queued_followup = int(BossState.ARROW_SHOT if (_combo_toggle % 2 == 0) else BossState.TELEPORT_OUT)
			_combo_toggle += 1
		elif h >= 8 and chosen == BossState.FLY_ASCEND:
			_queued_followup = int(BossState.THROW_VOLLEY)
		elif h == 9 and chosen == BossState.SLASH_DASH:
			_queued_followup = int(BossState.TELEPORT_OUT)

	_begin_windup(chosen, _get_phase_windup_time())


func _begin_windup(action: BossState, duration: float) -> void:
	_pending_action = action
	current_state = BossState.WINDUP
	_state_timer = duration
	velocity.x = 0.0
	var ring_col := Color(1.0, 0.36, 0.24, 0.72)
	var glyph := "!"
	match action:
		BossState.ARROW_SHOT:
			ring_col = Color(1.0, 0.88, 0.24, 0.90)
			glyph = "^"
		BossState.FLY_ASCEND:
			ring_col = Color(0.86, 0.32, 1.0, 0.88)
			glyph = "*"
		BossState.SLASH_DASH:
			ring_col = Color(1.0, 0.14, 0.30, 0.92)
		BossState.TELEPORT_OUT:
			ring_col = Color(0.62, 0.30, 1.0, 0.88)
			glyph = "~"
	if alert_icon:
		alert_icon.text = glyph
		alert_icon.add_theme_color_override("font_color", Color(ring_col.r, ring_col.g, ring_col.b, 1.0))
		alert_icon.visible = true
	_ensure_windup_ring()
	if _windup_ring:
		_windup_ring.visible = true
		_windup_ring.default_color = ring_col
		_windup_ring.scale = Vector2(1.42, 1.42)
		var wtw := create_tween()
		wtw.tween_property(_windup_ring, "scale", Vector2(0.82, 0.82), maxf(0.12, duration))
	_update_muzzle_flare(action, ring_col, duration)
	if sprite and _tex_windup:
		sprite.texture = _tex_windup


func _execute_pending_action(player: Node2D) -> void:
	_hide_windup_ring()
	if alert_icon:
		alert_icon.visible = false
		alert_icon.text = "!"
	var h := get_hits_taken()
	match _pending_action:
		BossState.SLASH_DASH:
			current_state = BossState.SLASH_DASH
			_dash_dir = 1 if (player and player.global_position.x >= global_position.x) else -1
			facing_direction = _dash_dir
			_update_facing()
			_state_timer = 0.34 + (0.04 if h >= 7 else 0.0)
			if sprite and _tex_slash:
				sprite.texture = _tex_slash
		BossState.TELEPORT_OUT:
			_spawn_ring_burst(global_position, Color(0.64, 0.32, 1.0, 0.85), 2.2, 0.24)
			current_state = BossState.TELEPORT_OUT
			_state_timer = get_teleport_duration()
			_set_collisions_active(false)
			if sprite:
				sprite.visible = false
		BossState.THROW_VOLLEY:
			_setup_throw_volley(h)
		BossState.ARROW_SHOT:
			current_state = BossState.ARROW_SHOT
			_state_timer = 0.20
			if sprite and _tex_throw:
				sprite.texture = _tex_throw
		BossState.FLY_ASCEND:
			current_state = BossState.FLY_ASCEND
			_fly_target_y = minf(arena_floor_y - boss_half_height - fly_height_above_floor, global_position.y - 46.0)
			_fly_target_y = maxf(148.0, _fly_target_y)
			_state_timer = 0.54
			if sprite and _tex_fly:
				sprite.texture = _tex_fly


func _setup_throw_volley(h: int) -> void:
	current_state = BossState.THROW_VOLLEY
	_volley_index = 0
	_volley_timer = 0.04
	if h <= 1:
		_active_volley_mode = "SINGLE"
		_volley_shots_left = 1
		_state_timer = 0.28
	elif h <= 3:
		_active_volley_mode = "DOUBLE_VOLLEY"
		_volley_shots_left = 2
		_state_timer = 0.48 if h == 2 else 0.42
	elif h <= 5:
		_active_volley_mode = "TRIPLE_SPREAD"
		_volley_shots_left = 1  # Single burst emitting 3 spread angles simultaneously
		_state_timer = 0.36
	else:
		# Alternate spread fan and 3-lane vertical stacked barrage so patterns remain crisp & learnable
		var use_stacked := (h == 6 or h == 8 or (_combo_toggle % 2 == 0))
		if h == 7 or h == 9:
			_combo_toggle += 1
		if use_stacked:
			_active_volley_mode = "TRIPLE_STACKED"
			_volley_shots_left = 3  # Ground (396) -> Tier 2 (240) -> Tier 1 (316)
			_state_timer = 0.56 if h < 9 else 0.48
		else:
			_active_volley_mode = "TRIPLE_SPREAD"
			_volley_shots_left = 1
			_state_timer = 0.34
	last_pattern_used = _active_volley_mode
	if sprite and _tex_throw:
		sprite.texture = _tex_throw


func _emit_volley_step(player: Node2D) -> void:
	var dir_x := 1.0 if (player and player.global_position.x >= global_position.x) else float(facing_direction)
	var h := get_hits_taken()
	match _active_volley_mode:
		"SINGLE":
			_fire_boss_shuriken_at(player, global_position + Vector2(22.0 * dir_x, 4.0), 0.0)
			_volley_shots_left = 0
		"DOUBLE_VOLLEY":
			var y_off := 4.0 if _volley_index == 0 else -18.0
			_fire_boss_shuriken_at(player, global_position + Vector2(22.0 * dir_x, y_off), 0.0)
			_volley_index += 1
			_volley_shots_left -= 1
			_volley_timer = 0.24 if h == 2 else 0.19
		"TRIPLE_SPREAD":
			var origin := global_position + Vector2(22.0 * dir_x, -6.0)
			for deg in [-14.0, 0.0, 14.0]:
				_fire_boss_shuriken_at(player, origin, deg_to_rad(deg))
			_volley_shots_left = 0
		"TRIPLE_STACKED":
			# 3 distinguishable vertical lanes aligned to arena tiers: GROUND (396), TIER-2 (240), TIER-1 (316)
			var lane_y := arena_floor_y - 16.0
			if _volley_index == 1:
				lane_y = arena_floor_y - 172.0
			elif _volley_index == 2:
				lane_y = arena_floor_y - 96.0
			_fire_boss_shuriken_at(player, Vector2(global_position.x + 22.0 * dir_x, lane_y), 0.0)
			_volley_index += 1
			_volley_shots_left -= 1
			_volley_timer = 0.16 if h >= 9 else 0.19


func _complete_teleport(player: Node2D) -> void:
	## Teleports fairly onto a valid Ground or elevated shrine platform spot >= 155px away from player.
	var px := player.global_position.x if (player and is_instance_valid(player)) else 480.0
	var py := player.global_position.y if (player and is_instance_valid(player)) else 395.0
	var h := get_hits_taken()
	var candidates: Array[Dictionary] = []
	for cx in OPEN_LANE_CENTERS:
		candidates.append({"station": "Ground", "pos": Vector2(cx, _ground_y())})
	for id in ["LowLeft", "LowRight", "MidLeft", "MidRight", "HighCenter"]:
		var st: Dictionary = stations[id]
		candidates.append({"station": id, "pos": Vector2(float(st["center_x"]), float(st["center_y"]))})

	var chosen_id := "Ground"
	var chosen_pos := Vector2(762.0, _ground_y())
	var best_score := -INF
	for cand in candidates:
		var cid: String = str(cand["station"])
		var cpos: Vector2 = cand["pos"]
		var pdist := absf(cpos.x - px)
		if pdist < 155.0:
			continue
		var moved := cpos.distance_to(global_position)
		if moved < 110.0:
			continue
		var target_dist := 420.0 if h < 4 else 255.0
		var score := -absf(pdist - target_dist) + moved * 0.12
		# Mild preference to mix elevated platforms into teleports (never stuck on ground)
		if cid != "Ground":
			score += 36.0
		if absf(cpos.y - py) < 100.0:
			score += 22.0
		if cid != current_station_id:
			score += 28.0
		if score > best_score:
			best_score = score
			chosen_id = cid
			chosen_pos = cpos

	global_position = chosen_pos
	_spawn_ring_burst(chosen_pos, Color(0.84, 0.38, 1.0, 0.85), 2.2, 0.24)
	velocity = Vector2.ZERO
	_record_station(chosen_id)
	_face_player(player)
	_set_collisions_active(true)
	if sprite:
		sprite.visible = true
		sprite.modulate = Color.WHITE
	if h >= 3:
		var followup := BossState.THROW_VOLLEY if (_pattern_step % 2 == 0) else BossState.ARROW_SHOT
		_begin_windup(followup, _get_phase_windup_time() * 0.92)
	else:
		_nav_after_recover = false
		_enter_recover_state(_get_phase_recover_time() * 0.72)


func _fire_boss_shuriken_at(player: Node2D, spawn_pos: Vector2, angle_rad: float) -> void:
	if not ENEMY_SHURIKEN_SCENE or not get_parent():
		return
	var dir_x := 1.0 if (player and player.global_position.x >= global_position.x) else float(facing_direction)
	var dir_vec := Vector2(cos(angle_rad) * dir_x, sin(angle_rad)).normalized()
	var proj := ENEMY_SHURIKEN_SCENE.instantiate() as Area2D
	if not proj:
		return
	if "speed" in proj:
		proj.speed = get_projectile_speed()
	proj.modulate = Color(1.0, 0.88, 0.62, 1.0)
	proj.scale = Vector2(1.34, 1.34)
	var sh_halo := Polygon2D.new()
	sh_halo.z_index = -1
	sh_halo.color = Color(1.0, 0.26, 0.38, 0.56)
	sh_halo.polygon = PackedVector2Array([
		Vector2(-9, 0), Vector2(-6, -6), Vector2(0, -9), Vector2(6, -6),
		Vector2(9, 0), Vector2(6, 6), Vector2(0, 9), Vector2(-6, 6),
	])
	proj.add_child(sh_halo)
	get_parent().add_child(proj)
	if proj.has_method("setup"):
		proj.setup(dir_vec, spawn_pos)
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")
	shuriken_thrown.emit(proj)


func _fire_boss_arrow(player: Node2D) -> void:
	if not ENEMY_ARROW_SCENE or not get_parent():
		return
	var target := player.global_position if (player and is_instance_valid(player)) else Vector2(164.0, arena_floor_y - 17.0)
	var dir_x := 1.0 if target.x >= global_position.x else -1.0
	var spawn_pos := global_position + Vector2(20.0 * dir_x, -12.0)
	var dx := target.x - spawn_pos.x
	var dy := target.y - spawn_pos.y
	var flight_t := clampf(absf(dx) / (get_projectile_speed() + 18.0), 0.38, 1.02)
	var g := 390.0
	var vx := dx / flight_t
	var vy := (dy - 0.5 * g * flight_t * flight_t) / flight_t
	vy = clampf(vy, -460.0, 140.0)
	var arrow := ENEMY_ARROW_SCENE.instantiate() as Area2D
	if not arrow:
		return
	arrow.modulate = Color(1.0, 0.94, 0.54, 1.0)
	arrow.scale = Vector2(1.34, 1.34)
	var ar_halo := Polygon2D.new()
	ar_halo.z_index = -1
	ar_halo.color = Color(1.0, 0.72, 0.14, 0.52)
	ar_halo.polygon = PackedVector2Array([Vector2(-12, 0), Vector2(-4, -4), Vector2(10, 0), Vector2(-4, 4)])
	arrow.add_child(ar_halo)
	get_parent().add_child(arrow)
	if arrow.has_method("setup"):
		arrow.setup(Vector2(vx, vy), spawn_pos, g)
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")
	shuriken_thrown.emit(arrow)


func _ensure_windup_ring() -> void:
	if _windup_ring and is_instance_valid(_windup_ring):
		return
	var r := Line2D.new()
	r.name = "WindupRing"
	r.z_index = 3
	r.closed = true
	r.width = 2.6
	r.visible = false
	r.default_color = Color(1.0, 0.36, 0.24, 0.88)
	r.points = PackedVector2Array([
		Vector2(-24, 0), Vector2(-18, -20), Vector2(0, -27), Vector2(18, -20),
		Vector2(24, 0), Vector2(18, 20), Vector2(0, 27), Vector2(-18, 20),
	])
	add_child(r)
	_windup_ring = r


func _hide_windup_ring() -> void:
	if _windup_ring and is_instance_valid(_windup_ring):
		_windup_ring.visible = false
	if _muzzle_flare and is_instance_valid(_muzzle_flare):
		_muzzle_flare.visible = false


func _update_muzzle_flare(action: BossState, col: Color, duration: float) -> void:
	# Crisp short directional aim cue during windup (never reveals teleport destination)
	if action == BossState.TELEPORT_OUT:
		if _muzzle_flare and is_instance_valid(_muzzle_flare):
			_muzzle_flare.visible = false
		return
	if not _muzzle_flare or not is_instance_valid(_muzzle_flare):
		var ln := Line2D.new()
		ln.name = "MuzzleFlare"
		ln.z_index = 4
		ln.width = 2.4
		ln.visible = false
		add_child(ln)
		_muzzle_flare = ln
	var fx := float(facing_direction)
	var start_pt := Vector2(18.0 * fx, -4.0)
	var end_pt := Vector2(52.0 * fx, -4.0)
	if action == BossState.ARROW_SHOT:
		start_pt = Vector2(14.0 * fx, -10.0)
		end_pt = Vector2(44.0 * fx, -34.0)
	elif action == BossState.FLY_ASCEND:
		start_pt = Vector2(0.0, -24.0)
		end_pt = Vector2(0.0, -54.0)
	elif action == BossState.SLASH_DASH:
		start_pt = Vector2(18.0 * fx, 4.0)
		end_pt = Vector2(58.0 * fx, 4.0)
	_muzzle_flare.default_color = Color(col.r, col.g, col.b, 0.92)
	_muzzle_flare.points = PackedVector2Array([start_pt, end_pt])
	_muzzle_flare.visible = true
	_muzzle_flare.modulate.a = 1.0
	var mtw := create_tween()
	mtw.tween_property(_muzzle_flare, "modulate:a", 0.35, maxf(0.12, duration))


func _spawn_callout(text_str: String, col: Color) -> void:
	var parent_node := get_parent()
	if not parent_node or not is_inside_tree():
		return
	var lbl := Label.new()
	lbl.z_index = 6
	lbl.text = text_str
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.06, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.global_position = global_position + Vector2(-36.0, -56.0)
	lbl.size = Vector2(72.0, 18.0)
	parent_node.add_child(lbl)
	var tw := parent_node.create_tween()
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y - 26.0, 0.65)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.65)
	tw.tween_callback(lbl.queue_free)


func _spawn_ring_burst(world_pos: Vector2, col: Color, end_scale: float, duration: float) -> void:
	var parent_node := get_parent()
	if not parent_node or not is_inside_tree():
		return
	var burst := Line2D.new()
	burst.z_index = 4
	burst.closed = true
	burst.width = 3.0
	burst.global_position = world_pos
	burst.default_color = col
	burst.points = PackedVector2Array([
		Vector2(-14, 0), Vector2(-10, -10), Vector2(0, -14), Vector2(10, -10),
		Vector2(14, 0), Vector2(10, 10), Vector2(0, 14), Vector2(-10, 10),
	])
	parent_node.add_child(burst)
	var tw := create_tween()
	tw.tween_property(burst, "scale", Vector2(end_scale, end_scale), duration)
	tw.parallel().tween_property(burst, "modulate:a", 0.0, duration)
	tw.tween_callback(burst.queue_free)
