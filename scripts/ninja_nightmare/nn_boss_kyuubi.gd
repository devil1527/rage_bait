class_name NinjaBossKyuubi
extends NinjaEnemyBase

## World 4 Final Boss — KYUUBI, THE NINE-TAILED FOX (Stage 20 Redesign).
## Gigantic living supernatural almost-black four-legged nine-tailed fox:
## - Strictly quadruped fox anatomy across every state (run, crouch, rear, charge, weakened, collapse).
## - Active predator AI: stalks player across arena, leaps smoothly via gravity (zero teleportation),
##   maintains fair standoff distance, and uses passive contact protection outside active attacks.
## - ZERO directional arrows/sightlines and ZERO long laser beams: relies on natural physical cues
##   and replaces beams with compact straight-line Crimson Fireballs.
## - Strictly 10 HP across 3 Phases: P1 (10-8), P2 (7-4), P3 (3-1).
## - After 10th valid small-Shuriken hit (0 HP): stops normal combat cleanly, enters WEAKENED_FINISH
##   stagger, and awaits the 11th & final Giant Shuriken strike to trigger four-legged collapse defeat.

signal boss_health_changed(current_hp: int, max_hp: int)
signal boss_phase_changed(new_phase: int)
signal boss_weakened_ready_for_finale
signal boss_earthbreaker_triggered(slam_origin: Vector2, phase: int)
signal boss_intro_completed
signal boss_defeated

const PROJ_ATTACK_SCRIPT: Script = preload("res://scripts/ninja_nightmare/nn_kyuubi_attack_proj.gd")
const FOX_ORB_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_fox_crimson_orb.tscn")

const TEX_IDLE: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_idle.png")
const TEX_RUN1: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_run1.png")
const TEX_RUN2: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_run2.png")
const TEX_CROUCH: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_crouch.png")
const TEX_MOUTH_CHARGE: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_mouth_charge.png")
const TEX_PAW_RAISE: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_paw_raise.png")
const TEX_HURT: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_hurt.png")
const TEX_WEAKENED: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_weakened.png")
const TEX_DEFEAT: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_defeat.png")

const TAIL_BASE_ANGLES_DEG: Array[float] = [-10.0, 2.0, 14.0, 26.0, 38.0, 50.0, 62.0, 74.0, 86.0]
const TAIL_SCALES: Array[float] = [0.88, 0.96, 1.04, 1.12, 1.18, 1.12, 1.04, 0.96, 0.88]

enum BossState {
	INTRO = 0,
	STALK = 1,
	PREDATOR_JUMP = 2,
	ATTACK_OPENING = 3,
	TAIL_SWEEP_PREP = 4,
	TAIL_SWEEP_STRIKE = 5,
	LUNGE_PREP = 6,
	LUNGE_DASH = 7,
	FIREBALL_CHARGE = 8,
	FIREBALL_BURST = 9,
	EARTHBREAKER_PREP = 10,
	EARTHBREAKER_SLAM = 11,
	BARRAGE_CHARGE = 12,
	BARRAGE_FIRE = 13,
	HURT = 14,
	WEAKENED_FINISH = 15,
	DEFEATED = 16,
}

@export var arena_floor_y: float = 416.0
@export var arena_left_x: float = 160.0
@export var arena_right_x: float = 1120.0
@export var boss_standing_center_y: float = 370.0

## Used by NinjaNightmarePlayer so enormous boss body overlap doesn't cheap-shot during passive movement
var is_passive_contact_safe: bool = true

var current_state: BossState = BossState.INTRO
var current_phase: int = 1
var last_attack_name: String = "NONE"
var small_shuriken_hits: int = 0

var _state_timer: float = 1.25
var _hurt_invuln_timer: float = 0.0
var _anim_time: float = 0.0
var _run_cycle_timer: float = 0.0
var _run_frame: int = 1
var _defeat_elapsed: float = 0.0
var _defeat_emitted: bool = false

var _stalk_chase_budget: float = 1.2
var _jump_cooldown: float = 1.5
var _sweep_combo_remaining: int = 0
var _lunge_dir_x: float = -1.0
var _fireball_waves_remaining: int = 0
var _fireball_locked_dir: Vector2 = Vector2.LEFT
var _pattern_cycle_idx: int = 0
var _resume_state_after_hurt: BossState = BossState.STALK
var _resume_timer_after_hurt: float = 0.5

