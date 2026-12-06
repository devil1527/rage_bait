class_name BulletBetrayalGiantInfernalDragon
extends Node2D

## Persistent Hunting Elder Fire Dragon for Bullet Betrayal Stage 20 ("THE LAST INFERNO").
## Matches the canonical Stages 16-19 Fire Drake species anatomy and palette (~4x larger),
## flies organically across the expanded vertical caldera, produces hatchlings, and
## escalates through all 10 unique fireball attack patterns on every mini-dragon kill.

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

@export var arena_min_x: float = 120.0
@export var arena_max_x: float = 1360.0
@export var arena_min_y: float = 135.0
@export var arena_max_y: float = 755.0
@export var floor_surface_y: float = 820.0
@export var base_hunt_speed: float = 205.0
@export var min_standoff_distance: float = 294.0
@export var max_standoff_distance: float = 372.0
@export var windup_duration: float = 0.66
@export var attack_cooldown_duration: float = 2.35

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
var _wing_beat_step: int = 0
var _attack_subphase: int = 0 # 0 = hunting cooldown, 1 = windup telegraph
var _state_timer: float = 1.40
var _attack_index: int = 0
var _hunt_side: int = 1 # +1 hovers right of player, -1 hovers left
var _swoop_reposition_timer: float = 0.0
var _recovery_reposition_timer: float = 0.0
var _roar_pose_timer: float = 0.0
var _hurt_pose_timer: float = 0.0
var _home_spawn_pos: Vector2 = Vector2(1140.0, 560.0)
var _velocity: Vector2 = Vector2.ZERO
var _post_launch_busy_timer: float = 0.0
var _last_volley_aim_dir: Vector2 = Vector2.LEFT
var _last_meteor_delay: float = 1.18
var _last_crossfire_delays: Array[float] = []

# Delta-driven internal queues cleanly cancellable on revive/defeat
var _pending_events: Array[Dictionary] = []
var _hatchling_arcs: Array[Dictionary] = []
var _telegraph_nodes: Array[Node2D] = []
var _aim_telegraph_root: Node2D = null

var _tex_idle: Texture2D = preload("res://assets/sprites/bb_infernal_boss_idle.png")
var _tex_fly_up: Texture2D = preload("res://assets/sprites/bb_infernal_boss_fly_up.png")
var _tex_fly_down: Texture2D = preload("res://assets/sprites/bb_infernal_boss_fly.png")
var _tex_charge: Texture2D = preload("res://assets/sprites/bb_infernal_boss_charge.png")
var _tex_roar: Texture2D = preload("res://assets/sprites/bb_infernal_boss_roar.png")
var _tex_hurt: Texture2D = preload("res://assets/sprites/bb_infernal_boss_hurt.png")
var _tex_defeat: Texture2D = preload("res://assets/sprites/bb_infernal_boss_defeat.png")

@onready var sprite: Sprite2D = $Sprite2D
@onready var vulnerability_particles: CPUParticles2D = get_node_or_null("VulnerabilityParticles")
@onready var hurtbox: Area2D = $GiantDragonHurtbox
@onready var hurtbox_col: CollisionShape2D = $GiantDragonHurtbox/CollisionShape2D
@onready var armor_shield: Area2D = $BossArmorShield
@onready var armor_shield_col: CollisionShape2D = $BossArmorShield/CollisionShape2D
@onready var contact_hazard: Area2D = $GiantDragonContactHazard
@onready var contact_col: CollisionShape2D = $GiantDragonContactHazard/CollisionShape2D
@onready var mouth_anchor: Marker2D = $MouthAnchor
@onready var throat_particles: CPUParticles2D = get_node_or_null("MouthAnchor/ThroatParticles")
@onready var hatchling_origin: Marker2D = get_node_or_null("HatchlingOrigin")
@onready var defeat_particles: CPUParticles2D = $DefeatParticles

func _ready() -> void:
	_home_spawn_pos = global_position
	add_to_group("giant_infernal_dragon")

	state = BossState.HUNTING
	is_shield_broken = false
	is_defeated = false
	current_health = 1
	current_phase = 1
	current_phase_name = PHASE_NAMES[1]
	_state_timer = 1.35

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

	if vulnerability_particles:
		vulnerability_particles.emitting = false
	if throat_particles:
		throat_particles.emitting = false
	if defeat_particles:
		defeat_particles.emitting = false

	_build_aim_telegraph_root()
	_apply_facing(-1)
	_apply_phase_tuning(1)

