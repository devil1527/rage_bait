class_name NinjaBossKyuubi
extends NinjaEnemyBase

## World 4 Final Boss — KYUUBI, THE NINE-TAILED TERROR (Stage 20: The Final Boss).
## Enormous original obsidian-and-crimson supernatural dragon-fox hybrid featuring:
## - Articulated 9-tail crown with phase-escalating fluid animations and whip strikes.
## - Strictly 15 HP (1 damage per valid player Shuriken; ignores contact/jumps/traps).
## - Visible PhaseBarrier shield ONLY during INTRO / PHASE_SHIFT / brief HURT flash;
##   visibly exposed and 100% hittable during all idle, movement, charge, and attack states.
## - Three escalating combat phases:
##     Phase 1 (15-11 HP): Awakening — Tail Devastation + fixed Crimson Breath
##     Phase 2 (10-6  HP): Unleashed — Faster Tail Combos + Earthbreaker + Nine-Tailed Barrage
##     Phase 3 (5-1   HP): Nine-Tailed Fury — High-aggression all-9-tail frenzy + dual Breath + heavy Earthbreaker

signal boss_health_changed(current_hp: int, max_hp: int)
signal boss_phase_changed(new_phase: int)
signal boss_hit_drop_requested(origin: Vector2, prefer_dir: float)
signal boss_earthbreaker_triggered(slam_origin: Vector2, phase: int)
signal boss_intro_completed
signal boss_defeated

const PROJ_ATTACK_SCRIPT: Script = preload("res://scripts/ninja_nightmare/nn_kyuubi_attack_proj.gd")
const FOX_ORB_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_fox_crimson_orb.tscn")

const TEX_IDLE: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_idle.png")
const TEX_ROAR: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_roar.png")
const TEX_CHARGE: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_charge.png")
const TEX_EARTH: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_earthbreaker.png")
const TEX_HURT: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_hurt.png")
const TEX_DEFEAT: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_defeat.png")

const TAIL_BASE_ANGLES_DEG: Array[float] = [-68.0, -51.0, -34.0, -17.0, 0.0, 17.0, 34.0, 51.0, 68.0]
const TAIL_SCALES: Array[float] = [0.88, 0.96, 1.04, 1.10, 1.16, 1.10, 1.04, 0.96, 0.88]

enum BossState {
	INTRO = 0,
	REPOSITION = 1,
	VULNERABLE_OPENING = 2,
	TAIL_SWEEP_PREP = 3,
	TAIL_SWEEP_STRIKE = 4,
	BREATH_CHARGE = 5,
	CRIMSON_BREATH = 6,
	EARTHBREAKER_PREP = 7,
	EARTHBREAKER_SLAM = 8,
	BARRAGE_CHARGE = 9,
	NINE_TAIL_BARRAGE = 10,
	PHASE_SHIFT = 11,
	HURT = 12,
	DEFEATED = 13,
}

@export var arena_floor_y: float = 416.0
@export var arena_left_x: float = 160.0
@export var arena_right_x: float = 1120.0
@export var boss_standing_center_y: float = 364.0

var current_state: BossState = BossState.INTRO
var current_phase: int = 1
var last_attack_name: String = "NONE"

var _state_timer: float = 1.35
var _hurt_invuln_timer: float = 0.0
var _anim_time: float = 0.0
var _defeat_elapsed: float = 0.0
var _defeat_emitted: bool = false

var _move_target_x: float = 860.0
var _sweep_high: bool = false
var _sweep_combo_remaining: int = 0

var _breath_locked_dir: Vector2 = Vector2.LEFT
var _breath_aim_locked: bool = false
var _breath_shots_remaining: int = 1

var _barrage_locked_dir: Vector2 = Vector2.LEFT
var _pending_earthbreaker_on_resume: bool = false
var _pattern_cycle_idx: int = 0

