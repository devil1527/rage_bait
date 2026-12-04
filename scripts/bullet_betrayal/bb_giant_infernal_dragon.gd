class_name BulletBetrayalGiantInfernalDragon
extends Node2D

## Persistent Hunting Final Boss for Bullet Betrayal Stage 20 ("THE LAST INFERNO").
## Tracks player position and platform altitude throughout the fight, visually
## produces hatchling Mega-Drakes, and escalates across 10 unique fireball phases
## every time a mini-dragon is defeated.

signal boss_defeated
signal shield_broken
signal phase_changed(phase_num: int, phase_name: String)
signal normal_bullet_deflected
signal attack_telegraph_started(attack_name: String)
signal firewave_launched(fireball: Node)
signal hatchling_produced(target_pos: Vector2)

enum BossState {
	HUNTING = 0,
	DEFEATED = 1,
}

const MEGA_FIREBALL_SCENE: PackedScene = preload("res://scenes/bullet_betrayal/bb_mega_fireball.tscn")

const PHASE_NAMES: Dictionary = {
	1: "INFERNO SHOT",
	2: "TWIN ZIGZAG",
	3: "SPIRAL INFERNO",
	4: "TRIPLE BURST",
	5: "HUNTER FLAMES",
	6: "REBOUND HELL",
	7: "METEOR RAIN",
	8: "CROSSFIRE",
	9: "DRAGON'S VORTEX",
	10: "LAST INFERNO",
}

@export var arena_min_x: float = 165.0
@export var arena_max_x: float = 1195.0
@export var arena_min_y: float = 148.0
@export var arena_max_y: float = 316.0
@export var base_hunt_speed: float = 195.0
@export var windup_duration: float = 0.48
@export var attack_cooldown_duration: float = 2.05

var state: int = BossState.HUNTING
var current_phase: int = 1
var current_phase_name: String = "INFERNO SHOT"
var facing_direction: int = -1
var max_health: int = 1
var current_health: int = 1
var is_shield_broken: bool = false
var is_defeated: bool = false
var projectiles_parent: Node = null

var _flight_time: float = 0.0
var _flap_timer: float = 0.0
var _wing_down: bool = false
var _attack_subphase: int = 0 # 0 = hunting cooldown, 1 = attack telegraph windup
var _state_timer: float = 1.25
var _attack_index: int = 0
var _hunt_side: int = 1 # +1 means boss hovers to right of player, -1 means left
var _swoop_reposition_timer: float = 0.0
var _roar_pose_timer: float = 0.0
var _home_spawn_pos: Vector2 = Vector2(1060.0, 215.0)
var _velocity: Vector2 = Vector2.ZERO

# Delta-driven internal schedulers (cleanly cancellable on revive/defeat)
var _pending_events: Array[Dictionary] = []
var _hatchling_arcs: Array[Dictionary] = []
var _telegraph_nodes: Array[Node2D] = []

var _tex_idle: Texture2D = preload("res://assets/sprites/bb_infernal_boss_idle.png")
var _tex_fly: Texture2D = preload("res://assets/sprites/bb_infernal_boss_fly.png")
var _tex_charge: Texture2D = preload("res://assets/sprites/bb_infernal_boss_charge.png")
var _tex_roar: Texture2D = preload("res://assets/sprites/bb_infernal_boss_roar.png")
var _tex_defeat: Texture2D = preload("res://assets/sprites/bb_infernal_boss_defeat.png")

@onready var sprite: Sprite2D = $Sprite2D
@onready var phase_aura_glow: ColorRect = get_node_or_null("PhaseAuraGlow")
@onready var shield_barrier_visual: ColorRect = get_node_or_null("ShieldBarrierVisual")
@onready var shield_core_halo: ColorRect = get_node_or_null("ShieldCoreHalo")
@onready var hurtbox: Area2D = $GiantDragonHurtbox
@onready var hurtbox_col: CollisionShape2D = $GiantDragonHurtbox/CollisionShape2D
@onready var armor_shield: Area2D = $BossArmorShield
@onready var armor_shield_col: CollisionShape2D = $BossArmorShield/CollisionShape2D
@onready var contact_hazard: Area2D = $GiantDragonContactHazard
@onready var contact_col: CollisionShape2D = $GiantDragonContactHazard/CollisionShape2D
@onready var mouth_anchor: Marker2D = $MouthAnchor
@onready var hatchling_origin: Marker2D = get_node_or_null("HatchlingOrigin")
@onready var throat_glow: ColorRect = $ThroatGlow
@onready var defeat_particles: CPUParticles2D = $DefeatParticles