func _physics_process(delta: float) -> void:
	_flight_time += delta
	_post_launch_busy_timer = maxf(0.0, _post_launch_busy_timer - delta)
	_recovery_reposition_timer = maxf(0.0, _recovery_reposition_timer - delta)
	_process_hatchling_arcs(delta)
	_process_pending_events(delta)

	if is_defeated or state == BossState.DEFEATED:
		return

	_update_visual_animation(delta)
	_update_hunting_movement(delta)
	_update_attack_cycle(delta)

func _update_visual_animation(delta: float) -> void:
	if _hurt_pose_timer > 0.0:
		_hurt_pose_timer = maxf(0.0, _hurt_pose_timer - delta)
		if sprite:
			sprite.texture = _tex_hurt
			sprite.modulate = Color(1.5, 0.85, 0.85, 1.0)
		return

	if _roar_pose_timer > 0.0:
		_roar_pose_timer = maxf(0.0, _roar_pose_timer - delta)
		if sprite:
			sprite.texture = _tex_roar
	elif _attack_subphase == 1:
		if sprite:
			sprite.texture = _tex_charge
	else:
		# Smooth organic 4-beat wing cycle matching living Fire Drake flight
		_flap_timer += delta
		var beat_dur := maxf(0.10, 0.16 - float(current_phase - 1) * 0.005)
		if _flap_timer >= beat_dur:
			_flap_timer = 0.0
			_wing_beat_step = (_wing_beat_step + 1) % 4
		if sprite:
			match _wing_beat_step:
				0, 2:
					sprite.texture = _tex_idle
				1:
					sprite.texture = _tex_fly_up
				3:
					sprite.texture = _tex_fly_down

	if sprite:
		if is_shield_broken:
			var pulse := 0.5 + 0.5 * sin(_flight_time * 9.0)
			sprite.modulate = Color(1.0 + 0.25 * pulse, 0.88 + 0.16 * pulse, 1.05 + 0.30 * pulse, 1.0)
		else:
			sprite.modulate = Color.WHITE
		sprite.position.y = sin(_flight_time * 3.8) * 3.5

func get_desired_standoff_distance(phase_num: int = -1) -> float:
	var p := current_phase if phase_num < 0 else phase_num
	return lerpf(max_standoff_distance, min_standoff_distance, float(clampi(p, 1, 10) - 1) / 9.0)

func _update_hunting_movement(delta: float) -> void:
	var active_player := _get_active_player()
	if not active_player or not ("is_alive" in active_player and bool(active_player.is_alive)):
		return

	var p_pos := active_player.global_position
	_swoop_reposition_timer = maxf(0.0, _swoop_reposition_timer - delta)
	var dist_x := absf(global_position.x - p_pos.x)
	if dist_x < 205.0 and _swoop_reposition_timer <= 0.0:
		_hunt_side = -1 if p_pos.x > 740.0 else 1
		_swoop_reposition_timer = 1.10
	elif global_position.x >= arena_max_x - 24.0 and p_pos.x > 920.0 and _swoop_reposition_timer <= 0.0:
		_hunt_side = -1
		_swoop_reposition_timer = 1.10
	elif global_position.x <= arena_min_x + 24.0 and p_pos.x < 560.0 and _swoop_reposition_timer <= 0.0:
		_hunt_side = 1
		_swoop_reposition_timer = 1.10
	else:
		var desired_side := 1 if (arena_max_x - p_pos.x) >= (p_pos.x - arena_min_x) - 120.0 else -1
		if _hunt_side != desired_side and absf(global_position.x - (p_pos.x + float(desired_side) * 332.0)) > 90.0:
			_hunt_side = desired_side

	var standoff := get_desired_standoff_distance()
	if _recovery_reposition_timer > 0.0:
		standoff += 38.0
	var target_x := clampf(p_pos.x + float(_hunt_side) * standoff, arena_min_x, arena_max_x)
	if absf(target_x - p_pos.x) < 245.0:
		target_x = clampf(p_pos.x - float(_hunt_side) * standoff, arena_min_x, arena_max_x)

	var target_y: float
	if _swoop_reposition_timer > 0.40:
		# Arc overhead smoothly when swapping flanks across the expanded sky
		target_y = clampf(p_pos.y - 165.0, arena_min_y + 10.0, arena_max_y - 40.0)
	else:
		var hover_lift := 74.0 if _recovery_reposition_timer > 0.0 else 56.0
		var track_y := clampf(p_pos.y - hover_lift, arena_min_y + 18.0, arena_max_y - 16.0)
		target_y = clampf(track_y + sin(_flight_time * 1.40) * 30.0, arena_min_y, arena_max_y)

	var target_pos := Vector2(target_x, target_y)
	var to_target := target_pos - global_position
	var max_speed := base_hunt_speed + float(current_phase - 1) * 12.0
	if _swoop_reposition_timer > 0.0:
		max_speed *= 1.35

	var desired_vel := Vector2.ZERO
	if to_target.length() > 4.0:
		desired_vel = to_target.normalized() * minf(max_speed, to_target.length() * 3.8)
	_velocity = _velocity.move_toward(desired_vel, 560.0 * delta)
	global_position += _velocity * delta
	global_position.x = clampf(global_position.x, arena_min_x, arena_max_x)
	global_position.y = clampf(global_position.y, arena_min_y, arena_max_y)

	if p_pos.x > global_position.x + 16.0:
		_apply_facing(1)
	elif p_pos.x < global_position.x - 16.0:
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
		mouth_anchor.position = Vector2(68.0 * s, 4.0)
	if throat_particles:
		throat_particles.direction = Vector2(s, 0.0)
	if hatchling_origin:
		hatchling_origin.position = Vector2(14.0 * s, 14.0)
	if hurtbox_col:
		hurtbox_col.position = Vector2(10.0 * s, 4.0)
	if armor_shield_col:
		armor_shield_col.position = Vector2(10.0 * s, 4.0)
	if contact_col:
		contact_col.position = Vector2(10.0 * s, 6.0)
	if vulnerability_particles:
		vulnerability_particles.position = Vector2(10.0 * s, 6.0)