@onready var visual_root: Node2D = get_node_or_null("VisualRoot")
@onready var body_sprite: Sprite2D = get_node_or_null("VisualRoot/BodySprite")
@onready var tail_rig: Node2D = get_node_or_null("VisualRoot/TailRig")
@onready var mouth_glow: Polygon2D = get_node_or_null("VisualRoot/MouthGlow")
@onready var sightline: Line2D = get_node_or_null("VisualRoot/Sightline")
@onready var tail_telegraph: Polygon2D = get_node_or_null("VisualRoot/TailSweepTelegraph")
@onready var tail_slash_fx: Polygon2D = get_node_or_null("VisualRoot/TailSlashFX")
@onready var earth_telegraph: Polygon2D = get_node_or_null("VisualRoot/EarthTelegraph")
@onready var phase_barrier: Polygon2D = get_node_or_null("VisualRoot/PhaseBarrier")
@onready var tail_sweep_hazard: Area2D = get_node_or_null("TailSweepHazard")
@onready var tail_sweep_col: CollisionShape2D = get_node_or_null("TailSweepHazard/CollisionShape2D")

var _tail_nodes: Array[Node2D] = []


func _ready() -> void:
	max_health = 15
	throw_enabled = false
	jump_enabled = false
	use_custom_combat_stats = true
	super._ready()
	floor_snap_length = 10.0
	_cache_tail_nodes()
	_reset_boss_internal(1.35)


func _cache_tail_nodes() -> void:
	_tail_nodes.clear()
	if not tail_rig:
		return
	for child in tail_rig.get_children():
		if child is Node2D:
			_tail_nodes.append(child as Node2D)


func reset_boss_for_retry() -> void:
	global_position = _spawn_pos
	velocity = Vector2.ZERO
	facing_direction = _initial_facing
	collision_layer = _base_body_layer
	collision_mask = _base_body_mask
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if hurtbox:
		hurtbox.collision_layer = _base_hurt_layer
		hurtbox.collision_mask = _base_hurt_mask
		hurtbox.set_deferred("monitoring", true)
		hurtbox.set_deferred("monitorable", true)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", false)
	is_dead = false
	visible = true
	modulate = Color.WHITE
	if visual_root:
		visual_root.scale = Vector2(float(facing_direction), 1.0)
		visual_root.modulate = Color.WHITE
	_reset_boss_internal(0.90)


func _reset_boss_internal(intro_duration: float) -> void:
	current_health = max_health
	current_phase = 1
	last_attack_name = "NONE"
	_hurt_invuln_timer = 0.0
	_anim_time = 0.0
	_defeat_elapsed = 0.0
	_defeat_emitted = false
	_sweep_high = false
	_sweep_combo_remaining = 0
	_breath_shots_remaining = 1
	_pending_earthbreaker_on_resume = false
	_pattern_cycle_idx = 0
	_move_target_x = global_position.x
	_disable_attack_telegraphs_and_hazards()
	_enter_state(BossState.INTRO, intro_duration)
	boss_health_changed.emit(current_health, max_health)
	boss_phase_changed.emit(current_phase)


func _disable_attack_telegraphs_and_hazards() -> void:
	if tail_telegraph:
		tail_telegraph.visible = false
	if tail_slash_fx:
		tail_slash_fx.visible = false
	if earth_telegraph:
		earth_telegraph.visible = false
	if mouth_glow:
		mouth_glow.visible = false
	if sightline:
		sightline.visible = false
	if phase_barrier:
		phase_barrier.visible = false
	_set_tail_sweep_active(false)


func _set_tail_sweep_active(active: bool) -> void:
	if tail_sweep_hazard:
		var target_layer := 4 if active else 0
		if tail_sweep_hazard.collision_layer != target_layer:
			tail_sweep_hazard.collision_layer = target_layer
		if tail_sweep_hazard.monitoring != active:
			tail_sweep_hazard.set_deferred("monitoring", active)
		if tail_sweep_hazard.monitorable != active:
			tail_sweep_hazard.set_deferred("monitorable", active)
	if tail_sweep_col and tail_sweep_col.disabled != (not active):
		tail_sweep_col.set_deferred("disabled", not active)