func _ready() -> void:
	_home_spawn_pos = global_position
	add_to_group("giant_infernal_dragon")

	state = BossState.HUNTING
	is_shield_broken = false
	is_defeated = false
	current_phase = 1
	current_phase_name = PHASE_NAMES[1]
	_state_timer = 1.25

	if hurtbox:
		hurtbox.monitoring = false
		hurtbox.monitorable = false
	if hurtbox_col:
		hurtbox_col.disabled = true
	if armor_shield:
		armor_shield.monitoring = true
		armor_shield.monitorable = true
		if not armor_shield.area_entered.is_connected(_on_armor_shield_area_entered):
			armor_shield.area_entered.connect(_on_armor_shield_area_entered)
	if contact_hazard:
		if not contact_hazard.body_entered.is_connected(_on_contact_body_entered):
			contact_hazard.body_entered.connect(_on_contact_body_entered)

	if shield_barrier_visual:
		shield_barrier_visual.visible = true
	if shield_core_halo:
		shield_core_halo.visible = false
	if throat_glow:
		throat_glow.visible = false
	if defeat_particles:
		defeat_particles.emitting = false

	_apply_facing(-1)
	_apply_phase_tuning(1)

func _physics_process(delta: float) -> void:
	_flight_time += delta
	_process_hatchling_arcs(delta)
	_process_pending_events(delta)

	if is_defeated or state == BossState.DEFEATED:
		return

	_update_visual_pulses(delta)
	_update_hunting_movement(delta)
	_update_attack_cycle(delta)

func _update_visual_pulses(delta: float) -> void:
	if _roar_pose_timer > 0.0:
		_roar_pose_timer = maxf(0.0, _roar_pose_timer - delta)
		if _roar_pose_timer <= 0.0 and _attack_subphase == 0 and sprite:
			sprite.texture = _tex_fly if _wing_down else _tex_idle

	if _attack_subphase == 0 and _roar_pose_timer <= 0.0:
		_flap_timer += delta
		var flap_period := maxf(0.16, 0.28 - float(current_phase - 1) * 0.011)
		if _flap_timer >= flap_period:
			_flap_timer = 0.0
			_wing_down = not _wing_down
			if sprite:
				sprite.texture = _tex_fly if _wing_down else _tex_idle

	if shield_barrier_visual and shield_barrier_visual.visible:
		var pulse := 0.5 + 0.5 * sin(_flight_time * 5.2)
		shield_barrier_visual.color = Color(1.0, 0.48 + 0.22 * pulse, 0.12, 0.24 + 0.16 * pulse)

	if shield_core_halo and shield_core_halo.visible:
		var cpulse := 0.5 + 0.5 * sin(_flight_time * 10.0)
		shield_core_halo.color = Color(0.24, 0.92 + 0.08 * cpulse, 1.0, 0.20 + 0.22 * cpulse)

	if phase_aura_glow:
		var ratio := float(current_phase - 1) / 9.0
		var apulse := 0.5 + 0.5 * sin(_flight_time * (4.0 + ratio * 5.0))
		phase_aura_glow.color = Color(1.0, lerpf(0.46, 0.14, ratio), lerpf(0.10, 0.28, ratio), 0.06 + 0.08 * ratio * apulse)

