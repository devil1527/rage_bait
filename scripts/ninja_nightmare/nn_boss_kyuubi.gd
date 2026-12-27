class_name NinjaBossKyuubi
extends NinjaEnemyBase

## World 4 Final Boss — KYUUBI, THE NINE-TAILED FOX (Stage 20 Complete Redesign).
## Gigantic living supernatural almost-black quadrupedal nine-tailed fox anchored
## strictly on the RIGHT side of the sanctuary facing LEFT toward the challenger.
## - Never chases, never walks/jumps/lunges into the player, and has ZERO tail-sweep attacks.
## - Uses strictly the approved long-range / environmental boss attack set:
##   1. CRIMSON FIREBALL (fixed-direction mouth charge & fast orb)
##   2. CRIMSON FIREBALL BARRAGE (staggered smaller orbs across dodgeable height lanes)
##   3. EARTHBREAKER (front-paw raise + visible floor warning fissure -> floor shockwave)
##   4. ENVIRONMENTAL FLAME VENTS (coordinated staggered vent alerts in Phase 2/3)
## - Strictly 10 HP across 3 Phases: P1 (10-8), P2 (7-4), P3 (3-1).
## - At 0 HP after 10th valid small-Shuriken hit: stops ALL ordinary attacks and awaits
##   the 11th & final Giant Shuriken strike in WEAKENED_FINISH before four-legged collapse.

signal boss_health_changed(current_hp: int, max_hp: int)
signal boss_phase_changed(new_phase: int)
signal boss_weakened_ready_for_finale
signal boss_earthbreaker_triggered(slam_origin: Vector2, phase: int)
signal boss_flame_vents_requested(phase: int)
signal boss_intro_completed
signal boss_defeated

const PROJ_ATTACK_SCRIPT: Script = preload("res://scripts/ninja_nightmare/nn_kyuubi_attack_proj.gd")
const FOX_ORB_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_fox_crimson_orb.tscn")

const TEX_IDLE: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_idle.png")
const TEX_IDLE_BREATHE: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_idle_breathe.png")
const TEX_MOUTH_CHARGE: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_mouth_charge.png")
const TEX_MOUTH_FIRE: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_mouth_fire.png")
const TEX_PAW_RAISE: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_paw_raise.png")
const TEX_SLAM: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_slam.png")
const TEX_HURT: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_hurt.png")
const TEX_WEAKENED: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_weakened.png")
const TEX_DEFEAT: Texture2D = preload("res://assets/sprites/nn_boss_kyuubi_defeat.png")

const TAIL_BASE_ANGLES_DEG: Array[float] = [-6.0, 7.0, 20.0, 33.0, 46.0, 59.0, 72.0, 85.0, 98.0]
const TAIL_SCALES: Array[float] = [0.84, 0.92, 1.00, 1.08, 1.14, 1.08, 1.00, 0.92, 0.84]

const ALLOWED_ATTACKS: Array[String] = ["CRIMSON_FIREBALL", "CRIMSON_FIREBALL_BARRAGE", "EARTHBREAKER", "ENVIRONMENTAL_FLAME_VENTS"]
const BARRAGE_HEIGHT_LANES_P2: Array[float] = [390.0, 356.0, 266.0, 200.0]
const BARRAGE_HEIGHT_LANES_P3: Array[float] = [390.0, 266.0, 356.0, 200.0, 390.0]

enum BossState {
	INTRO = 0,
	IDLE_GUARD = 1,
	FIREBALL_CHARGE = 2,
	FIREBALL_FIRE = 3,
	BARRAGE_CHARGE = 4,
	BARRAGE_FIRE = 5,
	EARTHBREAKER_PREP = 6,
	EARTHBREAKER_SLAM = 7,
	HURT = 8,
	WEAKENED_FINISH = 9,
	DEFEATED = 10,
}

@export var arena_floor_y: float = 416.0
@export var boss_anchor_x: float = 1005.0
@export var boss_standing_center_y: float = 368.0

