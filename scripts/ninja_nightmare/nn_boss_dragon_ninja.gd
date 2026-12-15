class_name NinjaBossDragonNinja
extends NinjaEnemyBase

## World 2 Final Boss — DRAGON NINJA (Stage 10: Dragon's Wrath).
## Corrupted 1.5x dark-dragon mirror of the playable ninja (42x51 sprites).
## Strictly 10 HP; damaged ONLY by player Shurikens (1 HP per hit, ignores contact/jumps).
## ALL 5 abilities are active from the very start of the fight (10 HP):
##   1. Teleportation (barrier-safe open lanes, anti-camp pressure)
##   2. Shuriken volleys (single -> double -> triple spread -> triple stacked vertical -> combos)
##   3. Curved arrows (arcing over shrine barriers)
##   4. Flying aerial attacks (horizontal drift above pillars, reachable by double jump)
##   5. Fast close-range slash dashes
## Every single successful hit (hits_taken 0..9) strictly escalates attack intensity, speed,
## projectile patterns, and recovery/windup cadence while preserving fair windups and dodge gaps.

signal boss_health_changed(current_hp: int, max_hp: int)
signal boss_phase_changed(new_phase: int)
signal boss_difficulty_escalated(hits_taken: int, pattern_name: String)
signal boss_hit_drop_requested(origin: Vector2, prefer_dir: float)
signal boss_defeated

const ENEMY_ARROW_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_enemy_arrow.tscn")
const OPEN_LANE_CENTERS: Array[float] = [118.0, 198.0, 340.0, 480.0, 620.0, 762.0, 842.0]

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
}

@export var arena_floor_y: float = 412.0
@export var arena_left_x: float = 66.0
@export var arena_right_x: float = 894.0
@export var boss_half_height: float = 25.0
@export var fly_height_above_floor: float = 118.0

var current_state: BossState = BossState.INTRO
var current_phase: int = 1
var last_pattern_used: String = "SINGLE"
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
var _hurt_invuln_timer: float = 0.0
var _dash_dir: int = -1
var _anim_timer: float = 0.0
var _defeat_emitted: bool = false
var _last_phase_seen: int = 1
var _last_player_x: float = 164.0
var _camp_timer: float = 0.0
var _combo_toggle: int = 0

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
	gravity = 0.0
	jump_enabled = false
	throw_enabled = false
	allow_airborne_throw = false
	collision_mask = 0
	floor_snap_length = 0.0
	facing_direction = -1
	super._ready()
	current_health = 10
	current_phase = 1
	_last_phase_seen = 1
	_defeat_emitted = false
	_queued_followup = -1
	_camp_timer = 0.0
	last_pattern_used = "SINGLE"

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
	return "UNKNOWN"


func is_vulnerable_now() -> bool:
	return not is_dead and current_state != BossState.TELEPORT_OUT and current_state != BossState.DEFEATED and _hurt_invuln_timer <= 0.0