@onready var visual_root: Node2D = get_node_or_null("VisualRoot")
@onready var body_sprite: Sprite2D = get_node_or_null("VisualRoot/BodySprite")
@onready var tail_rig: Node2D = get_node_or_null("VisualRoot/TailRig")
@onready var smoke_aura_root: Node2D = get_node_or_null("VisualRoot/SmokeAura")
@onready var mouth_glow: Polygon2D = get_node_or_null("VisualRoot/MouthGlow")
@onready var tail_aura: Polygon2D = get_node_or_null("VisualRoot/TailAura")
@onready var earth_cracks: Sprite2D = get_node_or_null("VisualRoot/EarthCracks")
@onready var tail_sweep_hazard: Area2D = get_node_or_null("TailSweepHazard")
@onready var tail_sweep_col: CollisionShape2D = get_node_or_null("TailSweepHazard/CollisionShape2D")
@onready var lunge_hazard: Area2D = get_node_or_null("LungeHazard")
@onready var lunge_col: CollisionShape2D = get_node_or_null("LungeHazard/CollisionShape2D")

var _tail_nodes: Array[Node2D] = []
var _smoke_wisps: Array[Polygon2D] = []


func _ready() -> void:
	max_health = 10
	throw_enabled = false
	jump_enabled = false
	use_custom_combat_stats = true
	super._ready()
	floor_snap_length = 10.0
	_cache_visual_parts()
	_reset_boss_internal(1.25)


func _cache_visual_parts() -> void:
	_tail_nodes.clear()
	if tail_rig:
		for child in tail_rig.get_children():
			if child is Node2D:
				_tail_nodes.append(child as Node2D)
	_smoke_wisps.clear()
	if smoke_aura_root:
		for child in smoke_aura_root.get_children():
			if child is Polygon2D:
				_smoke_wisps.append(child as Polygon2D)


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
		visual_root.position = Vector2.ZERO
		visual_root.modulate = Color.WHITE
	_reset_boss_internal(0.95)


func _reset_boss_internal(intro_duration: float) -> void:
	current_health = max_health
	small_shuriken_hits = 0
	current_phase = 1
	last_attack_name = "NONE"
	is_passive_contact_safe = true
	_hurt_invuln_timer = 0.0
	_anim_time = 0.0
	_run_cycle_timer = 0.0
	_run_frame = 1
	_defeat_elapsed = 0.0
	_defeat_emitted = false
	_stalk_chase_budget = 1.0
	_jump_cooldown = 1.6
	_sweep_combo_remaining = 0
	_fireball_waves_remaining = 0
	_pattern_cycle_idx = 0
	_disable_attack_telegraphs_and_hazards()
	_enter_state(BossState.INTRO, intro_duration)
	boss_health_changed.emit(current_health, max_health)
	boss_phase_changed.emit(current_phase)


func _disable_attack_telegraphs_and_hazards() -> void:
	if mouth_glow:
		mouth_glow.visible = false
	if tail_aura:
		tail_aura.visible = false
	if earth_cracks:
		earth_cracks.visible = false
	_set_tail_sweep_active(false)
	_set_lunge_hazard_active(false)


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


func _set_lunge_hazard_active(active: bool) -> void:
	if lunge_hazard:
		var target_layer := 4 if active else 0
		if lunge_hazard.collision_layer != target_layer:
			lunge_hazard.collision_layer = target_layer
		if lunge_hazard.monitoring != active:
			lunge_hazard.set_deferred("monitoring", active)
		if lunge_hazard.monitorable != active:
			lunge_hazard.set_deferred("monitorable", active)
	if lunge_col and lunge_col.disabled != (not active):
		lunge_col.set_deferred("disabled", not active)


func _update_facing() -> void:
	if visual_root:
		visual_root.scale.x = 1.0 if facing_direction >= 0 else -1.0
	var sgn: float = 1.0 if facing_direction >= 0 else -1.0
	if muzzle_pos:
		muzzle_pos.position = Vector2(sgn * 66.0, -14.0)
	if tail_sweep_hazard:
		tail_sweep_hazard.position = Vector2(sgn * 112.0, 12.0)