func _update_hunting_movement(delta: float) -> void:
	var active_player := _get_active_player()
	if not active_player or not ("is_alive" in active_player and bool(active_player.is_alive)):
		return

	var p_pos := active_player.global_position
	# Switch hunt flank cleanly when cornered or when player closes inside standoff envelope
	_swoop_reposition_timer = maxf(0.0, _swoop_reposition_timer - delta)
	var dist_x := absf(global_position.x - p_pos.x)
	if dist_x < 175.0 and _swoop_reposition_timer <= 0.0:
		_hunt_side = -1 if p_pos.x > 680.0 else 1
		_swoop_reposition_timer = 1.15
	elif global_position.x >= arena_max_x - 24.0 and p_pos.x > 840.0 and _swoop_reposition_timer <= 0.0:
		_hunt_side = -1
		_swoop_reposition_timer = 1.15
	elif global_position.x <= arena_min_x + 24.0 and p_pos.x < 520.0 and _swoop_reposition_timer <= 0.0:
		_hunt_side = 1
		_swoop_reposition_timer = 1.15
	else:
		# Prefer whichever half gives a clean hunting lane
		var desired_side := 1 if (arena_max_x - p_pos.x) >= (p_pos.x - arena_min_x) - 110.0 else -1
		if _hunt_side != desired_side and absf(global_position.x - (p_pos.x + float(desired_side) * 280.0)) > 90.0:
			_hunt_side = desired_side

	var standoff := lerpf(320.0, 255.0, float(current_phase - 1) / 9.0)
	var target_x := clampf(p_pos.x + float(_hunt_side) * standoff, arena_min_x, arena_max_x)
	# Ensure standoff never drops directly onto player if pushed near opposite wall
	if absf(target_x - p_pos.x) < 210.0:
		target_x = clampf(p_pos.x - float(_hunt_side) * standoff, arena_min_x, arena_max_x)

	var target_y: float
	if _swoop_reposition_timer > 0.45:
		target_y = arena_min_y + 10.0
	else:
		var track_y := clampf(p_pos.y - 42.0, arena_min_y + 12.0, arena_max_y - 12.0)
		target_y = clampf(track_y + sin(_flight_time * 1.45) * 24.0, arena_min_y, arena_max_y)

	var target_pos := Vector2(target_x, target_y)
	var to_target := target_pos - global_position
	var max_speed := base_hunt_speed + float(current_phase - 1) * 11.0
	if _swoop_reposition_timer > 0.0:
		max_speed *= 1.35

	var desired_vel := Vector2.ZERO
	if to_target.length() > 4.0:
		desired_vel = to_target.normalized() * minf(max_speed, to_target.length() * 3.8)
	_velocity = _velocity.move_toward(desired_vel, 540.0 * delta)
	global_position += _velocity * delta
	global_position.x = clampf(global_position.x, arena_min_x, arena_max_x)
	global_position.y = clampf(global_position.y, arena_min_y, arena_max_y)

	if p_pos.x > global_position.x + 18.0:
		_apply_facing(1)
	elif p_pos.x < global_position.x - 18.0:
		_apply_facing(-1)

func _apply_facing(new_facing: int) -> void:
	var dir := 1 if new_facing >= 0 else -1
	if facing_direction == dir and sprite != null and sprite.flip_h == (dir > 0):
		return
	facing_direction = dir
	var s := float(dir)

	if sprite:
		sprite.flip_h = (dir > 0)
	if mouth_anchor:
		mouth_anchor.position = Vector2(126.0 * s, -12.0)
	if hatchling_origin:
		hatchling_origin.position = Vector2(46.0 * s, 20.0)
	if throat_glow:
		throat_glow.position = Vector2(110.0 if dir > 0 else -142.0, -28.0)
	if shield_core_halo:
		shield_core_halo.position = Vector2(28.0 if dir > 0 else -64.0, 6.0)
	if shield_barrier_visual:
		shield_barrier_visual.position = Vector2(28.0 if dir > 0 else -64.0, 6.0)
	if hurtbox_col:
		hurtbox_col.position = Vector2(36.0 * s, 0.0)
	if armor_shield_col:
		armor_shield_col.position = Vector2(36.0 * s, 0.0)
	if contact_col:
		contact_col.position = Vector2(24.0 * s, 8.0)

func _update_attack_cycle(delta: float) -> void:
	var active_player := _get_active_player()
	if not active_player or not ("is_alive" in active_player and bool(active_player.is_alive)):
		if throat_glow:
			throat_glow.visible = false
		_attack_subphase = 0
		return

	_state_timer -= delta
	if _attack_subphase == 0:
		if _state_timer <= 0.0:
			_start_attack_telegraph()
	elif _attack_subphase == 1:
		if throat_glow and throat_glow.visible:
			var t_pulse := 0.5 + 0.5 * sin(_flight_time * 16.0)
			throat_glow.color = Color(1.0, 0.58 + 0.34 * t_pulse, 0.14, 0.50 + 0.42 * t_pulse)
		if _state_timer <= 0.0:
			execute_fireball_pattern()