## Stationary boss stays safe against passive body bump (player never needs melee collision)
var is_passive_contact_safe: bool = true

var current_state: BossState = BossState.INTRO
var current_phase: int = 1
var last_attack_name: String = "NONE"
var small_shuriken_hits: int = 0

var _state_timer: float = 1.25
var _hurt_invuln_timer: float = 0.0
var _anim_time: float = 0.0
var _defeat_elapsed: float = 0.0
var _defeat_emitted: bool = false

var _anchor_pos: Vector2 = Vector2(1055.0, 368.0)
var _pattern_cycle_idx: int = 0
var _fireballs_remaining: int = 0
var _barrage_orbs_remaining: int = 0
var _barrage_lane_index: int = 0
var _resume_state_after_hurt: BossState = BossState.IDLE_GUARD
var _resume_timer_after_hurt: float = 0.55

@onready var visual_root: Node2D = get_node_or_null("VisualRoot")
@onready var body_sprite: Sprite2D = get_node_or_null("VisualRoot/BodySprite")
@onready var tail_rig: Node2D = get_node_or_null("VisualRoot/TailRig")
@onready var smoke_aura_root: Node2D = get_node_or_null("VisualRoot/SmokeAura")
@onready var tail_aura: Polygon2D = get_node_or_null("VisualRoot/TailAura")
@onready var mouth_glow: Polygon2D = get_node_or_null("VisualRoot/MouthGlow")
@onready var earth_warning_strip: Node2D = get_node_or_null("VisualRoot/EarthWarningStrip")

var _tail_nodes: Array[Node2D] = []
var _smoke_wisps: Array[Polygon2D] = []


func _ready() -> void:
	max_health = 10
	facing_direction = -1
	throw_enabled = false
	jump_enabled = false
	use_custom_combat_stats = true
	super._ready()
	_anchor_pos = global_position if global_position != Vector2.ZERO else Vector2(boss_anchor_x, boss_standing_center_y)
	boss_anchor_x = _anchor_pos.x
	boss_standing_center_y = _anchor_pos.y
	_cache_visual_parts()
	_update_facing()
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
	global_position = _anchor_pos
	velocity = Vector2.ZERO
	facing_direction = -1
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
		visual_root.position = Vector2.ZERO
		visual_root.modulate = Color.WHITE
	_update_facing()
	_reset_boss_internal(1.0)


func _reset_boss_internal(intro_duration: float) -> void:
	current_health = max_health
	small_shuriken_hits = 0
	current_phase = 1
	last_attack_name = "NONE"
	is_passive_contact_safe = true
	_hurt_invuln_timer = 0.0
	_anim_time = 0.0
	_defeat_elapsed = 0.0
	_defeat_emitted = false
	_pattern_cycle_idx = 0
	_fireballs_remaining = 0
	_barrage_orbs_remaining = 0
	_barrage_lane_index = 0
	_disable_attack_telegraphs()
	_enter_state(BossState.INTRO, intro_duration)
	boss_health_changed.emit(current_health, max_health)
	boss_phase_changed.emit(current_phase)


func _disable_attack_telegraphs() -> void:
	if mouth_glow:
		mouth_glow.visible = false
	if tail_aura:
		tail_aura.visible = false
	if earth_warning_strip:
		earth_warning_strip.visible = false


func _update_facing() -> void:
	# Strictly faces LEFT (-1) from the right sanctum toward challenger arena
	facing_direction = -1
	if visual_root:
		visual_root.scale.x = -1.0
	if muzzle_pos:
		muzzle_pos.position = Vector2(-72.0, -14.0)


func _compute_phase_for_hp(hp: int) -> int:
	if hp <= 3:
		return 3
	if hp <= 7:
		return 2
	return 1


