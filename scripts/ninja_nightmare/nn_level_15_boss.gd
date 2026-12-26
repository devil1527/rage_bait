class_name NinjaLevel15Boss
extends NinjaNightmareLevelBase

## World 3 Final Boss stage controller — Stage 15: SHADOW MASTER.
## Coordinates:
## - Tactical 8-Shuriken starting reserve (8/8), ZERO free ammo on misses, clones, or guard parries.
## - Real vulnerable hits on Shadow Master spawn 1 collectible Shuriken drop (capped at 8/8).
## - 12-segment SHADOW MASTER boss health bar (3 distinct phases: 4 HP each).
## - Rewarded revive restores 8/8 Shurikens + 3.0s shield while preserving boss HP & current phase.
## - Dramatic World 3 Shadow Empire completion upon defeating Shadow Master.

const PICKUP_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_shuriken_pickup.tscn")
const INITIAL_BOSS_AMMO: int = 8
const MIN_DROP_DIST_FROM_PLAYER: float = 200.0
const PICKUP_BARRIER_PAD: float = 22.0

@export var arena_floor_y: float = 412.0
@export var arena_left_x: float = 44.0
@export var arena_right_x: float = 1076.0

var boss: NinjaBossShadowMaster = null
var last_drop_target_x: float = 0.0
var _boss_victory_triggered: bool = false
var _shake_timer: float = 0.0
var _shake_strength: float = 0.0
var _pickup_epoch: int = 0


func _ready() -> void:
	super._ready()
	if player:
		player.initial_shuriken_count = INITIAL_BOSS_AMMO
		player.max_shuriken_ammo = INITIAL_BOSS_AMMO
		player.allow_shuriken_recovery = false
		player.arena_floor_y = arena_floor_y
		player.arena_left_x = arena_left_x
		player.arena_right_x = arena_right_x
		player.shuriken_ammo = INITIAL_BOSS_AMMO
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.limit_left = 0
			cam.limit_right = 1120
			cam.limit_top = -120
			cam.limit_bottom = 540
		if not player.shuriken_ammo_updated.is_connected(_on_stage15_ammo_updated):
			player.shuriken_ammo_updated.connect(_on_stage15_ammo_updated)
		player.shuriken_ammo_updated.emit(player.shuriken_ammo, player.max_shuriken_ammo)

	if enemies_container:
		for c in enemies_container.get_children():
			if c is NinjaBossShadowMaster:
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
		if not boss.boss_phase_changed.is_connected(_on_boss_phase_changed):
			boss.boss_phase_changed.connect(_on_boss_phase_changed)

	if hud:
		hud.set_boss_mode(true)
		hud.setup_boss_health_bar("SHADOW MASTER", 12)
		hud.update_shurikens(INITIAL_BOSS_AMMO, INITIAL_BOSS_AMMO)
		hud.update_targets(0, 1)
		_refresh_boss_ammo_banner()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_update_camera_shake(delta)
	if not level_completed and not _boss_victory_triggered:
		_refresh_boss_ammo_banner()


func _on_stage15_ammo_updated(_cur: int, _max_amt: int) -> void:
	_refresh_boss_ammo_banner()


func _refresh_boss_ammo_banner() -> void:
	if not hud or not player or not hud.out_of_ammo_banner or not hud.out_of_ammo_label:
		return
	if level_completed or _boss_victory_triggered:
		hud.out_of_ammo_banner.visible = false
		return
	if player.shuriken_ammo > 0:
		hud.out_of_ammo_banner.visible = false
		return
	if get_active_pickup_count() > 0:
		hud.out_of_ammo_label.text = "RECOVER YOUR DROPPED SHURIKEN"
	else:
		hud.out_of_ammo_label.text = "OUT OF AMMO — OPEN PAUSE FOR FULL RETRY"
	hud.out_of_ammo_banner.visible = true


func get_active_shuriken_projectiles_count() -> int:
	var tree := get_tree()
	return tree.get_nodes_in_group("nn_player_projectiles").size() if tree else 0


func get_active_pickup_count() -> int:
	var tree := get_tree()
	return tree.get_nodes_in_group("nn_shuriken_pickups").size() if tree else 0


func get_active_clones_count() -> int:
	var tree := get_tree()
	return tree.get_nodes_in_group("nn_shadow_clones").size() if tree else 0


func _clear_active_pickups() -> void:
	_pickup_epoch += 1
	var tree := get_tree()
	if not tree:
		return
	for pk in tree.get_nodes_in_group("nn_shuriken_pickups"):
		if is_instance_valid(pk):
			pk.queue_free()


func _clear_clones() -> void:
	var tree := get_tree()
	if not tree:
		return
	for c in tree.get_nodes_in_group("nn_shadow_clones"):
		if is_instance_valid(c):
			c.queue_free()