func _update_facing() -> void:
	if visual_root:
		visual_root.scale.x = 1.0 if facing_direction >= 0 else -1.0
	var sgn: float = 1.0 if facing_direction >= 0 else -1.0
	if muzzle_pos:
		muzzle_pos.position = Vector2(sgn * 54.0, -24.0)
	if tail_sweep_hazard:
		tail_sweep_hazard.position.x = sgn * 130.0
		tail_sweep_hazard.position.y = -32.0 if _sweep_high else 14.0


func _face_player(player: Node2D) -> void:
	if not player:
		return
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 10.0:
		facing_direction = 1 if dx >= 0.0 else -1
		_update_facing()


func _compute_phase_for_hp(hp: int) -> int:
	if hp <= 5:
		return 3
	if hp <= 10:
		return 2
	return 1


func _enter_state(next_state: BossState, duration: float) -> void:
	current_state = next_state
	_state_timer = duration
	_disable_attack_telegraphs_and_hazards()

	match next_state:
		BossState.INTRO:
			velocity = Vector2.ZERO
			_set_body_texture(TEX_ROAR)
			if phase_barrier:
				phase_barrier.visible = true
			if alert_icon:
				alert_icon.visible = true
				alert_icon.text = "ROAR!"
				alert_icon.add_theme_color_override("font_color", Color(1.0, 0.34, 0.42, 1.0))
		BossState.REPOSITION:
			_set_body_texture(TEX_IDLE)
			if alert_icon:
				alert_icon.visible = false
		BossState.VULNERABLE_OPENING:
			velocity.x = 0.0
			_set_body_texture(TEX_IDLE)
			if alert_icon:
				alert_icon.visible = true
				alert_icon.text = "OPEN!"
				alert_icon.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0, 1.0))
		BossState.TAIL_SWEEP_PREP:
			velocity.x = 0.0
			last_attack_name = "TAIL_DEVASTATION"
			_set_body_texture(TEX_ROAR)
			_position_tail_sweep_nodes()
			if tail_telegraph:
				tail_telegraph.visible = true
			if alert_icon:
				alert_icon.visible = true
				alert_icon.text = "SWEEP!"
				alert_icon.add_theme_color_override("font_color", Color(1.0, 0.32, 0.36, 1.0))
		BossState.TAIL_SWEEP_STRIKE:
			velocity.x = float(facing_direction) * 140.0
			_set_body_texture(TEX_ROAR)
			_position_tail_sweep_nodes()
			_set_tail_sweep_active(true)
			if tail_slash_fx:
				tail_slash_fx.visible = true
			if AudioManager:
				AudioManager.play_sfx("sword_slash")
		BossState.BREATH_CHARGE:
			velocity.x = 0.0
			last_attack_name = "CRIMSON_BREATH"
			_breath_aim_locked = false
			_set_body_texture(TEX_CHARGE)
			if mouth_glow:
				mouth_glow.visible = true
			if sightline:
				sightline.visible = true
			if alert_icon:
				alert_icon.visible = true
				alert_icon.text = "BREATH!"
				alert_icon.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36, 1.0))
		BossState.CRIMSON_BREATH:
			velocity.x = 0.0
			_set_body_texture(TEX_CHARGE)
			_fire_crimson_breath_beam()
		BossState.EARTHBREAKER_PREP:
			velocity.x = 0.0
			last_attack_name = "EARTHBREAKER"
			_set_body_texture(TEX_EARTH)
			if earth_telegraph:
				earth_telegraph.visible = true
			if alert_icon:
				alert_icon.visible = true
				alert_icon.text = "QUAKE!"
				alert_icon.add_theme_color_override("font_color", Color(1.0, 0.65, 0.24, 1.0))
		BossState.EARTHBREAKER_SLAM:
			velocity.x = 0.0
			_set_body_texture(TEX_EARTH)
			_execute_earthbreaker_slam()
		BossState.BARRAGE_CHARGE:
			velocity.x = 0.0
			last_attack_name = "NINE_TAILED_BARRAGE"
			_set_body_texture(TEX_ROAR)
			if mouth_glow:
				mouth_glow.visible = true
			if alert_icon:
				alert_icon.visible = true
				alert_icon.text = "BARRAGE!"
				alert_icon.add_theme_color_override("font_color", Color(1.0, 0.28, 0.56, 1.0))
		BossState.NINE_TAIL_BARRAGE:
			velocity.x = 0.0
			_set_body_texture(TEX_ROAR)
			_fire_nine_tailed_barrage()
		BossState.PHASE_SHIFT:
			velocity.x = 0.0
			_set_body_texture(TEX_ROAR)
			if phase_barrier:
				phase_barrier.visible = true
			if alert_icon:
				alert_icon.visible = true
				alert_icon.text = "FURY!" if current_phase >= 3 else "UNLEASHED!"
				alert_icon.add_theme_color_override("font_color", Color(1.0, 0.20, 0.36, 1.0))
			if AudioManager:
				AudioManager.play_sfx("warning")
		BossState.HURT:
			velocity.x = 0.0
			_set_body_texture(TEX_HURT)
			if phase_barrier:
				phase_barrier.visible = true
		BossState.DEFEATED:
			velocity = Vector2.ZERO
			_set_body_texture(TEX_DEFEAT)
			if alert_icon:
				alert_icon.visible = false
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


