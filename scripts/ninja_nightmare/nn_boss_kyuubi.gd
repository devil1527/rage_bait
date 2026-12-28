class_name NinjaBossKyuubi
extends NinjaEnemyBase

## World 4 Final Boss — KYUUBI, THE NINE-TAILED FOX (Stage 20 Refinement).
## - Quadrupedal fox anchored cleanly at one of 4 validated hazard-free arena positions:
##   1. RIGHT_GROUND (1015, 368)
##   2. LEFT_GROUND  (185, 368)
##   3. ELEVATED_MID (785, 237)
##   4. UPPER_ARENA  (985, 169)
## - Relocates via dark-smoke disappearance/reappearance after EVERY valid face hit (1..9),
##   never landing directly on the player or inside hazards, then faces the player and resumes
##   long-range combat. Never chases or uses melee/tail-sweep attacks.
## - STRICT FACE-ONLY DAMAGE (1..10):
##   - FaceHurtbox hit = 1 damage + smoke relocation (until 10th hit -> WEAKENED_FINISH).
##   - ProtectedBody / ProtectedTails / non-face hit = 0 damage + deflect feedback (no relocation).
##   - Protected states (INTRO, VANISH_SMOKE, APPEAR_SMOKE) cannot take damage and disable hitboxes.
## - At 0 HP after 10th valid face hit: stops all ordinary attacks and relocation immediately,
##   enters WEAKENED_FINISH awaiting the 11th & final Giant Shuriken strike.

signal boss_health_changed(current_hp: int, max_hp: int)
signal boss_phase_changed(new_phase: int)
signal boss_relocated(spot_id: String, new_pos: Vector2)
signal boss_weakened_ready_for_finale
signal boss_earthbreaker_triggered(slam_origin: Vector2, phase: int)
signal boss_flame_vents_requested(phase: int)
signal boss_intro_completed
signal boss_defeated

const PROJ_ATTACK_SCRIPT: Script = preload("res://scripts/ninja_nightmare/nn_kyuubi_attack_proj.gd")
const FOX_ORB_PACKED: PackedScene = preload("res://scenes/ninja_nightmare/nn_fox_crimson_orb.tscn")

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
const BARRAGE_HEIGHT_LANES_P2: Array[float] = [398.0, 322.0, 264.0, 146.0]
const BARRAGE_HEIGHT_LANES_P3: Array[float] = [398.0, 264.0, 322.0, 146.0, 398.0]

const RELOCATION_SPOTS: Array[Dictionary] = [
	{"id": "RIGHT_GROUND", "pos": Vector2(1015.0, 368.0), "facing": -1},
	{"id": "ELEVATED_MID", "pos": Vector2(785.0, 237.0), "facing": -1},
	{"id": "LEFT_GROUND", "pos": Vector2(185.0, 368.0), "facing": 1},
	{"id": "UPPER_ARENA", "pos": Vector2(985.0, 169.0), "facing": -1},
]

enum BossState {
	INTRO = 0,
	IDLE_GUARD = 1,
	FIREBALL_CHARGE = 2,
	FIREBALL_FIRE = 3,
	BARRAGE_CHARGE = 4,
	BARRAGE_FIRE = 5,
	EARTHBREAKER_PREP = 6,
	EARTHBREAKER_SLAM = 7,
	VANISH_SMOKE = 8,
	APPEAR_SMOKE = 9,
	HURT = 10,
	WEAKENED_FINISH = 11,
	DEFEATED = 12,
}

@export var arena_floor_y: float = 416.0
@export var boss_anchor_x: float = 1015.0
@export var boss_standing_center_y: float = 368.0

## Stationary boss protects against unfair passive body overlap (never chases or melees)
var is_passive_contact_safe: bool = true

var current_state: BossState = BossState.INTRO
var current_phase: int = 1
var current_spot_index: int = 0
var last_attack_name: String = "NONE"
var small_shuriken_hits: int = 0
var relocation_count: int = 0
var hazards_container_ref: Node = null

var _state_timer: float = 1.25
var _hurt_invuln_timer: float = 0.0
var _anim_time: float = 0.0
var _defeat_elapsed: float = 0.0
var _defeat_emitted: bool = false

