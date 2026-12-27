class_name NinjaNightmareLevel20Boss
extends NinjaNightmareLevelBase

## World 4 Final Boss Controller — Stage 20: KYUUBI — THE NINE-TAILED FOX.
## Strictly enforces the redesigned 10 + 1 Shuriken & 6-second Regeneration system:
## - Kyuubi starts with 10 HP across 3 Phases (P1: 10-8, P2: 7-4, P3: 3-1).
## - Player begins with 10 small Shurikens (max capacity = 10, allow_shuriken_recovery = false).
## - ZERO Shuriken pickups drop from Kyuubi. Missed Shurikens are consumed.
## - One small Shuriken regenerates automatically every 6.0 seconds when below 10
##   (timer advances continuously without resetting when player throws another Shuriken).
## - Only valid small-Shuriken hits reduce HP and increment small_shuriken_hits (missed/blocked do not).
## - Upon the 10th valid small-Shuriken hit (0 HP): regular attacks stop, traps stabilize,
##   Kyuubi enters WEAKENED_FINISH, and player unlocks strictly ONE Giant Shuriken (11th attack)
##   to strike Kyuubi and trigger the four-legged collapse defeat sequence.

const GIANT_SHURIKEN_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_giant_shuriken.tscn")
const REGEN_INTERVAL_SECONDS: float = 6.0

@onready var kyuubi_boss: NinjaBossKyuubi = get_node_or_null("Enemies/KyuubiBoss")
@onready var camera_node: Camera2D = get_node_or_null("Player/Camera2D")
@onready var horizon_haze: ColorRect = get_node_or_null("SkyLayer/CrimsonHeatHaze")

var shuriken_regen_timer: float = 0.0
var giant_shuriken_unlocked: bool = false
var _giant_rearm_timer: float = 0.0
var _boss_defeated_handled: bool = false
var _shake_timer: float = 0.0
var _shake_magnitude: float = 0.0


func _ready() -> void:
	stage_id = 20
	stage_title = "W4-5: KYUUBI — FINAL BOSS"
	total_enemies = 10
	void_kill_y = 620.0
	enemies_allow_rooftop_jumps = false
	camera_limit_top = -180.0
	camera_limit_right = 1280.0
	camera_limit_bottom = 540.0
	super._ready()
	if player and not player.shuriken_fired.is_connected(_on_player_shuriken_fired):
		player.shuriken_fired.connect(_on_player_shuriken_fired)
	_configure_boss_stage_state()
	call_deferred("_announce_boss_intro")


func _exit_tree() -> void:
	super._exit_tree()


func _configure_boss_stage_state() -> void:
	shuriken_regen_timer = 0.0
	giant_shuriken_unlocked = false
	_giant_rearm_timer = 0.0
	_boss_defeated_handled = false
	total_enemies = 10
	enemies_eliminated = 0
	_clear_pickups()

	if extraction_gate:
		extraction_gate.visible = false
		extraction_gate.set_deferred("monitoring", false)
		extraction_gate.set_deferred("monitorable", false)

	if player:
		player.initial_shuriken_count = 10
		player.max_shuriken_ammo = 10
		player.allow_shuriken_recovery = false
		player.next_shuriken_override_scene = null
		player.shuriken_ammo = 10
		player.shuriken_ammo_updated.emit(10, 10)

	if hud:
		hud.set_boss_mode(true)
		hud.set_giant_shuriken_hud_state(false)
		hud.set_shuriken_regen_progress(false, 0.0)
		hud.setup_boss_health_bar("KYUUBI — THE NINE-TAILED FOX", 10)
		hud.update_shurikens(10, 10)
		hud.update_targets(0, 10)
		hud.set_stage_clear_subtitle("WORLD 4 FINALE — KYUUBI DEFEATED")
		hud.set_custom_ammo_banner_text("RECHARGING SHURIKEN — KEEP MOVING!")

	if horizon_haze:
		horizon_haze.color = Color(0.68, 0.05, 0.12, 0.26)


func _announce_boss_intro() -> void:
	if hud and not level_completed and not _boss_defeated_handled:
		hud.show_boss_intro_banner(
			"KYUUBI — THE NINE-TAILED FOX",
			"10 HP  •  1 SHURIKEN REGENS EVERY 6s  •  UNLOCK THE GIANT SHURIKEN!",
			2.45
		)


