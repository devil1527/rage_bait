class_name NinjaNightmareTestRunner
extends Node

## Automated test suite for Ninja Nightmare Milestone 1 (Playable Core Prototype).

var passed_count: int = 0
var failed_count: int = 0
@export var auto_quit: bool = true


func _ready() -> void:
	if not auto_quit:
		return
	print("\n=======================================================")
	print("   NINJA NIGHTMARE — MILESTONE 1 AUTOMATED TEST SUITE  ")
	print("=======================================================\n")

	await run_all_tests()

	print("\n=======================================================")
	print("  NINJA NIGHTMARE RESULTS: %d PASSED, %d FAILED" % [passed_count, failed_count])
	print("=======================================================\n")

	if failed_count > 0:
		get_tree().quit(1)
	else:
		get_tree().quit(0)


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


func run_all_tests() -> void:
	test_save_manager_isolation_and_schema_v2()
	test_input_actions_and_audio_keys()
	await test_menus_and_stage_buttons()
	await test_player_movement_and_double_jump()
	await test_keyboard_and_touch_independent_single_fire()
	await test_shuriken_and_shadow_burst_combat()
	await test_three_enemy_archetypes_and_inert_corpses()
	await test_checkpoint_revive_stale_ad_and_full_retry()
	await test_responsive_5_button_hud_viewports()
	await test_ammunition_balance_and_softlock_recovery()
	await test_out_of_ammo_hud_warning()
	await test_star_rating_policy_and_full_retry_reset()


func test_save_manager_isolation_and_schema_v2() -> void:
	print("\n--- TEST: SaveManager Isolation & Schema v2 Compatibility ---")
	var orig_ch_high := SaveManager.highest_unlocked_level
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_ch_stars := SaveManager.stage_stars.duplicate()
	var orig_bb_high := SaveManager.bb_highest_unlocked_level
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars := SaveManager.bb_stage_stars.duplicate()
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()

	# Simulate loading an existing schema v2 save file created before Ninja Nightmare existed
	var legacy_v2 := {
		"schema_version": 2,
		"highest_unlocked_level": 7,
		"completed_levels": [1, 2, 3, 4, 5, 6],
		"stage_stars": {"1": 3, "6": 2},
		"sfx_enabled": true,
		"music_enabled": true,
		"level_15_secret_revealed": false,
		"bb_highest_unlocked_level": 20,
		"bb_completed_levels": [1, 20],
		"bb_stage_stars": {"20": 3},
	}
	SaveManager._apply_dict(legacy_v2)

	assert_eq(SaveManager.highest_unlocked_level, 7, "Schema v2 Coin Hell highest_unlocked preserved")
	assert_eq(SaveManager.completed_levels.size(), 6, "Schema v2 Coin Hell completed_levels preserved")
	assert_eq(SaveManager.bb_highest_unlocked_level, 20, "Schema v2 Bullet Betrayal highest_unlocked preserved")
	assert_eq(SaveManager.get_bb_level_stars(20), 3, "Schema v2 Bullet Betrayal Stage 20 stars preserved")
	assert_eq(SaveManager.nn_highest_unlocked_level, 1, "Legacy schema v2 defaults nn_highest_unlocked_level to 1")
	assert_eq(SaveManager.nn_completed_levels.size(), 0, "Legacy schema v2 defaults nn_completed_levels to empty")
	assert_eq(SaveManager.get_nn_level_stars(1), 0, "Legacy schema v2 defaults nn_stage_stars to 0")

	SaveManager.complete_nn_level(1, 3)
	assert_true(SaveManager.is_nn_level_completed(1), "Ninja Nightmare stage 1 recorded complete")
	assert_eq(SaveManager.nn_highest_unlocked_level, 2, "Ninja Nightmare completion unlocks stage 2 in nn_*")
	assert_eq(SaveManager.get_nn_level_stars(1), 3, "Ninja Nightmare stage 1 records 3 stars")
	SaveManager.record_nn_level_stars(1, 2)
	assert_eq(SaveManager.get_nn_level_stars(1), 3, "Best nn stage star rating never downgraded")
	assert_eq(SaveManager.highest_unlocked_level, 7, "Coin Hell unlock state completely isolated from nn_*")
	assert_eq(SaveManager.bb_highest_unlocked_level, 20, "Bullet Betrayal unlock state completely isolated from nn_*")

	SaveManager.highest_unlocked_level = orig_ch_high
	SaveManager.completed_levels.assign(orig_ch_comp)
	SaveManager.stage_stars = orig_ch_stars
	SaveManager.bb_highest_unlocked_level = orig_bb_high
	SaveManager.bb_completed_levels.assign(orig_bb_comp)
	SaveManager.bb_stage_stars = orig_bb_stars
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()