var _anchor_pos: Vector2 = Vector2(1015.0, 368.0)
var _pattern_cycle_idx: int = 0
var _fireballs_remaining: int = 0
var _barrage_orbs_remaining: int = 0
var _barrage_lane_index: int = 0

@onready var visual_root: Node2D = get_node_or_null("VisualRoot")
@onready var body_sprite: Sprite2D = get_node_or_null("VisualRoot/BodySprite")
@onready var tail_rig: Node2D = get_node_or_null("VisualRoot/TailRig")
@onready var smoke_aura_root: Node2D = get_node_or_null("VisualRoot/SmokeAura")
@onready var tail_aura: Polygon2D = get_node_or_null("VisualRoot/TailAura")
@onready var mouth_glow: Polygon2D = get_node_or_null("VisualRoot/MouthGlow")
@onready var earth_warning_strip: Node2D = get_node_or_null("EarthWarningStrip")

@onready var face_hurtbox: Area2D = get_node_or_null("FaceHurtbox")
@onready var face_hurtbox_col: CollisionShape2D = get_node_or_null("FaceHurtbox/CollisionShape2D")
@onready var protected_body: Area2D = get_node_or_null("ProtectedBody")
@onready var protected_body_col: CollisionShape2D = get_node_or_null("ProtectedBody/CollisionShape2D")
@onready var protected_tails: Area2D = get_node_or_null("ProtectedTails")
@onready var protected_tails_col: CollisionShape2D = get_node_or_null("ProtectedTails/CollisionShape2D")

var _tail_nodes: Array[Node2D] = []
var _smoke_wisps: Array[Polygon2D] = []


func _ready() -> void:
	max_health = 10
	facing_direction = -1
	throw_enabled = false
	jump_enabled = false
	use_custom_combat_stats = true
	super._ready()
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
	collision_layer = 0
	collision_mask = 2
	is_dead = false
	visible = true
	modulate = Color.WHITE
	if visual_root:
		visual_root.position = Vector2.ZERO
		visual_root.modulate = Color.WHITE
		visual_root.visible = true
	_reset_boss_internal(1.0)


func _reset_boss_internal(intro_duration: float) -> void:
	current_spot_index = 0
	var start_spot := RELOCATION_SPOTS[0]
	_anchor_pos = start_spot["pos"]
	global_position = _anchor_pos
	velocity = Vector2.ZERO
	facing_direction = int(start_spot["facing"])

	current_health = max_health
	small_shuriken_hits = 0
	relocation_count = 0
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
	_update_facing()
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


func _set_all_hurtboxes_enabled(enabled: bool) -> void:
	var layer_val := 16 if enabled else 0
	for hb in [face_hurtbox, protected_body, protected_tails]:
		if hb:
			hb.collision_layer = layer_val
			hb.set_deferred("monitoring", enabled)
			hb.set_deferred("monitorable", enabled)
	for col in [face_hurtbox_col, protected_body_col, protected_tails_col]:
		if col:
			col.set_deferred("disabled", not enabled)


func _sync_hitboxes_to_pose() -> void:
	var sgn: float = 1.0 if facing_direction >= 0 else -1.0
	# Head offset tracks actual animated fox head Y (zero overlap between FaceHurtbox and Body/Tails)
	var face_x := sgn * 54.0
	var face_y := -18.0
	if current_state == BossState.EARTHBREAKER_PREP:
		face_x = sgn * 48.0
		face_y = -30.0
	elif current_state == BossState.EARTHBREAKER_SLAM:
		face_x = sgn * 58.0
		face_y = -10.0
	elif current_state == BossState.WEAKENED_FINISH:
		face_x = sgn * 58.0
		face_y = -4.0

	if face_hurtbox:
		face_hurtbox.position = Vector2(face_x, face_y)
	if protected_body:
		protected_body.position = Vector2(sgn * -16.0, 2.0)
	if protected_tails:
		protected_tails.position = Vector2(sgn * -116.0, -30.0)


func _update_facing() -> void:
	var sgn: float = 1.0 if facing_direction >= 0 else -1.0
	if visual_root:
		visual_root.scale.x = sgn
	if muzzle_pos:
		muzzle_pos.position = Vector2(sgn * 72.0, -14.0)
	_sync_hitboxes_to_pose()


