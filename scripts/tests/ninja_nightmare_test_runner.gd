class_name NinjaNightmareTestRunner
extends Node

## Automated test suite for Ninja Nightmare — Stage 1 Revision.

var passed_count: int = 0
var failed_count: int = 0
@export var auto_quit: bool = true


func _ready() -> void:
	if not auto_quit:
		return
	print("\n=======================================================")
	print("   NINJA NIGHTMARE — STAGE 1 REVISION TEST SUITE       ")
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
	await test_bullet_betrayal_matched_menus()
	await test_stage1_rooftop_city_architecture()
	await test_player_movement_animations_and_reserved_burst()
	await test_touch_controls_4_button_independent_fire()
	await test_responsive_4_button_hud_viewports()
	await test_shuriken_only_enemies_and_smart_rooftop_ai()
	await test_reserved_shadow_burst_scene_still_functional()
	await test_checkpoint_revive_stale_ad_and_full_retry()
	await test_ammunition_balance_and_out_of_ammo_banner()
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
	assert_eq(SaveManager.nn_highest_unlocked_level, 2, "Ninja Nightmare completion unlocks stage 2 slot in nn_*")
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
	assert_true(InputMap.has_action("nn_shadow_burst"), "Reserved nn_shadow_burst action preserved on InputMap")

	for sfx_key in ["nn_double_jump", "nn_shuriken", "nn_shadow_burst", "nn_checkpoint", "nn_enemy_shuriken"]:
		assert_true(AudioManager._sounds.has(sfx_key), "AudioManager synthesized ninja SFX '%s'" % sfx_key)


func test_bullet_betrayal_matched_menus() -> void:
	print("\n--- TEST: Main Menu & Bullet-Betrayal-Matched Ninja Nightmare Stage Select ---")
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

	assert_eq(nn_menu.world_card_buttons.size(), 5, "Menu includes All Worlds + 4 World navigation tabs")
	assert_eq(nn_menu.worlds_container.get_child_count(), 4, "Menu builds 4 WorldSection containers")
	assert_eq(nn_menu.back_button.text, "◀ MENU", "BackButton displays ◀ MENU in All Worlds view")

	# Verify 20 level tiles and World tab filtering
	var btn_1 := nn_menu.get_level_button(1)
	var btn_2 := nn_menu.get_level_button(2)
	var btn_20 := nn_menu.get_level_button(20)
	assert_true(btn_1 != null and btn_2 != null and btn_20 != null, "Menu creates Stage cards 1 through 20 matching Bullet Betrayal structure")
	assert_eq(btn_1.custom_minimum_size, Vector2(170, 94), "Stage card matches 170x94 Bullet Betrayal sizing")

	nn_menu._select_world_tab(1)
	await get_tree().process_frame
	assert_eq(nn_menu.back_button.text, "◀ WORLDS", "Selecting World 1 switches BackButton to ◀ WORLDS")
	assert_true(nn_menu.worlds_container.get_node("WorldSection_1").visible, "World 1 section visible when tab 1 active")
	assert_true(not nn_menu.worlds_container.get_node("WorldSection_2").visible, "World 2 section hidden when tab 1 active")

	# Future stages 2..20 remain visibly locked/planned (HIGHEST_IMPLEMENTED_STAGE = 1)
	assert_eq(nn_menu.HIGHEST_IMPLEMENTED_STAGE, 1, "Menu locks unimplemented stages 2..20 while Stage 1 revision in review")
	nn_menu._on_level_tile_pressed(2)
	assert_true(nn_menu.message_modal.visible, "Pressing Stage 2 opens Planned modal without launching unbuilt stage")
	var btn_2_state := (btn_2.get_node("VBox/StateLabel") as Label).text
	assert_eq(btn_2_state, "PLANNED", "Stage 2 card displays PLANNED status")

	nn_menu._on_back_pressed()
	assert_eq(nn_menu.current_selected_world, 0, "BackButton from World 1 returns to All Worlds view first")
	nn_menu.queue_free()
	await get_tree().process_frame


