class_name NinjaNightmareLevel20Boss
extends NinjaNightmareLevelBase

## World 4 Final Boss Controller — Stage 20: KYUUBI — THE NINE-TAILED FOX.
## Arena & Combat Rules:
## - Stationary ranged Kyuubi who vanishes in dark smoke on every valid face hit (hits 1..9)
##   and reappears at a different hazard-free tactical spot across 4 arena perches.
## - Strictly 10 Face-Hit HP across 3 Phases: P1 (10-8), P2 (7-4), P3 (3-1).
## - Enforced 6.0s throw cooldown & single authoritative regeneration timer:
##   - Player throws consume 1 Shuriken and lock further throws for 6.0s (no rapid-firing all 10).
##   - Inactive when ammo == 10.
##   - Starts once when ammo drops below 10; ticks continuously without resetting on additional events.
##   - Grants strictly 1 Shuriken on reaching 0.0 (never grants multiple in one event), then restarts
##     only if ammo < 10. Stops completely & clears when reaching 10 or on finale/death/retry.
## - Zero pickups drop from Kyuubi. Zero camera screen shake.
## - 10th valid face-Shuriken hit enters WEAKENED_FINISH, halts all boss attacks & arena hazards,
##   and grants strictly 1 Giant Shuriken (11th & final blow) -> collapse & dissolve -> WORLD 4 CLEARED!

const GIANT_SHURIKEN_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_giant_shuriken.tscn")
const REGEN_INTERVAL_SECONDS: float = 6.0
const ARENA_PLAYER_MIN_X: float = 20.0
const ARENA_PLAYER_MAX_X: float = 884.0

@onready var kyuubi_boss: NinjaBossKyuubi = get_node_or_null("Enemies/KyuubiBoss")
@onready var camera_node: Camera2D = get_node_or_null("Player/Camera2D")
@onready var horizon_haze: ColorRect = get_node_or_null("SkyLayer/CrimsonHeatHaze")

var shuriken_regen_active: bool = false
var shuriken_regen_countdown: float = 0.0
var giant_shuriken_unlocked: bool = false
var _giant_rearm_timer: float = 0.0
var _boss_defeated_handled: bool = false
var _last_hud_tenths: int = -1


func _ready() -> void:
	stage_id = 20
	stage_title = "W4-5: KYUUBI — FINAL BOSS"
	total_enemies = 10
	void_kill_y = 620.0
	enemies_allow_rooftop_jumps = false
	camera_limit_top = -60.0
	camera_limit_right = 1170.0
	camera_limit_bottom = 598.0
	super._ready()
	if camera_node and is_instance_valid(camera_node):
		camera_node.zoom = Vector2(0.82, 0.82)
		camera_node.position_smoothing_enabled = false
		camera_node.global_position = Vector2(585.0, 270.0)
	if player:
		if not player.shuriken_fired.is_connected(_on_player_shuriken_fired):
			player.shuriken_fired.connect(_on_player_shuriken_fired)
		if not player.shuriken_ammo_updated.is_connected(_on_player_ammo_updated):
			player.shuriken_ammo_updated.connect(_on_player_ammo_updated)
	_configure_boss_stage_state()
	call_deferred("_announce_boss_intro")


func _exit_tree() -> void:
	super._exit_tree()


func _stop_shuriken_regen() -> void:
	shuriken_regen_active = false
	shuriken_regen_countdown = 0.0
	_last_hud_tenths = -1
	if hud:
		hud.set_shuriken_regen_progress(false, 0.0)


func _ensure_regen_started_if_needed() -> void:
	if giant_shuriken_unlocked or _boss_defeated_handled or level_completed:
		_stop_shuriken_regen()
		return
	if not player or not player.is_alive:
		_stop_shuriken_regen()
		return
	if player.shuriken_ammo >= 10:
		_stop_shuriken_regen()
		return
	# Authoritative guard: ONLY start 6.0s countdown if no countdown is currently running!
	if not shuriken_regen_active:
		shuriken_regen_active = true
		shuriken_regen_countdown = REGEN_INTERVAL_SECONDS
	_sync_regen_hud()


func _sync_regen_hud() -> void:
	if not hud or not player:
		return
	var cd_rem := player.get_shuriken_cooldown_remaining()
	if (not shuriken_regen_active and cd_rem <= 0.0) or (player.shuriken_ammo >= 10 and cd_rem <= 0.0):
		if _last_hud_tenths != -1:
			_last_hud_tenths = -1
			hud.set_shuriken_regen_progress(false, 0.0)
		return
	var display_secs := maxf(0.1, maxf(shuriken_regen_countdown, cd_rem))
	var tenths := int(round(display_secs * 10.0))
	if tenths != _last_hud_tenths or player.shuriken_ammo <= 0:
		_last_hud_tenths = tenths
		hud.set_shuriken_regen_progress(true, display_secs)
		if player.shuriken_ammo <= 0:
			hud.set_custom_ammo_banner_text("SHURIKEN RECHARGING (%.1fs) — KEEP MOVING!" % display_secs)