func _start_attack_telegraph() -> void:
	_attack_subphase = 1
	_state_timer = windup_duration
	if sprite:
		sprite.texture = _tex_charge
	if throat_glow:
		throat_glow.visible = true
	attack_telegraph_started.emit(current_phase_name)

func _apply_phase_tuning(phase_num: int) -> void:
	match phase_num:
		1:
			windup_duration = 0.50
			attack_cooldown_duration = 2.05
		2:
			windup_duration = 0.48
			attack_cooldown_duration = 1.95
		3:
			windup_duration = 0.46
			attack_cooldown_duration = 1.90
		4:
			windup_duration = 0.45
			attack_cooldown_duration = 1.85
		5:
			windup_duration = 0.45
			attack_cooldown_duration = 1.85
		6:
			windup_duration = 0.44
			attack_cooldown_duration = 1.90
		7:
			windup_duration = 0.45
			attack_cooldown_duration = 1.85
		8:
			windup_duration = 0.42
			attack_cooldown_duration = 1.75
		9:
			windup_duration = 0.42
			attack_cooldown_duration = 1.78
		_:
			windup_duration = 0.40
			attack_cooldown_duration = 1.62 if is_shield_broken else 1.70

func set_fireball_phase(new_phase: int, announce: bool = true) -> void:
	var clamped_phase := clampi(new_phase, 1, 10)
	var changed := (clamped_phase != current_phase)
	current_phase = clamped_phase
	current_phase_name = PHASE_NAMES.get(clamped_phase, "LAST INFERNO")
	_apply_phase_tuning(clamped_phase)

	if announce:
		_roar_pose_timer = 0.42
		if sprite:
			sprite.texture = _tex_roar
		if throat_glow:
			throat_glow.visible = false
		_attack_subphase = 0
		_state_timer = minf(_state_timer, 0.55)
		if changed and AudioManager:
			AudioManager.play_sfx("dragon_roar")
		phase_changed.emit(current_phase, current_phase_name)

func break_shield_and_expose_weakpoint() -> void:
	if is_defeated:
		return
	var was_broken := is_shield_broken
	is_shield_broken = true
	set_fireball_phase(10, true)
	_apply_phase_tuning(10)

	if shield_barrier_visual:
		shield_barrier_visual.visible = false
	if shield_core_halo:
		shield_core_halo.visible = true
	if hurtbox:
		hurtbox.set_deferred("monitoring", true)
		hurtbox.set_deferred("monitorable", true)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", false)

	if not was_broken:
		if AudioManager:
			AudioManager.play_sfx("dragon_roar")
		shield_broken.emit()