func _setup_enemies() -> void:
	total_enemies = 10
	enemies_eliminated = 0
	if kyuubi_boss:
		if not kyuubi_boss.boss_health_changed.is_connected(_on_boss_health_changed):
			kyuubi_boss.boss_health_changed.connect(_on_boss_health_changed)
		if not kyuubi_boss.boss_phase_changed.is_connected(_on_boss_phase_changed):
			kyuubi_boss.boss_phase_changed.connect(_on_boss_phase_changed)
		if not kyuubi_boss.boss_weakened_ready_for_finale.is_connected(_on_boss_weakened_ready_for_finale):
			kyuubi_boss.boss_weakened_ready_for_finale.connect(_on_boss_weakened_ready_for_finale)
		if not kyuubi_boss.boss_earthbreaker_triggered.is_connected(_on_boss_earthbreaker_triggered):
			kyuubi_boss.boss_earthbreaker_triggered.connect(_on_boss_earthbreaker_triggered)
		if not kyuubi_boss.boss_defeated.is_connected(_on_boss_defeated):
			kyuubi_boss.boss_defeated.connect(_on_boss_defeated)
	if hud:
		hud.update_targets(0, 10)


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

	if level_completed or _boss_defeated_handled or not player or not player.is_alive or player.input_disabled:
		return

	if giant_shuriken_unlocked:
		if _giant_rearm_timer > 0.0:
			_giant_rearm_timer = maxf(0.0, _giant_rearm_timer - delta)
			if _giant_rearm_timer <= 0.0 and player.shuriken_ammo <= 0:
				_arm_giant_shuriken_for_finale()
		return

	# Continuous 6-second Shuriken regeneration timer (never resets when another Shuriken is fired!)
	if player.shuriken_ammo < 10:
		shuriken_regen_timer += delta
		while shuriken_regen_timer >= REGEN_INTERVAL_SECONDS and player.shuriken_ammo < 10:
			shuriken_regen_timer -= REGEN_INTERVAL_SECONDS
			player.restore_shuriken(1)
		if player.shuriken_ammo >= 10:
			shuriken_regen_timer = 0.0
			if hud:
				hud.set_shuriken_regen_progress(false, 0.0)
		else:
			var secs_left := maxf(0.1, REGEN_INTERVAL_SECONDS - shuriken_regen_timer)
			if hud:
				hud.set_shuriken_regen_progress(true, secs_left)
				if player.shuriken_ammo <= 0:
					hud.set_custom_ammo_banner_text("SHURIKEN RECHARGING (%.1fs) — SURVIVE!" % secs_left)
	else:
		shuriken_regen_timer = 0.0
		if hud:
			hud.set_shuriken_regen_progress(false, 0.0)


func _on_boss_health_changed(current_hp: int, max_hp: int) -> void:
	enemies_eliminated = clampi(max_hp - current_hp, 0, max_hp)
	if hud:
		hud.update_boss_health(current_hp, max_hp)
		hud.update_targets(enemies_eliminated, max_hp)


func _on_boss_phase_changed(new_phase: int) -> void:
	if horizon_haze:
		if new_phase == 2:
			horizon_haze.color = Color(0.82, 0.07, 0.14, 0.34)
		elif new_phase >= 3:
			horizon_haze.color = Color(0.95, 0.08, 0.18, 0.42)
	if hud and not level_completed and not _boss_defeated_handled and not giant_shuriken_unlocked:
		if new_phase == 2:
			hud.show_boss_intro_banner(
				"PHASE II — UNLEASHED!",
				"EARTHBREAKER SLAM & NINE-TAILED BARRAGE AWAKEN",
				1.9
			)
		elif new_phase >= 3:
			hud.show_boss_intro_banner(
				"PHASE III — NINE-TAILED FURY!",
				"DARK AURA SURGING  •  KEEP MOVING & WATCH EVERY TAIL!",
				1.9
			)