func _face_player_instant() -> void:
	var player := _get_active_player()
	if not player:
		return
	var dx := player.global_position.x - _anchor_pos.x
	if absf(dx) > 6.0:
		facing_direction = 1 if dx >= 0.0 else -1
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
	_disable_attack_telegraphs()
	is_passive_contact_safe = true

	match next_state:
		BossState.INTRO:
			_set_all_hurtboxes_enabled(false)
			if visual_root:
				visual_root.visible = true
				visual_root.modulate.a = 1.0
			_set_body_texture(TEX_IDLE)
			if alert_icon:
				alert_icon.visible = false
		BossState.IDLE_GUARD:
			_set_all_hurtboxes_enabled(true)
			if visual_root:
				visual_root.visible = true
				visual_root.modulate.a = 1.0
			_set_body_texture(TEX_IDLE)
		BossState.FIREBALL_CHARGE:
			_set_all_hurtboxes_enabled(true)
			_face_player_instant()
			last_attack_name = "CRIMSON_FIREBALL"
			_set_body_texture(TEX_MOUTH_CHARGE)
			if mouth_glow:
				mouth_glow.visible = true
		BossState.FIREBALL_FIRE:
			_set_all_hurtboxes_enabled(true)
			_set_body_texture(TEX_MOUTH_FIRE)
			if mouth_glow:
				mouth_glow.visible = true
			_fire_crimson_fireball()
		BossState.BARRAGE_CHARGE:
			_set_all_hurtboxes_enabled(true)
			_face_player_instant()
			last_attack_name = "CRIMSON_FIREBALL_BARRAGE"
			_set_body_texture(TEX_MOUTH_CHARGE)
			if mouth_glow:
				mouth_glow.visible = true
			if tail_aura:
				tail_aura.visible = true
		BossState.BARRAGE_FIRE:
			_set_all_hurtboxes_enabled(true)
			_set_body_texture(TEX_MOUTH_FIRE)
			if mouth_glow:
				mouth_glow.visible = true
			if tail_aura:
				tail_aura.visible = true
			_fire_next_barrage_orb()
		BossState.EARTHBREAKER_PREP:
			_set_all_hurtboxes_enabled(true)
			_face_player_instant()
			last_attack_name = "EARTHBREAKER"
			_set_body_texture(TEX_PAW_RAISE)
			if earth_warning_strip:
				# Position floor warning cleanly at arena_floor_y regardless of boss perch elevation
				earth_warning_strip.position = Vector2(585.0 - global_position.x, arena_floor_y - 2.0 - global_position.y)
				earth_warning_strip.visible = true
		BossState.EARTHBREAKER_SLAM:
			_set_all_hurtboxes_enabled(true)
			_set_body_texture(TEX_SLAM)
			_execute_earthbreaker_slam()
		BossState.VANISH_SMOKE:
			# Strictly protected & non-damageable during relocation!
			_set_all_hurtboxes_enabled(false)
			_fireballs_remaining = 0
			_barrage_orbs_remaining = 0
			_set_body_texture(TEX_HURT)
			_spawn_smoke_cloud(global_position)
		BossState.APPEAR_SMOKE:
			# Relocated to new hazard-free anchor; fade in safely before resuming vulnerability
			_set_all_hurtboxes_enabled(false)
			_face_player_instant()
			_set_body_texture(TEX_IDLE)
			_spawn_smoke_cloud(global_position)
		BossState.HURT:
			_set_all_hurtboxes_enabled(true)
			_set_body_texture(TEX_HURT)
		BossState.WEAKENED_FINISH:
			# Enable all hurtboxes ONLY for final Giant Shuriken strike; halt all ordinary attacks & relocations!
			_set_all_hurtboxes_enabled(true)
			_fireballs_remaining = 0
			_barrage_orbs_remaining = 0
			_set_body_texture(TEX_WEAKENED)
		BossState.DEFEATED:
			_set_all_hurtboxes_enabled(false)
			_fireballs_remaining = 0
			_barrage_orbs_remaining = 0
			_set_body_texture(TEX_DEFEAT)
			collision_layer = 0
			collision_mask = 0

	_sync_hitboxes_to_pose()