func _set_collisions_active(active: bool) -> void:
	if active and not is_dead:
		collision_layer = _base_body_layer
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

	# Brief readable hurt stagger; escalate immediately into aggressive recovery
	velocity = Vector2.ZERO
	_queued_followup = -1
	if global_position.y < _ground_y() - 4.0:
		global_position.y = minf(global_position.y, _ground_y() - 4.0)
	current_state = BossState.HURT
	_state_timer = maxf(0.18, 0.26 - float(get_hits_taken()) * 0.008)
	if alert_icon:
		alert_icon.visible = false
	if sprite and _tex_hurt:
		sprite.texture = _tex_hurt
		sprite.modulate = Color(1.0, 0.72, 0.80, 1.0)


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

	if alert_icon:
		alert_icon.visible = false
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
	## Rewarded revive preserves boss HP and per-hit escalation; moves boss safely onto an open lane.
	var player := _get_active_player()
	var px := player.global_position.x if (player and is_instance_valid(player)) else 164.0
	var safe_x := 762.0 if px < (arena_left_x + arena_right_x) * 0.5 else 198.0
	global_position = Vector2(safe_x, _ground_y())
	velocity = Vector2.ZERO
	_hurt_invuln_timer = 0.0
	_queued_followup = -1
	_camp_timer = 0.0
	_set_collisions_active(true)
	if sprite:
		sprite.visible = true
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
	_enter_recover_state(1.15)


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
	last_pattern_used = "SINGLE"
	global_position = _spawn_pos
	velocity = Vector2.ZERO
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

	match current_state:
		BossState.INTRO:
			_face_player(player)
			if _state_timer <= 0.0:
				_schedule_next_attack(player)
		BossState.RECOVER:
			_face_player(player)
			if global_position.y < _ground_y() - 1.0:
				global_position.y = move_toward(global_position.y, _ground_y(), 260.0 * delta)
			_apply_idle_texture()
			if _state_timer <= 0.0:
				_schedule_next_attack(player)
		BossState.HURT:
			if global_position.y < _ground_y() - 1.0:
				global_position.y = move_toward(global_position.y, _ground_y(), 220.0 * delta)
			if _state_timer <= 0.0:
				if sprite:
					sprite.modulate = Color.WHITE
				_enter_recover_state(_get_phase_recover_time() * 0.60)
		BossState.WINDUP:
			_face_player(player)
			if sprite:
				sprite.position.x = sin(_anim_timer * 48.0) * 1.9
			if _state_timer <= 0.0:
				if sprite:
					sprite.position = Vector2.ZERO
				_execute_pending_action(player)
		BossState.SLASH_DASH:
			global_position.x = clampf(global_position.x + float(_dash_dir) * _get_dash_speed() * delta, arena_left_x + 18.0, arena_right_x - 18.0)
			if _state_timer <= 0.0:
				global_position.x = NinjaShurikenPickup.resolve_safe_arena_x(get_tree(), global_position.x, -9999.0, arena_left_x, arena_right_x, 0.0, 18.0)
				_finish_action_or_followup(player)
		BossState.TELEPORT_OUT:
			if _state_timer <= 0.0:
				_complete_teleport(player)
		BossState.THROW_VOLLEY:
			_face_player(player)
			# If a nearby shrine barrier/pillar sits directly ahead, leap smoothly clear of it while throwing.
			var target_y := _ground_y() - (92.0 if _has_tall_barrier_ahead(player) and _active_volley_mode == "TRIPLE_SPREAD" else 0.0)
			if absf(global_position.y - target_y) > 1.5:
				global_position.y = move_toward(global_position.y, target_y, 440.0 * delta)
			_volley_timer -= delta
			if _volley_shots_left > 0 and _volley_timer <= 0.0:
				_emit_volley_step(player)
			if _volley_shots_left <= 0 and _state_timer <= 0.0:
				_finish_action_or_followup(player)
		BossState.ARROW_SHOT:
			_face_player(player)
			if _state_timer <= 0.0:
				_fire_boss_arrow(player)
				_finish_action_or_followup(player)
		BossState.FLY_ASCEND:
			var target_y := _ground_y() - fly_height_above_floor
			global_position.y = move_toward(global_position.y, target_y, 285.0 * delta)
			_face_player(player)
			if absf(global_position.y - target_y) <= 2.0:
				current_state = BossState.FLY_ATTACK
				var fly_shots := get_fly_shot_count()
				_fly_shots_left = fly_shots
				_fly_timer = 0.24
				_fly_drift_dir = -1.0 if global_position.x > 480.0 else 1.0
				_state_timer = 0.72 + float(fly_shots) * 0.28
		BossState.FLY_ATTACK:
			_face_player(player)
			var drift_spd := 72.0 + float(h) * 8.0
			global_position.x += _fly_drift_dir * drift_spd * delta
			if global_position.x <= 122.0:
				global_position.x = 122.0
				_fly_drift_dir = 1.0
			elif global_position.x >= 838.0:
				global_position.x = 838.0
				_fly_drift_dir = -1.0
			global_position.y = (_ground_y() - fly_height_above_floor) + sin(_anim_timer * 6.5) * 6.0
			_fly_timer -= delta
			if _fly_shots_left > 0 and _fly_timer <= 0.0:
				if h >= 6 and _fly_shots_left % 2 == 0:
					_fire_boss_shuriken_at(player, global_position + Vector2(20.0 * float(facing_direction), 4.0), deg_to_rad(14.0))
				else:
					_fire_boss_arrow(player)
				_fly_shots_left -= 1
				_fly_timer = maxf(0.32, 0.46 - float(h) * 0.015)
			if _fly_shots_left <= 0 and _state_timer <= 0.0:
				current_state = BossState.FLY_DESCEND
		BossState.FLY_DESCEND:
			global_position.y = move_toward(global_position.y, _ground_y(), 295.0 * delta)
			global_position.x = move_toward(
				global_position.x,
				NinjaShurikenPickup.resolve_safe_arena_x(get_tree(), global_position.x, -9999.0, arena_left_x, arena_right_x, 0.0, 18.0),
				220.0 * delta
			)
			if absf(global_position.y - _ground_y()) <= 2.0:
				global_position.y = _ground_y()
				global_position.x = NinjaShurikenPickup.resolve_safe_arena_x(get_tree(), global_position.x, -9999.0, arena_left_x, arena_right_x, 0.0, 18.0)
				_finish_action_or_followup(player)


