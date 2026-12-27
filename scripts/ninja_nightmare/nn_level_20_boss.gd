class_name NinjaNightmareLevel20Boss
extends NinjaNightmareLevelBase

## World 4 Final Boss Controller — Stage 20: KYUUBI, THE NINE-TAILED TERROR.
## Strict combat & ammunition design:
## - Boss starts with 15 HP (3 phases: P1 15-11, P2 10-6, P3 5-1).
## - Player starts with strictly 1 Shuriken and allow_shuriken_recovery = false.
## - Missing a Shuriken loses it permanently (never respawns on miss or softlock).
## - Invalid/blocked hits during PhaseBarrier deal 0 damage and drop 0 pickups.
## - Valid damaging hits 1..14 release strictly 1 replacement Shuriken pickup onto safe ground.
## - Final 15th hit defeats Kyuubi, halts hazards/projectiles, dissolves boss, and clears World 4.

const PICKUP_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_shuriken_pickup.tscn")
const ARENA_LEFT_SAFE: float = 96.0
const ARENA_RIGHT_SAFE: float = 1184.0
const ARENA_FLOOR_Y: float = 416.0

@onready var kyuubi_boss: NinjaBossKyuubi = get_node_or_null("Enemies/KyuubiBoss")
@onready var camera_node: Camera2D = get_node_or_null("Player/Camera2D")
@onready var horizon_haze: ColorRect = get_node_or_null("SkyLayer/CrimsonHeatHaze")

var _boss_defeated_handled: bool = false
var _ammo_check_accum: float = 0.0
var _shake_timer: float = 0.0
var _shake_magnitude: float = 0.0


func _ready() -> void:
	stage_id = 20
	stage_title = "W4-5: KYUUBI — FINAL BOSS"
	total_enemies = 15
	void_kill_y = 620.0
	enemies_allow_rooftop_jumps = false
	camera_limit_top = -180.0
	camera_limit_right = 1280.0
	camera_limit_bottom = 540.0
	super._ready()
	_configure_boss_stage_state()
	call_deferred("_announce_boss_intro")


func _exit_tree() -> void:
	super._exit_tree()


func _configure_boss_stage_state() -> void:
	_boss_defeated_handled = false
	total_enemies = 15
	enemies_eliminated = 0
	if extraction_gate:
		extraction_gate.visible = false
		extraction_gate.set_deferred("monitoring", false)
		extraction_gate.set_deferred("monitorable", false)
	if player:
		player.initial_shuriken_count = 1
		player.max_shuriken_ammo = 1
		player.allow_shuriken_recovery = false
		player.shuriken_ammo = 1
		player.shuriken_ammo_updated.emit(1, 1)
	if hud:
		hud.set_boss_mode(true)
		hud.setup_boss_health_bar("KYUUBI, THE NINE-TAILED TERROR", 15)
		hud.update_shurikens(1, 1)
		hud.update_targets(0, 15)
		hud.set_stage_clear_subtitle("WORLD 4 FINALE — KYUUBI DEFEATED")
		hud.set_custom_ammo_banner_text("RECOVER YOUR SHURIKEN")
	if horizon_haze:
		horizon_haze.color = Color(0.72, 0.06, 0.14, 0.28)


func _announce_boss_intro() -> void:
	if hud and not level_completed and not _boss_defeated_handled:
		hud.show_boss_intro_banner(
			"KYUUBI, THE NINE-TAILED TERROR",
			"WORLD 4 FINAL BOSS  •  15 HP  •  MISSED SHURIKENS ARE LOST FOREVER",
			2.35
		)


func _setup_enemies() -> void:
	total_enemies = 15
	enemies_eliminated = 0
	if kyuubi_boss:
		if not kyuubi_boss.boss_health_changed.is_connected(_on_boss_health_changed):
			kyuubi_boss.boss_health_changed.connect(_on_boss_health_changed)
		if not kyuubi_boss.boss_phase_changed.is_connected(_on_boss_phase_changed):
			kyuubi_boss.boss_phase_changed.connect(_on_boss_phase_changed)
		if not kyuubi_boss.boss_hit_drop_requested.is_connected(_on_boss_hit_drop_requested):
			kyuubi_boss.boss_hit_drop_requested.connect(_on_boss_hit_drop_requested)
		if not kyuubi_boss.boss_earthbreaker_triggered.is_connected(_on_boss_earthbreaker_triggered):
			kyuubi_boss.boss_earthbreaker_triggered.connect(_on_boss_earthbreaker_triggered)
		if not kyuubi_boss.boss_defeated.is_connected(_on_boss_defeated):
			kyuubi_boss.boss_defeated.connect(_on_boss_defeated)
	if hud:
		hud.update_targets(0, 15)