func _face_player(player: Node2D, threshold: float = 28.0) -> void:
	if not player:
		return
	var dx := player.global_position.x - global_position.x
	if absf(dx) > threshold:
		var new_dir := 1 if dx >= 0.0 else -1
		if new_dir != facing_direction:
			facing_direction = new_dir
			_update_facing()


func _compute_phase_for_hp(hp: int) -> int:
	if hp <= 3:
		return 3
	if hp <= 7:
		return 2
	return 1


func _enter_state(next_state: BossState, duration: float) -> void:
	current_state = next_state
	_state_timer = duration
	_disable_attack_telegraphs_and_hazards()
	is_passive_contact_safe = (next_state != BossState.LUNGE_DASH)

	match next_state:
		BossState.INTRO:
			velocity = Vector2.ZERO
			_set_body_texture(TEX_IDLE)
			if alert_icon:
				alert_icon.visible = false
		BossState.STALK:
			_set_body_texture(TEX_RUN1)
			if alert_icon:
				alert_icon.visible = false
		BossState.PREDATOR_JUMP:
			_set_body_texture(TEX_RUN1)
		BossState.ATTACK_OPENING:
			velocity.x = 0.0
			_set_body_texture(TEX_IDLE)
		BossState.TAIL_SWEEP_PREP:
			velocity.x = 0.0
			last_attack_name = "NINE_TAIL_SWEEP"
			_set_body_texture(TEX_CROUCH)
			if tail_aura:
				tail_aura.visible = true
		BossState.TAIL_SWEEP_STRIKE:
			velocity.x = float(facing_direction) * 95.0
			_set_body_texture(TEX_IDLE)
			if tail_aura:
				tail_aura.visible = true
			_set_tail_sweep_active(true)
			if AudioManager:
				AudioManager.play_sfx("sword_slash")
		BossState.LUNGE_PREP:
			velocity.x = 0.0
			last_attack_name = "PREDATOR_LUNGE"
			_set_body_texture(TEX_CROUCH)
		BossState.LUNGE_DASH:
			var dash_spd := 450.0 if current_phase == 1 else (515.0 if current_phase == 2 else 575.0)
			velocity.x = _lunge_dir_x * dash_spd
			_set_body_texture(TEX_RUN1)
			_set_lunge_hazard_active(true)
			if AudioManager:
				AudioManager.play_sfx("warning")
		BossState.FIREBALL_CHARGE:
			velocity.x = 0.0
			last_attack_name = "CRIMSON_FIREBALLS"
			_set_body_texture(TEX_MOUTH_CHARGE)
			if mouth_glow:
				mouth_glow.visible = true
		BossState.FIREBALL_BURST:
			velocity.x = 0.0
			_set_body_texture(TEX_MOUTH_CHARGE)
			if mouth_glow:
				mouth_glow.visible = true
			_fire_crimson_energy_ball_wave()
		BossState.EARTHBREAKER_PREP:
			velocity.x = 0.0
			last_attack_name = "EARTHBREAKER"
			_set_body_texture(TEX_PAW_RAISE)
			if earth_cracks:
				earth_cracks.visible = true
		BossState.EARTHBREAKER_SLAM:
			velocity.x = 0.0
			_set_body_texture(TEX_CROUCH)
			_execute_earthbreaker_slam()
		BossState.BARRAGE_CHARGE:
			velocity.x = 0.0
			last_attack_name = "NINE_TAILED_BARRAGE"
			_set_body_texture(TEX_CROUCH)
			if tail_aura:
				tail_aura.visible = true
		BossState.BARRAGE_FIRE:
			velocity.x = 0.0
			_set_body_texture(TEX_IDLE)
			if tail_aura:
				tail_aura.visible = true
			_fire_nine_tailed_barrage()
		BossState.HURT:
			velocity.x = 0.0
			_set_body_texture(TEX_HURT)
		BossState.WEAKENED_FINISH:
			velocity = Vector2.ZERO
			_set_body_texture(TEX_WEAKENED)
			_sweep_combo_remaining = 0
			_fireball_waves_remaining = 0
		BossState.DEFEATED:
			velocity = Vector2.ZERO
			_set_body_texture(TEX_DEFEAT)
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
	if _jump_cooldown > 0.0:
		_jump_cooldown = maxf(0.0, _jump_cooldown - delta)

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
				_begin_stalk_or_attack(player)
		BossState.STALK:
			_process_stalk_state(player, delta)
		BossState.PREDATOR_JUMP:
			_process_predator_jump(delta)
		BossState.ATTACK_OPENING:
			_face_player(player, 38.0)
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_begin_stalk_or_attack(player)
		BossState.TAIL_SWEEP_PREP:
			_face_player(player, 42.0)
			if _state_timer <= 0.0:
				_enter_state(BossState.TAIL_SWEEP_STRIKE, 0.30)
		BossState.TAIL_SWEEP_STRIKE:
			velocity.x = move_toward(velocity.x, 0.0, 320.0 * delta)
			if _state_timer <= 0.0:
				if _sweep_combo_remaining > 0:
					_sweep_combo_remaining -= 1
					_face_player(player, 18.0)
					_enter_state(BossState.TAIL_SWEEP_PREP, 1.05 if current_phase == 2 else 0.90)
				else:
					_enter_post_attack_opening()
		BossState.LUNGE_PREP:
			# Lock direction slightly before leap cleanly without directional arrows
			if _state_timer > 0.30:
				_face_player(player, 24.0)
				_lunge_dir_x = float(facing_direction)
			if _state_timer <= 0.0:
				_enter_state(BossState.LUNGE_DASH, 0.44)
		BossState.LUNGE_DASH:
			if global_position.x <= arena_left_x + 8.0 and velocity.x < 0.0:
				velocity.x = 0.0
			elif global_position.x >= arena_right_x - 8.0 and velocity.x > 0.0:
				velocity.x = 0.0
			if _state_timer <= 0.0:
				_enter_post_attack_opening()
		BossState.FIREBALL_CHARGE:
			_face_player(player, 24.0)
			if _state_timer <= 0.0:
				_fireball_locked_dir = _compute_locked_aim_direction(player)
				_fireball_waves_remaining = 0 if current_phase == 1 else (1 if current_phase == 2 else 2)
				_enter_state(BossState.FIREBALL_BURST, 0.26)
		BossState.FIREBALL_BURST:
			if _state_timer <= 0.0:
				if _fireball_waves_remaining > 0:
					_fireball_waves_remaining -= 1
					_face_player(player, 18.0)
					_fireball_locked_dir = _compute_locked_aim_direction(player)
					_enter_state(BossState.FIREBALL_BURST, 0.28)
				else:
					_enter_post_attack_opening()
		BossState.EARTHBREAKER_PREP:
			if earth_cracks:
				earth_cracks.modulate.a = 0.55 + 0.45 * absf(sin(_anim_time * 18.0))
			if _state_timer <= 0.0:
				_enter_state(BossState.EARTHBREAKER_SLAM, 0.28)
		BossState.EARTHBREAKER_SLAM:
			if _state_timer <= 0.0:
				_enter_post_attack_opening()
		BossState.BARRAGE_CHARGE:
			_face_player(player, 24.0)
			if _state_timer <= 0.0:
				_enter_state(BossState.BARRAGE_FIRE, 0.34)
		BossState.BARRAGE_FIRE:
			if _state_timer <= 0.0:
				_enter_post_attack_opening()
		BossState.HURT:
			if _state_timer <= 0.0:
				# Resume interrupted windup cleanly OR stalk naturally without breaking rhythm
				if _resume_state_after_hurt != BossState.STALK and _resume_state_after_hurt != BossState.HURT:
					_enter_state(_resume_state_after_hurt, maxf(0.28, _resume_timer_after_hurt))
				else:
					_begin_stalk_or_attack(player)
		BossState.WEAKENED_FINISH:
			# Paused trembling on four paws awaiting the 11th Giant Shuriken strike!
			velocity = Vector2.ZERO

	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left_x, arena_right_x)
	if global_position.y > boss_standing_center_y + 16.0:
		global_position.y = boss_standing_center_y
		velocity.y = 0.0