func _enter_state(next_state: BossState, duration: float) -> void:
	current_state = next_state
	_state_timer = duration
	_disable_attack_telegraphs()
	is_passive_contact_safe = true

	match next_state:
		BossState.INTRO:
			velocity = Vector2.ZERO
			_set_body_texture(TEX_IDLE)
			if alert_icon:
				alert_icon.visible = false
		BossState.IDLE_GUARD:
			velocity = Vector2.ZERO
			_set_body_texture(TEX_IDLE)
			if alert_icon:
				alert_icon.visible = false
		BossState.FIREBALL_CHARGE:
			last_attack_name = "CRIMSON_FIREBALL"
			_set_body_texture(TEX_MOUTH_CHARGE)
			if mouth_glow:
				mouth_glow.visible = true
		BossState.FIREBALL_FIRE:
			_set_body_texture(TEX_MOUTH_FIRE)
			if mouth_glow:
				mouth_glow.visible = true
			_fire_crimson_fireball()
		BossState.BARRAGE_CHARGE:
			last_attack_name = "CRIMSON_FIREBALL_BARRAGE"
			_set_body_texture(TEX_MOUTH_CHARGE)
			if mouth_glow:
				mouth_glow.visible = true
			if tail_aura:
				tail_aura.visible = true
		BossState.BARRAGE_FIRE:
			_set_body_texture(TEX_MOUTH_FIRE)
			if mouth_glow:
				mouth_glow.visible = true
			if tail_aura:
				tail_aura.visible = true
			_fire_next_barrage_orb()
		BossState.EARTHBREAKER_PREP:
			last_attack_name = "EARTHBREAKER"
			_set_body_texture(TEX_PAW_RAISE)
			if earth_warning_strip:
				earth_warning_strip.visible = true
		BossState.EARTHBREAKER_SLAM:
			_set_body_texture(TEX_SLAM)
			_execute_earthbreaker_slam()
		BossState.HURT:
			_set_body_texture(TEX_HURT)
		BossState.WEAKENED_FINISH:
			velocity = Vector2.ZERO
			_fireballs_remaining = 0
			_barrage_orbs_remaining = 0
			_set_body_texture(TEX_WEAKENED)
		BossState.DEFEATED:
			velocity = Vector2.ZERO
			_fireballs_remaining = 0
			_barrage_orbs_remaining = 0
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
	_update_tail_animations()
	_update_ambient_fx()

	# Keep Kyuubi anchored firmly on the right stone dais at all times (never chases)
	global_position = _anchor_pos
	velocity = Vector2.ZERO
	_update_facing()

	if is_dead or current_state == BossState.DEFEATED:
		_process_defeat_dissolve(delta)
		return

	if _hurt_invuln_timer > 0.0:
		_hurt_invuln_timer = maxf(0.0, _hurt_invuln_timer - delta)

	_state_timer -= delta

	match current_state:
		BossState.INTRO:
			if _state_timer <= 0.0:
				boss_intro_completed.emit()
				_enter_state(BossState.IDLE_GUARD, 0.75)
		BossState.IDLE_GUARD:
			# Subtle living breathing frame swap while waiting
			if int(_anim_time * 2.2) % 2 == 0:
				_set_body_texture(TEX_IDLE)
			else:
				_set_body_texture(TEX_IDLE_BREATHE)
			if _state_timer <= 0.0:
				_choose_next_attack()
		BossState.FIREBALL_CHARGE:
			if mouth_glow:
				var p := 1.0 + 0.25 * absf(sin(_anim_time * 18.0))
				mouth_glow.scale = Vector2(p, p)
			if _state_timer <= 0.0:
				_fireballs_remaining = 0 if current_phase == 1 else (1 if current_phase == 2 else 2)
				_enter_state(BossState.FIREBALL_FIRE, 0.34 if current_phase == 2 else 0.28)
		BossState.FIREBALL_FIRE:
			if _state_timer <= 0.0:
				if _fireballs_remaining > 0:
					_fireballs_remaining -= 1
					_enter_state(BossState.FIREBALL_FIRE, 0.34 if current_phase == 2 else 0.28)
				else:
					_enter_post_attack_guard()
		BossState.BARRAGE_CHARGE:
			if mouth_glow:
				var p2 := 1.0 + 0.22 * absf(sin(_anim_time * 20.0))
				mouth_glow.scale = Vector2(p2, p2)
			if _state_timer <= 0.0:
				_barrage_lane_index = 0
				_barrage_orbs_remaining = (BARRAGE_HEIGHT_LANES_P2.size() - 1) if current_phase <= 2 else (BARRAGE_HEIGHT_LANES_P3.size() - 1)
				_enter_state(BossState.BARRAGE_FIRE, 0.26 if current_phase <= 2 else 0.22)
		BossState.BARRAGE_FIRE:
			if _state_timer <= 0.0:
				if _barrage_orbs_remaining > 0:
					_barrage_orbs_remaining -= 1
					_barrage_lane_index += 1
					_enter_state(BossState.BARRAGE_FIRE, 0.26 if current_phase <= 2 else 0.22)
				else:
					_enter_post_attack_guard()
		BossState.EARTHBREAKER_PREP:
			if earth_warning_strip:
				earth_warning_strip.modulate.a = 0.45 + 0.55 * absf(sin(_anim_time * 22.0))
			if _state_timer <= 0.0:
				_enter_state(BossState.EARTHBREAKER_SLAM, 0.34)
		BossState.EARTHBREAKER_SLAM:
			if _state_timer <= 0.0:
				_enter_post_attack_guard()
		BossState.HURT:
			if _state_timer <= 0.0:
				if _resume_state_after_hurt != BossState.IDLE_GUARD and _resume_state_after_hurt != BossState.HURT:
					_enter_state(_resume_state_after_hurt, maxf(0.28, _resume_timer_after_hurt))
				else:
					_enter_post_attack_guard()
		BossState.WEAKENED_FINISH:
			# Paused trembling at 0 HP awaiting 11th Giant Shuriken finishing strike
			pass


