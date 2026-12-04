class_name BulletBetrayalMegaDrake
extends BulletBetrayalFireDrake

## Stage 20 Mini-Dragon reusing the canonical Stages 16-19 Fire Drake identity.
## Strictly 1-hit killable by normal bullets ONLY (Hurtbox mask 129 ignores Slayer Layer 1024).
## Uses matching 40x30 sprites, proportions, and fireballs within Stage 20's expanded arena.

var arena_controller: Node = null

func _ready() -> void:
	is_alpha_matriarch = false
	max_health = 1
	pit_kill_y = 960.0
	detection_range = 880.0
	detection_vertical_range = 175.0
	patrol_speed = 48.0
	patrol_distance = 18.0
	windup_duration = 0.72
	cooldown_duration = 2.05
	fireball_speed = 212.0
	min_refire_clearance = 230.0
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

func _launch_fireball() -> void:
	if is_dead or is_dormant:
		return

	_clear_attack_fx()
	var spawned_fireball: Area2D = null
	if DRAGON_FIREBALL_SCENE:
		spawned_fireball = DRAGON_FIREBALL_SCENE.instantiate() as Area2D
		var parent_node: Node = get_parent().get_parent() if get_parent() and get_parent().get_parent() else get_tree().current_scene
		if not parent_node:
			parent_node = get_parent()
		var spawn_pos: Vector2 = mouth_anchor.global_position if mouth_anchor else (global_position + Vector2(16.0 * facing_direction, -2.0))
		parent_node.add_child(spawned_fireball)
		spawned_fireball.setup(Vector2(facing_direction, 0.0), spawn_pos, fireball_speed, self)
		if "level_min_x" in spawned_fireball:
			spawned_fireball.level_min_x = -80.0
		if "level_max_x" in spawned_fireball:
			spawned_fireball.level_max_x = 1580.0
		if "level_min_y" in spawned_fireball:
			spawned_fireball.level_min_y = -120.0
		if "level_max_y" in spawned_fireball:
			spawned_fireball.level_max_y = 960.0
		_active_fireball = spawned_fireball

	if launch_flash:
		launch_flash.visible = true
		_launch_flash_timer = 0.08

	if AudioManager:
		AudioManager.play_sfx("fireball")

	if arena_controller and is_instance_valid(arena_controller) and arena_controller.has_method("notify_drake_fired"):
		arena_controller.call("notify_drake_fired")

	attack_state = AttackState.COOLDOWN
	_attack_timer = maxf(1.10, cooldown_duration)
	_launch_pose_timer = 0.18
	_apply_pose_visuals()
	fireball_launched.emit(spawned_fireball)

func _on_hurtbox_body_entered(body: Node2D) -> void:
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
