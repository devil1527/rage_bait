class_name NinjaLevel10Boss
extends NinjaNightmareLevelBase

## World 2 Final Boss stage controller (Stage 10: Dragon's Wrath).
## Coordinates:
## - Single 1-Shuriken pickup/recovery loop (zero automatic regen, zero duplicate drops)
## - Boss-specific rewarded revive: restores strictly 1 Shuriken while preserving boss HP
## - 10-segment Dragon Ninja health bar inside HUD
## - World 2 Bamboo Shrine clear celebration upon boss defeat (no World 3 stage started)

const PICKUP_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_shuriken_pickup.tscn")
const MIN_DROP_DIST_FROM_PLAYER: float = 210.0
const PICKUP_BARRIER_PAD: float = 22.0

@export var arena_floor_y: float = 412.0
@export var arena_left_x: float = 42.0
@export var arena_right_x: float = 918.0

var boss: NinjaBossDragonNinja = null
var last_drop_target_x: float = 0.0
var _softlock_grace_timer: float = 0.0
var _boss_victory_triggered: bool = false
var _shake_timer: float = 0.0
var _shake_strength: float = 0.0


func _ready() -> void:
	super._ready()
	if player:
		player.initial_shuriken_count = 1
		player.max_shuriken_ammo = 1
		player.allow_shuriken_recovery = true
		player.arena_floor_y = arena_floor_y
		player.arena_left_x = arena_left_x
		player.arena_right_x = arena_right_x
		player.shuriken_ammo = 1
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.limit_left = 0
			cam.limit_right = 960
			cam.limit_top = -110
			cam.limit_bottom = 540
		player.shuriken_ammo_updated.emit(player.shuriken_ammo, player.max_shuriken_ammo)

	if enemies_container:
		for c in enemies_container.get_children():
			if c is NinjaBossDragonNinja:
				boss = c
				break

	if boss:
		total_enemies = 1
		if not boss.boss_health_changed.is_connected(_on_boss_health_changed):
			boss.boss_health_changed.connect(_on_boss_health_changed)
		if not boss.boss_hit_drop_requested.is_connected(_on_boss_hit_drop_requested):
			boss.boss_hit_drop_requested.connect(_on_boss_hit_drop_requested)
		if not boss.boss_defeated.is_connected(_on_boss_defeated):
			boss.boss_defeated.connect(_on_boss_defeated)

	if hud:
		hud.set_boss_mode(true)
		hud.setup_boss_health_bar("DRAGON NINJA", 10)
		hud.update_shurikens(1, 1)
		hud.update_targets(0, 1)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_update_camera_shake(delta)
	if level_completed or _boss_victory_triggered or not boss or boss.is_dead or not player or not player.is_alive:
		_softlock_grace_timer = 0.0
		return

	# Mathematical anti-softlock safeguard: if ammo==0, zero player shurikens in flight,
	# and zero pickups exist in arena for >0.45s, drop 1 recovery Shuriken safely on open ground away from player.
	if player.shuriken_ammo <= 0 and get_active_shuriken_projectiles_count() == 0 and get_active_pickup_count() == 0:
		_softlock_grace_timer += delta
		if _softlock_grace_timer >= 0.45:
			_softlock_grace_timer = 0.0
			var desired_x := boss.global_position.x if (boss and is_instance_valid(boss)) else (player.global_position.x + 220.0)
			var safe_x := NinjaShurikenPickup.resolve_safe_arena_x(
				get_tree(), desired_x, player.global_position.x,
				arena_left_x, arena_right_x, MIN_DROP_DIST_FROM_PLAYER, PICKUP_BARRIER_PAD
			)
			last_drop_target_x = safe_x
			_spawn_shuriken_pickup(Vector2(safe_x, arena_floor_y - 38.0), Vector2(0.0, -90.0))
	else:
		_softlock_grace_timer = 0.0


func get_active_shuriken_projectiles_count() -> int:
	var tree := get_tree()
	return tree.get_nodes_in_group("nn_player_projectiles").size() if tree else 0


func get_active_pickup_count() -> int:
	var tree := get_tree()
	return tree.get_nodes_in_group("nn_shuriken_pickups").size() if tree else 0


func _clear_active_pickups() -> void:
	var tree := get_tree()
	if not tree:
		return
	for pk in tree.get_nodes_in_group("nn_shuriken_pickups"):
		if is_instance_valid(pk):
			pk.queue_free()


func _spawn_shuriken_pickup(origin: Vector2, initial_vel: Vector2) -> void:
	if not PICKUP_SCENE:
		return
	call_deferred("_add_shuriken_pickup_deferred", origin, initial_vel)


func _add_shuriken_pickup_deferred(origin: Vector2, initial_vel: Vector2) -> void:
	if _boss_victory_triggered or not is_inside_tree() or not PICKUP_SCENE:
		return
	if get_active_pickup_count() > 0:
		return
	var pk := PICKUP_SCENE.instantiate() as Area2D
	if not pk:
		return
	add_child(pk)
	if pk.has_method("setup"):
		pk.setup(origin, initial_vel, arena_floor_y, arena_left_x, arena_right_x)


func _on_boss_health_changed(current_hp: int, max_hp: int) -> void:
	if hud:
		hud.update_boss_health(current_hp, max_hp)