func _update_attack_cycle(delta: float) -> void:
	var active_player := _get_active_player()
	if not active_player or not ("is_alive" in active_player and bool(active_player.is_alive)):
		if throat_particles:
			throat_particles.emitting = false
		_clear_aim_telegraph()
		_attack_subphase = 0
		return

	_state_timer -= delta
	if _attack_subphase == 0:
		if _state_timer <= 0.0:
			if _has_crowded_player_corridor(active_player.global_position):
				_state_timer = 0.28
				return
			_start_attack_telegraph()
	elif _attack_subphase == 1:
		_update_aim_telegraph_visuals(active_player)
		if _state_timer <= 0.0:
			execute_fireball_pattern()

func _start_attack_telegraph() -> void:
	_attack_subphase = 1
	_state_timer = windup_duration
	var active_player := _get_active_player()
	if active_player and absf(global_position.x - active_player.global_position.x) < 235.0 and _swoop_reposition_timer <= 0.0:
		_hunt_side = -1 if active_player.global_position.x > 740.0 else 1
		_swoop_reposition_timer = 0.85
	if throat_particles:
		throat_particles.color = Color(1.0, 0.24, 0.62, 0.98) if current_phase == 5 else Color(1.0, 0.62, 0.14, 0.95)
		throat_particles.emitting = true
	_update_aim_telegraph_visuals(active_player)
	attack_telegraph_started.emit(current_phase_name)

func _build_aim_telegraph_root() -> void:
	if _aim_telegraph_root and is_instance_valid(_aim_telegraph_root):
		return
	_aim_telegraph_root = Node2D.new()
	_aim_telegraph_root.name = "AimTelegraphLines"
	_aim_telegraph_root.visible = false
	_aim_telegraph_root.z_index = 1
	add_child(_aim_telegraph_root)

func _clear_aim_telegraph() -> void:
	if _aim_telegraph_root and is_instance_valid(_aim_telegraph_root):
		_aim_telegraph_root.visible = false

func _get_telegraph_angles_for_phase() -> Array[float]:
	match current_phase:
		3:
			var sweep_dir := 1.0 if (_attack_index % 2 == 0) else -1.0
			return [-0.38 * sweep_dir, -0.15 * sweep_dir, 0.15 * sweep_dir, 0.38 * sweep_dir]
		4:
			return [-0.40, 0.0, 0.40]
		5:
			return [-0.26, 0.0, 0.26]
		6:
			return [-0.50, -0.05, 0.48]
		8:
			return [-0.11, 0.11]
		9:
			return [-0.55, 0.0, 0.55]
		10:
			return [-0.34, 0.0, 0.36] if (_attack_index % 2 == 0) else [-0.45, 0.0, 0.45]
		_:
			return [0.0]