func _set_body_texture(tex: Texture2D) -> void:
	if body_sprite and tex:
		body_sprite.texture = tex


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_update_tail_animations()
	_update_ambient_fx()

	# Stationary between smoke relocations (never walks or chases player)
	global_position = _anchor_pos
	velocity = Vector2.ZERO
	_sync_hitboxes_to_pose()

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
				_enter_state(BossState.IDLE_GUARD, 0.72)
		BossState.IDLE_GUARD:
			_face_player_instant()
			if int(_anim_time * 2.2) % 2 == 0:
				_set_body_texture(TEX_IDLE)
			else:
				_set_body_texture(TEX_IDLE_BREATHE)
			if _state_timer <= 0.0:
				_choose_next_attack()
		BossState.VANISH_SMOKE:
			if visual_root:
				visual_root.modulate.a = clampf(_state_timer / 0.24, 0.0, 1.0)
			if _state_timer <= 0.0:
				_relocate_to_next_safe_spot()
				_enter_state(BossState.APPEAR_SMOKE, 0.24)
		BossState.APPEAR_SMOKE:
			if visual_root:
				visual_root.modulate.a = clampf(1.0 - (_state_timer / 0.24), 0.15, 1.0)
			if _state_timer <= 0.0:
				if visual_root:
					visual_root.modulate.a = 1.0
				_enter_state(BossState.IDLE_GUARD, 0.45)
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
				_enter_post_attack_guard()
		BossState.WEAKENED_FINISH:
			# Stops all attacks & relocations completely until 11th Giant Shuriken hits
			pass


func _enter_post_attack_guard() -> void:
	var wait_dur := 1.00 if current_phase == 1 else (0.72 if current_phase == 2 else 0.52)
	_enter_state(BossState.IDLE_GUARD, wait_dur)


func _select_next_relocation_spot_index() -> int:
	var player := _get_active_player()
	var player_pos := player.global_position if player else Vector2(450.0, 396.0)
	var candidate_indices: Array[int] = []
	for offset in range(1, RELOCATION_SPOTS.size() + 1):
		var idx := (current_spot_index + offset) % RELOCATION_SPOTS.size()
		if idx == current_spot_index:
			continue
		var spot_pos: Vector2 = RELOCATION_SPOTS[idx]["pos"]
		if spot_pos.distance_to(player_pos) < 210.0:
			continue
		if _spot_overlaps_hazard(spot_pos):
			continue
		candidate_indices.append(idx)

	if not candidate_indices.is_empty():
		return candidate_indices[relocation_count % candidate_indices.size()]
	# Guaranteed fallback far from player if all other spots were somehow crowded
	var best_idx := (current_spot_index + 1) % RELOCATION_SPOTS.size()
	var best_dist := -1.0
	for idx2 in range(RELOCATION_SPOTS.size()):
		if idx2 == current_spot_index:
			continue
		var d := (RELOCATION_SPOTS[idx2]["pos"] as Vector2).distance_to(player_pos)
		if d > best_dist:
			best_dist = d
			best_idx = idx2
	return best_idx


func _spot_overlaps_hazard(spot_pos: Vector2) -> bool:
	if not is_instance_valid(hazards_container_ref):
		return false
	for h in hazards_container_ref.get_children():
		if h is Node2D:
			var hp: Vector2 = (h as Node2D).global_position
			if absf(hp.x - spot_pos.x) < 72.0 and absf(hp.y - (spot_pos.y + 48.0)) < 48.0:
				return true
	return false


func _relocate_to_next_safe_spot() -> void:
	var next_idx := _select_next_relocation_spot_index()
	current_spot_index = next_idx
	relocation_count += 1
	var spot := RELOCATION_SPOTS[next_idx]
	_anchor_pos = spot["pos"]
	global_position = _anchor_pos
	_face_player_instant()
	boss_relocated.emit(String(spot["id"]), _anchor_pos)


