class_name NinjaBossDragonNinja
extends NinjaEnemyBase

## World 2 Final Boss — DRAGON NINJA (Stage 10: Dragon's Wrath).
## Strictly 10 HP; damaged ONLY by player Shurikens (1 HP per hit, ignores contact/jumps).
## Emits boss_hit_drop_requested strictly once on each surviving hit (HP 9..1) so the
## arena drops exactly 1 collectible Shuriken per hit. Progresses deterministically
## through 4 escalating phases combining teleportation, close-range dash slashes,
## Shuriken volleys, curved arrows, and reachable flying aerial attacks.

signal boss_health_changed(current_hp: int, max_hp: int)
signal boss_phase_changed(new_phase: int)
signal boss_hit_drop_requested(origin: Vector2, prefer_dir: float)
signal boss_defeated

const ENEMY_ARROW_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_enemy_arrow.tscn")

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
@export var boss_half_height: float = 26.0
@export var fly_height_above_floor: float = 108.0

var current_state: BossState = BossState.INTRO
var current_phase: int = 1
var _state_timer: float = 0.85
var _pending_action: BossState = BossState.SLASH_DASH
var _pattern_step: int = 0
var _volley_shots_left: int = 0
var _volley_timer: float = 0.0
var _fly_shots_left: int = 0
var _fly_timer: float = 0.0
var _hurt_invuln_timer: float = 0.0
var _dash_dir: int = -1
var _anim_timer: float = 0.0
var _defeat_emitted: bool = false
var _last_phase_seen: int = 1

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


func get_phase() -> int:
	if current_health >= 8:
		return 1
	if current_health >= 5:
		return 2
	if current_health >= 2:
		return 3
	return 4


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
		_pattern_step = 0
		boss_phase_changed.emit(new_phase)

	if AudioManager:
		AudioManager.play_sfx("enemy_hit")

	# Emit strictly 1 collectible Shuriken drop toward open side of arena away from boss
	var player := _get_active_player()
	var drop_dir := -1.0
	if player and is_instance_valid(player):
		drop_dir = -1.0 if player.global_position.x < global_position.x else 1.0
	elif global_position.x > (arena_left_x + arena_right_x) * 0.5:
		drop_dir = -1.0
	else:
		drop_dir = 1.0
	boss_hit_drop_requested.emit(global_position + Vector2(drop_dir * 16.0, -8.0), drop_dir)

	# Brief readable hurt stagger
	velocity = Vector2.ZERO
	if global_position.y < _ground_y() - 4.0:
		global_position.y = minf(global_position.y, _ground_y() - 4.0)
	current_state = BossState.HURT
	_state_timer = 0.26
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
	## Rewarded revive preserves boss HP and phase; moves boss safely away and grants recovery grace.
	var player := _get_active_player()
	var px := player.global_position.x if (player and is_instance_valid(player)) else 164.0
	var safe_x := 776.0 if px < (arena_left_x + arena_right_x) * 0.5 else 184.0
	global_position = Vector2(safe_x, _ground_y())
	velocity = Vector2.ZERO
	_hurt_invuln_timer = 0.0
	_set_collisions_active(true)
	if sprite:
		sprite.visible = true
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
	_enter_recover_state(1.25)