func _position_tail_sweep_nodes() -> void:
	var cy := -32.0 if _sweep_high else 14.0
	if tail_telegraph:
		tail_telegraph.position = Vector2(130.0, cy)
	if tail_slash_fx:
		tail_slash_fx.position = Vector2(130.0, cy)
	if tail_sweep_hazard:
		var sgn := 1.0 if facing_direction >= 0 else -1.0
		tail_sweep_hazard.position = Vector2(sgn * 130.0, cy)


func _set_body_texture(tex: Texture2D) -> void:
	if body_sprite and tex:
		body_sprite.texture = tex


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_update_tail_animations(delta)
	_update_ambient_fx(delta)

	if is_dead or current_state == BossState.DEFEATED:
		_process_defeat_dissolve(delta)
		return

	if _hurt_invuln_timer > 0.0:
		_hurt_invuln_timer = maxf(0.0, _hurt_invuln_timer - delta)

	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 840.0)
	else:
		velocity.y = 0.0

	var player := _get_active_player()
	_state_timer -= delta

	match current_state:
		BossState.INTRO:
			_face_player(player)
			if _state_timer <= 0.0:
				boss_intro_completed.emit()
				_begin_next_decision(player)
		BossState.REPOSITION:
			_process_reposition_state(player)
		BossState.VULNERABLE_OPENING:
			_face_player(player)
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_begin_next_decision(player)
		BossState.TAIL_SWEEP_PREP:
			if tail_telegraph:
				tail_telegraph.color.a = 0.28 + 0.34 * absf(sin(_anim_time * 24.0))
			if _state_timer <= 0.0:
				_enter_state(BossState.TAIL_SWEEP_STRIKE, 0.26)
		BossState.TAIL_SWEEP_STRIKE:
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
			if _state_timer <= 0.0:
				if _sweep_combo_remaining > 0:
					_sweep_combo_remaining -= 1
					_sweep_high = not _sweep_high
					_face_player(player)
					var prep_t := 0.42 if current_phase == 2 else 0.34
					_enter_state(BossState.TAIL_SWEEP_PREP, prep_t)
				else:
					_enter_vulnerable_opening()
		BossState.BREATH_CHARGE:
			_process_breath_charge(player)
		BossState.CRIMSON_BREATH:
			if _state_timer <= 0.0:
				if _breath_shots_remaining > 0:
					_breath_shots_remaining -= 1
					_face_player(player)
					_enter_state(BossState.BREATH_CHARGE, 0.36)
				else:
					_enter_vulnerable_opening()
		BossState.EARTHBREAKER_PREP:
			if earth_telegraph:
				earth_telegraph.color.a = 0.30 + 0.38 * absf(sin(_anim_time * 22.0))
			if _state_timer <= 0.0:
				_enter_state(BossState.EARTHBREAKER_SLAM, 0.26)
		BossState.EARTHBREAKER_SLAM:
			if _state_timer <= 0.0:
				_enter_vulnerable_opening()
		BossState.BARRAGE_CHARGE:
			_face_player(player)
			if _state_timer <= 0.0:
				_enter_state(BossState.NINE_TAIL_BARRAGE, 0.34)
		BossState.NINE_TAIL_BARRAGE:
			if _state_timer <= 0.0:
				_enter_vulnerable_opening()
		BossState.PHASE_SHIFT:
			_face_player(player)
			if _state_timer <= 0.0:
				if _pending_earthbreaker_on_resume:
					_pending_earthbreaker_on_resume = false
					_enter_state(BossState.EARTHBREAKER_PREP, 0.54 if current_phase == 2 else 0.44)
				else:
					_begin_next_decision(player)
		BossState.HURT:
			if _state_timer <= 0.0:
				_begin_next_decision(player)

	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left_x, arena_right_x)
	if global_position.y > boss_standing_center_y + 18.0:
		global_position.y = boss_standing_center_y
		velocity.y = 0.0


