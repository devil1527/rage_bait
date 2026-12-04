class_name BulletBetrayalGiantDragon
extends Node2D

## Giant Final Dragon Archon for Bullet Betrayal Stage 20: THE LAST INFERNO.
## Perched on the East Sanctum Dais (feet anchored at floor top_y = 410).
## - Phase 1 (0..9 mini-dragons defeated): Protected by Obsidian Magma Shield; normal bullets
##   clang off harmlessly (0 damage).
## - Phase 2 (10/10 mini-dragons defeated): Shield shatters, chest core turns glowing cyan,
##   and the exposed GiantDragonHurtbox (Layer 4096, mask 1024) becomes vulnerable strictly
##   to the 11th Special Slayer Bullet. Alternates telegraphed Great-Fireballs & Ashfall Cinders.

signal shield_broken
signal normal_bullet_deflected
signal attack_telegraph_started(attack_name: String)
signal firewave_launched(fireball: Area2D)
signal boss_defeated

enum BossState {
	PHASE_1_SHIELDED,
	AWAKENING,
	PHASE_2_ACTIVE,
	DEFEATING,
	DEFEATED,
}

const MEGA_FIREBALL_SCENE: PackedScene = preload("res://scenes/bullet_betrayal/bb_mega_fireball.tscn")

var _tex_idle: Texture2D = preload("res://assets/sprites/bb_infernal_boss_idle.png")
var _tex_charge: Texture2D = preload("res://assets/sprites/bb_infernal_boss_charge.png")
var _tex_roar: Texture2D = preload("res://assets/sprites/bb_infernal_boss_roar.png")
var _tex_defeat: Texture2D = preload("res://assets/sprites/bb_infernal_boss_defeat.png")

@export var max_health: int = 1
@export var attack_cooldown_duration: float = 2.45
@export var windup_duration: float = 0.85

var current_health: int = 1
var is_shield_broken: bool = false
var is_defeated: bool = false
var state: BossState = BossState.PHASE_1_SHIELDED

var _state_timer: float = 0.0
var _attack_index: int = 0
var _pulse_time: float = 0.0
var _attack_subphase: int = 0 # 0=idle/cd, 1=windup
var _cinder_nodes: Array[Node2D] = []
var _milestone_roar_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var shield_barrier_visual: ColorRect = $ShieldBarrierVisual
@onready var shield_core_halo: ColorRect = $ShieldCoreHalo
@onready var hurtbox: Area2D = $GiantDragonHurtbox
@onready var hurtbox_col: CollisionShape2D = $GiantDragonHurtbox/CollisionShape2D
@onready var armor_collider: StaticBody2D = $BossScaleCollider
@onready var normal_bullet_sensor: Area2D = $NormalBulletSensor
@onready var mouth_anchor: Marker2D = $MouthAnchor
@onready var throat_glow: ColorRect = $ThroatGlow
@onready var defeat_particles: CPUParticles2D = $DefeatParticles

func _ready() -> void:
	add_to_group("giant_boss")
	current_health = max_health
	is_shield_broken = false
	is_defeated = false
	state = BossState.PHASE_1_SHIELDED
	_attack_subphase = 0
	_state_timer = 0.0

	if sprite:
		sprite.texture = _tex_idle
		sprite.position = Vector2(0.0, -118.0)
		sprite.modulate = Color.WHITE
		sprite.scale = Vector2.ONE
		sprite.rotation = 0.0

	if hurtbox:
		hurtbox.collision_layer = 4096
		hurtbox.collision_mask = 1024
		hurtbox.monitoring = false
		hurtbox.set_deferred("monitorable", false)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", true)

	if armor_collider:
		armor_collider.add_to_group("boss_armor_collider")
		armor_collider.collision_layer = 2
		armor_collider.collision_mask = 0

	if normal_bullet_sensor and not normal_bullet_sensor.area_entered.is_connected(_on_normal_bullet_sensor_area_entered):
		normal_bullet_sensor.area_entered.connect(_on_normal_bullet_sensor_area_entered)

	if shield_barrier_visual:
		shield_barrier_visual.visible = true
	if shield_core_halo:
		shield_core_halo.visible = false
	if throat_glow:
		throat_glow.visible = false
	if defeat_particles:
		defeat_particles.emitting = false