func _enter_post_attack_guard() -> void:
	var wait_dur := 1.05 if current_phase == 1 else (0.76 if current_phase == 2 else 0.56)
	_enter_state(BossState.IDLE_GUARD, wait_dur)


func _choose_next_attack() -> void:
	_pattern_cycle_idx += 1

	if current_phase == 1:
		# Phase 1 Awakening (10-8 HP): Introduces clear Crimson Fireballs at moderate pace
		_enter_state(BossState.FIREBALL_CHARGE, 1.15)
		return

	if current_phase == 2:
		# Phase 2 Unleashed (7-4 HP): Crimson Fireball + Earthbreaker + Controlled Barrage + Flame Vents
		var slot := _pattern_cycle_idx % 4
		if slot == 0:
			_enter_state(BossState.FIREBALL_CHARGE, 0.96)
		elif slot == 1:
			_enter_state(BossState.EARTHBREAKER_PREP, 0.92)
		elif slot == 2:
			_enter_state(BossState.BARRAGE_CHARGE, 1.00)
		else:
			boss_flame_vents_requested.emit(2)
			_enter_state(BossState.FIREBALL_CHARGE, 0.94)
		return

	# Phase 3 Nine-Tailed Fury (3-1 HP): Brisk demanding combinations with fair reaction windows
	var p3 := _pattern_cycle_idx % 4
	boss_flame_vents_requested.emit(3)
	if p3 == 0:
		_enter_state(BossState.BARRAGE_CHARGE, 0.88)
	elif p3 == 1:
		_enter_state(BossState.EARTHBREAKER_PREP, 0.78)
	elif p3 == 2:
		_enter_state(BossState.FIREBALL_CHARGE, 0.82)
	else:
		_enter_state(BossState.BARRAGE_CHARGE, 0.86)


