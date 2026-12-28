class_name CastleOfLiesTestRunner
extends Node

## Automated test suite for Castle of Lies — Foundation, Menu, The Shadow,
## Isometric Physics, Double Jump, Deterministic Hidden Traps, Shield Architecture & Stage 1.

var passed_count: int = 0
var failed_count: int = 0
@export var auto_quit: bool = true


func _ready() -> void:
	if not auto_quit:
		return
	print("\n============================================================")
	print("   CASTLE OF LIES — WORLD 1 STAGE 1 TEST SUITE   ")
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
	await test_main_menu_and_castle_menu_architecture()
	test_save_manager_col_isolation_and_compat()
	await test_shadow_character_movement_jump_and_double_jump()
	await test_shield_architecture_and_hud_controls()
	await test_stage1_traps_determinism_death_retry_and_completion()


func test_main_menu_and_castle_menu_architecture() -> void:
	print("\n--- TEST: Main Menu Card & Castle of Lies 4-World Menu ---")
	var main_menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(main_menu)
	await _settle_frames(2)

	var col_card: Button = main_menu.get_node_or_null("MarginContainer/VBoxContainer/CardsGrid/CardCastleOfLies")
	assert_true(col_card != null, "Main Menu contains CardCastleOfLies")
	var col_status: Label = col_card.get_node("VBox/Status")
	assert_eq(col_status.text, "▶ PLAY NOW", "CardCastleOfLies displays '▶ PLAY NOW'")
	main_menu.queue_free()
	await _settle_frames(2)

	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()
	SaveManager.col_highest_unlocked_level = 1
	SaveManager.col_completed_levels = []
	SaveManager.col_stage_stars = {}

	var col_menu: CastleOfLiesMenu = load("res://scenes/castle_of_lies/col_menu.tscn").instantiate()
	add_child(col_menu)
	await _settle_frames(2)

	var worlds_box := col_menu.worlds_container
	assert_eq(worlds_box.get_child_count(), 4, "Castle of Lies Menu renders all 4 castle worlds")
	assert_true("CASTLE OF SHADOWS" in (worlds_box.get_node("WorldSection_1/WorldHeader_1/TitleLabel") as Label).text, "World 1 is Castle of Shadows")
	assert_true("CASTLE OF INFERNO" in (worlds_box.get_node("WorldSection_2/WorldHeader_2/TitleLabel") as Label).text, "World 2 is Castle of Inferno")
	assert_true("CASTLE OF DECEPTION" in (worlds_box.get_node("WorldSection_3/WorldHeader_3/TitleLabel") as Label).text, "World 3 is Castle of Deception")
	assert_true("CASTLE OF ETERNITY" in (worlds_box.get_node("WorldSection_4/WorldHeader_4/TitleLabel") as Label).text, "World 4 is Castle of Eternity")

	for lvl_id in range(1, 21):
		assert_true(col_menu.get_level_button(lvl_id) != null, "Stage %d card exists inside 4-world Castle grid" % lvl_id)

	var b1 := col_menu.get_level_button(1)
	assert_eq((b1.get_node("VBox/NameLabel") as Label).text, "Forgotten Entrance", "Stage 1 is named Forgotten Entrance")
	assert_eq((b1.get_node("VBox/StateLabel") as Label).text, "ENTER CASTLE", "Stage 1 is ready to enter on fresh save")

	var b2 := col_menu.get_level_button(2)
	assert_eq((b2.get_node("VBox/StateLabel") as Label).text, "IN DEVELOPMENT", "Stage 2 stays unbuilt/IN DEVELOPMENT per Stage 1 scope")

	col_menu._on_level_pressed(2)
	assert_true(col_menu.message_modal.visible and "CHAMBER LOCKED" in col_menu.modal_title.text,
		"Clicking unimplemented Stage 2 shows clean CHAMBER LOCKED modal")
	col_menu._on_modal_close()

	col_menu._select_world_tab(1)
	assert_eq(col_menu.back_button.text, "◀ WORLDS", "Selecting World 1 switches back button to ◀ WORLDS")
	assert_true(worlds_box.get_node("WorldSection_1").visible and not worlds_box.get_node("WorldSection_2").visible,
		"World 1 filter isolates Castle of Shadows")
	col_menu._on_back_pressed()
	assert_eq(col_menu.current_selected_world, 0, "Back returns from world filter to All Worlds")

	col_menu.queue_free()
	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	await _settle_frames(2)