func _physics_process(delta: float) -> void:
	_pulse_time += delta * 5.0
	if is_defeated:
		return

	if _milestone_roar_timer > 0.0:
		_milestone_roar_timer = maxf(0.0, _milestone_roar_timer - delta)
		if _milestone_roar_timer <= 0.0 and sprite and state == BossState.PHASE_1_SHIELDED:
			sprite.texture = _tex_idle

	if shield_barrier_visual and shield_barrier_visual.visible:
		var pulse := 0.5 + 0.5 * sin(_pulse_time)
		shield_barrier_visual.color = Color(1.0, 0.52 + 0.28 * pulse, 0.14, 0.72 + 0.24 * pulse)

	if shield_core_halo and shield_core_halo.visible:
		var cpulse := 0.5 + 0.5 * sin(_pulse_time * 2.2)
		shield_core_halo.color = Color(0.24, 0.92 + 0.08 * cpulse, 1.0, 0.12 + 0.14 * cpulse)

	# Gentle imposing breathing motion when idle
	if sprite and state in [BossState.PHASE_1_SHIELDED, BossState.PHASE_2_ACTIVE] and _attack_subphase == 0:
		sprite.position.y = -118.0 + sin(_pulse_time * 0.65) * 2.5

	match state:
		BossState.AWAKENING:
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = BossState.PHASE_2_ACTIVE
				_attack_subphase = 0
				_state_timer = 1.35
				if sprite:
					sprite.texture = _tex_idle
		BossState.PHASE_2_ACTIVE:
			_process_phase_2_combat(delta)

func _process_phase_2_combat(delta: float) -> void:
	var active_player := _get_active_player()
	if not active_player or not ("is_alive" in active_player and active_player.is_alive):
		if throat_glow:
			throat_glow.visible = false
		_attack_subphase = 0
		return

	_state_timer -= delta
	if _attack_subphase == 0:
		if _state_timer <= 0.0:
			_start_next_boss_attack()
	elif _attack_subphase == 1:
		if throat_glow and throat_glow.visible:
			var t_pulse := 0.5 + 0.5 * sin(_pulse_time * 3.0)
			throat_glow.color = Color(1.0, 0.58 + 0.34 * t_pulse, 0.14, 0.50 + 0.40 * t_pulse)
		if _state_timer <= 0.0:
			_execute_boss_attack()

func _start_next_boss_attack() -> void:
	_attack_subphase = 1
	_state_timer = windup_duration
	if sprite:
		sprite.texture = _tex_charge
	if throat_glow:
		throat_glow.visible = true
	var mode_name := "firewave" if (_attack_index % 2 == 0) else "cinder_rain"
	attack_telegraph_started.emit(mode_name)

func _execute_boss_attack() -> void:
	if throat_glow:
		throat_glow.visible = false
	if sprite:
		sprite.texture = _tex_roar

	if _attack_index % 2 == 0:
		_launch_archon_firewave()
	else:
		_spawn_cinder_rain_volley()

	_attack_index += 1
	_attack_subphase = 0
	_state_timer = attack_cooldown_duration
	get_tree().create_timer(0.24).timeout.connect(func():
		if is_instance_valid(self) and not is_defeated and state == BossState.PHASE_2_ACTIVE and _attack_subphase == 0 and sprite:
			sprite.texture = _tex_idle
	)

func _launch_archon_firewave() -> void:
	if not MEGA_FIREBALL_SCENE:
		return
	var fb := MEGA_FIREBALL_SCENE.instantiate() as Area2D
	var parent_node: Node = get_parent() if get_parent() else get_tree().current_scene
	var start_pos: Vector2 = mouth_anchor.global_position if mouth_anchor else Vector2(global_position.x - 145.0, global_position.y - 29.0)
	parent_node.add_child(fb)
	fb.setup(Vector2.LEFT, start_pos, 245.0, self)
	if "level_min_x" in fb:
		fb.level_min_x = -80.0
	if "level_max_x" in fb:
		fb.level_max_x = 1440.0
	if AudioManager:
		AudioManager.play_sfx("fireball")
	firewave_launched.emit(fb)

func _spawn_cinder_rain_volley() -> void:
	var player := _get_active_player()
	var target_x: float = clampf(player.global_position.x if player else 480.0, 140.0, 860.0)
	var parent_node: Node = get_parent() if get_parent() else get_tree().current_scene
	for offset_x in [-75.0, 120.0]:
		var strike_x: float = clampf(target_x + offset_x, 90.0, 895.0)
		var strike := _create_cinder_telegraph(strike_x)
		parent_node.add_child(strike)
		_cinder_nodes.append(strike)