func _trigger_micro_shake(strength: float, duration: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_timer = maxf(_shake_timer, duration)


func _update_camera_shake(delta: float) -> void:
	if not player:
		return
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if not cam:
		return
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var decay := _shake_timer / 0.14
		var mag := _shake_strength * minf(1.0, decay)
		cam.offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	else:
		_shake_strength = 0.0
		if cam.offset != Vector2.ZERO:
			cam.offset = Vector2.ZERO


func _on_boss_hit_drop_requested(origin: Vector2, prefer_dir: float) -> void:
	if _boss_victory_triggered or not boss or boss.is_dead:
		return
	_trigger_micro_shake(3.0, 0.12)
	# Strictly 1 pickup per surviving hit — never drop duplicate pickups if one is already active
	if get_active_pickup_count() > 0:
		return
	var px := player.global_position.x if (player and is_instance_valid(player)) else 164.0
	# Drop near boss impact location, enforced >= MIN_DROP_DIST_FROM_PLAYER away from player & clear of barriers.
	var bias_x := origin.x + prefer_dir * 34.0
	var target_x := NinjaShurikenPickup.resolve_safe_arena_x(
		get_tree(), bias_x, px, arena_left_x, arena_right_x, MIN_DROP_DIST_FROM_PLAYER, PICKUP_BARRIER_PAD
	)
	last_drop_target_x = target_x
	var spawn_x := clampf(origin.x, arena_left_x + 26.0, arena_right_x - 26.0)
	var spawn_y := minf(origin.y, arena_floor_y - 44.0)
	# Analytically compute launch velocity under pickup fall_gravity=920 so the drop lands cleanly at target_x.
	var vy := -240.0
	var grav := 920.0
	var dy := maxf(4.0, (arena_floor_y - 16.0) - spawn_y)
	var disc := vy * vy + 2.0 * grav * dy
	var t_flight := maxf(0.28, (-vy + sqrt(maxf(0.0, disc))) / grav)
	var vx := clampf((target_x - spawn_x) / t_flight, -360.0, 360.0)
	# Avoid tall pillars deflecting the pickup back toward the player; drop cleanly on the target open lane.
	var intervals := NinjaShurikenPickup.get_barrier_intervals(get_tree(), 14.0)
	var span_lo := minf(spawn_x, target_x)
	var span_hi := maxf(spawn_x, target_x)
	var blocked_by_pillar := NinjaShurikenPickup.is_x_inside_barrier(spawn_x, intervals)
	if not blocked_by_pillar:
		for iv in intervals:
			if iv.z < arena_floor_y - 52.0 and iv.y > span_lo and iv.x < span_hi:
				blocked_by_pillar = true
				break
	if blocked_by_pillar:
		spawn_x = target_x
		vx = 0.0
		vy = -210.0
	_spawn_shuriken_pickup(Vector2(spawn_x, spawn_y), Vector2(vx, vy))


func _on_boss_defeated() -> void:
	if level_completed or _boss_victory_triggered:
		return
	_boss_victory_triggered = true
	level_completed = true
	enemies_eliminated = 1
	_trigger_micro_shake(5.0, 0.22)
	_clear_active_projectiles()
	_clear_active_pickups()
	if GameManager:
		GameManager.is_gameplay_active = false
	if player:
		player.input_disabled = true
		player.velocity = Vector2.ZERO
	var earned_stars: int = calculate_earned_stars()
	if SaveManager:
		SaveManager.complete_nn_level(stage_id, earned_stars)
	if AudioManager:
		AudioManager.play_sfx("complete")
	if hud and player:
		hud.update_targets(1, 1)
		hud.hide_boss_health_bar()
		hud.show_victory_overlay(earned_stars, player.shuriken_ammo, 0, 1, 1)


func _on_rewarded_revive_requested() -> void:
	## Boss-specific revive rule: restore strictly 1 Shuriken (NOT 10) while preserving boss HP.
	if not player or player.is_alive:
		return
	_clear_active_projectiles()
	_clear_active_pickups()
	_softlock_grace_timer = 0.0
	if boss and not boss.is_dead:
		boss.reset_alive_after_player_respawn()
	var rescue_x := 164.0
	if boss and boss.global_position.x < 480.0:
		rescue_x = 796.0
	var rescue_pos := Vector2(rescue_x, arena_floor_y - 17.0)
	player.initial_shuriken_count = 1
	player.max_shuriken_ammo = 1
	player.revive_near_death(rescue_pos, NinjaNightmarePlayer.REVIVE_INVULN_DURATION)
	if hud:
		hud.update_health(player.current_health, player.max_health)
		hud.update_shurikens(player.shuriken_ammo, 1)
		hud.update_targets(enemies_eliminated, total_enemies)
		if boss:
			hud.update_boss_health(boss.current_health, boss.max_health)


func full_retry_level() -> void:
	_boss_victory_triggered = false
	_softlock_grace_timer = 0.0
	_shake_timer = 0.0
	_shake_strength = 0.0
	if player:
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.offset = Vector2.ZERO
	_clear_active_pickups()
	if player:
		player.initial_shuriken_count = 1
		player.max_shuriken_ammo = 1
	super.full_retry_level()
	if boss:
		boss.reset_full_run()
	if hud:
		hud.setup_boss_health_bar("DRAGON NINJA", 10)
		hud.update_shurikens(1, 1)
		hud.update_targets(0, 1)