func test_save_manager_col_isolation_and_compat() -> void:
	print("\n--- TEST: SaveManager col_* Progression Isolation ---")
	var orig_ch_high := SaveManager.highest_unlocked_level
	var orig_ch := SaveManager.completed_levels.duplicate()
	var orig_ch_stars := SaveManager.stage_stars.duplicate()
	var orig_bb_high := SaveManager.bb_highest_unlocked_level
	var orig_bb := SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars := SaveManager.bb_stage_stars.duplicate()
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()

	var legacy := {
		"schema_version": 2,
		"highest_unlocked_level": 4,
		"completed_levels": [1, 2, 3],
		"bb_highest_unlocked_level": 9,
		"bb_completed_levels": [1, 8],
		"nn_highest_unlocked_level": 20,
		"nn_completed_levels": [1, 20],
	}
	SaveManager._apply_dict(legacy)
	assert_eq(SaveManager.col_highest_unlocked_level, 1, "Legacy v2 save safely defaults col_highest_unlocked_level = 1")
	assert_eq(SaveManager.get_col_completed_count(), 0, "Legacy v2 save defaults col_completed_levels empty")

	SaveManager.complete_col_level(1, 3)
	assert_true(SaveManager.is_col_level_completed(1), "Castle Stage 1 recorded complete")
	assert_eq(SaveManager.get_col_level_stars(1), 3, "Castle Stage 1 best stars = 3")
	SaveManager.record_col_level_stars(1, 1)
	assert_eq(SaveManager.get_col_level_stars(1), 3, "Castle best stars never downgraded")
	assert_eq(SaveManager.completed_levels, [1, 2, 3], "Coin Hell save state untouched")
	assert_eq(SaveManager.bb_completed_levels, [1, 8], "Bullet Betrayal save state untouched")
	assert_eq(SaveManager.nn_completed_levels, [1, 20], "Ninja Nightmare save state untouched")

	SaveManager.highest_unlocked_level = orig_ch_high
	SaveManager.completed_levels.assign(orig_ch)
	SaveManager.stage_stars = orig_ch_stars
	SaveManager.bb_highest_unlocked_level = orig_bb_high
	SaveManager.bb_completed_levels.assign(orig_bb)
	SaveManager.bb_stage_stars = orig_bb_stars
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	SaveManager.save_data()