func _on_full_run_reset() -> void:
	is_dead = false
	_defeat_emitted = false
	current_health = max_health
	current_phase = 1
	_last_phase_seen = 1
	_pattern_step = 0
	_hurt_invuln_timer = 0.0
	_volley_shots_left = 0
	_fly_shots_left = 0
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

	if aura_ring:
		aura_ring.visible = (current_phase == 4 and current_state != BossState.TELEPORT_OUT)
		if aura_ring.visible:
			var p := 0.92 + 0.16 * absf(sin(_anim_timer * 12.0))
			aura_ring.scale = Vector2(p, p)

	var player := _get_active_player()

	match current_state:
		BossState.INTRO:
			_face_player(player)
			if _state_timer <= 0.0:
				_schedule_next_attack()
		BossState.RECOVER:
			_face_player(player)
			if global_position.y < _ground_y() - 1.0:
				global_position.y = move_toward(global_position.y, _ground_y(), 240.0 * delta)
			_apply_idle_texture()
			if _state_timer <= 0.0:
				_schedule_next_attack()
		BossState.HURT:
			if global_position.y < _ground_y() - 1.0:
				global_position.y = move_toward(global_position.y, _ground_y(), 200.0 * delta)
			if _state_timer <= 0.0:
				if sprite:
					sprite.modulate = Color.WHITE
				_enter_recover_state(_get_phase_recover_time() * 0.65)
		BossState.WINDUP:
			_face_player(player)
			if sprite:
				sprite.position.x = sin(_anim_timer * 46.0) * 1.8
			if _state_timer <= 0.0:
				if sprite:
					sprite.position = Vector2.ZERO
				_execute_pending_action(player)
		BossState.SLASH_DASH:
			global_position.x = clampf(global_position.x + float(_dash_dir) * _get_dash_speed() * delta, arena_left_x, arena_right_x)
			if _state_timer <= 0.0:
				_enter_recover_state(_get_phase_recover_time())
		BossState.TELEPORT_OUT:
			if _state_timer <= 0.0:
				_complete_teleport(player)
		BossState.THROW_VOLLEY:
			_face_player(player)
			_volley_timer -= delta
			if _volley_shots_left > 0 and _volley_timer <= 0.0:
				_fire_boss_shuriken(player)
				_volley_shots_left -= 1
				_volley_timer = 0.28 if current_phase < 4 else 0.22
			if _volley_shots_left <= 0 and _state_timer <= 0.0:
				_enter_recover_state(_get_phase_recover_time())
		BossState.ARROW_SHOT:
			_face_player(player)
			if _state_timer <= 0.0:
				_fire_boss_arrow(player)
				_enter_recover_state(_get_phase_recover_time())
		BossState.FLY_ASCEND:
			var target_y := _ground_y() - fly_height_above_floor
			global_position.y = move_toward(global_position.y, target_y, 260.0 * delta)
			_face_player(player)
			if absf(global_position.y - target_y) <= 2.0:
				current_state = BossState.FLY_ATTACK
				_fly_shots_left = 1 if current_phase <= 3 else 2
				_fly_timer = 0.28
				_state_timer = 0.95 if current_phase <= 3 else 1.25
		BossState.FLY_ATTACK:
			_face_player(player)
			global_position.y = (_ground_y() - fly_height_above_floor) + sin(_anim_timer * 6.0) * 6.0
			_fly_timer -= delta
			if _fly_shots_left > 0 and _fly_timer <= 0.0:
				_fire_boss_arrow(player)
				_fly_shots_left -= 1
				_fly_timer = 0.48
			if _fly_shots_left <= 0 and _state_timer <= 0.0:
				current_state = BossState.FLY_DESCEND
		BossState.FLY_DESCEND:
			global_position.y = move_toward(global_position.y, _ground_y(), 270.0 * delta)
			if absf(global_position.y - _ground_y()) <= 2.0:
				global_position.y = _ground_y()
				_enter_recover_state(_get_phase_recover_time())


func _get_phase_recover_time() -> float:
	match current_phase:
		1: return 1.12
		2: return 0.94
		3: return 0.78
		4: return 0.62
	return 1.0


func _get_phase_windup_time() -> float:
	match current_phase:
		1: return 0.54
		2: return 0.48
		3: return 0.42
		4: return 0.36
	return 0.48


func _get_dash_speed() -> float:
	match current_phase:
		1: return 330.0
		2: return 365.0
		3: return 395.0
		4: return 430.0
	return 340.0


func _apply_idle_texture() -> void:
	if not sprite:
		return
	sprite.position = Vector2.ZERO
	sprite.texture = _tex_enraged if (current_phase == 4 and _tex_enraged) else _tex_idle