func _spawn_smoke_cloud(at_pos: Vector2) -> void:
	var host := get_parent() if get_parent() else get_tree().current_scene
	if not host:
		return
	var fx := Node2D.new()
	fx.z_index = 8
	fx.global_position = at_pos
	host.add_child(fx)

	for i in range(6):
		var puff := Polygon2D.new()
		var ang := TAU * float(i) / 6.0
		var r := 28.0 + float(i % 2) * 14.0
		puff.position = Vector2(cos(ang) * r, sin(ang) * r * 0.65)
		puff.color = Color(0.10, 0.04, 0.14, 0.85) if i % 2 == 0 else Color(0.78, 0.10, 0.24, 0.65)
		puff.polygon = PackedVector2Array([
			Vector2(-26, -8), Vector2(-10, -24), Vector2(12, -24), Vector2(26, -8),
			Vector2(26, 8), Vector2(12, 24), Vector2(-10, 24), Vector2(-26, 8),
		])
		fx.add_child(puff)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(1.45, 1.45), 0.32)
	tw.tween_property(fx, "modulate:a", 0.0, 0.32)
	tw.chain().tween_callback(fx.queue_free)


func _spawn_deflect_feedback(hit_part: Node) -> void:
	if AudioManager:
		AudioManager.play_sfx("dry_fire")
	var host := get_parent() if get_parent() else get_tree().current_scene
	if not host:
		return
	var fx_pos := (hit_part as Node2D).global_position if hit_part is Node2D else global_position
	var spark := Polygon2D.new()
	spark.z_index = 9
	spark.global_position = fx_pos
	spark.color = Color(0.68, 0.78, 0.94, 0.85)
	spark.polygon = PackedVector2Array([
		Vector2(-12, -3), Vector2(-3, -12), Vector2(3, -12), Vector2(12, -3),
		Vector2(12, 3), Vector2(3, 12), Vector2(-3, 12), Vector2(-12, 3),
	])
	host.add_child(spark)
	var tw := spark.create_tween()
	tw.set_parallel(true)
	tw.tween_property(spark, "scale", Vector2(1.5, 1.5), 0.18)
	tw.tween_property(spark, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(spark.queue_free)


func _choose_next_attack() -> void:
	_pattern_cycle_idx += 1

	if current_phase == 1:
		_enter_state(BossState.FIREBALL_CHARGE, 1.05)
		return

	if current_phase == 2:
		var slot := _pattern_cycle_idx % 4
		if slot == 0:
			_enter_state(BossState.FIREBALL_CHARGE, 0.92)
		elif slot == 1:
			_enter_state(BossState.EARTHBREAKER_PREP, 0.88)
		elif slot == 2:
			_enter_state(BossState.BARRAGE_CHARGE, 0.96)
		else:
			boss_flame_vents_requested.emit(2)
			_enter_state(BossState.FIREBALL_CHARGE, 0.90)
		return

	var p3 := _pattern_cycle_idx % 4
	boss_flame_vents_requested.emit(3)
	if p3 == 0:
		_enter_state(BossState.BARRAGE_CHARGE, 0.84)
	elif p3 == 1:
		_enter_state(BossState.EARTHBREAKER_PREP, 0.76)
	elif p3 == 2:
		_enter_state(BossState.FIREBALL_CHARGE, 0.80)
	else:
		_enter_state(BossState.BARRAGE_CHARGE, 0.82)


func _compute_fireball_direction() -> Vector2:
	var muzzle := muzzle_pos.global_position if muzzle_pos else (_anchor_pos + Vector2(float(facing_direction) * 72.0, -14.0))
	var player := _get_active_player()
	if not player:
		return Vector2(float(facing_direction), 0.0)
	var delta := (player.global_position + Vector2(0.0, -4.0)) - muzzle
	if delta.length_squared() < 4.0:
		return Vector2(float(facing_direction), 0.0)
	var dir := delta.normalized()
	if facing_direction < 0 and dir.x > -0.45:
		dir.x = -0.45
		dir = dir.normalized()
	elif facing_direction > 0 and dir.x < 0.45:
		dir.x = 0.45
		dir = dir.normalized()
	return dir


func _fire_crimson_fireball() -> void:
	var host := get_parent() if get_parent() else get_tree().current_scene
	if not host:
		return
	var muzzle := muzzle_pos.global_position if muzzle_pos else (_anchor_pos + Vector2(float(facing_direction) * 72.0, -14.0))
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
	if not host or not FOX_ORB_PACKED:
		return
	var lanes: Array[float] = BARRAGE_HEIGHT_LANES_P2 if current_phase <= 2 else BARRAGE_HEIGHT_LANES_P3
	var lane_y := lanes[clampi(_barrage_lane_index, 0, lanes.size() - 1)]
	var sgn := float(facing_direction)
	var spawn_x := _anchor_pos.x + sgn * 76.0
	var spd := 275.0 if current_phase <= 2 else 308.0
	var orb := FOX_ORB_PACKED.instantiate()
	orb.global_position = Vector2(spawn_x, lane_y)
	host.add_child(orb)
	if orb.has_method("set_fireball_variant"):
		orb.set_fireball_variant(_barrage_lane_index % 3)
	if orb.has_method("set_initial_velocity"):
		orb.set_initial_velocity(Vector2(sgn, 0.0), spd)
	if AudioManager:
		AudioManager.play_sfx("shuriken_throw")


func _execute_earthbreaker_slam() -> void:
	var host := get_parent() if get_parent() else get_tree().current_scene
	if host:
		var spd := 315.0 if current_phase <= 2 else 365.0
		var dirs: Array[float] = []
		if _anchor_pos.x >= 940.0:
			dirs = [-1.0]
		elif _anchor_pos.x <= 240.0:
			dirs = [1.0]
		else:
			dirs = [-1.0, 1.0]
		for d_x in dirs:
			var wave := PROJ_ATTACK_SCRIPT.new() as Area2D
			wave.global_position = Vector2(_anchor_pos.x + d_x * 64.0, arena_floor_y)
			host.add_child(wave)
			wave.call("configure", 1, Vector2(d_x, 0.0), spd, -40.0, 1280.0)
	boss_earthbreaker_triggered.emit(Vector2(_anchor_pos.x, arena_floor_y), current_phase)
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
	if current_state in [BossState.INTRO, BossState.VANISH_SMOKE, BossState.APPEAR_SMOKE]:
		return false
	if _hurt_invuln_timer > 0.0:
		return false
	return true


func is_face_hit_part(hit_part: Node) -> bool:
	return hit_part != null and (hit_part == face_hurtbox or hit_part.is_in_group("kyuubi_face_hurtbox"))


func try_receive_shuriken_hit(_damage: int = 1, hit_part: Node = null) -> int:
	# Strictly accepts FACE hits ONLY; body, leg, tail, and relocation-protected hits deal 0 damage and do NOT relocate!
	if is_dead or current_state == BossState.DEFEATED:
		return -1
	if not is_vulnerable_now():
		return 0
	if not is_face_hit_part(hit_part):
		_spawn_deflect_feedback(hit_part)
		return 0

	current_health = maxi(0, current_health - 1)
	small_shuriken_hits += 1
	_hurt_invuln_timer = 0.14
	boss_health_changed.emit(current_health, max_health)

	if AudioManager:
		AudioManager.play_sfx("hit")

	if current_health <= 0:
		# 10th valid face hit -> Stop attacks & stop relocation -> WEAKENED_FINISH awaiting Giant Shuriken!
		_enter_state(BossState.WEAKENED_FINISH, 999.0)
		boss_weakened_ready_for_finale.emit()
		return 1

	var new_phase := _compute_phase_for_hp(current_health)
	if new_phase > current_phase:
		current_phase = new_phase
		boss_phase_changed.emit(current_phase)

	# Smoke relocation after every valid face hit (1..9)!
	_enter_state(BossState.VANISH_SMOKE, 0.24)
	return 1


func try_receive_giant_shuriken_hit() -> int:
	# Strictly accepts the 11th & final Giant Shuriken ONLY after 10 valid face hits weakened Kyuubi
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
	# Explicitly requires face hit; body/untargeted calls deal 0
	try_receive_shuriken_hit(1, null)


func get_boss_state() -> int:
	return current_state


func get_phase() -> int:
	return current_phase


func get_tail_count() -> int:
	return _tail_nodes.size()


func get_relocation_spot_count() -> int:
	return RELOCATION_SPOTS.size()


func get_current_spot_id() -> String:
	return String(RELOCATION_SPOTS[clampi(current_spot_index, 0, RELOCATION_SPOTS.size() - 1)]["id"])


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