func _physics_process(delta: float) -> void:
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		if camera_node and is_instance_valid(camera_node):
			var decay := _shake_timer / 0.35
			camera_node.offset = Vector2(
				sin(_shake_timer * 64.0) * _shake_magnitude * decay,
				cos(_shake_timer * 52.0) * _shake_magnitude * 0.65 * decay
			)
	elif camera_node and is_instance_valid(camera_node) and camera_node.offset != Vector2.ZERO:
		camera_node.offset = Vector2.ZERO

	_ammo_check_accum += delta
	if _ammo_check_accum >= 0.12:
		_ammo_check_accum = 0.0
		_refresh_ammo_banner_state()


func _refresh_ammo_banner_state() -> void:
	if not hud or level_completed or _boss_defeated_handled or not player:
		return
	if player.shuriken_ammo > 0:
		return
	var tree := get_tree()
	if not tree:
		return
	var pickups_active := tree.get_nodes_in_group("nn_shuriken_pickups").size() > 0
	var shots_in_flight := tree.get_nodes_in_group("nn_player_projectiles").size() > 0
	if pickups_active or shots_in_flight:
		hud.set_custom_ammo_banner_text("RECOVER YOUR SHURIKEN")
	else:
		# Missed shot permanently lost -> inform player clearly (never grants free refund!)
		hud.set_custom_ammo_banner_text("SHURIKEN LOST — OPEN PAUSE FOR RETRY")


func _on_boss_health_changed(current_hp: int, max_hp: int) -> void:
	enemies_eliminated = clampi(max_hp - current_hp, 0, max_hp)
	if hud:
		hud.update_boss_health(current_hp, max_hp)
		hud.update_targets(enemies_eliminated, max_hp)


func _on_boss_phase_changed(new_phase: int) -> void:
	if horizon_haze:
		if new_phase == 2:
			horizon_haze.color = Color(0.84, 0.08, 0.16, 0.36)
		elif new_phase >= 3:
			horizon_haze.color = Color(0.95, 0.10, 0.22, 0.44)
	if hud and not level_completed and not _boss_defeated_handled:
		if new_phase == 2:
			hud.show_boss_intro_banner(
				"PHASE II — UNLEASHED!",
				"EARTHBREAKER SLAM & NINE-TAILED BARRAGE AWAKEN",
				1.9
			)
		elif new_phase >= 3:
			hud.show_boss_intro_banner(
				"PHASE III — NINE-TAILED FURY!",
				"ALL NINE TAILS UNCHAINED  •  WATCH EVERY TRAP!",
				1.9
			)


func _on_boss_hit_drop_requested(origin: Vector2, prefer_dir: float) -> void:
	if _boss_defeated_handled or level_completed:
		return
	_spawn_shuriken_pickup(origin, prefer_dir)
	_refresh_ammo_banner_state()


func _spawn_shuriken_pickup(origin: Vector2, _prefer_dir: float) -> void:
	var tree := get_tree()
	if not tree or not PICKUP_SCENE:
		return
	# Strictly 1 pickup in arena at a time per valid hit
	for existing in tree.get_nodes_in_group("nn_shuriken_pickups"):
		if is_instance_valid(existing):
			existing.remove_from_group("nn_shuriken_pickups")
			existing.queue_free()
	var px: float = player.global_position.x if player else 220.0
	var boss_x: float = kyuubi_boss.global_position.x if kyuubi_boss else origin.x
	# Aim replacement Shuriken toward open central sanctuary ground (never trapped behind Kyuubi)
	var center_anchor := clampf((px + boss_x) * 0.5, 240.0, 960.0)
	if absf(center_anchor - px) < 210.0:
		center_anchor = clampf(px + (280.0 if px < 640.0 else -280.0), 210.0, 980.0)
	var safe_x: float = NinjaShurikenPickup.resolve_safe_arena_x(
		tree,
		center_anchor,
		px,
		200.0,
		1040.0,
		200.0,
		44.0
	)
	# Nudge landing X clear of floor spikes / fire vents so pickups remain cleanly reachable
	var hazard_xs: Array[float] = [360.0, 500.0, 640.0, 780.0, 825.0]
	for hx in hazard_xs:
		if absf(safe_x - hx) < 38.0:
			var nudge_dir := 1.0 if safe_x >= hx else -1.0
			safe_x = clampf(hx + nudge_dir * 46.0, 200.0, 1040.0)
			break
	var drop_origin := Vector2(clampf(origin.x, 180.0, 1080.0), minf(origin.y, ARENA_FLOOR_Y - 24.0))
	var vx := clampf((safe_x - drop_origin.x) / 0.58, -360.0, 360.0)
	var pk := PICKUP_SCENE.instantiate()
	add_child(pk)
	pk.call_deferred("setup", drop_origin, Vector2(vx, -225.0), ARENA_FLOOR_Y, 160.0, 1080.0)