func _compute_fireball_direction() -> Vector2:
	var muzzle := muzzle_pos.global_position if muzzle_pos else (_anchor_pos + Vector2(-72.0, -14.0))
	var player := _get_active_player()
	if not player:
		return Vector2.LEFT
	var target := player.global_position + Vector2(0.0, -4.0)
	var delta := target - muzzle
	if delta.length_squared() < 4.0:
		return Vector2.LEFT
	var dir := delta.normalized()
	# Ensure every Crimson Fireball cleanly flies leftward across the arena (never shoots down at floor under boss)
	if dir.x > -0.45:
		dir.x = -0.45
		dir = dir.normalized()
	return dir


func _fire_crimson_fireball() -> void:
	var host := get_parent() if get_parent() else get_tree().current_scene
	if not host:
		return
	var muzzle := muzzle_pos.global_position if muzzle_pos else (_anchor_pos + Vector2(-72.0, -14.0))
	var aim_dir := _compute_fireball_direction()
	var spd := 315.0 if current_phase == 1 else (355.0 if current_phase == 2 else 390.0)
	var orb := PROJ_ATTACK_SCRIPT.new() as Area2D
	orb.global_position = muzzle
	host.add_child(orb)
	orb.call("configure", 0, aim_dir, spd, -40.0, 1280.0)
	if AudioManager:
		AudioManager.play_sfx("shuriken_throw")


func _fire_next_barrage_orb() -> void:
	var host := get_parent() if get_parent() else get_tree().current_scene
	if not host or not FOX_ORB_SCENE:
		return
	var lanes: Array[float] = BARRAGE_HEIGHT_LANES_P2 if current_phase <= 2 else BARRAGE_HEIGHT_LANES_P3
	var lane_y := lanes[clampi(_barrage_lane_index, 0, lanes.size() - 1)]
	var spawn_x := _anchor_pos.x - 76.0
	var spd := 275.0 if current_phase <= 2 else 308.0
	var orb := FOX_ORB_SCENE.instantiate()
	orb.global_position = Vector2(spawn_x, lane_y)
	host.add_child(orb)
	if orb.has_method("set_fireball_variant"):
		orb.set_fireball_variant(_barrage_lane_index % 3)
	if orb.has_method("set_initial_velocity"):
		orb.set_initial_velocity(Vector2.LEFT, spd)
	if AudioManager:
		AudioManager.play_sfx("shuriken_throw")


func _execute_earthbreaker_slam() -> void:
	var host := get_parent() if get_parent() else get_tree().current_scene
	if host:
		var spd := 315.0 if current_phase <= 2 else 365.0
		var wave := PROJ_ATTACK_SCRIPT.new() as Area2D
		wave.global_position = Vector2(_anchor_pos.x - 72.0, arena_floor_y)
		host.add_child(wave)
		wave.call("configure", 1, Vector2.LEFT, spd, -40.0, 1280.0)
	boss_earthbreaker_triggered.emit(Vector2(_anchor_pos.x - 72.0, arena_floor_y), current_phase)
	if AudioManager:
		AudioManager.play_sfx("warning")


func _update_tail_animations() -> void:
	if _tail_nodes.is_empty():
		return
	var freq := 2.4
	var amp := 8.5
	var tint := Color(1.0, 1.0, 1.0, 1.0)
	if current_phase == 2:
		freq = 4.0
		amp = 11.5
		tint = Color(1.0, 0.90, 0.92, 1.0)
	elif current_phase >= 3:
		freq = 5.8
		amp = 14.5
		tint = Color(1.0, 0.74, 0.78, 1.0)

	var is_barrage := (current_state == BossState.BARRAGE_CHARGE or current_state == BossState.BARRAGE_FIRE)
	var is_earth := (current_state == BossState.EARTHBREAKER_PREP)
	var is_weakened := (current_state == BossState.WEAKENED_FINISH)
	var is_defeat := (current_state == BossState.DEFEATED)

	for i in range(_tail_nodes.size()):
		var t_node := _tail_nodes[i]
		if not is_instance_valid(t_node):
			continue
		var base_deg := TAIL_BASE_ANGLES_DEG[i] if i < TAIL_BASE_ANGLES_DEG.size() else 25.0
		var base_scl := TAIL_SCALES[i] if i < TAIL_SCALES.size() else 1.0
		var wave := sin(_anim_time * freq + float(i) * 0.72) * amp
		if is_defeat:
			t_node.rotation_degrees = lerpf(t_node.rotation_degrees, -10.0 - float(i) * 1.4, 0.14)
		elif is_weakened:
			t_node.rotation_degrees = lerpf(t_node.rotation_degrees, -2.0 + float(i) * 3.5 + sin(_anim_time * 9.0 + float(i)) * 3.0, 0.15)
		elif is_earth:
			t_node.rotation_degrees = lerpf(t_node.rotation_degrees, 34.0 + float(i) * 7.5, 0.18)
		elif is_barrage:
			t_node.rotation_degrees = base_deg * 1.12 + sin(_anim_time * 12.0 + float(i)) * 7.0
		else:
			t_node.rotation_degrees = base_deg + wave
		t_node.scale = Vector2(base_scl, base_scl)
		t_node.modulate = tint