func _process_stalk_state(player: Node2D, delta: float) -> void:
	_face_player(player, 34.0)
	_run_cycle_timer += delta
	if _run_cycle_timer >= 0.14:
		_run_cycle_timer = 0.0
		_run_frame = 2 if _run_frame == 1 else 1
		_set_body_texture(TEX_RUN2 if _run_frame == 2 else TEX_RUN1)

	var stalk_spd := 155.0 if current_phase == 1 else (188.0 if current_phase == 2 else 222.0)
	if player:
		var dx := player.global_position.x - global_position.x
		var dist := absf(dx)
		if dist > 225.0:
			velocity.x = signf(dx) * stalk_spd
		elif dist < 138.0:
			# Back off / create breathing room cleanly without body camping
			var retreat_dir := -signf(dx) if absf(dx) > 4.0 else -float(facing_direction)
			if (global_position.x <= arena_left_x + 36.0 and retreat_dir < 0.0) or (global_position.x >= arena_right_x - 36.0 and retreat_dir > 0.0):
				velocity.x = 0.0
			else:
				velocity.x = retreat_dir * (stalk_spd * 0.82)
		else:
			velocity.x = 0.0

		# Fox leaps athletically toward arena center or elevated player when camping high
		if _jump_cooldown <= 0.0 and is_on_floor() and (player.global_position.y < arena_floor_y - 95.0 or (dist > 360.0 and _pattern_cycle_idx % 3 == 2)):
			_launch_predator_jump(player)
			return
	else:
		velocity.x = 0.0

	if _state_timer <= 0.0:
		_choose_next_attack(player)


