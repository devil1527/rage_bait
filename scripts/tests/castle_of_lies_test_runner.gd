class_name CastleOfLiesTestRunner
extends Node

## Automated test suite for Castle of Lies (2D Side-Scrolling Arcade Architecture) —
## World 1: Castle of Shadows — Stage 1: Forgotten Entrance.
## Verifies Menu integration, SaveManager isolation, Camera & Character scale matching
## Retro Rage Arcade sections, The Shadow movement + single double-jump + 1-click Shield,
## 4-button arcade HUD (NO Shuriken/Fire), seamless collapsing floors, hidden spikes,
## deterministic Retry resets, and Stage 1 completion.

var passed_count: int = 0
var failed_count: int = 0
@export var auto_quit: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not auto_quit:
		return
	print("\n============================================================")
	print("   CASTLE OF LIES — WORLD 1 STAGE 1 (2D ARCADE) TEST SUITE  ")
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
	await test_camera_character_scale_and_shadow_movement()
	await test_single_click_shield_and_4button_arcade_hud()
	await test_stage1_traps_determinism_retry_and_victory()


func test_main_menu_and_castle_menu_architecture() -> void:
	print("\n--- TEST: Main Menu Card & Castle 4-World / 20-Stage Structure ---")
	var main_menu: Control = (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate()
	add_child(main_menu)
	await _settle_frames(2)

	var col_card := main_menu.get_node_or_null("MarginContainer/VBoxContainer/CardsGrid/CardCastleOfLies") as BaseButton
	var status_lbl := main_menu.get_node_or_null("MarginContainer/VBoxContainer/CardsGrid/CardCastleOfLies/VBox/Status") as Label
	assert_true(col_card != null and status_lbl != null, "Main menu keeps CardCastleOfLies")
	assert_true(status_lbl.text == "▶ PLAY NOW", "Main menu Castle of Lies shows ▶ PLAY NOW")
	main_menu.queue_free()
	await _settle_frames(2)

	var col_menu: CastleOfLiesMenu = load("res://scenes/castle_of_lies/col_menu.tscn").instantiate()
	add_child(col_menu)
	await _settle_frames(2)

	assert_eq(CastleOfLiesMenu.WORLD_DEFS.size(), 4, "Castle of Lies menu preserved with 4 Worlds")
	assert_eq(CastleOfLiesMenu.TOTAL_STAGES, 20, "Castle of Lies menu preserves 20 planned stage slots")
	for s_id in range(1, 21):
		assert_true(col_menu.get_level_button(s_id) != null, "Stage %d button present in Castle menu" % s_id)

	var b1 := col_menu.get_level_button(1)
	var b2 := col_menu.get_level_button(2)
	assert_eq((b1.get_child(0).get_child(1) as Label).text, "Forgotten Entrance", "Stage 1 preserves Forgotten Entrance")
	assert_eq((b1.get_child(0).get_child(2) as Label).text, "ENTER CASTLE", "Stage 1 available on fresh save")
	assert_eq((b2.get_child(0).get_child(2) as Label).text, "IN DEVELOPMENT", "Stage 2 stays locked/IN DEVELOPMENT")

	b2.pressed.emit()
	assert_true(col_menu.message_modal.visible and "CHAMBER LOCKED" in col_menu.modal_title.text,
		"Clicking unimplemented Stage 2 opens CHAMBER LOCKED modal")
	col_menu.modal_ok_btn.pressed.emit()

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
	assert_eq(SaveManager.col_completed_levels.size(), 0, "Legacy save defaults col_completed_levels empty")

	SaveManager.complete_col_level(1, 3)
	assert_true(SaveManager.is_col_level_completed(1), "Castle Stage 1 marked completed")
	assert_eq(SaveManager.get_col_level_stars(1), 3, "Castle Stage 1 star rating saved as 3")
	SaveManager.complete_col_level(1, 1)
	assert_eq(SaveManager.get_col_level_stars(1), 3, "Best Castle star rating never downgraded")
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


func test_camera_character_scale_and_shadow_movement() -> void:
	print("\n--- TEST: Arcade Camera Scale, Continuous Castle World, Shadow Movement & Double Jump ---")
	var lvl: ColLevel1 = load("res://scenes/castle_of_lies/col_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p: ColPlayer = lvl.player
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	assert_true(p != null and p is CharacterBody2D and p.is_alive, "ColPlayer is an active CharacterBody2D inside Stage 1")
	assert_true(cam != null and cam.zoom == Vector2.ONE, "Camera2D uses standard 1:1 arcade scale (no miniature board zoom)")
	assert_eq(cam.limit_bottom, 540, "Camera2D bottom limit matches 960x540 arcade viewport")
	assert_eq(cam.limit_right, 3360, "Camera2D right limit covers continuous 3360px castle level")

	var nn_idle: Texture2D = load("res://assets/sprites/nn_ninja_idle.png")
	assert_true(p.sprite != null and p.sprite.texture == ColPlayer.TEX_IDLE, "Shadow uses bespoke cloaked idle texture")
	assert_true(p.sprite.texture != nn_idle and p.sprite.texture.get_height() >= nn_idle.get_height(),
		"Shadow sprite scale (%dpx tall) matches/exceeds Ninja scale (%dpx) with distinct silhouette" % [p.sprite.texture.get_height(), nn_idle.get_height()])

	# Horizontal movement
	var start_x := p.global_position.x
	p.touch_right = true
	for _i in range(18):
		await get_tree().physics_frame
	p.touch_right = false
	assert_true(p.global_position.x > start_x + 40.0, "Shadow runs smoothly right across stone hall")
	assert_true(p.facing_direction == 1 and not p.sprite.flip_h, "Shadow faces right without inverted sprite")

	# Normal jump -> Double Jump -> No 3rd mid-air jump -> Landing resets air jump to 1
	p.global_position = Vector2(200, 414)
	p.velocity = Vector2.ZERO
	await _settle_frames(2)
	assert_true(p.is_on_floor(), "Shadow stands stably on Gatehouse stone floor")
	assert_eq(p.air_jumps_remaining, 1, "Double jump slot starts at 1")

	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	assert_true(p.velocity.y < -400.0, "Primary jump launches upward")
	for _i in range(8):
		await get_tree().physics_frame
	assert_eq(p.air_jumps_remaining, 1, "Airborne double jump remains available during first jump")

	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	assert_eq(p.air_jumps_remaining, 0, "Double jump consumes the single air-jump slot")
	assert_true(p.velocity.y < -380.0, "Double jump applies crisp second upward boost")
	var vy_after_dbl := p.velocity.y

	for _i in range(6):
		await get_tree().physics_frame
	var vy_before_3rd := p.velocity.y
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	assert_true(p.velocity.y >= vy_before_3rd - 10.0 and p.air_jumps_remaining == 0,
		"Strictly zero 3rd mid-air jump allowed")
	assert_true(vy_after_dbl < 0.0, "Double jump boosted cleanly")

	# Wait for clean landing
	for _i in range(70):
		await get_tree().physics_frame
		if p.is_on_floor():
			break
	assert_true(p.is_on_floor(), "Shadow lands back cleanly on stone floor")
	assert_eq(p.air_jumps_remaining, 1, "Landing resets double jump allowance back to 1")

	# Verify Upper Keep Bastion (x=1310, top y=296 vs corridor top y=432 => 136px climb across 130px cistern chasm):
	# Physically impossible with 1 jump alone; reliably cleared with Double Jump!
	p.reset_for_spawn(Vector2(1152, 414))
	await _settle_frames(2)
	p.touch_right = true
	p.touch_jump_just_pressed = true
	await get_tree().physics_frame
	for _s in range(48):
		await get_tree().physics_frame
	p.touch_right = false
	var single_jump_cleared := p.is_alive and p.is_on_floor() and p.global_position.x >= 1310.0 and p.global_position.y < 300.0
	assert_true(not single_jump_cleared, "Upper Keep Bastion (+136px rise) CANNOT be cleared with single jump alone")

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
		"Double Jump cleanly vaults Shadow over cistern chasm onto Upper Keep (pos=%s)" % str(p.global_position))

	lvl.queue_free()
	await _settle_frames(2)


func test_single_click_shield_and_4button_arcade_hud() -> void:
	print("\n--- TEST: 4-Button Arcade HUD (No Shuriken/Fire) & Single-Click Tactical Shield ---")
	var lvl: ColLevel1 = load("res://scenes/castle_of_lies/col_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(3)

	var p: ColPlayer = lvl.player
	var hud: ColHUD = lvl.hud
	assert_true(hud.left_btn != null and hud.right_btn != null and hud.shield_btn != null and hud.jump_btn != null,
		"HUD exposes classic 4-button arcade touch layout (Left, Right, Shield, Jump)")
	assert_true(
		hud.get_node_or_null("TouchControls/ShurikenBtn") == null
		and hud.get_node_or_null("TouchControls/FireBtn") == null
		and hud.get_node_or_null("TouchControls/ShootBtn") == null
		and hud.get_node_or_null("TouchControls/DPadBase") == null,
		"Castle HUD contains strictly NO Shuriken, Fire, or isometric D-pad buttons"
	)

	assert_true(p.is_shield_ready() and not p.is_shield_active, "Shield begins ready & inactive")
	p.touch_shield_just_pressed = true
	await get_tree().physics_frame
	assert_true(p.is_shield_active and p.shield_aura.visible, "Single tap raises defensive shield & visible aura")
	assert_true(p.sprite.texture == ColPlayer.TEX_SHIELD, "Shield stance updates character sprite")
	assert_true(p.try_absorb_incoming_attack("stage2_slash"), "Active Shield absorbs incoming enemy strike")
	assert_true(not p.is_shield_active and not p.is_shield_ready(), "Absorbing strike consumes Shield and starts cooldown")
	assert_true(not p.try_activate_shield(), "Instant re-tap during cooldown is blocked (no infinite hold/spam)")

	# Wait for cooldown expiration
	for _c in range(78):
		await get_tree().physics_frame
	assert_true(p.is_shield_ready(), "Shield recovers cleanly after bounded cooldown")

	# Confirm duration auto-expiry when no attack hits
	assert_true(p.try_activate_shield(), "Second Shield activation works after recovery")
	for _d in range(28):
		await get_tree().physics_frame
	assert_true(not p.is_shield_active, "Active Shield expires automatically (no permanent invulnerability)")

	# Non-retroactive protection on death
	p.die("Test strike")
	assert_true(not p.try_absorb_incoming_attack("late_block"), "Shield cannot retroactively absorb attack after death")
	assert_true(not p.try_activate_shield(), "Dead Shadow cannot raise Shield")

	lvl.queue_free()
	await _settle_frames(2)


func test_stage1_traps_determinism_retry_and_victory() -> void:
	print("\n--- TEST: Hidden Collapsing Floors, Sudden Spikes, Retry Reset & Stage 1 Clear ---")
	var orig_col_high := SaveManager.col_highest_unlocked_level
	var orig_col_comp := SaveManager.col_completed_levels.duplicate()
	var orig_col_stars := SaveManager.col_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()

	var lvl: ColLevel1 = load("res://scenes/castle_of_lies/col_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p: ColPlayer = lvl.player
	var hud: ColHUD = lvl.hud
	var c1: ColCollapsingFloor = lvl.trap_collapse_threshold
	var c2: ColCollapsingFloor = lvl.trap_collapse_gallery
	var c3: ColCollapsingFloor = lvl.trap_collapse_sanctum
	var s1: ColSpikeTrap = lvl.trap_spike_corridor
	var s2: ColSpikeTrap = lvl.trap_spike_bastion
	var s3: ColSpikeTrap = lvl.trap_spike_sanctum

	assert_true(c1 != null and c2 != null and c3 != null, "All 3 collapsing stone floor slabs exist")
	assert_true(s1 != null and s2 != null and s3 != null, "All 3 concealed floor spike traps exist")

	# Visual deception check: identical floor tile texture & invisible un-sprung spikes
	var safe_floor_tex := (lvl.get_node("Terrain/Hall_Gatehouse_West/FloorTile") as TextureRect).texture
	assert_true(c1.visual_rect != null and c1.visual_rect.texture == safe_floor_tex,
		"Collapsing stone slab uses identical flagstone texture (zero tell)")
	assert_true(not s1.sprite.visible and not s1.is_active(), "Hidden spike trap starts completely invisible")

	var c1_init_pos := c1.position
	var s1_init_pos := s1.position

	# 1. Step onto collapsing threshold -> immediate collapse -> void death -> DeathOverlay -> Retry reset
	p.reset_for_spawn(Vector2(476, 412))
	await _settle_frames(3)
	for _w in range(5):
		await get_tree().physics_frame
	assert_true(c1.is_collapsed(), "Collapsing floor triggers immediately underfoot with zero countdown")
	for _f in range(70):
		await get_tree().physics_frame
		if not p.is_alive:
			break
	assert_true(not p.is_alive, "Collapsed stone slab plunges player into lethal chasm")
	for _d in range(30):
		await get_tree().physics_frame
		if hud.death_overlay.visible:
			break
	assert_true(hud.death_overlay.visible, "Death opens Castle DeathOverlay cleanly (no rewarded ad)")

	hud.death_retry_btn.pressed.emit()
	await _settle_frames(3)
	assert_true(p.is_alive and p.global_position.distance_to(lvl.spawn_point.global_position) < 2.0,
		"Retry restores Shadow to Entrance Gatehouse spawn")
	assert_true(not c1.is_collapsed() and c1.visible and c1.position == c1_init_pos,
		"Retry restores collapsed floor slab identically at exact coordinates")
	assert_eq(lvl.attempts_count, 2, "Retry increments Attempt counter deterministically")

	# 2. Step onto concealed spike trap -> sudden emergence -> instant death -> Retry resets spikes concealed
	p.reset_for_spawn(Vector2(s1.global_position.x, 414))
	await _settle_frames(3)
	assert_true(s1.is_active() and s1.sprite.visible, "Concealed spikes emerge suddenly when stepped on")
	assert_true(not p.is_alive, "Sudden floor spikes kill player immediately")
	for _d2 in range(30):
		await get_tree().physics_frame
		if hud.death_overlay.visible:
			break
	assert_true(hud.death_overlay.visible, "Spike death opens DeathOverlay cleanly")

	lvl.full_retry_level()
	await _settle_frames(3)
	assert_true(not s1.is_active() and not s1.sprite.visible, "Retry hides emerged floor spikes back underground")
	assert_eq(c1.position, c1_init_pos, "Collapsing trap position deterministic across retries")
	assert_eq(s1.position, s1_init_pos, "Spike trap position deterministic across retries")

	# 3. Walk into Sanctum Exit Door -> Stage 1 Cleared
	p.reset_for_spawn(Vector2(3190, 414))
	await _settle_frames(4)
	assert_true(lvl.level_completed and hud.victory_overlay.visible,
		"Reaching Sanctum Exit Door completes Stage 1 and opens VictoryOverlay")
	assert_eq(hud.victory_title.text, "STAGE 1 CLEARED!", "Victory displays STAGE 1 CLEARED!")
	assert_true(SaveManager.is_col_level_completed(1), "SaveManager records Castle Stage 1 cleared")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression isolated")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression isolated")
	assert_eq(SaveManager.nn_completed_levels, orig_nn_comp, "Ninja Nightmare progression isolated")

	hud.victory_next_stage_btn.pressed.emit()
	assert_true(hud.victory_modal.visible and "STAGE 2 SEALED" in hud.victory_modal_title.text,
		"Next Stage modal enforces Stage 1 only boundary")

	SaveManager.col_highest_unlocked_level = orig_col_high
	SaveManager.col_completed_levels.assign(orig_col_comp)
	SaveManager.col_stage_stars = orig_col_stars
	SaveManager.save_data()
	get_tree().paused = false
	lvl.queue_free()
	await _settle_frames(2)
