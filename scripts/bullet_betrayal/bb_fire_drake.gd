class_name BulletBetrayalFireDrake
extends BulletBetrayalEnemySoldier

## World 4 Small Fire-Breathing Dragon ("Fire Drake") for Bullet Betrayal Stage 16.
## Replaces continuous fire-breath beams with a telegraphed projectile fireball attack:
## - Inherits 1-hit bullet kill, hurtbox layer 16, group "enemies", cliff-edge patrol, and ambush support.
## - Cycles cleanly: IDLE -> WINDUP (locked facing, visual glow) -> fires 1 fireball + SFX -> COOLDOWN.
## - Never spawns ordinary enemy bullets, never harms fellow dragons, and prevents fireball spam.

signal attack_windup_started
signal fireball_launched(fireball: Area2D)
signal attack_cooldown_ended

enum AttackState {
	IDLE,
	WINDUP,
	COOLDOWN,
}

const DRAGON_FIREBALL_SCENE: PackedScene = preload("res://scenes/bullet_betrayal/bb_dragon_fireball.tscn")

@export_group("Fireball Attack")
@export var windup_duration: float = 0.55
@export var cooldown_duration: float = 1.65
@export var fireball_speed: float = 255.0
@export var initial_facing: int = -1
@export var detection_vertical_range: float = 130.0
@export var min_refire_clearance: float = 160.0
@export var pit_kill_y: float = 520.0
@export var is_alpha_matriarch: bool = false

var attack_state: AttackState = AttackState.IDLE
var _attack_timer: float = 0.0
var _cooldown_timer: float = 0.85
var _launch_pose_timer: float = 0.0
var _launch_flash_timer: float = 0.0
var _pulse_time: float = 0.0
var _active_fireball: Area2D = null

var _tex_drake_idle: Texture2D = preload("res://assets/sprites/bb_drake_idle.png")
var _tex_drake_walk1: Texture2D = preload("res://assets/sprites/bb_drake_walk_1.png")
var _tex_drake_walk2: Texture2D = preload("res://assets/sprites/bb_drake_walk_2.png")
var _tex_drake_inhale: Texture2D = preload("res://assets/sprites/bb_drake_inhale.png")
var _tex_drake_breath: Texture2D = preload("res://assets/sprites/bb_drake_breath.png")

@onready var mouth_anchor: Marker2D = $MouthAnchor
@onready var charge_particles: CPUParticles2D = $MouthAnchor/ChargeParticles
@onready var charge_glow: ColorRect = $ChargeGlow
@onready var launch_flash: ColorRect = $LaunchFlash

func _ready() -> void:
	super._ready()
	add_to_group("fire_drakes")
	can_shoot = false
	play_ambush_sfx = false
	play_hit_sfx = false
	_tex_idle = _tex_drake_idle
	_tex_run1 = _tex_drake_walk1
	_tex_run2 = _tex_drake_walk2

	facing_direction = -1 if initial_facing <= 0 else 1
	if is_alpha_matriarch:
		scale = Vector2(1.16, 1.16)
		if sprite:
			sprite.modulate = Color(1.18, 0.86, 0.84, 1.0)

	_clear_attack_fx()
	_cooldown_timer = randf_range(0.55, 0.95)
	_update_facing()
	_apply_pose_visuals()

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if is_dormant:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0

	if global_position.y > pit_kill_y:
		take_hit(current_health)
		return

	_pulse_time += delta * 24.0
	if _launch_flash_timer > 0.0:
		_launch_flash_timer = maxf(0.0, _launch_flash_timer - delta)
		if _launch_flash_timer <= 0.0 and launch_flash:
			launch_flash.visible = false

	var player := _get_active_player()
	var player_alive: bool = (player != null and player.get("is_alive") == true)

	match attack_state:
		AttackState.IDLE:
			_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
			if is_ambush and has_ambushed:
				if _ambush_step_timer > 0.0:
					_ambush_step_timer = maxf(0.0, _ambush_step_timer - delta)
					velocity.x = facing_direction * 75.0
				else:
					velocity.x = 0.0
					if player_alive:
						_face_player(player)
				if player_alive and _ambush_step_timer <= 0.0 and _can_start_windup() and _check_player_detection(player):
					_enter_windup(player)
			else:
				var sees_player: bool = player_alive and _check_player_detection(player)
				if sees_player:
					_face_player(player)
					velocity.x = 0.0
					if _can_start_windup():
						_enter_windup(player)
				else:
					_patrol(delta)
		AttackState.WINDUP:
			# Facing locks when wind-up starts so dodging or leaping past the drake remains fair.
			velocity.x = 0.0
			_attack_timer -= delta
			if charge_glow:
				var pulse := 0.5 + 0.5 * sin(_pulse_time * 1.4)
				charge_glow.visible = true
				charge_glow.color = Color(1.0, 0.58 + 0.30 * pulse, 0.14, 0.45 + 0.38 * pulse)
			if _attack_timer <= 0.0:
				_launch_fireball()
		AttackState.COOLDOWN:
			velocity.x = 0.0
			if _launch_pose_timer > 0.0:
				_launch_pose_timer = maxf(0.0, _launch_pose_timer - delta)
				if _launch_pose_timer <= 0.0:
					_apply_pose_visuals()
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				attack_state = AttackState.IDLE
				_cooldown_timer = 0.25
				_apply_pose_visuals()
				attack_cooldown_ended.emit()

	move_and_slide()
	if attack_state == AttackState.IDLE:
		_update_animation(delta)

func _can_start_windup() -> bool:
	if attack_state != AttackState.IDLE or _cooldown_timer > 0.0:
		return false
	return not _has_close_active_fireball()