func test_stage1_rooftop_city_architecture() -> void:
	print("\n--- TEST: Stage 1 Japanese Night Rooftop City & Collision Alignment ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	assert_true(lvl.get_node_or_null("SkyLayer/MoonBackdrop") != null, "MoonBackdrop night sky & moon preserved")
	assert_true(lvl.get_node_or_null("ParallaxBackground/FarSkylineLayer") != null, "Distant feudal castle/pagoda parallax layer present")
	assert_true(lvl.get_node_or_null("ParallaxBackground/PagodaLayer") != null, "Midground traditional townhouse/pagoda layer present")

	var terrain := lvl.get_node("Terrain")
	assert_true(terrain.get_child_count() >= 10, "Stage 1 contains multi-building multi-tier Japanese rooftops (%d)" % terrain.get_child_count())

	var min_roof_top := INF
	var max_roof_top := -INF
	var all_have_visual_eaves := true
	for child in terrain.get_children():
		if child is StaticBody2D:
			var body := child as StaticBody2D
			var col := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
			assert_true(col != null and col.shape is RectangleShape2D, "%s has solid RectangleShape2D collision" % body.name)
			var rect := col.shape as RectangleShape2D
			var top_y: float = body.global_position.y - rect.size.y * 0.5
			min_roof_top = minf(min_roof_top, top_y)
			max_roof_top = maxf(max_roof_top, top_y)
			if not body.has_node("TileSprite") or not body.has_node("EaveCapL") or not body.has_node("EaveCapR"):
				all_have_visual_eaves = false

	assert_true(all_have_visual_eaves, "Every rooftop segment displays traditional curved eave caps aligned with collisions")
	assert_true((max_roof_top - min_roof_top) >= 150.0, "Stage 1 spans genuine multi-storey elevation differences (%0.1fpx range)" % (max_roof_top - min_roof_top))

	lvl.queue_free()
	await _settle_frames(3)


func _press_action(action_name: String) -> void:
	Input.action_press(action_name)


func _release_action(action_name: String) -> void:
	Input.action_release(action_name)


func _settle_frames(count: int = 4) -> void:
	for _i in range(count):
		await get_tree().physics_frame


func test_player_movement_animations_and_reserved_burst() -> void:
	print("\n--- TEST: Player Movement, Consistent Animations, Double Jump & Reserved Burst ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(6)

	var p := lvl.player
	assert_true(p.is_on_floor(), "Player settles cleanly onto Bldg1_Townhouse roof")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Shadow Burst disabled in ordinary Stage 1 combat")
	assert_eq(p.air_jumps_remaining, 1, "Grounded player has 1 air double-jump ready")
	assert_eq(p.sprite.texture, p._tex_idle, "Idle player shows consistent idle texture")

	# Pressing reserved Shadow Burst key in ordinary Stage 1 does nothing
	var pre_ammo := p.shuriken_ammo
	_press_action("nn_shadow_burst")
	await _settle_frames(2)
	_release_action("nn_shadow_burst")
	await get_tree().physics_frame
	assert_eq(p.shuriken_ammo, pre_ammo, "Pressing nn_shadow_burst in ordinary gameplay leaves shurikens untouched")
	assert_eq(get_tree().get_nodes_in_group("nn_player_projectiles").size(), 0, "Pressing nn_shadow_burst in ordinary gameplay spawns zero projectiles")

	# Horizontal run anim
	var start_x := p.global_position.x
	_press_action("move_right")
	await _settle_frames(8)
	assert_true(p.sprite.texture == p._tex_run1 or p.sprite.texture == p._tex_run2, "Running displays consistent shinobi run frame")
	_release_action("move_right")
	await _settle_frames(2)
	assert_true(p.global_position.x > start_x + 15.0 and p.facing_direction == 1, "Keyboard move_right moves player right")

	# Jump -> double jump (distinct animation!) -> deny 3rd jump -> mid-air throw anim -> landing anim
	await _settle_frames(3)
	_press_action("jump")
	await _settle_frames(2)
	assert_true(p.velocity.y < -300.0, "Ground jump imparts upward velocity")
	assert_eq(p.sprite.texture, p._tex_jump, "Primary jump uses standard jump animation")
	_release_action("jump")

	for _i in range(10):
		await get_tree().physics_frame
	assert_true(not p.is_on_floor() and p._coyote_timer <= 0.0, "Player airborne past coyote window")
	_press_action("jump")
	await _settle_frames(2)
	assert_eq(p.air_jumps_remaining, 0, "Double jump consumes mid-air charge")
	assert_eq(p.sprite.texture, p._tex_double_jump, "Double jump uses distinct mid-air somersault/kick animation")
	_release_action("jump")

	# Third mid-air jump denied
	var pre_third_vy := p.velocity.y
	_press_action("jump")
	await _settle_frames(2)
	_release_action("jump")
	await get_tree().physics_frame
	assert_true(p.velocity.y >= pre_third_vy, "Third mid-air jump denied")

	# Throw animation & mid-air shuriken fire
	_press_action("shoot")
	await _settle_frames(2)
	_release_action("shoot")
	assert_eq(p.shuriken_ammo, 9, "Shuriken throws smoothly while jumping")
	assert_eq(p.sprite.texture, p._tex_throw, "Throwing activates crisp horizontal release animation pose")

	# Wait for landing & verify landing anim triggers briefly when descending
	for _i in range(60):
		await get_tree().physics_frame
		if p.is_on_floor():
			break
	assert_true(p.is_on_floor(), "Player returns cleanly to rooftop")
	assert_true(p._land_anim_timer > 0.0 or p.sprite.texture == p._tex_land or p.sprite.texture == p._tex_idle, "Landing recovery pose & air-jump reset apply cleanly")
	assert_eq(p.air_jumps_remaining, 1, "Landing restores double jump charge")

	lvl.queue_free()
	await _settle_frames(3)


func test_touch_controls_4_button_independent_fire() -> void:
	print("\n--- TEST: 4-Button Touch Controls Independent Single-Fire ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var hud := lvl.hud
	var p := lvl.player
	assert_eq(hud.touch_controls.get_child_count(), 4, "TouchControls contains strictly 4 buttons (Left, Right, Shuriken, Jump)")
	assert_true(hud.shadow_burst_btn == null and hud.shadow_burst_label == null, "Normal HUD contains zero Shadow Burst button or ammo label")

	# Touch ShurikenBtn once -> fires strictly 1 shuriken
	var shur_center := hud.shuriken_btn.get_global_rect().get_center()
	var t_down := InputEventScreenTouch.new()
	t_down.index = 0
	t_down.pressed = true
	t_down.position = shur_center
	hud.shuriken_btn._input(t_down)
	await get_tree().physics_frame
	var t_up := InputEventScreenTouch.new()
	t_up.index = 0
	t_up.pressed = false
	t_up.position = shur_center
	hud.shuriken_btn._input(t_up)
	await get_tree().physics_frame
	assert_eq(p.shuriken_ammo, 9, "One ShurikenBtn touch throws strictly 1 shuriken")

	# Touch JumpBtn once grounded -> primary jump without double jump; 2nd touch mid-air -> double jump
	var jump_center := hud.jump_btn.get_global_rect().get_center()
	var j_down := InputEventScreenTouch.new()
	j_down.index = 1
	j_down.pressed = true
	j_down.position = jump_center
	hud.jump_btn._input(j_down)
	await get_tree().physics_frame
	var j_up := InputEventScreenTouch.new()
	j_up.index = 1
	j_up.pressed = false
	j_up.position = jump_center
	hud.jump_btn._input(j_up)
	await _settle_frames(12)
	assert_eq(p.air_jumps_remaining, 1, "Single grounded JumpBtn touch triggers primary jump only")

	hud.jump_btn._input(j_down)
	await get_tree().physics_frame
	hud.jump_btn._input(j_up)
	await get_tree().physics_frame
	assert_eq(p.air_jumps_remaining, 0, "Second JumpBtn touch mid-air triggers double jump")

	lvl.queue_free()
	await _settle_frames(3)


func test_responsive_4_button_hud_viewports() -> void:
	print("\n--- TEST: 4-Button Responsive Touch HUD at 844x390, 960x540 & 1280x720 ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var hud := lvl.hud
	for vp_size in [Vector2(844, 390), Vector2(960, 540), Vector2(1280, 720)]:
		var info := hud.apply_responsive_touch_layout(true, {"is_coarse": true}, vp_size)
		var rects: Dictionary = info["rects"]
		var tpad: float = float(info["touch_margin"])
		var top_bottom: float = float(info["top_bar_bottom"])

		assert_eq(rects.size(), 4, "Layout %s positions strictly 4 touch buttons" % str(vp_size))
		assert_true(float(info["center_clearance"]) >= 470.0, "Layout %s keeps wide center gameplay view (%0.1fpx)" % [str(vp_size), float(info["center_clearance"])])

		var keys := ["left", "right", "shuriken", "jump"]
		for k in keys:
			var r: Rect2 = rects[k]
			assert_true(r.position.x >= 0.0 and r.end.x <= vp_size.x, "%s button inside horizontal bounds at %s" % [k, str(vp_size)])
			assert_true(r.position.y > top_bottom + 20.0 and r.end.y <= vp_size.y, "%s button clear of TopBar & bottom bounds at %s" % [k, str(vp_size)])

		for i in range(keys.size()):
			for j in range(i + 1, keys.size()):
				var ra: Rect2 = (rects[keys[i]] as Rect2).grow(tpad * 0.9)
				var rb: Rect2 = (rects[keys[j]] as Rect2).grow(tpad * 0.9)
				assert_true(not ra.intersects(rb), "Buttons %s and %s do not overlap at %s" % [keys[i], keys[j], str(vp_size)])

	lvl.queue_free()
	await _settle_frames(3)


func test_shuriken_only_enemies_and_smart_rooftop_ai() -> void:
	print("\n--- TEST: Shuriken-Only Enemies & Smart Rooftop Jump/Throw AI ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	# 1. Confirm ZERO non-shuriken / sword enemies exist
	var enemies := lvl.enemies_container.get_children()
	assert_eq(enemies.size(), 10, "Stage 1 contains strictly 10 shuriken-throwing shinobi")
	var all_throw_shurikens := true
	for e in enemies:
		if not (e is NinjaEnemyBase) or not e.throw_enabled:
			all_throw_shurikens = false
	assert_true(all_throw_shurikens, "All Stage 1 enemies throw shurikens (zero melee/sword enemies)")

	# 2. Verify Patrol Skirmisher throws shuriken when engaged cleanly after peace timer
	var patrol := lvl.enemies_container.get_node("EnemyPatrol_1") as NinjaEnemyPatrol
	lvl.player.is_invulnerable = true
	lvl.player.global_position = Vector2(180.0, 396.0)
	patrol._peace_timer = 0.0
	patrol._throw_cooldown_timer = 0.05
	await _settle_frames(6)
	assert_true(patrol._is_throw_winding_up and patrol.alert_icon.visible, "Patrol enemy shows telegraph before throwing shuriken")
	for _i in range(32):
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group("nn_enemy_projectiles").size() > 0:
			break
	assert_true(get_tree().get_nodes_in_group("nn_enemy_projectiles").size() > 0, "Patrol enemy throws nn_enemy_shuriken")

	# Clear projectiles
	for pr in get_tree().get_nodes_in_group("nn_enemy_projectiles"):
		pr.queue_free()
	await _settle_frames(2)

	# 3. Verify Leaper planned rooftop jump AI (climbing & dropping safely, NO impossible wall jumps, settle pause)
	var leaper := lvl.enemies_container.get_node("EnemyLeaper_2") as NinjaEnemyLeaper
	assert_true(leaper.is_on_floor(), "EnemyLeaper_2 starts grounded on Bldg6_WestEave")
	# Place leaper near jumping edge of Bldg6_WestEave (x=1985) and player up on Bldg7_HighBell (2150, 244)
	leaper.global_position = Vector2(1985.0, 319.0)
	leaper.velocity = Vector2.ZERO
	await _settle_frames(2)
	lvl.player.global_position = Vector2(2150.0, 244.0)
	leaper._peace_timer = 0.0
	leaper._jump_cooldown_timer = 0.0
	leaper._landing_settle_timer = 0.0
	var plan := leaper.find_valid_rooftop_jump(1)
	assert_true(not plan.is_empty(), "Leaper detects valid reachable upper roof ahead (Bldg6_WestEave -> Bldg7_HighBell)")
	if not plan.is_empty():
		var target_pt: Vector2 = plan["target"]
		assert_true(target_pt.y < leaper.global_position.y, "Planned leap targets higher rooftop (%0.1f < %0.1f)" % [target_pt.y, leaper.global_position.y])
		leaper.begin_planned_jump(plan)
		for _i in range(25):
			await get_tree().physics_frame
			if leaper._is_airborne_jump:
				break
		assert_true(leaper._is_airborne_jump, "Leaper launches planned rooftop arc")

		# Verify airborne throwing works mid-flight!
		leaper._throw_cooldown_timer = 0.02
		await _settle_frames(8)
		# Even if airborne or mid-windup, continue until landing on valid roof
		var landed := false
		for _i in range(70):
			await get_tree().physics_frame
			if leaper.is_on_floor() and not leaper._is_airborne_jump:
				landed = true
				break
		assert_true(landed, "Leaper completes planned arc and lands cleanly on solid rooftop")
		assert_true(leaper._landing_settle_timer > 0.25, "Leaper enforces post-landing settle pause before planning another jump")

	# 4. Obstacle rejection check: full wall blocking all arcs forward must reject jump plan cleanly
	var blocker := StaticBody2D.new()
	blocker.collision_layer = 2
	blocker.position = leaper.global_position + Vector2(38.0, -70.0)
	var bcol := CollisionShape2D.new()
	var brect := RectangleShape2D.new()
	brect.size = Vector2(24.0, 260.0)
	bcol.shape = brect
	blocker.add_child(bcol)
	lvl.add_child(blocker)
	await _settle_frames(2)
	leaper._jump_cooldown_timer = 0.0
	leaper._landing_settle_timer = 0.0
	var blocked_plan := leaper._search_rooftop_jumps_in_dir(1)
	assert_true(blocked_plan.is_empty(), "Jump planner rejects impossible jump blocked by solid wall ahead")
	blocker.queue_free()

	# 5. Inert dead corpse check
	lvl.player.is_invulnerable = false
	patrol.take_hit(1)
	await _settle_frames(3)
	assert_true(patrol.is_dead and patrol.collision_layer == 0 and patrol.hurtbox.collision_layer == 0, "Defeated enemy corpse completely inert")

	lvl.queue_free()
	await _settle_frames(4)


func test_reserved_shadow_burst_scene_still_functional() -> void:
	print("\n--- TEST: Reserved Shadow Burst System Preserved for Future Dragon Stages ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var sb := load("res://scenes/ninja_nightmare/nn_shadow_burst.tscn").instantiate() as NinjaShadowBurst
	lvl.add_child(sb)
	var e1 := lvl.enemies_container.get_node("EnemyPatrol_1") as NinjaEnemyBase
	var e2 := lvl.enemies_container.get_node("EnemyPatrol_2") as NinjaEnemyBase
	e1.global_position = Vector2(450.0, 332.0)
	e2.global_position = Vector2(540.0, 332.0)
	sb.setup(Vector2.RIGHT, Vector2(390.0, 332.0))
	for _i in range(36):
		await get_tree().physics_frame
		if e1.is_dead and e2.is_dead:
			break
	assert_true(e1.is_dead and e2.is_dead, "Reserved NinjaShadowBurst scene still pierces multiple aligned enemies cleanly")

	lvl.queue_free()
	await _settle_frames(4)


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

	p.shuriken_ammo = 7
	lvl.enemies_container.get_node("EnemyPatrol_1").take_hit(1)
	lvl.enemies_container.get_node("EnemyPatrol_2").take_hit(1)
	lvl.enemies_container.get_node("EnemyThrower_1").take_hit(1)
	cp1.activate()
	await _settle_frames(2)
	assert_true(lvl.has_active_checkpoint() and cp1.is_activated, "Checkpoint_1 activated cleanly")
	assert_eq(hud.checkpoint_label.text, "⛩ CP: LIT", "HUD reflects lit checkpoint")

	var e_proj := load("res://scenes/ninja_nightmare/nn_enemy_shuriken.tscn").instantiate() as NinjaEnemyShuriken
	lvl.add_child(e_proj)
	e_proj.setup(Vector2.LEFT, Vector2(1520.0, 348.0))

	p.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	assert_true(hud.death_overlay.visible and hud.death_checkpoint_btn.visible, "Death overlay opens with Checkpoint button active")
	hud.death_checkpoint_btn.pressed.emit()
	await _settle_frames(3)
	assert_true(p.is_alive and p.global_position.distance_to(cp1.get_respawn_position()) < 16.0, "Checkpoint respawn returns player cleanly to Checkpoint_1")
	assert_eq(p.shuriken_ammo, 7, "Checkpoint respawn preserves 7 Shurikens")
	assert_eq(lvl.enemies_eliminated, 3, "Checkpoint respawn preserves 3 defeated enemies")
	assert_eq(get_tree().get_nodes_in_group("nn_enemy_projectiles").size(), 0, "Checkpoint respawn clears active projectiles")

	# Rescue revive near Bldg5_ShrineHall (Y=366 -> safe position y~349) after chasm death
	p.global_position = Vector2(1465.0, 349.0)
	await _settle_frames(12)
	p.global_position = Vector2(1802.0, 505.0)
	p.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_position_safe_for_rescue(p.global_position), "Rewarded revive rescues player onto verified safe roof anchor")
	assert_true(p.is_invulnerable and p._invulnerability_timer >= 2.85 and p._invulnerability_timer <= 3.05, "Rewarded revive grants ~3.0s invulnerability")
	assert_true(not GameManager.can_revive_this_run(), "Rewarded revive limited strictly to 1 per run")

	p.is_invulnerable = false
	p.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	var stale_run_id := GameManager.current_run_id
	var stale_token := hud.current_session_token
	hud.death_retry_btn.pressed.emit()
	await _settle_frames(3)
	assert_eq(p.shuriken_ammo, 10, "Full retry restores 10 Shurikens")
	assert_eq(lvl.enemies_eliminated, 0, "Full retry resets objectives to 0")
	hud._on_revive_reward_granted(stale_run_id, stale_token)
	await _settle_frames(2)
	assert_eq(GameManager.revives_used_this_run, 0, "Stale ad callback rejected across Full Retry")

	for child in lvl.enemies_container.get_children():
		if child is NinjaEnemyBase and child.name != "EnemyLeaper_3":
			child.take_hit(1)
	await _settle_frames(2)
	assert_true(not lvl.extraction_gate.is_unlocked, "Extraction gate remains locked at 9/10 enemies")
	lvl.enemies_container.get_node("EnemyLeaper_3").take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Extraction gate unlocks cleanly at 10/10 enemies")

	if AdManager:
		AdManager.disable_mock_mode()
	lvl.queue_free()
	await _settle_frames(4)


func test_ammunition_balance_and_out_of_ammo_banner() -> void:
	print("\n--- TEST: 10-Shuriken Balance & Out-of-Ammo Warning (Without Shadow Burst) ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var hud := lvl.hud
	var p := lvl.player
	assert_eq(lvl.total_enemies, 10, "Stage 1 has strictly 10 mandatory enemies")
	assert_eq(p.shuriken_ammo, 10, "Fresh run begins with strictly 10 Shurikens")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Zero ammunition pickups in Stage 1")
	assert_eq(hud.out_of_ammo_label.text, "OUT OF AMMO — OPEN PAUSE FOR FULL RETRY", "Out-of-ammo banner matches approved text")
	assert_true(not hud.out_of_ammo_banner.visible, "Warning hidden initially with 10 Shurikens")

	# Spend final shuriken to 0 -> warning shows immediately (no Shadow Burst dependency)
	p.shuriken_ammo = 1
	p._shuriken_timer = 0.0
	_press_action("shoot")
	await _settle_frames(2)
	_release_action("shoot")
	assert_eq(p.shuriken_ammo, 0, "Final shuriken reaches 0")
	assert_true(hud.out_of_ammo_banner.visible, "Out-of-ammo banner appears immediately when Shurikens == 0 and enemies remain")
	assert_true(p.is_alive and not lvl.level_completed, "Warning does not auto-trigger retry")
	assert_true(hud.pause_restart_btn.visible and not hud.pause_restart_btn.disabled, "Pause Full Stage Retry remains accessible")

	for child in lvl.enemies_container.get_children():
		if child is NinjaEnemyBase:
			child.take_hit(1)
	await _settle_frames(2)
	assert_true(not hud.out_of_ammo_banner.visible, "Warning hides immediately once all 10 enemies are eliminated")

	lvl.full_retry_level()
	await _settle_frames(2)
	assert_eq(p.shuriken_ammo, 10, "Full retry restores 10 Shurikens cleanly")
	assert_true(not hud.out_of_ammo_banner.visible, "Full retry clears warning banner")

	lvl.queue_free()
	await _settle_frames(3)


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

	var clear_all := func():
		for child in lvl.enemies_container.get_children():
			if child is NinjaEnemyBase and not child.is_dead:
				child.take_hit(1)

	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	SaveManager.nn_highest_unlocked_level = 1

	var cp1 := lvl.checkpoints_container.get_node("Checkpoint_1") as NinjaCheckpoint
	cp1.activate()
	lvl.player.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	lvl.hud.death_checkpoint_btn.pressed.emit()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 2, "Checkpoint respawn run permanently capped at 2 stars")
	clear_all.call()
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(lvl.player)
	await _settle_frames(2)
	assert_eq(SaveManager.get_nn_level_stars(1), 2, "Checkpoint-respawn completion records 2 stars")

	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 3, "Full retry restores 3-star eligibility")
	clear_all.call()
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(lvl.player)
	await _settle_frames(2)
	assert_eq(SaveManager.get_nn_level_stars(1), 3, "Deathless/no-revive completion records 3 stars")

	SaveManager.nn_stage_stars.clear()
	lvl.full_retry_level()
	await _settle_frames(3)
	lvl.player.global_position = Vector2(1465.0, 349.0)
	await _settle_frames(10)
	lvl.player.take_damage(1)
	await get_tree().create_timer(0.42).timeout
	lvl.hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 2, "Rewarded-revive run caps star rating at 2")

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.stage_stars = orig_ch_stars
	SaveManager.bb_stage_stars = orig_bb_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(4)