func _on_boss_earthbreaker_triggered(_slam_origin: Vector2, phase: int) -> void:
	_shake_timer = 0.35
	_shake_magnitude = 5.5 if phase == 2 else 7.5
	if not hazards_container:
		return
	# Wake 2 (P2) or 3 (P3) currently-IDLE floor hazards cleanly into full WARNING phase (never instant eruption!)
	var desired_triggers := 2 if phase == 2 else 3
	var triggered := 0
	for child in hazards_container.get_children():
		if triggered >= desired_triggers:
			break
		if child is NinjaFortressBladeTrap:
			if child.current_state == NinjaFortressBladeTrap.TrapState.IDLE:
				child._enter_state(NinjaFortressBladeTrap.TrapState.WARNING, maxf(0.58, child.warning_duration))
				triggered += 1
		elif child is NinjaFireVent:
			if child.get_phase() == NinjaFireVent.VentPhase.IDLE:
				child._cycle_timer = child.idle_duration
				child._evaluate_phase(true)
				triggered += 1


func _on_boss_defeated() -> void:
	if _boss_defeated_handled or level_completed:
		return
	_boss_defeated_handled = true
	enemies_eliminated = total_enemies
	_clear_active_projectiles()
	_clear_pickups()
	_freeze_all_arena_hazards()
	if hud:
		hud.update_boss_health(0, 15)
		hud.update_targets(15, 15)
	_on_extraction_reached()


func _freeze_all_arena_hazards() -> void:
	if not hazards_container:
		return
	for child in hazards_container.get_children():
		child.set_physics_process(false)
		for sub in child.get_children():
			if sub is Area2D:
				sub.collision_layer = 0
				sub.set_deferred("monitoring", false)
				sub.set_deferred("monitorable", false)


func _unfreeze_all_arena_hazards() -> void:
	if not hazards_container:
		return
	for child in hazards_container.get_children():
		child.set_physics_process(true)
		if child is NinjaSwingingBlade:
			var hb := child.get_node_or_null("BladeHazard") as Area2D
			if hb:
				hb.collision_layer = 4
				hb.set_deferred("monitoring", true)
				hb.set_deferred("monitorable", true)
		if child.has_method("reset_hazard"):
			child.reset_hazard()


func _clear_pickups() -> void:
	var tree := get_tree()
	if not tree:
		return
	for pk in tree.get_nodes_in_group("nn_shuriken_pickups"):
		if is_instance_valid(pk):
			pk.remove_from_group("nn_shuriken_pickups")
			pk.queue_free()


func _clear_active_projectiles() -> void:
	var tree := get_tree()
	if not tree:
		return
	for grp in ["nn_enemy_projectiles", "nn_player_projectiles"]:
		for proj in tree.get_nodes_in_group(grp):
			if is_instance_valid(proj):
				proj.remove_from_group(grp)
				proj.queue_free()


func _on_player_died() -> void:
	_clear_active_projectiles()
	super._on_player_died()


func _on_rewarded_revive_requested() -> void:
	# Preserves boss HP & phase while granting strictly 1 Shuriken for the revived attempt
	super._on_rewarded_revive_requested()
	if player:
		player.initial_shuriken_count = 1
		player.max_shuriken_ammo = 1
		player.shuriken_ammo = 1
		player.shuriken_ammo_updated.emit(1, 1)
	if hud:
		hud.update_shurikens(1, 1)
		_refresh_ammo_banner_state()


func full_retry_level() -> void:
	_boss_defeated_handled = false
	_clear_pickups()
	super.full_retry_level()
	_unfreeze_all_arena_hazards()
	if kyuubi_boss and kyuubi_boss.has_method("reset_boss_for_retry"):
		kyuubi_boss.reset_boss_for_retry()
	_configure_boss_stage_state()
	call_deferred("_announce_boss_intro")


func spawn_test_pickup_at(pos: Vector2) -> void:
	var pk := PICKUP_SCENE.instantiate()
	add_child(pk)
	pk.setup(pos, Vector2.ZERO, ARENA_FLOOR_Y, ARENA_LEFT_SAFE, ARENA_RIGHT_SAFE)