func execute_fireball_pattern() -> void:
	if is_defeated:
		return
	if throat_glow:
		throat_glow.visible = false
	_roar_pose_timer = 0.26
	if sprite:
		sprite.texture = _tex_roar

	var mouth_pos: Vector2 = mouth_anchor.global_position if mouth_anchor else global_position + Vector2(126.0 * float(facing_direction), -12.0)
	var active_player := _get_active_player()
	var aim_dir: Vector2 = (active_player.global_position - mouth_pos).normalized() if active_player else Vector2(float(facing_direction), 0.0)
	if aim_dir.length_squared() < 0.001:
		aim_dir = Vector2(float(facing_direction), 0.0)

	match current_phase:
		1:
			# Phase 1: INFERNO SHOT — fast readable straight aimed shot
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, aim_dir, mouth_pos, {"speed": 248.0})
		2:
			# Phase 2: TWIN ZIGZAG — alternating opposing sine waves
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.ZIGZAG, aim_dir, mouth_pos, {
				"speed": 236.0, "wave_amplitude": 52.0, "wave_frequency": 5.6, "wave_phase": 0.0
			})
			_queue_delayed_event(0.24, func():
				var m := mouth_anchor.global_position if mouth_anchor else global_position
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.ZIGZAG, aim_dir, m, {
					"speed": 236.0, "wave_amplitude": 52.0, "wave_frequency": 5.6, "wave_phase": PI
				})
			)
		3:
			# Phase 3: SPIRAL INFERNO — sweeping spiral volley with clean angular gaps
			var offsets: Array[float] = [-0.34, -0.11, 0.11, 0.34]
			var sweep_dir := 1.0 if (_attack_index % 2 == 0) else -1.0
			for i in range(offsets.size()):
				var ang := offsets[i] * sweep_dir
				var turn := -0.34 * sweep_dir if i % 2 == 0 else 0.34 * sweep_dir
				_queue_delayed_event(0.09 * float(i), func():
					var m := mouth_anchor.global_position if mouth_anchor else global_position
					_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.SPIRAL, aim_dir.rotated(ang), m, {
						"speed": 232.0, "angular_turn_rate": turn
					})
				)
		4:
			# Phase 4: TRIPLE BURST — crisp high / mid / low 3-way spread
			for ang in [-0.28, 0.0, 0.28]:
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, aim_dir.rotated(ang), mouth_pos, {"speed": 262.0})
		5:
			# Phase 5: HUNTER FLAMES — bounded homing fireballs that can be out-maneuvered
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.HOMING, aim_dir.rotated(-0.22), mouth_pos, {
				"speed": 216.0, "target": active_player, "homing_turn_rate": 1.25, "homing_duration": 1.55
			})
			_queue_delayed_event(0.28, func():
				var p := _get_active_player()
				var m := mouth_anchor.global_position if mouth_anchor else global_position
				var d := (p.global_position - m).normalized() if p else aim_dir
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.HOMING, d.rotated(0.22), m, {
					"speed": 216.0, "target": p, "homing_turn_rate": 1.25, "homing_duration": 1.55
				})
			)
		6:
			# Phase 6: REBOUND HELL — crystal balls bouncing up to twice off bounds
			for ang in [-0.46, -0.08, 0.44]:
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.REBOUND, aim_dir.rotated(ang), mouth_pos, {
					"speed": 236.0, "max_bounces": 2, "max_lifetime": 4.4
				})
		7:
			# Phase 7: METEOR RAIN — telegraphed vertical sky meteors + horizontal pressure
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, aim_dir, mouth_pos, {"speed": 238.0})
			var base_px: float = clampf(active_player.global_position.x if active_player else 540.0, 180.0, 1180.0)
			for ox in [-150.0, 0.0, 150.0]:
				var strike_x := clampf(base_px + ox, 86.0, 1274.0)
				_spawn_telegraphed_meteor(strike_x, 0.58)
		8:
			# Phase 8: CROSSFIRE — opposing flank portals staggered against boss lane
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, aim_dir.rotated(-0.10), mouth_pos, {"speed": 265.0})
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, aim_dir.rotated(0.10), mouth_pos, {"speed": 265.0})
			var px: float = active_player.global_position.x if active_player else 600.0
			var flank_x: float = clampf(px - 290.0 if px > global_position.x else (px + 290.0 if px < 980.0 else px - 290.0), 82.0, 1278.0)
			if absf(flank_x - global_position.x) < 260.0:
				flank_x = 1260.0 if global_position.x < 680.0 else 95.0
			var portal_dir := Vector2(signf(px - flank_x), 0.0)
			if portal_dir.x == 0.0:
				portal_dir = Vector2.LEFT
			_spawn_crossfire_portal(Vector2(flank_x, 372.0), portal_dir, 0.45)
			_spawn_crossfire_portal(Vector2(flank_x, 298.0), portal_dir, 0.72)
		9:
			# Phase 9: DRAGON'S VORTEX — expanding 6-orb swirling vortex + delayed lance
			var vortex_center := mouth_pos
			for k in range(6):
				var angle_k := (TAU / 6.0) * float(k)
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.VORTEX, Vector2.from_angle(angle_k), vortex_center, {
					"vortex_origin": vortex_center,
					"vortex_radius": 30.0,
					"vortex_radial_speed": 162.0,
					"angular_turn_rate": 1.35,
					"vortex_angle": angle_k,
					"max_lifetime": 3.8
				})
			_queue_delayed_event(0.36, func():
				var p := _get_active_player()
				var m := mouth_anchor.global_position if mouth_anchor else global_position
				var d := (p.global_position - m).normalized() if p else aim_dir
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, d, m, {"speed": 272.0})
			)
		10:
			# Phase 10: LAST INFERNO — rotating layered hydra combos with fair escape lanes
			if _attack_index % 2 == 0:
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.ZIGZAG, aim_dir, mouth_pos, {
					"speed": 248.0, "wave_amplitude": 56.0, "wave_frequency": 5.8, "wave_phase": 0.0
				})
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.HOMING, aim_dir.rotated(0.34), mouth_pos, {
					"speed": 222.0, "target": active_player, "homing_turn_rate": 1.25, "homing_duration": 1.45
				})
				var p_x: float = clampf(active_player.global_position.x if active_player else 600.0, 200.0, 1160.0)
				_spawn_telegraphed_meteor(clampf(p_x - 135.0, 86.0, 1274.0), 0.56)
				_spawn_telegraphed_meteor(clampf(p_x + 135.0, 86.0, 1274.0), 0.56)
			else:
				var vortex_center := mouth_pos
				for k in range(5):
					var angle_k := (TAU / 5.0) * float(k) + float(_attack_index) * 0.25
					_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.VORTEX, Vector2.from_angle(angle_k), vortex_center, {
						"vortex_origin": vortex_center,
						"vortex_radius": 28.0,
						"vortex_radial_speed": 170.0,
						"angular_turn_rate": -1.30,
						"vortex_angle": angle_k,
						"max_lifetime": 3.6
					})
				_queue_delayed_event(0.28, func():
					var p := _get_active_player()
					var m := mouth_anchor.global_position if mouth_anchor else global_position
					var d := (p.global_position - m).normalized() if p else aim_dir
					_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.REBOUND, d.rotated(0.40), m, {
						"speed": 244.0, "max_bounces": 2, "max_lifetime": 4.0
					})
				)

	if AudioManager:
		AudioManager.play_sfx("fireball")

	_attack_index += 1
	_attack_subphase = 0
	_state_timer = attack_cooldown_duration