func _on_boss_health_changed(current_hp: int, max_hp: int) -> void:
	if hud:
		hud.update_boss_health(current_hp, max_hp)


func _on_boss_phase_changed(_new_phase: int) -> void:
	_trigger_micro_shake(4.5, 0.20)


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
		var mag := _shake_strength * minf(1.0, _shake_timer / 0.16)
		cam.offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	else:
		_shake_strength = 0.0
		if cam.offset != Vector2.ZERO:
			cam.offset = Vector2.ZERO


func _on_boss_hit_drop_requested(origin: Vector2, prefer_dir: float) -> void:
	if _boss_victory_triggered or not boss or boss.is_dead:
		return
	_trigger_micro_shake(3.2, 0.14)
	if get_active_pickup_count() >= 2:
		return
	var px := player.global_position.x if (player and is_instance_valid(player)) else 164.0
	var bias_x := origin.x + prefer_dir * 38.0
	var target_x := NinjaShurikenPickup.resolve_safe_arena_x(
		get_tree(), bias_x, px, arena_left_x, arena_right_x, MIN_DROP_DIST_FROM_PLAYER, PICKUP_BARRIER_PAD
	)
	last_drop_target_x = target_x
	var spawn_x := clampf(origin.x, arena_left_x + 26.0, arena_right_x - 26.0)
	var spawn_y := minf(origin.y, arena_floor_y - 44.0)
	var vy := -240.0
	var grav := 920.0
	var dy := maxf(4.0, (arena_floor_y - 16.0) - spawn_y)
	var disc := vy * vy + 2.0 * grav * dy
	var t_flight := maxf(0.28, (-vy + sqrt(maxf(0.0, disc))) / grav)
	var vx := clampf((target_x - spawn_x) / t_flight, -360.0, 360.0)
	call_deferred("_add_shuriken_pickup_deferred", Vector2(spawn_x, spawn_y), Vector2(vx, vy), _pickup_epoch)


func _add_shuriken_pickup_deferred(origin: Vector2, initial_vel: Vector2, expected_epoch: int = -1) -> void:
	if expected_epoch >= 0 and expected_epoch != _pickup_epoch:
		return
	if _boss_victory_triggered or not is_inside_tree() or not PICKUP_SCENE:
		return
	if get_active_pickup_count() >= 2:
		return
	var pk := PICKUP_SCENE.instantiate() as Area2D
	if not pk:
		return
	add_child(pk)
	if pk.has_method("setup"):
		pk.setup(origin, initial_vel, arena_floor_y, arena_left_x, arena_right_x)


func _on_boss_defeated() -> void:
	if level_completed or _boss_victory_triggered:
		return
	_boss_victory_triggered = true
	level_completed = true
	enemies_eliminated = 1
	_trigger_micro_shake(5.5, 0.24)
	_clear_active_projectiles()
	_clear_clones()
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
	if not player or player.is_alive:
		return
	_clear_active_projectiles()
	_clear_clones()
	_clear_active_pickups()
	if boss and not boss.is_dead:
		boss.reset_alive_after_player_respawn()
	var rescue_x := 164.0
	if boss and boss.global_position.x < (arena_left_x + arena_right_x) * 0.5:
		rescue_x = 956.0
	var rescue_pos := Vector2(rescue_x, arena_floor_y - 17.0)
	player.initial_shuriken_count = INITIAL_BOSS_AMMO
	player.max_shuriken_ammo = INITIAL_BOSS_AMMO
	player.revive_near_death(rescue_pos, NinjaNightmarePlayer.REVIVE_INVULN_DURATION)
	if hud:
		hud.update_health(player.current_health, player.max_health)
		hud.update_shurikens(player.shuriken_ammo, INITIAL_BOSS_AMMO)
		hud.update_targets(enemies_eliminated, total_enemies)
		if boss:
			hud.update_boss_health(boss.current_health, boss.max_health)
		_refresh_boss_ammo_banner()


func full_retry_level() -> void:
	_boss_victory_triggered = false
	_shake_timer = 0.0
	_shake_strength = 0.0
	if player:
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.offset = Vector2.ZERO
	_clear_clones()
	_clear_active_pickups()
	if player:
		player.initial_shuriken_count = INITIAL_BOSS_AMMO
		player.max_shuriken_ammo = INITIAL_BOSS_AMMO
	super.full_retry_level()
	if boss:
		boss.reset_full_run()
	if hud:
		hud.setup_boss_health_bar("SHADOW MASTER", 12)
		hud.update_shurikens(INITIAL_BOSS_AMMO, INITIAL_BOSS_AMMO)
		hud.update_targets(0, 1)
		_refresh_boss_ammo_banner()
