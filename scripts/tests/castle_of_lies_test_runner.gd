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
	await test_camera_scale_devil_movement_and_double_jumps()
	await test_sword_swing_hitbox_contact_death_and_4btn_hud()
	await test_no_attempts_and_rewarded_revive_rules()
	await test_blade_enemies_traps_gate_lock_and_victory()


func test_main_menu_and_castle_menu_preserved() -> void:
	print("\n--- TEST: Preserved Main Menu Card & 4-World Castle Menu ---")
	var main_menu: Control = (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate()
	add_child(main_menu)
	await _settle_frames(2)

	var col_card := main_menu.get_node_or_null("MarginContainer/VBoxContainer/CardsGrid/CardCastleOfLies") as BaseButton
	var status_lbl := main_menu.get_node_or_null("MarginContainer/VBoxContainer/CardsGrid/CardCastleOfLies/VBox/Status") as Label
	assert_true(col_card != null and status_lbl != null, "Main menu keeps CardCastleOfLies")
	assert_true(status_lbl.text == "▶ PLAY NOW", "Main menu Castle of Lies active")
	main_menu.queue_free()
	await _settle_frames(2)

	var col_menu: CastleOfLiesMenu = (load("res://scenes/castle_of_lies/col_menu.tscn") as PackedScene).instantiate()
	add_child(col_menu)
	await _settle_frames(2)

	assert_eq(CastleOfLiesMenu.WORLD_DEFS.size(), 4, "Castle menu keeps 4 Worlds")
	assert_eq(CastleOfLiesMenu.TOTAL_STAGES, 20, "Castle menu keeps 20 planned stages")
	var b1 := col_menu.get_level_button(1)
	var b2 := col_menu.get_level_button(2)
	assert_eq((b1.get_child(0).get_child(1) as Label).text, "Forgotten Entrance", "Stage 1 preserves Forgotten Entrance")
	assert_eq((b2.get_child(0).get_child(2) as Label).text, "IN DEVELOPMENT", "Stage 2 stays unbuilt until Stage 1 approval")

	col_menu.queue_free()
	await _settle_frames(2)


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