func _process_reposition_state(player: Node2D) -> void:
	_face_player(player)
	var move_spd := 135.0
	if current_phase == 2:
		move_spd = 175.0
	elif current_phase >= 3:
		move_spd = 215.0

	var dx_goal := _move_target_x - global_position.x
	if absf(dx_goal) > 12.0:
		velocity.x = signf(dx_goal) * move_spd
	else:
		velocity.x = 0.0

	if _state_timer <= 0.0 or absf(dx_goal) <= 14.0:
		_choose_attack_after_move(player)


func _begin_next_decision(player: Node2D) -> void:
	_face_player(player)
	if player:
		var px := player.global_position.x
		var dist := absf(px - global_position.x)
		# Stay in a fair, dynamic mid-range combat band rather than camping or overlapping
		if dist < 130.0:
			_move_target_x = clampf(global_position.x + (260.0 if px < global_position.x else -260.0), arena_left_x + 40.0, arena_right_x - 40.0)
			_enter_state(BossState.REPOSITION, 0.58 if current_phase == 1 else 0.42)
			return
		elif dist > 520.0:
			var step := 240.0 if px > global_position.x else -240.0
			_move_target_x = clampf(global_position.x + step, arena_left_x + 40.0, arena_right_x - 40.0)
			_enter_state(BossState.REPOSITION, 0.72 if current_phase == 1 else 0.52)
			return
	_choose_attack_after_move(player)


func _choose_attack_after_move(player: Node2D) -> void:
	_face_player(player)
	var dist := 260.0
	var player_elevated := false
	if player:
		dist = absf(player.global_position.x - global_position.x)
		player_elevated = (player.global_position.y < arena_floor_y - 68.0)

	_pattern_cycle_idx += 1
	if current_phase == 1:
		# Phase 1: Awakening — alternate Tail Devastation and Crimson Breath
		if dist <= 260.0 and (_pattern_cycle_idx % 2 == 1):
			_sweep_high = player_elevated
			_sweep_combo_remaining = 0
			_enter_state(BossState.TAIL_SWEEP_PREP, 0.56)
		else:
			_breath_shots_remaining = 0
			_enter_state(BossState.BREATH_CHARGE, 0.66)
		return

	if current_phase == 2:
		# Phase 2: Unleashed — Tail Combo, Crimson Breath, Earthbreaker, Nine-Tailed Barrage
		var slot := _pattern_cycle_idx % 4
		if slot == 0 and dist <= 310.0:
			_sweep_high = player_elevated
			_sweep_combo_remaining = 1
			_enter_state(BossState.TAIL_SWEEP_PREP, 0.48)
		elif slot == 1:
			_breath_shots_remaining = 0
			_enter_state(BossState.BREATH_CHARGE, 0.54)
		elif slot == 2:
			_enter_state(BossState.EARTHBREAKER_PREP, 0.58)
		else:
			_enter_state(BossState.BARRAGE_CHARGE, 0.52)
		return

	# Phase 3: Nine-Tailed Fury — rapid combos, Earthbreaker surges, dual Crimson Breath, heavy Barrage
	var p3_slot := _pattern_cycle_idx % 4
	if p3_slot == 0:
		_sweep_high = player_elevated
		_sweep_combo_remaining = 1
		_enter_state(BossState.TAIL_SWEEP_PREP, 0.40)
	elif p3_slot == 1:
		_breath_shots_remaining = 1
		_enter_state(BossState.BREATH_CHARGE, 0.46)
	elif p3_slot == 2:
		_enter_state(BossState.EARTHBREAKER_PREP, 0.48)
	else:
		_enter_state(BossState.BARRAGE_CHARGE, 0.42)