func _configure_boss_stage_state() -> void:
	giant_shuriken_unlocked = false
	_giant_rearm_timer = 0.0
	_boss_defeated_handled = false
	total_enemies = 10
	enemies_eliminated = 0
	_clear_pickups()
	_stop_shuriken_regen()

	if camera_node and is_instance_valid(camera_node):
		camera_node.offset = Vector2.ZERO
		camera_node.zoom = Vector2(0.82, 0.82)
		camera_node.global_position = Vector2(585.0, 270.0)

	if extraction_gate:
		extraction_gate.visible = false
		extraction_gate.set_deferred("monitoring", false)
		extraction_gate.set_deferred("monitorable", false)

	if player:
		player.initial_shuriken_count = 10
		player.max_shuriken_ammo = 10
		player.allow_shuriken_recovery = false
		player.shuriken_cooldown = REGEN_INTERVAL_SECONDS
		player.enforce_throw_cooldown_in_attempt = true
		player._shuriken_timer = 0.0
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
		horizon_haze.color = Color(0.66, 0.05, 0.12, 0.24)


func _announce_boss_intro() -> void:
	if hud and not level_completed and not _boss_defeated_handled:
		hud.show_boss_intro_banner(
			"KYUUBI — THE NINE-TAILED FOX",
			"10 HP  •  1 SHURIKEN EVERY 6s  •  UNLOCK THE GIANT SHURIKEN!",
			2.4
		)


func _setup_enemies() -> void:
	total_enemies = 10
	enemies_eliminated = 0
	if kyuubi_boss:
		kyuubi_boss.hazards_container_ref = hazards_container
		if not kyuubi_boss.boss_health_changed.is_connected(_on_boss_health_changed):
			kyuubi_boss.boss_health_changed.connect(_on_boss_health_changed)
		if not kyuubi_boss.boss_phase_changed.is_connected(_on_boss_phase_changed):
			kyuubi_boss.boss_phase_changed.connect(_on_boss_phase_changed)
		if not kyuubi_boss.boss_weakened_ready_for_finale.is_connected(_on_boss_weakened_ready_for_finale):
			kyuubi_boss.boss_weakened_ready_for_finale.connect(_on_boss_weakened_ready_for_finale)
		if not kyuubi_boss.boss_earthbreaker_triggered.is_connected(_on_boss_earthbreaker_triggered):
			kyuubi_boss.boss_earthbreaker_triggered.connect(_on_boss_earthbreaker_triggered)
		if not kyuubi_boss.boss_flame_vents_requested.is_connected(_on_boss_flame_vents_requested):
			kyuubi_boss.boss_flame_vents_requested.connect(_on_boss_flame_vents_requested)
		if not kyuubi_boss.boss_defeated.is_connected(_on_boss_defeated):
			kyuubi_boss.boss_defeated.connect(_on_boss_defeated)
	if hud:
		hud.update_targets(0, 10)


func _physics_process(delta: float) -> void:
	if camera_node and is_instance_valid(camera_node) and camera_node.offset != Vector2.ZERO:
		camera_node.offset = Vector2.ZERO

	if not player or not player.is_alive:
		return

	# Keep challenger inside the left & central playable arena clear of the east shrine ward chasm
	if player.global_position.x < ARENA_PLAYER_MIN_X or player.global_position.x > ARENA_PLAYER_MAX_X:
		player.global_position.x = clampf(player.global_position.x, ARENA_PLAYER_MIN_X, ARENA_PLAYER_MAX_X)
		if (player.global_position.x <= ARENA_PLAYER_MIN_X and player.velocity.x < 0.0) or (player.global_position.x >= ARENA_PLAYER_MAX_X and player.velocity.x > 0.0):
			player.velocity.x = 0.0

	if level_completed or _boss_defeated_handled or player.input_disabled:
		return

	if giant_shuriken_unlocked:
		if shuriken_regen_active:
			_stop_shuriken_regen()
		if _giant_rearm_timer > 0.0:
			_giant_rearm_timer = maxf(0.0, _giant_rearm_timer - delta)
			if _giant_rearm_timer <= 0.0 and player.shuriken_ammo <= 0:
				_arm_giant_shuriken_for_finale()
		return

	if player.shuriken_ammo >= 10:
		if shuriken_regen_active:
			_stop_shuriken_regen()
		elif player.get_shuriken_cooldown_remaining() > 0.0:
			_sync_regen_hud()
		return

	if not shuriken_regen_active:
		_ensure_regen_started_if_needed()

	# Single authoritative countdown: grants strictly 1 Shuriken on reaching zero
	shuriken_regen_countdown -= delta
	if shuriken_regen_countdown <= 0.0:
		player.restore_shuriken(1)
		if player.shuriken_ammo >= 10:
			player._shuriken_timer = 0.0
			_stop_shuriken_regen()
		else:
			shuriken_regen_countdown = REGEN_INTERVAL_SECONDS
			shuriken_regen_active = true
	_sync_regen_hud()