func get_phase_recover_time() -> float:
	return _get_phase_recover_time()


func _get_phase_recover_time() -> float:
	# Strictly decreases with every single hit taken (1.00s @ 10 HP -> 0.406s @ 1 HP)
	return maxf(0.38, 1.00 - float(get_hits_taken()) * 0.066)


func get_phase_windup_time() -> float:
	return _get_phase_windup_time()


func _get_phase_windup_time() -> float:
	# Strictly decreases per hit while staying readable (0.56s @ 10 HP -> 0.353s @ 1 HP)
	return maxf(0.34, 0.56 - float(get_hits_taken()) * 0.023)


func get_dash_speed() -> float:
	return _get_dash_speed()


func _get_dash_speed() -> float:
	# Strictly increases per hit (340 @ 10 HP -> 475 @ 1 HP)
	return 340.0 + float(get_hits_taken()) * 15.0


func get_projectile_speed() -> float:
	# Strictly increases per hit while remaining dodgeable (268 @ 10 HP -> 349 @ 1 HP)
	return 268.0 + float(get_hits_taken()) * 9.0


func get_teleport_duration() -> float:
	return maxf(0.20, 0.34 - float(get_hits_taken()) * 0.014)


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
	_state_timer = 0.72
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
	if _queued_followup >= 0:
		var next_act: BossState = _queued_followup as BossState
		_queued_followup = -1
		_begin_windup(next_act, _get_phase_windup_time() * 0.88)
		return
	_enter_recover_state(_get_phase_recover_time())


func _schedule_next_attack(player: Node2D = null) -> void:
	var h := get_hits_taken()
	var seq: Array[BossState] = []
	if h <= 1:
		# Opening (10-9 HP): ALL 5 powers active immediately in readable order
		seq = [BossState.THROW_VOLLEY, BossState.TELEPORT_OUT, BossState.ARROW_SHOT, BossState.FLY_ASCEND, BossState.SLASH_DASH]
	elif h <= 4:
		# Early damage (8-6 HP): heavier teleport cadence + 2-3 shuriken volleys
		seq = [BossState.TELEPORT_OUT, BossState.THROW_VOLLEY, BossState.SLASH_DASH, BossState.FLY_ASCEND, BossState.TELEPORT_OUT, BossState.ARROW_SHOT]
	elif h <= 7:
		# Middle/Late (5-3 HP): triple spread / stacked lanes + flying + frequent teleports
		seq = [BossState.THROW_VOLLEY, BossState.TELEPORT_OUT, BossState.FLY_ASCEND, BossState.ARROW_SHOT, BossState.TELEPORT_OUT, BossState.SLASH_DASH, BossState.THROW_VOLLEY]
	else:
		# Final HP (2-1 HP): aggressive combos & rapid repositioning
		seq = [BossState.THROW_VOLLEY, BossState.FLY_ASCEND, BossState.TELEPORT_OUT, BossState.SLASH_DASH, BossState.ARROW_SHOT, BossState.TELEPORT_OUT, BossState.THROW_VOLLEY]

	var chosen := seq[_pattern_step % seq.size()]
	_pattern_step += 1

	# Anti-camping override: punish stationary players hiding behind barriers with teleport / arc arrow / aerial
	if _camp_timer >= 2.0 and player and is_instance_valid(player):
		_camp_timer = 0.0
		match _pattern_step % 3:
			0: chosen = BossState.TELEPORT_OUT
			1: chosen = BossState.ARROW_SHOT
			_: chosen = BossState.FLY_ASCEND

	# Late-fight chained combos with fair readable windup between moves
	_queued_followup = -1
	if h >= 8 and chosen == BossState.THROW_VOLLEY:
		_queued_followup = int(BossState.ARROW_SHOT if (_combo_toggle % 2 == 0) else BossState.TELEPORT_OUT)
		_combo_toggle += 1
	elif h == 9 and chosen == BossState.SLASH_DASH:
		_queued_followup = int(BossState.TELEPORT_OUT)

	_begin_windup(chosen, _get_phase_windup_time())


func _begin_windup(action: BossState, duration: float) -> void:
	_pending_action = action
	current_state = BossState.WINDUP
	_state_timer = duration
	if alert_icon:
		alert_icon.visible = true
	if sprite and _tex_windup:
		sprite.texture = _tex_windup