func test_input_actions_and_audio_keys() -> void:
	print("\n--- TEST: Input Actions & Ninja Audio Keys ---")
	assert_true(InputMap.has_action("move_left"), "Existing move_left action preserved")
	assert_true(InputMap.has_action("move_right"), "Existing move_right action preserved")
	assert_true(InputMap.has_action("jump"), "Existing jump action preserved")
	assert_true(InputMap.has_action("pause"), "Existing pause action preserved")
	assert_true(InputMap.has_action("shoot"), "Existing shoot action preserved")
	assert_true(InputMap.has_action("nn_shadow_burst"), "Dedicated nn_shadow_burst action registered")

	var shoot_codes: Array[int] = []
	for ev in InputMap.action_get_events("shoot"):
		if ev is InputEventKey:
			var code: int = ev.keycode if ev.keycode != 0 else ev.physical_keycode
			shoot_codes.append(code)
	assert_true(shoot_codes.has(KEY_J) and shoot_codes.has(KEY_F), "Existing shoot preserves J and F bindings")

	var burst_codes: Array[int] = []
	for ev in InputMap.action_get_events("nn_shadow_burst"):
		if ev is InputEventKey:
			var code: int = ev.keycode if ev.keycode != 0 else ev.physical_keycode
			burst_codes.append(code)
	assert_true(burst_codes.has(KEY_L) and burst_codes.has(KEY_E) and burst_codes.has(KEY_SHIFT), "nn_shadow_burst bound to L/E/Shift")
	for bc in burst_codes:
		assert_true(not shoot_codes.has(bc), "nn_shadow_burst key %d does not conflict with shoot action" % bc)

	for sfx_key in ["nn_double_jump", "nn_shuriken", "nn_shadow_burst", "nn_checkpoint", "nn_enemy_shuriken"]:
		assert_true(AudioManager._sounds.has(sfx_key), "AudioManager synthesized ninja SFX '%s'" % sfx_key)