func _on_boss_weakened_ready_for_finale() -> void:
	if giant_shuriken_unlocked or _boss_defeated_handled or level_completed:
		return
	giant_shuriken_unlocked = true
	shuriken_regen_timer = 0.0
	_giant_rearm_timer = 0.0
	_clear_active_projectiles()
	_freeze_all_arena_hazards()
	_arm_giant_shuriken_for_finale()
	if hud:
		hud.show_boss_intro_banner(
			"GIANT SHURIKEN UNLOCKED!",
			"10 / 10 HITS LANDED — FINISH KYUUBI WITH THE FINAL BLOW!",
			2.6
		)


func _arm_giant_shuriken_for_finale() -> void:
	if not player or _boss_defeated_handled or level_completed:
		return
	player.max_shuriken_ammo = 1
	player.shuriken_ammo = 1
	player.next_shuriken_override_scene = GIANT_SHURIKEN_SCENE
	player.shuriken_ammo_updated.emit(1, 1)
	if hud:
		hud.set_shuriken_regen_progress(false, 0.0)
		hud.set_giant_shuriken_hud_state(true)
		hud.set_custom_ammo_banner_text("READY YOUR GIANT SHURIKEN!")


func _on_player_shuriken_fired(proj: Area2D) -> void:
	if proj and proj.has_signal("giant_shuriken_missed"):
		if not proj.giant_shuriken_missed.is_connected(_on_giant_shuriken_missed):
			proj.giant_shuriken_missed.connect(_on_giant_shuriken_missed)


func _on_giant_shuriken_missed() -> void:
	if _boss_defeated_handled or level_completed:
		return
	if kyuubi_boss and kyuubi_boss.is_weakened_for_giant_shuriken():
		_giant_rearm_timer = 0.75
		if hud:
			hud.set_custom_ammo_banner_text("MISSED — RE-ARMING GIANT SHURIKEN!")


func _on_boss_earthbreaker_triggered(_slam_origin: Vector2, phase: int) -> void:
	_shake_timer = 0.35
	_shake_magnitude = 5.5 if phase == 2 else 7.5
	if not hazards_container or giant_shuriken_unlocked:
		return
	# Wake at most 2 non-adjacent floor hazards cleanly into WARNING (never trap all escape lanes)
	var desired_triggers := 2
	var triggered := 0
	var last_triggered_x := -999.0
	for child in hazards_container.get_children():
		if triggered >= desired_triggers:
			break
		if child is NinjaFortressBladeTrap or child is NinjaFireVent:
			if absf((child as Node2D).global_position.x - last_triggered_x) < 180.0:
				continue
			if child is NinjaFortressBladeTrap and child.current_state == NinjaFortressBladeTrap.TrapState.IDLE:
				child._enter_state(NinjaFortressBladeTrap.TrapState.WARNING, maxf(0.65, child.warning_duration))
				last_triggered_x = child.global_position.x
				triggered += 1
			elif child is NinjaFireVent and child.get_phase() == NinjaFireVent.VentPhase.IDLE:
				child._cycle_timer = child.idle_duration
				child._evaluate_phase(true)
				last_triggered_x = child.global_position.x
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
		hud.update_boss_health(0, 10)
		hud.update_targets(10, 10)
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
	# Preserves boss HP & phase while restoring 10 small Shurikens (or Giant Shuriken if in finale!)
	super._on_rewarded_revive_requested()
	if not player:
		return
	if giant_shuriken_unlocked or (kyuubi_boss and kyuubi_boss.is_weakened_for_giant_shuriken()):
		_arm_giant_shuriken_for_finale()
	else:
		shuriken_regen_timer = 0.0
		player.initial_shuriken_count = 10
		player.max_shuriken_ammo = 10
		player.next_shuriken_override_scene = null
		player.shuriken_ammo = 10
		player.shuriken_ammo_updated.emit(10, 10)
		if hud:
			hud.set_shuriken_regen_progress(false, 0.0)
			hud.update_shurikens(10, 10)


func full_retry_level() -> void:
	_boss_defeated_handled = false
	_clear_pickups()
	super.full_retry_level()
	_unfreeze_all_arena_hazards()
	if kyuubi_boss and kyuubi_boss.has_method("reset_boss_for_retry"):
		kyuubi_boss.reset_boss_for_retry()
	_configure_boss_stage_state()
	call_deferred("_announce_boss_intro")
