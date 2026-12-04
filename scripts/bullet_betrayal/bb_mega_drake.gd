class_name BulletBetrayalMegaDrake
extends BulletBetrayalFireDrake

## 5x Native Pixel-Art Mini Dragon for Bullet Betrayal Stage 20: THE LAST INFERNO.
## Strictly 1-hit killable by normal bullets ONLY (Hurtbox mask 129 ignores Slayer Layer 1024).
## Launches fair, crisp 120x80 Mega-Fireballs with a coordinated arena stagger and clear inhale glow.

const MEGA_FIREBALL_SCENE: PackedScene = preload("res://scenes/bullet_betrayal/bb_mega_fireball.tscn")

var _tex_mega_idle: Texture2D = preload("res://assets/sprites/bb_mega_drake_idle.png")
var _tex_mega_walk1: Texture2D = preload("res://assets/sprites/bb_mega_drake_walk_1.png")
var _tex_mega_walk2: Texture2D = preload("res://assets/sprites/bb_mega_drake_walk_2.png")
var _tex_mega_inhale: Texture2D = preload("res://assets/sprites/bb_mega_drake_inhale.png")
var _tex_mega_breath: Texture2D = preload("res://assets/sprites/bb_mega_drake_breath.png")

var arena_controller: Node = null

func _ready() -> void:
	_tex_drake_idle = _tex_mega_idle
	_tex_drake_walk1 = _tex_mega_walk1
	_tex_drake_walk2 = _tex_mega_walk2
	_tex_drake_inhale = _tex_mega_inhale
	_tex_drake_breath = _tex_mega_breath
	is_alpha_matriarch = false
	max_health = 1
	detection_range = 920.0
	detection_vertical_range = 175.0
	patrol_speed = 42.0
	patrol_distance = 14.0
	windup_duration = 0.62
	cooldown_duration = 1.90
	fireball_speed = 250.0
	min_refire_clearance = 250.0
	super._ready()
	add_to_group("mega_drakes")
	scale = Vector2.ONE
	_cooldown_timer = randf_range(0.45, 0.75)
	_update_facing()
	_apply_pose_visuals()

func _can_start_windup() -> bool:
	if not super._can_start_windup():
		return false
	if arena_controller and is_instance_valid(arena_controller) and arena_controller.has_method("can_drake_start_windup"):
		return bool(arena_controller.call("can_drake_start_windup", self))
	return true

func _enter_windup(player: Node2D = null) -> void:
	if arena_controller and is_instance_valid(arena_controller) and arena_controller.has_method("notify_drake_windup_started"):
		arena_controller.call("notify_drake_windup_started", self)
	super._enter_windup(player)

func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction > 0)
	if mouth_anchor:
		mouth_anchor.position.x = 84.0 * facing_direction
		mouth_anchor.position.y = 33.0
	if muzzle_pos:
		muzzle_pos.position.x = 86.0 * facing_direction
		muzzle_pos.position.y = 33.0
	if charge_glow:
		charge_glow.position = Vector2(-94.0, 24.0) if facing_direction < 0 else Vector2(74.0, 24.0)
	if launch_flash:
		launch_flash.position = Vector2(-100.0, 18.0) if facing_direction < 0 else Vector2(72.0, 18.0)
	if charge_particles:
		charge_particles.direction = Vector2(facing_direction, 0.0)
	if ledge_check:
		ledge_check.position = Vector2(54.0 * facing_direction, 58.0)

func _launch_fireball() -> void:
	if is_dead or is_dormant:
		return

	_clear_attack_fx()
	var spawned_fireball: Area2D = null
	if MEGA_FIREBALL_SCENE:
		spawned_fireball = MEGA_FIREBALL_SCENE.instantiate() as Area2D
		var parent_node: Node = get_parent().get_parent() if get_parent() and get_parent().get_parent() else get_tree().current_scene
		if not parent_node:
			parent_node = get_parent()
		var spawn_pos: Vector2 = mouth_anchor.global_position if mouth_anchor else (global_position + Vector2(84.0 * facing_direction, 29.0))
		parent_node.add_child(spawned_fireball)
		spawned_fireball.setup(Vector2(facing_direction, 0.0), spawn_pos, fireball_speed, self)
		if "level_min_x" in spawned_fireball:
			spawned_fireball.level_min_x = -80.0
		if "level_max_x" in spawned_fireball:
			spawned_fireball.level_max_x = 1440.0
		_active_fireball = spawned_fireball

	if launch_flash:
		launch_flash.visible = true
		_launch_flash_timer = 0.08

	if AudioManager:
		AudioManager.play_sfx("fireball")

	attack_state = AttackState.COOLDOWN
	_attack_timer = maxf(0.90, cooldown_duration)
	_launch_pose_timer = 0.18
	_apply_pose_visuals()
	fireball_launched.emit(spawned_fireball)

func _on_hurtbox_body_entered(body: Node2D) -> void:
	# Reject SlayerBullet cleanly if somehow queried
	if body is BulletBetrayalSlayerBullet:
		return
	super._on_hurtbox_body_entered(body)

func reset_for_revive() -> void:
	extinguish_and_cool_down()
	if _active_fireball and is_instance_valid(_active_fireball):
		if _active_fireball.has_method("cleanup_immediately"):
			_active_fireball.cleanup_immediately()
		else:
			_active_fireball.queue_free()
	_active_fireball = null
	_cooldown_timer = randf_range(0.85, 1.25)