func _enter_vulnerable_opening() -> void:
	var open_dur := 0.88
	if current_phase == 2:
		open_dur = 0.72
	elif current_phase >= 3:
		open_dur = 0.62
	_enter_state(BossState.VULNERABLE_OPENING, open_dur)


func _process_breath_charge(player: Node2D) -> void:
	# Lock fixed aim slightly before shot release so player has a crisp dodge reaction window (zero tracking after!)
	if not _breath_aim_locked:
		_face_player(player)
		if _state_timer <= 0.16 or not player:
			_breath_aim_locked = true
			_breath_locked_dir = _compute_locked_aim_direction(player)
		else:
			_breath_locked_dir = _compute_locked_aim_direction(player)
	if sightline and muzzle_pos:
		var start_local := Vector2(54.0, -24.0)
		var local_dir := Vector2(absf(_breath_locked_dir.x), _breath_locked_dir.y).normalized()
		sightline.points = PackedVector2Array([start_local, start_local + local_dir * 520.0])
		sightline.default_color.a = 0.72 if _breath_aim_locked else 0.34
	if _state_timer <= 0.0:
		_enter_state(BossState.CRIMSON_BREATH, 0.24)


func _compute_locked_aim_direction(player: Node2D) -> Vector2:
	var muzzle := muzzle_pos.global_position if muzzle_pos else (global_position + Vector2(float(facing_direction) * 54.0, -24.0))
	if not player:
		return Vector2(float(facing_direction), 0.0)
	var delta := (player.global_position - muzzle)
	if delta.length_squared() < 4.0:
		return Vector2(float(facing_direction), 0.0)
	return delta.normalized()


func _fire_crimson_breath_beam() -> void:
	var host := get_parent() if get_parent() else get_tree().current_scene
	if not host:
		return
	var muzzle := muzzle_pos.global_position if muzzle_pos else (global_position + Vector2(float(facing_direction) * 54.0, -24.0))
	var spd := 580.0
	if current_phase == 2:
		spd = 650.0
	elif current_phase >= 3:
		spd = 720.0
	var proj := PROJ_ATTACK_SCRIPT.new() as Area2D
	proj.global_position = muzzle
	host.add_child(proj)
	proj.call("configure", 0, _breath_locked_dir, spd, 0.0, 1280.0)
	if AudioManager:
		AudioManager.play_sfx("shuriken_throw")


func _execute_earthbreaker_slam() -> void:
	var host := get_parent() if get_parent() else get_tree().current_scene
	if host:
		var spd := 315.0 if current_phase == 2 else 375.0
		for wave_dir_x in [-1.0, 1.0]:
			var wave := PROJ_ATTACK_SCRIPT.new() as Area2D
			wave.global_position = Vector2(global_position.x + wave_dir_x * 46.0, arena_floor_y)
			host.add_child(wave)
			wave.call("configure", 1, Vector2(wave_dir_x, 0.0), spd, 0.0, 1280.0)
	boss_earthbreaker_triggered.emit(Vector2(global_position.x, arena_floor_y), current_phase)
	if AudioManager:
		AudioManager.play_sfx("warning")