func _update_aim_telegraph_visuals(active_player: Node2D) -> void:
	if not _aim_telegraph_root or not is_instance_valid(_aim_telegraph_root):
		return
	for child in _aim_telegraph_root.get_children():
		child.queue_free()

	var mouth_pos := mouth_anchor.global_position if mouth_anchor else global_position + Vector2(68.0 * float(facing_direction), 4.0)
	var base_dir := (active_player.global_position - mouth_pos).normalized() if active_player else Vector2(float(facing_direction), 0.0)
	if base_dir.length_squared() < 0.001:
		base_dir = Vector2(float(facing_direction), 0.0)

	var progress := clampf(1.0 - (_state_timer / maxf(0.1, windup_duration)), 0.0, 1.0)
	var pulse := 0.55 + 0.45 * sin(_flight_time * 24.0)
	var line_color := Color(1.0, 0.58 - 0.18 * progress, 0.16, 0.24 + 0.36 * progress * pulse)
	var ray_len := 125.0 + 75.0 * progress
	if current_phase == 5:
		line_color = Color(1.0, 0.22, 0.66, 0.38 + 0.48 * progress * pulse)
		ray_len = 165.0 + 95.0 * progress

	var angles := _get_telegraph_angles_for_phase()
	_aim_telegraph_root.global_position = mouth_pos
	for ang in angles:
		var ray := Line2D.new()
		ray.width = (2.8 if current_phase == 5 else 2.0) + 1.6 * progress
		ray.default_color = line_color
		ray.points = PackedVector2Array([Vector2.ZERO, base_dir.rotated(ang) * ray_len])
		_aim_telegraph_root.add_child(ray)

	if current_phase == 5:
		var lock_diamond := Line2D.new()
		lock_diamond.width = 2.0
		lock_diamond.default_color = Color(1.0, 0.42, 0.78, 0.42 + 0.42 * pulse)
		var r := lerpf(28.0, 12.0, progress)
		lock_diamond.points = PackedVector2Array([
			Vector2(-r, 0.0), Vector2(0.0, -r), Vector2(r, 0.0), Vector2(0.0, r), Vector2(-r, 0.0)
		])
		_aim_telegraph_root.add_child(lock_diamond)

	_aim_telegraph_root.visible = true

func _apply_phase_tuning(phase_num: int) -> void:
	match phase_num:
		1:
			windup_duration = 0.66
			attack_cooldown_duration = 2.35
		2:
			windup_duration = 0.64
			attack_cooldown_duration = 2.25
		3:
			windup_duration = 0.62
			attack_cooldown_duration = 2.20
		4:
			windup_duration = 0.60
			attack_cooldown_duration = 2.12
		5:
			windup_duration = 0.60
			attack_cooldown_duration = 2.10
		6:
			windup_duration = 0.58
			attack_cooldown_duration = 2.10
		7:
			windup_duration = 0.58
			attack_cooldown_duration = 2.08
		8:
			windup_duration = 0.56
			attack_cooldown_duration = 2.02
		9:
			windup_duration = 0.56
			attack_cooldown_duration = 2.02
		_:
			windup_duration = 0.52
			attack_cooldown_duration = 1.88 if is_shield_broken else 1.96