func _update_ambient_fx() -> void:
	if body_sprite and current_state != BossState.DEFEATED and current_state != BossState.IDLE_GUARD:
		var breathe := 1.0 + 0.018 * sin(_anim_time * 3.2)
		body_sprite.scale = Vector2(1.0, breathe)
		if current_state == BossState.WEAKENED_FINISH:
			body_sprite.position.x = sin(_anim_time * 32.0) * 2.0
		else:
			body_sprite.position.x = 0.0

	if smoke_aura_root:
		var aura_scale := 1.0 if current_phase == 1 else (1.14 if current_phase == 2 else 1.28)
		smoke_aura_root.scale = Vector2(aura_scale, aura_scale)
		for i in range(_smoke_wisps.size()):
			var wisp := _smoke_wisps[i]
			if current_state == BossState.WEAKENED_FINISH:
				wisp.color.a = 0.16 + 0.12 * sin(_anim_time * 22.0 + float(i))
			elif current_state == BossState.DEFEATED:
				wisp.color.a = maxf(0.0, wisp.color.a - 0.035)
			else:
				var base_a := 0.34 if current_phase == 1 else (0.46 if current_phase == 2 else 0.58)
				wisp.color.a = base_a + 0.12 * sin(_anim_time * 4.8 + float(i) * 1.6)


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
	# Strictly accepts valid small Shurikens only (1 HP per hit, max 10 hits)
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
	_resume_state_after_hurt = current_state if current_state != BossState.HURT else BossState.IDLE_GUARD
	_resume_timer_after_hurt = maxf(0.28, _state_timer)
	_enter_state(BossState.HURT, 0.13)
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
	_disable_attack_telegraphs()
	if current_state == BossState.WEAKENED_FINISH:
		return
	_fireballs_remaining = 0
	_barrage_orbs_remaining = 0
	_enter_state(BossState.IDLE_GUARD, 0.90)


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


func has_tail_sweep_attack() -> bool:
	return "NINE_TAIL_SWEEP" in ALLOWED_ATTACKS or get_node_or_null("TailSweepHazard") != null


func is_weakened_for_giant_shuriken() -> bool:
	return current_state == BossState.WEAKENED_FINISH and not is_dead


func force_pattern_for_test(pattern_name: String) -> void:
	if is_dead:
		return
	_hurt_invuln_timer = 0.0
	match pattern_name:
		"IDLE", "OPEN":
			_enter_state(BossState.IDLE_GUARD, 0.95)
		"CRIMSON_FIREBALL", "CRIMSON_FIREBALLS":
			_enter_state(BossState.FIREBALL_CHARGE, 0.16)
		"BARRAGE", "CRIMSON_FIREBALL_BARRAGE":
			_enter_state(BossState.BARRAGE_CHARGE, 0.16)
		"EARTHBREAKER":
			_enter_state(BossState.EARTHBREAKER_PREP, 0.22)
