class_name CastleOfLiesTestRunner
extends Node

## Automated test suite for Castle of Lies — World 1: Castle of Shadows, Stage 1: Forgotten Entrance.
## Verifies:
## - Preserved MainMenu -> 4-World / 20-Stage Castle Menu
## - Isolated SaveManager col_* persistence
## - 2D Side-Scrolling Arcade Camera & Small Devil Warrior (horns, tail, Shadow Blade) + 1 Double Jump
## - Two mandatory Double-Jump challenges (Cistern Chasm +136px & Sanctum Parapet +128px)
## - Active-window Sword Swing melee (2-phase anim, cooldown anti-spam, facing + proximity enforced)
## - Instant 1-hit death when player touches living enemies (with Hit -> Death anim), zero shield/deflect HUD
## - Classic 4-button >= 100px mobile-friendly HUD (Left, Right, Metallic Sword, Jump)
## - Multi-directional Castle Blade Enemies, seamless collapsing floors, sudden spikes, Gate Lock -> Unlock.

var passed_count: int = 0
var failed_count: int = 0
@export var auto_quit: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not auto_quit:
		return
	print("\n============================================================")
	print("   CASTLE OF LIES — STAGE 1: SHADOW BLADE TEST SUITE   ")
	print("============================================================\n")

	await run_all_tests()

	print("\n============================================================")
	print("  CASTLE OF LIES RESULTS: %d PASSED, %d FAILED" % [passed_count, failed_count])
	print("============================================================\n")

	var exit_code := 1 if failed_count > 0 else 0
	var tree := get_tree()
	await _settle_frames(2)
	tree.quit.call_deferred(exit_code)


func assert_true(condition: bool, test_name: String) -> void:
	if condition:
		print("  [PASS] %s" % test_name)
		passed_count += 1
	else:
		printerr("  [FAIL] %s" % test_name)
		failed_count += 1


func assert_eq(actual, expected, test_name: String) -> void:
	if actual == expected:
		print("  [PASS] %s" % test_name)
		passed_count += 1
	else:
		printerr("  [FAIL] %s - Expected: %s, Got: %s" % [test_name, str(expected), str(actual)])
		failed_count += 1


func _settle_frames(count: int = 3) -> void:
	for _i in range(count):
		await get_tree().physics_frame


func run_all_tests() -> void:
	await test_main_menu_and_castle_menu_preserved()
	test_save_manager_col_isolation_and_compat()
	await test_stuck_controls_fix_stages_1_and_2()
	await test_enemy_spike_immunity_stages_1_2_3()
	await test_enemy_ai_navigation_scenarios()
	await test_camera_scale_devil_movement_and_double_jumps()
	await test_sword_swing_hitbox_contact_death_and_4btn_hud()
	await test_no_attempts_and_rewarded_revive_rules()
	await test_blade_enemies_traps_gate_lock_and_victory()
	await test_stage_2_shadowed_vault_and_shadow_assassin()
	await test_stage_3_gargoyle_battlement_and_hunter()
	await test_all_stage3_gargoyles_independent_combat()
	await test_stage_4_cursed_sentinel()
	await test_stage_5_iron_gauntlet()