func set_fireball_phase(new_phase: int, announce: bool = true) -> void:
	var clamped_phase := clampi(new_phase, 1, 10)
	var changed := (clamped_phase != current_phase)
	current_phase = clamped_phase
	current_phase_name = PHASE_NAMES.get(clamped_phase, "LAST INFERNO")
	_apply_phase_tuning(clamped_phase)

	if announce:
		_hurt_pose_timer = 0.14 if changed else 0.0
		_roar_pose_timer = 0.42
		if throat_particles:
			throat_particles.emitting = false
		_clear_aim_telegraph()
		_attack_subphase = 0
		_state_timer = maxf(0.65, minf(_state_timer, 0.85)) if changed else minf(_state_timer, 0.72)
		if changed:
			_recovery_reposition_timer = 0.55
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

	if vulnerability_particles:
		vulnerability_particles.emitting = true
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
	if throat_particles:
		throat_particles.emitting = false
	_clear_aim_telegraph()
	_roar_pose_timer = 0.28
	_post_launch_busy_timer = 0.62
	_recovery_reposition_timer = 0.68 if current_phase >= 3 else 0.50

	var mouth_pos: Vector2 = mouth_anchor.global_position if mouth_anchor else global_position + Vector2(68.0 * float(facing_direction), 4.0)
	var active_player := _get_active_player()
	var aim_dir: Vector2 = (active_player.global_position - mouth_pos).normalized() if active_player else Vector2(float(facing_direction), 0.0)
	if aim_dir.length_squared() < 0.001:
		aim_dir = Vector2(float(facing_direction), 0.0)
	_last_volley_aim_dir = aim_dir

	match current_phase:
		1:
			# Introductory straight shot (~10% additional slowdown: 212 -> 190)
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, aim_dir, mouth_pos, {"speed": 190.0})
		2:
			# Twin Zigzag (10-12% additional slowdown: 196 -> 174, wider wave stagger)
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.ZIGZAG, aim_dir, mouth_pos, {
				"speed": 174.0, "wave_amplitude": 48.0, "wave_frequency": 4.4, "wave_phase": 0.0
			})
			_queue_delayed_event(0.40, func():
				var m := mouth_anchor.global_position if mouth_anchor else global_position
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.ZIGZAG, aim_dir, m, {
					"speed": 174.0, "wave_amplitude": 48.0, "wave_frequency": 4.4, "wave_phase": PI
				})
			)
		3:
			# Spiral Inferno (~10% additional slowdown: 200 -> 180, wider center gap & stagger)
			var offsets: Array[float] = [-0.38, -0.15, 0.15, 0.38]
			var sweep_dir := 1.0 if (_attack_index % 2 == 0) else -1.0
			for i in range(offsets.size()):
				var ang := offsets[i] * sweep_dir
				var turn := -0.25 * sweep_dir if i % 2 == 0 else 0.25 * sweep_dir
				_queue_delayed_event(0.16 * float(i), func():
					var m := mouth_anchor.global_position if mouth_anchor else global_position
					_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.SPIRAL, aim_dir.rotated(ang), m, {
						"speed": 180.0, "angular_turn_rate": turn
					})
				)
		4:
			# Triple Burst: noticeably wider spacing between projectiles ([-0.40, 0.0, 0.40])
			for ang in [-0.40, 0.0, 0.40]:
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, aim_dir.rotated(ang), mouth_pos, {"speed": 212.0})
		5:
			# Hunter Flames: reduced steering (0.90 -> 0.72 rad/s), 172 speed & wider twin stagger
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.HOMING, aim_dir.rotated(-0.26), mouth_pos, {
				"speed": 172.0, "target": active_player, "homing_turn_rate": 0.72, "homing_duration": 1.38
			})
			_queue_delayed_event(0.44, func():
				var p := _get_active_player()
				var m := mouth_anchor.global_position if mouth_anchor else global_position
				var d := (p.global_position - m).normalized() if p else aim_dir
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.HOMING, d.rotated(0.26), m, {
					"speed": 172.0, "target": p, "homing_turn_rate": 0.72, "homing_duration": 1.38
				})
			)
		6:
			# Rebound Hell (~10% additional slowdown: 207 -> 186, outer orb slightly staggered)
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.REBOUND, aim_dir.rotated(-0.50), mouth_pos, {
				"speed": 186.0, "max_bounces": 2, "max_lifetime": 4.3
			})
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.REBOUND, aim_dir.rotated(-0.05), mouth_pos, {
				"speed": 186.0, "max_bounces": 2, "max_lifetime": 4.3
			})
			_queue_delayed_event(0.14, func():
				var m := mouth_anchor.global_position if mouth_anchor else global_position
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.REBOUND, aim_dir.rotated(0.48), m, {
					"speed": 186.0, "max_bounces": 2, "max_lifetime": 4.3
				})
			)
		7:
			# Meteor Rain: extended 1.18s warning telegraph & readable 268 meteor / 192 straight shot
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, aim_dir, mouth_pos, {"speed": 192.0})
			var base_px: float = active_player.global_position.x if active_player else 680.0
			_last_meteor_delay = 1.18
			for strike_x in _compute_safe_meteor_columns(base_px, 185.0, 3):
				_spawn_telegraphed_meteor(strike_x, 1.18, 268.0)
		8:
			# Crossfire: increased stagger between boss shots -> Portal 1 (0.88s) -> Portal 2 (1.42s)
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, aim_dir.rotated(-0.11), mouth_pos, {"speed": 214.0})
			_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, aim_dir.rotated(0.11), mouth_pos, {"speed": 214.0})
			var px: float = active_player.global_position.x if active_player else 680.0
			var py: float = clampf(active_player.global_position.y if active_player else 760.0, 220.0, floor_surface_y - 16.0)
			var flank_x: float = clampf(px - 335.0 if px > global_position.x else (px + 335.0 if px < 1035.0 else px - 335.0), 86.0, 1394.0)
			if absf(flank_x - global_position.x) < 280.0:
				flank_x = 1380.0 if global_position.x < 740.0 else 96.0
			var portal_dir := Vector2(signf(px - flank_x), 0.0)
			if portal_dir.x == 0.0:
				portal_dir = Vector2.LEFT
			var low_lane_y := clampf(py - 12.0, 160.0, floor_surface_y - 26.0)
			var alt_lane_y := clampf(low_lane_y - 108.0, 110.0, floor_surface_y - 134.0)
			if low_lane_y - alt_lane_y < 100.0:
				alt_lane_y = clampf(low_lane_y + 108.0, 160.0, floor_surface_y - 24.0)
			_last_crossfire_delays = [0.88, 1.42]
			_spawn_crossfire_portal(Vector2(flank_x, low_lane_y), portal_dir, 0.88, 194.0)
			_spawn_crossfire_portal(Vector2(flank_x, alt_lane_y), portal_dir, 1.42, 194.0)
		9:
			# Dragon's Vortex: slower expansion (142 -> 124) & rotation (1.05 -> 0.86) to preserve open gaps
			var vortex_center := mouth_pos
			for k in range(6):
				var angle_k := (TAU / 6.0) * float(k)
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.VORTEX, Vector2.from_angle(angle_k), vortex_center, {
					"vortex_origin": vortex_center,
					"vortex_radius": 34.0,
					"vortex_radial_speed": 124.0,
					"angular_turn_rate": 0.86,
					"vortex_angle": angle_k,
					"max_lifetime": 4.5
				})
			_queue_delayed_event(0.68, func():
				var p := _get_active_player()
				var m := mouth_anchor.global_position if mouth_anchor else global_position
				var d := ((p.global_position - m).normalized() if p else aim_dir).rotated(0.18)
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, d, m, {"speed": 214.0})
			)
		10:
			# Last Inferno: complex multi-layer finale with clear warnings & wide visible escape lanes
			if _attack_index % 2 == 0:
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.ZIGZAG, aim_dir, mouth_pos, {
					"speed": 194.0, "wave_amplitude": 48.0, "wave_frequency": 4.6, "wave_phase": 0.0
				})
				_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.HOMING, aim_dir.rotated(0.38), mouth_pos, {
					"speed": 176.0, "target": active_player, "homing_turn_rate": 0.75, "homing_duration": 1.38
				})
				var p_x: float = active_player.global_position.x if active_player else 680.0
				_last_meteor_delay = 1.10
				for m_x in _compute_safe_meteor_columns(p_x, 185.0, 2):
					_spawn_telegraphed_meteor(m_x, 1.10, 272.0)
			else:
				var vortex_center := mouth_pos
				for k in range(5):
					var angle_k := (TAU / 5.0) * float(k) + float(_attack_index) * 0.25
					_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.VORTEX, Vector2.from_angle(angle_k), vortex_center, {
						"vortex_origin": vortex_center,
						"vortex_radius": 32.0,
						"vortex_radial_speed": 128.0,
						"angular_turn_rate": -0.84,
						"vortex_angle": angle_k,
						"max_lifetime": 4.3
					})
				_queue_delayed_event(0.56, func():
					var p := _get_active_player()
					var m := mouth_anchor.global_position if mouth_anchor else global_position
					var d := (p.global_position - m).normalized() if p else aim_dir
					_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.REBOUND, d.rotated(0.44), m, {
						"speed": 190.0, "max_bounces": 2, "max_lifetime": 4.2
					})
				)

	if AudioManager:
		AudioManager.play_sfx("fireball")

	_attack_index += 1
	_attack_subphase = 0
	_state_timer = attack_cooldown_duration