func _create_cinder_telegraph(target_x: float) -> Node2D:
	var root := Node2D.new()
	root.global_position = Vector2(target_x, 410.0)
	root.z_index = 2

	var pad := ColorRect.new()
	pad.offset_left = -24.0
	pad.offset_top = -8.0
	pad.offset_right = 24.0
	pad.offset_bottom = 2.0
	pad.color = Color(1.0, 0.36, 0.12, 0.82)
	root.add_child(pad)

	var orb := ColorRect.new()
	orb.offset_left = -10.0
	orb.offset_top = -360.0
	orb.offset_right = 10.0
	orb.offset_bottom = -340.0
	orb.color = Color(1.0, 0.72, 0.18, 0.95)
	root.add_child(orb)

	var area := Area2D.new()
	area.collision_layer = 4
	area.collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 22)
	col.shape = shape
	col.position = Vector2(0, -14)
	area.add_child(col)
	area.monitoring = false
	root.add_child(area)

	area.body_entered.connect(func(body: Node2D):
		if body and body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(1)
	)

	var tw := root.create_tween()
	tw.tween_property(pad, "color:a", 0.35, 0.16)
	tw.tween_property(pad, "color:a", 0.92, 0.16)
	tw.tween_property(pad, "color:a", 0.35, 0.16)
	tw.tween_property(pad, "color:a", 0.96, 0.16)
	tw.tween_property(orb, "position:y", 342.0, 0.34)
	tw.tween_callback(func():
		if is_instance_valid(area):
			area.monitoring = true
	)
	tw.tween_interval(0.14)
	tw.tween_callback(func():
		if is_instance_valid(root):
			_cinder_nodes.erase(root)
			root.queue_free()
	)
	return root

func trigger_milestone_roar() -> void:
	if is_shield_broken or is_defeated:
		return
	_milestone_roar_timer = 0.7
	if sprite:
		sprite.texture = _tex_roar
	if AudioManager:
		AudioManager.play_sfx("dragon_roar")

func break_shield() -> void:
	if is_shield_broken or is_defeated:
		return
	is_shield_broken = true
	state = BossState.AWAKENING
	_state_timer = 0.85
	_attack_subphase = 0

	if shield_barrier_visual:
		shield_barrier_visual.visible = false
	if shield_core_halo:
		shield_core_halo.visible = true
	if hurtbox:
		hurtbox.monitoring = true
		hurtbox.set_deferred("monitorable", true)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", false)
	if sprite:
		sprite.texture = _tex_roar

	if AudioManager:
		AudioManager.play_sfx("dragon_roar")
	shield_broken.emit()

func take_hit(_damage: int = 1) -> void:
	# Strictly ignore standard take_hit calls from normal bullets!
	normal_bullet_deflected.emit()

func take_slayer_hit(damage: int = 1) -> void:
	if not is_shield_broken or is_defeated or damage <= 0:
		return
	current_health = clampi(current_health - damage, 0, max_health)
	if current_health > 0:
		return

	is_defeated = true
	state = BossState.DEFEATING
	_attack_subphase = 0
	clear_active_attacks()

	if hurtbox:
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", true)
	if armor_collider:
		armor_collider.collision_layer = 0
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
			var dx := -10.0 if (idx % 2 == 0) else 10.0
			tw.tween_property(sprite, "position", base_pos + Vector2(dx, -3.0 + float(idx) * 2.5), 0.08)
		tw.tween_property(sprite, "modulate", Color(1.0, 0.9, 0.7, 1.0), 0.08)
		tw.parallel().tween_property(sprite, "position", base_pos + Vector2(4.0, 32.0), 0.55)
		tw.parallel().tween_property(sprite, "scale", Vector2(1.06, 0.78), 0.55)
		tw.parallel().tween_property(sprite, "modulate:a", 0.0, 0.75)
		tw.tween_callback(func():
			state = BossState.DEFEATED
			if defeat_particles:
				defeat_particles.emitting = false
			boss_defeated.emit()
		)
	else:
		state = BossState.DEFEATED
		boss_defeated.emit()

func clear_active_attacks() -> void:
	if throat_glow:
		throat_glow.visible = false
	for cinder in _cinder_nodes:
		if is_instance_valid(cinder):
			cinder.queue_free()
	_cinder_nodes.clear()
	_attack_subphase = 0
	if is_shield_broken and not is_defeated:
		_state_timer = 1.45

func _on_normal_bullet_sensor_area_entered(area: Area2D) -> void:
	if not area or is_defeated:
		return
	if area is BulletBetrayalBullet:
		if shield_barrier_visual:
			var orig_alpha := shield_barrier_visual.color.a
			shield_barrier_visual.color = Color(1.0, 0.85, 0.35, 0.78)
			get_tree().create_timer(0.09).timeout.connect(func():
				if is_instance_valid(shield_barrier_visual):
					shield_barrier_visual.color.a = orig_alpha
			)
		normal_bullet_deflected.emit()

func _get_active_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0] as Node2D
	return null