func _fire_nine_tailed_barrage() -> void:
	var host := get_parent() if get_parent() else get_tree().current_scene
	if not host or not FOX_ORB_SCENE:
		return
	var player := _get_active_player()
	_barrage_locked_dir = _compute_locked_aim_direction(player)
	var base_ang := _barrage_locked_dir.angle()
	var offsets_deg: Array[float] = [-21.0, -7.0, 7.0, 21.0]
	var spd := 272.0
	if current_phase >= 3:
		offsets_deg = [-28.0, -16.0, -5.0, 5.0, 16.0, 28.0]
		spd = 305.0
	var origin := muzzle_pos.global_position if muzzle_pos else (global_position + Vector2(float(facing_direction) * 48.0, -28.0))
	for i in range(offsets_deg.size()):
		var ang := base_ang + deg_to_rad(offsets_deg[i])
		var orb := FOX_ORB_SCENE.instantiate()
		orb.global_position = origin
		host.add_child(orb)
		if orb.has_method("set_fireball_variant"):
			orb.set_fireball_variant(i % 3)
		if orb.has_method("set_initial_velocity"):
			orb.set_initial_velocity(Vector2(cos(ang), sin(ang)), spd)
	if AudioManager:
		AudioManager.play_sfx("shuriken_throw")


func _update_tail_animations(_delta: float) -> void:
	if _tail_nodes.is_empty():
		return
	var freq := 2.8
	var amp := 8.5
	var tint := Color(1.0, 1.0, 1.0, 1.0)
	if current_phase == 2:
		freq = 4.6
		amp = 12.0
		tint = Color(1.0, 0.92, 0.94, 1.0)
	elif current_phase >= 3:
		freq = 7.0
		amp = 16.0
		tint = Color(1.0, 0.78, 0.78, 1.0)

	var is_whipping := (current_state == BossState.TAIL_SWEEP_STRIKE)
	var is_barrage := (current_state == BossState.BARRAGE_CHARGE or current_state == BossState.NINE_TAIL_BARRAGE)
	for i in range(_tail_nodes.size()):
		var t_node := _tail_nodes[i]
		if not is_instance_valid(t_node):
			continue
		var base_deg := TAIL_BASE_ANGLES_DEG[i] if i < TAIL_BASE_ANGLES_DEG.size() else 0.0
		var base_scl := TAIL_SCALES[i] if i < TAIL_SCALES.size() else 1.0
		var wave := sin(_anim_time * freq + float(i) * 0.68) * amp
		if current_state == BossState.DEFEATED:
			t_node.rotation_degrees = lerpf(t_node.rotation_degrees, 55.0 + float(i) * 4.0, 0.12)
		elif is_whipping:
			t_node.rotation_degrees = lerpf(base_deg, 138.0 + float(i) * 5.0, 0.85)
		elif is_barrage:
			t_node.rotation_degrees = base_deg * 1.24 + sin(_anim_time * 12.0 + float(i)) * 7.0
		else:
			t_node.rotation_degrees = base_deg + wave
		t_node.scale = Vector2(base_scl, base_scl)
		t_node.modulate = tint


func _update_ambient_fx(_delta: float) -> void:
	if body_sprite and current_state != BossState.DEFEATED:
		var breathe := 1.0 + 0.025 * sin(_anim_time * 3.2)
		body_sprite.scale = Vector2(1.0, breathe)
	if mouth_glow and mouth_glow.visible:
		var p := 0.85 + 0.25 * sin(_anim_time * 22.0)
		mouth_glow.scale = Vector2(p, p)
	if phase_barrier and phase_barrier.visible:
		phase_barrier.rotation = _anim_time * 2.2
		var base_barrier := Color(0.96, 0.16, 0.34, 0.26 + 0.16 * absf(sin(_anim_time * 14.0)))
		phase_barrier.color = phase_barrier.color.lerp(base_barrier, 0.22)