func _on_player_ammo_updated(current: int, _max_amount: int) -> void:
	_last_hud_tenths = -1
	if current < 10 and not giant_shuriken_unlocked and not _boss_defeated_handled and not level_completed:
		# Note: intentionally does NOT reset shuriken_regen_countdown if shuriken_regen_active is already true
		_ensure_regen_started_if_needed()
	elif current >= 10 and shuriken_regen_active:
		_stop_shuriken_regen()


func _on_boss_health_changed(current_hp: int, max_hp: int) -> void:
	enemies_eliminated = clampi(max_hp - current_hp, 0, max_hp)
	if hud:
		hud.update_boss_health(current_hp, max_hp)
		hud.update_targets(enemies_eliminated, max_hp)


func _on_boss_phase_changed(new_phase: int) -> void:
	if horizon_haze:
		if new_phase == 2:
			horizon_haze.color = Color(0.78, 0.07, 0.14, 0.30)
		elif new_phase >= 3:
			horizon_haze.color = Color(0.92, 0.08, 0.18, 0.38)
	if hud and not level_completed and not _boss_defeated_handled and not giant_shuriken_unlocked:
		if new_phase == 2:
			hud.show_boss_intro_banner(
				"PHASE II — UNLEASHED!",
				"EARTHBREAKER, FIREBALL BARRAGES & FLAME VENTS AWAKEN",
				1.9
			)
		elif new_phase >= 3:
			hud.show_boss_intro_banner(
				"PHASE III — NINE-TAILED FURY!",
				"STAY MOBILE ACROSS THE PLATFORMS!",
				1.9
			)


func _on_boss_weakened_ready_for_finale() -> void:
	if giant_shuriken_unlocked or _boss_defeated_handled or level_completed:
		return
	giant_shuriken_unlocked = true
	_stop_shuriken_regen()
	_giant_rearm_timer = 0.0
	_clear_active_projectiles()
	_freeze_all_arena_hazards()
	_arm_giant_shuriken_for_finale()
	if hud:
		hud.show_boss_intro_banner(
			"GIANT SHURIKEN UNLOCKED!",
			"ALL 10 HITS LANDED — STRIKE KYUUBI WITH THE FINAL BLOW!",
			2.6
		)


func _arm_giant_shuriken_for_finale() -> void:
	if not player or _boss_defeated_handled or level_completed:
		return
	_stop_shuriken_regen()
	player.max_shuriken_ammo = 1
	player.shuriken_ammo = 1
	player.shuriken_cooldown = 0.18
	player.enforce_throw_cooldown_in_attempt = false
	player._shuriken_timer = 0.0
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
		_giant_rearm_timer = 0.70
		if hud:
			hud.set_custom_ammo_banner_text("MISSED — RE-ARMING GIANT SHURIKEN!")


func _on_boss_earthbreaker_triggered(_slam_origin: Vector2, _phase: int) -> void:
	# Clean impact visual without screen shake
	pass


func _on_boss_flame_vents_requested(phase: int) -> void:
	# Coordinate at most 1 (P2) or 2 non-adjacent (P3) IDLE flame vents cleanly; never all simultaneously
	if not hazards_container or giant_shuriken_unlocked or _boss_defeated_handled or level_completed:
		return
	var vents: Array[NinjaFireVent] = []
	var busy_count := 0
	for child in hazards_container.get_children():
		if child is NinjaFireVent:
			vents.append(child as NinjaFireVent)
			if child.get_phase() != NinjaFireVent.VentPhase.IDLE:
				busy_count += 1
	if vents.size() <= 1 or busy_count >= vents.size() - 1:
		return
	var desired := 1 if phase <= 2 else mini(2, vents.size() - 1 - busy_count)
	var activated := 0
	var last_x := -999.0
	for v in vents:
		if activated >= desired:
			break
		if v.get_phase() == NinjaFireVent.VentPhase.IDLE and absf(v.global_position.x - last_x) >= 210.0:
			v._cycle_timer = v.idle_duration
			v._evaluate_phase(true)
			last_x = v.global_position.x
			activated += 1


func _on_boss_defeated() -> void:
	if _boss_defeated_handled or level_completed:
		return
	_boss_defeated_handled = true
	enemies_eliminated = total_enemies
	_stop_shuriken_regen()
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
	_stop_shuriken_regen()
	_clear_active_projectiles()
	super._on_player_died()


func _on_rewarded_revive_requested() -> void:
	super._on_rewarded_revive_requested()
	if not player:
		return
	if giant_shuriken_unlocked or (kyuubi_boss and kyuubi_boss.is_weakened_for_giant_shuriken()):
		_arm_giant_shuriken_for_finale()
	else:
		_stop_shuriken_regen()
		player.initial_shuriken_count = 10
		player.max_shuriken_ammo = 10
		player.allow_shuriken_recovery = false
		player.shuriken_cooldown = REGEN_INTERVAL_SECONDS
		player.enforce_throw_cooldown_in_attempt = true
		player._shuriken_timer = 0.0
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