func _spawn_pattern_fireball(mode: int, dir: Vector2, start_pos: Vector2, params: Dictionary = {}) -> BulletBetrayalMegaFireball:
	if not MEGA_FIREBALL_SCENE or is_defeated:
		return null
	if get_active_fireball_count() >= 24:
		return null

	var fb := MEGA_FIREBALL_SCENE.instantiate() as BulletBetrayalMegaFireball
	var parent_node: Node = projectiles_parent if (projectiles_parent and is_instance_valid(projectiles_parent)) else (get_parent() if get_parent() else get_tree().current_scene)
	parent_node.add_child(fb)
	var spd := float(params.get("speed", 245.0))
	fb.setup(dir, start_pos, spd, self)
	fb.level_min_x = -90.0
	fb.level_max_x = 1450.0
	fb.configure_pattern(mode, params)
	firewave_launched.emit(fb)
	return fb

func _spawn_telegraphed_meteor(strike_x: float, delay: float) -> void:
	var warning := Node2D.new()
	warning.global_position = Vector2(strike_x, 408.0)
	warning.z_index = 1

	var beam := ColorRect.new()
	beam.offset_left = -14.0
	beam.offset_top = -360.0
	beam.offset_right = 14.0
	beam.offset_bottom = 2.0
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beam.color = Color(1.0, 0.28, 0.08, 0.16)
	warning.add_child(beam)

	var pad := ColorRect.new()
	pad.offset_left = -22.0
	pad.offset_top = -6.0
	pad.offset_right = 22.0
	pad.offset_bottom = 2.0
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.color = Color(1.0, 0.64, 0.16, 0.72)
	warning.add_child(pad)

	var tw := warning.create_tween().set_loops()
	tw.tween_property(pad, "color:a", 0.96, 0.12)
	tw.tween_property(pad, "color:a", 0.35, 0.12)

	var parent_node: Node = projectiles_parent if (projectiles_parent and is_instance_valid(projectiles_parent)) else get_parent()
	if parent_node:
		parent_node.add_child(warning)
	_telegraph_nodes.append(warning)

	_queue_delayed_event(delay, func():
		if is_instance_valid(warning):
			_telegraph_nodes.erase(warning)
			warning.queue_free()
		_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.METEOR, Vector2(0.04 if strike_x < 680.0 else -0.04, 1.0), Vector2(strike_x, 42.0), {
			"speed": 310.0,
			"max_lifetime": 2.2
		})
	)