func test_shadow_character_movement_jump_and_double_jump() -> void:
	print("\n--- TEST: The Shadow Isometric Movement, Jump, Single Double-Jump & Landing Reset ---")
	var lvl: ColLevel1 = load("res://scenes/castle_of_lies/col_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p: ColPlayer = lvl.player
	assert_true(p != null and p.is_alive, "Shadow character loads alive inside Stage 1")
	assert_true(p.body_sprite != null and p.body_sprite.texture == ColPlayer.TEX_IDLE, "Shadow uses bespoke cloaked idle texture")
	assert_true(p.ground_shadow != null and p.ground_shadow.visible, "Ground contact shadow visible for isometric height clarity")
	assert_true(not ("shuriken_ammo" in p) and not ("allow_shadow_burst" in p),
		"Shadow is a distinct character class (not a recolored Ninja Nightmare player)")
	assert_eq(p.max_air_jumps, 1, "Double jump strictly limited to 1 airborne jump")

	# Supported directional isometric movement (Up, Down, Left, Right, Diagonal)
	var start_pos := p.world_pos
	p.touch_move_vec = Vector2(0.0, -1.0) # Screen Up (-wx, -wy)
	for _i in range(10):
		await get_tree().physics_frame
	assert_true(p.world_pos.x < start_pos.x - 0.1 and p.world_pos.y < start_pos.y - 0.1,
		"Screen Up moves Shadow cleanly deep into isometric hall (-wx, -wy)")
	assert_true(p.body_sprite.texture in ColPlayer.RUN_FRAMES, "Running updates animated stride sprites")

	var mid_pos := p.world_pos
	p.world_vel = Vector3.ZERO
	p.touch_move_vec = Vector2(1.0, 0.0) # Screen Right (+wx, -wy)
	for _j in range(14):
		await get_tree().physics_frame
	assert_true(p.world_pos.x > mid_pos.x + 0.1 and p.world_pos.y < mid_pos.y - 0.1,
		"Screen Right moves Shadow cleanly diagonally across flagstones (+wx, -wy)")
	p.touch_move_vec = Vector2.ZERO
	p.world_vel = Vector3.ZERO
	p.world_pos = Vector3(2.5, 15.5, 0.0)
	await _settle_frames(2)

	# Normal Jump -> Single Double Jump -> No 3rd mid-air jump -> Landing resets double jump!
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	assert_true(not p.is_grounded and p.world_pos.z > 0.0 and p.world_vel.z > 100.0, "Normal jump launches Shadow cleanly")
	assert_eq(p.body_sprite.texture, ColPlayer.TEX_JUMP, "Normal jump uses jump texture")
	assert_eq(p.air_jumps_remaining, 1, "1 double jump available while airborne")

	for _air1 in range(12):
		await get_tree().physics_frame
	var z_before_dbl := p.world_pos.z
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	assert_eq(p.air_jumps_remaining, 0, "Double jump consumes the single airborne jump slot")
	assert_eq(p.body_sprite.texture, ColPlayer.TEX_DOUBLE_JUMP, "Double jump displays distinct spectral swirl sprite")
	assert_true(p.world_vel.z > 150.0, "Double jump imparts upward velocity")

	# 3rd jump while still airborne must NOT fire!
	for _air2 in range(4):
		await get_tree().physics_frame
	var vel_before_third := p.world_vel.z
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	assert_eq(p.air_jumps_remaining, 0, "No 3rd mid-air jump allowed")
	assert_true(p.world_vel.z <= vel_before_third, "Attempting 3rd air jump adds zero upward boost")

	for _land in range(55):
		await get_tree().physics_frame
		if p.is_grounded:
			break
	assert_true(p.is_grounded and p.world_pos.z == 0.0, "Shadow lands back cleanly on stone floor (z_before_dbl=%.1f)" % z_before_dbl)
	assert_eq(p.air_jumps_remaining, 1, "Landing cleanly resets double-jump allowance back to 1")

	# Double-Jump Breach verification: Rampart (2, 7, z=24) -> Broken Chasm -> Upper Bastion (z=66)
	# Single jump alone CANNOT scale +42px chasm (max_h=36.6 < 42.0)
	p.reset_for_spawn(Vector3(2.5, 7.25, ColIsoUtils.RAMPART_Z))
	p.touch_move_vec = Vector2(1.0, -1.0).normalized() # NE isometric axis (-wy along x=2.5)
	p.touch_jump_just_pressed = true
	for _s in range(45):
		await get_tree().physics_frame
		if not p.is_alive:
			break
	assert_true(p.world_pos.z < ColIsoUtils.BASTION_Z or not p.is_alive,
		"Broken Bastion Breach (+42px over void chasm) CANNOT be cleared with single jump alone")

	# Retry & clear exact same Breach cleanly using Jump + Double Jump!
	lvl.full_retry_level()
	await _settle_frames(2)
	p.reset_for_spawn(Vector3(2.5, 7.25, ColIsoUtils.RAMPART_Z))
	p.touch_move_vec = Vector2(1.0, -1.0).normalized() # NE isometric axis (-wy)
	p.touch_jump_just_pressed = true
	for _up in range(18):
		await get_tree().physics_frame
	p.touch_jump_just_pressed = true # Double jump mid-chasm!
	for _cross in range(46):
		await get_tree().physics_frame
		if p.is_grounded and absf(p.world_pos.z - ColIsoUtils.BASTION_Z) < 1.0:
			break
	assert_true(p.is_alive and p.is_grounded and absf(p.world_pos.z - ColIsoUtils.BASTION_Z) < 1.0 and p.world_pos.y <= 5.0,
		"Double Jump reliably vaults Shadow onto Upper Bastion (pos=%s)" % str(p.world_pos))

	lvl.queue_free()
	await _settle_frames(2)


func test_shield_architecture_and_hud_controls() -> void:
	print("\n--- TEST: One-Click Shield Architecture & No-Fire/No-Shuriken HUD ---")
	var lvl: ColLevel1 = load("res://scenes/castle_of_lies/col_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(3)

	var p: ColPlayer = lvl.player
	var hud: ColHUD = lvl.hud

	# Verify strictly 1 Shield button + Jump button + D-Pad, ZERO Shuriken or Fire buttons
	assert_true(hud.dpad_control != null and hud.shield_btn != null and hud.jump_btn != null,
		"Castle HUD includes isometric D-Pad, Shield button, and Jump button")
	assert_true(hud.find_child("ShurikenBtn", true, false) == null and hud.find_child("FireBtn", true, false) == null,
		"Castle HUD has strictly NO Shuriken button and NO Fire button")
	assert_eq(hud.shield_btn.action_name, "col_shield", "Shield button binds single Shield action cleanly")

	# Single click activates brief shield window cleanly
	assert_true(p.is_shield_ready() and not p.is_shield_active, "Shield starts ready & inactive")
	p.touch_shield_just_pressed = true
	await get_tree().physics_frame
	assert_true(p.is_shield_active and p.shield_aura != null and p.shield_aura.visible,
		"Single tap activates defensive shield state and aura")
	assert_true(p.try_absorb_incoming_attack("test_blow", false),
		"Active shield blocks incoming attack during defense window")

	# Expires cleanly (no hold-to-block / no permanent invulnerability!)
	for _w in range(26):
		await get_tree().physics_frame
	assert_true(not p.is_shield_active and not p.can_block_incoming_attack(false),
		"Shield expires automatically after brief window (not permanent invulnerability)")
	assert_true(not p.activate_shield(), "Shield enforces cooldown against instant re-spam")

	# Wait cooldown completion & verify late shield after hit does NOT save player
	for _cd in range(55):
		await get_tree().physics_frame
		if p.is_shield_ready():
			break
	assert_true(p.is_shield_ready(), "Shield recovers after cooldown cleanly")
	assert_true(not p.try_absorb_incoming_attack("late_blow", true),
		"Late shield flag (damage already landed) never blocks retroactively")
	p.die("spikes")
	assert_true(not p.activate_shield(), "Late shield press after death cannot activate or save dead player")

	lvl.queue_free()
	await _settle_frames(2)


func test_stage1_traps_determinism_death_retry_and_completion() -> void:
	print("\n--- TEST: Stage 1 Hidden Traps, Determinism, Death/Retry Reset & Exit Clear ---")
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()
	var orig_ch := SaveManager.completed_levels.duplicate()
	var orig_bb := SaveManager.bb_completed_levels.duplicate()
	var orig_nn := SaveManager.nn_completed_levels.duplicate()
	SaveManager.col_highest_unlocked_level = 1
	SaveManager.col_completed_levels = []
	SaveManager.col_stage_stars = {}

	var lvl: ColLevel1 = load("res://scenes/castle_of_lies/col_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p: ColPlayer = lvl.player
	var hud: ColHUD = lvl.hud

	# 1. Traps start hidden / intact with zero warning signs
	assert_true(lvl.trap_collapse_threshold.is_intact(), "Collapsing threshold floor begins ordinary & intact")
	assert_true(not lvl.trap_spike_left_nave.is_active(), "Hidden spike trap starts invisible & concealed")

	# Step onto Collapsing Floor (3, 13) -> collapses IMMEDIATELY -> player falls & dies
	p.reset_for_spawn(Vector3(3.5, 13.5, ColIsoUtils.FLOOR_Z))
	await get_tree().physics_frame
	assert_true(not lvl.trap_collapse_threshold.is_intact(),
		"Collapsing stone slab collapses IMMEDIATELY underfoot with zero countdown/warning")
	for _fall in range(55):
		await get_tree().physics_frame
		if not p.is_alive:
			break
	assert_true(not p.is_alive and p.last_death_cause == "abyss", "Collapsing floor drops player into lethal abyss")
	await get_tree().create_timer(0.50).timeout
	assert_true(hud.death_overlay.visible, "Death opens Castle DeathOverlay cleanly")

	# Retry resets ALL traps identically & deterministically
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_true(p.is_alive and p.world_pos.distance_to(lvl.spawn_world_pos) < 0.05, "Retry restores Shadow to gatehouse spawn")
	assert_true(lvl.trap_collapse_threshold.is_intact() and lvl.trap_collapse_threshold.visible,
		"Retry restores collapsed floor slab cleanly")
	assert_eq(lvl.attempts_count, 2, "Retry increments Attempt counter deterministically")

	# Test Sudden Spike Trap at (2, 10)
	p.reset_for_spawn(Vector3(2.5, 10.5, ColIsoUtils.FLOOR_Z))
	await _settle_frames(2)
	assert_true(lvl.trap_spike_left_nave.is_active(), "Hidden spike trap emerges suddenly on step")
	assert_true(not p.is_alive and p.last_death_cause == "spikes", "Sudden spikes kill player immediately")

	# Determinism check: retry and verify BOTH traps sit at exact same grid coords and trigger again identically
	lvl.full_retry_level()
	await _settle_frames(2)
	assert_true(not lvl.trap_spike_left_nave.is_active(), "Retry resets emerged spikes back to concealed state")
	assert_eq(lvl.trap_collapse_threshold.grid_coord, Vector2i(3, 13), "Collapsing floor coords deterministic across retries")
	assert_eq(lvl.trap_spike_left_nave.grid_coord, Vector2i(2, 10), "Spike trap coords deterministic across retries")

	# Test complete route survival -> reach Sanctum Exit Gate -> WORLD 1 STAGE 1 CLEARED!
	p.reset_for_spawn(Vector3(2.5, 1.55, ColIsoUtils.BASTION_Z))
	p.touch_move_vec = Vector2(1.0, 1.0).normalized() # SE isometric axis (+wx along y=1.55 toward exit (3.5, 1.55))
	for _ex in range(30):
		await get_tree().physics_frame
		if lvl.level_completed:
			break
	assert_true(lvl.level_completed and hud.victory_overlay.visible,
		"Surviving route into Sanctum Exit Gate completes Stage 1 and opens VictoryOverlay")
	assert_true(SaveManager.is_col_level_completed(1), "SaveManager records Castle Stage 1 complete")
	assert_eq(SaveManager.completed_levels, orig_ch, "Coin Hell progression isolated")
	assert_eq(SaveManager.bb_completed_levels, orig_bb, "Bullet Betrayal progression isolated")
	assert_eq(SaveManager.nn_completed_levels, orig_nn, "Ninja Nightmare progression isolated")

	hud.victory_next_stage_btn.pressed.emit()
	assert_true(hud.victory_modal.visible and ("STAGE 2" in hud.victory_modal_title.text),
		"Next Stage button notifies clean boundary before unbuilt Stage 2")

	lvl.queue_free()
	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	SaveManager.save_data()
	await _settle_frames(2)