func _launch_predator_jump(player: Node2D) -> void:
	_jump_cooldown = 3.2
	_face_player(player, 14.0)
	var jump_dir := float(facing_direction)
	if global_position.x < 260.0:
		jump_dir = 1.0
	elif global_position.x > 1020.0:
		jump_dir = -1.0
	velocity = Vector2(jump_dir * 275.0, -490.0)
	_enter_state(BossState.PREDATOR_JUMP, 1.35)


func _process_predator_jump(delta: float) -> void:
	_set_body_texture(TEX_RUN1 if velocity.y < 0.0 else TEX_CROUCH)
	if is_on_floor() and velocity.y >= 0.0 and _state_timer < 1.15:
		velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
		_choose_next_attack(_get_active_player())
	elif _state_timer <= 0.0:
		_enter_state(BossState.STALK, 0.6)


func _begin_stalk_or_attack(player: Node2D) -> void:
	var chase_dur := 0.95 if current_phase == 1 else (0.78 if current_phase == 2 else 0.62)
	_enter_state(BossState.STALK, chase_dur)


func _enter_post_attack_opening() -> void:
	var open_dur := 0.85 if current_phase == 1 else (0.70 if current_phase == 2 else 0.58)
	_enter_state(BossState.ATTACK_OPENING, open_dur)


func _choose_next_attack(player: Node2D) -> void:
	_face_player(player, 18.0)
	var dist := 240.0
	if player:
		dist = absf(player.global_position.x - global_position.x)
	_pattern_cycle_idx += 1

	if current_phase == 1:
		# Phase 1 Awakening (10-8 HP): Tail Sweep, Predator Lunge, Occasional Crimson Fireballs
		var slot := _pattern_cycle_idx % 3
		if slot == 0 and dist <= 290.0:
			_sweep_combo_remaining = 0
			_enter_state(BossState.TAIL_SWEEP_PREP, 1.50)
		elif slot == 1:
			_lunge_dir_x = float(facing_direction)
			_enter_state(BossState.LUNGE_PREP, 1.55)
		else:
			_enter_state(BossState.FIREBALL_CHARGE, 1.60)
		return

	if current_phase == 2:
		# Phase 2 Unleashed (7-4 HP): Tail Combo, Earthbreaker, Crimson Fireballs, Nine-Tailed Barrage, Lunge
		var slot := _pattern_cycle_idx % 5
		if slot == 0:
			_sweep_combo_remaining = 1
			_enter_state(BossState.TAIL_SWEEP_PREP, 1.25)
		elif slot == 1:
			_enter_state(BossState.EARTHBREAKER_PREP, 1.70)
		elif slot == 2:
			_enter_state(BossState.BARRAGE_CHARGE, 1.60)
		elif slot == 3:
			_lunge_dir_x = float(facing_direction)
			_enter_state(BossState.LUNGE_PREP, 1.30)
		else:
			_enter_state(BossState.FIREBALL_CHARGE, 1.35)
		return

	# Phase 3 Nine-Tailed Fury (3-1 HP): Tactical combos with shorter yet fair telegraphs (1.0s-1.45s)
	var p3_slot := _pattern_cycle_idx % 5
	if p3_slot == 0:
		_sweep_combo_remaining = 1
		_enter_state(BossState.TAIL_SWEEP_PREP, 1.05)
	elif p3_slot == 1:
		_enter_state(BossState.FIREBALL_CHARGE, 1.15)
	elif p3_slot == 2:
		_enter_state(BossState.EARTHBREAKER_PREP, 1.45)
	elif p3_slot == 3:
		_enter_state(BossState.BARRAGE_CHARGE, 1.30)
	else:
		_lunge_dir_x = float(facing_direction)
		_enter_state(BossState.LUNGE_PREP, 1.05)