func _spawn_crossfire_portal(portal_pos: Vector2, fire_dir: Vector2, delay: float) -> void:
	var portal := Node2D.new()
	portal.global_position = portal_pos
	portal.z_index = 2

	var rift := ColorRect.new()
	rift.offset_left = -12.0
	rift.offset_top = -22.0
	rift.offset_right = 12.0
	rift.offset_bottom = 22.0
	rift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rift.color = Color(1.0, 0.42, 0.14, 0.62)
	portal.add_child(rift)

	var parent_node: Node = projectiles_parent if (projectiles_parent and is_instance_valid(projectiles_parent)) else get_parent()
	if parent_node:
		parent_node.add_child(portal)
	_telegraph_nodes.append(portal)

	_queue_delayed_event(delay, func():
		if is_instance_valid(portal):
			_telegraph_nodes.erase(portal)
			portal.queue_free()
		_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, fire_dir, portal_pos, {"speed": 244.0})
	)

func trigger_hatchling_production(target_pos: Vector2, on_arrived: Callable) -> void:
	if is_defeated:
		return
	_roar_pose_timer = maxf(_roar_pose_timer, 0.30)
	if sprite and _attack_subphase == 0:
		sprite.texture = _tex_roar

	var start_pos: Vector2 = hatchling_origin.global_position if hatchling_origin else global_position
	var orb := Node2D.new()
	orb.global_position = start_pos
	orb.z_index = 3

	var core := ColorRect.new()
	core.offset_left = -12.0
	core.offset_top = -12.0
	core.offset_right = 12.0
	core.offset_bottom = 12.0
	core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	core.color = Color(1.0, 0.72, 0.16, 0.95)
	orb.add_child(core)

	var ring := ColorRect.new()
	ring.offset_left = -18.0
	ring.offset_top = -18.0
	ring.offset_right = 18.0
	ring.offset_bottom = 18.0
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.color = Color(1.0, 0.32, 0.08, 0.42)
	orb.add_child(ring)

	var parent_node: Node = get_parent() if get_parent() else get_tree().current_scene
	parent_node.add_child(orb)

	_hatchling_arcs.append({
		"orb": orb,
		"start": start_pos,
		"end": target_pos,
		"elapsed": 0.0,
		"duration": 0.42,
		"callback": on_arrived,
	})
	hatchling_produced.emit(target_pos)

func _process_hatchling_arcs(delta: float) -> void:
	if _hatchling_arcs.is_empty():
		return
	var remaining: Array[Dictionary] = []
	for arc in _hatchling_arcs:
		var orb: Node2D = arc["orb"]
		arc["elapsed"] = float(arc["elapsed"]) + delta
		var t: float = clampf(float(arc["elapsed"]) / float(arc["duration"]), 0.0, 1.0)
		var pos: Vector2 = (arc["start"] as Vector2).lerp(arc["end"] as Vector2, t)
		pos.y -= sin(t * PI) * 68.0
		if is_instance_valid(orb):
			orb.global_position = pos
		if t >= 1.0:
			if is_instance_valid(orb):
				orb.queue_free()
			var cb: Callable = arc["callback"]
			if cb.is_valid():
				cb.call()
		else:
			remaining.append(arc)
	_hatchling_arcs = remaining

func _queue_delayed_event(delay: float, callback: Callable) -> void:
	_pending_events.append({"remaining": maxf(0.0, delay), "callback": callback})

func _process_pending_events(delta: float) -> void:
	if _pending_events.is_empty():
		return
	var current_batch: Array[Dictionary] = []
	current_batch.assign(_pending_events)
	_pending_events.clear()
	for ev in current_batch:
		ev["remaining"] = float(ev["remaining"]) - delta
		if float(ev["remaining"]) <= 0.0:
			var cb: Callable = ev["callback"]
			if cb.is_valid() and not is_defeated:
				cb.call()
		else:
			_pending_events.append(ev)