func _face_player(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		return
	var desired := 1 if (player.global_position.x - global_position.x) >= 0.0 else -1
	if desired != facing_direction:
		facing_direction = desired
		_update_facing()


func _enter_intro_state() -> void:
	current_state = BossState.INTRO
	_state_timer = 0.80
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


func _schedule_next_attack() -> void:
	var seq: Array[BossState] = []
	match current_phase:
		1:
			# Phase 1 (10-8 HP): close-range slash dashes + teleportation only
			seq = [BossState.SLASH_DASH, BossState.TELEPORT_OUT, BossState.SLASH_DASH]
		2:
			# Phase 2 (7-5 HP): adds Shuriken volleys + curved arrows + teleportation
			seq = [BossState.THROW_VOLLEY, BossState.TELEPORT_OUT, BossState.ARROW_SHOT, BossState.SLASH_DASH]
		3:
			# Phase 3 (4-2 HP): adds flying aerial attacks + faster combos
			seq = [BossState.FLY_ASCEND, BossState.TELEPORT_OUT, BossState.THROW_VOLLEY, BossState.SLASH_DASH, BossState.ARROW_SHOT]
		4:
			# Phase 4 (1 HP): Enraged full-kit finale
			seq = [BossState.FLY_ASCEND, BossState.THROW_VOLLEY, BossState.TELEPORT_OUT, BossState.SLASH_DASH, BossState.ARROW_SHOT]

	_pending_action = seq[_pattern_step % seq.size()]
	_pattern_step += 1

	current_state = BossState.WINDUP
	_state_timer = _get_phase_windup_time()
	if alert_icon:
		alert_icon.visible = true
	if sprite and _tex_windup:
		sprite.texture = _tex_windup


func _execute_pending_action(player: Node2D) -> void:
	if alert_icon:
		alert_icon.visible = false
	match _pending_action:
		BossState.SLASH_DASH:
			current_state = BossState.SLASH_DASH
			_dash_dir = 1 if (player and player.global_position.x >= global_position.x) else -1
			facing_direction = _dash_dir
			_update_facing()
			_state_timer = 0.42
			if sprite and _tex_slash:
				sprite.texture = _tex_slash
		BossState.TELEPORT_OUT:
			current_state = BossState.TELEPORT_OUT
			_state_timer = 0.36 if current_phase <= 2 else 0.28
			_set_collisions_active(false)
			if sprite:
				sprite.visible = false
		BossState.THROW_VOLLEY:
			current_state = BossState.THROW_VOLLEY
			_volley_shots_left = 2 if current_phase < 4 else 3
			_volley_timer = 0.05
			_state_timer = 0.65 if current_phase < 4 else 0.80
			if sprite and _tex_throw:
				sprite.texture = _tex_throw
		BossState.ARROW_SHOT:
			current_state = BossState.ARROW_SHOT
			_state_timer = 0.22
			if sprite and _tex_throw:
				sprite.texture = _tex_throw
		BossState.FLY_ASCEND:
			current_state = BossState.FLY_ASCEND
			_state_timer = 0.60
			if sprite and _tex_fly:
				sprite.texture = _tex_fly


func _complete_teleport(player: Node2D) -> void:
	var candidates: Array[float] = [130.0, 300.0, 480.0, 660.0, 830.0]
	var px := player.global_position.x if (player and is_instance_valid(player)) else 480.0
	var chosen := candidates[0]
	var best_score := -1.0
	for cx in candidates:
		var dist := absf(cx - px)
		# Strictly forbid teleporting onto player collision area
		if dist < 165.0:
			continue
		var score := dist + (40.0 if absf(cx - global_position.x) > 180.0 else 0.0)
		if score > best_score:
			best_score = score
			chosen = cx
	global_position = Vector2(chosen, _ground_y())
	_face_player(player)
	_set_collisions_active(true)
	if sprite:
		sprite.visible = true
		sprite.modulate = Color.WHITE
	_enter_recover_state(_get_phase_recover_time() * 0.85)


func _fire_boss_shuriken(player: Node2D) -> void:
	if not ENEMY_SHURIKEN_SCENE or not get_parent():
		return
	var dir_x := 1.0 if (player and player.global_position.x >= global_position.x) else float(facing_direction)
	var spawn_pos := global_position + Vector2(24.0 * dir_x, -2.0 + (8.0 if _volley_shots_left % 2 == 1 else -4.0))
	var proj := ENEMY_SHURIKEN_SCENE.instantiate() as Area2D
	if not proj:
		return
	if "speed" in proj:
		proj.speed = 288.0 + float(current_phase - 1) * 18.0
	proj.modulate = Color(1.0, 0.34, 0.46, 1.0)
	proj.scale = Vector2(1.18, 1.18)
	get_parent().add_child(proj)
	if proj.has_method("setup"):
		proj.setup(Vector2(dir_x, 0.0), spawn_pos)
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")
	shuriken_thrown.emit(proj)


func _fire_boss_arrow(player: Node2D) -> void:
	if not ENEMY_ARROW_SCENE or not get_parent():
		return
	var target := player.global_position if (player and is_instance_valid(player)) else Vector2(164.0, arena_floor_y - 17.0)
	var dir_x := 1.0 if target.x >= global_position.x else -1.0
	var spawn_pos := global_position + Vector2(22.0 * dir_x, -10.0)
	var dx := target.x - spawn_pos.x
	var dy := target.y - spawn_pos.y
	var flight_t := clampf(absf(dx) / (285.0 + float(current_phase - 1) * 20.0), 0.36, 1.05)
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