func _compute_locked_aim_direction(player: Node2D) -> Vector2:
	var muzzle := muzzle_pos.global_position if muzzle_pos else (global_position + Vector2(float(facing_direction) * 66.0, -14.0))
	if not player:
		return Vector2(float(facing_direction), 0.0)
	var delta := player.global_position - muzzle
	if delta.length_squared() < 4.0:
		return Vector2(float(facing_direction), 0.0)
	return delta.normalized()


func _fire_crimson_energy_ball_wave() -> void:
	# Replaces the removed long laser completely with compact fixed-direction Crimson Fireballs
	var host := get_parent() if get_parent() else get_tree().current_scene
	if not host:
		return
	var muzzle := muzzle_pos.global_position if muzzle_pos else (global_position + Vector2(float(facing_direction) * 66.0, -14.0))
	var base_ang := _fireball_locked_dir.angle()
	var offsets_deg: Array[float] = [-13.0, 0.0, 13.0]
	var spd := 275.0
	if current_phase == 2:
		offsets_deg = [-16.0, 16.0] if _fireball_waves_remaining == 1 else [-7.0, 7.0]
		spd = 305.0
	elif current_phase >= 3:
		offsets_deg = [-19.0, 0.0, 19.0] if _fireball_waves_remaining % 2 == 0 else [-11.0, 11.0]
		spd = 328.0

	for off_deg in offsets_deg:
		var ang := base_ang + deg_to_rad(off_deg)
		var orb := PROJ_ATTACK_SCRIPT.new() as Area2D
		orb.global_position = muzzle
		host.add_child(orb)
		orb.call("configure", 0, Vector2(cos(ang), sin(ang)), spd, 0.0, 1280.0)
	if AudioManager:
		AudioManager.play_sfx("shuriken_throw")