func _compute_safe_meteor_columns(center_x: float, step: float, count: int) -> Array[float]:
	var clamped_center := clampf(center_x, arena_min_x + 90.0, arena_max_x - 90.0)
	var columns: Array[float] = []
	if count == 2:
		var left_x := clampf(clamped_center - step, 96.0, arena_max_x - 240.0)
		var right_x := maxf(left_x + step * 1.85, clamped_center + step)
		right_x = clampf(right_x, 240.0, 1384.0)
		if right_x - left_x < 210.0:
			left_x = maxf(96.0, right_x - 240.0)
		columns = [left_x, right_x]
		return columns

	# 3 columns: preserve at least ~150px gap between beams even when player hugs a wall
	var mid_x := clampf(clamped_center, 270.0, 1210.0)
	columns = [
		clampf(mid_x - step, 92.0, mid_x - 145.0),
		mid_x,
		clampf(mid_x + step, mid_x + 145.0, 1388.0),
	]
	return columns

func get_max_active_fireballs_for_phase(phase_num: int = -1) -> int:
	var p := current_phase if phase_num < 0 else phase_num
	if p <= 4:
		return 10
	if p <= 7:
		return 14
	return 18

func _has_crowded_player_corridor(player_pos: Vector2, band_half_height: float = 54.0, max_band_count: int = 2) -> bool:
	var nearby_in_band := 0
	for fb in get_tree().get_nodes_in_group("dragon_fireballs"):
		if not is_instance_valid(fb) or not (fb is Node2D):
			continue
		var pos := (fb as Node2D).global_position
		if absf(pos.x - player_pos.x) <= 260.0 and absf(pos.y - player_pos.y) <= band_half_height:
			nearby_in_band += 1
			if nearby_in_band >= max_band_count:
				return true
	return false