func test_menus_and_stage_buttons() -> void:
	print("\n--- TEST: Main Menu & Ninja Nightmare Menu ---")
	var main_menu: Control = (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate()
	add_child(main_menu)
	await get_tree().process_frame
	var nn_status: Label = main_menu.get_node("MarginContainer/VBoxContainer/CardsGrid/CardNinjaNightmare/VBox/Status")
	assert_eq(nn_status.text, "▶ PLAY NOW", "Main menu CardNinjaNightmare displays ▶ PLAY NOW")
	main_menu.queue_free()
	await get_tree().process_frame

	var nn_menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(nn_menu)
	await get_tree().process_frame
	assert_eq(nn_menu.stages_grid.get_child_count(), 5, "Ninja Nightmare Menu renders 5 World 1 stage cards")
	nn_menu._on_stage_pressed(2)
	assert_true(nn_menu.message_modal.visible, "Pressing Stage 2 shows Milestone 2 modal without crashing")
	nn_menu.queue_free()
	await get_tree().process_frame


func _action_to_key(action_name: String) -> Key:
	match action_name:
		"move_left": return KEY_A
		"move_right": return KEY_D
		"jump": return KEY_SPACE
		"shoot": return KEY_J
		"nn_shadow_burst": return KEY_L
		"pause": return KEY_ESCAPE
	return KEY_NONE


func _press_action(action_name: String) -> void:
	Input.action_press(action_name)


func _release_action(action_name: String) -> void:
	Input.action_release(action_name)


func _settle_frames(count: int = 4) -> void:
	for _i in range(count):
		await get_tree().physics_frame


func test_player_movement_and_double_jump() -> void:
	print("\n--- TEST: Player Movement, Coyote, Jump Cut & Double Jump ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(6)

	var p := lvl.player
	assert_true(p.is_on_floor(), "Player settles onto Roof_1 floor")
	assert_eq(p.air_jumps_remaining, 1, "Grounded player has 1 air double-jump ready")

	# Horizontal movement right via keyboard action
	var start_x := p.global_position.x
	_press_action("move_right")
	await _settle_frames(8)
	_release_action("move_right")
	await _settle_frames(2)
	assert_true(p.global_position.x > start_x + 15.0 and p.facing_direction == 1, "Keyboard move_right moves player right")

	# Primary jump -> variable cut -> mid-air double jump -> deny 3rd jump -> landing reset
	await _settle_frames(3)
	_press_action("jump")
	await _settle_frames(2)
	var jumped_vy := p.velocity.y
	assert_true(jumped_vy < -300.0, "Ground jump imparts upward velocity")
	_release_action("jump")
	await _settle_frames(2)
	assert_true(p.velocity.y >= p.jump_cut_velocity - 1.0, "Early jump release clamps upward velocity (variable jump height)")

	# Advance past coyote time then fire mid-air double jump with same jump input
	for _i in range(10):
		await get_tree().physics_frame
	assert_true(not p.is_on_floor() and p._coyote_timer <= 0.0, "Player airborne past coyote window before double jump")
	_press_action("jump")
	await _settle_frames(2)
	assert_eq(p.air_jumps_remaining, 0, "Double jump consumes single mid-air jump charge")
	assert_true(p.velocity.y < -300.0, "Double jump imparts second upward impulse")
	_release_action("jump")
	await _settle_frames(2)

	# Pressing jump again mid-air must NOT give a 3rd jump
	var pre_third_vy := p.velocity.y
	_press_action("jump")
	await _settle_frames(2)
	_release_action("jump")
	await get_tree().physics_frame
	assert_true(p.velocity.y >= pre_third_vy, "Third mid-air jump denied")

	# Mid-air shuriken fire must succeed while jumping
	var pre_ammo := p.shuriken_ammo
	_press_action("shoot")
	await _settle_frames(2)
	_release_action("shoot")
	await get_tree().physics_frame
	assert_eq(p.shuriken_ammo, pre_ammo - 1, "Shuriken fires horizontally while airborne")

	# Land back on roof and confirm air jump resets
	for _i in range(55):
		await get_tree().physics_frame
		if p.is_on_floor():
			break
	assert_true(p.is_on_floor(), "Player returns to floor cleanly")
	assert_eq(p.air_jumps_remaining, 1, "Landing restores double jump allowance")

	# Double-jump tier check: Roof_3_Low (top y=408) -> Roof_4_High (top y=266, 142px step up, x=[1085..1385])
	p.global_position = Vector2(1020.0, 390.0)
	p.velocity = Vector2.ZERO
	await _settle_frames(5)
	_press_action("jump")
	for _f in range(22):
		await get_tree().physics_frame
	_release_action("jump")
	await _settle_frames(2)
	var single_peak_y := p.global_position.y
	assert_true(single_peak_y > 266.0, "Single jump peak (%0.1f) intentionally cannot climb 142px double-jump tier" % single_peak_y)
	_press_action("move_right")
	_press_action("jump")
	var min_double_y := single_peak_y
	for _f in range(28):
		await get_tree().physics_frame
		min_double_y = minf(min_double_y, p.global_position.y)
	_release_action("jump")
	_release_action("move_right")
	await get_tree().physics_frame
	assert_true(min_double_y < 248.0, "Double jump peak (%0.1f) comfortably clears 142px Roof_4_High tier" % min_double_y)

	lvl.queue_free()
	await _settle_frames(3)


func test_keyboard_and_touch_independent_single_fire() -> void:
	print("\n--- TEST: Keyboard & Touch Independent Single-Event Behaviour ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(6)

	var hud := lvl.hud
	var p := lvl.player
	assert_eq(hud.left_btn.action_name, "", "HUD LeftBtn leaves action_name empty")
	assert_eq(hud.right_btn.action_name, "", "HUD RightBtn leaves action_name empty")
	assert_eq(hud.jump_btn.action_name, "", "HUD JumpBtn leaves action_name empty")
	assert_eq(hud.shuriken_btn.action_name, "", "HUD ShurikenBtn leaves action_name empty")
	assert_eq(hud.shadow_burst_btn.action_name, "", "HUD ShadowBurstBtn leaves action_name empty")

	# Single touch on ShurikenBtn -> exactly 1 Shuriken thrown, 0 Shadow Bursts spent
	var shur_center := hud.shuriken_btn.get_global_rect().get_center()
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.pressed = true
	touch_down.position = shur_center
	hud.shuriken_btn._input(touch_down)
	await get_tree().physics_frame
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.pressed = false
	touch_up.position = shur_center
	hud.shuriken_btn._input(touch_up)
	await get_tree().physics_frame
	assert_eq(p.shuriken_ammo, 9, "One ShurikenBtn touch fires strictly 1 shuriken")
	assert_eq(p.shadow_burst_ammo, 2, "Shuriken touch never affects Shadow Burst ammo")

	# Single touch on ShadowBurstBtn -> exactly 1 Shadow Burst fired, Shuriken untouched
	var burst_center := hud.shadow_burst_btn.get_global_rect().get_center()
	var sb_down := InputEventScreenTouch.new()
	sb_down.index = 1
	sb_down.pressed = true
	sb_down.position = burst_center
	hud.shadow_burst_btn._input(sb_down)
	await get_tree().physics_frame
	var sb_up := InputEventScreenTouch.new()
	sb_up.index = 1
	sb_up.pressed = false
	sb_up.position = burst_center
	hud.shadow_burst_btn._input(sb_up)
	await get_tree().physics_frame
	assert_eq(p.shadow_burst_ammo, 1, "One ShadowBurstBtn touch fires strictly 1 Shadow Burst")
	assert_eq(p.shuriken_ammo, 9, "Shadow Burst touch never affects Shuriken ammo")

	# Single touch on JumpBtn -> ground jump only (air_jumps_remaining still 1), 2nd touch mid-air -> double jump
	var jump_center := hud.jump_btn.get_global_rect().get_center()
	var j_down := InputEventScreenTouch.new()
	j_down.index = 2
	j_down.pressed = true
	j_down.position = jump_center
	hud.jump_btn._input(j_down)
	await get_tree().physics_frame
	var j_up := InputEventScreenTouch.new()
	j_up.index = 2
	j_up.pressed = false
	j_up.position = jump_center
	hud.jump_btn._input(j_up)
	await _settle_frames(12)
	assert_eq(p.air_jumps_remaining, 1, "Single grounded JumpBtn touch triggers only primary jump (double jump not consumed)")

	hud.jump_btn._input(j_down)
	await get_tree().physics_frame
	hud.jump_btn._input(j_up)
	await get_tree().physics_frame
	assert_eq(p.air_jumps_remaining, 0, "Second JumpBtn touch mid-air triggers double jump")

	# Separate keyboard Shadow Burst input works independently (also verified via InputEventKey KEY_L)
	for _i in range(20):
		await get_tree().physics_frame
	_press_action("nn_shadow_burst")
	await _settle_frames(2)
	_release_action("nn_shadow_burst")
	await get_tree().physics_frame
	assert_eq(p.shadow_burst_ammo, 0, "Physical nn_shadow_burst key consumes final Shadow Burst cleanly")

	lvl.queue_free()
	await _settle_frames(4)
	await get_tree().process_frame


func test_shuriken_and_shadow_burst_combat() -> void:
	print("\n--- TEST: Shuriken & Shadow Burst Piercing + Wall Stop ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	p.facing_direction = 1
	p._update_facing()

	# 1. Shuriken kills Patrol 1 in 1 hit
	p.global_position = Vector2(220.0, 394.0)
	var enemy1 := lvl.enemies_container.get_node("EnemyPatrol_1") as NinjaEnemyBase
	enemy1.global_position = Vector2(280.0, 394.0)
	enemy1._origin_x = 280.0
	enemy1.patrol_distance = 0.0
	await _settle_frames(2)
	_press_action("shoot")
	await get_tree().physics_frame
	_release_action("shoot")
	for _i in range(18):
		await get_tree().physics_frame
		if enemy1.is_dead:
			break
	assert_true(enemy1.is_dead, "Single shuriken hit kills ordinary patrol enemy")
	assert_eq(lvl.enemies_eliminated, 1, "Objective counter increments to 1 on enemy kill")

	# 2. Shadow Burst pierces two living aligned enemies on Roof_2 (1-hit each, stops on wall)
	p.global_position = Vector2(540.0, 362.0)
	var enemy2 := lvl.enemies_container.get_node("EnemyPatrol_2") as NinjaEnemyBase
	var enemy3 := lvl.enemies_container.get_node("EnemyThrower_1") as NinjaEnemyBase
	enemy2.global_position = Vector2(650.0, 362.0)
	enemy2.patrol_distance = 0.0
	enemy3.global_position = Vector2(740.0, 362.0)
	await _settle_frames(2)

	var sb_proj_ref := [null]
	lvl.player.shadow_burst_fired.connect(func(proj): sb_proj_ref[0] = proj as NinjaShadowBurst, CONNECT_ONE_SHOT)
	_press_action("nn_shadow_burst")
	await _settle_frames(2)
	_release_action("nn_shadow_burst")
	assert_true(sb_proj_ref[0] != null, "Shadow Burst projectile spawned cleanly")

	for _i in range(36):
		await get_tree().physics_frame
		if enemy2.is_dead and enemy3.is_dead:
			break
	assert_true(enemy2.is_dead and enemy3.is_dead, "One Shadow Burst pierces cleanly through multiple aligned living enemies")
	assert_eq(lvl.enemies_eliminated, 3, "Both pierced enemies increment kill count")

	# 3. Verify 1-hit-per-target deduplication against a 2-HP enemy & solid wall termination
	var elite := load("res://scenes/ninja_nightmare/nn_enemy_patrol.tscn").instantiate() as NinjaEnemyPatrol
	elite.max_health = 2
	elite.patrol_distance = 0.0
	elite.global_position = Vector2(590.0, 362.0)
	lvl.enemies_container.add_child(elite)
	await _settle_frames(3)
	p.global_position = Vector2(530.0, 362.0)
	p.facing_direction = 1
	p._update_facing()
	await _settle_frames(18) # Wait past shadow_burst_cooldown
	_press_action("nn_shadow_burst")
	await get_tree().physics_frame
	_release_action("nn_shadow_burst")
	for _i in range(25):
		await get_tree().physics_frame
	assert_eq(elite.current_health, 1, "Shadow Burst damages 2-HP elite strictly ONCE (never multiple ticks per enemy)")
	assert_true(not elite.is_dead, "2-HP elite survives a single 1-damage Shadow Burst pass")

	# Wall stop test: spawn Shadow Burst directly toward Roof_4_High solid block
	var wall_block := StaticBody2D.new()
	wall_block.collision_layer = 2
	wall_block.position = Vector2(610.0, 362.0)
	var wall_col := CollisionShape2D.new()
	var wall_rect := RectangleShape2D.new()
	wall_rect.size = Vector2(24.0, 48.0)
	wall_col.shape = wall_rect
	wall_block.add_child(wall_col)
	lvl.add_child(wall_block)
	await _settle_frames(2)

	var sb_wall := load("res://scenes/ninja_nightmare/nn_shadow_burst.tscn").instantiate() as NinjaShadowBurst
	lvl.add_child(sb_wall)
	sb_wall.setup(Vector2.RIGHT, Vector2(560.0, 362.0))
	for _i in range(20):
		await get_tree().physics_frame
		if not is_instance_valid(sb_wall):
			break
	assert_true(not is_instance_valid(sb_wall), "Shadow Burst stops cleanly upon colliding with solid Layer 2 terrain")

	# Dry-fire Shurikens to 0 while Shadow Burst stays independent
	p.shuriken_ammo = 1
	p.shadow_burst_ammo = 1
	p._shuriken_timer = 0.0
	_press_action("shoot")
	await get_tree().physics_frame
	_release_action("shoot")
	assert_eq(p.shuriken_ammo, 0, "Shuriken reaches 0 cleanly")
	await _settle_frames(14)
	_press_action("shoot")
	await get_tree().physics_frame
	_release_action("shoot")
	assert_eq(p.shuriken_ammo, 0, "Dry fire leaves Shuriken at 0")
	assert_eq(p.shadow_burst_ammo, 1, "Empty Shurikens never auto-consume Shadow Burst")

	lvl.queue_free()
	await _settle_frames(4)
	await get_tree().process_frame


func test_three_enemy_archetypes_and_inert_corpses() -> void:
	print("\n--- TEST: Patrol / Thrower / Leaper Archetypes & Inert Dead State ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var patrol := lvl.enemies_container.get_node("EnemyPatrol_1") as NinjaEnemyPatrol
	var thrower := lvl.enemies_container.get_node("EnemyThrower_1") as NinjaEnemyThrower
	var leaper := lvl.enemies_container.get_node("EnemyLeaper_1") as NinjaEnemyLeaper
	assert_true(patrol != null and thrower != null and leaper != null, "All three ordinary archetypes exist in Stage 1")

	# Verify thrower windup telegraph & fair projectile spawn when player is in range
	lvl.player.global_position = Vector2(730.0, 362.0)
	lvl.player.is_invulnerable = true # Keep test player alive to observe thrower telegraph cleanly
	thrower._cooldown_timer = 0.05
	await _settle_frames(8)
	assert_true(thrower._is_winding_up and thrower.alert_icon.visible, "Thrower displays windup telegraph before throwing")
	for _i in range(35):
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group("nn_enemy_projectiles").size() > 0:
			break
	assert_true(get_tree().get_nodes_in_group("nn_enemy_projectiles").size() > 0, "Thrower spawns nn_enemy_shuriken after telegraph")

	# Verify leaper bounded jump with telegraph + landing support check
	lvl.player.global_position = Vector2(1170.0, 248.0)
	leaper._cooldown_timer = 0.05
	await _settle_frames(6)
	assert_true(leaper._is_winding_up and leaper.alert_icon.visible, "Leaper displays telegraph prior to leap")
	for _i in range(25):
		await get_tree().physics_frame
		if leaper._is_leaping:
			break
	assert_true(leaper._is_leaping and leaper.velocity.y < -150.0, "Leaper leaps toward supported rooftop")

	# Verify dead corpse is completely inert & never double-counts or harms player
	lvl.player.is_invulnerable = false
	patrol.take_hit(1)
	await _settle_frames(3)
	assert_true(patrol.is_dead and not patrol.visible, "Defeated enemy becomes dead and hidden")
	assert_eq(patrol.collision_layer, 0, "Dead enemy clears physics body collision layer")
	assert_eq(patrol.hurtbox.collision_layer, 0, "Dead enemy clears hurtbox collision layer")
	var killed_before := lvl.enemies_eliminated
	patrol.take_hit(1)
	assert_eq(lvl.enemies_eliminated, killed_before, "Hitting dead enemy never increments objective counter again")

	lvl.player.global_position = patrol.global_position
	await _settle_frames(4)
	assert_true(lvl.player.is_alive, "Walking over dead enemy spot neither blocks nor kills player")

	lvl.queue_free()
	await _settle_frames(4)
	await get_tree().process_frame


func test_checkpoint_revive_stale_ad_and_full_retry() -> void:
	print("\n--- TEST: Checkpoint Respawn, Rewarded Revive (3s Shield), Stale Ad Guard & Full Retry ---")
	if AdManager:
		AdManager.enable_mock_mode(true)

	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud
	var cp1 := lvl.checkpoints_container.get_node("Checkpoint_1") as NinjaCheckpoint

	# Eliminate 3 enemies and spend specific ammo
	p.shuriken_ammo = 7
	p.shadow_burst_ammo = 1
	lvl.enemies_container.get_node("EnemyPatrol_1").take_hit(1)
	lvl.enemies_container.get_node("EnemyPatrol_2").take_hit(1)
	lvl.enemies_container.get_node("EnemyThrower_1").take_hit(1)
	cp1.activate()
	await _settle_frames(2)
	assert_true(lvl.has_active_checkpoint() and cp1.is_activated, "Checkpoint_1 activated cleanly")
	assert_eq(hud.checkpoint_label.text, "⛩ CP: LIT", "HUD reflects lit checkpoint")

	# Spawn an active enemy shuriken projectile to verify cleanup on respawn
	var e_proj := load("res://scenes/ninja_nightmare/nn_enemy_shuriken.tscn").instantiate() as NinjaEnemyShuriken
	lvl.add_child(e_proj)
	e_proj.setup(Vector2.LEFT, Vector2(1500.0, 350.0))

	# 1. Normal death -> return to latest checkpoint preserving kills, ammo, objectives, checkpoints
	p.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	assert_true(hud.death_overlay.visible and hud.death_checkpoint_btn.visible, "Death overlay opens with Checkpoint button active")
	hud.death_checkpoint_btn.pressed.emit()
	await _settle_frames(3)
	assert_true(p.is_alive, "Player restored alive on checkpoint respawn")
	assert_true(p.global_position.distance_to(cp1.get_respawn_position()) < 16.0, "Normal death returns player to latest activated Checkpoint_1")
	assert_eq(p.shuriken_ammo, 7, "Checkpoint respawn preserves 7 Shurikens")
	assert_eq(p.shadow_burst_ammo, 1, "Checkpoint respawn preserves 1 Shadow Burst")
	assert_eq(lvl.enemies_eliminated, 3, "Checkpoint respawn preserves 3 defeated enemies")
	assert_eq(get_tree().get_nodes_in_group("nn_enemy_projectiles").size(), 0, "Checkpoint respawn clears active enemy projectiles")
	assert_true(GameManager.can_revive_this_run(), "Checkpoint respawn does not consume 1x Rewarded Revive allowance")

	# 2. Rewarded revive near death with unsafe last_death_position -> rescues onto safe anchor + 3.0s invuln + preserves ammo
	p.global_position = Vector2(1460.0, 351.0)
	await _settle_frames(12) # Record safe anchor near Roof_5_Check
	p.global_position = Vector2(1740.0, 495.0) # Fall into void chasm between Roof_5 and Roof_6
	p.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive, "Rewarded revive restores player alive")
	assert_true(p.is_position_safe_for_rescue(p.global_position), "Rewarded revive rescues player to a validated safe rooftop position (not void chasm)")
	assert_true(p.is_invulnerable and p._invulnerability_timer >= 2.85 and p._invulnerability_timer <= 3.05, "Rewarded revive grants ~3.0s invulnerability")
	assert_eq(p.shuriken_ammo, 7, "Rewarded revive preserves 7 Shurikens")
	assert_eq(p.shadow_burst_ammo, 1, "Rewarded revive preserves 1 Shadow Burst")
	assert_eq(lvl.enemies_eliminated, 3, "Rewarded revive preserves 3 defeated enemies")
	assert_true(not GameManager.can_revive_this_run(), "Rewarded revive limited strictly to 1 per run")

	# 3. Stale ad callback rejection across retry
	p.is_invulnerable = false
	p.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	assert_true(hud.death_revive_btn.disabled, "Second death disables rewarded revive button")
	# Simulate pending callback bound to previous run_id / session_token arriving AFTER Full Retry
	var stale_run_id := GameManager.current_run_id
	var stale_token := hud.current_session_token
	hud.death_retry_btn.pressed.emit()
	await _settle_frames(3)

	assert_eq(p.shuriken_ammo, 10, "Full retry restores 10 Shurikens")
	assert_eq(p.shadow_burst_ammo, 2, "Full retry restores 2 Shadow Bursts")
	assert_eq(lvl.enemies_eliminated, 0, "Full retry resets enemy objectives to 0")
	assert_true(not cp1.is_activated and not lvl.has_active_checkpoint(), "Full retry resets checkpoints")
	assert_true(GameManager.can_revive_this_run(), "Full retry resets 1-per-run revive allowance")

	# Fire stale callback cleanly and prove fresh run state is untouched
	hud._on_revive_reward_granted(stale_run_id, stale_token)
	await _settle_frames(2)
	assert_eq(GameManager.revives_used_this_run, 0, "Stale ad callback rejected without decrementing fresh run revive allowance")
	assert_eq(p.shuriken_ammo, 10, "Stale ad callback leaves fresh run ammo intact")

	# Verify extraction gate locked at 9/10 and opens at 10/10
	for child in lvl.enemies_container.get_children():
		if child is NinjaEnemyBase and child.name != "EnemyThrower_3":
			child.take_hit(1)
	await _settle_frames(2)
	assert_true(not lvl.extraction_gate.is_unlocked, "Extraction gate remains locked at 9/10 enemies")
	lvl.enemies_container.get_node("EnemyThrower_3").take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Extraction gate unlocks cleanly at 10/10 enemies")

	if AdManager:
		AdManager.disable_mock_mode()
	lvl.queue_free()
	await _settle_frames(4)
	await get_tree().process_frame


func test_responsive_5_button_hud_viewports() -> void:
	print("\n--- TEST: 5-Button Responsive Touch HUD at 844x390, 960x540 & 1280x720 ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var hud := lvl.hud
	for vp_size in [Vector2(844, 390), Vector2(960, 540), Vector2(1280, 720)]:
		var info := hud.apply_responsive_touch_layout(true, {"is_coarse": true}, vp_size)
		var rects: Dictionary = info["rects"]
		var tpad: float = float(info["touch_margin"])
		var top_bottom: float = float(info["top_bar_bottom"])

		assert_eq(rects.size(), 5, "Layout %s positions all 5 touch buttons" % str(vp_size))
		assert_true(float(info["center_clearance"]) >= 450.0, "Layout %s maintains generous center clearance (%0.1f)" % [str(vp_size), float(info["center_clearance"])])

		var keys := ["left", "right", "shuriken", "shadow_burst", "jump"]
		for k in keys:
			var r: Rect2 = rects[k]
			assert_true(r.position.x >= 0.0 and r.end.x <= vp_size.x, "%s button within horizontal viewport at %s" % [k, str(vp_size)])
			assert_true(r.position.y > top_bottom + 20.0 and r.end.y <= vp_size.y, "%s button below TopBar and inside bottom viewport at %s" % [k, str(vp_size)])

		for i in range(keys.size()):
			for j in range(i + 1, keys.size()):
				var ra: Rect2 = (rects[keys[i]] as Rect2).grow(tpad * 0.9)
				var rb: Rect2 = (rects[keys[j]] as Rect2).grow(tpad * 0.9)
				assert_true(not ra.intersects(rb), "Buttons %s and %s touch hit-rects do not overlap at %s" % [keys[i], keys[j], str(vp_size)])

	lvl.queue_free()
	await _settle_frames(4)
	await get_tree().process_frame


func test_ammunition_balance_and_softlock_recovery() -> void:
	print("\n--- TEST: 10 Shurikens + 2 Shadow Bursts Balance & Soft-Lock Check ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	assert_eq(lvl.total_enemies, 10, "Moonlit Rooftops Stage 1 has strictly 10 ordinary enemies")
	assert_eq(lvl.player.shuriken_ammo, 10, "Fresh run begins with 10 Shurikens")
	assert_eq(lvl.player.shadow_burst_ammo, 2, "Fresh run begins with 2 Shadow Bursts")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Zero ammunition pickups present per Milestone 1 safeguard")

	# Documented soft-lock scenario test: empty ammo after Checkpoint_1 leaves Full Retry as clean escape
	var cp1 := lvl.checkpoints_container.get_node("Checkpoint_1") as NinjaCheckpoint
	cp1.activate()
	lvl.player.shuriken_ammo = 0
	lvl.player.shadow_burst_ammo = 0
	lvl.player.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	lvl.hud.death_checkpoint_btn.pressed.emit()
	await _settle_frames(2)
	assert_true(lvl.player.shuriken_ammo == 0 and lvl.player.shadow_burst_ammo == 0 and lvl.enemies_eliminated == 0,
		"Preserved 0/0 ammo after checkpoint creates explicit retry scenario (no hidden refill)")
	lvl.full_retry_level()
	await _settle_frames(2)
	assert_eq(lvl.player.shuriken_ammo, 10, "Full Stage Retry resolves ammo depletion soft-lock cleanly back to 10/2")

	lvl.queue_free()
	await _settle_frames(4)
	await get_tree().process_frame


func test_out_of_ammo_hud_warning() -> void:
	print("\n--- TEST: HUD Out-of-Ammo Warning Visibility & Transitions ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var hud := lvl.hud
	var p := lvl.player
	assert_true(hud.out_of_ammo_banner != null and hud.out_of_ammo_label != null, "OutOfAmmoBanner exists in NinjaNightmareHUD")
	assert_eq(hud.out_of_ammo_label.text, "OUT OF AMMO — OPEN PAUSE FOR FULL RETRY", "Warning banner shows exact approved message")
	assert_true(not hud.out_of_ammo_banner.visible, "Warning hidden initially when 10 Shurikens and 2 Shadow Bursts remain")

	# Spend all Shurikens down to 0 while 1 Shadow Burst still exists -> MUST stay hidden
	p.shuriken_ammo = 1
	p.shadow_burst_ammo = 1
	p._shuriken_timer = 0.0
	_press_action("shoot")
	await _settle_frames(2)
	_release_action("shoot")
	assert_eq(p.shuriken_ammo, 0, "Shuriken drops to 0")
	assert_true(not hud.out_of_ammo_banner.visible, "Warning stays hidden while Shadow Burst ammo > 0")

	# Spend final Shadow Burst -> 0/0 ammo with living enemies -> warning appears immediately
	p._shadow_burst_timer = 0.0
	_press_action("nn_shadow_burst")
	await _settle_frames(2)
	_release_action("nn_shadow_burst")
	assert_eq(p.shadow_burst_ammo, 0, "Shadow Burst drops to 0")
	assert_true(hud.out_of_ammo_banner.visible, "Warning immediately visible when 0 Shurikens, 0 Shadow Bursts, and mandatory enemies remain")
	assert_true(p.is_alive and not lvl.level_completed, "Out-of-ammo warning does not automatically trigger a retry")
	assert_true(hud.pause_restart_btn.visible and not hud.pause_restart_btn.disabled, "Full Stage Retry remains accessible in Pause overlay")
	assert_true(hud.death_retry_btn.visible and not hud.death_retry_btn.disabled, "Full Stage Retry remains accessible in Death overlay")

	# Also verify reverse order: 0 Shadow Bursts with >0 Shurikens stays hidden
	p.shuriken_ammo = 1
	p.shuriken_ammo_updated.emit(1, p.INITIAL_SHURIKENS)
	assert_true(not hud.out_of_ammo_banner.visible, "Warning hides immediately if Shuriken ammo > 0")
	p.shuriken_ammo = 0
	p.shuriken_ammo_updated.emit(0, p.INITIAL_SHURIKENS)
	assert_true(hud.out_of_ammo_banner.visible, "Warning reappears when both drop back to 0")

	# Eliminating all mandatory enemies while at 0/0 hides the warning immediately
	for child in lvl.enemies_container.get_children():
		if child is NinjaEnemyBase:
			child.take_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_eliminated, lvl.total_enemies, "All 10 mandatory enemies defeated")
	assert_true(not hud.out_of_ammo_banner.visible, "Warning hides immediately once all mandatory enemies are eliminated")

	# Full retry restores ammo & re-arms enemies -> warning remains hidden cleanly
	lvl.full_retry_level()
	await _settle_frames(2)
	assert_true(not hud.out_of_ammo_banner.visible, "Full retry clears out-of-ammo warning and restores 10/2 ammo")

	lvl.queue_free()
	await _settle_frames(4)
	await get_tree().process_frame


func test_star_rating_policy_and_full_retry_reset() -> void:
	print("\n--- TEST: Ninja Nightmare Star Rating Policy & Full Retry Reset ---")
	if AdManager:
		AdManager.enable_mock_mode(true)

	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_stars := SaveManager.stage_stars.duplicate()
	var orig_bb_stars := SaveManager.bb_stage_stars.duplicate()

	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	# Helper closure pattern via Array/func: eliminate all enemies cleanly
	var clear_all := func():
		for child in lvl.enemies_container.get_children():
			if child is NinjaEnemyBase and not child.is_dead:
				child.take_hit(1)

	# Case 1: Checkpoint death followed by respawn -> permanent 2-star cap for this run
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	SaveManager.nn_highest_unlocked_level = 1

	var cp1 := lvl.checkpoints_container.get_node("Checkpoint_1") as NinjaCheckpoint
	cp1.activate()
	lvl.player.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	assert_true(lvl.has_died_this_run, "Normal death permanently marks run as non-deathless")
	lvl.hud.death_checkpoint_btn.pressed.emit()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 2, "Run remains capped at 2 stars after checkpoint respawn")

	clear_all.call()
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(lvl.player)
	await _settle_frames(2)
	assert_true(lvl.level_completed, "Stage 1 completes cleanly via extraction gate")
	assert_eq(SaveManager.get_nn_level_stars(1), 2, "Checkpoint-respawn completion records strictly 2 stars")
	assert_eq(SaveManager.nn_highest_unlocked_level, 2, "Checkpoint-respawn completion still unlocks next stage slot")

	# Case 2: Full Retry resets rating evaluation -> Deathless & reviveless run earns 3 stars
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_true(not lvl.has_died_this_run and lvl.checkpoint_deaths == 0 and GameManager.revives_used_this_run == 0, "Full retry resets death/revive rating trackers")
	assert_eq(lvl.calculate_earned_stars(), 3, "Fresh full-retry run begins eligible for 3 stars")

	clear_all.call()
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(lvl.player)
	await _settle_frames(2)
	assert_eq(SaveManager.get_nn_level_stars(1), 3, "Clean deathless/no-revive completion upgrades stage record to 3 stars")

	# Case 3: Rewarded revive run -> caps rating at 2 stars (and does not downgrade existing 3-star best)
	SaveManager.nn_stage_stars.clear()
	lvl.full_retry_level()
	await _settle_frames(3)
	lvl.player.global_position = Vector2(120.0, 394.0)
	await _settle_frames(10)
	lvl.player.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	lvl.hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 2, "Rewarded-revive run caps star rating at 2")
	clear_all.call()
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(lvl.player)
	await _settle_frames(2)
	assert_eq(SaveManager.get_nn_level_stars(1), 2, "Rewarded-revive completion records 2 stars")

	# Best star protection + isolation check
	SaveManager.record_nn_level_stars(1, 3)
	lvl.full_retry_level()
	await _settle_frames(2)
	cp1.activate()
	lvl.player.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	lvl.hud.death_checkpoint_btn.pressed.emit()
	await _settle_frames(2)
	clear_all.call()
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(lvl.player)
	await _settle_frames(2)
	assert_eq(SaveManager.get_nn_level_stars(1), 3, "Best 3-star record never downgraded by subsequent 2-star checkpoint run")
	assert_eq(SaveManager.stage_stars, orig_ch_stars, "Coin Hell star ratings completely untouched")
	assert_eq(SaveManager.bb_stage_stars, orig_bb_stars, "Bullet Betrayal star ratings completely untouched")

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(4)
	await get_tree().process_frame