func _has_close_active_fireball() -> bool:
	if _active_fireball == null or not is_instance_valid(_active_fireball):
		_active_fireball = null
		return false
	if _active_fireball._has_impacted:
		return false
	return _active_fireball.global_position.distance_to(global_position) < min_refire_clearance

func _check_player_detection(player: Node2D) -> bool:
	var diff: Vector2 = player.global_position - global_position
	return absf(diff.x) <= detection_range and absf(diff.y) <= detection_vertical_range

func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction > 0)
	if mouth_anchor:
		mouth_anchor.position.x = 16.0 * facing_direction
	if muzzle_pos:
		muzzle_pos.position.x = 18.0 * facing_direction
	if charge_glow:
		charge_glow.position.x = -21.0 if facing_direction < 0 else 15.0
	if launch_flash:
		launch_flash.position.x = -23.0 if facing_direction < 0 else 13.0
	if charge_particles:
		charge_particles.direction = Vector2(facing_direction, 0.0)
	if ledge_check:
		ledge_check.position.x = 14.0 * facing_direction

func _enter_windup(player: Node2D = null) -> void:
	if is_dead or is_dormant:
		return
	if player:
		_face_player(player)
	attack_state = AttackState.WINDUP
	_attack_timer = maxf(0.20, windup_duration)
	_launch_pose_timer = 0.0
	if charge_glow:
		charge_glow.visible = true
	if launch_flash:
		launch_flash.visible = false
	if charge_particles:
		charge_particles.restart()
		charge_particles.emitting = true
	_apply_pose_visuals()
	attack_windup_started.emit()

func _launch_fireball() -> void:
	if is_dead or is_dormant:
		return
	if charge_glow:
		charge_glow.visible = false
	if charge_particles:
		charge_particles.emitting = false

	var parent_node := get_parent()
	var spawned_fireball: Area2D = null
	if parent_node and DRAGON_FIREBALL_SCENE:
		spawned_fireball = DRAGON_FIREBALL_SCENE.instantiate() as Area2D
		var spawn_pos: Vector2 = mouth_anchor.global_position if mouth_anchor else (global_position + Vector2(16.0 * facing_direction, -2.0))
		parent_node.add_child(spawned_fireball)
		spawned_fireball.setup(Vector2(facing_direction, 0.0), spawn_pos, fireball_speed, self)
		_active_fireball = spawned_fireball

	if launch_flash:
		launch_flash.visible = true
		_launch_flash_timer = 0.07

	if AudioManager:
		AudioManager.play_sfx("fireball")

	attack_state = AttackState.COOLDOWN
	_attack_timer = maxf(0.75, cooldown_duration)
	_launch_pose_timer = 0.16
	_apply_pose_visuals()
	fireball_launched.emit(spawned_fireball)

func _clear_attack_fx() -> void:
	_launch_pose_timer = 0.0
	_launch_flash_timer = 0.0
	if charge_glow:
		charge_glow.visible = false
	if launch_flash:
		launch_flash.visible = false
	if charge_particles:
		charge_particles.emitting = false

func _apply_pose_visuals() -> void:
	if not sprite:
		return
	match attack_state:
		AttackState.IDLE:
			sprite.texture = _tex_drake_idle
			sprite.modulate = Color(1.18, 0.86, 0.84, 1.0) if is_alpha_matriarch else Color.WHITE
		AttackState.WINDUP:
			sprite.texture = _tex_drake_inhale
			sprite.modulate = Color(1.28, 0.90, 0.72, 1.0)
		AttackState.COOLDOWN:
			if _launch_pose_timer > 0.0:
				sprite.texture = _tex_drake_breath
				sprite.modulate = Color(1.18, 0.94, 0.86, 1.0)
			else:
				sprite.texture = _tex_drake_idle
				sprite.modulate = Color(1.18, 0.86, 0.84, 1.0) if is_alpha_matriarch else Color.WHITE

func _update_animation(delta: float) -> void:
	if not sprite or attack_state != AttackState.IDLE:
		return
	if absf(velocity.x) > 10.0:
		_anim_timer += delta
		if _anim_timer >= 0.16:
			_anim_timer = 0.0
			_run_frame = 2 if _run_frame == 1 else 1
			sprite.texture = _tex_drake_walk2 if _run_frame == 2 else _tex_drake_walk1
	else:
		sprite.texture = _tex_drake_idle

func _aim_and_fire(_player: Node2D, _delta: float) -> void:
	pass

func _spawn_bullet() -> void:
	pass

func trigger_ambush(active_player: Node2D = null) -> void:
	if not is_dormant or is_dead or has_ambushed:
		return
	attack_state = AttackState.IDLE
	_attack_timer = 0.0
	_clear_attack_fx()
	super.trigger_ambush(active_player)
	_cooldown_timer = 0.85
	_apply_pose_visuals()

func take_hit(damage: int = 1) -> void:
	_clear_attack_fx()
	attack_state = AttackState.IDLE
	_attack_timer = 0.0
	super.take_hit(damage)

func extinguish_and_cool_down() -> void:
	_clear_attack_fx()
	attack_state = AttackState.IDLE
	_attack_timer = 0.0
	_cooldown_timer = 0.85
	_apply_pose_visuals()

func reset() -> void:
	_clear_attack_fx()
	attack_state = AttackState.IDLE
	_attack_timer = 0.0
	_cooldown_timer = randf_range(0.55, 0.95)
	if _active_fireball and is_instance_valid(_active_fireball):
		_active_fireball.cleanup_immediately()
	_active_fireball = null
	super.reset()
	facing_direction = -1 if initial_facing <= 0 else 1
	_update_facing()
	_apply_pose_visuals()