func _execute_earthbreaker_slam() -> void:
	var host := get_parent() if get_parent() else get_tree().current_scene
	if host:
		var spd := 295.0 if current_phase == 2 else 350.0
		for wave_dir_x in [-1.0, 1.0]:
			var wave := PROJ_ATTACK_SCRIPT.new() as Area2D
			wave.global_position = Vector2(global_position.x + wave_dir_x * 52.0, arena_floor_y)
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
	var aim_dir := _compute_locked_aim_direction(player)
	var base_ang := aim_dir.angle()
	var offsets_deg: Array[float] = [-28.0, -14.0, 0.0, 14.0, 28.0]
	var spd := 258.0
	if current_phase >= 3:
		offsets_deg = [-36.0, -24.0, -12.0, 0.0, 12.0, 24.0, 36.0]
		spd = 290.0
	var tail_origin := tail_rig.global_position if tail_rig else (global_position + Vector2(-float(facing_direction) * 46.0, -6.0))
	for i in range(offsets_deg.size()):
		var ang := base_ang + deg_to_rad(offsets_deg[i])
		var orb := FOX_ORB_SCENE.instantiate()
		orb.global_position = tail_origin + Vector2(0.0, -18.0)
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
	var freq := 2.6
	var amp := 9.0
	var tint := Color(1.0, 1.0, 1.0, 1.0)
	if current_phase == 2:
		freq = 4.4
		amp = 12.5
		tint = Color(1.0, 0.88, 0.90, 1.0)
	elif current_phase >= 3:
		freq = 6.6
		amp = 16.5
		tint = Color(1.0, 0.68, 0.72, 1.0)

	var is_sweep_prep := (current_state == BossState.TAIL_SWEEP_PREP)
	var is_whipping := (current_state == BossState.TAIL_SWEEP_STRIKE)
	var is_barrage := (current_state == BossState.BARRAGE_CHARGE or current_state == BossState.BARRAGE_FIRE)
	var is_weakened := (current_state == BossState.WEAKENED_FINISH)
	var is_defeat := (current_state == BossState.DEFEATED)

	for i in range(_tail_nodes.size()):
		var t_node := _tail_nodes[i]
		if not is_instance_valid(t_node):
			continue
		var base_deg := TAIL_BASE_ANGLES_DEG[i] if i < TAIL_BASE_ANGLES_DEG.size() else 0.0
		var base_scl := TAIL_SCALES[i] if i < TAIL_SCALES.size() else 1.0
		var wave := sin(_anim_time * freq + float(i) * 0.72) * amp
		if is_defeat:
			t_node.rotation_degrees = lerpf(t_node.rotation_degrees, -12.0 - float(i) * 1.5, 0.14)
		elif is_weakened:
			# Tails sag trembling low near back when destabilized at 0 HP
			t_node.rotation_degrees = lerpf(t_node.rotation_degrees, -4.0 + float(i) * 3.5 + sin(_anim_time * 9.0 + float(i)) * 3.0, 0.15)
		elif is_sweep_prep:
			# Raise tails high back above fox before whip (natural telegraph)
			t_node.rotation_degrees = lerpf(t_node.rotation_degrees, 56.0 + float(i) * 4.5 + sin(_anim_time * 16.0 + float(i)) * 4.0, 0.22)
		elif is_whipping:
			t_node.rotation_degrees = lerpf(base_deg, 152.0 + float(i) * 4.0, 0.85)
		elif is_barrage:
			t_node.rotation_degrees = base_deg * 1.25 + sin(_anim_time * 14.0 + float(i)) * 8.0
		else:
			t_node.rotation_degrees = base_deg + wave
		t_node.scale = Vector2(base_scl, base_scl)
		t_node.modulate = tint


func _update_ambient_fx(_delta: float) -> void:
	if body_sprite and current_state != BossState.DEFEATED:
		var breathe := 1.0 + 0.022 * sin(_anim_time * 3.4)
		body_sprite.scale = Vector2(1.0, breathe)
		if current_state == BossState.WEAKENED_FINISH:
			body_sprite.position.x = sin(_anim_time * 34.0) * 2.0
		else:
			body_sprite.position.x = 0.0

	if smoke_aura_root:
		var aura_scale := 1.0 if current_phase == 1 else (1.15 if current_phase == 2 else 1.32)
		smoke_aura_root.scale = Vector2(aura_scale, aura_scale)
		for i in range(_smoke_wisps.size()):
			var wisp := _smoke_wisps[i]
			if current_state == BossState.WEAKENED_FINISH:
				wisp.color.a = 0.16 + 0.14 * sin(_anim_time * 22.0 + float(i))
			elif current_state == BossState.DEFEATED:
				wisp.color.a = maxf(0.0, wisp.color.a - 0.04)
			else:
				var base_a := 0.34 if current_phase == 1 else (0.48 if current_phase == 2 else 0.62)
				wisp.color.a = base_a + 0.14 * sin(_anim_time * 5.0 + float(i) * 1.6)
				wisp.position.y = sin(_anim_time * 3.5 + float(i) * 1.4) * 4.0

	if mouth_glow and mouth_glow.visible:
		var mp := 0.85 + 0.28 * absf(sin(_anim_time * 18.0))
		mouth_glow.scale = Vector2(mp, mp)
	if tail_aura and tail_aura.visible:
		tail_aura.color.a = 0.26 + 0.24 * absf(sin(_anim_time * 16.0))


func _process_defeat_dissolve(delta: float) -> void:
	_defeat_elapsed += delta
	if visual_root:
		var sink_y := lerpf(0.0, 12.0, clampf(_defeat_elapsed / 0.5, 0.0, 1.0))
		visual_root.position.y = sink_y
		var fade := clampf(1.0 - maxf(0.0, _defeat_elapsed - 0.35) / 1.15, 0.0, 1.0)
		visual_root.modulate = Color(1.0, 0.72 + 0.28 * fade, 0.72 + 0.28 * fade, fade)
	if _defeat_elapsed >= 1.50 and not _defeat_emitted:
		_defeat_emitted = true
		visible = false
		boss_defeated.emit()
		eliminated.emit(self)