func _process_defeat_dissolve(delta: float) -> void:
	_defeat_elapsed += delta
	if visual_root:
		var shake_x := sin(_defeat_elapsed * 48.0) * 3.5 * clampf(1.0 - _defeat_elapsed, 0.0, 1.0)
		visual_root.position.x = shake_x
		var fade := clampf(1.0 - (_defeat_elapsed / 1.15), 0.0, 1.0)
		visual_root.modulate = Color(1.0, 0.65 + 0.35 * fade, 0.65 + 0.35 * fade, fade)
	if _defeat_elapsed >= 1.15 and not _defeat_emitted:
		_defeat_emitted = true
		visible = false
		boss_defeated.emit()
		eliminated.emit(self)


func is_vulnerable_now() -> bool:
	if is_dead or current_state == BossState.DEFEATED:
		return false
	if current_state == BossState.INTRO or current_state == BossState.PHASE_SHIFT or current_state == BossState.HURT:
		return false
	if _hurt_invuln_timer > 0.0:
		return false
	return true


func try_receive_shuriken_hit(_damage: int = 1, _hit_part: Node = null) -> int:
	if is_dead or current_state == BossState.DEFEATED:
		return -1
	if not is_vulnerable_now():
		# Blocked by visible PhaseBarrier or post-hit stagger -> zero damage, zero ammo drop
		_flash_barrier_deflect()
		return 0

	current_health = maxi(0, current_health - 1)
	_hurt_invuln_timer = 0.16
	boss_health_changed.emit(current_health, max_health)

	if AudioManager:
		AudioManager.play_sfx("hit")

	if current_health <= 0:
		is_dead = true
		_enter_state(BossState.DEFEATED, 1.15)
		return 1

	var prefer_dir := -1.0
	var player := _get_active_player()
	if player:
		prefer_dir = 1.0 if player.global_position.x < global_position.x else -1.0
	boss_hit_drop_requested.emit(global_position + Vector2(0.0, -28.0), prefer_dir)

	var new_phase := _compute_phase_for_hp(current_health)
	if new_phase > current_phase:
		current_phase = new_phase
		_pending_earthbreaker_on_resume = true
		boss_phase_changed.emit(current_phase)
		_enter_state(BossState.PHASE_SHIFT, 0.78)
	else:
		_enter_state(BossState.HURT, 0.18)
	return 1


func _flash_barrier_deflect() -> void:
	if phase_barrier:
		phase_barrier.color = Color(1.0, 0.90, 0.55, 0.65)
	if AudioManager:
		AudioManager.play_sfx("warning")


func _on_alive_respawn_reset() -> void:
	# Rewarded revive preserves current_health & current_phase while giving safe grace space
	if is_dead:
		return
	_disable_attack_telegraphs_and_hazards()
	_sweep_combo_remaining = 0
	_breath_shots_remaining = 0
	_pending_earthbreaker_on_resume = false
	_enter_state(BossState.REPOSITION, 0.85)


func _on_full_run_reset() -> void:
	reset_boss_for_retry()


func take_hit(_damage: int = 1) -> void:
	# Route generic calls cleanly through strict 1-HP Shuriken rule
	try_receive_shuriken_hit(1, null)


func get_boss_state() -> int:
	return current_state


func get_phase() -> int:
	return current_phase


func get_tail_count() -> int:
	return _tail_nodes.size()


func get_last_attack_name() -> String:
	return last_attack_name


func force_pattern_for_test(pattern_name: String) -> void:
	if is_dead:
		return
	_hurt_invuln_timer = 0.0
	var p := _get_active_player()
	_face_player(p)
	match pattern_name:
		"TAIL_SWEEP":
			_sweep_high = false
			_sweep_combo_remaining = 0
			_enter_state(BossState.TAIL_SWEEP_PREP, 0.18)
		"CRIMSON_BREATH":
			_breath_shots_remaining = 0
			_breath_locked_dir = _compute_locked_aim_direction(p)
			_breath_aim_locked = true
			_enter_state(BossState.BREATH_CHARGE, 0.16)
		"EARTHBREAKER":
			_enter_state(BossState.EARTHBREAKER_PREP, 0.18)
		"BARRAGE":
			_enter_state(BossState.BARRAGE_CHARGE, 0.16)
		"OPEN":
			_enter_state(BossState.VULNERABLE_OPENING, 0.90)