func is_attack_telegraph_or_busy() -> bool:
	return _attack_subphase == 1 or _post_launch_busy_timer > 0.0

func _spawn_pattern_fireball(mode: int, dir: Vector2, start_pos: Vector2, params: Dictionary = {}) -> BulletBetrayalMegaFireball:
	if not MEGA_FIREBALL_SCENE or is_defeated:
		return null
	if get_active_fireball_count() >= get_max_active_fireballs_for_phase():
		return null

	var fb := MEGA_FIREBALL_SCENE.instantiate() as BulletBetrayalMegaFireball
	var parent_node: Node = projectiles_parent if (projectiles_parent and is_instance_valid(projectiles_parent)) else (get_parent() if get_parent() else get_tree().current_scene)
	parent_node.add_child(fb)
	var spd := float(params.get("speed", 212.0))
	fb.setup(dir, start_pos, spd, self)
	fb.level_min_x = -120.0
	fb.level_max_x = 1600.0
	fb.level_min_y = -140.0
	fb.level_max_y = 960.0
	fb.arena_bounce_min_x = 42.0
	fb.arena_bounce_max_x = 1438.0
	fb.arena_bounce_min_y = 40.0
	fb.arena_bounce_max_y = floor_surface_y - 6.0
	fb.configure_pattern(mode, params)
	firewave_launched.emit(fb)
	return fb

func _spawn_telegraphed_meteor(strike_x: float, delay: float, meteor_speed: float = 285.0) -> void:
	var warning := Node2D.new()
	warning.global_position = Vector2(strike_x, floor_surface_y - 2.0)
	warning.z_index = 1

	var beam_height: float = floor_surface_y - 30.0
	var beam := ColorRect.new()
	beam.offset_left = -14.0
	beam.offset_top = -beam_height
	beam.offset_right = 14.0
	beam.offset_bottom = 2.0
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beam.color = Color(1.0, 0.30, 0.08, 0.18)
	warning.add_child(beam)

	var core_line := ColorRect.new()
	core_line.offset_left = -2.0
	core_line.offset_top = -beam_height
	core_line.offset_right = 2.0
	core_line.offset_bottom = 0.0
	core_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	core_line.color = Color(1.0, 0.72, 0.24, 0.42)
	warning.add_child(core_line)

	var pad := ColorRect.new()
	pad.offset_left = -24.0
	pad.offset_top = -8.0
	pad.offset_right = 24.0
	pad.offset_bottom = 2.0
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.color = Color(1.0, 0.64, 0.16, 0.78)
	warning.add_child(pad)

	var tw := warning.create_tween().set_loops()
	tw.tween_property(pad, "color:a", 0.98, 0.14)
	tw.tween_property(pad, "color:a", 0.34, 0.14)

	var parent_node: Node = projectiles_parent if (projectiles_parent and is_instance_valid(projectiles_parent)) else get_parent()
	if parent_node:
		parent_node.add_child(warning)
	_telegraph_nodes.append(warning)

	var warning_id: int = warning.get_instance_id()
	_queue_delayed_event(delay, func():
		var w := instance_from_id(warning_id) as Node2D
		if is_instance_valid(w):
			_telegraph_nodes.erase(w)
			w.queue_free()
		_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.METEOR, Vector2(0.03 if strike_x < 740.0 else -0.03, 1.0), Vector2(strike_x, 34.0), {
			"speed": meteor_speed,
			"max_lifetime": 3.8
		})
	)