func _execute_pending_action(player: Node2D) -> void:
	if alert_icon:
		alert_icon.visible = false
	var h := get_hits_taken()
	match _pending_action:
		BossState.SLASH_DASH:
			current_state = BossState.SLASH_DASH
			_dash_dir = 1 if (player and player.global_position.x >= global_position.x) else -1
			facing_direction = _dash_dir
			_update_facing()
			_state_timer = 0.36 + (0.04 if h >= 7 else 0.0)
			if sprite and _tex_slash:
				sprite.texture = _tex_slash
		BossState.TELEPORT_OUT:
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
			_state_timer = 0.54
			if sprite and _tex_fly:
				sprite.texture = _tex_fly


func _has_tall_barrier_ahead(player: Node2D) -> bool:
	var dir_x := 1.0 if (player and player.global_position.x >= global_position.x) else float(facing_direction)
	for iv in NinjaShurikenPickup.get_barrier_intervals(get_tree(), 4.0):
		if iv.z >= arena_floor_y - 52.0:
			continue
		var center_x := (iv.x + iv.y) * 0.5
		var dx := (center_x - global_position.x) * dir_x
		if dx > 0.0 and dx < 120.0:
			return true
	return false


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
		if _has_tall_barrier_ahead(_get_active_player()):
			_volley_timer = 0.22  # Brief shinobi hop upward before releasing fan over pillar
			_state_timer = 0.56
	else:
		# Alternate spread fan and 3-lane vertical stacked barrage so patterns remain crisp & learnable
		var use_stacked := (h == 6 or h == 8 or (_combo_toggle % 2 == 0))
		if h == 7 or h == 9:
			_combo_toggle += 1
		if use_stacked:
			_active_volley_mode = "TRIPLE_STACKED"
			_volley_shots_left = 3  # Low -> High -> Mid staggered lanes
			_state_timer = 0.56 if h < 9 else 0.48
		else:
			_active_volley_mode = "TRIPLE_SPREAD"
			_volley_shots_left = 1
			_state_timer = 0.34
			if _has_tall_barrier_ahead(_get_active_player()):
				_volley_timer = 0.22
				_state_timer = 0.54
	last_pattern_used = _active_volley_mode
	if sprite and _tex_throw:
		sprite.texture = _tex_throw


func _emit_volley_step(player: Node2D) -> void:
	var dir_x := 1.0 if (player and player.global_position.x >= global_position.x) else float(facing_direction)
	var h := get_hits_taken()
	match _active_volley_mode:
		"SINGLE":
			_fire_boss_shuriken_at(player, global_position + Vector2(22.0 * dir_x, 8.0), 0.0)
			_volley_shots_left = 0
		"DOUBLE_VOLLEY":
			var y_off := 8.0 if _volley_index == 0 else -18.0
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
			# 3 distinguishable vertical lanes with fair stagger: LOW (floor-16), HIGH (floor-140), MID (floor-86, clears tall pillar top!)
			var lane_y := arena_floor_y - 16.0
			if _volley_index == 1:
				lane_y = arena_floor_y - 140.0
			elif _volley_index == 2:
				lane_y = arena_floor_y - 86.0
			_fire_boss_shuriken_at(player, Vector2(global_position.x + 22.0 * dir_x, lane_y), 0.0)
			_volley_index += 1
			_volley_shots_left -= 1
			_volley_timer = 0.16 if h >= 9 else 0.19


func _complete_teleport(player: Node2D) -> void:
	var px := player.global_position.x if (player and is_instance_valid(player)) else 480.0
	var chosen := OPEN_LANE_CENTERS[0]
	var best_score := -INF
	var h := get_hits_taken()
	for cx in OPEN_LANE_CENTERS:
		var pdist := absf(cx - px)
		# Strictly forbid teleporting onto player collision area
		if pdist < 155.0:
			continue
		var moved := absf(cx - global_position.x)
		if moved < 110.0:
			continue
		# Early fight keeps comfortable spacing; late fight flanks aggressively across barriers
		var target_dist := 440.0 if h < 4 else 255.0
		var score := -absf(pdist - target_dist) + moved * 0.15
		if score > best_score:
			best_score = score
			chosen = cx
	global_position = Vector2(chosen, _ground_y())
	_face_player(player)
	_set_collisions_active(true)
	if sprite:
		sprite.visible = true
		sprite.modulate = Color.WHITE
	# After early damage, teleport chains quickly into an attack with fair windup
	if h >= 3:
		var followup := BossState.THROW_VOLLEY if (_pattern_step % 2 == 0) else BossState.ARROW_SHOT
		_begin_windup(followup, _get_phase_windup_time() * 0.92)
	else:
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
	proj.modulate = Color(1.0, 0.34, 0.46, 1.0)
	proj.scale = Vector2(1.18, 1.18)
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
	get_parent().add_child(arrow)
	if arrow.has_method("setup"):
		arrow.setup(Vector2(vx, vy), spawn_pos, g)
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")
	shuriken_thrown.emit(arrow)