func take_slayer_hit(_damage_amount: int = 1) -> void:
	if not is_shield_broken or is_defeated:
		return
	current_health = 0
	is_defeated = true
	state = BossState.DEFEATED
	_attack_subphase = 0
	clear_active_attacks()

	if hurtbox:
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", true)
	if armor_shield:
		armor_shield.set_deferred("monitoring", false)
		armor_shield.set_deferred("monitorable", false)
	if armor_shield_col:
		armor_shield_col.set_deferred("disabled", true)
	if contact_hazard:
		contact_hazard.set_deferred("monitoring", false)
		contact_hazard.set_deferred("monitorable", false)
	if contact_col:
		contact_col.set_deferred("disabled", true)
	if shield_core_halo:
		shield_core_halo.visible = false
	if throat_glow:
		throat_glow.visible = false

	_play_final_defeat_sequence()

func _play_final_defeat_sequence() -> void:
	if AudioManager:
		AudioManager.play_sfx("explosion")
		AudioManager.play_sfx("dragon_roar")
	if defeat_particles:
		defeat_particles.restart()
		defeat_particles.emitting = true

	if sprite:
		sprite.texture = _tex_defeat
		var base_pos := sprite.position
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(2.4, 2.4, 2.8, 1.0), 0.08)
		tw.tween_property(sprite, "modulate", Color(1.0, 0.55, 0.45, 1.0), 0.14)
		for idx in range(6):
			var dx := -12.0 if (idx % 2 == 0) else 12.0
			tw.tween_property(sprite, "position", base_pos + Vector2(dx, -2.0 + float(idx) * 3.0), 0.07)
		tw.tween_property(self, "global_position", Vector2(global_position.x + 18.0, 445.0), 0.52)
		tw.parallel().tween_property(sprite, "modulate:a", 0.0, 0.65)
		tw.parallel().tween_property(sprite, "scale", Vector2(0.95, 0.68), 0.55)
		tw.tween_callback(func():
			if defeat_particles:
				defeat_particles.emitting = false
			boss_defeated.emit()
		)
	else:
		boss_defeated.emit()

func clear_active_attacks() -> void:
	if throat_glow:
		throat_glow.visible = false
	_pending_events.clear()
	for node in _telegraph_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_telegraph_nodes.clear()
	for arc in _hatchling_arcs:
		var orb = arc.get("orb")
		if is_instance_valid(orb):
			orb.queue_free()
	_hatchling_arcs.clear()
	_attack_subphase = 0
	if not is_defeated:
		_state_timer = 1.25

func reset_for_revive() -> void:
	clear_active_attacks()
	if is_defeated:
		return
	var active_player := _get_active_player()
	if active_player and global_position.distance_to(active_player.global_position) < 280.0:
		global_position = _home_spawn_pos
	_velocity = Vector2.ZERO
	_state_timer = 1.35

func _on_armor_shield_area_entered(area: Area2D) -> void:
	if not area or is_defeated:
		return
	if area is BulletBetrayalBullet:
		if area.has_method("_impact_and_free"):
			area._impact_and_free()
		if shield_barrier_visual:
			var orig_alpha := shield_barrier_visual.color.a
			shield_barrier_visual.color = Color(1.0, 0.90, 0.42, 0.88)
			get_tree().create_timer(0.08).timeout.connect(func():
				if is_instance_valid(shield_barrier_visual):
					shield_barrier_visual.color.a = orig_alpha
			)
		if AudioManager:
			AudioManager.play_sfx("enemy_hit")
		normal_bullet_deflected.emit()

func _on_contact_body_entered(body: Node2D) -> void:
	if is_defeated or not body:
		return
	if body is BulletBetrayalPlayer or body.is_in_group("player"):
		if "is_alive" in body and bool(body.is_alive) and body.has_method("take_damage"):
			body.take_damage(1)

func get_phase_number() -> int:
	return current_phase

func get_phase_name() -> String:
	return current_phase_name

func get_active_fireball_count() -> int:
	return get_tree().get_nodes_in_group("mega_fireballs").size()

func _get_active_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0] as Node2D
	return null