func _spawn_crossfire_portal(portal_pos: Vector2, fire_dir: Vector2, delay: float, projectile_speed: float = 210.0) -> void:
	var portal := Node2D.new()
	portal.global_position = portal_pos
	portal.z_index = 2

	var rift := ColorRect.new()
	rift.offset_left = -10.0
	rift.offset_top = -22.0
	rift.offset_right = 10.0
	rift.offset_bottom = 22.0
	rift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rift.color = Color(1.0, 0.46, 0.14, 0.70)
	portal.add_child(rift)

	var aim_trace := Line2D.new()
	aim_trace.width = 2.5
	aim_trace.default_color = Color(1.0, 0.68, 0.22, 0.44)
	aim_trace.points = PackedVector2Array([Vector2.ZERO, fire_dir.normalized() * 140.0])
	portal.add_child(aim_trace)

	var tw := portal.create_tween().set_loops()
	tw.tween_property(rift, "color:a", 0.95, 0.14)
	tw.tween_property(rift, "color:a", 0.38, 0.14)

	var parent_node: Node = projectiles_parent if (projectiles_parent and is_instance_valid(projectiles_parent)) else get_parent()
	if parent_node:
		parent_node.add_child(portal)
	_telegraph_nodes.append(portal)

	var portal_id: int = portal.get_instance_id()
	_queue_delayed_event(delay, func():
		var p := instance_from_id(portal_id) as Node2D
		if is_instance_valid(p):
			_telegraph_nodes.erase(p)
			p.queue_free()
		_spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, fire_dir, portal_pos, {"speed": projectile_speed})
	)

func trigger_hatchling_production(target_pos: Vector2, on_arrived: Callable) -> void:
	if is_defeated:
		return
	_roar_pose_timer = maxf(_roar_pose_timer, 0.30)

	var start_pos: Vector2 = hatchling_origin.global_position if hatchling_origin else global_position
	var orb := Node2D.new()
	orb.global_position = start_pos
	orb.z_index = 3

	var core := ColorRect.new()
	core.offset_left = -10.0
	core.offset_top = -10.0
	core.offset_right = 10.0
	core.offset_bottom = 10.0
	core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	core.color = Color(1.0, 0.72, 0.16, 0.95)
	orb.add_child(core)

	var ring := ColorRect.new()
	ring.offset_left = -16.0
	ring.offset_top = -16.0
	ring.offset_right = 16.0
	ring.offset_bottom = 16.0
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
		pos.y -= sin(t * PI) * 86.0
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
	if vulnerability_particles:
		vulnerability_particles.emitting = false
	if throat_particles:
		throat_particles.emitting = false

	_play_final_defeat_sequence()

func _play_final_defeat_sequence() -> void:
	if AudioManager:
		AudioManager.play_sfx("explosion")
		AudioManager.play_sfx("dragon_roar")
	if defeat_particles:
		defeat_particles.restart()
		defeat_particles.emitting = true

	if sprite:
		sprite.texture = _tex_hurt
		var base_pos := sprite.position
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(2.4, 2.4, 2.8, 1.0), 0.10)
		tw.tween_callback(func():
			if is_instance_valid(sprite):
				sprite.texture = _tex_defeat
		)
		tw.tween_property(sprite, "modulate", Color(1.0, 0.55, 0.45, 1.0), 0.14)
		for idx in range(5):
			var dx := -10.0 if (idx % 2 == 0) else 10.0
			tw.tween_property(sprite, "position", base_pos + Vector2(dx, float(idx) * 2.5), 0.07)
		tw.tween_property(self, "global_position", Vector2(global_position.x + 16.0, minf(floor_surface_y + 18.0, global_position.y + 190.0)), 0.52)
		tw.parallel().tween_property(sprite, "modulate:a", 0.0, 0.62)
		tw.parallel().tween_property(sprite, "scale", Vector2(0.95, 0.72), 0.52)
		tw.tween_callback(func():
			if defeat_particles:
				defeat_particles.emitting = false
			boss_defeated.emit()
		)
	else:
		boss_defeated.emit()

func clear_active_attacks() -> void:
	if throat_particles:
		throat_particles.emitting = false
	_clear_aim_telegraph()
	_post_launch_busy_timer = 0.0
	_recovery_reposition_timer = 0.0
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
		_state_timer = 1.40

func reset_for_revive() -> void:
	clear_active_attacks()
	if is_defeated:
		return
	var active_player := _get_active_player()
	if active_player and global_position.distance_to(active_player.global_position) < 330.0:
		global_position = _home_spawn_pos
	_velocity = Vector2.ZERO
	_state_timer = 1.40

func _on_armor_shield_area_entered(area: Area2D) -> void:
	if not area or is_defeated:
		return
	if area is BulletBetrayalBullet:
		if area.has_method("_impact_and_free"):
			area._impact_and_free()
		_hurt_pose_timer = 0.09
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