func test_main_menu_and_castle_menu_preserved() -> void:
	print("\n--- TEST: Preserved Main Menu Card & 4-World Castle Menu (Stage 5 Registration) ---")
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()

	var main_menu: Control = (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate()
	add_child(main_menu)
	await _settle_frames(2)

	var col_card := main_menu.get_node_or_null("MarginContainer/VBoxContainer/CardsGrid/CardCastleOfLies") as BaseButton
	var status_lbl := main_menu.get_node_or_null("MarginContainer/VBoxContainer/CardsGrid/CardCastleOfLies/VBox/Status") as Label
	assert_true(col_card != null and status_lbl != null, "Main menu keeps CardCastleOfLies")
	assert_true(status_lbl.text == "▶ PLAY NOW", "Main menu Castle of Lies active")
	main_menu.queue_free()
	await _settle_frames(2)

	SaveManager.col_highest_unlocked_level = 1
	SaveManager.col_completed_levels = []
	var col_menu: CastleOfLiesMenu = (load("res://scenes/castle_of_lies/col_menu.tscn") as PackedScene).instantiate()
	add_child(col_menu)
	await _settle_frames(2)

	assert_eq(CastleOfLiesMenu.WORLD_DEFS.size(), 4, "Castle menu keeps 4 Worlds")
	assert_eq(CastleOfLiesMenu.TOTAL_STAGES, 20, "Castle menu keeps 20 planned stages")
	assert_eq(CastleOfLiesMenu.HIGHEST_IMPLEMENTED_STAGE, 5, "Castle menu registers Stage 5 as highest active stage")
	var b1 := col_menu.get_level_button(1)
	var b2 := col_menu.get_level_button(2)
	var b3 := col_menu.get_level_button(3)
	var b4 := col_menu.get_level_button(4)
	var b5 := col_menu.get_level_button(5)
	var b6 := col_menu.get_level_button(6)
	assert_eq((b1.get_child(0).get_child(1) as Label).text, "Forgotten Entrance", "Stage 1 preserves Forgotten Entrance")
	assert_eq((b2.get_child(0).get_child(1) as Label).text, "Shadowed Vault", "Stage 2 preserves Shadowed Vault")
	assert_eq((b3.get_child(0).get_child(1) as Label).text, "Gargoyle Battlement", "Stage 3 preserves Gargoyle Battlement")
	assert_eq((b4.get_child(0).get_child(1) as Label).text, "The Cursed Sentinel", "Stage 4 preserves The Cursed Sentinel")
	assert_eq((b5.get_child(0).get_child(1) as Label).text, "The Iron Gauntlet", "Stage 5 named The Iron Gauntlet")
	assert_eq((b2.get_child(0).get_child(2) as Label).text, "LOCKED", "Stage 2 stays locked before Stage 1 clear")
	assert_eq((b3.get_child(0).get_child(2) as Label).text, "LOCKED", "Stage 3 stays locked before Stage 2 clear")
	assert_eq((b4.get_child(0).get_child(2) as Label).text, "LOCKED", "Stage 4 stays locked before Stage 3 clear")
	assert_eq((b5.get_child(0).get_child(2) as Label).text, "LOCKED", "Stage 5 stays locked before Stage 4 clear")
	assert_eq((b6.get_child(0).get_child(2) as Label).text, "IN DEVELOPMENT", "Stage 6 (World 2) stays in development")

	SaveManager.complete_col_level(1, 3)
	await _settle_frames(2)
	assert_eq((b2.get_child(0).get_child(2) as Label).text, "ENTER CASTLE", "Completing Stage 1 unlocks Stage 2 immediately")
	SaveManager.complete_col_level(2, 3)
	await _settle_frames(2)
	assert_eq((b3.get_child(0).get_child(2) as Label).text, "ENTER CASTLE", "Completing Stage 2 unlocks Stage 3 immediately")
	SaveManager.complete_col_level(3, 3)
	await _settle_frames(2)
	assert_eq((b4.get_child(0).get_child(2) as Label).text, "ENTER CASTLE", "Completing Stage 3 unlocks Stage 4 immediately")
	SaveManager.complete_col_level(4, 3)
	await _settle_frames(2)
	assert_eq((b5.get_child(0).get_child(2) as Label).text, "ENTER CASTLE", "Completing Stage 4 unlocks Stage 5 immediately")

	col_menu.queue_free()
	await _settle_frames(2)
	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	SaveManager.save_data()


func test_save_manager_col_isolation_and_compat() -> void:
	print("\n--- TEST: SaveManager col_* Progression Isolation ---")
	var orig_ch_high := SaveManager.highest_unlocked_level
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_ch_stars := SaveManager.stage_stars.duplicate()
	var orig_bb_high := SaveManager.bb_highest_unlocked_level
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars := SaveManager.bb_stage_stars.duplicate()
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()

	SaveManager._apply_dict({
		"schema_version": 2,
		"highest_unlocked_level": 5,
		"completed_levels": [1, 2],
		"bb_highest_unlocked_level": 4,
		"bb_completed_levels": [1, 2, 3],
		"nn_highest_unlocked_level": 20,
		"nn_completed_levels": [1, 20],
	})
	assert_eq(SaveManager.col_highest_unlocked_level, 1, "Legacy save defaults col_highest_unlocked_level = 1")
	SaveManager.complete_col_level(1, 3)
	assert_true(SaveManager.is_col_level_completed(1), "Castle Stage 1 marked completed")
	assert_eq(SaveManager.get_col_level_stars(1), 3, "Castle Stage 1 stars = 3")
	assert_eq(SaveManager.completed_levels, [1, 2], "Coin Hell save untouched")
	assert_eq(SaveManager.bb_completed_levels, [1, 2, 3], "Bullet Betrayal save untouched")
	assert_eq(SaveManager.nn_completed_levels, [1, 20], "Ninja Nightmare save untouched")

	SaveManager.highest_unlocked_level = orig_ch_high
	SaveManager.completed_levels.assign(orig_ch_comp)
	SaveManager.stage_stars = orig_ch_stars
	SaveManager.bb_highest_unlocked_level = orig_bb_high
	SaveManager.bb_completed_levels.assign(orig_bb_comp)
	SaveManager.bb_stage_stars = orig_bb_stars
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	SaveManager.save_data()


func test_camera_scale_devil_movement_and_double_jumps() -> void:
	print("\n--- TEST: Arcade Camera, Small Devil Warrior & Two Mandatory Double-Jump Challenges ---")
	var lvl: ColLevel1 = (load("res://scenes/castle_of_lies/col_level_1.tscn") as PackedScene).instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p: ColPlayer = lvl.player
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	assert_true(p != null and p is CharacterBody2D and p.is_alive, "ColPlayer active CharacterBody2D")
	assert_true(cam != null and cam.zoom == Vector2.ONE, "Camera2D maintains 1:1 Retro Rage Arcade scale")
	assert_eq(cam.limit_bottom, 540, "Camera2D bottom bound matches 960x540")

	var nn_idle: Texture2D = load("res://assets/sprites/nn_ninja_idle.png")
	assert_true(
		p.sprite.texture == ColPlayer.TEX_IDLE
		and p.sprite.texture.resource_path.ends_with("col_devil_idle.png")
		and p.sprite.texture != nn_idle,
		"Player uses bespoke Small Devil Warrior sprites (not Shadow or Ninja)"
	)
	assert_true(
		ColPlayer.TEX_ATTACK_1 != ColPlayer.TEX_ATTACK_2
		and ColPlayer.TEX_HIT != ColPlayer.TEX_DEATH
		and ColPlayer.TEX_RUN_1 != ColPlayer.TEX_RUN_3,
		"Devil Warrior has distinct windup/cleave sword, hit, death, and animated tail run frames"
	)
	assert_true(p.sprite.texture.get_height() >= nn_idle.get_height(), "Devil Warrior scale matches/exceeds arcade scale")

	# Primary jump -> Double Jump -> Landing reset
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _i in range(8):
		await get_tree().physics_frame
	assert_eq(p.air_jumps_remaining, 1, "1 air double jump available")
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	assert_eq(p.air_jumps_remaining, 0, "Double jump consumes single air slot")
	for _l in range(70):
		await get_tree().physics_frame
		if p.is_on_floor():
			break
	assert_eq(p.air_jumps_remaining, 1, "Landing resets double jump to 1")

	# Double Jump Challenge #1: Cistern Chasm -> Upper Keep Bastion (+136px climb)
	p.reset_for_spawn(Vector2(1152, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _s in range(48):
		await get_tree().physics_frame
	p.touch_right = false
	assert_true(not (p.is_alive and p.is_on_floor() and p.global_position.x >= 1310.0 and p.global_position.y < 300.0),
		"Cistern Bastion (+136px) CANNOT be cleared with single jump")

	p.reset_for_spawn(Vector2(1152, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _a in range(17):
		await get_tree().physics_frame
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _b in range(46):
		await get_tree().physics_frame
		if p.global_position.x >= 1350.0 and p.is_on_floor() and p.global_position.y < 300.0:
			break
	p.touch_right = false
	assert_true(p.is_alive and p.is_on_floor() and p.global_position.x >= 1310.0 and p.global_position.y <= 284.0,
		"Double Jump reliably clears Cistern Chasm onto Upper Keep (%s)" % str(p.global_position))

	# Double Jump Challenge #2: Sanctum Parapet (+128px climb across Trap_Collapse_3 gap)
	p.reset_for_spawn(Vector2(2652, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _s2 in range(48):
		await get_tree().physics_frame
	p.touch_right = false
	assert_true(not (p.is_alive and p.is_on_floor() and p.global_position.x >= 2776.0 and p.global_position.y < 300.0),
		"Sanctum Parapet (+128px) CANNOT be cleared with single jump alone")

	p.reset_for_spawn(Vector2(2652, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _a2 in range(16):
		await get_tree().physics_frame
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _b2 in range(52):
		await get_tree().physics_frame
		if p.global_position.x >= 2825.0:
			p.touch_right = false
		if p.global_position.x >= 2790.0 and p.is_on_floor() and p.global_position.y < 300.0:
			break
	p.touch_right = false
	assert_true(p.is_alive and p.is_on_floor() and p.global_position.x >= 2776.0 and p.global_position.y <= 292.0,
		"Double Jump reliably clears Trap_Collapse_3 up onto Sanctum Parapet (%s)" % str(p.global_position))

	lvl.queue_free()
	await _settle_frames(2)


func test_sword_swing_hitbox_contact_death_and_4btn_hud() -> void:
	print("\n--- TEST: Active Sword Swing Hitbox, 1-Hit Contact Death & Large 4-Button HUD (No Shield/Deflect) ---")
	var lvl: ColLevel1 = (load("res://scenes/castle_of_lies/col_level_1.tscn") as PackedScene).instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p: ColPlayer = lvl.player
	var hud: ColHUD = lvl.hud
	var metrics := hud.get_touch_layout_metrics()
	assert_eq(metrics["button_count"], 4, "HUD has exactly 4 classic arcade buttons (Left, Right, Sword, Jump)")
	assert_true(
		metrics["left_size"].x >= 100.0 and metrics["right_size"].x >= 100.0
		and metrics["blade_size"].x >= 100.0 and metrics["jump_size"].x >= 100.0,
		"Touch buttons resized to large >= 100px mobile arcade scale (%s)" % str(metrics["blade_size"])
	)
	assert_true(
		hud.blade_btn.texture_normal.resource_path.ends_with("col_btn_sword.png")
		and hud.blade_btn.texture_normal.get_width() == 128,
		"Sword button uses crisp 128x128 metallic sword silhouette"
	)
	assert_true(
		not InputMap.has_action("col_deflect")
		and not p.has_method("try_activate_deflect")
		and not p.has_method("try_deflect_incoming_attack")
		and p.get_node_or_null("DeflectGlint") == null
		and hud.get_node_or_null("TouchControls/DeflectBtn") == null
		and hud.get_node_or_null("TouchControls/ShieldBtn") == null
		and hud.get_node_or_null("TopBar/Margin/HBox/DeflectBox") == null
		and hud.get_node_or_null("TopBar/Margin/HBox/ShieldBox") == null
		and hud.get_node_or_null("TouchControls/ShurikenBtn") == null
		and hud.get_node_or_null("TouchControls/FireBtn") == null,
		"Zero Shield, Deflect, Shuriken, or Gun mechanics anywhere in Player/HUD/Input"
	)

	var enemy1: ColEnemyBlade = lvl.get_node("Enemies/BladeEnemy_1_HallWest")
	enemy1.set_physics_process(false)

	# Distance check: swinging across full active window from >= 145px away MUST NOT hit enemy
	p.reset_for_spawn(Vector2(615, 414))
	enemy1.position = Vector2(760, 414)
	await _settle_frames(2)
	assert_true(p.try_attack_blade(), "Sword swing initiates cleanly")
	assert_true(not p.try_attack_blade(), "Overlapping sword press blocked during swing/cooldown")
	await _settle_frames(15)
	assert_eq(enemy1.current_health, 2, "Distant enemy takes 0 damage across entire active swing")

	# Facing check: close enemy BEHIND player MUST NOT be hit across full active window
	for _c0 in range(10):
		await get_tree().physics_frame
	p.reset_for_spawn(Vector2(730, 414))
	p.facing_direction = -1
	p._update_facing()
	enemy1.position = Vector2(760, 414)  # 30px right (behind left-facing Devil!)
	await _settle_frames(2)
	assert_true(p.try_attack_blade(), "Facing-away sword swing initiates")
	await _settle_frames(15)
	assert_eq(enemy1.current_health, 2, "Sword facing away misses enemy behind player across entire swing")

	# Close-range facing Hit 1 -> active cleave anim + hit reaction; Single swing max 1 hit!
	for _c1 in range(10):
		await get_tree().physics_frame
	enemy1.set_physics_process(true)
	p.reset_for_spawn(Vector2(716, 414))
	p.facing_direction = 1
	p._update_facing()
	enemy1.position = Vector2(758, 414)  # 42px in front
	await _settle_frames(2)
	assert_true(p.try_attack_blade(), "Close-range facing swing starts with windup")
	assert_true(p.sprite.texture == ColPlayer.TEX_ATTACK_1, "Swing phase 1 displays overhead windup pose")
	await _settle_frames(5)
	assert_true(p.sprite.texture == ColPlayer.TEX_ATTACK_2 and p.is_blade_hitbox_active(),
		"Swing phase 2 enters active cleave pose with active hitbox")
	await _settle_frames(10)
	assert_eq(enemy1.current_health, 1, "Single sword swing deals strictly 1 damage (no instant-kill glitch)")
	assert_eq(enemy1.current_state, ColEnemyBlade.State.HIT_STUN, "Blade Enemy enters hit stun after Hit 1")
	assert_true(enemy1.sprite.texture == ColEnemyBlade.TEX_HIT, "Blade Enemy renders hit animation frame")

	# Hit 2 defeats enemy
	for _c2 in range(15):
		await get_tree().physics_frame
	enemy1.position = Vector2(754, 414)
	p.position = Vector2(716, 414)
	p.facing_direction = 1
	p._update_facing()
	assert_true(p.try_attack_blade(), "Follow-up swing after cooldown initiates")
	await _settle_frames(8)
	assert_true(not enemy1.is_enemy_alive(), "Sword Hit 2 defeats Blade Enemy")
	assert_eq(enemy1.current_state, ColEnemyBlade.State.DYING, "Blade Enemy enters death collapse state")
	assert_true(enemy1.sprite.texture == ColEnemyBlade.TEX_DEATH, "Blade Enemy renders death sprite")

	# Immediate 1-hit contact death when walking into living enemy without swinging
	for _w0 in range(28):
		await get_tree().physics_frame
	p.reset_for_spawn(Vector2(692, 414))
	enemy1.reset_enemy()
	enemy1.position = Vector2(722, 414)
	await _settle_frames(2)
	p.touch_right = true
	var saw_hit_flash := false
	for _m in range(20):
		await get_tree().physics_frame
		if not p.is_alive:
			saw_hit_flash = (p.sprite.texture == ColPlayer.TEX_HIT)
			break
	p.touch_right = false
	assert_true(not p.is_alive and p.last_death_cause.contains("Touched"),
		"Touching living enemy kills Devil Warrior immediately on contact (%s)" % p.last_death_cause)
	assert_true(saw_hit_flash, "Player briefly flashes Devil Hit pose on fatal enemy contact")
	await _settle_frames(10)
	assert_true(p.sprite.texture == ColPlayer.TEX_DEATH, "Player transitions from Hit pose to Devil Death pose")

	lvl.queue_free()
	await _settle_frames(2)


func test_blade_enemies_traps_gate_lock_and_victory() -> void:
	print("\n--- TEST: Multi-Directional Enemies, Seamless Collapsing Floors, Gate Lock -> Unlock ---")
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()

	var lvl: ColLevel1 = (load("res://scenes/castle_of_lies/col_level_1.tscn") as PackedScene).instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p: ColPlayer = lvl.player
	var hud: ColHUD = lvl.hud
	var c1: ColCollapsingFloor = lvl.trap_collapse_threshold
	var c3: ColCollapsingFloor = lvl.trap_collapse_sanctum
	var s1: ColSpikeTrap = lvl.trap_spike_corridor

	# Check enemies enter from multiple directions (not all same direction) & zero advanced enemies
	var enemies := get_tree().get_nodes_in_group("col_enemies")
	var left_movers := 0
	var right_movers := 0
	var all_basic_blade := true
	for e in enemies:
		if lvl.is_ancestor_of(e):
			if not (e is ColEnemyBlade):
				all_basic_blade = false
			if (e as ColEnemyBlade).initial_facing < 0:
				left_movers += 1
			else:
				right_movers += 1
	assert_true(all_basic_blade and lvl.total_enemies >= 5, "Stage 1 contains strictly basic Blade Enemies (no advanced Stage 2+ enemies)")
	assert_true(left_movers > 0 and right_movers > 0,
		"Blade Enemies emerge from opposite directions (R->L=%d, L->R=%d)" % [left_movers, right_movers])

	# Verify dormant doorway enemy wakes behind player moving Left -> Right
	var e2: ColEnemyBlade = lvl.get_node("Enemies/BladeEnemy_2_ArchRearAmbush")
	assert_eq(e2.current_state, ColEnemyBlade.State.DORMANT, "Archway ambush enemy starts dormant inside alcove")
	p.reset_for_spawn(Vector2(980, 414))
	await _settle_frames(4)
	assert_true(e2.visible and e2.current_state != ColEnemyBlade.State.DORMANT,
		"Archway enemy steps out behind player approaching from opposite direction")

	# Verify seamless collapsing floors have zero visible gap underneath while intact
	var safe_floor_tex := (lvl.get_node("Terrain/Hall_Gatehouse_West/FloorTile") as TextureRect).texture
	assert_true(c1.visual_rect.texture == safe_floor_tex and c1.underneath_mask != null and c1.underneath_mask.visible,
		"Collapsing floor matches solid stone texture with continuous UnderneathMask (zero visible gap below)")
	assert_true(c3.underneath_mask != null and c3.underneath_mask.visible,
		"Sanctum collapsing slab hides chasm seamlessly underneath before stepping")
	assert_true(not s1.sprite.visible and not s1.is_active(), "Hidden spike trap starts completely invisible")

	# Verify ExitGate stays LOCKED while enemies remain alive
	assert_true(not lvl.is_exit_unlocked and lvl.exit_lock_bars.visible, "Sanctum Exit Gate starts locked with portcullis bars")
	p.reset_for_spawn(Vector2(3250, 414))
	await _settle_frames(4)
	assert_true(not lvl.level_completed and not hud.victory_overlay.visible,
		"Reaching Exit Gate while enemies remain alive does NOT complete Stage 1")

	# Step on Trap_Collapse_1 -> collapses immediately (hides UnderneathMask) -> pit death -> Retry restores all cleanly
	p.reset_for_spawn(Vector2(478, 412))
	await _settle_frames(4)
	assert_true(c1.is_collapsed() and not c1.underneath_mask.visible, "Collapsing slab breaks & drops immediately underfoot")
	for _f in range(70):
		await get_tree().physics_frame
		if not p.is_alive:
			break
	assert_true(not p.is_alive, "Collapsed floor leads to lethal fall")
	for _d in range(30):
		await get_tree().physics_frame
		if hud.death_overlay.visible:
			break
	hud.death_retry_btn.pressed.emit()
	await _settle_frames(3)
	assert_true(not c1.is_collapsed() and c1.underneath_mask.visible, "Retry restores collapsing slab & seamless masonry cleanly")
	assert_true(e2.current_state == ColEnemyBlade.State.DORMANT, "Retry resets dormant archway ambush cleanly")

	# Step on hidden spike trap -> sudden emergence -> Retry re-conceals cleanly
	p.reset_for_spawn(Vector2(s1.global_position.x, 414))
	await _settle_frames(3)
	assert_true(s1.is_active() and s1.sprite.visible and not p.is_alive, "Sudden floor spikes emerge and kill immediately")
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_true(not s1.is_active() and not s1.sprite.visible, "Retry hides floor spikes cleanly")

	# Kill ALL enemies in stage -> ExitGate unlocks -> walking to ExitGate alive completes Stage 1!
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl.is_ancestor_of(e):
			var enemy := e as ColEnemyBlade
			enemy.visible = true
			enemy.current_state = ColEnemyBlade.State.PATROL
			enemy.take_blade_hit(1)
			enemy.take_blade_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_defeated, lvl.total_enemies, "All Stage 1 enemies defeated (%d/%d)" % [lvl.enemies_defeated, lvl.total_enemies])
	assert_true(lvl.is_exit_unlocked and not lvl.exit_lock_bars.visible,
		"Sanctum Exit Gate unlocks immediately once EVERY enemy is defeated")

	p.reset_for_spawn(Vector2(3250, 414))
	await _settle_frames(4)
	assert_true(lvl.level_completed and hud.victory_overlay.visible,
		"Reaching unlocked Exit Gate alive completes Stage 1")
	assert_true(SaveManager.is_col_level_completed(1), "SaveManager records Castle Stage 1 cleared")

	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	SaveManager.save_data()
	get_tree().paused = false
	lvl.queue_free()
	await _settle_frames(2)


func _tree_has_attempt_or_death_counter(node: Node) -> bool:
	if node is Label:
		var upper := (node as Label).text.to_upper()
		if "ATTEMPT" in upper or "DEATH COUNT" in upper or "DEATHS:" in upper:
			return true
	for c in node.get_children():
		if _tree_has_attempt_or_death_counter(c):
			return true
	return false


func test_no_attempts_and_rewarded_revive_rules() -> void:
	print("\n--- TEST: No Attempt Counting & Arcade Rewarded-Ad Revive Rules ---")
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()

	var lvl: ColLevel1 = (load("res://scenes/castle_of_lies/col_level_1.tscn") as PackedScene).instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p: ColPlayer = lvl.player
	var hud: ColHUD = lvl.hud
	var e1: ColEnemyBlade = lvl.get_node("Enemies/BladeEnemy_1_HallWest")
	var s1: ColSpikeTrap = lvl.trap_spike_corridor

	# 1. Verify zero attempt/death counter anywhere in level, HUD, menus
	assert_true(
		hud.get_node_or_null("TopBar/Margin/HBox/AttemptsBox") == null
		and hud.get("attempts_label") == null
		and lvl.get("attempts_count") == null
		and not _tree_has_attempt_or_death_counter(hud),
		"Zero attempt or death counters exist anywhere in Castle of Lies HUD or stage"
	)

	# Establish safe anchor progress & defeat Enemy 1 BEFORE dying onto Spike Trap 1
	p.reset_for_spawn(Vector2(620, 414))
	await _settle_frames(8)  # record verified safe foothold at x=620
	e1.take_blade_hit(1)
	e1.take_blade_hit(1)
	await _settle_frames(2)
	assert_true(not e1.is_enemy_alive() and lvl.enemies_defeated == 1, "Pre-death progress: Enemy 1 defeated (1/7)")

	# Die directly on Spike Trap 1 (active trap at x=885)
	p.position = Vector2(s1.global_position.x, 414)
	p.last_death_position = p.position
	s1.trigger_spikes()
	await _settle_frames(4)
	for _w in range(28):
		await get_tree().physics_frame
		if hud.death_overlay.visible:
			break
	assert_true(not p.is_alive and hud.death_overlay.visible, "Death overlay displays after trap fatality")
	assert_true(hud.death_revive_btn != null and hud.death_retry_btn != null and not _tree_has_attempt_or_death_counter(hud),
		"Death screen shows rewarded continue + retry without attempt or death counts")

	# 2. Unavailable / failed ad MUST NOT consume revive and keeps Retry enabled
	AdManager.enable_mock_mode(false)
	AdManager.simulate_mock_load_failure(AdManager.AdErrorType.NO_FILL, 3, "No fill")
	await _settle_frames(2)
	assert_true(hud.death_revive_btn.disabled and not hud.death_retry_btn.disabled,
		"Unavailable/failed ad keeps Revive disabled and Retry enabled")
	assert_true(hud.revives_used_in_run == 0 and GameManager.can_revive_this_run(),
		"Unavailable/failed ad does NOT consume revive allowance")

	# 3. Cancelled ad (dismissed without earning reward) MUST NOT consume revive allowance
	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	await _settle_frames(1)
	assert_true(not hud.death_revive_btn.disabled, "Ready rewarded ad enables Continue button")
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(not p.is_alive and hud.death_overlay.visible, "Cancelled ad does NOT revive player")
	assert_true(hud.revives_used_in_run == 0 and GameManager.can_revive_this_run(),
		"Cancelled ad preserves revive opportunity")
	assert_true(not hud.death_retry_btn.disabled, "Normal Retry stays available after cancelled ad")

	# 4. Successful rewarded ad revives safely & preserves stage progress
	AdManager.set_mock_ad_available(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(4)
	assert_true(p.is_alive and not hud.death_overlay.visible and not get_tree().paused,
		"Completed rewarded ad revives Devil Warrior cleanly and unpauses gameplay")
	assert_true(hud.revives_used_in_run == 1 and GameManager.revives_used_this_run == 1,
		"Rewarded revive consumes strictly 1/1 run allowance")
	assert_true(not e1.is_enemy_alive() and lvl.enemies_defeated == 1,
		"Rewarded revive preserves defeated enemies (Stage progress NOT reset)")
	assert_true(
		absf(p.global_position.x - s1.global_position.x) > 44.0
		and p.is_position_safe_for_rescue(p.global_position),
		"Revived player placed at verified safe stone foothold outside active spikes & enemies (%s)" % str(p.global_position)
	)

	# 5. Second death in the same run CANNOT revive again; normal retry required
	for _pr in range(95):
		await get_tree().physics_frame
		if not p.is_revive_protected:
			break
	p.die("Second hit")
	for _w2 in range(28):
		await get_tree().physics_frame
		if hud.death_overlay.visible:
			break
	assert_true(not GameManager.can_revive_this_run() and hud.death_revive_btn.disabled,
		"Second death in same run locks out second rewarded revive")
	assert_true(not hud.death_retry_btn.disabled, "Second death keeps normal Retry enabled")

	# 6. Normal Retry resets entire stage & restores fresh 1-revive allowance
	hud.death_retry_btn.pressed.emit()
	await _settle_frames(4)
	assert_true(
		p.is_alive and lvl.enemies_defeated == 0 and e1.is_enemy_alive()
		and not s1.is_active() and hud.revives_used_in_run == 0 and GameManager.can_revive_this_run(),
		"Normal Retry restores enemies, traps, player spawn, and fresh 1-revive allowance"
	)

	# Verify Victory overlay contains zero attempt numbers
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl.is_ancestor_of(e):
			var be := e as ColEnemyBlade
			be.visible = true
			be.current_state = ColEnemyBlade.State.PATROL
			be.take_blade_hit(1)
			be.take_blade_hit(1)
	p.reset_for_spawn(Vector2(3250, 414))
	await _settle_frames(4)
	assert_true(lvl.level_completed and hud.victory_overlay.visible and not _tree_has_attempt_or_death_counter(hud),
		"Victory overlay displays cleanly with zero attempt or death counters")

	AdManager.disable_mock_mode()
	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	SaveManager.save_data()
	get_tree().paused = false
	lvl.queue_free()
	await _settle_frames(2)


func test_stage_2_shadowed_vault_and_shadow_assassin() -> void:
	print("\n--- TEST: World 1 Stage 2 (Shadowed Vault), Shadow Assassin, Traps, Revive & Completion ---")
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()

	var lvl2: ColLevel2 = (load("res://scenes/castle_of_lies/col_level_2.tscn") as PackedScene).instantiate()
	add_child(lvl2)
	await _settle_frames(4)

	var p: ColPlayer = lvl2.player
	var hud: ColHUD = lvl2.hud
	var a1: ColEnemyAssassin = lvl2.get_node("Enemies/ShadowAssassin_1_Threshold")
	var b1: ColEnemyBlade = lvl2.get_node("Enemies/BladeEnemy_1_MezzanineWarden")

	# 1. Stage 2 identity, Devil Warrior + 4 large arcade buttons, zero shield/health bar/attempts
	assert_eq(lvl2.stage_id, 2, "Stage 2 reports stage_id = 2")
	assert_eq(lvl2.stage_title, "W1-2: SHADOWED VAULT", "Stage 2 displays Shadowed Vault title")
	var metrics := hud.get_touch_layout_metrics()
	assert_eq(metrics["button_count"], 4, "Stage 2 HUD keeps 4 classic arcade buttons")
	assert_true(metrics["left_size"].x >= 100.0 and metrics["blade_size"].x >= 100.0 and metrics["jump_size"].x >= 100.0,
		"Stage 2 preserves large >= 100px button sizing")
	assert_true(
		not _tree_has_attempt_or_death_counter(hud)
		and hud.get_node_or_null("TouchControls/ShieldBtn") == null
		and hud.get_node_or_null("TouchControls/DeflectBtn") == null
		and p.sprite.texture == ColPlayer.TEX_IDLE,
		"Stage 2 preserves Devil Warrior, Shadow Blade only, zero health bar/shield/attempts"
	)

	# 2. Roster composition: mix of Shadow Assassins + Blade Soldiers, both approach directions
	var assassin_count := 0
	var blade_count := 0
	var left_facing := 0
	var right_facing := 0
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl2.is_ancestor_of(e):
			if e is ColEnemyAssassin:
				assassin_count += 1
				if (e as ColEnemyAssassin).initial_facing < 0:
					left_facing += 1
				else:
					right_facing += 1
			elif e is ColEnemyBlade:
				blade_count += 1
				if (e as ColEnemyBlade).initial_facing < 0:
					left_facing += 1
				else:
					right_facing += 1
	assert_eq(lvl2.total_enemies, assassin_count + blade_count, "All Stage 2 enemies registered accurately (%d)" % lvl2.total_enemies)
	assert_true(assassin_count >= 5 and blade_count >= 2, "Stage 2 features Shadow Assassins (%d) alongside Blade Soldiers (%d)" % [assassin_count, blade_count])
	assert_true(left_facing > 0 and right_facing > 0, "Stage 2 enemies attack from multiple directions")

	# 3. Shadow Assassin distinct design, agile stats, controlled short-distance dash (never teleports onto player)
	assert_true(a1 != null and ColEnemyAssassin.TEX_IDLE != ColEnemyBlade.TEX_IDLE,
		"Shadow Assassin uses bespoke dark-fantasy sprites distinct from Blade Enemy")
	assert_true(a1.patrol_speed > b1.patrol_speed and a1.chase_speed > b1.chase_speed,
		"Shadow Assassin is noticeably more agile than basic Blade Enemy")
	p.reset_for_spawn(Vector2(675, 414))
	a1.reset_enemy()
	a1.position = Vector2(825, 414)  # 150px gap inside dash_trigger [78..195]
	await _settle_frames(2)
	var saw_dash_prep := false
	var saw_dash := false
	var min_gap_during_dash := INF
	for _df in range(38):
		await get_tree().physics_frame
		if a1.current_state == ColEnemyAssassin.State.DASH_PREP and a1.sprite.texture == ColEnemyAssassin.TEX_DASH_PREP:
			saw_dash_prep = true
		if a1.current_state == ColEnemyAssassin.State.DASH and a1.sprite.texture == ColEnemyAssassin.TEX_DASH:
			saw_dash = true
		min_gap_during_dash = minf(min_gap_during_dash, absf(a1.global_position.x - p.global_position.x))
	assert_true(saw_dash_prep and saw_dash, "Shadow Assassin performs readable DASH_PREP crouch then controlled DASH advance")
	assert_true(p.is_alive and min_gap_during_dash >= 28.0,
		"Shadow Assassin dash NEVER teleports onto player or inflicts unavoidable dash overlap (min gap=%.1fpx)" % min_gap_during_dash)

	# Shadow Assassin distinct attack windup -> attack + kills on close melee & 1-hit contact death
	var saw_windup := false
	var saw_attack := false
	for _af in range(42):
		await get_tree().physics_frame
		if a1.current_state == ColEnemyAssassin.State.WINDUP and a1.sprite.texture == ColEnemyAssassin.TEX_WINDUP:
			saw_windup = true
		if a1.current_state == ColEnemyAssassin.State.ATTACK and a1.sprite.texture == ColEnemyAssassin.TEX_ATTACK:
			saw_attack = true
		if not p.is_alive:
			break
	assert_true(saw_windup and saw_attack and not p.is_alive, "Shadow Assassin executes readable WINDUP -> twin-dagger ATTACK")

	# Defeating Shadow Assassin with Shadow Blade (2 close hits, facing & proximity required)
	p.reset_for_spawn(Vector2(705, 414))
	a1.reset_enemy()
	a1.position = Vector2(745, 414)
	p.facing_direction = -1
	p._update_facing()
	await _settle_frames(2)
	p.try_attack_blade()
	await _settle_frames(15)
	assert_eq(a1.current_health, 2, "Facing away misses Shadow Assassin")

	for _cd0 in range(10):
		await get_tree().physics_frame
	p.reset_for_spawn(Vector2(705, 414))
	p.facing_direction = 1
	p._update_facing()
	a1.position = Vector2(745, 414)
	await _settle_frames(2)
	p.try_attack_blade()
	await _settle_frames(14)
	assert_eq(a1.current_health, 1, "Shadow Blade Hit 1 wounds Shadow Assassin cleanly")
	for _cd1 in range(12):
		await get_tree().physics_frame
	p.position = Vector2(708, 414)
	a1.position = Vector2(746, 414)
	p.try_attack_blade()
	await _settle_frames(8)
	assert_true(not a1.is_enemy_alive(), "Shadow Blade Hit 2 defeats Shadow Assassin cleanly")

	# Direct contact with living Shadow Assassin triggers immediate 1-hit contact death
	for _cd2 in range(28):
		await get_tree().physics_frame
	p.reset_for_spawn(Vector2(692, 414))
	a1.reset_enemy()
	a1.position = Vector2(722, 414)
	await _settle_frames(2)
	p.touch_right = true
	for _mc in range(20):
		await get_tree().physics_frame
		if not p.is_alive:
			break
	p.touch_right = false
	assert_true(not p.is_alive and p.last_death_cause.contains("Shadow Assassin"),
		"Touching living Shadow Assassin kills Devil Warrior on contact (%s)" % p.last_death_cause)

	# 4. Stage 2 Two Mandatory Double Jumps (Crypt Mezzanine +128px & Watchtower 1->2 +104px across chasm)
	p.reset_for_spawn(Vector2(1078, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _s1 in range(44):
		await get_tree().physics_frame
	p.touch_right = false
	assert_true(not (p.is_alive and p.is_on_floor() and p.global_position.y <= 296.0),
		"Stage 2 Upper Mezzanine (+128px) CANNOT be reached with single jump alone")

	p.reset_for_spawn(Vector2(1078, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _j1 in range(16):
		await get_tree().physics_frame
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _j2 in range(44):
		await get_tree().physics_frame
		if p.global_position.x >= 1175.0:
			p.touch_right = false
		if p.global_position.x >= 1150.0 and p.is_on_floor() and p.global_position.y <= 292.0:
			break
	p.touch_right = false
	assert_true(p.is_alive and p.is_on_floor() and p.global_position.x >= 1140.0 and p.global_position.y <= 292.0,
		"Stage 2 Double Jump clears Crypt Vault onto Upper Mezzanine (%s)" % str(p.global_position))

	# Isolate Tower 1/2 guards for deterministic single- vs double-jump physics verification
	var a4: ColEnemyAssassin = lvl2.get_node("Enemies/ShadowAssassin_4_Tower1")
	var a5: ColEnemyAssassin = lvl2.get_node("Enemies/ShadowAssassin_5_Tower2")
	a4._set_physics_active(false)
	a4._set_contact_enabled(false)
	a5._set_physics_active(false)
	a5._set_contact_enabled(false)
	await _settle_frames(2)

	p.reset_for_spawn(Vector2(2148, 342))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _s2 in range(46):
		await get_tree().physics_frame
	p.touch_right = false
	assert_true(not (p.is_alive and p.is_on_floor() and p.global_position.x >= 2265.0 and p.global_position.y <= 246.0),
		"Stage 2 Watchtower 2 (+104px across 95px chasm) CANNOT be cleared with single jump")

	p.reset_for_spawn(Vector2(2148, 342))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _k1 in range(17):
		await get_tree().physics_frame
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _k2 in range(48):
		await get_tree().physics_frame
		if p.global_position.x >= 2305.0:
			p.touch_right = false
		if p.global_position.x >= 2275.0 and p.is_on_floor() and p.global_position.y <= 246.0:
			break
	p.touch_right = false
	assert_true(p.is_alive and p.is_on_floor() and p.global_position.x >= 2265.0 and p.global_position.y <= 246.0,
		"Stage 2 Double Jump reliably clears Watchtower 1->2 gap (%s)" % str(p.global_position))

	# 5. Hidden traps & deterministic Retry + Stage 2 Rewarded Ad Continue + Progress Preservation
	lvl2.full_retry_level()
	await _settle_frames(4)
	var tc1: ColCollapsingFloor = lvl2.trap_collapse_causeway
	var ts3: ColSpikeTrap = lvl2.trap_spike_watchtower
	assert_true(tc1.underneath_mask != null and tc1.underneath_mask.visible, "Stage 2 collapsing floor has zero visible gap")
	assert_true(not ts3.sprite.visible and not ts3.is_active(), "Stage 2 floor spikes start concealed")

	# Defeat 2 enemies cleanly BEFORE dying on Watchtower 2 spike trap
	p.reset_for_spawn(Vector2(2320, 238))
	await _settle_frames(6)
	a1.take_blade_hit(1)
	a1.take_blade_hit(1)
	b1.take_blade_hit(1)
	b1.take_blade_hit(1)
	await _settle_frames(2)
	assert_eq(lvl2.enemies_defeated, 2, "Stage 2 tracks 2 defeated enemies before death")

	p.position = Vector2(ts3.global_position.x, 238)
	p.last_death_position = p.position
	ts3.trigger_spikes()
	await _settle_frames(28)
	assert_true(not p.is_alive and hud.death_overlay.visible, "Stage 2 DeathOverlay appears cleanly")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(hud.revives_used_in_run == 0 and GameManager.can_revive_this_run(),
		"Stage 2 ad cancellation preserves 1/1 revive allowance")

	AdManager.set_mock_ad_available(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(4)
	assert_true(
		p.is_alive and hud.revives_used_in_run == 1 and lvl2.enemies_defeated == 2
		and not a1.is_enemy_alive() and not b1.is_enemy_alive()
		and p.is_position_safe_for_rescue(p.global_position)
		and absf(p.global_position.x - ts3.global_position.x) > 44.0,
		"Stage 2 rewarded continue safely restores player & preserves 2/10 defeated enemies (%s)" % str(p.global_position)
	)

	# Stage 2 Retry resets all enemies & traps cleanly, then clearing all enemies unlocks ExitGate & completes Stage 2
	lvl2.full_retry_level()
	await _settle_frames(3)
	assert_true(lvl2.enemies_defeated == 0 and a1.is_enemy_alive() and not ts3.is_active() and hud.revives_used_in_run == 0,
		"Stage 2 normal Retry resets all enemies, traps, and revive allowance")
	assert_true(not lvl2.is_exit_unlocked and lvl2.exit_lock_bars.visible, "Stage 2 Exit Gate starts locked")

	p.reset_for_spawn(Vector2(3840, 414))
	await _settle_frames(4)
	assert_true(not lvl2.level_completed, "Stage 2 Exit Gate blocks completion while enemies remain alive")

	p.reset_for_spawn(Vector2(3760, 414))
	await _settle_frames(2)
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl2.is_ancestor_of(e):
			if e is ColEnemyAssassin:
				var ea := e as ColEnemyAssassin
				ea.visible = true
				ea.current_state = ColEnemyAssassin.State.PATROL
				ea.take_blade_hit(1)
				ea.take_blade_hit(1)
			elif e is ColEnemyBlade:
				var eb := e as ColEnemyBlade
				eb.visible = true
				eb.current_state = ColEnemyBlade.State.PATROL
				eb.take_blade_hit(1)
				eb.take_blade_hit(1)
	await _settle_frames(2)
	assert_true(lvl2.is_exit_unlocked and not lvl2.exit_lock_bars.visible,
		"Stage 2 Exit Gate unlocks once all %d enemies are defeated" % lvl2.total_enemies)
	p.touch_right = true
	for _walk_exit in range(30):
		await get_tree().physics_frame
		if lvl2.level_completed:
			break
	p.touch_right = false
	await _settle_frames(4)
	assert_true(lvl2.level_completed and hud.victory_overlay.visible and not _tree_has_attempt_or_death_counter(hud),
		"Stage 2 completes cleanly on reaching unlocked Exit Gate")
	assert_true(SaveManager.is_col_level_completed(2) and SaveManager.col_highest_unlocked_level >= 3,
		"SaveManager records Castle Stage 2 completion cleanly")

	AdManager.disable_mock_mode()
	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	SaveManager.save_data()
	get_tree().paused = false
	lvl2.queue_free()
	await _settle_frames(2)


func test_stuck_controls_fix_stages_1_and_2() -> void:
	print("\n--- TEST: Part 1 Stuck Controls Fix Across Stages 1 & 2 (Hold on Death, Rapid Retry & Fresh Touch) ---")
	for stage_path in [
		"res://scenes/castle_of_lies/col_level_1.tscn",
		"res://scenes/castle_of_lies/col_level_2.tscn",
	]:
		var lvl: ColLevelBase = (load(stage_path) as PackedScene).instantiate()
		add_child(lvl)
		await _settle_frames(4)
		var p: ColPlayer = lvl.player
		var hud: ColHUD = lvl.hud

		# 1. Hold Right + Sword while dying -> controls must release IMMEDIATELY and stay clean across Retry
		hud.right_btn.touch_index = 2
		hud.right_btn._set_pressed(true)
		hud.blade_btn.touch_index = 3
		hud.blade_btn._set_pressed(true)
		Input.action_press("move_right")
		await _settle_frames(2)
		assert_true(p.touch_right and hud.right_btn.is_active_pressed,
			"Stage %d registers held touch_right before death" % lvl.stage_id)

		p.die("Test held-input death")
		await _settle_frames(2)
		assert_true(
			not p.touch_right and not p.touch_left and not p.touch_jump and not p.touch_attack_just_pressed
			and hud.right_btn.touch_index == -1 and not hud.right_btn.is_active_pressed
			and hud.blade_btn.touch_index == -1 and not hud.blade_btn.is_active_pressed
			and not Input.is_action_pressed("move_right"),
			"Stage %d clears held touch/action states immediately on player death" % lvl.stage_id
		)

		for _w in range(28):
			await get_tree().physics_frame
			if hud.death_overlay.visible:
				break
		# Simulated orphaned hold / attack during death screen before Retry
		hud.left_btn.touch_index = 4
		hud.left_btn.is_active_pressed = true
		p.touch_left = true
		hud.death_retry_btn.pressed.emit()
		assert_true(
			p.is_alive and not get_tree().paused and p.velocity == Vector2.ZERO
			and not p.touch_left and not p.touch_right and not p.touch_jump and not p.touch_attack_just_pressed
			and hud.left_btn.touch_index == -1 and not hud.left_btn.is_active_pressed
			and hud.right_btn.touch_index == -1 and not hud.right_btn.is_active_pressed,
			"Stage %d Retry clears all orphaned button presses and velocity" % lvl.stage_id
		)
		await _settle_frames(6)
		assert_true(p.velocity == Vector2.ZERO and absf(p.velocity.x) == 0.0 and not p.is_attacking,
			"Stage %d post-retry settle has zero unintended horizontal, jump or attack motion" % lvl.stage_id)

		# 2. Rapid 3x retries while holding jump/right/attack -> zero stuck states & fresh touch works immediately!
		for _rep in range(3):
			hud.right_btn.touch_index = 1
			hud.right_btn._set_pressed(true)
			hud.jump_btn.touch_index = 2
			hud.jump_btn._set_pressed(true)
			hud.blade_btn.touch_index = 3
			hud.blade_btn._set_pressed(true)
			await get_tree().physics_frame
			lvl.full_retry_level()
		assert_true(
			not p.touch_right and not p.touch_jump and not p.touch_attack_just_pressed
			and p.velocity == Vector2.ZERO and not p.is_attacking
			and hud.right_btn.touch_index == -1 and hud.jump_btn.touch_index == -1 and hud.blade_btn.touch_index == -1
			and not hud.right_btn.is_active_pressed and not hud.jump_btn.is_active_pressed and not hud.blade_btn.is_active_pressed,
			"Stage %d rapid retries reset all TouchButton & player input states" % lvl.stage_id
		)
		await _settle_frames(6)

		# Fresh press works right after retry
		var x_before := p.global_position.x
		hud.right_btn.touch_index = 0
		hud.right_btn._set_pressed(true)
		await _settle_frames(10)
		hud.right_btn.touch_index = -1
		hud.right_btn._set_pressed(false)
		assert_true(p.global_position.x > x_before + 15.0,
			"Stage %d fresh movement press works immediately after retry" % lvl.stage_id)

		lvl.queue_free()
		await _settle_frames(2)


func test_enemy_spike_immunity_stages_1_2_3() -> void:
	print("\n--- TEST: Part 1 Complete Spike Immunity Across All Enemies & Stages (Stages 1 to 5) ---")
	for stage_path in [
		"res://scenes/castle_of_lies/col_level_1.tscn",
		"res://scenes/castle_of_lies/col_level_2.tscn",
		"res://scenes/castle_of_lies/col_level_3.tscn",
		"res://scenes/castle_of_lies/col_level_4.tscn",
		"res://scenes/castle_of_lies/col_level_5.tscn",
	]:
		var lvl: ColLevelBase = (load(stage_path) as PackedScene).instantiate()
		add_child(lvl)
		await _settle_frames(4)

		var spikes: Array[ColSpikeTrap] = []
		for t in get_tree().get_nodes_in_group("col_spike_traps"):
			if is_instance_valid(t) and lvl.is_ancestor_of(t):
				spikes.append(t as ColSpikeTrap)

		var all_ignore_spikes := true
		var bad_detail := ""
		var verified_crossable_spike := false
		for sp in spikes:
			for e in get_tree().get_nodes_in_group("col_enemies"):
				if not is_instance_valid(e) or not lvl.is_ancestor_of(e):
					continue
				var n2 := e as Node2D
				var surf_y := n2.global_position.y + 18.0
				if absf(sp.global_position.y - surf_y) > 28.0:
					continue
				var min_x := float(e.get("patrol_min_x"))
				var max_x := float(e.get("patrol_max_x"))
				if sp.global_position.x >= min_x + 24.0 and sp.global_position.x <= max_x - 24.0:
					verified_crossable_spike = true
					# ColEnemyHazardGuard treats spike X as ordinary walkable floor & never clamps movement around it
					if not ColEnemyHazardGuard.is_x_walkable(n2, sp.global_position.x, surf_y, 9.0):
						all_ignore_spikes = false
						bad_detail = "%s spike x=%.0f reported non-walkable!" % [sp.name, sp.global_position.x]
						break
					var moved := ColEnemyHazardGuard.clamp_safe_move_x(
						n2,
						sp.global_position.x - 45.0,
						sp.global_position.x + 15.0,
						min_x,
						max_x,
						surf_y,
						9.0
					)
					if absf(moved - (sp.global_position.x + 15.0)) > 0.5:
						all_ignore_spikes = false
						bad_detail = "%s clamp_safe_move_x stopped at %.1f instead of crossing %s (%.0f)" % [
							n2.name, moved, sp.name, sp.global_position.x
						]
						break
			if not all_ignore_spikes:
				break
		assert_true(all_ignore_spikes and verified_crossable_spike,
			"Stage %d ColEnemyHazardGuard & patrol spans treat floor spikes identically to ordinary floor (%s)" % [lvl.stage_id, bad_detail])

		# Triggered active spikes kill ColPlayer cleanly while causing ZERO damage/interruption to enemies walking across them
		if not spikes.is_empty():
			var ref_spike := spikes[0]
			var walker: Node2D = null
			for e in get_tree().get_nodes_in_group("col_enemies"):
				if is_instance_valid(e) and lvl.is_ancestor_of(e) and not bool(e.get("start_dormant")):
					walker = e as Node2D
					break
			assert_true(walker != null, "Stage %d has active surface enemy for spike immunity check" % lvl.stage_id)
			if walker != null:
				ref_spike.trigger_spikes()
				walker.set("current_state", 1) # PATROL
				walker.set("facing_direction", 1)
				var hp_before := int(walker.get("current_health"))
				walker.position = Vector2(ref_spike.global_position.x, walker.position.y)
				await _settle_frames(12)
				assert_true(
					ref_spike.is_active() and bool(walker.call("is_enemy_alive")) and int(walker.get("current_health")) == hp_before,
					"Stage %d active floor spikes do NOT damage or affect enemies (%s)" % [lvl.stage_id, walker.name]
				)

		lvl.queue_free()
		await _settle_frames(2)


func test_enemy_ai_navigation_scenarios() -> void:
	print("\n--- TEST: Part 1 Enemy AI Direct Spike Crossing, Aggro Tracking & Real Barrier Navigation ---")

	# A1. Stage 1 Blade Enemy: player crosses Trap_Spike_1 (x=885) -> enemy chases DIRECTLY across active spikes, zero reversal!
	var lvl1: ColLevel1 = (load("res://scenes/castle_of_lies/col_level_1.tscn") as PackedScene).instantiate()
	add_child(lvl1)
	await _settle_frames(4)
	var p1: ColPlayer = lvl1.player
	var b1: ColEnemyBlade = lvl1.get_node("Enemies/BladeEnemy_1_HallWest")
	var b2: ColEnemyBlade = lvl1.get_node("Enemies/BladeEnemy_2_ArchRearAmbush")
	var sp1: ColSpikeTrap = lvl1.get_node("Traps/Trap_Spike_1")
	b2._set_physics_active(false)
	b2._set_contact_enabled(false)

	sp1.trigger_spikes()
	b1.position = Vector2(820, 414)
	b1.facing_direction = 1
	b1.current_state = ColEnemyBlade.State.PATROL
	p1.reset_for_spawn(Vector2(955, 414)) # East side of Trap_Spike_1 within detect_range (250px)
	await _settle_frames(2)
	var reversals_over_spike_1 := 0
	var prev_dir_1 := b1.facing_direction
	var crossed_spike_1 := false
	for _s1f in range(95):
		await get_tree().physics_frame
		if b1.facing_direction != prev_dir_1:
			reversals_over_spike_1 += 1
			prev_dir_1 = b1.facing_direction
		if b1.position.x >= sp1.global_position.x + 20.0:
			crossed_spike_1 = true
		if not p1.is_alive:
			break
	assert_true(
		crossed_spike_1 and reversals_over_spike_1 == 0 and b1.facing_direction == 1 and b1.is_enemy_alive(),
		"Stage 1 Blade Enemy pursues DIRECTLY across active Trap_Spike_1 (x=%.1f) with zero reversals" % b1.position.x
	)

	# A2. Player exits aggro range -> finishes attack recovery & resumes PATROL -> patrols freely across spikes -> re-engages
	p1.reset_for_spawn(Vector2(1420, 278))
	await _settle_frames(36)
	assert_eq(b1.current_state, ColEnemyBlade.State.PATROL, "Blade Enemy resumes PATROL when player leaves aggro range")
	b1.position = Vector2(835, 414)
	b1.facing_direction = 1
	var patrol_crossed_spike := false
	var patrol_flipped_near_spike := false
	for _pf in range(78):
		await get_tree().physics_frame
		if b1.facing_direction != 1:
			patrol_flipped_near_spike = true
		if b1.position.x >= 910.0:
			patrol_crossed_spike = true
			break
	assert_true(patrol_crossed_spike and not patrol_flipped_near_spike,
		"Stage 1 Blade Enemy patrols seamlessly straight through spike corridor (ended x=%.1f)" % b1.position.x)

	p1.reset_for_spawn(Vector2(1010, 414))
	await _settle_frames(4)
	assert_true(b1.current_state in [ColEnemyBlade.State.APPROACH, ColEnemyBlade.State.WINDUP, ColEnemyBlade.State.ATTACK] and b1.facing_direction == 1,
		"Blade Enemy re-engages cleanly when player re-enters aggro range")
	lvl1.queue_free()
	await _settle_frames(2)

	# B. Stage 2 Shadow Assassin & Blade Enemy:
	#    1) Shadow Assassin chases & Shadow-Steps straight over Trap_Spike_2 (x=1560)
	#    2) Real Vault chasm (x=910..1030) still stops ShadowAssassin_1 cleanly at edge (~895) WITHOUT nervous back-and-forth pacing!
	var lvl2: ColLevel2 = (load("res://scenes/castle_of_lies/col_level_2.tscn") as PackedScene).instantiate()
	add_child(lvl2)
	await _settle_frames(4)
	var p2: ColPlayer = lvl2.player
	var a1: ColEnemyAssassin = lvl2.get_node("Enemies/ShadowAssassin_1_Threshold")
	var b2_crypt: ColEnemyBlade = lvl2.get_node("Enemies/BladeEnemy_2_CryptWatch")
	var a3_crypt: ColEnemyAssassin = lvl2.get_node("Enemies/ShadowAssassin_3_CryptAmbush")
	var sp2_crypt: ColSpikeTrap = lvl2.get_node("Traps/Trap_Spike_2")

	# Direct spike chase & dash across Trap_Spike_2
	b2_crypt._set_physics_active(false)
	b2_crypt._set_contact_enabled(false)
	sp2_crypt.trigger_spikes()
	a3_crypt.start_dormant = false
	a3_crypt.reset_enemy()
	a3_crypt.position = Vector2(1470, 414)
	a3_crypt.facing_direction = 1
	p2.reset_for_spawn(Vector2(1635, 414))
	await _settle_frames(2)
	var assn_reversals := 0
	var assn_crossed := false
	for _ac in range(85):
		await get_tree().physics_frame
		if a3_crypt.facing_direction != 1:
			assn_reversals += 1
		if a3_crypt.position.x >= sp2_crypt.global_position.x + 25.0:
			assn_crossed = true
		if not p2.is_alive:
			break
	assert_true(
		assn_crossed and assn_reversals == 0 and a3_crypt.is_enemy_alive(),
		"Stage 2 Shadow Assassin crosses active Trap_Spike_2 (x=%.1f) straight toward player with zero hesitation" % a3_crypt.position.x
	)

	# Genuine chasm barrier: stops at edge ~895, holds firm alert stance (ZERO repetitive pacing back and forth!)
	a3_crypt._set_physics_active(false)
	a1.position = Vector2(855, 414)
	a1.facing_direction = 1
	a1.current_state = ColEnemyAssassin.State.PATROL
	p2.reset_for_spawn(Vector2(1065, 414))
	await _settle_frames(10)
	var saw_assn_guard := false
	var saw_assn_active := false
	var min_edge_x := 9999.0
	var max_edge_x := -9999.0
	for _a2f in range(55):
		await get_tree().physics_frame
		if a1.current_state == ColEnemyAssassin.State.ALERT_GUARD:
			saw_assn_guard = true
			min_edge_x = minf(min_edge_x, a1.position.x)
			max_edge_x = maxf(max_edge_x, a1.position.x)
			if a1.sprite.texture != ColEnemyAssassin.TEX_IDLE:
				saw_assn_active = true
	assert_true(
		saw_assn_guard and a1.facing_direction == 1
		and a1.position.x <= 895.5 and a1.position.x >= 880.0
		and (max_edge_x - min_edge_x) <= 4.0 and saw_assn_active,
		"Stage 2 Shadow Assassin stops cleanly at genuine Vault chasm (x=%.1f, drift=%.1fpx) without pacing back & forth" % [
			a1.position.x, max_edge_x - min_edge_x
		]
	)

	# Multi-platform awareness (dy = 128px: player on Upper Mezzanine above Crypt Watch)
	var a2_upper: ColEnemyAssassin = lvl2.get_node("Enemies/ShadowAssassin_2_UpperVault")
	a2_upper._set_physics_active(false)
	a2_upper._set_contact_enabled(false)
	b2_crypt._set_physics_active(true)
	b2_crypt.position = Vector2(1380, 414)
	b2_crypt.current_state = ColEnemyBlade.State.PATROL
	p2.reset_for_spawn(Vector2(1240, 286))
	await _settle_frames(8)
	assert_true(
		b2_crypt.current_state in [ColEnemyBlade.State.APPROACH, ColEnemyBlade.State.ALERT_GUARD]
		and b2_crypt.facing_direction == -1 and p2.is_alive,
		"Lower Crypt enemy remains aware of player on Upper Mezzanine (+128px) without impossible strike"
	)

	# Genuine structural barrier (Vault chasm x=910..1030) navigation test vs open spike navigation
	var alt_waypoints := PackedVector2Array([Vector2(870, 414), Vector2(1160, 414)])
	var nav_spike_open := ColEnemyHazardGuard.resolve_ground_navigation(
		b2_crypt, 1075.0, 1790.0, 432.0, Vector2(1660, 414), PackedVector2Array(), 9.0
	)
	assert_true(
		not bool(nav_spike_open["blocked_by_barrier"]) and absf(float(nav_spike_open["target_x"]) - 1660.0) <= 1.0,
		"Spikes between x=1380 and x=1660 do NOT block or redirect ground navigation (blocked=%s, target=%.1f)" % [
			str(nav_spike_open["blocked_by_barrier"]), float(nav_spike_open["target_x"])
		]
	)
	a1.position = Vector2(855, 414)
	var nav_pit_blocked := ColEnemyHazardGuard.resolve_ground_navigation(
		a1, 760.0, 1150.0, 432.0, Vector2(1150, 414), PackedVector2Array(), 9.0
	)
	var nav_with_detour := ColEnemyHazardGuard.resolve_ground_navigation(
		a1, 760.0, 1150.0, 432.0, Vector2(1150, 414), alt_waypoints, 9.0
	)
	assert_true(bool(nav_pit_blocked["blocked_by_barrier"]) and float(nav_pit_blocked["target_x"]) <= 940.0,
		"Genuine chasm barrier directs enemy to nearest walkable edge (%.1f)" % float(nav_pit_blocked["target_x"]))
	assert_true(bool(nav_with_detour["using_alternate_route"]) and absf(float(nav_with_detour["target_x"]) - 870.0) <= 2.0,
		"Safe alternate route check advances cleanly along detour waypoint (%.1f)" % float(nav_with_detour["target_x"]))
	lvl2.queue_free()
	await _settle_frames(2)

	# C. Stage 3 Gargoyle Hunter: patrols & pursues straight over Trap_Spike_3 (x=2835) + stops at real chasm
	var lvl3: ColLevel3 = (load("res://scenes/castle_of_lies/col_level_3.tscn") as PackedScene).instantiate()
	add_child(lvl3)
	await _settle_frames(4)
	var p3: ColPlayer = lvl3.player
	var g1: ColEnemyGargoyle = lvl3.get_node("Enemies/Gargoyle_1_OuterWall")
	var g3_rampart: ColEnemyGargoyle = lvl3.get_node("Enemies/Gargoyle_3_RampartSwoop")
	var sp3_rampart: ColSpikeTrap = lvl3.get_node("Traps/Trap_Spike_3")
	var b3_w: ColEnemyBlade = lvl3.get_node("Enemies/BladeEnemy_1_GateWatch")
	var a2_rampart: ColEnemyAssassin = lvl3.get_node("Enemies/ShadowAssassin_2_Rampart")
	b3_w._set_physics_active(false)
	b3_w._set_contact_enabled(false)
	a2_rampart._set_physics_active(false)
	a2_rampart._set_contact_enabled(false)

	# Gargoyle 3 chases & walks directly across active Trap_Spike_3 (x=2805, y=316 on Rampart)
	sp3_rampart.trigger_spikes()
	g3_rampart.reset_enemy()
	g3_rampart._flight_cooldown_timer = 8.0
	g3_rampart.position = Vector2(2735, 298)
	g3_rampart.facing_direction = 1
	p3.reset_for_spawn(Vector2(2875, 298))
	await _settle_frames(2)
	var garg_crossed_spike := false
	var garg_flipped := false
	for _gc in range(85):
		await get_tree().physics_frame
		if g3_rampart.facing_direction != 1:
			garg_flipped = true
		if g3_rampart.position.x >= sp3_rampart.global_position.x + 15.0:
			garg_crossed_spike = true
		if not p3.is_alive:
			break
	assert_true(
		garg_crossed_spike and not garg_flipped and g3_rampart.is_enemy_alive(),
		"Stage 3 Gargoyle Hunter pursues straight over active Trap_Spike_3 (x=%.1f) with zero spike avoidance" % g3_rampart.position.x
	)

	# Gargoyle 1 tracks player across genuine Battlement -> Spire chasm safely without oscillation
	g1.reset_enemy()
	g1.position = Vector2(1010, 414)
	g1._flight_cooldown_timer = 5.0
	g1.current_state = ColEnemyGargoyle.State.PATROL
	p3.reset_for_spawn(Vector2(1215, 286))
	await _settle_frames(18)
	assert_true(
		g1.current_state in [ColEnemyGargoyle.State.APPROACH, ColEnemyGargoyle.State.ALERT_GUARD]
		and g1.facing_direction == 1 and g1.position.x <= 1060.0 and g1.position.x >= 995.0,
		"Stage 3 Gargoyle Hunter tracks player across Battlement->Spire chasm safely without stalling"
	)
	lvl3.queue_free()
	await _settle_frames(2)


func test_stage_3_gargoyle_battlement_and_hunter() -> void:
	print("\n--- TEST: World 1 Stage 3 (Gargoyle Battlement), Gargoyle Hunter, Double Jumps, Traps & Completion ---")
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()

	var lvl3: ColLevel3 = (load("res://scenes/castle_of_lies/col_level_3.tscn") as PackedScene).instantiate()
	add_child(lvl3)
	await _settle_frames(4)

	var p: ColPlayer = lvl3.player
	var hud: ColHUD = lvl3.hud
	var b1: ColEnemyBlade = lvl3.get_node("Enemies/BladeEnemy_1_GateWatch")
	var g1: ColEnemyGargoyle = lvl3.get_node("Enemies/Gargoyle_1_OuterWall")
	var s1_assn: ColEnemyAssassin = lvl3.get_node("Enemies/ShadowAssassin_1_SpireWest")

	# 1. Identity, Devil Warrior + 4 classic large buttons + zero shield/attempts
	assert_eq(lvl3.stage_id, 3, "Stage 3 reports stage_id = 3")
	assert_eq(lvl3.stage_title, "W1-3: GARGOYLE BATTLEMENT", "Stage 3 displays Gargoyle Battlement title")
	var metrics := hud.get_touch_layout_metrics()
	assert_eq(metrics["button_count"], 4, "Stage 3 preserves 4 arcade touch buttons")
	assert_true(
		metrics["left_size"].x >= 100.0 and metrics["blade_size"].x >= 100.0 and metrics["jump_size"].x >= 100.0
		and not _tree_has_attempt_or_death_counter(hud)
		and p.sprite.texture == ColPlayer.TEX_IDLE,
		"Stage 3 preserves Devil Warrior, Shadow Blade only & >= 100px controls without attempt counters"
	)

	# 2. Balanced roster mix: Blade + Assassin + Gargoyle Hunter across opposite directions
	var blade_cnt := 0
	var assn_cnt := 0
	var garg_cnt := 0
	var left_facing := 0
	var right_facing := 0
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl3.is_ancestor_of(e):
			if e is ColEnemyBlade:
				blade_cnt += 1
			elif e is ColEnemyAssassin:
				assn_cnt += 1
			elif e is ColEnemyGargoyle:
				garg_cnt += 1
			if int(e.get("initial_facing")) < 0:
				left_facing += 1
			else:
				right_facing += 1
	assert_eq(lvl3.total_enemies, 10, "Stage 3 has calibrated 10-enemy roster (not overcrowded)")
	assert_true(blade_cnt >= 2 and assn_cnt >= 2 and garg_cnt >= 3 and left_facing > 0 and right_facing > 0,
		"Stage 3 mixes Blade (%d), Shadow Assassin (%d), and Gargoyle Hunter (%d) from opposite directions" % [blade_cnt, assn_cnt, garg_cnt])

	# 3. Gargoyle Hunter Part 2 Rule: Strictly Immune While Grounded / Takeoff / Landing; Vulnerable ONLY While Flying!
	assert_true(
		ColEnemyGargoyle.TEX_IDLE != ColEnemyGargoyle.TEX_FLY
		and ColEnemyGargoyle.TEX_DIVE_PREP != ColEnemyGargoyle.TEX_DIVE_ATTACK
		and ColEnemyGargoyle.TEX_WINDUP != ColEnemyGargoyle.TEX_ATTACK
		and ColEnemyGargoyle.TEX_IDLE != ColEnemyAssassin.TEX_IDLE
		and ColEnemyGargoyle.TEX_IDLE != ColEnemyBlade.TEX_IDLE,
		"Gargoyle Hunter has distinct grounded/claw/airborne/telegraph/dive sprites"
	)

	b1._set_physics_active(false)
	b1._set_contact_enabled(false)
	g1.reset_enemy()
	g1._flight_cooldown_timer = 10.0
	p.reset_for_spawn(Vector2(g1.global_position.x - 36.0, 414))
	p.facing_direction = 1
	p._update_facing()
	await _settle_frames(3)
	assert_true(not g1.is_vulnerable_to_blade(), "Grounded Gargoyle reports is_vulnerable_to_blade = false")

	# Repeated ground Shadow Blade slashes deal ZERO damage (clang immunity)
	for _g_swing in range(2):
		g1.position.x = p.global_position.x + 36.0
		g1.current_state = ColEnemyGargoyle.State.PATROL
		p.touch_attack_just_pressed = true
		await _settle_frames(18)
	assert_eq(g1.current_health, 2, "Grounded Gargoyle Hunter is completely immune to ground Shadow Blade attacks (HP stays 2)")

	# Takeoff & Landing transition states stay invulnerable too
	g1.current_state = ColEnemyGargoyle.State.TAKEOFF_PREP
	g1.position.y = g1._spawn_pos.y
	assert_true(not g1.is_vulnerable_to_blade(), "Gargoyle remains invulnerable during TAKEOFF_PREP transition")
	g1.current_state = ColEnemyGargoyle.State.LAND_TRANSITION
	g1.position.y = g1._spawn_pos.y
	assert_true(not g1.is_vulnerable_to_blade(), "Gargoyle remains invulnerable during LAND_TRANSITION")
	g1.current_state = ColEnemyGargoyle.State.LAND_RECOVER
	g1.position.y = g1._spawn_pos.y
	p.touch_attack_just_pressed = true
	await _settle_frames(16)
	assert_eq(g1.current_health, 2, "Gargoyle remains invulnerable during LAND_RECOVER transition")

	# Grounded Gargoyle STILL performs grounded claw attacks normally
	g1.reset_enemy()
	g1._flight_cooldown_timer = 10.0
	p.reset_for_spawn(Vector2(915, 414))
	g1.position = Vector2(950, 414)
	g1.facing_direction = -1
	var saw_ground_windup := false
	var saw_ground_attack := false
	for _ga in range(50):
		await get_tree().physics_frame
		if g1.current_state == ColEnemyGargoyle.State.GROUND_WINDUP:
			saw_ground_windup = true
		elif g1.current_state == ColEnemyGargoyle.State.GROUND_ATTACK:
			saw_ground_attack = true
		if not p.is_alive:
			break
	assert_true(saw_ground_windup and (saw_ground_attack or not p.is_alive),
		"Grounded Gargoyle Hunter can still attack player with grounded claw strikes")

	# Flight pattern + Fair Evasion on Lock + Recover + Repeat Combat Cycle
	p.reset_for_spawn(Vector2(780, 414))
	g1.reset_enemy()
	g1._flight_cooldown_timer = 0.0
	await _settle_frames(2)
	var saw_takeoff := false
	var saw_glide := false
	var saw_hover := false
	var saw_dive := false
	var saw_recover := false
	var dodged_once := false
	var dodge_frames := 0
	var min_dive_player_gap := 999.0
	for _gf in range(180):
		await get_tree().physics_frame
		if g1.current_state == ColEnemyGargoyle.State.TAKEOFF_PREP:
			saw_takeoff = true
		elif g1.current_state == ColEnemyGargoyle.State.AIR_GLIDE:
			saw_glide = true
		elif g1.current_state == ColEnemyGargoyle.State.HOVER_TELEGRAPH:
			saw_hover = true
			if g1._hover_locked and not dodged_once:
				dodged_once = true
				dodge_frames = 18
		elif g1.current_state == ColEnemyGargoyle.State.DIVE_ATTACK:
			saw_dive = true
			min_dive_player_gap = minf(min_dive_player_gap, absf(g1.global_position.x - p.global_position.x))
		elif g1.current_state == ColEnemyGargoyle.State.LAND_RECOVER:
			saw_recover = true
			p.touch_left = false
			break
		if dodge_frames > 0:
			p.touch_left = true
			dodge_frames -= 1
		else:
			p.touch_left = false
	p.touch_left = false
	assert_true(saw_takeoff and saw_glide and saw_hover and saw_dive and saw_recover,
		"Gargoyle executes readable TAKEOFF -> AIR_GLIDE -> HOVER_TELEGRAPH -> DIVE_ATTACK -> LAND_RECOVER")
	assert_true(p.is_alive and absf(g1.position.y - g1._spawn_pos.y) <= 1.0 and min_dive_player_gap >= 24.0,
		"Evading during locked hover/dive avoids strike without teleport-homing (gap=%.1fpx)" % min_dive_player_gap)

	# Genuine timed Jump + Shadow Blade Hitbox slash during airborne flight (Hit 1 -> HIT_STUN)
	g1.reset_enemy()
	g1._flight_cooldown_timer = 0.0
	p.reset_for_spawn(Vector2(860, 414))
	await _settle_frames(2)
	for _wh in range(80):
		await get_tree().physics_frame
		if g1.current_state == ColEnemyGargoyle.State.HOVER_TELEGRAPH and g1.is_vulnerable_to_blade():
			break
	assert_true(g1.is_vulnerable_to_blade() and g1.is_airborne(), "Airborne hovering Gargoyle is vulnerable to Shadow Blade")
	# Position player cleanly within horizontal sword reach alongside hovering Gargoyle, jump, and swing mid-air!
	var attack_dir := -1 if g1.global_position.x >= 875.0 else 1
	p.reset_for_spawn(Vector2(g1.global_position.x + float(attack_dir) * 34.0, 414))
	p.facing_direction = -attack_dir
	p._update_facing()
	p.touch_jump_just_pressed = true
	for _jf in range(11):
		await get_tree().physics_frame
	p.touch_attack_just_pressed = true
	await _settle_frames(10)
	assert_eq(g1.current_health, 1, "Timed Jump + Shadow Blade Hit 1 wounds airborne Gargoyle Hunter cleanly")
	assert_true(g1.current_state == ColEnemyGargoyle.State.HIT_STUN or g1.current_state == ColEnemyGargoyle.State.APPROACH or g1.current_state == ColEnemyGargoyle.State.PATROL,
		"Airborne Hit 1 triggers valid hit stun reaction")

	# Wait for next bounded flight -> Second Timed Jump + Shadow Blade Hitbox slash -> Airborne Death!
	p.reset_for_spawn(Vector2(780, 414))
	await _settle_frames(2)
	var saw_re_flight := false
	for _re in range(160):
		await get_tree().physics_frame
		if g1.current_state == ColEnemyGargoyle.State.HOVER_TELEGRAPH and g1.is_vulnerable_to_blade():
			saw_re_flight = true
			break
	assert_true(saw_re_flight and g1.is_vulnerable_to_blade(), "Wounded Gargoyle takes off for second aerial pass")
	attack_dir = -1 if g1.global_position.x >= 875.0 else 1
	p.reset_for_spawn(Vector2(g1.global_position.x + float(attack_dir) * 34.0, 414))
	p.facing_direction = -attack_dir
	p._update_facing()
	p.touch_jump_just_pressed = true
	for _jf2 in range(11):
		await get_tree().physics_frame
	p.touch_attack_just_pressed = true
	await _settle_frames(10)
	assert_true(not g1.is_enemy_alive() and g1.current_state in [ColEnemyGargoyle.State.DYING, ColEnemyGargoyle.State.DEAD],
		"Timed Jump + Shadow Blade Hit 2 defeats airborne Gargoyle Hunter via real SwordHitbox <-> Hurtbox overlap")

	# Contact death test on b1 / s1_assn (test Gargoyle contact lethality separately)
	g1.reset_enemy()
	g1._flight_cooldown_timer = 5.0
	p.reset_for_spawn(Vector2(920, 414))
	g1.position = Vector2(950, 414)
	await _settle_frames(2)
	p.touch_right = true
	for _mc3 in range(20):
		await get_tree().physics_frame
		if not p.is_alive:
			break
	p.touch_right = false
	assert_true(not p.is_alive and p.last_death_cause.contains("Gargoyle"),
		"Touching living Gargoyle Hunter kills Devil Warrior on contact (%s)" % p.last_death_cause)

	# 4. Stage 3 Two Mandatory Double-Jump Ascents
	s1_assn._set_physics_active(false)
	s1_assn._set_contact_enabled(false)
	p.reset_for_spawn(Vector2(1078, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _s3_1 in range(46):
		await get_tree().physics_frame
	p.touch_right = false
	assert_true(not (p.is_alive and p.is_on_floor() and p.global_position.x >= 1196.0 and p.global_position.y <= 294.0),
		"Stage 3 West Spire (+128px across 96px chasm) CANNOT be cleared with single jump alone")

	p.reset_for_spawn(Vector2(1078, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _j3_1 in range(17):
		await get_tree().physics_frame
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _j3_2 in range(48):
		await get_tree().physics_frame
		if p.global_position.x >= 1235.0:
			p.touch_right = false
		if p.global_position.x >= 1205.0 and p.is_on_floor() and p.global_position.y <= 294.0:
			break
	p.touch_right = false
	assert_true(p.is_alive and p.is_on_floor() and p.global_position.x >= 1196.0 and p.global_position.y <= 294.0,
		"Stage 3 Double Jump clears chasm onto West Spire (%s)" % str(p.global_position))

	var s2_assn: ColEnemyAssassin = lvl3.get_node("Enemies/ShadowAssassin_2_Rampart")
	s2_assn._set_physics_active(false)
	s2_assn._set_contact_enabled(false)
	p.reset_for_spawn(Vector2(2318, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _s3_2 in range(46):
		await get_tree().physics_frame
	p.touch_right = false
	assert_true(not (p.is_alive and p.is_on_floor() and p.global_position.x >= 2440.0 and p.global_position.y <= 306.0),
		"Stage 3 Rampart Bridge (+116px across 100px chasm) CANNOT be cleared with single jump alone")

	p.reset_for_spawn(Vector2(2318, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _k3_1 in range(17):
		await get_tree().physics_frame
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _k3_2 in range(48):
		await get_tree().physics_frame
		if p.global_position.x >= 2480.0:
			p.touch_right = false
		if p.global_position.x >= 2450.0 and p.is_on_floor() and p.global_position.y <= 306.0:
			break
	p.touch_right = false
	assert_true(p.is_alive and p.is_on_floor() and p.global_position.x >= 2440.0 and p.global_position.y <= 306.0,
		"Stage 3 Double Jump reliably reaches Rampart Bridge (%s)" % str(p.global_position))

	# 5. Stage 3 Traps, Rewarded Continue Progress Preservation, Retry & Completion
	lvl3.full_retry_level()
	await _settle_frames(4)
	var tc3_1: ColCollapsingFloor = lvl3.trap_collapse_battlement
	var ts3_1: ColSpikeTrap = lvl3.trap_spike_spire_west
	assert_true(tc3_1.underneath_mask != null and tc3_1.underneath_mask.visible, "Stage 3 collapsing floor starts seamless")
	assert_true(not ts3_1.sprite.visible and not ts3_1.is_active(), "Stage 3 floor spikes start concealed")

	# Defeat 2 enemies cleanly BEFORE dying on Spire West spikes (Gargoyle defeated airborne!)
	p.reset_for_spawn(Vector2(1240, 286))
	await _settle_frames(6)
	g1.current_state = ColEnemyGargoyle.State.AIR_GLIDE
	g1.position.y = g1._spawn_pos.y - 72.0
	g1.take_blade_hit(1)
	g1.current_state = ColEnemyGargoyle.State.AIR_GLIDE
	g1.position.y = g1._spawn_pos.y - 72.0
	g1.take_blade_hit(1)
	b1.take_blade_hit(1)
	b1.take_blade_hit(1)
	await _settle_frames(2)
	assert_eq(lvl3.enemies_defeated, 2, "Stage 3 tracks 2 defeated enemies before death")

	p.position = Vector2(ts3_1.global_position.x, 286)
	p.last_death_position = p.position
	ts3_1.trigger_spikes()
	await _settle_frames(28)
	assert_true(not p.is_alive and hud.death_overlay.visible, "Stage 3 DeathOverlay appears cleanly")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(hud.revives_used_in_run == 0 and GameManager.can_revive_this_run(),
		"Stage 3 cancelled ad preserves 1/1 revive allowance")

	AdManager.set_mock_ad_available(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(4)
	assert_true(
		p.is_alive and hud.revives_used_in_run == 1 and lvl3.enemies_defeated == 2
		and not g1.is_enemy_alive() and not b1.is_enemy_alive()
		and p.is_position_safe_for_rescue(p.global_position)
		and absf(p.global_position.x - ts3_1.global_position.x) > 44.0,
		"Stage 3 rewarded continue safely restores player & preserves 2/10 defeated enemies"
	)

	lvl3.full_retry_level()
	await _settle_frames(3)
	assert_true(lvl3.enemies_defeated == 0 and g1.is_enemy_alive() and not ts3_1.is_active() and hud.revives_used_in_run == 0,
		"Stage 3 Retry resets enemies, traps, and revive allowance")
	assert_true(not lvl3.is_exit_unlocked and lvl3.exit_lock_bars.visible, "Stage 3 Exit Gate starts locked")

	p.reset_for_spawn(Vector2(4185, 414))
	await _settle_frames(4)
	assert_true(not lvl3.level_completed, "Stage 3 Exit Gate blocks completion while enemies remain alive")

	p.reset_for_spawn(Vector2(4100, 414))
	await _settle_frames(2)
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl3.is_ancestor_of(e):
			e.visible = true
			if e is ColEnemyGargoyle:
				var ge := e as ColEnemyGargoyle
				ge.current_state = ColEnemyGargoyle.State.AIR_GLIDE
				ge.position.y = ge._spawn_pos.y - 72.0
				ge.take_blade_hit(1)
				ge.current_state = ColEnemyGargoyle.State.AIR_GLIDE
				ge.position.y = ge._spawn_pos.y - 72.0
				ge.take_blade_hit(1)
			else:
				e.set("current_state", 1) # PATROL
				e.call("take_blade_hit", 1)
				e.call("take_blade_hit", 1)
	await _settle_frames(2)
	assert_true(lvl3.is_exit_unlocked and not lvl3.exit_lock_bars.visible,
		"Stage 3 Exit Gate unlocks once all %d enemies are defeated" % lvl3.total_enemies)
	p.touch_right = true
	for _walk_exit3 in range(32):
		await get_tree().physics_frame
		if lvl3.level_completed:
			break
	p.touch_right = false
	await _settle_frames(4)
	assert_true(lvl3.level_completed and hud.victory_overlay.visible and not _tree_has_attempt_or_death_counter(hud),
		"Stage 3 completes cleanly on reaching unlocked Exit Gate")
	assert_true(SaveManager.is_col_level_completed(3) and SaveManager.col_highest_unlocked_level >= 4,
		"SaveManager records Castle Stage 3 completion cleanly")

	AdManager.disable_mock_mode()
	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	SaveManager.save_data()
	get_tree().paused = false
	lvl3.queue_free()
	await _settle_frames(2)


func test_all_stage3_gargoyles_independent_combat() -> void:
	print("\n--- TEST: Stage 3 ALL Gargoyle Hunters Independently Track, Dive-Attack & Repeat Cycle ---")
	var lvl3: ColLevel3 = (load("res://scenes/castle_of_lies/col_level_3.tscn") as PackedScene).instantiate()
	add_child(lvl3)
	await _settle_frames(4)
	var p: ColPlayer = lvl3.player

	var gargoyle_cases := [
		{"node": "Enemies/Gargoyle_1_OuterWall", "player_pos": Vector2(775, 414), "label": "Gargoyle_1_OuterWall (Encounter 1)"},
		{"node": "Enemies/Gargoyle_2_BellSpire", "player_pos": Vector2(1815, 246), "label": "Gargoyle_2_BellSpire (Encounter 2)"},
		{"node": "Enemies/Gargoyle_3_RampartSwoop", "player_pos": Vector2(2745, 298), "label": "Gargoyle_3_RampartSwoop (Encounter 3)"},
		{"node": "Enemies/Gargoyle_4_ApexGuardian", "player_pos": Vector2(3845, 286), "label": "Gargoyle_4_ApexGuardian (Encounter 4)"},
	]

	for case in gargoyle_cases:
		# Disable all non-tested Stage 3 enemies during each isolated Gargoyle encounter verification
		for e in get_tree().get_nodes_in_group("col_enemies"):
			if lvl3.is_ancestor_of(e):
				e.call("_set_physics_active", false)
				e.call("_set_contact_enabled", false)

		var g: ColEnemyGargoyle = lvl3.get_node(String(case["node"]))
		g.reset_enemy()
		g._flight_cooldown_timer = 0.0
		var p_pos: Vector2 = case["player_pos"]
		p.reset_for_spawn(p_pos)
		await _settle_frames(2)

		var saw_dive := false
		for _f in range(180):
			await get_tree().physics_frame
			if g.current_state == ColEnemyGargoyle.State.DIVE_ATTACK:
				saw_dive = true
			if not p.is_alive:
				break
		assert_true(
			saw_dive and not p.is_alive and p.last_death_cause.contains("Gargoyle"),
			"%s independently tracks & executes lethal aerial dive onto stationary player (final_x=%.1f vs p_x=%.1f)" % [
				String(case["label"]), g.global_position.x, p_pos.x
			]
		)

	# Verify Gargoyle_4 holds alert stance rather than diving empty perch air when player is 128px below on Sanctum_BelfryFloor
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl3.is_ancestor_of(e):
			e.call("_set_physics_active", false)
			e.call("_set_contact_enabled", false)
	var g4: ColEnemyGargoyle = lvl3.get_node("Enemies/Gargoyle_4_ApexGuardian")
	g4.reset_enemy()
	g4._flight_cooldown_timer = 0.0
	p.reset_for_spawn(Vector2(3920, 414))
	var g4_dived_empty_air := false
	for _df4 in range(50):
		await get_tree().physics_frame
		if g4.current_state == ColEnemyGargoyle.State.DIVE_ATTACK:
			g4_dived_empty_air = true
	assert_true(not g4_dived_empty_air and p.is_alive and g4.current_state in [ColEnemyGargoyle.State.APPROACH, ColEnemyGargoyle.State.ALERT_GUARD],
		"Gargoyle_4 does NOT waste dives on empty perch air while player walks 128px below")

	# Verify Spawn-Position & Direction Independence: Left-to-Right (+1) dive AND Corner overhead arc swoop
	var g1: ColEnemyGargoyle = lvl3.get_node("Enemies/Gargoyle_1_OuterWall")
	g4._set_physics_active(false)
	g4._set_contact_enabled(false)
	g1.reset_enemy()
	g1.position = Vector2(640, 414)
	g1.facing_direction = 1
	g1._flight_cooldown_timer = 0.0
	p.reset_for_spawn(Vector2(815, 414))
	await _settle_frames(2)
	var east_dive := false
	for _ef in range(180):
		await get_tree().physics_frame
		if g1.current_state == ColEnemyGargoyle.State.DIVE_ATTACK:
			east_dive = true
		if not p.is_alive:
			break
	assert_true(east_dive and g1.facing_direction == 1 and not p.is_alive,
		"Gargoyle spawned left of player independently tracks East & executes lethal dive attack")

	# Cornered right-edge encounter on BellSpire (Gargoyle_2 at 2015, player at 1945) -> arcs cleanly & kills
	g1._set_physics_active(false)
	g1._set_contact_enabled(false)
	var g2: ColEnemyGargoyle = lvl3.get_node("Enemies/Gargoyle_2_BellSpire")
	g2.reset_enemy()
	g2.position = Vector2(2015, 246)
	g2._flight_cooldown_timer = 0.0
	p.reset_for_spawn(Vector2(1945, 246))
	await _settle_frames(2)
	var corner_dive := false
	for _cf in range(180):
		await get_tree().physics_frame
		if g2.current_state == ColEnemyGargoyle.State.DIVE_ATTACK:
			corner_dive = true
		if not p.is_alive:
			break
	assert_true(corner_dive and not p.is_alive,
		"Cornered Gargoyle_2 avoids wall-lock, sweeps overhead/diagonal & lands lethal dive")

	# Full Repeat Cycle: Dodge well clear of Attack #1 -> Recover & Reposition -> Attack #2 (Dive #2) strikes stationary player!
	g2._set_physics_active(false)
	g2._set_contact_enabled(false)
	g1.reset_enemy()
	g1._flight_cooldown_timer = 0.0
	p.reset_for_spawn(Vector2(780, 414))
	await _settle_frames(2)
	var dive_count := 0
	var was_diving := false
	var dodge_timer := 0
	var did_dodge_first := false
	for _rf in range(360):
		await get_tree().physics_frame
		if g1.current_state == ColEnemyGargoyle.State.HOVER_TELEGRAPH and g1._hover_locked and not did_dodge_first:
			did_dodge_first = true
			dodge_timer = 48
		if dodge_timer > 0 and p.position.x > 610.0:
			p.touch_left = true
			dodge_timer -= 1
		else:
			p.touch_left = false
			dodge_timer = 0
		var is_diving_now := g1.current_state == ColEnemyGargoyle.State.DIVE_ATTACK
		if is_diving_now and not was_diving:
			dive_count += 1
		was_diving = is_diving_now
		if dive_count >= 2 and not p.is_alive:
			break
	p.touch_left = false
	assert_true(dive_count >= 2 and not p.is_alive,
		"Gargoyle recovers, repositions & repeats dangerous aerial attack cycle cleanly (dives=%d)" % dive_count)

	get_tree().paused = false
	lvl3.queue_free()
	await _settle_frames(2)


func test_stage_4_cursed_sentinel() -> void:
	print("\n--- TEST: World 1 Stage 4 (The Cursed Sentinel), Mechanics, Spikes, Controls, Revive & Completion ---")
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()

	var lvl4: ColLevel4 = (load("res://scenes/castle_of_lies/col_level_4.tscn") as PackedScene).instantiate()
	add_child(lvl4)
	await _settle_frames(4)

	var p: ColPlayer = lvl4.player
	var hud: ColHUD = lvl4.hud
	var s1: ColEnemySentinel = lvl4.get_node("Enemies/CursedSentinel_1_Vanguard")
	var b1: ColEnemyBlade = lvl4.get_node("Enemies/BladeEnemy_1_EntryGuard")
	var g1: ColEnemyGargoyle = lvl4.get_node("Enemies/Gargoyle_1_TowerScout")
	var a1: ColEnemyAssassin = lvl4.get_node("Enemies/ShadowAssassin_1_Gallery")
	var sp1: ColSpikeTrap = lvl4.trap_spike_first_seal

	# 1. Stage 4 identity, preserved Devil Warrior, 4 classic large controls, zero shields/attempts/ammo
	assert_eq(lvl4.stage_id, 4, "Stage 4 reports stage_id = 4")
	assert_eq(lvl4.stage_title, "W1-4: THE CURSED SENTINEL", "Stage 4 displays The Cursed Sentinel title")
	var metrics := hud.get_touch_layout_metrics()
	assert_eq(metrics["button_count"], 4, "Stage 4 preserves 4 classic arcade touch buttons")
	assert_true(
		metrics["left_size"].x >= 100.0 and metrics["blade_size"].x >= 100.0 and metrics["jump_size"].x >= 100.0
		and not _tree_has_attempt_or_death_counter(hud)
		and hud.get_node_or_null("TouchControls/ShieldBtn") == null
		and p.sprite.texture == ColPlayer.TEX_IDLE,
		"Stage 4 preserves Devil Warrior, Shadow Blade only & >= 100px touch controls without attempt counters"
	)

	# 2. Balanced multi-enemy roster & distinct Stage 4 dark-fantasy props
	var sent_cnt := 0
	var assn_cnt := 0
	var garg_cnt := 0
	var blade_cnt := 0
	var left_facing := 0
	var right_facing := 0
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl4.is_ancestor_of(e):
			if e is ColEnemySentinel:
				sent_cnt += 1
			elif e is ColEnemyAssassin:
				assn_cnt += 1
			elif e is ColEnemyGargoyle:
				garg_cnt += 1
			elif e is ColEnemyBlade:
				blade_cnt += 1
			if int(e.get("initial_facing")) < 0:
				left_facing += 1
			else:
				right_facing += 1
	assert_eq(lvl4.total_enemies, 10, "Stage 4 has balanced 10-enemy roster (not overcrowded)")
	assert_true(
		sent_cnt == 3 and assn_cnt >= 2 and garg_cnt == 2 and blade_cnt >= 2
		and left_facing > 0 and right_facing > 0,
		"Stage 4 combines Sentinels (%d), Assassins (%d), Gargoyles (%d), Blade (%d) from multiple directions" % [
			sent_cnt, assn_cnt, garg_cnt, blade_cnt
		]
	)
	assert_true(
		lvl4.get_node_or_null("CastleInteriorBackdrop/Gallery_BrokenArch1") != null
		and lvl4.get_node_or_null("Props/Obelisk_FirstSeal") != null,
		"Stage 4 features distinct Gothic broken-arch and cursed obelisk architecture"
	)

	# 3. Cursed Sentinel visual identity & slower deliberate movement speed
	assert_true(
		ColEnemySentinel.TEX_IDLE != ColEnemySentinel.TEX_DETECT
		and ColEnemySentinel.TEX_DETECT != ColEnemySentinel.TEX_WINDUP
		and ColEnemySentinel.TEX_WINDUP != ColEnemySentinel.TEX_ATTACK
		and ColEnemySentinel.TEX_ATTACK != ColEnemySentinel.TEX_RECOVER
		and ColEnemySentinel.TEX_HIT != ColEnemySentinel.TEX_DEATH
		and ColEnemySentinel.TEX_IDLE != ColEnemyBlade.TEX_IDLE
		and ColEnemySentinel.TEX_IDLE != ColEnemyAssassin.TEX_IDLE
		and ColEnemySentinel.TEX_IDLE != ColEnemyGargoyle.TEX_IDLE
		and s1.patrol_speed < b1.patrol_speed and s1.chase_speed < b1.chase_speed,
		"Cursed Sentinel has distinct 9-pose visuals and slower heavy movement than Blade Soldier"
	)

	# 4. Cursed Sentinel DETECT -> APPROACH -> WINDUP -> controlled forward ATTACK -> RECOVER -> lethal strike + spike immunity!
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl4.is_ancestor_of(e):
			e.call("_set_physics_active", false)
			e.call("_set_contact_enabled", false)
	s1._set_physics_active(true)
	s1.reset_enemy()
	sp1.trigger_spikes()
	s1.position = Vector2(960, 414)
	s1.facing_direction = -1
	p.reset_for_spawn(Vector2(825, 414)) # West across triggered Trap_Spike_1 (x=890)
	await _settle_frames(2)
	var saw_detect := false
	var saw_approach := false
	var saw_windup := false
	var saw_attack := false
	var crossed_active_spikes := false
	var sentinel_reversed := false
	var start_attack_x := 0.0
	var max_lunge_dx := 0.0
	for _sf in range(180):
		await get_tree().physics_frame
		if s1.facing_direction != -1:
			sentinel_reversed = true
		if s1.position.x <= sp1.global_position.x + 8.0:
			crossed_active_spikes = true
		match s1.current_state:
			ColEnemySentinel.State.DETECT:
				saw_detect = true
			ColEnemySentinel.State.APPROACH:
				saw_approach = true
			ColEnemySentinel.State.WINDUP:
				saw_windup = true
				start_attack_x = s1.position.x
			ColEnemySentinel.State.ATTACK:
				saw_attack = true
				if start_attack_x > 0.0:
					max_lunge_dx = maxf(max_lunge_dx, absf(s1.position.x - start_attack_x))
		if not p.is_alive:
			break
	assert_true(
		saw_detect and saw_approach and saw_windup and saw_attack
		and crossed_active_spikes and not sentinel_reversed
		and max_lunge_dx <= 34.0 and not p.is_alive and p.last_death_cause.contains("Sentinel"),
		"Cursed Sentinel marches straight across spikes, detects -> winds up -> lunges <=34px (%.1fpx) & kills stationary player" % max_lunge_dx
	)

	# 5. Fair avoidance + RECOVER opening window (cannot continuously chain attacks) + 3-hit Shadow Blade defeat!
	lvl4.full_retry_level()
	await _settle_frames(3)
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl4.is_ancestor_of(e) and e != s1:
			e.call("_set_physics_active", false)
			e.call("_set_contact_enabled", false)
	sp1.reset_trap()
	s1._set_physics_active(true)
	s1.reset_enemy()
	s1.position = Vector2(1140, 414)
	p.reset_for_spawn(Vector2(1088, 414))
	await _settle_frames(2)
	var entered_windup := false
	var entered_recover := false
	var chained_during_recover := false
	for _rf in range(120):
		await get_tree().physics_frame
		if s1.current_state == ColEnemySentinel.State.WINDUP and not entered_windup:
			entered_windup = true
			p.touch_left = true # step back safely out of heavy cleave reach during telegraph
		if s1.current_state == ColEnemySentinel.State.ATTACK:
			p.touch_left = false
		if s1.current_state == ColEnemySentinel.State.RECOVER:
			entered_recover = true
			if s1.sprite.texture != ColEnemySentinel.TEX_RECOVER:
				chained_during_recover = true
			break
	p.touch_left = false
	assert_true(entered_windup and entered_recover and p.is_alive and not chained_during_recover,
		"Player cleanly avoids heavy Sentinel swing into readable RECOVER opening (zero continuous attack chain) [windup=%s recover=%s alive=%s chained=%s state=%d px=%.1f sx=%.1f]" % [
			str(entered_windup), str(entered_recover), str(p.is_alive), str(chained_during_recover), s1.current_state, p.position.x, s1.position.x
		])

	# Shadow Blade facing & proximity check + 3-hit defeat cleanly
	p.reset_for_spawn(Vector2(915, 414))
	p.facing_direction = -1 # facing away!
	p._update_facing()
	s1.position = Vector2(955, 414)
	s1.current_state = ColEnemySentinel.State.RECOVER
	s1._state_timer = 1.5
	await _settle_frames(2)
	p.try_attack_blade()
	await _settle_frames(15)
	assert_eq(s1.current_health, 3, "Facing away from Cursed Sentinel deals 0 damage")

	for _cdw in range(10):
		await get_tree().physics_frame
	for expected_hp in [2, 1, 0]:
		p.reset_for_spawn(Vector2(915, 414))
		p.facing_direction = 1
		p._update_facing()
		s1.position = Vector2(955, 414)
		s1.current_state = ColEnemySentinel.State.RECOVER
		s1._state_timer = 1.2
		await _settle_frames(2)
		assert_true(p.try_attack_blade(), "Shadow Blade swing toward Sentinel initiates cleanly")
		await _settle_frames(14)
		assert_eq(s1.current_health, expected_hp, "Cursed Sentinel drops cleanly to HP %d on valid Shadow Blade hit" % expected_hp)
		for _cdc in range(12):
			await get_tree().physics_frame
	assert_true(not s1.is_enemy_alive() and s1.current_state in [ColEnemySentinel.State.DYING, ColEnemySentinel.State.DEAD],
		"Cursed Sentinel defeated permanently after 3 valid Shadow Blade hits")

	# Touching a living Cursed Sentinel kills player immediately on contact
	s1.reset_enemy()
	s1.position = Vector2(960, 414)
	p.reset_for_spawn(Vector2(928, 414))
	await _settle_frames(2)
	p.touch_right = true
	for _cs in range(18):
		await get_tree().physics_frame
		if not p.is_alive:
			break
	p.touch_right = false
	assert_true(not p.is_alive and p.last_death_cause.contains("Sentinel"),
		"Contact with living Cursed Sentinel kills Devil Warrior immediately (%s)" % p.last_death_cause)

	# 6. Preserved Gargoyle Hunter airborne-only vulnerability + lethal dive inside Stage 4
	lvl4.full_retry_level()
	await _settle_frames(3)
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl4.is_ancestor_of(e) and e != g1:
			e.call("_set_physics_active", false)
			e.call("_set_contact_enabled", false)
	g1._set_physics_active(true)
	g1.reset_enemy()
	g1._flight_cooldown_timer = 10.0
	p.reset_for_spawn(Vector2(g1.global_position.x - 36.0, 298))
	p.facing_direction = 1
	p._update_facing()
	await _settle_frames(2)
	p.touch_attack_just_pressed = true
	await _settle_frames(16)
	assert_eq(g1.current_health, 2, "Stage 4 grounded Gargoyle remains immune to Shadow Blade strikes")

	# 7. Stage 4 Mandatory Double-Jump Challenges (Gallery Chasm +128px & Broken Spire +128px)
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl4.is_ancestor_of(e):
			e.call("_set_physics_active", false)
			e.call("_set_contact_enabled", false)
	p.reset_for_spawn(Vector2(1210, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _s4_1 in range(46):
		await get_tree().physics_frame
	p.touch_right = false
	assert_true(not (p.is_alive and p.is_on_floor() and p.global_position.x >= 1352.0 and p.global_position.y <= 296.0),
		"Stage 4 Upper Ruined Gallery (+128px across 96px chasm) CANNOT be cleared with single jump")

	p.reset_for_spawn(Vector2(1210, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _j4_1 in range(17):
		await get_tree().physics_frame
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _j4_2 in range(48):
		await get_tree().physics_frame
		if p.global_position.x >= 1390.0:
			p.touch_right = false
		if p.global_position.x >= 1365.0 and p.is_on_floor() and p.global_position.y <= 294.0:
			break
	p.touch_right = false
	assert_true(p.is_alive and p.is_on_floor() and p.global_position.x >= 1352.0 and p.global_position.y <= 294.0,
		"Stage 4 Double Jump clears Gallery chasm safely (%s)" % str(p.global_position))

	p.reset_for_spawn(Vector2(2765, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _s4_2 in range(46):
		await get_tree().physics_frame
	p.touch_right = false
	assert_true(not (p.is_alive and p.is_on_floor() and p.global_position.x >= 2916.0 and p.global_position.y <= 296.0),
		"Stage 4 Broken Spire (+128px across 104px chasm) CANNOT be cleared with single jump")

	p.reset_for_spawn(Vector2(2765, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _k4_1 in range(17):
		await get_tree().physics_frame
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _k4_2 in range(50):
		await get_tree().physics_frame
		if p.global_position.x >= 2960.0:
			p.touch_right = false
		if p.global_position.x >= 2926.0 and p.is_on_floor() and p.global_position.y <= 294.0:
			break
	p.touch_right = false
	assert_true(p.is_alive and p.is_on_floor() and p.global_position.x >= 2916.0 and p.global_position.y <= 294.0,
		"Stage 4 Double Jump reaches Broken Spire reliably (%s)" % str(p.global_position))

	# 8. Traps, Stuck Controls Check, Rewarded Continue Progress Preservation, Retry & Full Stage 4 Completion!
	lvl4.full_retry_level()
	await _settle_frames(4)
	assert_true(lvl4.trap_collapse_bastion.underneath_mask != null and lvl4.trap_collapse_bastion.underneath_mask.visible,
		"Stage 4 collapsing bridge hides chasm seamlessly before stepping")
	assert_true(not sp1.sprite.visible and not sp1.is_active(), "Stage 4 spikes start concealed")

	# Defeat Sentinel 1 & Blade 1 BEFORE dying while holding right input -> verify stuck controls cleared + ad preserve!
	p.reset_for_spawn(Vector2(760, 414))
	await _settle_frames(4)
	s1.take_blade_hit(1)
	s1.take_blade_hit(1)
	s1.take_blade_hit(1)
	b1.take_blade_hit(1)
	b1.take_blade_hit(1)
	await _settle_frames(2)
	assert_eq(lvl4.enemies_defeated, 2, "Stage 4 tracks 2/10 defeated enemies before fatality")

	hud.right_btn.touch_index = 0
	hud.right_btn._set_pressed(true)
	p.position = Vector2(sp1.global_position.x, 414)
	p.last_death_position = p.position
	sp1.trigger_spikes()
	await _settle_frames(28)
	assert_true(
		not p.is_alive and hud.death_overlay.visible
		and not p.touch_right and hud.right_btn.touch_index == -1 and not hud.right_btn.is_active_pressed,
		"Stage 4 DeathOverlay opens & clears held movement input cleanly on death"
	)

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(hud.revives_used_in_run == 0 and GameManager.can_revive_this_run(),
		"Stage 4 cancelled rewarded ad does NOT consume revive allowance")

	AdManager.set_mock_ad_available(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(4)
	assert_true(
		p.is_alive and hud.revives_used_in_run == 1 and lvl4.enemies_defeated == 2
		and not s1.is_enemy_alive() and not b1.is_enemy_alive()
		and p.is_position_safe_for_rescue(p.global_position)
		and absf(p.global_position.x - sp1.global_position.x) > 44.0,
		"Stage 4 rewarded continue safely restores Devil Warrior & preserves 2/10 defeated progress"
	)

	# Retry resets everything cleanly + zero stuck controls
	hud.right_btn.touch_index = 1
	hud.right_btn._set_pressed(true)
	lvl4.full_retry_level()
	await _settle_frames(4)
	assert_true(
		lvl4.enemies_defeated == 0 and s1.is_enemy_alive() and s1.current_health == 3
		and not sp1.is_active() and hud.revives_used_in_run == 0
		and not p.touch_right and p.velocity == Vector2.ZERO and not hud.right_btn.is_active_pressed,
		"Stage 4 Retry resets all 10 enemies (Sentinel HP=3), traps, revive allowance & held buttons"
	)

	# Exit Gate lock while foes live -> Unlock at 10/10 -> Victory + SaveManager Stage 4 record
	assert_true(not lvl4.is_exit_unlocked and lvl4.exit_lock_bars.visible, "Stage 4 Exit Gate starts locked")
	p.reset_for_spawn(Vector2(4595, 414))
	await _settle_frames(4)
	assert_true(not lvl4.level_completed, "Stage 4 Exit Gate blocks completion while enemies remain alive")

	p.reset_for_spawn(Vector2(4510, 414))
	await _settle_frames(2)
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl4.is_ancestor_of(e):
			e.visible = true
			if e is ColEnemyGargoyle:
				var ge := e as ColEnemyGargoyle
				ge.current_state = ColEnemyGargoyle.State.AIR_GLIDE
				ge.position.y = ge._spawn_pos.y - 72.0
				ge.take_blade_hit(1)
				ge.current_state = ColEnemyGargoyle.State.AIR_GLIDE
				ge.position.y = ge._spawn_pos.y - 72.0
				ge.take_blade_hit(1)
			elif e is ColEnemySentinel:
				var se := e as ColEnemySentinel
				se.current_state = ColEnemySentinel.State.RECOVER
				se.take_blade_hit(1)
				se.take_blade_hit(1)
				se.take_blade_hit(1)
			else:
				e.set("current_state", 1)
				e.call("take_blade_hit", 1)
				e.call("take_blade_hit", 1)
	await _settle_frames(2)
	assert_true(lvl4.is_exit_unlocked and not lvl4.exit_lock_bars.visible,
		"Stage 4 Exit Gate unlocks immediately once all %d foes are slain" % lvl4.total_enemies)
	p.touch_right = true
	for _walk_exit4 in range(34):
		await get_tree().physics_frame
		if lvl4.level_completed:
			break
	p.touch_right = false
	await _settle_frames(4)
	assert_true(lvl4.level_completed and hud.victory_overlay.visible and not _tree_has_attempt_or_death_counter(hud),
		"Stage 4 completes cleanly upon reaching unlocked Exit Gate")
	assert_true(SaveManager.is_col_level_completed(4) and SaveManager.col_highest_unlocked_level >= 5,
		"SaveManager records Castle Stage 4 completion & unlocks Stage 5 slot cleanly")

	AdManager.disable_mock_mode()
	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	SaveManager.save_data()
	get_tree().paused = false
	lvl4.queue_free()
	await _settle_frames(2)


func _disable_all_stage_enemies_except(lvl: Node, keep: Node) -> void:
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl.is_ancestor_of(e) and e != keep:
			e.call("_set_physics_active", false)
			e.call("_set_contact_enabled", false)


func test_stage_5_iron_gauntlet() -> void:
	print("\n--- TEST: World 1 Stage 5 (The Iron Gauntlet), Iron Warden, 5 Enemy Types, Spikes, Controls, Revive & Completion ---")
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()

	var lvl5: ColLevel5 = (load("res://scenes/castle_of_lies/col_level_5.tscn") as PackedScene).instantiate()
	add_child(lvl5)
	await _settle_frames(4)

	var p: ColPlayer = lvl5.player
	var hud: ColHUD = lvl5.hud
	var a1: ColEnemyAssassin = lvl5.get_node("Enemies/ShadowAssassin_1_Gatehouse")
	var b1: ColEnemyBlade = lvl5.get_node("Enemies/BladeEnemy_1_Vanguard")
	var s1: ColEnemySentinel = lvl5.get_node("Enemies/CursedSentinel_1_Bastion")
	var g1: ColEnemyGargoyle = lvl5.get_node("Enemies/Gargoyle_1_ChasmSwoop")
	var w1: ColEnemyWarden = lvl5.get_node("Enemies/IronWarden_1_Executioner")
	var sp1: ColSpikeTrap = lvl5.trap_spike_gatehouse
	var sp4: ColSpikeTrap = lvl5.trap_spike_execution

	# 1. Stage 5 Regular Identity, Zero Boss Bars, Preserved Devil Warrior & 4 Large Touch Controls
	assert_eq(lvl5.stage_id, 5, "Stage 5 reports stage_id = 5")
	assert_eq(lvl5.stage_title, "W1-5: THE IRON GAUNTLET", "Stage 5 displays The Iron Gauntlet title")
	var has_boss_bar := (lvl5.find_child("*Boss*", true, false) != null) or (hud.find_child("*Boss*", true, false) != null)
	var metrics := hud.get_touch_layout_metrics()
	assert_eq(metrics["button_count"], 4, "Stage 5 preserves 4 classic arcade touch buttons")
	assert_true(
		not has_boss_bar
		and metrics["left_size"].x >= 100.0 and metrics["blade_size"].x >= 100.0 and metrics["jump_size"].x >= 100.0
		and not _tree_has_attempt_or_death_counter(hud)
		and hud.get_node_or_null("TouchControls/ShieldBtn") == null
		and p.sprite.texture == ColPlayer.TEX_IDLE,
		"Stage 5 is a regular stage (no boss bar) with Devil Warrior, Shadow Blade & >=100px touch controls"
	)

	# 2. All 5 Enemy Types Combined Escalation & Distinct Stage 5 Architecture Props
	var warden_cnt := 0
	var sent_cnt := 0
	var assn_cnt := 0
	var garg_cnt := 0
	var blade_cnt := 0
	var left_facing := 0
	var right_facing := 0
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl5.is_ancestor_of(e):
			if e is ColEnemyWarden:
				warden_cnt += 1
			elif e is ColEnemySentinel:
				sent_cnt += 1
			elif e is ColEnemyAssassin:
				assn_cnt += 1
			elif e is ColEnemyGargoyle:
				garg_cnt += 1
			elif e is ColEnemyBlade:
				blade_cnt += 1
			if int(e.get("initial_facing")) < 0:
				left_facing += 1
			else:
				right_facing += 1
	assert_eq(lvl5.total_enemies, 14, "Stage 5 has demanding yet clean 14-enemy encounter roster")
	assert_true(
		warden_cnt == 2 and sent_cnt == 3 and assn_cnt == 3 and garg_cnt == 3 and blade_cnt == 3
		and left_facing > 0 and right_facing > 0,
		"Stage 5 combines all 5 enemy types (Warden=%d, Sentinel=%d, Assassin=%d, Gargoyle=%d, Blade=%d) from varied directions" % [
			warden_cnt, sent_cnt, assn_cnt, garg_cnt, blade_cnt
		]
	)
	assert_true(
		lvl5.get_node_or_null("Props/GiantIronDoor_Entry") != null
		and lvl5.get_node_or_null("Props/ExecFrame_ChamberWest") != null
		and lvl5.get_node_or_null("Props/Chains_Exec1") != null
		and lvl5.get_node_or_null("Props/BrokenPillar_Gallows") != null,
		"Stage 5 features giant iron gates, execution frames, heavy chains & broken pillars"
	)

	# 3. Iron Warden Distinct Giant Visuals (12 poses, larger silhouette, different timing/speed from Sentinel)
	assert_true(
		ColEnemyWarden.TEX_IDLE != ColEnemyWarden.TEX_TURN
		and ColEnemyWarden.TEX_TURN != ColEnemyWarden.TEX_DETECT
		and ColEnemyWarden.TEX_WINDUP_EXEC != ColEnemyWarden.TEX_ATTACK_EXEC
		and ColEnemyWarden.TEX_WINDUP_EXEC != ColEnemyWarden.TEX_WINDUP_CRUSH
		and ColEnemyWarden.TEX_ATTACK_EXEC != ColEnemyWarden.TEX_ATTACK_CRUSH
		and ColEnemyWarden.TEX_RECOVER != ColEnemyWarden.TEX_HIT
		and ColEnemyWarden.TEX_HIT != ColEnemyWarden.TEX_DEATH
		and ColEnemyWarden.TEX_IDLE != ColEnemySentinel.TEX_IDLE
		and ColEnemyWarden.TEX_IDLE.get_height() > ColEnemySentinel.TEX_IDLE.get_height()
		and ColEnemyWarden.TEX_IDLE.get_width() > ColEnemySentinel.TEX_IDLE.get_width()
		and w1.patrol_speed < s1.patrol_speed and w1.chase_speed < s1.chase_speed
		and w1.exec_windup_duration > s1.windup_duration,
		"Iron Warden has bespoke 12-pose larger executioner visuals and distinct slower rhythm vs Cursed Sentinel"
	)

	# 4. Iron Warden TURN -> DETECT -> APPROACH across active spikes -> Heavy Execution Strike!
	_disable_all_stage_enemies_except(lvl5, w1)
	w1._set_physics_active(true)
	w1.reset_enemy()
	sp4.trigger_spikes()
	w1.position = Vector2(2660, 414)
	w1.facing_direction = 1 # facing away East initially!
	w1._update_facing()
	p.reset_for_spawn(Vector2(2515, 414)) # West across triggered Trap_Spike_4 (x=2580)
	await _settle_frames(2)
	var saw_turn := false
	var saw_detect := false
	var saw_approach := false
	var saw_windup_exec := false
	var saw_attack_exec := false
	var exec_hitbox_valid := false
	var warden_crossed_spikes := false
	var warden_reversed_at_spike := false
	var turned_west := false
	for _wf in range(240):
		await get_tree().physics_frame
		if turned_west and w1.facing_direction != -1:
			warden_reversed_at_spike = true
		if w1.facing_direction == -1:
			turned_west = true
		if w1.position.x <= sp4.global_position.x + 12.0:
			warden_crossed_spikes = true
		match w1.current_state:
			ColEnemyWarden.State.TURN:
				saw_turn = true
			ColEnemyWarden.State.DETECT:
				saw_detect = true
			ColEnemyWarden.State.APPROACH:
				saw_approach = true
			ColEnemyWarden.State.WINDUP_EXEC:
				saw_windup_exec = true
			ColEnemyWarden.State.ATTACK_EXEC:
				saw_attack_exec = true
				if w1.get_active_weapon_hitbox_rect().has_area():
					exec_hitbox_valid = true
		if not p.is_alive:
			break
	assert_true(
		saw_turn and saw_detect and saw_approach and saw_windup_exec and saw_attack_exec
		and exec_hitbox_valid and warden_crossed_spikes and not warden_reversed_at_spike
		and not p.is_alive and p.last_death_cause.contains("Iron Warden"),
		"Iron Warden turns -> detects -> marches straight across active spikes -> Heavy Execution Strike kills stationary player (%s)" % p.last_death_cause
	)

	# 5. Double-Jump overhead avoidance over Heavy Execution Strike + RECOVER punish window
	lvl5.full_retry_level()
	await _settle_frames(3)
	_disable_all_stage_enemies_except(lvl5, w1)
	w1._set_physics_active(true)
	w1.reset_enemy()
	w1._prefer_exec_next = true
	w1.position = Vector2(2760, 414)
	p.reset_for_spawn(Vector2(2705, 414))
	await _settle_frames(2)
	var exec_windup_seen := false
	var double_jumped := false
	var exec_recover_seen := false
	for _ef in range(150):
		await get_tree().physics_frame
		if w1.current_state == ColEnemyWarden.State.WINDUP_EXEC and not exec_windup_seen:
			exec_windup_seen = true
			p.touch_jump_just_pressed = true
		elif exec_windup_seen and not double_jumped and w1._state_timer <= 0.36:
			double_jumped = true
			p.touch_jump_just_pressed = true
		if w1.current_state == ColEnemyWarden.State.RECOVER:
			exec_recover_seen = true
			break
	assert_true(exec_windup_seen and double_jumped and exec_recover_seen and p.is_alive,
		"Player cleanly avoids Iron Warden Heavy Execution Strike using double jump into RECOVER window")

	# 6. Iron Warden Forward Crush (tracks player position, controlled lunge, hitbox, lethal)
	lvl5.full_retry_level()
	await _settle_frames(3)
	_disable_all_stage_enemies_except(lvl5, w1)
	w1._set_physics_active(true)
	w1.reset_enemy()
	w1._prefer_exec_next = false
	w1.position = Vector2(2790, 414)
	p.reset_for_spawn(Vector2(2680, 414)) # ~110px away -> triggers Forward Crush cleanly
	await _settle_frames(2)
	var saw_windup_crush := false
	var saw_attack_crush := false
	var crush_hitbox_valid := false
	var crush_start_x := 0.0
	var crush_max_dx := 0.0
	for _cf in range(160):
		await get_tree().physics_frame
		if w1.current_state == ColEnemyWarden.State.WINDUP_CRUSH:
			saw_windup_crush = true
			crush_start_x = w1.position.x
		elif w1.current_state == ColEnemyWarden.State.ATTACK_CRUSH:
			saw_attack_crush = true
			crush_max_dx = maxf(crush_max_dx, absf(w1.position.x - crush_start_x))
			if w1.get_active_weapon_hitbox_rect().has_area():
				crush_hitbox_valid = true
		if not p.is_alive:
			break
	assert_true(
		saw_windup_crush and saw_attack_crush and crush_hitbox_valid
		and crush_max_dx >= 18.0 and crush_max_dx <= 62.0
		and not p.is_alive and p.last_death_cause.contains("Iron Warden"),
		"Iron Warden Forward Crush winds up, performs controlled lunge (%.1fpx <= 62px) & strikes cleanly (%s)" % [
			crush_max_dx, p.last_death_cause
		]
	)

	# 7. Iron Warden Shadow Blade facing check + 4-hit defeat + Contact fatality + No arbitrary return to spawn!
	lvl5.full_retry_level()
	await _settle_frames(3)
	_disable_all_stage_enemies_except(lvl5, w1)
	w1._set_physics_active(true)
	w1.reset_enemy()
	p.reset_for_spawn(Vector2(2460, 414))
	p.facing_direction = -1 # facing away!
	p._update_facing()
	w1.position = Vector2(2502, 414)
	w1.current_state = ColEnemyWarden.State.RECOVER
	w1._state_timer = 1.5
	await _settle_frames(2)
	p.try_attack_blade()
	await _settle_frames(15)
	assert_eq(w1.current_health, 4, "Facing away from Iron Warden deals 0 Shadow Blade damage")

	for _wcw in range(10):
		await get_tree().physics_frame
	for expected_hp in [3, 2, 1, 0]:
		p.reset_for_spawn(Vector2(2460, 414))
		p.facing_direction = 1
		p._update_facing()
		w1.position = Vector2(2502, 414)
		w1.current_state = ColEnemyWarden.State.RECOVER
		w1._state_timer = 1.2
		await _settle_frames(2)
		assert_true(p.try_attack_blade(), "Shadow Blade swing toward Iron Warden initiates cleanly")
		await _settle_frames(14)
		assert_eq(w1.current_health, expected_hp, "Iron Warden drops cleanly to HP %d on valid Shadow Blade hit" % expected_hp)
		for _wcc in range(12):
			await get_tree().physics_frame
	assert_true(not w1.is_enemy_alive() and w1.current_state in [ColEnemyWarden.State.DYING, ColEnemyWarden.State.DEAD],
		"Iron Warden permanently defeated after 4 valid Shadow Blade strikes")

	# Touching living Iron Warden kills player immediately
	w1.reset_enemy()
	w1.position = Vector2(2760, 414)
	p.reset_for_spawn(Vector2(2722, 414))
	await _settle_frames(2)
	p.touch_right = true
	for _cw in range(18):
		await get_tree().physics_frame
		if not p.is_alive:
			break
	p.touch_right = false
	assert_true(not p.is_alive and p.last_death_cause.contains("Iron Warden"),
		"Contact with living Iron Warden kills Devil Warrior immediately (%s)" % p.last_death_cause)

	# 8. Preserved Stage 3 Gargoyle Hunter AI (grounded immunity + independent flight/dive) inside Stage 5
	lvl5.full_retry_level()
	await _settle_frames(3)
	_disable_all_stage_enemies_except(lvl5, g1)
	g1._set_physics_active(true)
	g1.reset_enemy()
	g1._flight_cooldown_timer = 10.0
	p.reset_for_spawn(Vector2(g1.global_position.x - 36.0, 266))
	p.facing_direction = 1
	p._update_facing()
	await _settle_frames(2)
	p.touch_attack_just_pressed = true
	await _settle_frames(16)
	assert_eq(g1.current_health, 2, "Stage 5 grounded Gargoyle remains immune to Shadow Blade strikes")

	g1._flight_cooldown_timer = 0.0
	p.reset_for_spawn(Vector2(1950, 266)) # on solid Pier_EastLanding west edge facing g1 at x=2010
	await _settle_frames(2)
	var g1_took_off := false
	var g1_dove := false
	for _gf5 in range(180):
		await get_tree().physics_frame
		if g1.current_state in [ColEnemyGargoyle.State.TAKEOFF_PREP, ColEnemyGargoyle.State.AIR_GLIDE, ColEnemyGargoyle.State.HOVER_TELEGRAPH]:
			g1_took_off = true
		elif g1.current_state == ColEnemyGargoyle.State.DIVE_ATTACK:
			g1_dove = true
		if not p.is_alive or (g1_dove and g1.current_state != ColEnemyGargoyle.State.DIVE_ATTACK):
			break
	assert_true(g1_took_off and g1_dove and (not p.is_alive or absf(g1.position.x - p.global_position.x) <= 36.0),
		"Stage 5 Gargoyle independently takes off, tracks & executes lethal aerial dive (x=%.1f vs p=%.1f, alive=%s)" % [
			g1.position.x, p.global_position.x, str(p.is_alive)
		])

	# 9. Stage 5 Precision Double-Jump Challenges (Pier_WestIron +132px & Sanctum_HighBridge +128px)
	lvl5.full_retry_level()
	await _settle_frames(3)
	_disable_all_stage_enemies_except(lvl5, null)
	p.reset_for_spawn(Vector2(1140, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _s5_1 in range(46):
		await get_tree().physics_frame
	p.touch_right = false
	assert_true(not (p.is_alive and p.is_on_floor() and p.global_position.x >= 1300.0 and p.global_position.y <= 290.0),
		"Stage 5 Pier_WestIron (+132px over 120px chasm) CANNOT be reached with single jump")

	p.reset_for_spawn(Vector2(1140, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _j5_1 in range(17):
		await get_tree().physics_frame
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _j5_2 in range(52):
		await get_tree().physics_frame
		if p.global_position.x >= 1360.0:
			p.touch_right = false
		if p.global_position.x >= 1315.0 and p.is_on_floor() and p.global_position.y <= 290.0:
			break
	p.touch_right = false
	assert_true(p.is_alive and p.is_on_floor() and p.global_position.x >= 1300.0 and p.global_position.y <= 290.0,
		"Stage 5 Double Jump lands cleanly on Pier_WestIron (%s)" % str(p.global_position))

	p.reset_for_spawn(Vector2(4365, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _s5_2 in range(44):
		await get_tree().physics_frame
	p.touch_right = false
	assert_true(not (p.is_alive and p.is_on_floor() and p.global_position.x >= 4450.0 and p.global_position.y <= 292.0),
		"Stage 5 Sanctum_HighBridge (+128px) CANNOT be reached with single jump")

	p.reset_for_spawn(Vector2(4365, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _k5_1 in range(17):
		await get_tree().physics_frame
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _k5_2 in range(48):
		await get_tree().physics_frame
		if p.global_position.x >= 4505.0:
			p.touch_right = false
		if p.global_position.x >= 4465.0 and p.is_on_floor() and p.global_position.y <= 292.0:
			break
	p.touch_right = false
	assert_true(p.is_alive and p.is_on_floor() and p.global_position.x >= 4450.0 and p.global_position.y <= 292.0,
		"Stage 5 Double Jump clears Sanctum_HighBridge climb safely (%s)" % str(p.global_position))

	# 10. Concealed Traps, Stuck Controls Check, Rewarded Continue, Retry & Final Exit Gate Victory!
	lvl5.full_retry_level()
	await _settle_frames(4)
	assert_true(lvl5.trap_collapse_gatehouse.underneath_mask != null and lvl5.trap_collapse_gatehouse.underneath_mask.visible,
		"Stage 5 collapsing bridge seamlessly masks chasm before stepping")
	assert_true(not sp1.sprite.visible and not sp1.is_active(), "Stage 5 floor spikes start concealed")

	# Defeat Assassin 1 & Blade 1 before holding movement into Trap_Spike_1 -> verify progress preserved + zero stuck buttons
	p.reset_for_spawn(Vector2(210, 414))
	await _settle_frames(6)
	a1.take_blade_hit(1)
	a1.take_blade_hit(1)
	b1.take_blade_hit(1)
	b1.take_blade_hit(1)
	await _settle_frames(2)
	assert_eq(lvl5.enemies_defeated, 2, "Stage 5 tracks 2/14 defeated enemies before fatality")

	hud.right_btn.touch_index = 0
	hud.right_btn._set_pressed(true)
	p.position = Vector2(sp1.global_position.x, 414)
	p.last_death_position = p.position
	sp1.trigger_spikes()
	await _settle_frames(28)
	assert_true(
		not p.is_alive and hud.death_overlay.visible
		and not p.touch_right and hud.right_btn.touch_index == -1 and not hud.right_btn.is_active_pressed,
		"Stage 5 DeathOverlay opens & clears held movement input cleanly on death"
	)

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(hud.revives_used_in_run == 0 and GameManager.can_revive_this_run(),
		"Stage 5 cancelled rewarded ad does NOT consume revive allowance")

	AdManager.set_mock_ad_available(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(4)
	assert_true(
		p.is_alive and hud.revives_used_in_run == 1 and lvl5.enemies_defeated == 2
		and not a1.is_enemy_alive() and not b1.is_enemy_alive()
		and p.is_position_safe_for_rescue(p.global_position)
		and absf(p.global_position.x - sp1.global_position.x) > 44.0,
		"Stage 5 rewarded continue restores Devil Warrior safely & preserves 2/14 defeated progress"
	)

	# Normal Retry resets all 14 enemies (Iron Warden HP=4, Sentinel HP=3), traps, revive allowance & held controls
	hud.right_btn.touch_index = 1
	hud.right_btn._set_pressed(true)
	lvl5.full_retry_level()
	await _settle_frames(4)
	assert_true(
		lvl5.enemies_defeated == 0 and w1.is_enemy_alive() and w1.current_health == 4
		and s1.is_enemy_alive() and s1.current_health == 3 and not sp1.is_active()
		and hud.revives_used_in_run == 0 and not p.touch_right and p.velocity == Vector2.ZERO
		and not hud.right_btn.is_active_pressed,
		"Stage 5 Retry resets all 14 enemies (Warden HP=4, Sentinel HP=3), traps, revive allowance & held buttons"
	)

	# Exit Gate locked while enemies remain -> Unlocks at 14/14 -> Regular Victory (NOT World 1 Complete!)
	assert_true(not lvl5.is_exit_unlocked and lvl5.exit_lock_bars.visible, "Stage 5 Exit Gate starts locked")
	p.reset_for_spawn(Vector2(5250, 414))
	await _settle_frames(4)
	assert_true(not lvl5.level_completed, "Stage 5 Exit Gate blocks completion while enemies remain alive")

	p.reset_for_spawn(Vector2(5165, 414))
	await _settle_frames(2)
	for e in get_tree().get_nodes_in_group("col_enemies"):
		if lvl5.is_ancestor_of(e):
			e.visible = true
			if e is ColEnemyGargoyle:
				var ge := e as ColEnemyGargoyle
				ge.current_state = ColEnemyGargoyle.State.AIR_GLIDE
				ge.position.y = ge._spawn_pos.y - 72.0
				ge.take_blade_hit(1)
				ge.current_state = ColEnemyGargoyle.State.AIR_GLIDE
				ge.position.y = ge._spawn_pos.y - 72.0
				ge.take_blade_hit(1)
			elif e is ColEnemyWarden:
				var we := e as ColEnemyWarden
				we.current_state = ColEnemyWarden.State.RECOVER
				for _h in range(4):
					we.take_blade_hit(1)
			elif e is ColEnemySentinel:
				var se := e as ColEnemySentinel
				se.current_state = ColEnemySentinel.State.RECOVER
				for _s in range(3):
					se.take_blade_hit(1)
			else:
				e.set("current_state", 1)
				e.call("take_blade_hit", 1)
				e.call("take_blade_hit", 1)
	await _settle_frames(2)
	assert_true(lvl5.is_exit_unlocked and not lvl5.exit_lock_bars.visible,
		"Stage 5 Exit Gate unlocks immediately once all %d foes are slain" % lvl5.total_enemies)
	p.touch_right = true
	for _walk_exit5 in range(34):
		await get_tree().physics_frame
		if lvl5.level_completed:
			break
	p.touch_right = false
	await _settle_frames(4)
	assert_true(
		lvl5.level_completed and hud.victory_overlay.visible
		and hud.victory_title.text == "STAGE 5 CLEARED!"
		and not hud.victory_title.text.contains("WORLD")
		and not _tree_has_attempt_or_death_counter(hud),
		"Stage 5 completes cleanly as regular Stage 5 victory without WORLD 1 COMPLETE or boss banner"
	)
	hud._on_next_stage_pressed()
	await _settle_frames(2)
	assert_true(hud.victory_modal.visible and hud.victory_modal_title.text.contains("STAGE 6"),
		"Next Stage on Stage 5 victory cleanly displays Stage 6 / World 2 sealed modal")
	assert_true(SaveManager.is_col_level_completed(5) and SaveManager.col_highest_unlocked_level >= 6,
		"SaveManager records Castle Stage 5 completion & preserves progression into World 2")

	AdManager.disable_mock_mode()
	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	SaveManager.save_data()
	get_tree().paused = false
	lvl5.queue_free()
	await _settle_frames(2)