func is_vulnerable_now() -> bool:
	if is_dead or current_state == BossState.DEFEATED or current_state == BossState.WEAKENED_FINISH:
		return false
	if current_state == BossState.INTRO:
		return false
	if _hurt_invuln_timer > 0.0:
		return false
	return true


func try_receive_shuriken_hit(_damage: int = 1, _hit_part: Node = null) -> int:
	# Handles ONLY small Shurikens (1 HP per valid hit, max 10 -> WEAKENED_FINISH awaiting Giant Shuriken)
	if is_dead or current_state == BossState.DEFEATED:
		return -1
	if not is_vulnerable_now():
		return 0

	current_health = maxi(0, current_health - 1)
	small_shuriken_hits += 1
	_hurt_invuln_timer = 0.14
	boss_health_changed.emit(current_health, max_health)

	if AudioManager:
		AudioManager.play_sfx("hit")

	if current_health <= 0:
		# Reached 0 HP on 10th valid small-Shuriken hit -> Dramatic Finale awaiting 11th Giant Shuriken!
		_enter_state(BossState.WEAKENED_FINISH, 999.0)
		boss_weakened_ready_for_finale.emit()
		return 1

	var new_phase := _compute_phase_for_hp(current_health)
	if new_phase > current_phase:
		current_phase = new_phase
		boss_phase_changed.emit(current_phase)
	_resume_state_after_hurt = current_state if current_state != BossState.HURT else BossState.STALK
	_resume_timer_after_hurt = maxf(0.25, _state_timer)
	_enter_state(BossState.HURT, 0.14)
	return 1


func try_receive_giant_shuriken_hit() -> int:
	# Strictly accepts the 11th & final Giant Shuriken ONLY after 10 small Shurikens weakened Kyuubi
	if is_dead or current_state == BossState.DEFEATED:
		return -1
	if current_state != BossState.WEAKENED_FINISH:
		return 0
	is_dead = true
	if AudioManager:
		AudioManager.play_sfx("enemy_kill")
	_enter_state(BossState.DEFEATED, 1.50)
	return 2


func _on_alive_respawn_reset() -> void:
	if is_dead:
		return
	_disable_attack_telegraphs_and_hazards()
	if current_state == BossState.WEAKENED_FINISH:
		return
	_sweep_combo_remaining = 0
	_fireball_waves_remaining = 0
	_enter_state(BossState.STALK, 0.90)


func _on_full_run_reset() -> void:
	reset_boss_for_retry()


func take_hit(_damage: int = 1) -> void:
	try_receive_shuriken_hit(1, null)


func get_boss_state() -> int:
	return current_state


func get_phase() -> int:
	return current_phase


func get_tail_count() -> int:
	return _tail_nodes.size()


func get_last_attack_name() -> String:
	return last_attack_name


func is_weakened_for_giant_shuriken() -> bool:
	return current_state == BossState.WEAKENED_FINISH and not is_dead


func force_pattern_for_test(pattern_name: String) -> void:
	if is_dead:
		return
	_hurt_invuln_timer = 0.0
	var p := _get_active_player()
	_face_player(p, 10.0)
	match pattern_name:
		"STALK":
			_enter_state(BossState.STALK, 1.2)
		"TAIL_SWEEP":
			_sweep_combo_remaining = 0
			_enter_state(BossState.TAIL_SWEEP_PREP, 0.16)
		"LUNGE":
			_lunge_dir_x = float(facing_direction)
			_enter_state(BossState.LUNGE_PREP, 0.16)
		"CRIMSON_FIREBALLS":
			_enter_state(BossState.FIREBALL_CHARGE, 0.16)
		"EARTHBREAKER":
			_enter_state(BossState.EARTHBREAKER_PREP, 0.16)
		"BARRAGE":
			_enter_state(BossState.BARRAGE_CHARGE, 0.16)
		"OPEN":
			_enter_state(BossState.ATTACK_OPENING, 0.90)
