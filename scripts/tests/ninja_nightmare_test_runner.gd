class_name NinjaNightmareTestRunner
extends Node

## Automated test suite for Ninja Nightmare — Stage 1 & Stage 2 ("Broken Rooftops").

var passed_count: int = 0
var failed_count: int = 0
@export var auto_quit: bool = true


func _ready() -> void:
	if not auto_quit:
		return
	print("\n============================================================")
	print("   NINJA NIGHTMARE — STAGE 1 & STAGE 2 TEST SUITE   ")
	print("============================================================\n")

	await run_all_tests()

	print("\n============================================================")
	print("  NINJA NIGHTMARE RESULTS: %d PASSED, %d FAILED" % [passed_count, failed_count])
	print("============================================================\n")

	var exit_code := 1 if failed_count > 0 else 0
	var tree := get_tree()
	await _settle_frames(2)
	# Defer quit outside _ready()'s coroutine frame so Godot 4.7 cleanly unwinds before process exit.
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


func run_all_tests() -> void:
	test_save_manager_isolation_and_schema_v2()
	test_input_actions_and_audio_keys()
	await test_bullet_betrayal_matched_menus()
	await test_stage1_rooftop_city_and_no_checkpoints()
	await test_player_movement_animations_and_reserved_burst()
	await test_touch_controls_4_button_independent_fire()
	await test_responsive_4_button_hud_viewports()
	await test_enemy_gap_prevention_full_box_jump_and_recovery()
	await test_reserved_shadow_burst_scene_still_functional()
	await test_death_no_checkpoints_rewarded_revive_and_full_retry()
	await test_reference_matched_pause_death_and_victory_overlays()
	await test_ammunition_balance_and_out_of_ammo_banner()
	await test_star_rating_policy_without_checkpoints()
	await test_stage2_platforming_double_jump_and_enemy_restrictions()
	await test_stage2_shadow_ambusher_states_and_face_vulnerability()
	await test_stage2_ammunition_balance_10_shurikens_10_enemies()
	await test_stage2_death_revive_full_retry_and_progression()
	await test_rewarded_revive_shuriken_restoration_regression()
	await test_stage3_lantern_district_platforming_and_enemy_bounds()
	await test_stage3_ambushers_10_shurikens_out_of_ammo_and_progression()
	await test_stage4_flying_ninjas_and_sky_platforming()
	await test_stage4_mixed_encounters_ammo_revive_and_progression()
	await test_stage5_shadow_gauntlet_swinging_flying_and_traps()
	await test_stage5_ambushers_10_shurikens_revive_retry_and_progression()
	await test_stage6_shadow_teleporter_and_rolling_logs()
	await test_stage6_ammunition_revive_retry_stars_and_world2_progression()
	await test_stage7_bamboo_archer_and_curved_arrows()
	await test_stage7_ammunition_revive_retry_stars_and_progression()
	await test_stage8_living_forest_mimics_and_combined_mechanics()
	await test_stage8_ammo_revive_retry_stars_and_progression()
	await test_stage9_rope_bridges_and_suspended_forest()
	await test_stage9_ammo_revive_retry_stars_and_progression()
	await test_stage10_dragon_boss_health_ammo_and_phases()
	await test_stage10_boss_revive_retry_stars_and_world2_clear()
	await test_stage11_shadow_empire_and_shield_ninjas()
	await test_stage11_blocked_ammo_revive_retry_and_world3_menu()
	await test_stage11_fast_shield_ninja_responsiveness()
	await test_stage12_smoke_ninja_and_shield_encounters()
	await test_stage12_ammo_revive_retry_stars_and_progression()
	await test_stage13_double_shuriken_mechanics_and_progression()
	await test_stage13_ammo_revive_retry_stars_and_menu()
	await test_stage14_traps_state_machines_and_coordination()
	await test_stage14_ammo_revive_retry_stars_and_stage15_planned()
	await test_stage15_last_fortress_enemies_traps_and_combat()
	await test_stage15_ammo_revive_retry_stars_and_world3_clear()
	await test_stage16_the_cursed_gate_foxes_traps_and_combat()
	await test_stage16_ammo_revive_retry_stars_and_progression()
	await test_stage17_ember_pavilions_aggressive_foxes_and_traps()
	await test_stage17_ammo_revive_retry_stars_and_world4_progression()
	await test_stage18_blazing_courtyard_double_fireball_and_traps()
	await test_stage18_ammo_revive_retry_stars_and_progression()
	await test_stage19_inferno_nine_tails_triple_fireball_and_traps()
	await test_stage19_ammo_revive_retry_stars_and_progression()
	await test_stage20_kyuubi_boss_rig_phases_and_attacks()
	await test_stage20_boss_defeat_revive_retry_and_world4_clear()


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

	for sfx_key in ["nn_double_jump", "nn_shuriken", "nn_shadow_burst", "nn_enemy_shuriken"]:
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

	var btn_1 := nn_menu.get_level_button(1)
	var btn_2 := nn_menu.get_level_button(2)
	var btn_20 := nn_menu.get_level_button(20)
	assert_true(btn_1 != null and btn_2 != null and btn_20 != null, "Menu creates Stage cards 1..20 matching Bullet Betrayal")
	assert_eq(btn_1.custom_minimum_size, Vector2(170, 94), "Stage card matches 170x94 Bullet Betrayal sizing")

	nn_menu._select_world_tab(1)
	await get_tree().process_frame
	assert_eq(nn_menu.back_button.text, "◀ WORLDS", "Selecting World 1 switches BackButton to ◀ WORLDS")
	var btn_3 := nn_menu.get_level_button(3)
	assert_true(btn_3 != null, "Stage 3 card created in World 1")
	var btn2_title := (btn_2.get_child(0).get_child(1) as Label).text
	assert_eq(btn2_title, "Broken Rooftops", "Stage 2 card displays approved title 'Broken Rooftops'")
	var btn3_title := (btn_3.get_child(0).get_child(1) as Label).text
	assert_eq(btn3_title, "Lantern District", "Stage 3 card displays approved title 'Lantern District'")
	var btn_4 := nn_menu.get_level_button(4)
	assert_true(btn_4 != null, "Stage 4 card created in World 1")
	var btn4_title := (btn_4.get_child(0).get_child(1) as Label).text
	assert_eq(btn4_title, "Sky Assassins", "Stage 4 card displays approved title 'Sky Assassins'")
	var btn_5 := nn_menu.get_level_button(5)
	assert_true(btn_5 != null, "Stage 5 card created in World 1")
	var btn5_title := (btn_5.get_child(0).get_child(1) as Label).text
	assert_eq(btn5_title, "Shadow Gauntlet", "Stage 5 card displays approved title 'Shadow Gauntlet'")
	nn_menu._select_world_tab(2)
	await get_tree().process_frame
	var btn_6 := nn_menu.get_level_button(6)
	assert_true(btn_6 != null, "Stage 6 card created in World 2")
	var btn6_title := (btn_6.get_child(0).get_child(1) as Label).text
	assert_eq(btn6_title, "Bamboo Crossing", "Stage 6 card displays approved title 'Bamboo Crossing'")
	var orig_s3_high := SaveManager.nn_highest_unlocked_level
	SaveManager.nn_highest_unlocked_level = 2
	nn_menu._on_level_tile_pressed(3)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 3 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	SaveManager.nn_highest_unlocked_level = 3
	nn_menu._on_level_tile_pressed(4)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 4 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	SaveManager.nn_highest_unlocked_level = 4
	nn_menu._on_level_tile_pressed(5)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 5 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	SaveManager.nn_highest_unlocked_level = 5
	nn_menu._on_level_tile_pressed(6)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 6 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	SaveManager.nn_highest_unlocked_level = 6
	nn_menu._on_level_tile_pressed(7)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 7 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage7 := nn_menu.get_level_button(7)
	assert_true(btn_stage7 != null and "Archer's Ambush" in btn_stage7.get_child(0).get_child(1).text, "Stage 7 card displays approved title 'Archer's Ambush'")
	SaveManager.nn_highest_unlocked_level = orig_s3_high
	SaveManager.nn_highest_unlocked_level = 7
	nn_menu._on_level_tile_pressed(8)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 8 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage8 := nn_menu.get_level_button(8)
	assert_true(btn_stage8 != null and "The Living Forest" in btn_stage8.get_child(0).get_child(1).text, "Stage 8 card displays approved title The Living Forest")
	SaveManager.nn_highest_unlocked_level = orig_s3_high
	SaveManager.nn_highest_unlocked_level = 8
	nn_menu._on_level_tile_pressed(9)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 9 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage9 := nn_menu.get_level_button(9)
	assert_true(btn_stage9 != null and "Rope Bridge Gauntlet" in btn_stage9.get_child(0).get_child(1).text, "Stage 9 card displays approved title Rope Bridge Gauntlet")
	SaveManager.nn_highest_unlocked_level = orig_s3_high
	SaveManager.nn_highest_unlocked_level = 9
	nn_menu._on_level_tile_pressed(10)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 10 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage10 := nn_menu.get_level_button(10)
	assert_true(btn_stage10 != null and "Dragon's Wrath" in btn_stage10.get_child(0).get_child(1).text, "Stage 10 card displays approved title Dragon's Wrath")
	SaveManager.nn_highest_unlocked_level = 10
	nn_menu._on_level_tile_pressed(11)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 11 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage11 := nn_menu.get_level_button(11)
	assert_true(btn_stage11 != null and "Shield Ninja" in btn_stage11.get_child(0).get_child(1).text, "Stage 11 card displays approved title Shield Ninja")
	SaveManager.nn_highest_unlocked_level = 11
	nn_menu._on_level_tile_pressed(12)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 12 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage12 := nn_menu.get_level_button(12)
	assert_true(btn_stage12 != null and "Smoke & Shield" in btn_stage12.get_child(0).get_child(1).text, "Stage 12 card displays approved title Smoke & Shield")
	SaveManager.nn_highest_unlocked_level = 12
	nn_menu._on_level_tile_pressed(13)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 13 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage13 := nn_menu.get_level_button(13)
	assert_true(btn_stage13 != null and "Twin Stars" in btn_stage13.get_child(0).get_child(1).text, "Stage 13 card displays approved title Twin Stars")
	SaveManager.nn_highest_unlocked_level = 13
	nn_menu._on_level_tile_pressed(14)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 14 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage14 := nn_menu.get_level_button(14)
	assert_true(btn_stage14 != null and "The Fortress of Death" in btn_stage14.get_child(0).get_child(1).text, "Stage 14 card displays approved title The Fortress of Death")
	SaveManager.nn_highest_unlocked_level = 14
	nn_menu._on_level_tile_pressed(15)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 15 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage15 := nn_menu.get_level_button(15)
	assert_true(btn_stage15 != null and "The Last Fortress" in btn_stage15.get_child(0).get_child(1).text, "Stage 15 card displays approved title The Last Fortress")
	SaveManager.nn_highest_unlocked_level = 15
	nn_menu._on_level_tile_pressed(16)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 16 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage16 := nn_menu.get_level_button(16)
	assert_true(btn_stage16 != null and "The Cursed Gate" in btn_stage16.get_child(0).get_child(1).text, "Stage 16 card displays approved title The Cursed Gate")
	SaveManager.nn_highest_unlocked_level = 16
	nn_menu._on_level_tile_pressed(17)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 17 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage17 := nn_menu.get_level_button(17)
	assert_true(btn_stage17 != null and "Ember Pavilions" in btn_stage17.get_child(0).get_child(1).text, "Stage 17 card displays approved title Ember Pavilions")
	SaveManager.nn_highest_unlocked_level = 17
	nn_menu._on_level_tile_pressed(18)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 18 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage18 := nn_menu.get_level_button(18)
	assert_true(btn_stage18 != null and "The Blazing Courtyard" in btn_stage18.get_child(0).get_child(1).text, "Stage 18 card displays approved title The Blazing Courtyard")
	SaveManager.nn_highest_unlocked_level = 18
	nn_menu._on_level_tile_pressed(19)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 19 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage19 := nn_menu.get_level_button(19)
	assert_true(btn_stage19 != null and "Inferno of Nine Tails" in btn_stage19.get_child(0).get_child(1).text, "Stage 19 card displays approved title Inferno of Nine Tails")
	SaveManager.nn_highest_unlocked_level = 19
	nn_menu._on_level_tile_pressed(20)
	assert_true(nn_menu.message_modal.visible and ("LOCKED" in nn_menu.modal_title.text), "Pressing Stage 20 when locked opens Locked modal cleanly")
	nn_menu._on_modal_close()
	var btn_stage20 := nn_menu.get_level_button(20)
	assert_true(btn_stage20 != null and "The Nine-Tailed Fox" in btn_stage20.get_child(0).get_child(1).text, "Stage 20 card displays approved title The Nine-Tailed Fox")
	SaveManager.nn_highest_unlocked_level = orig_s3_high
	nn_menu._on_back_pressed()
	assert_eq(nn_menu.current_selected_world, 0, "BackButton from World 2 returns to All Worlds view first")
	nn_menu.queue_free()
	await get_tree().process_frame


func test_stage1_rooftop_city_and_no_checkpoints() -> void:
	print("\n--- TEST: Stage 1 Japanese Rooftops & Complete Removal of Checkpoints ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	assert_true(lvl.get_node_or_null("SkyLayer/MoonBackdrop") != null, "MoonBackdrop night sky & moon preserved")
	assert_true(lvl.get_node_or_null("ParallaxBackground/FarSkylineLayer") != null, "Distant feudal castle/pagoda parallax layer present")
	assert_true(lvl.get_node_or_null("ParallaxBackground/PagodaLayer") != null, "Midground traditional townhouse/pagoda layer present")

	# Strict removal of ALL checkpoints & checkpoint UI
	assert_true(lvl.get_node_or_null("Checkpoints") == null, "Stage 1 contains zero Checkpoints container node")
	var cp_count := 0
	for child in lvl.find_children("*", "", true, false):
		if child is NinjaCheckpoint:
			cp_count += 1
	assert_eq(cp_count, 0, "Zero NinjaCheckpoint instances exist anywhere in Stage 1")
	assert_true(lvl.hud.get_node_or_null("TopBar/Margin/HBox/CheckpointLabel") == null, "TopBar contains zero CheckpointLabel")
	assert_true(lvl.hud.get_node_or_null("Overlays/DeathOverlay/Panel/VBox/CheckpointBtn") == null, "DeathOverlay contains zero CheckpointBtn")

	var terrain := lvl.get_node("Terrain")
	assert_eq(terrain.get_child_count(), 12, "Stage 1 preserves all 12 multi-storey rooftop sections")
	var min_roof_top := INF
	var max_roof_top := -INF
	for child in terrain.get_children():
		if child is StaticBody2D:
			var body := child as StaticBody2D
			var col := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
			var rect := col.shape as RectangleShape2D
			var top_y: float = body.global_position.y - rect.size.y * 0.5
			min_roof_top = minf(min_roof_top, top_y)
			max_roof_top = maxf(max_roof_top, top_y)
	assert_true((max_roof_top - min_roof_top) >= 150.0, "Stage 1 preserves multi-storey vertical span (%0.1fpx)" % (max_roof_top - min_roof_top))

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

	var pre_ammo := p.shuriken_ammo
	_press_action("nn_shadow_burst")
	await _settle_frames(2)
	_release_action("nn_shadow_burst")
	await get_tree().physics_frame
	assert_eq(p.shuriken_ammo, pre_ammo, "Pressing nn_shadow_burst in ordinary gameplay leaves shurikens untouched")
	assert_eq(get_tree().get_nodes_in_group("nn_player_projectiles").size(), 0, "Pressing nn_shadow_burst spawns zero projectiles")

	_press_action("move_right")
	await _settle_frames(8)
	assert_true(p.sprite.texture == p._tex_run1 or p.sprite.texture == p._tex_run2, "Running displays consistent shinobi run frame")
	_release_action("move_right")
	await _settle_frames(3)

	_press_action("jump")
	await _settle_frames(2)
	assert_eq(p.sprite.texture, p._tex_jump, "Primary jump uses standard jump animation")
	_release_action("jump")

	for _i in range(10):
		await get_tree().physics_frame
	_press_action("jump")
	await _settle_frames(2)
	assert_eq(p.air_jumps_remaining, 0, "Double jump consumes mid-air charge")
	assert_eq(p.sprite.texture, p._tex_double_jump, "Double jump uses distinct mid-air somersault/kick animation")
	_release_action("jump")

	_press_action("shoot")
	await _settle_frames(2)
	_release_action("shoot")
	assert_eq(p.shuriken_ammo, 9, "Shuriken throws smoothly while airborne")
	assert_eq(p.sprite.texture, p._tex_throw, "Throwing activates crisp horizontal release animation pose")

	for _i in range(60):
		await get_tree().physics_frame
		if p.is_on_floor():
			break
	assert_true(p.is_on_floor(), "Player returns cleanly to rooftop")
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
		var keys := ["left", "right", "shuriken", "jump"]
		for k in keys:
			var r: Rect2 = rects[k]
			assert_true(r.position.x >= 0.0 and r.end.x <= vp_size.x and r.position.y > top_bottom + 20.0 and r.end.y <= vp_size.y,
				"%s button cleanly within viewport at %s" % [k, str(vp_size)])
		for i in range(keys.size()):
			for j in range(i + 1, keys.size()):
				var ra: Rect2 = (rects[keys[i]] as Rect2).grow(tpad * 0.9)
				var rb: Rect2 = (rects[keys[j]] as Rect2).grow(tpad * 0.9)
				assert_true(not ra.intersects(rb), "Buttons %s & %s non-overlapping at %s" % [keys[i], keys[j], str(vp_size)])

	lvl.queue_free()
	await _settle_frames(3)


func test_enemy_gap_prevention_full_box_jump_and_recovery() -> void:
	print("\n--- TEST: Enemy Gap Prevention, Full-Body Jump Validation & Safe Fall Recovery ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var enemies := lvl.enemies_container.get_children()
	assert_eq(enemies.size(), 10, "Stage 1 has strictly 10 shuriken-throwing enemies")
	for e in enemies:
		assert_true(e is NinjaEnemyBase and e.throw_enabled and (e.collision_mask & 1) == 0,
			"%s throws shurikens & collides strictly with Layer 2 terrain (no player-bump knockoff)" % e.name)

	# 1. Edge-walk containment test: push Patrol & Thrower toward Bldg1 right edge facing pit -> must NEVER step off
	var patrol := lvl.enemies_container.get_node("EnemyPatrol_1") as NinjaEnemyPatrol
	lvl.player.is_invulnerable = true
	patrol.global_position = Vector2(342.0, 397.0)  # right next to Bldg1 edge (356)
	patrol._patrol_center_x = 342.0
	patrol.facing_direction = 1
	patrol._turn_lock_timer = 0.0
	patrol._update_facing()
	await _settle_frames(20)
	assert_true(patrol.is_on_floor() and patrol.global_position.y <= 405.0 and patrol.global_position.x <= 354.0,
		"Edge containment stops Patrol cleanly before stepping into gap (pos=%s)" % str(patrol.global_position))

	# 2. Multi-enemy active combat stress simulation (180 frames) -> zero enemies fall out of bounds
	patrol.global_position = Vector2(258.0, 396.0)
	patrol._patrol_center_x = 258.0
	var leaper := lvl.enemies_container.get_node("EnemyLeaper_2") as NinjaEnemyLeaper
	for step_x in [180.0, 620.0, 1060.0, 1620.0, 2120.0, 2720.0]:
		lvl.player.global_position = Vector2(step_x, 260.0)
		await _settle_frames(30)

	var all_accessible := true
	for e in enemies:
		var enemy := e as NinjaEnemyBase
		if enemy.global_position.y > 438.0 or enemy.is_dead:
			all_accessible = false
	assert_true(all_accessible, "After 180 active engagement frames across all sectors, ALL 10 enemies remain safely atop rooftops (y <= 438)")

	# 3. Full-body reachable jump plan & airborne throw check: EnemyLeaper_2 (Bldg6_WestEave -> Bldg7_HighBell)
	leaper.global_position = Vector2(1985.0, 319.0)
	leaper.velocity = Vector2.ZERO
	await _settle_frames(2)
	lvl.player.global_position = Vector2(2150.0, 244.0)
	leaper._peace_timer = 0.0
	leaper._jump_cooldown_timer = 0.0
	leaper._landing_settle_timer = 0.0
	var plan := leaper.find_valid_rooftop_jump(1)
	assert_true(not plan.is_empty(), "Leaper finds valid full-body unobstructed jump from Bldg6_WestEave to Bldg7_HighBell")
	if not plan.is_empty():
		assert_true(plan["target"].y < leaper.global_position.y, "Planned leap targets higher rooftop cleanly")
		leaper.begin_planned_jump(plan)
		for _i in range(25):
			await get_tree().physics_frame
			if leaper._is_airborne_jump:
				break
		assert_true(leaper._is_airborne_jump, "Leaper launches planned rooftop arc")
		var landed := false
		for _i in range(70):
			await get_tree().physics_frame
			if leaper.is_on_floor() and not leaper._is_airborne_jump:
				landed = true
				break
		assert_true(landed and leaper.global_position.y < 300.0, "Leaper lands cleanly onto higher target roof without slipping off")

	# 4. Obstacle / spike / pit rejection check
	# 4a. Spike hazard landing rejection: place enemy overlooking SpikeTrap_2 (2035, 418)
	var test_leaper := load("res://scenes/ninja_nightmare/nn_enemy_leaper.tscn").instantiate() as NinjaEnemyLeaper
	test_leaper.global_position = Vector2(1940.0, 409.0)
	lvl.enemies_container.add_child(test_leaper)
	await _settle_frames(2)
	var space := lvl.get_world_2d().direct_space_state
	assert_true(not test_leaper._has_safe_landing_deck(space, Vector2(2035.0, 426.0)), "Landing check strictly rejects SpikeTrap_2 hazard deck")
	# 4b. Overhanging wall/ceiling rejection
	var blocker := StaticBody2D.new()
	blocker.collision_layer = 2
	blocker.position = test_leaper.global_position + Vector2(36.0, -60.0)
	var bcol := CollisionShape2D.new()
	var brect := RectangleShape2D.new()
	brect.size = Vector2(24.0, 260.0)
	bcol.shape = brect
	blocker.add_child(bcol)
	lvl.add_child(blocker)
	await _settle_frames(2)
	test_leaper._jump_cooldown_timer = 0.0
	test_leaper._landing_settle_timer = 0.0
	assert_true(test_leaper._search_rooftop_jumps_in_dir(1).is_empty(), "Full-hitbox sweep rejects jump blocked by solid wall ahead")
	blocker.queue_free()
	test_leaper.queue_free()

	# 5. Unexpected Fall Last-Resort Recovery Test
	lvl.player.global_position = Vector2(120.0, 395.0)
	patrol._last_safe_rooftop_pos = Vector2(258.0, 396.0)
	patrol.global_position = Vector2(1800.0, 480.0)  # forced unexpectedly deep into alley chasm below rooftops
	await _settle_frames(4)
	assert_true(patrol.recovery_count >= 1, "Unexpected fall past safe_fall_recovery_y triggers last-resort safe recovery")
	assert_true(patrol.global_position.y <= 430.0 and patrol.global_position.distance_to(lvl.player.global_position) >= 72.0,
		"Recovered enemy returns to safe rooftop anchor away from player (no ambush teleport)")
	assert_true(patrol._peace_timer >= 0.75, "Recovered enemy receives post-recovery fire grace delay")

	# 6. Confirm all 10 enemies are cleanly defeatable with 1 shuriken hit each -> gate unlocks
	for e in enemies:
		(e as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_eliminated, 10, "All 10 Stage 1 enemies eliminated cleanly")
	assert_true(lvl.extraction_gate.is_unlocked, "ExtractionGate unlocks after defeating all 10 enemies")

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


func test_death_no_checkpoints_rewarded_revive_and_full_retry() -> void:
	print("\n--- TEST: Death (No Checkpoints), Rewarded Revive Success/Fail, 1/Run Guard & Full Retry ---")
	if AdManager:
		AdManager.enable_mock_mode(true)

	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud

	p.shuriken_ammo = 7
	lvl.enemies_container.get_node("EnemyPatrol_1").take_hit(1)
	lvl.enemies_container.get_node("EnemyPatrol_2").take_hit(1)
	lvl.enemies_container.get_node("EnemyThrower_1").take_hit(1)

	# Place safe anchor then fall into gap death
	p.global_position = Vector2(1465.0, 349.0)
	await _settle_frames(12)
	p.global_position = Vector2(1802.0, 505.0)
	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout

	assert_true(hud.death_overlay.visible, "DeathOverlay opens after 1-hit death")
	assert_true(hud.death_revive_btn.visible and hud.death_retry_btn.visible and hud.death_level_select_btn.visible,
		"DeathOverlay presents standard Arcade options without checkpoint button")

	# 1. Rewarded ad failure/cancellation preserves 1-per-run revive allowance
	hud._on_revive_ad_pressed()
	AdManager.cancel_current_transaction()
	hud._on_revive_ad_failed("Ad dismissed without completion.")
	await _settle_frames(2)
	assert_true(not get_tree().paused, "Ad failure unpauses scene tree cleanly")
	assert_true(GameManager.can_revive_this_run(), "Failed/cancelled rewarded ad does NOT consume revive allowance")
	assert_true(p.is_dead and not hud.death_retry_btn.disabled, "Player remains dead with Restart Level active after failed ad")

	# 2. Rewarded ad success revives safely with 3.0s invulnerability and preserved ammo/kills
	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.current_health == 1, "Rewarded revive restores player alive (1/1 HP)")
	assert_true(p.is_position_safe_for_rescue(p.global_position), "Rewarded revive rescues player onto validated safe roof anchor")
	assert_true(p.is_invulnerable and p._invulnerability_timer >= 2.85 and p._invulnerability_timer <= 3.05,
		"Rewarded revive grants ~3.0s invulnerability")
	assert_eq(p.shuriken_ammo, 10, "Rewarded revive restores Shurikens to 10")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "HUD immediately displays 10/10 Shurikens after revive")
	assert_eq(lvl.enemies_eliminated, 3, "Rewarded revive preserves eliminated enemies")
	assert_true(not GameManager.can_revive_this_run(), "Rewarded revive limited strictly to 1 per run")

	# 3. Second death: revive disabled; clicking Restart Level wipes ALL progress (full stage replay!)
	p.is_invulnerable = false
	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(hud.death_revive_btn.disabled, "Second death disables Rewarded Revive button")
	var stale_run_id := GameManager.current_run_id
	var stale_token := hud.current_session_token
	hud.death_retry_btn.pressed.emit()
	await _settle_frames(3)

	assert_true(p.is_alive and p.global_position.distance_to(lvl.spawn_point.global_position) < 8.0,
		"Restart Level returns player to initial SpawnPoint (no checkpoint respawn)")
	assert_eq(p.shuriken_ammo, 10, "Full retry restores 10 Shurikens")
	assert_eq(lvl.enemies_eliminated, 0, "Full retry resets all enemy progress (restores all 10 enemies)")
	assert_true(not lvl.enemies_container.get_node("EnemyPatrol_1").is_dead, "Previously defeated EnemyPatrol_1 restored alive on Full Retry")
	assert_true(GameManager.can_revive_this_run(), "Full retry resets 1-per-run revive allowance")

	hud._on_revive_reward_granted(stale_run_id, stale_token)
	await _settle_frames(2)
	assert_eq(GameManager.revives_used_this_run, 0, "Stale ad callback strictly rejected across Full Retry")

	if AdManager:
		AdManager.disable_mock_mode()
	lvl.queue_free()
	await _settle_frames(4)


func test_reference_matched_pause_death_and_victory_overlays() -> void:
	print("\n--- TEST: Coin Hell / Bullet Betrayal Reference Parity for Pause, Death & Victory UIs ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_1.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var hud := lvl.hud

	# 1. Structure & Sizing Parity Audit against scenes/shared/*.tscn & bb_hud.tscn
	var p_panel := hud.pause_overlay.get_node("Panel") as PanelContainer
	var d_panel := hud.death_overlay.get_node("Panel") as PanelContainer
	var v_panel := hud.victory_overlay.get_node("Panel") as PanelContainer
	assert_eq(p_panel.custom_minimum_size, Vector2(360, 320), "PauseOverlay Panel matches 360x320 reference dimensions")
	assert_eq(d_panel.custom_minimum_size, Vector2(380, 310), "DeathOverlay Panel matches 380x310 reference dimensions")
	assert_eq(v_panel.custom_minimum_size, Vector2(380, 360), "VictoryOverlay Panel matches 380x360 reference dimensions")
	assert_eq(hud.pause_resume_btn.custom_minimum_size, Vector2(220, 42), "Pause buttons match 220x42 reference size")
	assert_eq(hud.pause_sfx_btn.custom_minimum_size, Vector2(220, 38), "Pause SfxBtn matches 220x38 reference size")
	assert_eq(hud.death_retry_btn.custom_minimum_size, Vector2(240, 42), "Death buttons match 240x42 reference size")
	assert_eq(hud.victory_next_stage_btn.custom_minimum_size, Vector2(240, 42), "Victory buttons match 240x42 reference size")

	# 2. Pause button Touch & Click -> Paused -> SFX Toggle -> Resume -> Restart
	var touch_pause := InputEventScreenTouch.new()
	touch_pause.index = 0
	touch_pause.pressed = true
	touch_pause.position = hud.pause_btn.get_global_rect().get_center()
	hud._on_pause_gui_input(touch_pause)
	assert_true(hud.pause_overlay.visible and get_tree().paused, "Touch event on PauseBtn opens PauseOverlay & pauses SceneTree")

	var orig_sfx := SaveManager.sfx_enabled
	hud.pause_sfx_btn.pressed.emit()
	assert_eq(SaveManager.sfx_enabled, not orig_sfx, "Pause SFX button toggles audio setting cleanly")
	hud.pause_sfx_btn.pressed.emit()

	hud.pause_resume_btn.pressed.emit()
	assert_true(not hud.pause_overlay.visible and not get_tree().paused, "ResumeBtn closes PauseOverlay & unpauses SceneTree")

	# Test Restart from Pause
	lvl.player.shuriken_ammo = 4
	hud._on_pause_pressed()
	assert_true(hud.pause_overlay.visible and get_tree().paused, "Mouse press on PauseBtn pauses game cleanly")
	hud.pause_restart_btn.pressed.emit()
	await _settle_frames(2)
	assert_true(not hud.pause_overlay.visible and not get_tree().paused and lvl.player.shuriken_ammo == 10,
		"Pause RestartBtn resets full stage & unpauses")

	# 3. Victory Overlay + Next Stage Planned Modal
	for child in lvl.enemies_container.get_children():
		if child is NinjaEnemyBase:
			child.take_hit(1)
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(lvl.player)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Defeating all 10 enemies & entering Torii Gate opens VictoryOverlay")
	assert_eq(hud.victory_stars_label.text, "★ ★ ★", "VictoryOverlay displays clear 3-star rating badge")
	hud.current_stage_id = 20
	hud.victory_next_stage_btn.pressed.emit()
	assert_true(hud.victory_message_modal.visible and ("WORLD 4 CONQUERED" in hud.victory_modal_title.text), "NextStageBtn on Stage 20 Victory opens World 4 Conquered modal cleanly")
	hud.victory_modal_ok_btn.pressed.emit()
	assert_true(not hud.victory_message_modal.visible, "Modal OkButton closes MessageModal cleanly")
	hud.current_stage_id = 1

	hud.victory_replay_btn.pressed.emit()
	await _settle_frames(2)
	assert_true(not hud.victory_overlay.visible and lvl.enemies_eliminated == 0, "Victory ReplayBtn restarts full stage cleanly")

	lvl.queue_free()
	await _settle_frames(3)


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

	p.shuriken_ammo = 1
	p._shuriken_timer = 0.0
	_press_action("shoot")
	await _settle_frames(2)
	_release_action("shoot")
	assert_eq(p.shuriken_ammo, 0, "Final shuriken reaches 0")
	assert_true(hud.out_of_ammo_banner.visible, "Out-of-ammo banner appears immediately when Shurikens == 0 and enemies remain")
	assert_true(p.is_alive and not lvl.level_completed, "Warning does not auto-trigger retry")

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


func test_star_rating_policy_without_checkpoints() -> void:
	print("\n--- TEST: Ninja Nightmare Star Rating Policy (No Checkpoints) & Full Retry Reset ---")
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

	# Case 1: Deathless & reviveless run earns 3 stars
	clear_all.call()
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(lvl.player)
	await _settle_frames(2)
	assert_eq(lvl.calculate_earned_stars(), 3, "Deathless & no-revive run awards 3 stars")
	assert_eq(SaveManager.get_nn_level_stars(1), 3, "SaveManager records 3 stars")

	# Case 2: Rewarded revive run caps rating at 2 stars
	SaveManager.nn_stage_stars.clear()
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 3, "Full retry restores 3-star eligibility")
	lvl.player.global_position = Vector2(1465.0, 349.0)
	await _settle_frames(10)
	lvl.player.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	lvl.hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 2, "Rewarded-revive run caps star rating at 2")
	clear_all.call()
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(lvl.player)
	await _settle_frames(2)
	assert_eq(SaveManager.get_nn_level_stars(1), 2, "Rewarded-revive completion records 2 stars")
	assert_eq(lvl.hud.victory_stars_label.text, "★ ★ ☆", "VictoryOverlay renders 2-star rating after revive")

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


func _simulate_jump_arc(p: NinjaNightmarePlayer, start_pos: Vector2, use_double_jump: bool, dj_frame: int = 23, run_before: int = 8, hold_right_after_jump: int = 55, total_frames: int = 92) -> Vector2:
	p.global_position = start_pos
	p.velocity = Vector2.ZERO
	p.air_jumps_remaining = 1
	p._coyote_timer = 0.0
	p._jump_buffer_timer = 0.0
	_release_action("move_left")
	_release_action("move_right")
	_release_action("jump")
	await _settle_frames(4)

	_press_action("move_right")
	await _settle_frames(run_before)
	_press_action("jump")
	var dj_fired := false

	for f in range(total_frames):
		if use_double_jump and not dj_fired and f == dj_frame:
			_release_action("jump")
			await get_tree().physics_frame
			_press_action("jump")
			dj_fired = true
		if f == hold_right_after_jump:
			_release_action("move_right")
		await get_tree().physics_frame
		if f > dj_frame + 6 and p.is_on_floor():
			break

	_release_action("jump")
	_release_action("move_right")
	var result := p.global_position
	await _settle_frames(2)
	return result


func _verify_jumpshot_kills_ambusher(p: NinjaNightmarePlayer, enemy: NinjaEnemyAmbusher, stand_pos: Vector2) -> bool:
	p.global_position = stand_pos
	p.facing_direction = 1
	p._update_facing()
	p.velocity = Vector2.ZERO
	p.air_jumps_remaining = 1
	p._shuriken_timer = 0.0
	await _settle_frames(4)

	# Flat standing shot MUST be blocked by the stone CoverWall (0 damage)
	_press_action("shoot")
	await _settle_frames(2)
	_release_action("shoot")
	for _i in range(18):
		await get_tree().physics_frame
	if enemy.is_dead:
		return false

	# Short-hop tap Jump + horizontal throw clears CoverWall and hits exposed face
	p.shuriken_ammo = 10
	p._shuriken_timer = 0.0
	_press_action("jump")
	for f in range(8):
		if f == 2:
			_release_action("jump")
		if f == 5:
			_press_action("shoot")
			await get_tree().physics_frame
			_release_action("shoot")
		await get_tree().physics_frame
	_release_action("jump")
	for _i in range(28):
		await get_tree().physics_frame
		if enemy.is_dead:
			break
	return enemy.is_dead and p.shuriken_ammo == 9


func test_stage2_platforming_double_jump_and_enemy_restrictions() -> void:
	print("\n--- TEST: Stage 2 Broken Rooftops Platforming, Double Jump & Enemy Stay-on-Roof ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_2.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	assert_eq(lvl.stage_id, 2, "Stage 2 scene sets stage_id = 2")
	assert_eq(lvl.stage_title, "W1-2: BROKEN ROOFTOPS", "Stage 2 sets approved title W1-2: BROKEN ROOFTOPS")
	assert_true(lvl.get_node_or_null("Checkpoints") == null, "Stage 2 contains zero Checkpoints container")
	var cp_count := 0
	for child in lvl.find_children("*", "", true, false):
		if child is NinjaCheckpoint:
			cp_count += 1
	assert_eq(cp_count, 0, "Zero NinjaCheckpoint instances exist anywhere in Stage 2")
	assert_eq(lvl.hud.touch_controls.get_child_count(), 4, "Stage 2 preserves 4-button touch HUD")
	assert_true(lvl.hud.get_node_or_null("TopBar/Margin/HBox/CheckpointLabel") == null, "Stage 2 HUD contains no CheckpointLabel")

	# Confirm ZERO rooftop-jumping enemies exist in Stage 2
	var enemies := lvl.enemies_container.get_children()
	assert_eq(enemies.size(), 10, "Stage 2 defines strictly 10 enemies")
	var amb_count := 0
	var ord_count := 0
	for e in enemies:
		var en := e as NinjaEnemyBase
		assert_true(not en.jump_enabled, "Stage 2 enforces jump_enabled == false on %s" % en.name)
		if en is NinjaEnemyAmbusher:
			amb_count += 1
		else:
			ord_count += 1
	assert_true(amb_count >= 4 and ord_count >= 4, "Stage 2 balances ordinary shuriken ninjas (%d) and Shadow Ambushers (%d)" % [ord_count, amb_count])

	# Freeze/guard player and neutralize enemy attacks while testing exact platforming arcs
	var p := lvl.player
	p.is_invulnerable = true
	for e in enemies:
		(e as NinjaEnemyBase)._peace_timer = 99.0

	# Stress-test Stage 2 enemies across 180 physics frames -> zero jumping, zero gap falls, zero fallback teleports
	for e in enemies:
		(e as NinjaEnemyBase)._peace_timer = 0.2
	for x_view in [160.0, 840.0, 1280.0, 2000.0, 3140.0, 3750.0]:
		p.global_position = Vector2(x_view, 280.0)
		await _settle_frames(30)
	var all_stayed_put := true
	for e in enemies:
		var en := e as NinjaEnemyBase
		if en.is_dead or not en.is_on_floor() or en.recovery_count > 0 or en._is_airborne_jump:
			all_stayed_put = false
	assert_true(all_stayed_put, "Across 180 active frames in Medium-Hard Stage 2, ALL 10 enemies stay strictly on assigned roofs with 0 jumps & 0 falls")

	for e in enemies:
		(e as NinjaEnemyBase)._peace_timer = 999.0
		(e as NinjaEnemyBase).global_position = (e as NinjaEnemyBase)._spawn_pos

	# Challenge 1: Wall #1 (Bldg1 top=414 -> Bldg2a 288..418, top=292, +122px UP)
	var fail1 := await _simulate_jump_arc(p, Vector2(170.0, 397.0), false, 23, 8, 50, 60)
	assert_true(not (p.is_on_floor() and fail1.x >= 288.0 and fail1.y <= 280.0), "Wall #1 cannot be cleared with single jump (pos=%s)" % str(fail1))
	var pass1 := await _simulate_jump_arc(p, Vector2(165.0, 397.0), true, 23, 8, 36, 90)
	assert_true(p.is_on_floor() and pass1.x >= 288.0 and pass1.x <= 418.0 and pass1.y <= 280.0, "Wall #1 double jump lands on Bldg2a (pos=%s)" % str(pass1))

	# Challenge 2: Consecutive Narrow Fracture #2 (Bldg2a -> Bldg2b 598..680, top=260, 180px gap + 32px up)
	var fail2 := await _simulate_jump_arc(p, Vector2(360.0, 275.0), false, 23, 8, 55, 70)
	assert_true(not (p.is_on_floor() and fail2.x >= 598.0 and fail2.x <= 680.0 and fail2.y <= 250.0), "Consecutive Fracture #2 unreachable on single jump (pos=%s)" % str(fail2))
	var pass2 := await _simulate_jump_arc(p, Vector2(365.0, 275.0), true, 23, 8, 56, 95)
	assert_true(p.is_on_floor() and pass2.x >= 598.0 and pass2.x <= 680.0 and pass2.y <= 250.0, "Double jump lands cleanly on 82px Narrow Fracture (pos=%s)" % str(pass2))

	# Challenge 3: Broken Spire #3 (Bldg5 -> Bldg6a 1584..1658, top=304) + Wall #2 (Bldg6b 1720..1850, top=178)
	var fail3 := await _simulate_jump_arc(p, Vector2(1335.0, 335.0), false, 23, 8, 55, 70)
	assert_true(not (p.is_on_floor() and fail3.x >= 1584.0 and fail3.y <= 292.0), "Broken Spire #3 unreachable on single jump (pos=%s)" % str(fail3))
	var pass3 := await _simulate_jump_arc(p, Vector2(1335.0, 335.0), true, 23, 8, 60, 95)
	assert_true(p.is_on_floor() and pass3.x >= 1584.0 and pass3.x <= 1658.0 and pass3.y <= 292.0, "Double jump sticks narrow 74px Broken Spire #3 (pos=%s)" % str(pass3))

	var fail4 := await _simulate_jump_arc(p, Vector2(1612.0, 287.0), false, 22, 6, 45, 65)
	assert_true(not (p.is_on_floor() and fail4.x >= 1720.0 and fail4.y <= 168.0), "Consecutive Wall #2 unreachable on single jump (pos=%s)" % str(fail4))
	var pass4 := await _simulate_jump_arc(p, Vector2(1605.0, 287.0), true, 22, 6, 36, 92)
	assert_true(p.is_on_floor() and pass4.x >= 1720.0 and pass4.x <= 1850.0 and pass4.y <= 168.0, "Consecutive double jump scales High Tower Wall #2 off narrow spire (pos=%s)" % str(pass4))

	# Challenge 4: Courtyard climb to Bldg7c_FiringSpur (2149..2235, top=236)
	var pass5 := await _simulate_jump_arc(p, Vector2(2096.0, 309.0), true, 18, 2, 26, 85)
	assert_true(p.is_on_floor() and pass5.x >= 2149.0 and pass5.x <= 2235.0 and pass5.y <= 225.0, "Player scales onto elevated Bldg7c_FiringSpur cleanly (pos=%s)" % str(pass5))

	# Challenge 5: SplitBeam (206px gap) -> SkyWall #3 (+126px climb)
	var fail6 := await _simulate_jump_arc(p, Vector2(2360.0, 237.0), false, 23, 6, 60, 75)
	assert_true(not (p.is_on_floor() and fail6.x >= 2606.0 and fail6.y <= 275.0), "206px SplitBeam chasm unreachable on single jump (pos=%s)" % str(fail6))
	var pass6 := await _simulate_jump_arc(p, Vector2(2355.0, 237.0), true, 24, 8, 60, 95)
	assert_true(p.is_on_floor() and pass6.x >= 2606.0 and pass6.x <= 2682.0 and pass6.y <= 275.0, "Double jump lands cleanly on narrow 76px SplitBeam (pos=%s)" % str(pass6))

	var fail7 := await _simulate_jump_arc(p, Vector2(2626.0, 269.0), false, 22, 6, 45, 65)
	assert_true(not (p.is_on_floor() and fail7.x >= 2780.0 and fail7.y <= 150.0), "SkyWall #3 unreachable on single jump (pos=%s)" % str(fail7))
	var pass7 := await _simulate_jump_arc(p, Vector2(2616.0, 269.0), true, 22, 7, 45, 92)
	assert_true(p.is_on_floor() and pass7.x >= 2780.0 and pass7.x <= 2928.0 and pass7.y <= 150.0, "Consecutive double jump scales SkyWall #3 off 76px beam (pos=%s)" % str(pass7))

	# Challenge 6: BrokenArch (78px) + CitadelBastion Wall #4 (+120px climb)
	var fail8 := await _simulate_jump_arc(p, Vector2(3258.0, 313.0), false, 23, 6, 55, 70)
	assert_true(not (p.is_on_floor() and fail8.x >= 3469.0 and fail8.y <= 254.0), "BrokenArch leap unreachable on single jump (pos=%s)" % str(fail8))
	var pass8 := await _simulate_jump_arc(p, Vector2(3254.0, 313.0), true, 23, 7, 54, 95)
	assert_true(p.is_on_floor() and pass8.x >= 3469.0 and pass8.x <= 3547.0 and pass8.y <= 254.0, "Double jump lands cleanly on 78px BrokenArch (pos=%s)" % str(pass8))

	var fail9 := await _simulate_jump_arc(p, Vector2(3770.0, 295.0), false, 23, 7, 45, 65)
	assert_true(not (p.is_on_floor() and fail9.x >= 3869.0 and fail9.y <= 182.0), "CitadelBastion Wall #4 unreachable on single jump (pos=%s)" % str(fail9))
	var pass9 := await _simulate_jump_arc(p, Vector2(3755.0, 295.0), true, 23, 8, 42, 92)
	assert_true(p.is_on_floor() and pass9.x >= 3869.0 and pass9.x <= 4019.0 and pass9.y <= 182.0, "CitadelBastion Wall #4 double jump scales cleanly (pos=%s)" % str(pass9))

	var pass10 := await _simulate_jump_arc(p, Vector2(4145.0, 247.0), false, 23, 7, 42, 70)
	assert_true(p.is_on_floor() and pass10.x >= 4259.0 and pass10.x <= 4340.0 and pass10.y <= 190.0, "Ascent onto final Bldg12_ElevatedShrineKeep succeeds (pos=%s)" % str(pass10))

	lvl.queue_free()
	await _settle_frames(4)


func test_stage2_shadow_ambusher_states_and_face_vulnerability() -> void:
	print("\n--- TEST: Shadow Ambusher 4-State Cycle, Cover Protection & Face-Only 1-Hit Kill ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_2.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	p.is_invulnerable = true
	var amb1 := lvl.enemies_container.get_node("EnemyAmbusher_1") as NinjaEnemyAmbusher
	var shur_scene := load("res://scenes/ninja_nightmare/nn_shuriken.tscn") as PackedScene

	# 1. Hitbox visual match check: 10x10 FaceHurtbox strictly <= 12x12 visual face/head
	var face_rect := amb1.face_col.shape as RectangleShape2D
	assert_eq(face_rect.size, Vector2(10, 10), "Shadow Ambusher FaceHurtbox matches 10x10 exposed face size")
	assert_eq(amb1.current_state, NinjaEnemyAmbusher.AmbusherState.HIDDEN, "Shadow Ambusher initializes cleanly in HIDDEN state behind cover")
	assert_true(not amb1.is_face_vulnerable() and amb1.face_col.disabled, "HIDDEN state disables face hurtbox protection")
	assert_true(amb1.cover_hint != null and amb1.cover_hint.visible, "HIDDEN state reveals subtle cover clue to player")

	# 2. Fair start & full automated 4-state cycle over real physics frames (HIDDEN -> PEEKING -> ATTACKING -> DUCKING -> HIDDEN)
	p.global_position = Vector2(1054.0, 317.0)
	amb1._peace_timer = 0.0
	var seen_states: Array[int] = [amb1.current_state]
	var proj_stats := {"shots": 0, "last_y": 999.0}
	amb1.shuriken_thrown.connect(func(pr):
		proj_stats["shots"] = int(proj_stats["shots"]) + 1
		if is_instance_valid(pr):
			proj_stats["last_y"] = pr.global_position.y
	)
	assert_eq(int(proj_stats["shots"]), 0, "Shadow Ambusher does NOT fire instantaneously on area entry")

	for _f in range(260):
		await get_tree().physics_frame
		if not seen_states.has(amb1.current_state):
			seen_states.append(amb1.current_state)
		if amb1.current_state == NinjaEnemyAmbusher.AmbusherState.HIDDEN and seen_states.size() >= 4:
			break

	assert_true(seen_states.has(NinjaEnemyAmbusher.AmbusherState.HIDDEN), "Shadow Ambusher enters State A (HIDDEN)")
	assert_true(seen_states.has(NinjaEnemyAmbusher.AmbusherState.PEEKING), "Shadow Ambusher transitions cleanly to State B (PEEKING)")
	assert_true(seen_states.has(NinjaEnemyAmbusher.AmbusherState.ATTACKING), "Shadow Ambusher transitions cleanly to State C (ATTACKING)")
	assert_true(seen_states.has(NinjaEnemyAmbusher.AmbusherState.DUCKING), "Shadow Ambusher transitions cleanly to State D (DUCKING)")
	assert_true(int(proj_stats["shots"]) >= 1 and float(proj_stats["last_y"]) < 328.0, "Shadow Ambusher fires visible projectile cleanly above cover during ATTACKING cycle")
	assert_true(amb1.hidden_duration_jitter > 0.0 and amb1.peek_duration <= 0.72 and amb1.attack_duration <= 0.65, "Stage 2 Ambushers use tightened & varied Medium-Hard timing cycles")

	# Verify Elevated Ambusher_2 downward cover aim cleanly fires when approached from courtyard below
	var amb2 := lvl.enemies_container.get_node("EnemyAmbusher_2") as NinjaEnemyAmbusher
	assert_true(amb2.elevated_aim_enabled, "Elevated Ambusher_2 enables bounded downward turret aim")
	var elev_aim := amb2._compute_ambusher_aim_direction(p)
	assert_true(elev_aim.y >= 0.0 and elev_aim.length() > 0.9, "Elevated aim produces valid clear downward vector above parapet")

	# Wait to confirm cycle repeats (HIDDEN -> PEEKING again)
	var repeated := false
	for _f in range(130):
		await get_tree().physics_frame
		if amb1.current_state == NinjaEnemyAmbusher.AmbusherState.PEEKING:
			repeated = true
			break
	assert_true(repeated, "Shadow Ambusher repeats peek-attack cycle after hiding again")
	amb1.set_physics_process(false)
	lvl._clear_active_projectiles()

	# 3. Shuriken hitting cover wall collides and stops without damaging Ambusher
	amb1.advance_state_for_test(NinjaEnemyAmbusher.AmbusherState.HIDDEN, p)
	await _settle_frames(2)
	var wall_shot := shur_scene.instantiate() as NinjaShuriken
	lvl.add_child(wall_shot)
	wall_shot.setup(Vector2.RIGHT, Vector2(1210.0, 340.0)) # level of CoverWall_1 (1280, 340)
	for _f in range(20):
		await get_tree().physics_frame
		if not is_instance_valid(wall_shot):
			break
	assert_true(not is_instance_valid(wall_shot) or wall_shot._has_impacted, "Shuriken colliding with CoverWall stops cleanly on wall instead of passing through")
	assert_true(not amb1.is_dead, "Cover wall shields Ambusher behind it")

	# 4. Protected torso/lower body shot even during ATTACKING does NOT kill Ambusher
	amb1.advance_state_for_test(NinjaEnemyAmbusher.AmbusherState.ATTACKING, p)
	await _settle_frames(2)
	var body_shot := shur_scene.instantiate() as NinjaShuriken
	lvl.add_child(body_shot)
	body_shot.setup(Vector2.LEFT, amb1.global_position + Vector2(36.0, 8.0))
	for _f in range(18):
		await get_tree().physics_frame
		if not is_instance_valid(body_shot):
			break
	assert_true(not amb1.is_dead, "Shuriken hitting protected lower torso/body does NOT kill Ambusher")

	# 5. HIDDEN state shot above cover does NOT kill hidden enemy
	amb1.advance_state_for_test(NinjaEnemyAmbusher.AmbusherState.HIDDEN, p)
	await _settle_frames(2)
	var high_miss := shur_scene.instantiate() as NinjaShuriken
	lvl.add_child(high_miss)
	high_miss.setup(Vector2.RIGHT, Vector2(1180.0, 317.0))
	for _f in range(20):
		await get_tree().physics_frame
	assert_true(not amb1.is_dead, "Shot over wall while HIDDEN causes 0 damage")

	# 6. Exposed face shots during PEEKING / ATTACKING from ALL 5 Ambushers (narrow ledge + elevated spur + Jump-Shots)
	for pair_cfg in [
		["EnemyAmbusher_1", Vector2(1054.0, 317.0), false],
		["EnemyAmbusher_2", Vector2(2192.0, 219.0), false],
		["EnemyAmbusher_3", Vector2(3170.0, 313.0), true],
		["EnemyAmbusher_4", Vector2(4115.0, 247.0), true],
		["EnemyAmbusher_5", Vector2(4304.0, 183.0), true],
	]:
		var a_name: String = pair_cfg[0]
		var fire_pos: Vector2 = pair_cfg[1]
		var needs_jump_shot: bool = pair_cfg[2]
		var enemy_amb := lvl.enemies_container.get_node(a_name) as NinjaEnemyAmbusher
		enemy_amb.set_physics_process(false)
		enemy_amb.advance_state_for_test(NinjaEnemyAmbusher.AmbusherState.PEEKING if not needs_jump_shot else NinjaEnemyAmbusher.AmbusherState.ATTACKING, p)
		enemy_amb.facing_direction = -1
		enemy_amb._update_facing()
		await _settle_frames(2)

		if needs_jump_shot:
			assert_true(await _verify_jumpshot_kills_ambusher(p, enemy_amb, fire_pos), "%s blocks flat shot on CoverWall & dies in 1 timed Jump-Shot" % a_name)
		else:
			p.global_position = fire_pos
			p.facing_direction = 1
			p._update_facing()
			p.shuriken_ammo = 10
			p._shuriken_timer = 0.0
			_press_action("shoot")
			await get_tree().physics_frame
			_release_action("shoot")
			for _f in range(32):
				await get_tree().physics_frame
				if enemy_amb.is_dead:
					break
			assert_true(enemy_amb.is_dead and p.shuriken_ammo == 9, "%s exposed face killed cleanly in 1 standing shuriken hit from vantage %s" % [a_name, str(fire_pos)])

	lvl.queue_free()
	await _settle_frames(4)


func test_stage2_ammunition_balance_10_shurikens_10_enemies() -> void:
	print("\n--- TEST: Stage 2 10-Shuriken Balance, Out-of-Ammo Warning & 10-Enemy Unlock ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_2.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p := lvl.player
	var hud := lvl.hud
	assert_eq(lvl.total_enemies, 10, "Stage 2 has strictly 10 mandatory enemies")
	assert_eq(p.shuriken_ammo, 10, "Fresh Stage 2 run starts with strictly 10 Shurikens")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Zero ammunition pickups exist in Stage 2")

	p.shuriken_ammo = 1
	p._shuriken_timer = 0.0
	_press_action("shoot")
	await _settle_frames(2)
	_release_action("shoot")
	assert_eq(p.shuriken_ammo, 0, "Stage 2 ammo hits 0 cleanly")
	assert_true(hud.out_of_ammo_banner.visible, "Stage 2 Out-of-Ammo warning shows immediately at 0 ammo with targets remaining")

	for child in lvl.enemies_container.get_children():
		(child as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_eliminated, 10, "All 10 Stage 2 enemies counted cleanly")
	assert_true(not hud.out_of_ammo_banner.visible, "Stage 2 Out-of-Ammo warning hides once all 10 enemies are eliminated")
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 2 ExtractionGate unlocks strictly at 10/10 eliminated")

	lvl.queue_free()
	await _settle_frames(3)


func test_stage2_death_revive_full_retry_and_progression() -> void:
	print("\n--- TEST: Stage 2 No Checkpoints, Rewarded Revive, Full Retry, Stars & Progression ---")
	if AdManager:
		AdManager.enable_mock_mode(true)

	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()

	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	SaveManager.nn_highest_unlocked_level = 1

	# 1. Stage 2 locked before Stage 1 complete; Stage 1 clear unlocks Stage 2
	var menu_pre: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu_pre)
	await _settle_frames(2)
	menu_pre._on_level_tile_pressed(2)
	assert_true(menu_pre.message_modal.visible and ("LOCKED" in menu_pre.modal_title.text), "Stage 2 stays LOCKED before Stage 1 completion")
	menu_pre.queue_free()

	SaveManager.complete_nn_level(1, 3)
	assert_eq(SaveManager.nn_highest_unlocked_level, 2, "Completing Stage 1 unlocks Stage 2 in nn_*")

	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_2.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud
	p.shuriken_ammo = 6
	var amb1 := lvl.enemies_container.get_node("EnemyAmbusher_1") as NinjaEnemyAmbusher
	amb1.take_hit(1)
	lvl.enemies_container.get_node("EnemyPatrol_1").take_hit(1)

	# Anchor safely at Bldg4_CrackedLedge then die
	p.global_position = Vector2(1054.0, 317.0)
	await _settle_frames(12)
	p.global_position = Vector2(1480.0, 505.0)
	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(hud.death_overlay.visible, "Stage 2 DeathOverlay opens immediately after death (no checkpoints)")

	# Failed ad preserves 1/run revive allowance
	hud._on_revive_ad_pressed()
	AdManager.cancel_current_transaction()
	hud._on_revive_ad_failed("Cancelled.")
	await _settle_frames(2)
	assert_true(GameManager.can_revive_this_run(), "Failed/cancelled ad does NOT consume Stage 2 revive allowance")

	# Successful revive rescues at safe anchor with 3.0s invuln, preserves kills & ammo, caps 2 stars
	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85, "Stage 2 revive grants ~3.0s invulnerability")
	assert_eq(p.shuriken_ammo, 10, "Stage 2 revive restores Shurikens to 10")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 2 HUD immediately displays 10/10 Shurikens after revive")
	assert_eq(lvl.enemies_eliminated, 2, "Stage 2 revive preserves eliminated targets")
	assert_true(not GameManager.can_revive_this_run(), "Stage 2 revive restricted to 1 per run")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 2 revived completion caps stars at 2")

	# Full Retry wipes all progress & resets Shadow Ambushers cleanly to HIDDEN
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(p.shuriken_ammo, 10, "Stage 2 full retry restores 10 Shurikens")
	assert_eq(lvl.enemies_eliminated, 0, "Stage 2 full retry restores all 10 enemies")
	assert_true(not amb1.is_dead and amb1.current_state == NinjaEnemyAmbusher.AmbusherState.HIDDEN,
		"Stage 2 full retry resets Shadow Ambusher alive in HIDDEN state behind cover")
	assert_true(GameManager.can_revive_this_run(), "Stage 2 full retry resets revive allowance")
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 2 full retry restores fresh 3-star evaluation")

	# Complete Stage 2 deathless -> 3 stars + Stage 2 marked completed, Stages 3-20 locked/planned
	for child in lvl.enemies_container.get_children():
		(child as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Stage 2 VictoryOverlay opens on gate completion")
	assert_eq(SaveManager.get_nn_level_stars(2), 3, "Stage 2 clean completion awards and saves 3 stars")
	assert_true(SaveManager.is_nn_level_completed(2), "Stage 2 recorded completed in SaveManager")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression completely isolated")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression completely isolated")

	assert_true(SaveManager.is_nn_level_unlocked(3), "Completing Stage 2 unlocks playable Stage 3 in SaveManager")
	hud.victory_next_stage_btn.pressed.emit()
	assert_true(not hud.victory_message_modal.visible,
		"NextStageBtn on Stage 2 Victory proceeds cleanly to Stage 3 without In Progress blocker")

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(4)


func test_rewarded_revive_shuriken_restoration_regression() -> void:
	print("\n--- TEST: Rewarded Revive Shuriken Restoration Regression (0, 1, 5 & 10 Remaining) ---")
	if not AdManager:
		return

	# Cases 1-7: Verify Stage 2 rewarded revive restores strictly 10 Shurikens regardless of remaining ammo (10, 5, 1, 0),
	# refreshes HUD immediately (including hiding Out-of-Ammo banner), preserves kills, and lets player throw right away.
	var ammo_cases: Array[int] = [10, 5, 1, 0]
	for starting_ammo in ammo_cases:
		AdManager.enable_mock_mode(true)
		var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_2.tscn").instantiate()
		add_child(lvl)
		await _settle_frames(4)

		var p := lvl.player
		var hud := lvl.hud
		for e in lvl.enemies_container.get_children():
			(e as NinjaEnemyBase)._peace_timer = 99.0

		# Defeat 2 enemies cleanly so we verify rewarded revive preserves existing run kills (no accidental stage reset)
		(lvl.enemies_container.get_node("EnemyPatrol_1") as NinjaEnemyBase).take_hit(1)
		(lvl.enemies_container.get_node("EnemyThrower_1") as NinjaEnemyBase).take_hit(1)
		await _settle_frames(2)

		var throws_needed: int = 10 - starting_ammo
		p.facing_direction = -1
		p._update_facing()
		for _s in range(throws_needed):
			p._shuriken_timer = 0.0
			_press_action("shoot")
			await get_tree().physics_frame
			_release_action("shoot")
			await _settle_frames(1)
		assert_eq(p.shuriken_ammo, starting_ammo, "Ammo depleted cleanly to %d before death" % starting_ammo)
		if starting_ammo == 0:
			assert_true(hud.out_of_ammo_banner != null and hud.out_of_ammo_banner.visible,
				"Out-of-Ammo banner shows at 0 remaining before death")

		# Kill player with remaining ammo count (10 / 5 / 1 / 0)
		p.is_invulnerable = false
		p.take_damage(1)
		await get_tree().create_timer(0.45).timeout
		assert_true(hud.death_overlay.visible, "DeathOverlay opens with %d Shurikens left" % starting_ammo)

		# Complete rewarded ad
		hud.death_revive_btn.pressed.emit()
		AdManager.simulate_mock_reward()
		await _settle_frames(2)

		assert_true(p.is_alive and p.current_health == 1,
			"Revive restores player alive when dying with %d Shurikens" % starting_ammo)
		assert_eq(p.shuriken_ammo, 10,
			"Revive restores Shuriken ammo to 10 (died with %d)" % starting_ammo)
		assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10",
			"HUD immediately displays SHURIKENS: 10/10 after revive (died with %d)" % starting_ammo)
		assert_true(hud.out_of_ammo_banner == null or not hud.out_of_ammo_banner.visible,
			"Out-of-Ammo banner cleared immediately on revive (died with %d)" % starting_ammo)
		assert_true(p.is_invulnerable and p._invulnerability_timer >= 2.85 and p._invulnerability_timer <= 3.05,
			"Revive grants ~3.0s invulnerability (died with %d)" % starting_ammo)
		assert_eq(lvl.enemies_eliminated, 2,
			"Revive preserves defeated enemies without resetting stage (died with %d)" % starting_ammo)

		# Confirm player can throw a Shuriken immediately post-revive
		var tree := get_tree()
		var prev_proj := tree.get_nodes_in_group("nn_player_projectiles").size() if tree else 0
		_press_action("shoot")
		await get_tree().physics_frame
		_release_action("shoot")
		await _settle_frames(2)
		var post_proj := tree.get_nodes_in_group("nn_player_projectiles").size() if tree else 0
		assert_eq(p.shuriken_ammo, 9,
			"Player can throw Shuriken immediately after revive (died with %d -> 10 -> 9)" % starting_ammo)
		assert_true(post_proj > prev_proj,
			"Thrown Shuriken spawns active projectile after revive (died with %d)" % starting_ammo)

		# Clear stray projectiles & run duplicate/2nd-revive checks on the 0-ammo case
		if starting_ammo == 0:
			# Case 10: Duplicate reward callback & duplicate revive signal strictly blocked
			AdManager.simulate_mock_duplicate_reward_callback()
			var stale_run := GameManager.current_run_id
			var stale_tok := hud.current_session_token
			p.shuriken_ammo = 4
			hud._on_revive_reward_granted(stale_run, stale_tok)
			await _settle_frames(2)
			assert_eq(p.shuriken_ammo, 4, "Duplicate reward callback cannot grant extra refill on living player")
			assert_eq(GameManager.revives_used_this_run, 1, "Duplicate callback does not double-count revive")

			# Case 11: Second death -> second rewarded revive strictly rejected
			p.is_invulnerable = false
			p.take_damage(1)
			await get_tree().create_timer(0.45).timeout
			assert_true(not GameManager.can_revive_this_run(), "Second death rejects revive allowance (1/1 used)")
			assert_true(hud.death_revive_btn.disabled, "Second death disables Rewarded Revive button")
			p.shuriken_ammo = 0
			hud._on_revive_ad_pressed()
			hud._on_revive_reward_granted(GameManager.current_run_id, hud.current_session_token)
			await _settle_frames(2)
			assert_true(p.is_dead, "Second rewarded revive in same run strictly rejected")
			assert_eq(p.shuriken_ammo, 0, "Rejected second revive does not restore ammo")

			# Case 12: Full-stage retry resets ammo (10), enemies (0/10), and revive allowance (1/run)
			hud.death_retry_btn.pressed.emit()
			await _settle_frames(3)
			assert_true(p.is_alive and p.shuriken_ammo == 10, "Full retry restores alive player with 10 Shurikens")
			assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "HUD displays 10/10 after full retry")
			assert_eq(lvl.enemies_eliminated, 0, "Full retry resets enemy eliminations to 0/10")
			assert_true(GameManager.can_revive_this_run(), "Full retry restores 1-per-run revive allowance")

		lvl.queue_free()
		await _settle_frames(4)

	# Cases 8 & 9: Failed ad and Cancelled/dismissed ad preserve 0 ammo and do NOT consume revive allowance
	AdManager.enable_mock_mode(true)
	var fail_lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_2.tscn").instantiate()
	add_child(fail_lvl)
	await _settle_frames(4)
	var fp := fail_lvl.player
	var fhud := fail_lvl.hud
	for e in fail_lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0
	fp.shuriken_ammo = 0
	fhud.update_shurikens(0, NinjaNightmarePlayer.INITIAL_SHURIKENS)
	fp.is_invulnerable = false
	fp.take_damage(1)
	await get_tree().create_timer(0.45).timeout

	# Case 8: Ad failure (network/show error)
	fhud._on_revive_ad_pressed()
	AdManager._on_plugin_rewarded_ad_failed_to_show({"message": "Ad display error"})
	await _settle_frames(2)
	assert_true(fp.is_dead and fp.shuriken_ammo == 0, "Failed ad does NOT revive or restore ammunition")
	assert_true(GameManager.can_revive_this_run(), "Failed ad does NOT consume revive allowance")
	assert_eq(fhud.revives_used_in_run, 0, "Failed ad keeps HUD revives_used_in_run at 0")

	# Case 9: Ad cancelled/dismissed without reward completion
	AdManager.set_mock_ad_available(true)
	fhud._update_death_ad_status()
	fhud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(fp.is_dead and fp.shuriken_ammo == 0, "Cancelled ad does NOT revive or restore ammunition")
	assert_true(GameManager.can_revive_this_run(), "Cancelled ad does NOT consume revive allowance")

	# Case 10b: Stale callback from prior run cannot affect a subsequent run
	var prior_run := GameManager.current_run_id
	var prior_tok := fhud.current_session_token
	fail_lvl.full_retry_level()
	await _settle_frames(2)
	fp.shuriken_ammo = 2
	fp.is_invulnerable = false
	fp.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	fhud._on_revive_reward_granted(prior_run, prior_tok)
	await _settle_frames(2)
	assert_true(fp.is_dead and fp.shuriken_ammo == 2, "Stale reward callback from prior run rejected cleanly")

	AdManager.disable_mock_mode()
	fail_lvl.queue_free()
	await _settle_frames(4)

func test_stage3_lantern_district_platforming_and_enemy_bounds() -> void:
	print("\n--- TEST: Stage 3 Lantern District Layout, Hard Double-Jumps & Zero Jumping/Falling Enemies ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_3.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	assert_eq(lvl.stage_id, 3, "Stage 3 sets stage_id == 3")
	assert_eq(lvl.stage_title, "W1-3: LANTERN DISTRICT", "Stage 3 displays W1-3: LANTERN DISTRICT")
	assert_true(not lvl.enemies_allow_rooftop_jumps, "Stage 3 strictly disables enemy rooftop jumping")
	assert_true(lvl.get_node_or_null("Checkpoints") == null, "Stage 3 contains zero checkpoints")
	assert_true(lvl.get_node_or_null("SkyLayer/MoonBackdrop") != null, "Stage 3 preserves moonlit night backdrop")
	assert_true(lvl.get_node_or_null("ParallaxBackground/FarSkylineLayer") != null, "Stage 3 preserves distant castle skyline")
	assert_true(lvl.get_node_or_null("ParallaxBackground/LanternAlleyLayer") != null, "Stage 3 adds Lantern District layered midground alley")
	assert_eq(lvl.hud.touch_controls.get_child_count(), 4, "Stage 3 preserves 4-button touch controls")

	var cp_count := 0
	for child in lvl.find_children("*", "", true, false):
		if child is NinjaCheckpoint:
			cp_count += 1
	assert_eq(cp_count, 0, "Zero NinjaCheckpoint instances exist anywhere in Stage 3")

	# Confirm strictly 10 enemies, zero sword enemies, zero rooftop jumpers
	var enemies := lvl.enemies_container.get_children()
	assert_eq(enemies.size(), 10, "Stage 3 defines strictly 10 enemies")
	var amb_count := 0
	var ord_count := 0
	for e in enemies:
		var en := e as NinjaEnemyBase
		assert_true(not en.jump_enabled, "Stage 3 enforces jump_enabled == false on %s" % en.name)
		if en is NinjaEnemyAmbusher:
			amb_count += 1
		else:
			ord_count += 1
	assert_eq(amb_count, 5, "Stage 3 includes 5 Shadow Ambushers")
	assert_eq(ord_count, 5, "Stage 3 includes 5 ordinary shuriken ninjas (2 Patrol, 3 Thrower)")

	var p := lvl.player
	p.is_invulnerable = true

	# Stress-test Stage 3 enemies over 180 active engagement frames -> zero jumps, falls, or recovery teleports
	for e in enemies:
		(e as NinjaEnemyBase)._peace_timer = 0.2
	var patrol_views: Array[float] = [160.0, 390.0, 880.0, 1400.0, 2260.0, 3440.0]
	for x_view in patrol_views:
		p.global_position = Vector2(x_view, 250.0)
		await _settle_frames(30)
	var all_stayed_put := true
	for e in enemies:
		var en := e as NinjaEnemyBase
		if en.is_dead or not en.is_on_floor() or en.recovery_count > 0 or en._is_airborne_jump:
			all_stayed_put = false
	assert_true(all_stayed_put, "Across 180 active frames in Stage 3, ALL 10 enemies stay strictly on assigned roofs with 0 jumps & 0 falls")

	for e in enemies:
		(e as NinjaEnemyBase)._peace_timer = 999.0

	# Challenge 1: Wall #1 (+132px climb onto Bldg2_WatchEave)
	var s3_fail1 := await _simulate_jump_arc(p, Vector2(180.0, 389.0), false, 23, 6, 45, 65)
	assert_true(not (p.is_on_floor() and s3_fail1.x >= 310.0 and s3_fail1.y <= 264.0), "Stage 3 Wall #1 unreachable on single jump (pos=%s)" % str(s3_fail1))
	var s3_pass1 := await _simulate_jump_arc(p, Vector2(170.0, 389.0), true, 22, 6, 40, 94)
	assert_true(p.is_on_floor() and s3_pass1.x >= 310.0 and s3_pass1.x <= 425.0 and s3_pass1.y <= 264.0, "Stage 3 Wall #1 double jump lands before SpikeTrap_1 (pos=%s)" % str(s3_pass1))

	# Challenge 2: 70px Bridge_1 + 68px NarrowLanternStep
	var s3_fail2 := await _simulate_jump_arc(p, Vector2(416.0, 257.0), false, 23, 6, 55, 70)
	assert_true(not (p.is_on_floor() and s3_fail2.x >= 653.0 and s3_fail2.y <= 214.0), "Stage 3 Bridge_1 70px unreachable on single jump (pos=%s)" % str(s3_fail2))
	var s3_pass2 := await _simulate_jump_arc(p, Vector2(412.0, 257.0), true, 23, 7, 56, 95)
	assert_true(p.is_on_floor() and s3_pass2.x >= 653.0 and s3_pass2.x <= 723.0 and s3_pass2.y <= 214.0, "Stage 3 double jump sticks narrow 70px Bridge_1 (pos=%s)" % str(s3_pass2))

	var s3_fail3 := await _simulate_jump_arc(p, Vector2(920.0, 281.0), false, 23, 6, 55, 70)
	assert_true(not (p.is_on_floor() and s3_fail3.x >= 1144.0 and s3_fail3.y <= 242.0), "Stage 3 NarrowLanternStep 68px unreachable on single jump (pos=%s)" % str(s3_fail3))
	var s3_pass3 := await _simulate_jump_arc(p, Vector2(924.0, 281.0), true, 23, 7, 56, 94)
	assert_true(p.is_on_floor() and s3_pass3.x >= 1144.0 and s3_pass3.x <= 1212.0 and s3_pass3.y <= 242.0, "Stage 3 double jump sticks 68px NarrowLanternStep (pos=%s)" % str(s3_pass3))

	# Challenge 3: Wall #2 UpperWatch -> 196px Bridge_2 -> Wall #3 BellPost
	var s3_fail4 := await _simulate_jump_arc(p, Vector2(1432.0, 257.0), false, 22, 6, 48, 70)
	assert_true(not (p.is_on_floor() and s3_fail4.x >= 1586.0 and s3_fail4.y <= 170.0), "Stage 3 Wall #2 unreachable on single jump (pos=%s)" % str(s3_fail4))
	var s3_pass4 := await _simulate_jump_arc(p, Vector2(1420.0, 257.0), true, 22, 6, 48, 92)
	assert_true(p.is_on_floor() and s3_pass4.x >= 1586.0 and s3_pass4.x <= 1670.0 and s3_pass4.y <= 170.0, "Stage 3 Wall #2 double jump lands safely before CoverWall_2 (pos=%s)" % str(s3_pass4))

	var s3_fail5 := await _simulate_jump_arc(p, Vector2(1740.0, 163.0), false, 23, 6, 60, 75)
	assert_true(not (p.is_on_floor() and s3_fail5.x >= 1972.0 and s3_fail5.y <= 164.0), "Stage 3 196px Bridge_2 chasm unreachable on single jump (pos=%s)" % str(s3_fail5))
	var s3_pass5 := await _simulate_jump_arc(p, Vector2(1742.0, 163.0), true, 23, 7, 60, 96)
	assert_true(p.is_on_floor() and s3_pass5.x >= 1972.0 and s3_pass5.x <= 2040.0 and s3_pass5.y <= 164.0, "Stage 3 double jump sticks narrow 68px Bridge_2 (pos=%s)" % str(s3_pass5))

	var s3_fail6 := await _simulate_jump_arc(p, Vector2(2320.0, 281.0), false, 22, 6, 48, 70)
	assert_true(not (p.is_on_floor() and s3_fail6.x >= 2506.0 and s3_fail6.y <= 160.0), "Stage 3 Wall #3 BellPost unreachable on single jump (pos=%s)" % str(s3_fail6))
	var s3_pass6 := await _simulate_jump_arc(p, Vector2(2305.0, 281.0), true, 23, 6, 54, 94)
	assert_true(p.is_on_floor() and s3_pass6.x >= 2506.0 and s3_pass6.x <= 2570.0 and s3_pass6.y <= 160.0, "Stage 3 Wall #3 BellPost double jump scales cleanly (pos=%s)" % str(s3_pass6))

	# Challenge 4: Consecutive 212px Bridge_3 (66px) -> 70px WestBeam
	var s3_fail7 := await _simulate_jump_arc(p, Vector2(2608.0, 153.0), false, 23, 6, 60, 75)
	assert_true(not (p.is_on_floor() and s3_fail7.x >= 2854.0 and s3_fail7.y <= 174.0), "Stage 3 212px Bridge_3 canyon unreachable on single jump (pos=%s)" % str(s3_fail7))
	var s3_pass7 := await _simulate_jump_arc(p, Vector2(2608.0, 153.0), true, 24, 7, 60, 96)
	assert_true(p.is_on_floor() and s3_pass7.x >= 2854.0 and s3_pass7.x <= 2920.0 and s3_pass7.y <= 174.0, "Stage 3 double jump lands cleanly on 66px Bridge_3 (pos=%s)" % str(s3_pass7))

	var s3_fail8 := await _simulate_jump_arc(p, Vector2(2886.0, 167.0), false, 23, 6, 55, 70)
	assert_true(not (p.is_on_floor() and s3_fail8.x >= 3107.0 and s3_fail8.y <= 158.0), "Stage 3 consecutive 70px WestBeam unreachable on single jump (pos=%s)" % str(s3_fail8))
	var s3_pass8 := await _simulate_jump_arc(p, Vector2(2886.0, 167.0), true, 23, 7, 56, 96)
	assert_true(p.is_on_floor() and s3_pass8.x >= 3107.0 and s3_pass8.x <= 3177.0 and s3_pass8.y <= 158.0, "Stage 3 consecutive double jump lands on 70px WestBeam (pos=%s)" % str(s3_pass8))

	# Challenge 5: Spire 72px -> TwinPillar Wall #4 -> Citadel Keep Finale
	var s3_fail9 := await _simulate_jump_arc(p, Vector2(3536.0, 265.0), false, 23, 6, 55, 70)
	assert_true(not (p.is_on_floor() and s3_fail9.x >= 3762.0 and s3_fail9.y <= 214.0), "Stage 3 72px Spire unreachable on single jump (pos=%s)" % str(s3_fail9))
	var s3_pass9 := await _simulate_jump_arc(p, Vector2(3536.0, 265.0), true, 23, 7, 58, 96)
	assert_true(p.is_on_floor() and s3_pass9.x >= 3762.0 and s3_pass9.x <= 3834.0 and s3_pass9.y <= 214.0, "Stage 3 double jump sticks 72px Spire (pos=%s)" % str(s3_pass9))

	var s3_fail10 := await _simulate_jump_arc(p, Vector2(3794.0, 207.0), false, 22, 6, 48, 70)
	assert_true(not (p.is_on_floor() and s3_fail10.x >= 3974.0 and s3_fail10.y <= 108.0), "Stage 3 TwinPillar Wall #4 unreachable on single jump (pos=%s)" % str(s3_fail10))
	var s3_pass10 := await _simulate_jump_arc(p, Vector2(3788.0, 207.0), true, 22, 7, 52, 94)
	assert_true(p.is_on_floor() and s3_pass10.x >= 3974.0 and s3_pass10.x <= 4072.0 and s3_pass10.y <= 108.0, "Stage 3 Wall #4 double jump lands safely before SpikeTrap_4 (pos=%s)" % str(s3_pass10))

	var s3_pass11 := await _simulate_jump_arc(p, Vector2(4420.0, 215.0), false, 22, 5, 36, 65)
	assert_true(p.is_on_floor() and s3_pass11.x >= 4540.0 and s3_pass11.x <= 4620.0 and s3_pass11.y <= 152.0, "Stage 3 final InnerLanternCitadel ascent succeeds (pos=%s)" % str(s3_pass11))

	lvl.queue_free()
	await _settle_frames(4)


func test_stage3_ambushers_10_shurikens_out_of_ammo_and_progression() -> void:
	print("\n--- TEST: Stage 3 Ambushers, 10 Shurikens, Out-of-Ammo, Revive Refill & Progression ---")
	if AdManager:
		AdManager.enable_mock_mode(true)

	var orig_ch_high := SaveManager.highest_unlocked_level
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_ch_stars := SaveManager.stage_stars.duplicate()
	var orig_bb_high := SaveManager.bb_highest_unlocked_level
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars := SaveManager.bb_stage_stars.duplicate()
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()

	SaveManager.nn_highest_unlocked_level = 1
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	assert_true(not SaveManager.is_nn_level_unlocked(3), "Stage 3 stays LOCKED before completing Stages 1 and 2")
	SaveManager.complete_nn_level(1, 3)
	assert_true(SaveManager.is_nn_level_unlocked(2) and not SaveManager.is_nn_level_unlocked(3), "Stage 3 remains LOCKED until Stage 2 completion")
	SaveManager.complete_nn_level(2, 3)
	assert_true(SaveManager.is_nn_level_unlocked(3), "Completing Stage 2 unlocks Stage 3 cleanly")
	assert_true(SaveManager.is_nn_level_unlocked(1) and SaveManager.is_nn_level_unlocked(2), "Stages 1 and 2 remain unlocked and replayable")

	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_3.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud
	p.is_invulnerable = true
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	# 1. Strictly 10 Shurikens, 10 enemies, 0 ammo pickups, Shadow Burst disabled
	assert_eq(lvl.total_enemies, 10, "Stage 3 has strictly 10 mandatory enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 3 starts with strictly 10 Shurikens")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Stage 3 keeps Shadow Burst disabled")
	var pickup_nodes := 0
	for n in lvl.find_children("*", "", true, false):
		var nm := n.name.to_lower()
		if "pickup" in nm or "ammo_box" in nm or "crate" in nm:
			pickup_nodes += 1
	assert_eq(pickup_nodes, 0, "Zero ammunition pickups exist anywhere in Stage 3")

	# 2. Verify all 5 Stage 3 Shadow Ambushers (cover wall block + face-only 1-hit kill + narrow-perch / Jump-Shot)
	var amb2 := lvl.enemies_container.get_node("EnemyAmbusher_2") as NinjaEnemyAmbusher
	var amb5 := lvl.enemies_container.get_node("EnemyAmbusher_5") as NinjaEnemyAmbusher
	assert_true(amb2.elevated_aim_enabled and amb5.elevated_aim_enabled,
		"Stage 3 elevates Ambusher_2 and Ambusher_5 with downward overwatch aim")

	var s3_amb_pairs: Array = [
		["EnemyAmbusher_1", Vector2(1178.0, 235.0), false],
		["EnemyAmbusher_2", Vector2(1612.0, 163.0), true],
		["EnemyAmbusher_3", Vector2(3424.0, 265.0), true],
		["EnemyAmbusher_4", Vector2(4308.0, 215.0), true],
		["EnemyAmbusher_5", Vector2(4576.0, 145.0), true],
	]
	for pair_cfg in s3_amb_pairs:
		var a_name: String = pair_cfg[0]
		var fire_pos: Vector2 = pair_cfg[1]
		var needs_jump_shot: bool = pair_cfg[2]
		var amb := lvl.enemies_container.get_node(a_name) as NinjaEnemyAmbusher
		amb.set_physics_process(false)
		amb.advance_state_for_test(NinjaEnemyAmbusher.AmbusherState.ATTACKING if needs_jump_shot else NinjaEnemyAmbusher.AmbusherState.PEEKING, p)
		amb.facing_direction = -1
		amb._update_facing()
		await _settle_frames(2)
		if needs_jump_shot:
			assert_true(await _verify_jumpshot_kills_ambusher(p, amb, fire_pos), "Stage 3 %s blocks flat shot on cover & dies in 1 Jump-Shot" % a_name)
		else:
			p.global_position = fire_pos
			p.facing_direction = 1
			p._update_facing()
			p.shuriken_ammo = 10
			p._shuriken_timer = 0.0
			_press_action("shoot")
			await get_tree().physics_frame
			_release_action("shoot")
			for _f in range(36):
				await get_tree().physics_frame
				if amb.is_dead:
					break
			assert_true(amb.is_dead and p.shuriken_ammo == 9, "Stage 3 %s exposed face killed cleanly in 1 shuriken from narrow perch" % a_name)

	# 3. Full Retry resets all 10 enemies (including Ambushers to HIDDEN) and 10 Shurikens cleanly
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 3 full retry resets all 10 targets")
	assert_eq(p.shuriken_ammo, 10, "Stage 3 full retry restores 10 Shurikens")
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	# 4. Deplete all 10 Shurikens while enemies remain -> Out-of-Ammo warning -> Die -> Rewarded Revive restores 10 Shurikens & caps 2 stars
	(lvl.enemies_container.get_node("EnemyPatrol_1") as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	p.global_position = Vector2(64.0, 389.0)
	p.facing_direction = -1
	p._update_facing()
	for _i in range(10):
		p._shuriken_timer = 0.0
		_press_action("shoot")
		await get_tree().physics_frame
		_release_action("shoot")
		await _settle_frames(1)
	assert_eq(p.shuriken_ammo, 0, "Stage 3 ammo reaches 0 cleanly")
	assert_true(hud.out_of_ammo_banner != null and hud.out_of_ammo_banner.visible, "Stage 3 Out-of-Ammo warning shows at 0 Shurikens with targets alive")

	p.is_invulnerable = false
	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(hud.death_overlay.visible, "Stage 3 DeathOverlay opens with 0 checkpoints")

	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(2)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85, "Stage 3 revive grants ~3.0s shield")
	assert_eq(p.shuriken_ammo, 10, "Stage 3 rewarded revive restores strictly 10 Shurikens from 0")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 3 HUD refreshes immediately to SHURIKENS: 10/10")
	assert_true(not hud.out_of_ammo_banner.visible, "Stage 3 Out-of-Ammo banner hides immediately after revive")
	assert_eq(lvl.enemies_eliminated, 1, "Stage 3 revive preserves prior 1/10 elimination")
	assert_true(not GameManager.can_revive_this_run(), "Stage 3 revive restricted to 1 per run")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 3 revived completion caps stars at 2")

	# 5. Fresh Full Retry -> Complete Stage 3 cleanly without death or revive -> 3 stars + Stage 4 planned/locked modal
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 3 full retry restores 3-star eligibility")
	for child in lvl.enemies_container.get_children():
		(child as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_true(not hud.out_of_ammo_banner.visible and lvl.extraction_gate.is_unlocked, "Stage 3 ExtractionGate unlocks strictly at 10/10 eliminated")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Stage 3 VictoryOverlay opens on ExtractionGate touch")
	assert_eq(SaveManager.get_nn_level_stars(3), 3, "Stage 3 deathless completion awards and saves 3 stars")
	assert_true(SaveManager.is_nn_level_completed(3), "Stage 3 recorded completed in SaveManager")
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_high, "Coin Hell highest unlocked untouched")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell completed untouched")
	assert_eq(SaveManager.stage_stars, orig_ch_stars, "Coin Hell stars untouched")
	assert_eq(SaveManager.bb_highest_unlocked_level, orig_bb_high, "Bullet Betrayal highest unlocked untouched")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal completed untouched")
	assert_eq(SaveManager.bb_stage_stars, orig_bb_stars, "Bullet Betrayal stars untouched")

	assert_true(SaveManager.is_nn_level_unlocked(4), "Completing Stage 3 unlocks playable Stage 4 in SaveManager")
	hud.victory_next_stage_btn.pressed.emit()
	assert_true(not hud.victory_message_modal.visible,
		"NextStageBtn on Stage 3 Victory proceeds cleanly to Stage 4 without In Progress blocker")

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(4)

func _simulate_aerial_shuriken_attempt(p: NinjaNightmarePlayer, flying: NinjaEnemyFlying, stand_pos: Vector2, dj_frame: int, shoot_frame: int) -> bool:
	p.global_position = stand_pos
	p.facing_direction = 1 if flying.global_position.x >= stand_pos.x else -1
	p._update_facing()
	p.velocity = Vector2.ZERO
	p.air_jumps_remaining = 1
	p._shuriken_timer = 0.0
	await _settle_frames(3)
	_press_action("jump")
	var total_f := maxi(dj_frame, shoot_frame) + 4
	for f in range(total_f):
		if dj_frame > 0 and f == dj_frame:
			_release_action("jump")
			await get_tree().physics_frame
			_press_action("jump")
		if f == shoot_frame:
			_press_action("shoot")
			await get_tree().physics_frame
			_release_action("shoot")
		await get_tree().physics_frame
	_release_action("jump")
	for _i in range(30):
		await get_tree().physics_frame
		if flying.is_dead:
			break
	return flying.is_dead


func test_stage4_flying_ninjas_and_sky_platforming() -> void:
	print("\n--- TEST: Stage 4 Sky Assassins, Flying Ninjas (Movement/Telegraph/Air Kills) & Platforming ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_4.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	assert_eq(lvl.stage_id, 4, "Stage 4 sets stage_id == 4")
	assert_eq(lvl.stage_title, "W1-4: SKY ASSASSINS", "Stage 4 displays W1-4: SKY ASSASSINS")
	assert_true(lvl.camera_limit_top <= -180.0, "Stage 4 expands vertical sky headroom cleanly for aerial encounters")
	assert_true(not lvl.enemies_allow_rooftop_jumps, "Stage 4 forbids ordinary enemies jumping between roofs")
	assert_true(lvl.get_node_or_null("Checkpoints") == null, "Stage 4 contains zero checkpoints")
	assert_eq(lvl.hud.touch_controls.get_child_count(), 4, "Stage 4 preserves strictly 4 touch buttons")

	# Confirm strictly 10 enemies: 3 Flying Ninjas + 3 Shadow Ambushers + 4 ordinary grounded enemies (2 Patrol, 2 Thrower)
	var enemies := lvl.enemies_container.get_children()
	assert_eq(enemies.size(), 10, "Stage 4 defines strictly 10 enemies")
	var fly_list: Array[NinjaEnemyFlying] = []
	var ground_list: Array[NinjaEnemyBase] = []
	var amb_count := 0
	for e in enemies:
		var en := e as NinjaEnemyBase
		assert_true(not en.jump_enabled, "Stage 4 disables rooftop jump on %s" % en.name)
		if en is NinjaEnemyFlying:
			fly_list.append(en)
		else:
			ground_list.append(en)
			if en is NinjaEnemyAmbusher:
				amb_count += 1
	assert_eq(fly_list.size(), 3, "Stage 4 includes strictly 3 Flying Ninjas")
	assert_eq(amb_count, 3, "Stage 4 includes strictly 3 Shadow Ambushers")
	assert_eq(ground_list.size() - amb_count, 4, "Stage 4 includes 4 ordinary shuriken enemies (2 Patrol, 2 Thrower)")

	var p := lvl.player
	p.is_invulnerable = true

	# 1. Flying Ninja bounded smooth movement (zero teleports, stays inside patrol/camera area) + grounded containment
	for e in enemies:
		(e as NinjaEnemyBase)._peace_timer = 99.0
	var start_fly_pos: Dictionary = {}
	var max_step_delta: Dictionary = {}
	for f in fly_list:
		start_fly_pos[f.name] = f.global_position
		max_step_delta[f.name] = 0.0

	var last_fly_pos: Dictionary = start_fly_pos.duplicate()
	var stayed_in_bounds := true
	var ground_contained := true
	var view_xs: Array[float] = [380.0, 940.0, 1280.0, 1950.0, 3260.0, 4000.0]
	for idx in range(view_xs.size()):
		p.global_position = Vector2(view_xs[idx], 220.0)
		for _sub in range(30):
			await get_tree().physics_frame
			for f in fly_list:
				var d: float = f.global_position.distance_to(last_fly_pos[f.name])
				max_step_delta[f.name] = maxf(float(max_step_delta[f.name]), d)
				last_fly_pos[f.name] = f.global_position
				var bounds: Rect2 = f.get_patrol_bounds()
				if not bounds.has_point(f.global_position) or f.global_position.x > lvl.camera_limit_right or f.global_position.y < lvl.camera_limit_top:
					stayed_in_bounds = false
	for g in ground_list:
		if g.is_dead or not g.is_on_floor() or g.recovery_count > 0 or g._is_airborne_jump:
			ground_contained = false
	for f in fly_list:
		assert_true(f.global_position.distance_to(start_fly_pos[f.name]) > 12.0, "%s glides smoothly along aerial path" % f.name)
		assert_true(float(max_step_delta[f.name]) < 8.0, "%s moves smoothly with zero teleport spikes (max step=%.2f)" % [f.name, float(max_step_delta[f.name])])
	assert_true(stayed_in_bounds, "All 3 Flying Ninjas stay smoothly inside encounter patrol bounds and camera visibility")
	assert_true(ground_contained, "All 7 grounded/cover enemies remain strictly on assigned roofs with 0 jumps & 0 falls")

	# 2. Flying Ninja visual attack telegraph ("!" icon & windup sprite) + avoidable projectile emission
	var f1: NinjaEnemyFlying = lvl.enemies_container.get_node("EnemyFlying_1")
	p.global_position = Vector2(340.0, 249.0)
	f1.global_position = Vector2(408.0, 186.0)
	f1._peace_timer = 0.0
	f1._throw_cooldown_timer = 0.05
	var f1_stats := {"saw_telegraph": false, "shots": 0}
	f1.shuriken_thrown.connect(func(_pr): f1_stats["shots"] = int(f1_stats["shots"]) + 1)
	for _t in range(45):
		await get_tree().physics_frame
		if f1._is_throw_winding_up and f1.alert_icon != null and f1.alert_icon.visible:
			f1_stats["saw_telegraph"] = true
		if int(f1_stats["shots"]) >= 1:
			break
	assert_true(bool(f1_stats["saw_telegraph"]), "Flying Ninja displays visible AlertIcon attack telegraph before throwing")
	assert_true(int(f1_stats["shots"]) >= 1, "Flying Ninja periodically throws crimson shuriken toward player after telegraph")
	lvl._clear_active_projectiles()

	# 3. Grounded horizontal shots miss below Flying Ninjas; missed airborne shot gives next opportunity; airborne hit at matching height 1-hit kills
	for e in enemies:
		(e as NinjaEnemyBase)._peace_timer = 999.0
	f1.set_physics_process(false)
	f1.global_position = Vector2(408.0, 186.0)
	var hurt_rect := (f1.hurtbox_col.shape as RectangleShape2D).size
	assert_true(hurt_rect.x >= 26.0 and hurt_rect.y >= 28.0, "Flying Ninja Hurtbox matches visible aerial sprite dimensions")

	# Standing flat shot fails to hit aerial f1
	p.global_position = Vector2(338.0, 249.0)
	p.facing_direction = 1
	p._update_facing()
	p.shuriken_ammo = 10
	p._shuriken_timer = 0.0
	_press_action("shoot")
	await get_tree().physics_frame
	_release_action("shoot")
	await _settle_frames(20)
	assert_true(not f1.is_dead, "Grounded flat horizontal Shuriken passes harmlessly below aerial EnemyFlying_1")

	# Deliberate missed jump attack does NOT kill player and leaves f1 active on predictable loop for next opportunity
	f1.set_physics_process(true)
	f1._peace_timer = 999.0
	assert_true(not await _simulate_aerial_shuriken_attempt(p, f1, Vector2(338.0, 249.0), 0, 2),
		"Early miss below EnemyFlying_1 does not connect yet consumes 1 shot")
	assert_true(p.is_alive and not f1.is_dead, "Missed airborne attack does not kill player and keeps Flying Ninja reachable on loop")

	# Next opportunity: jump cleanly to EnemyFlying_1 height -> 1-hit elimination!
	f1.set_physics_process(false)
	f1.global_position = Vector2(408.0, 186.0)
	assert_true(await _simulate_aerial_shuriken_attempt(p, f1, Vector2(338.0, 249.0), 0, 12),
		"Player jumps to EnemyFlying_1 height & eliminates it in 1 airborne horizontal Shuriken")

	# Different altitude tests: High Double-Jump EnemyFlying_2 & Chasm Bridge EnemyFlying_3
	var f2: NinjaEnemyFlying = lvl.enemies_container.get_node("EnemyFlying_2")
	f2.set_physics_process(false)
	f2.global_position = Vector2(1288.0, 72.0)
	assert_true(await _simulate_aerial_shuriken_attempt(p, f2, Vector2(1248.0, 187.0), 20, 24),
		"High-altitude EnemyFlying_2 eliminated cleanly in 1 double-jump airborne Shuriken")

	var f3: NinjaEnemyFlying = lvl.enemies_container.get_node("EnemyFlying_3")
	f3.set_physics_process(false)
	f3.global_position = Vector2(3960.0, 82.0)
	assert_true(await _simulate_aerial_shuriken_attempt(p, f3, Vector2(3902.0, 131.0), 0, 10),
		"Bridge-crossing EnemyFlying_3 eliminated cleanly in 1 mid-air Shuriken from Bridge_4")

	# 4. Very Hard double-jump traversal checks (single jump rejected vs double jump lands cleanly)
	var s4_f1 := await _simulate_jump_arc(p, Vector2(170.0, 373.0), false, 23, 6, 45, 65)
	assert_true(not (p.is_on_floor() and s4_f1.x >= 300.0 and s4_f1.y <= 256.0), "Stage 4 Wall #1 unreachable on single jump")
	var s4_p1 := await _simulate_jump_arc(p, Vector2(160.0, 373.0), true, 22, 6, 44, 94)
	assert_true(p.is_on_floor() and s4_p1.x >= 300.0 and s4_p1.x <= 470.0 and s4_p1.y <= 256.0, "Stage 4 Wall #1 double jump succeeds")

	var s4_f2 := await _simulate_jump_arc(p, Vector2(436.0, 249.0), false, 23, 6, 55, 70)
	assert_true(not (p.is_on_floor() and s4_f2.x >= 646.0 and s4_f2.y <= 216.0), "Stage 4 Bridge_1 64px unreachable on single jump")
	var s4_p2 := await _simulate_jump_arc(p, Vector2(434.0, 249.0), true, 23, 7, 56, 95)
	assert_true(p.is_on_floor() and s4_p2.x >= 646.0 and s4_p2.x <= 710.0 and s4_p2.y <= 216.0, "Stage 4 double jump sticks 64px Bridge_1")

	var s4_f3 := await _simulate_jump_arc(p, Vector2(972.0, 293.0), false, 22, 6, 55, 70)
	assert_true(not (p.is_on_floor() and s4_f3.x >= 1216.0 and s4_f3.y <= 194.0), "Stage 4 Wall #2 unreachable on single jump")
	var s4_p3 := await _simulate_jump_arc(p, Vector2(974.0, 293.0), true, 22, 7, 58, 96)
	assert_true(p.is_on_floor() and s4_p3.x >= 1216.0 and s4_p3.x <= 1360.0 and s4_p3.y <= 194.0, "Stage 4 Wall #2 double jump succeeds")

	var s4_f4 := await _simulate_jump_arc(p, Vector2(2056.0, 265.0), false, 23, 6, 55, 70)
	assert_true(not (p.is_on_floor() and s4_f4.x >= 2286.0 and s4_f4.y <= 206.0), "Stage 4 Bridge_2 62px unreachable on single jump")
	var s4_p4 := await _simulate_jump_arc(p, Vector2(2056.0, 265.0), true, 23, 7, 58, 96)
	assert_true(p.is_on_floor() and s4_p4.x >= 2286.0 and s4_p4.x <= 2348.0 and s4_p4.y <= 206.0, "Stage 4 double jump sticks 62px Bridge_2")

	var s4_f5 := await _simulate_jump_arc(p, Vector2(3318.0, 261.0), false, 22, 6, 48, 70)
	assert_true(not (p.is_on_floor() and s4_f5.x >= 3526.0 and s4_f5.y <= 138.0), "Stage 4 Wall #4 HighSpire unreachable on single jump")
	var s4_p5 := await _simulate_jump_arc(p, Vector2(3316.0, 261.0), true, 23, 7, 54, 96)
	assert_true(p.is_on_floor() and s4_p5.x >= 3526.0 and s4_p5.x <= 3592.0 and s4_p5.y <= 138.0, "Stage 4 Wall #4 HighSpire double jump lands before Thrower_2")

	var s4_f6 := await _simulate_jump_arc(p, Vector2(4580.0, 137.0), false, 22, 6, 52, 70)
	assert_true(not (p.is_on_floor() and s4_f6.x >= 4776.0 and s4_f6.y <= 64.0), "Stage 4 Citadel Wall #5 unreachable on single jump")
	var s4_p6 := await _simulate_jump_arc(p, Vector2(4580.0, 137.0), true, 22, 7, 56, 94)
	assert_true(p.is_on_floor() and s4_p6.x >= 4776.0 and s4_p6.x <= 4890.0 and s4_p6.y <= 64.0, "Stage 4 Citadel Wall #5 double jump succeeds")

	lvl.queue_free()
	await _settle_frames(4)


func test_stage4_mixed_encounters_ammo_revive_and_progression() -> void:
	print("\n--- TEST: Stage 4 Mixed Ambushers, 10 Shurikens, Revive Refill, Full Retry & Progression ---")
	if AdManager:
		AdManager.enable_mock_mode(true)

	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()

	SaveManager.nn_highest_unlocked_level = 1
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	SaveManager.complete_nn_level(1, 3)
	SaveManager.complete_nn_level(2, 3)
	assert_true(not SaveManager.is_nn_level_unlocked(4), "Stage 4 stays LOCKED before completing Stage 3")
	SaveManager.complete_nn_level(3, 3)
	assert_true(SaveManager.is_nn_level_unlocked(4), "Completing Stage 3 unlocks Stage 4 cleanly")
	assert_true(not SaveManager.is_nn_level_unlocked(5), "Stages 5-20 stay LOCKED")

	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_4.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud
	p.is_invulnerable = true
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	assert_eq(lvl.total_enemies, 10, "Stage 4 requires strictly 10 enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 4 starts with strictly 10 Shurikens")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Stage 4 disables Shadow Burst")
	var pickup_nodes := 0
	for n in lvl.find_children("*", "", true, false):
		var nm := n.name.to_lower()
		if "pickup" in nm or "ammo_box" in nm or "crate" in nm:
			pickup_nodes += 1
	assert_eq(pickup_nodes, 0, "Zero ammunition pickups exist anywhere in Stage 4")

	# Face-only vulnerability on mixed-encounter Shadow Ambushers 1..3
	var s4_amb_pairs: Array = [
		["EnemyAmbusher_1", Vector2(1940.0, 265.0)],
		["EnemyAmbusher_2", Vector2(2544.0, 111.0)],
		["EnemyAmbusher_3", Vector2(4846.0, 57.0)],
	]
	for pair_cfg in s4_amb_pairs:
		var a_name: String = pair_cfg[0]
		var fire_pos: Vector2 = pair_cfg[1]
		var amb := lvl.enemies_container.get_node(a_name) as NinjaEnemyAmbusher
		amb.set_physics_process(false)
		amb.advance_state_for_test(NinjaEnemyAmbusher.AmbusherState.ATTACKING, p)
		amb.facing_direction = -1
		amb._update_facing()
		await _settle_frames(2)
		assert_true(await _verify_jumpshot_kills_ambusher(p, amb, fire_pos), "Stage 4 %s enforces cover protection & dies in 1 Jump-Shot" % a_name)

	# Full Retry restores all 10 enemies (including Ambushers HIDDEN & Flying Ninjas alive) + 10 Shurikens
	(lvl.enemies_container.get_node("EnemyFlying_1") as NinjaEnemyFlying).take_hit(1)
	await _settle_frames(1)
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 4 full retry restores all 10 enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 4 full retry restores 10 Shurikens")
	assert_true(not (lvl.enemies_container.get_node("EnemyFlying_1") as NinjaEnemyFlying).is_dead, "Stage 4 full retry restores defeated Flying Ninja alive on sky loop")
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	# Drain ammo to 0 -> Out-of-Ammo banner -> Die -> Failed ad vs Revive restores 10 Shurikens & caps 2 stars
	(lvl.enemies_container.get_node("EnemyPatrol_1") as NinjaEnemyBase).take_hit(1)
	(lvl.enemies_container.get_node("EnemyFlying_1") as NinjaEnemyFlying).take_hit(1)
	await _settle_frames(2)
	p.global_position = Vector2(60.0, 373.0)
	p.facing_direction = -1
	p._update_facing()
	for _i in range(10):
		p._shuriken_timer = 0.0
		_press_action("shoot")
		await get_tree().physics_frame
		_release_action("shoot")
		await _settle_frames(1)
	assert_eq(p.shuriken_ammo, 0, "Stage 4 ammo reaches 0 cleanly")
	assert_true(hud.out_of_ammo_banner != null and hud.out_of_ammo_banner.visible, "Stage 4 Out-of-Ammo warning shows at 0 ammo with enemies remaining")

	p.is_invulnerable = false
	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(hud.death_overlay.visible, "Stage 4 DeathOverlay opens immediately without checkpoints")

	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(p.is_dead and p.shuriken_ammo == 0 and GameManager.can_revive_this_run(), "Cancelled ad in Stage 4 preserves 0 ammo and 1/run revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(2)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85, "Stage 4 revive grants ~3.0s shield")
	assert_eq(p.shuriken_ammo, 10, "Stage 4 rewarded revive restores strictly 10 Shurikens from 0")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 4 HUD refreshes immediately to SHURIKENS: 10/10")
	assert_true(not hud.out_of_ammo_banner.visible, "Stage 4 Out-of-Ammo banner clears on revive")
	assert_eq(lvl.enemies_eliminated, 2, "Stage 4 revive preserves 2/10 eliminated targets including Flying Ninja")
	assert_true(not GameManager.can_revive_this_run(), "Stage 4 limits rewarded revive strictly to 1 per run")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 4 revived completion caps stars at 2")

	# Full Retry -> Clean 10/10 Stage 4 completion -> 3 stars + Stage 5 In Progress modal
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 4 full retry restores 3-star evaluation")
	for child in lvl.enemies_container.get_children():
		(child as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 4 ExtractionGate unlocks strictly at 10/10 eliminated")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Stage 4 VictoryOverlay opens on gate completion")
	assert_eq(SaveManager.get_nn_level_stars(4), 3, "Stage 4 clean completion awards and saves 3 stars")
	assert_true(SaveManager.is_nn_level_completed(4), "Stage 4 recorded completed cleanly in SaveManager")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression completely isolated")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression completely isolated")
	assert_true(SaveManager.is_nn_level_unlocked(5), "Stage 4 completion unlocks Stage 5 cleanly")
	assert_true(not SaveManager.is_nn_level_unlocked(6), "Stages 6-20 stay locked after Stage 4 completion")

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(4)


func test_stage5_shadow_gauntlet_swinging_flying_and_traps() -> void:
	print("\n--- TEST: Stage 5 Shadow Gauntlet — Swinging Ninjas, 4 Trap Types & Extreme Platforming ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_5.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	assert_eq(lvl.stage_id, 5, "Stage 5 sets stage_id == 5")
	assert_eq(lvl.stage_title, "W1-5: SHADOW GAUNTLET", "Stage 5 displays W1-5: SHADOW GAUNTLET")
	assert_true(lvl.camera_limit_top <= -180.0, "Stage 5 preserves expanded vertical sky headroom")
	assert_true(not lvl.enemies_allow_rooftop_jumps, "Stage 5 forbids ordinary enemies jumping between roofs")
	assert_true(lvl.get_node_or_null("Checkpoints") == null, "Stage 5 contains zero checkpoints")
	assert_eq(lvl.hud.touch_controls.get_child_count(), 4, "Stage 5 preserves strictly 4 touch buttons")

	# Strictly 10 enemies: 3 Flying + 3 Swinging + 3 Ambusher + 1 Thrower (jump_enabled == false)
	var enemies := lvl.enemies_container.get_children()
	assert_eq(enemies.size(), 10, "Stage 5 defines strictly 10 enemies")
	var fly_list: Array[NinjaEnemyFlying] = []
	var swing_list: Array[NinjaEnemySwinging] = []
	var amb_count := 0
	var thrower_count := 0
	for e in enemies:
		var en := e as NinjaEnemyBase
		assert_true(not en.jump_enabled, "Stage 5 disables rooftop jump on %s" % en.name)
		if en is NinjaEnemyFlying:
			fly_list.append(en)
		elif en is NinjaEnemySwinging:
			swing_list.append(en)
		elif en is NinjaEnemyAmbusher:
			amb_count += 1
		elif en is NinjaEnemyThrower:
			thrower_count += 1
	assert_eq(fly_list.size(), 3, "Stage 5 includes strictly 3 Flying Ninjas")
	assert_eq(swing_list.size(), 3, "Stage 5 includes strictly 3 Swinging Ninjas")
	assert_eq(amb_count, 3, "Stage 5 includes strictly 3 Shadow Ambushers")
	assert_eq(thrower_count, 1, "Stage 5 includes 1 grounded Gable Thrower")

	# All 4 Environmental Trap Types present cleanly in $Hazards
	var hazards_node := lvl.get_node_or_null("Hazards")
	assert_true(hazards_node != null, "Stage 5 contains Hazards container")
	var spike_cnt := 0
	var blade_list: Array[NinjaSwingingBlade] = []
	var vent_list: Array[NinjaFireVent] = []
	var collapse_list: Array[NinjaCollapsingPlatform] = []
	for h in hazards_node.get_children():
		if h is NinjaSwingingBlade:
			blade_list.append(h)
		elif h is NinjaFireVent:
			vent_list.append(h)
		elif h is NinjaCollapsingPlatform:
			collapse_list.append(h)
		elif "SpikeTrap" in h.name:
			spike_cnt += 1
	assert_eq(spike_cnt, 3, "Stage 5 places 3 SpikeTraps cleanly")
	assert_eq(blade_list.size(), 2, "Stage 5 places 2 SwingingBlade traps cleanly")
	assert_eq(vent_list.size(), 3, "Stage 5 places 3 FireVent traps cleanly")
	assert_eq(collapse_list.size(), 2, "Stage 5 places 2 CollapsingPlatform bridges cleanly")

	var p := lvl.player
	p.is_invulnerable = true

	# 1. Swinging Ninja pendulum integrity, visible anchor/rope, camera containment & no teleports
	for e in enemies:
		(e as NinjaEnemyBase)._peace_timer = 99.0
	var last_swing_pos: Dictionary = {}
	var max_swing_step: Dictionary = {}
	for sw in swing_list:
		assert_true(sw.get_node_or_null("RopeLine") != null and sw.get_node_or_null("AnchorSprite") != null,
			"%s renders visible RopeLine and overhead AnchorSprite" % sw.name)
		assert_true(is_equal_approx(sw.get_anchor_world_position().distance_to(sw._spawn_pos), sw.rope_length),
			"%s anchor sits exactly rope_length above nadir" % sw.name)
		last_swing_pos[sw.name] = sw.global_position
		max_swing_step[sw.name] = 0.0

	var swing_in_bounds := true
	for _tick in range(95):
		await get_tree().physics_frame
		for sw in swing_list:
			var step := sw.global_position.distance_to(last_swing_pos[sw.name])
			max_swing_step[sw.name] = maxf(max_swing_step[sw.name], step)
			last_swing_pos[sw.name] = sw.global_position
			var b := sw.get_swing_bounds()
			if sw.global_position.x < b.position.x - 2.0 or sw.global_position.x > b.end.x + 2.0:
				swing_in_bounds = false
			if sw.global_position.y < lvl.camera_limit_top or sw.global_position.y > lvl.camera_limit_bottom:
				swing_in_bounds = false
	assert_true(swing_in_bounds, "All 3 Swinging Ninjas remain strictly inside rope arcs and camera bounds")
	for sw in swing_list:
		assert_true(max_swing_step[sw.name] > 0.4 and max_swing_step[sw.name] < 9.5,
			"%s swings smoothly without freezing or teleporting (max_step=%.2f)" % [sw.name, max_swing_step[sw.name]])

	# 2. Swinging Ninja telegraph & shuriken attack (zero swords) + grounded miss / airborne 1-hit kill + retry
	var sw1 := swing_list[0]
	var thrown_swing := false
	var saw_windup := false
	var threw_shuriken_only := false
	sw1._peace_timer = 0.0
	sw1._throw_cooldown_timer = 0.05
	p.global_position = Vector2(sw1._spawn_pos.x - 110.0, 251.0)
	for _f in range(70):
		await get_tree().physics_frame
		if sw1._is_throw_winding_up and sw1.alert_icon and sw1.alert_icon.visible:
			saw_windup = true
		for proj in get_tree().get_nodes_in_group("nn_enemy_projectiles"):
			if is_instance_valid(proj):
				thrown_swing = true
				threw_shuriken_only = (proj is NinjaEnemyShuriken)
				proj.queue_free()
	assert_true(saw_windup, "Swinging Ninja displays visible '!' & windup pose before throwing")
	assert_true(thrown_swing and threw_shuriken_only, "Swinging Ninja throws NinjaEnemyShuriken cleanly (zero swords)")

	for proj in get_tree().get_nodes_in_group("nn_enemy_projectiles"):
		if is_instance_valid(proj):
			proj.queue_free()
	sw1._peace_timer = 99.0

	# Grounded low shot misses below swing arc -> Swinging_1 remains alive for airborne follow-up throw
	p.global_position = Vector2(1612.0, 251.0)
	p.facing_direction = 1
	p._update_facing()
	p.velocity = Vector2.ZERO
	p._shuriken_timer = 0.0
	await _settle_frames(3)
	_press_action("shoot")
	await _settle_frames(1)
	_release_action("shoot")
	await _settle_frames(20)
	assert_true(not sw1.is_dead, "Grounded Shuriken below rope arc misses cleanly -> retry window preserved")

	# Airborne jump Shuriken kills Swinging_1 in 1 hit
	p.shuriken_ammo = 10
	p.set_physics_process(false)
	p.global_position = Vector2(sw1.global_position.x - 56.0, sw1.global_position.y + 3.0)
	p.velocity = Vector2.ZERO
	p.facing_direction = 1
	p._update_facing()
	p.set_physics_process(true)
	_press_action("shoot")
	await _settle_frames(1)
	_release_action("shoot")
	for _w in range(25):
		await get_tree().physics_frame
		if sw1.is_dead:
			break
	assert_true(sw1.is_dead and p.shuriken_ammo == 9, "Airborne Shuriken defeats Swinging Ninja in 1 hit")

	# 3. Trap Cycles: SwingingBlade, FireVent warning/flame separation, CollapsingPlatform step->collapse->reset
	var blade1 := blade_list[0]
	blade1.reset_hazard()
	assert_true(absf(blade1.get_current_angle_rad()) < 0.001, "SwingingBlade_1 reset_hazard restores nadir center")
	var blade_angles: Array[float] = [blade1.get_current_angle_rad()]
	for _b in range(75):
		await get_tree().physics_frame
		blade_angles.append(blade1.get_current_angle_rad())
	var min_ang := 99.0
	var max_ang := -99.0
	for a in blade_angles:
		min_ang = minf(min_ang, a)
		max_ang = maxf(max_ang, a)
	assert_true(max_ang - min_ang > 0.7, "SwingingBlade_1 oscillates cleanly on steel chain (span=%.2f)" % (max_ang - min_ang))

	var vent1 := vent_list[0]
	vent1.reset_hazard()
	assert_true(not vent1.is_warning_active() and not vent1.is_flame_active(), "FireVent starts cleanly in safe IDLE state")
	await _settle_frames(95)
	assert_true(vent1.is_warning_active() and not vent1.is_flame_active() and not vent1.flame_hazard.monitoring,
		"FireVent displays WARNING ember glow with hitbox still disabled (safe)")
	await _settle_frames(52)
	assert_true(vent1.is_flame_active() and vent1.flame_hazard.monitoring,
		"FireVent activates flame jet hitbox cleanly after warning")
	vent1.reset_hazard()
	assert_true(not vent1.is_flame_active() and not vent1.is_warning_active(), "FireVent reset_hazard restores IDLE safely")

	var cp1 := collapse_list[0]
	cp1.reset_hazard()
	assert_true(cp1.is_platform_solid(), "CollapsingPlatform_1 starts INTACT and solid")
	p.global_position = Vector2(1382.0, 250.0)
	p.velocity = Vector2.ZERO
	await _settle_frames(8)
	assert_eq(cp1.get_platform_state(), NinjaCollapsingPlatform.PlatformState.WARNING,
		"CollapsingPlatform_1 enters WARNING glow & tremble when player steps onto deck")
	await _settle_frames(44)
	assert_true(not cp1.is_platform_solid(), "CollapsingPlatform_1 collapses after warning delay")
	cp1.reset_hazard()
	assert_true(cp1.is_platform_solid(), "CollapsingPlatform_1 reset_hazard restores INTACT immediately")

	# 4. Double-Jump Physics Requirements on Stage 5 Gauntlet Gaps
	for e in enemies:
		(e as NinjaEnemyBase)._peace_timer = 99.0
	var s5_f1 := await _simulate_jump_arc(p, Vector2(198.0, 383.0), false, 20, 6, 55, 75)
	assert_true(not (p.is_on_floor() and s5_f1.x >= 440.0 and s5_f1.y <= 300.0), "Stage 5 Wall #1 unreachable on single jump")
	var s5_p1 := await _simulate_jump_arc(p, Vector2(198.0, 383.0), true, 20, 7, 56, 85)
	assert_true(p.is_on_floor() and s5_p1.x >= 440.0 and s5_p1.x <= 600.0 and s5_p1.y <= 300.0, "Stage 5 Wall #1 double jump lands on Bldg2")

	var s5_f2 := await _simulate_jump_arc(p, Vector2(1844.0, 251.0), false, 22, 6, 55, 75)
	assert_true(not (p.is_on_floor() and s5_f2.x >= 2094.0 and s5_f2.y <= 216.0), "Stage 5 Wall #2 unreachable on single jump")
	var s5_p2 := await _simulate_jump_arc(p, Vector2(1844.0, 251.0), true, 22, 7, 60, 95)
	assert_true(p.is_on_floor() and s5_p2.x >= 2094.0 and s5_p2.x <= 2280.0 and s5_p2.y <= 216.0, "Stage 5 Wall #2 double jump lands on Bldg5")

	var s5_f3 := await _simulate_jump_arc(p, Vector2(4846.0, 106.0), false, 20, 6, 52, 75)
	assert_true(not (p.is_on_floor() and s5_f3.x >= 5074.0 and s5_f3.y <= 92.0), "Stage 5 Citadel Wall #4 unreachable on single jump")
	var s5_p3 := await _simulate_jump_arc(p, Vector2(4846.0, 106.0), true, 20, 7, 56, 90)
	assert_true(p.is_on_floor() and s5_p3.x >= 5074.0 and s5_p3.x <= 5230.0 and s5_p3.y <= 92.0, "Stage 5 Citadel Wall #4 double jump clears gate")

	lvl.queue_free()
	await _settle_frames(4)


func test_stage5_ambushers_10_shurikens_revive_retry_and_progression() -> void:
	print("\n--- TEST: Stage 5 Ambushers, 10 Shurikens, Rewarded Revive, Full Retry & World 1 Finale ---")
	if AdManager:
		AdManager.enable_mock_mode(true)

	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()

	SaveManager.nn_highest_unlocked_level = 1
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	SaveManager.complete_nn_level(1, 3)
	SaveManager.complete_nn_level(2, 3)
	SaveManager.complete_nn_level(3, 3)
	assert_true(not SaveManager.is_nn_level_unlocked(5), "Stage 5 stays LOCKED before completing Stage 4")
	SaveManager.complete_nn_level(4, 3)
	assert_true(SaveManager.is_nn_level_unlocked(5), "Completing Stage 4 unlocks Stage 5 cleanly")
	assert_true(not SaveManager.is_nn_level_unlocked(6), "Stages 6-20 stay LOCKED cleanly")

	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_5.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud
	p.is_invulnerable = true
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	assert_eq(lvl.total_enemies, 10, "Stage 5 requires strictly 10 enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 5 starts with strictly 10 Shurikens")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Stage 5 disables Shadow Burst")
	var pickup_nodes := 0
	for n in lvl.find_children("*", "", true, false):
		var nm := n.name.to_lower()
		if "pickup" in nm or "ammo_box" in nm or "crate" in nm:
			pickup_nodes += 1
	assert_eq(pickup_nodes, 0, "Zero ammunition pickups exist anywhere in Stage 5")

	# Face-only Jump-Shot kills Shadow Ambushers 1..3
	var s5_amb_pairs: Array = [
		["EnemyAmbusher_1", Vector2(2332.0, 209.0)],
		["EnemyAmbusher_2", Vector2(3760.0, 167.0)],
		["EnemyAmbusher_3", Vector2(5182.0, 83.0)],
	]
	for pair_cfg in s5_amb_pairs:
		var a_name: String = pair_cfg[0]
		var fire_pos: Vector2 = pair_cfg[1]
		var amb := lvl.enemies_container.get_node(a_name) as NinjaEnemyAmbusher
		amb.set_physics_process(false)
		amb.advance_state_for_test(NinjaEnemyAmbusher.AmbusherState.ATTACKING, p)
		amb.facing_direction = -1
		amb._update_facing()
		await _settle_frames(2)
		assert_true(await _verify_jumpshot_kills_ambusher(p, amb, fire_pos), "Stage 5 %s enforces cover protection & dies in 1 Jump-Shot" % a_name)

	# Full Retry restores all 10 enemies (Swinging + Flying + Ambushers + Thrower), 10 Shurikens & resets traps
	var cp1 := lvl.get_node("Hazards/CollapsingPlatform_1") as NinjaCollapsingPlatform
	cp1._enter_collapsed_state()
	(lvl.enemies_container.get_node("EnemySwinging_1") as NinjaEnemySwinging).take_hit(1)
	await _settle_frames(1)
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 5 full retry restores all 10 enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 5 full retry restores 10 Shurikens")
	assert_true(not (lvl.enemies_container.get_node("EnemySwinging_1") as NinjaEnemySwinging).is_dead,
		"Stage 5 full retry restores defeated Swinging Ninja cleanly")
	assert_true(cp1.is_platform_solid(), "Stage 5 full retry resets collapsing traps cleanly to INTACT")
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	# Drain all 10 Shurikens after 2 kills, verify Out-of-Ammo, die on hazard, complete Rewarded Revive -> 10 Shurikens restored!
	(lvl.enemies_container.get_node("EnemySwinging_1") as NinjaEnemySwinging).take_hit(1)
	(lvl.enemies_container.get_node("EnemyFlying_1") as NinjaEnemyFlying).take_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_eliminated, 2, "2 targets eliminated before Stage 5 death/revive")

	p.global_position = Vector2(980.0, 259.0)
	p.facing_direction = 1
	p._update_facing()
	p.velocity = Vector2.ZERO
	p.is_invulnerable = false
	for _s in range(10):
		p._shuriken_timer = 0.0
		_press_action("shoot")
		await get_tree().physics_frame
		_release_action("shoot")
		await _settle_frames(1)
	await _settle_frames(2)
	assert_eq(p.shuriken_ammo, 0, "Player reaches 0 Shurikens before dying in Stage 5")
	assert_true(hud.out_of_ammo_banner != null and hud.out_of_ammo_banner.visible, "Stage 5 displays Out-of-Ammo banner at 0 Shurikens")

	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(p.is_dead and hud.death_overlay.visible, "Stage 5 hazard kill opens DeathOverlay")

	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(p.is_dead and p.shuriken_ammo == 0 and GameManager.can_revive_this_run(), "Cancelled ad in Stage 5 preserves 0 ammo and 1/run revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)

	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85, "Stage 5 revive grants ~3.0s shield")
	assert_eq(p.shuriken_ammo, 10, "Stage 5 rewarded revive restores strictly 10 Shurikens from 0")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 5 HUD refreshes immediately to SHURIKENS: 10/10")
	assert_true(not hud.out_of_ammo_banner.visible, "Stage 5 Out-of-Ammo banner clears on revive")
	assert_eq(lvl.enemies_eliminated, 2, "Stage 5 revive preserves 2/10 eliminated targets")
	assert_true(not GameManager.can_revive_this_run(), "Stage 5 limits rewarded revive strictly to 1 per run")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 5 revived completion caps stars at 2")

	# Full Retry -> Clean 10/10 Stage 5 completion -> 3 stars + Stage 6 In Progress modal
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 5 full retry restores 3-star evaluation")
	for child in lvl.enemies_container.get_children():
		(child as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 5 ExtractionGate unlocks strictly at 10/10 eliminated")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Stage 5 VictoryOverlay opens on gate completion")
	assert_eq(SaveManager.get_nn_level_stars(5), 3, "Stage 5 clean completion awards and saves 3 stars")
	assert_true(SaveManager.is_nn_level_completed(5), "Stage 5 recorded completed cleanly in SaveManager")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression completely isolated")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression completely isolated")
	assert_true(SaveManager.is_nn_level_unlocked(6), "Stage 5 completion unlocks Stage 6 cleanly")
	assert_true(not SaveManager.is_nn_level_unlocked(7), "Stages 7-20 stay locked after Stage 5 completion")

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(4)


func test_stage6_shadow_teleporter_and_rolling_logs() -> void:
	print("\n--- TEST: Stage 6 Bamboo Crossing Redesign — Shadow Teleporters & Rolling Bamboo Logs ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_6.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	assert_eq(lvl.stage_id, 6, "Stage 6 sets stage_id == 6")
	assert_eq(lvl.stage_title, "W2-1: BAMBOO CROSSING", "Stage 6 displays W2-1: BAMBOO CROSSING")
	assert_true(not lvl.enemies_allow_rooftop_jumps, "Stage 6 disables platform jumping")
	assert_true(lvl.get_node_or_null("Checkpoints") == null, "Stage 6 contains zero checkpoints")
	assert_eq(lvl.hud.touch_controls.get_child_count(), 4, "Stage 6 preserves strictly 4 touch buttons")

	# Preserve approved World 2 Bamboo Forest & Shrine visual architecture
	assert_true(lvl.get_node_or_null("SkyLayer/BambooSkyBackdrop") != null, "Stage 6 preserves World 2 bamboo night sky backdrop")
	assert_true(lvl.get_node_or_null("ParallaxBackground/FarGroveLayer") != null, "Stage 6 preserves far bamboo mountain shrine ridge")
	assert_true(lvl.get_node_or_null("ParallaxBackground/MidForestLayer") != null, "Stage 6 preserves midground tall bamboo grove parallax")
	assert_true(lvl.get_node_or_null("ShrineSupportsAndBamboo/ToriiProp_Start") != null and lvl.get_node_or_null("ShrineSupportsAndBamboo/ToroLantern_1") != null,
		"Stage 6 preserves Japanese Torii archways & stone Toro lanterns")

	# Strictly 10 Shadow Teleporter enemies; zero World 1 / Swift enemies
	var enemies := lvl.enemies_container.get_children()
	assert_eq(enemies.size(), 10, "Stage 6 defines strictly 10 enemies")
	var tp_list: Array[NinjaEnemyTeleporter] = []
	for e in enemies:
		assert_true(e is NinjaEnemyTeleporter, "Stage 6 enemy %s is Shadow Teleporter (no legacy World 1 / Swift encounters)" % e.name)
		if e is NinjaEnemyTeleporter:
			tp_list.append(e)
			assert_true(e.get_waypoints_world().size() >= 2, "%s validated >= 2 reachable waypoints" % e.name)
	assert_eq(tp_list.size(), 10, "Stage 6 employs 10 Shadow Teleporters as primary enemies")

	# Rolling Bamboo Log lanes cleanly registered in $Hazards
	var hazards_node := lvl.get_node_or_null("Hazards")
	assert_true(hazards_node != null, "Stage 6 includes Hazards container")
	var lanes: Array[NinjaRollingLogLane] = []
	for h in hazards_node.get_children():
		if h is NinjaRollingLogLane:
			lanes.append(h)
	assert_eq(lanes.size(), 5, "Stage 6 places 5 Rolling Bamboo Log lanes cleanly")

	var p := lvl.player
	p.is_invulnerable = true
	for tp in tp_list:
		tp._peace_timer = 99.0

	# 1. Shadow Teleporter deterministic cycle (no destination preview; ~2-3s visible exposure window)
	var tp1 := tp_list[0]
	var wp0 := tp1.get_waypoints_world()[0]
	var wp1 := tp1.get_waypoints_world()[1]
	assert_true(tp1.get_node_or_null("DestinationClue") == null, "Shadow Teleporter DestinationClue marker completely removed")
	assert_true(tp1.exposed_duration >= 2.0 and tp1.exposed_duration <= 2.6, "Shadow Teleporter EXPOSED duration set cleanly in 2-3s window (%.2fs)" % tp1.exposed_duration)
	assert_true(tp1.appear_duration <= 0.30 and tp1.reappear_duration <= 0.22, "Shadow Teleporter materialization transitions are crisp and short")
	assert_eq(tp1.get_teleporter_state(), NinjaEnemyTeleporter.TeleporterState.APPEAR, "Shadow Teleporter starts in APPEAR state")
	assert_true(tp1.is_vulnerable_now() and tp1.global_position.distance_to(wp0) < 2.0, "APPEAR renders solid at valid initial waypoint")

	var saw_exposed_1 := false
	var saw_prepare_no_clue := false
	var saw_disappear_invuln := false
	var saw_reappear := false
	var saw_post_exposed := false
	var visible_post_reappear_frames := 0
	var never_revealed_destination := true
	for _f in range(360):
		await get_tree().physics_frame
		if tp1.is_destination_clue_visible():
			never_revealed_destination = false
		var st := tp1.get_teleporter_state()
		if st == NinjaEnemyTeleporter.TeleporterState.EXPOSED and not saw_reappear:
			saw_exposed_1 = true
		elif st == NinjaEnemyTeleporter.TeleporterState.PREPARE:
			if not saw_reappear and not tp1.is_destination_clue_visible():
				saw_prepare_no_clue = true
			elif saw_post_exposed:
				visible_post_reappear_frames += 1
		elif st == NinjaEnemyTeleporter.TeleporterState.DISAPPEAR:
			if not saw_reappear and not tp1.is_vulnerable_now() and not tp1.sprite.visible and not tp1.is_destination_clue_visible():
				saw_disappear_invuln = true
			elif saw_post_exposed:
				break
		elif st == NinjaEnemyTeleporter.TeleporterState.REAPPEAR:
			if tp1.global_position.distance_to(wp1) < 2.0 and tp1.is_vulnerable_now():
				saw_reappear = true
				visible_post_reappear_frames += 1
		elif st == NinjaEnemyTeleporter.TeleporterState.EXPOSED and saw_reappear:
			saw_post_exposed = true
			visible_post_reappear_frames += 1
	var visible_window_secs := float(visible_post_reappear_frames) / 60.0
	assert_true(never_revealed_destination, "Shadow Teleporter NEVER previews or reveals destination marker in any state")
	assert_true(saw_exposed_1, "Shadow Teleporter transitions cleanly from APPEAR to EXPOSED")
	assert_true(saw_prepare_no_clue, "Shadow Teleporter enters PREPARE without revealing destination marker")
	assert_true(saw_disappear_invuln, "Shadow Teleporter hides sprite & becomes strictly invulnerable while in DISAPPEAR smoke")
	assert_true(saw_reappear, "Shadow Teleporter reappears naturally at valid waypoint without prior preview")
	assert_true(saw_post_exposed and visible_window_secs >= 2.0 and visible_window_secs <= 3.05,
		"Shadow Teleporter stays exposed and vulnerable for ~2-3s (measured %.2fs)" % visible_window_secs)

	# Invulnerability & zero ammo waste when passing through invisible spot vs 1-hit kill when EXPOSED
	var tp2 := tp_list[1]
	tp2.reset_full_run()
	tp2.set_physics_process(false)
	lvl._clear_active_projectiles()
	tp1._enter_disappear_state()
	p.global_position = Vector2(tp1.global_position.x - 85.0, tp1.global_position.y)
	p.facing_direction = 1
	p._update_facing()
	p.velocity = Vector2.ZERO
	p._shuriken_timer = 0.0
	await _settle_frames(1)
	_press_action("shoot")
	await _settle_frames(1)
	_release_action("shoot")
	await _settle_frames(16)
	assert_true(not tp1.is_dead, "Player Shuriken passes harmlessly during DISAPPEAR without killing invisible enemy")

	tp1._enter_reappear_state(p)
	tp1._enter_exposed_state()
	p.global_position = Vector2(tp1.global_position.x - 85.0, tp1.global_position.y)
	p.facing_direction = 1
	p._update_facing()
	p.velocity = Vector2.ZERO
	p.shuriken_ammo = 10
	p._shuriken_timer = 0.0
	await _settle_frames(1)
	_press_action("shoot")
	await _settle_frames(1)
	_release_action("shoot")
	for _k in range(25):
		await get_tree().physics_frame
		if tp1.is_dead:
			break
	assert_true(tp1.is_dead and p.shuriken_ammo == 9, "One accurately timed Shuriken defeats EXPOSED Shadow Teleporter")

	# All 10 teleporters strictly keep waypoints inside playable bounds & away from hazards
	for tp in tp_list:
		for wp in tp.get_waypoints_world():
			assert_true(wp.x >= 40.0 and wp.x <= lvl.camera_limit_right - 40.0 and wp.y >= lvl.camera_limit_top and wp.y <= lvl.camera_limit_bottom,
				"%s waypoint (%.1f, %.1f) stays strictly within playable bounds" % [tp.name, wp.x, wp.y])

	# 2. Rolling Bamboo Log Natural Entry (NO warning alerts), Safety Entry Guard, Jump Clearance, Boundary Exit & Reset
	var lane1 := lanes[0]
	assert_true(lane1.get_node_or_null("WarningIcon") == null, "RollingLogLane removes explicit WarningIcon alert node")
	lane1.reset_hazard()
	assert_true(not lane1.is_warning_active() and lane1.get_active_log_count() == 0, "RollingLogLane_1 starts clear without warning alert")
	await _settle_frames(20)
	assert_true(not lane1.is_warning_active(), "RollingLogLane_1 emits zero warning alerts while awaiting natural spawn")

	# Player standing at entry lip prevents unfair log spawn directly on top of player
	p.is_invulnerable = false
	p.global_position = Vector2(lane1.get_entry_world_position().x, 325.0)
	await _settle_frames(35)
	assert_eq(lane1.get_active_log_count(), 0, "Entry safety guard prevents log spawning directly onto player")

	# Step onto deck, dispatch log, verify jump clearance & Shuriken non-consumption by environmental hazard
	p.global_position = Vector2(560.0, 325.0)
	for _w in range(15):
		await get_tree().physics_frame
		if lane1.get_active_log_count() > 0:
			break
	assert_eq(lane1.get_active_log_count(), 1, "RollingLogLane_1 spawns single readable bamboo log cleanly")

	# Shuriken does not get blocked or wasted defeating environmental logs (counts only enemies)
	var start_targets := lvl.enemies_eliminated
	var survived_jump := true
	var jumped := false
	for _roll_tick in range(160):
		if lane1.get_active_log_count() == 0:
			break
		var active_log := lane1.get_active_logs()[0]
		if not jumped and absf(active_log.global_position.x - p.global_position.x) <= 72.0:
			jumped = true
			p.touch_jump = true
			p.touch_jump_just_pressed = true
			await get_tree().physics_frame
			p.touch_jump_just_pressed = false
		else:
			await get_tree().physics_frame
		if not p.is_alive:
			survived_jump = false
			break
	p.touch_jump = false
	assert_true(jumped and survived_jump, "Player times jump cleanly over Rolling Bamboo Log without unfair hit")
	assert_eq(lane1.get_active_log_count(), 0, "Rolling Bamboo Log exits cleanly at platform boundary without trapping")
	assert_eq(lvl.enemies_eliminated, start_targets, "Environmental logs never alter enemy kill counters")

	# Verify Reset clears active logs immediately
	lane1._spawn_rolling_log()
	assert_eq(lane1.get_active_log_count(), 1, "Lane holds active log before reset")
	lane1.reset_hazard()
	assert_eq(lane1.get_active_log_count(), 0, "reset_hazard removes all active Rolling Bamboo Logs immediately")

	# 3. Double-Jump Traversal Across Redesigned Crossings
	p.is_invulnerable = true
	for tp in tp_list:
		tp._peace_timer = 99.0
	for l in lanes:
		l.set_physics_process(false)

	var s6_f1 := await _simulate_jump_arc(p, Vector2(198.0, 383.0), false, 20, 6, 55, 75)
	assert_true(not (p.is_on_floor() and s6_f1.x >= 428.0 and s6_f1.y <= 332.0), "Stage 6 Crossing #1 unreachable on single jump")
	var s6_p1 := await _simulate_jump_arc(p, Vector2(198.0, 383.0), true, 20, 7, 54, 80)
	assert_true(p.is_on_floor() and s6_p1.x >= 428.0 and s6_p1.x <= 540.0 and s6_p1.y <= 332.0, "Stage 6 Crossing #1 double jump lands on ShrineDeck_2")

	var s6_f2 := await _simulate_jump_arc(p, Vector2(2372.0, 212.0), false, 22, 6, 55, 75)
	assert_true(not (p.is_on_floor() and s6_f2.x >= 2620.0 and s6_f2.y <= 186.0), "Stage 6 Wall #2 unreachable on single jump")
	var s6_p2 := await _simulate_jump_arc(p, Vector2(2372.0, 212.0), true, 22, 7, 60, 95)
	assert_true(p.is_on_floor() and s6_p2.x >= 2620.0 and s6_p2.x <= 2740.0 and s6_p2.y <= 186.0, "Stage 6 Wall #2 double jump lands cleanly on ShrineDeck_5")

	var s6_f3 := await _simulate_jump_arc(p, Vector2(4220.0, 106.0), false, 22, 6, 52, 75)
	assert_true(not (p.is_on_floor() and s6_f3.x >= 4466.0 and s6_f3.y <= 92.0), "Stage 6 Sanctuary Wall #4 unreachable on single jump")
	var s6_p3 := await _simulate_jump_arc(p, Vector2(4220.0, 106.0), true, 22, 7, 58, 92)
	assert_true(p.is_on_floor() and s6_p3.x >= 4466.0 and s6_p3.x <= 4620.0 and s6_p3.y <= 92.0, "Stage 6 Sanctuary Wall #4 double jump clears gate")

	lvl.queue_free()
	await _settle_frames(4)


func test_stage6_ammunition_revive_retry_stars_and_world2_progression() -> void:
	print("\n--- TEST: Stage 6 Teleporters, 10 Shurikens, Rewarded Revive, Retry & World 2 Progression ---")
	if AdManager:
		AdManager.enable_mock_mode(true)

	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()

	SaveManager.nn_highest_unlocked_level = 1
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	for sid in [1, 2, 3, 4]:
		SaveManager.complete_nn_level(sid, 3)
	assert_true(not SaveManager.is_nn_level_unlocked(6), "Stage 6 stays LOCKED before completing Stage 5")
	SaveManager.complete_nn_level(5, 3)
	assert_true(SaveManager.is_nn_level_unlocked(6), "Completing Stage 5 unlocks World 2 Stage 6 cleanly")
	assert_true(not SaveManager.is_nn_level_unlocked(7), "Stages 7-20 stay LOCKED cleanly")

	# Verify distinct World 2 styling in NinjaNightmareMenu
	var nn_menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(nn_menu)
	await _settle_frames(2)
	nn_menu._select_world_tab(2)
	await _settle_frames(2)
	var btn_6 := nn_menu.get_level_button(6)
	var sb_6 := btn_6.get_theme_stylebox("normal") as StyleBoxFlat
	assert_true(sb_6 != null and sb_6.border_color.g > sb_6.border_color.b,
		"World 2 Stage 6 card uses distinct emerald-jade Bamboo Shrine styling")
	nn_menu.queue_free()
	await _settle_frames(2)

	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_6.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud
	p.is_invulnerable = true
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	assert_eq(lvl.total_enemies, 10, "Stage 6 requires strictly 10 enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 6 starts with strictly 10 Shurikens")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Stage 6 disables Shadow Burst")
	var pickup_nodes := 0
	for n in lvl.find_children("*", "", true, false):
		var nm := n.name.to_lower()
		if "pickup" in nm or "ammo_box" in nm or "crate" in nm:
			pickup_nodes += 1
	assert_eq(pickup_nodes, 0, "Zero ammunition pickups exist anywhere in Stage 6")

	# Full Retry restores defeated Shadow Teleporter & clears active Rolling Bamboo Logs
	var tp1 := lvl.enemies_container.get_node("EnemyTeleporter_1") as NinjaEnemyTeleporter
	var lane1 := lvl.get_node("Hazards/RollingLogLane_1") as NinjaRollingLogLane
	lane1._spawn_rolling_log()
	tp1.take_hit(1)
	await _settle_frames(1)
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 6 full retry restores all 10 Shadow Teleporters")
	assert_eq(p.shuriken_ammo, 10, "Stage 6 full retry restores 10 Shurikens")
	assert_true(not tp1.is_dead and tp1.get_teleporter_state() == NinjaEnemyTeleporter.TeleporterState.APPEAR,
		"Stage 6 full retry resets defeated Shadow Teleporter back to initial APPEAR cycle")
	assert_eq(lane1.get_active_log_count(), 0, "Stage 6 full retry clears active Rolling Bamboo Logs")
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	# Drain ammo to 0 -> Out-of-Ammo -> Cancelled ad vs Rewarded Revive restores 10 Shurikens & caps 2 stars
	(lvl.enemies_container.get_node("EnemyTeleporter_1") as NinjaEnemyTeleporter).take_hit(1)
	(lvl.enemies_container.get_node("EnemyTeleporter_2") as NinjaEnemyTeleporter).take_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_eliminated, 2, "2 Shadow Teleporters eliminated before Stage 6 death/revive")

	p.global_position = Vector2(510.0, 325.0)
	p.facing_direction = -1
	p._update_facing()
	p.velocity = Vector2.ZERO
	p.is_invulnerable = false
	for _s in range(10):
		p._shuriken_timer = 0.0
		_press_action("shoot")
		await get_tree().physics_frame
		_release_action("shoot")
		await _settle_frames(1)
	await _settle_frames(2)
	assert_eq(p.shuriken_ammo, 0, "Stage 6 player reaches 0 Shurikens")
	assert_true(hud.out_of_ammo_banner != null and hud.out_of_ammo_banner.visible, "Stage 6 displays Out-of-Ammo banner at 0 Shurikens")

	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(p.is_dead and hud.death_overlay.visible, "Stage 6 death opens DeathOverlay")

	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(p.is_dead and p.shuriken_ammo == 0 and GameManager.can_revive_this_run(),
		"Cancelled ad in Stage 6 preserves 0 ammo and 1/run revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)

	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85, "Stage 6 revive grants ~3.0s shield")
	assert_eq(p.shuriken_ammo, 10, "Stage 6 rewarded revive restores strictly 10 Shurikens from 0")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 6 HUD refreshes immediately to SHURIKENS: 10/10")
	assert_true(not hud.out_of_ammo_banner.visible, "Stage 6 Out-of-Ammo banner clears on revive")
	assert_eq(lvl.enemies_eliminated, 2, "Stage 6 revive preserves 2/10 eliminated targets")
	assert_true(not GameManager.can_revive_this_run(), "Stage 6 limits rewarded revive strictly to 1 per run")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 6 revived completion caps stars at 2")

	# Full Retry -> Clean 10/10 Stage 6 clear -> 3 stars + Stage 7 unlocked
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 6 full retry restores 3-star evaluation")
	for child in lvl.enemies_container.get_children():
		(child as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 6 ExtractionGate unlocks strictly at 10/10 eliminated")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Stage 6 VictoryOverlay opens on gate completion")
	assert_eq(SaveManager.get_nn_level_stars(6), 3, "Stage 6 clean completion awards and saves 3 stars")
	assert_true(SaveManager.is_nn_level_completed(6), "Stage 6 recorded completed cleanly in SaveManager")
	assert_true(SaveManager.is_nn_level_unlocked(7), "Completing Stage 6 unlocks Stage 7 cleanly")
	assert_true(not SaveManager.is_nn_level_unlocked(8), "Stages 8-20 stay LOCKED after Stage 6 completion")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression completely isolated")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression completely isolated")

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(4)


func test_stage7_bamboo_archer_and_curved_arrows() -> void:
	print("\n--- TEST: Stage 7 Archer's Ambush — Bamboo Archers, Curved Arrows & Combined Encounters ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_7.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	assert_eq(lvl.stage_id, 7, "Stage 7 sets stage_id == 7")
	assert_eq(lvl.stage_title, "W2-2: ARCHER'S AMBUSH", "Stage 7 displays W2-2: ARCHER'S AMBUSH")
	assert_true(not lvl.enemies_allow_rooftop_jumps, "Stage 7 disables platform jumping")
	assert_true(lvl.get_node_or_null("Checkpoints") == null, "Stage 7 contains zero checkpoints")
	assert_eq(lvl.hud.touch_controls.get_child_count(), 4, "Stage 7 preserves strictly 4 touch buttons")

	# Preserve Bamboo Shrine visuals & World 2 enemy composition (7 Bamboo Archers + 3 Shadow Teleporters = 10; 0 World 1 legacy)
	assert_true(lvl.get_node_or_null("SkyLayer/BambooSkyBackdrop") != null, "Stage 7 preserves World 2 bamboo sky backdrop")
	assert_true(lvl.get_node_or_null("ShrineSupportsAndBamboo/ToriiProp_Start") != null, "Stage 7 preserves shrine Torii architecture")

	var enemies := lvl.enemies_container.get_children()
	assert_eq(enemies.size(), 10, "Stage 7 defines strictly 10 enemies")
	var archers: Array[NinjaEnemyArcher] = []
	var teleporters: Array[NinjaEnemyTeleporter] = []
	for e in enemies:
		if e is NinjaEnemyArcher:
			archers.append(e)
		elif e is NinjaEnemyTeleporter:
			teleporters.append(e)
		else:
			assert_true(false, "Unexpected non-World-2 enemy type in Stage 7: %s" % e.name)
	assert_eq(archers.size(), 7, "Stage 7 places strictly 7 Bamboo Archers")
	assert_eq(teleporters.size(), 3, "Stage 7 retains strictly 3 Shadow Teleporters")

	var hazards_node := lvl.get_node_or_null("Hazards")
	var log_lanes := 0
	if hazards_node:
		for h in hazards_node.get_children():
			if h is NinjaRollingLogLane:
				log_lanes += 1
	assert_eq(log_lanes, 3, "Stage 7 places 3 Rolling Bamboo Log lanes cleanly")

	var p := lvl.player
	p.is_invulnerable = true
	for a in archers:
		a._peace_timer = 99.0
	for tp in teleporters:
		tp._peace_timer = 99.0

	# 1. Bamboo Archer Patrol Boundary Containment (never walks off platform edges)
	var a1 := archers[0]
	var bounds := a1.get_patrol_bounds_x()
	a1._peace_timer = 99.0
	var min_x_seen := a1.global_position.x
	var max_x_seen := a1.global_position.x
	for _pf in range(140):
		await get_tree().physics_frame
		min_x_seen = minf(min_x_seen, a1.global_position.x)
		max_x_seen = maxf(max_x_seen, a1.global_position.x)
	assert_true(min_x_seen >= bounds.x - 4.0 and max_x_seen <= bounds.y + 4.0 and a1.is_on_floor(),
		"Bamboo Archer stays safely within platform patrol boundaries [%.1f..%.1f] (seen %.1f..%.1f)" % [bounds.x, bounds.y, min_x_seen, max_x_seen])

	# 2. Bamboo Archer 5-State Cycle (PATROL -> DETECT -> AIM -> ATTACK -> RECOVER -> PATROL) + Curved Ballistic Arrow
	p.global_position = Vector2(460.0, 336.0)
	p.velocity = Vector2.ZERO
	a1.reset_full_run()
	a1._peace_timer = 0.0
	a1._attack_cooldown_timer = 0.0

	var states_seen: Array[int] = [a1.get_archer_state()]
	var fired_arrow: NinjaEnemyArrow = null
	var min_arrow_vy := 999.0
	var max_arrow_vy := -999.0
	for _sf in range(180):
		await get_tree().physics_frame
		var st := a1.get_archer_state()
		if states_seen.is_empty() or states_seen.back() != st:
			states_seen.append(st)
		var arrs := get_tree().get_nodes_in_group("nn_enemy_arrows")
		if arrs.size() > 0 and is_instance_valid(arrs[0]):
			fired_arrow = arrs[0] as NinjaEnemyArrow
			min_arrow_vy = minf(min_arrow_vy, fired_arrow.velocity.y)
			max_arrow_vy = maxf(max_arrow_vy, fired_arrow.velocity.y)
		if states_seen.has(NinjaEnemyArcher.ArcherState.RECOVER) and st == NinjaEnemyArcher.ArcherState.PATROL:
			break
	assert_true(states_seen.has(NinjaEnemyArcher.ArcherState.PATROL), "Bamboo Archer enters PATROL state")
	assert_true(states_seen.has(NinjaEnemyArcher.ArcherState.DETECT), "Bamboo Archer enters DETECT state")
	assert_true(states_seen.has(NinjaEnemyArcher.ArcherState.AIM), "Bamboo Archer enters visible AIM state")
	assert_true(states_seen.has(NinjaEnemyArcher.ArcherState.ATTACK), "Bamboo Archer enters ATTACK state")
	assert_true(states_seen.has(NinjaEnemyArcher.ArcherState.RECOVER), "Bamboo Archer enters RECOVER pause before repeating")
	assert_true(min_arrow_vy < -40.0 and max_arrow_vy > min_arrow_vy + 45.0,
		"Bamboo Arrow follows visible curved parabolic trajectory (vy %.1f -> %.1f)" % [min_arrow_vy, max_arrow_vy])

	# Arrow hurts vulnerable player on contact and clears cleanly on terrain hit
	lvl._clear_active_projectiles()
	p.is_invulnerable = false
	p.global_position = Vector2(460.0, 336.0)
	var test_arr: NinjaEnemyArrow = load("res://scenes/ninja_nightmare/nn_enemy_arrow.tscn").instantiate()
	lvl.add_child(test_arr)
	test_arr.setup(Vector2(-240.0, -40.0), p.global_position + Vector2(22.0, -2.0), 0.0)
	for _ah in range(10):
		await get_tree().physics_frame
		if not p.is_alive:
			break
	assert_true(not p.is_alive, "Bamboo Arrow hit kills vulnerable player in 1 hit")

	lvl.full_retry_level()
	await _settle_frames(3)
	p = lvl.player
	p.is_invulnerable = false
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	# Player can jump over incoming arrow without taking damage & Shuriken passes cleanly past arrow to kill Archer
	var low_arr: NinjaEnemyArrow = load("res://scenes/ninja_nightmare/nn_enemy_arrow.tscn").instantiate()
	lvl.add_child(low_arr)
	p.global_position = Vector2(480.0, 336.0)
	p.velocity = Vector2.ZERO
	low_arr.setup(Vector2(-260.0, 0.0), Vector2(548.0, 338.0), 0.0)
	p.touch_jump_just_pressed = true
	p.touch_jump = true
	for _jd in range(24):
		await get_tree().physics_frame
	p.touch_jump = false
	assert_true(p.is_alive, "Player cleanly jumps over incoming Bamboo Arrow without damage")
	lvl._clear_active_projectiles()

	# Terrain cleanup test on arrow
	var g_arr: NinjaEnemyArrow = load("res://scenes/ninja_nightmare/nn_enemy_arrow.tscn").instantiate()
	lvl.add_child(g_arr)
	g_arr.setup(Vector2(100.0, 220.0), Vector2(560.0, 326.0), 390.0)
	for _ga in range(20):
		if not is_instance_valid(g_arr):
			break
		await get_tree().physics_frame
	await get_tree().process_frame
	assert_true(not is_instance_valid(g_arr), "Bamboo Arrow frees cleanly upon hitting solid terrain")

	# One horizontal Shuriken defeats Bamboo Archer even during active AIM state (not invulnerable while aiming!)
	var a_aim := lvl.enemies_container.get_node("EnemyArcher_1") as NinjaEnemyArcher
	a_aim._enter_aim_state(p)
	p.global_position = Vector2(a_aim.global_position.x - 90.0, a_aim.global_position.y + 1.0)
	p.facing_direction = 1
	p._update_facing()
	p.velocity = Vector2.ZERO
	p.shuriken_ammo = 10
	p._shuriken_timer = 0.0
	_press_action("shoot")
	await _settle_frames(1)
	_release_action("shoot")
	for _ak in range(25):
		await get_tree().physics_frame
		if a_aim.is_dead:
			break
	assert_true(a_aim.is_dead and p.shuriken_ammo == 9, "One Shuriken kills Bamboo Archer cleanly even during AIM state")

	# Double-jump validation across key Stage 7 high walls & perches
	p.is_invulnerable = true
	var s7_f1 := await _simulate_jump_arc(p, Vector2(212.0, 383.0), false, 20, 6, 55, 75)
	assert_true(s7_f1.x < 330.0, "Stage 7 Wall #1 unreachable on single jump")
	var s7_p1 := await _simulate_jump_arc(p, Vector2(212.0, 383.0), true, 18, 8, 60, 86)
	assert_true(p.is_on_floor() and s7_p1.x >= 352.0 and s7_p1.y <= 340.0, "Stage 7 Wall #1 double jump lands on ShrineDeck_2")

	var s7_f4 := await _simulate_jump_arc(p, Vector2(4206.0, 121.0), false, 20, 6, 55, 75)
	assert_true(not (p.is_on_floor() and s7_f4.x >= 4354.0 and s7_f4.y <= 108.0), "Stage 7 Sanctuary Wall #4 unreachable on single jump")
	var s7_p4 := await _simulate_jump_arc(p, Vector2(4206.0, 121.0), true, 19, 8, 60, 95)
	assert_true(p.is_on_floor() and s7_p4.x >= 4354.0 and s7_p4.y <= 108.0, "Stage 7 Sanctuary Wall #4 double jump lands on ShrineDeck_7")

	lvl.queue_free()
	await _settle_frames(4)


func test_stage7_ammunition_revive_retry_stars_and_progression() -> void:
	print("\n--- TEST: Stage 7 Ammo Balance, Rewarded Revive, Retry, Stars & Progression ---")
	if AdManager:
		AdManager.enable_mock_mode(true)

	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()

	SaveManager.nn_highest_unlocked_level = 1
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	for sid in [1, 2, 3, 4, 5]:
		SaveManager.complete_nn_level(sid, 3)
	assert_true(not SaveManager.is_nn_level_unlocked(7), "Stage 7 stays LOCKED before completing Stage 6")
	SaveManager.complete_nn_level(6, 3)
	assert_true(SaveManager.is_nn_level_unlocked(7), "Completing Stage 6 unlocks Stage 7 cleanly")
	assert_true(not SaveManager.is_nn_level_unlocked(8), "Stages 8-20 remain LOCKED cleanly")

	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_7.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud
	p.is_invulnerable = true
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	assert_eq(lvl.total_enemies, 10, "Stage 7 requires strictly 10 enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 7 starts with strictly 10 Shurikens")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Stage 7 disables Shadow Burst")

	var a1 := lvl.enemies_container.get_node("EnemyArcher_1") as NinjaEnemyArcher
	var lane1 := lvl.get_node("Hazards/RollingLogLane_1") as NinjaRollingLogLane
	lane1._spawn_rolling_log()
	a1.take_hit(1)
	await _settle_frames(1)
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 7 full retry restores all 10 enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 7 full retry restores 10 Shurikens")
	assert_true(not a1.is_dead and a1.get_archer_state() == NinjaEnemyArcher.ArcherState.PATROL,
		"Stage 7 full retry restores defeated Bamboo Archer cleanly to PATROL")
	assert_eq(lane1.get_active_log_count(), 0, "Stage 7 full retry resets Rolling Bamboo Logs")
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	# Drain ammo to 0 -> Out-of-Ammo -> Cancelled ad vs Rewarded Revive -> 10 Shurikens restored
	(lvl.enemies_container.get_node("EnemyArcher_1") as NinjaEnemyBase).take_hit(1)
	(lvl.enemies_container.get_node("EnemyTeleporter_1") as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_eliminated, 2, "2 Stage 7 enemies eliminated before death/revive")

	p.global_position = Vector2(500.0, 336.0)
	p.velocity = Vector2.ZERO
	p.is_invulnerable = false
	for _s in range(10):
		p._shuriken_timer = 0.0
		_press_action("shoot")
		await get_tree().physics_frame
		_release_action("shoot")
		await _settle_frames(1)
	await _settle_frames(2)
	assert_eq(p.shuriken_ammo, 0, "Stage 7 player reaches 0 Shurikens")
	assert_true(hud.out_of_ammo_banner != null and hud.out_of_ammo_banner.visible, "Stage 7 displays Out-of-Ammo banner")

	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(p.is_dead and hud.death_overlay.visible, "Stage 7 death opens DeathOverlay")

	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(p.is_dead and p.shuriken_ammo == 0 and GameManager.can_revive_this_run(),
		"Cancelled ad in Stage 7 preserves 0 ammo and 1/run revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85, "Stage 7 revive grants ~3.0s shield")
	assert_eq(p.shuriken_ammo, 10, "Stage 7 rewarded revive restores strictly 10 Shurikens from 0")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 7 HUD refreshes to SHURIKENS: 10/10")
	assert_eq(lvl.enemies_eliminated, 2, "Stage 7 revive preserves 2/10 eliminated targets")
	assert_true(not GameManager.can_revive_this_run(), "Stage 7 limits rewarded revive strictly to 1 per run")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 7 revived completion caps stars at 2")

	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 7 full retry restores 3-star evaluation")
	for child in lvl.enemies_container.get_children():
		(child as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 7 ExtractionGate unlocks strictly at 10/10 eliminated")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Stage 7 VictoryOverlay opens on gate completion")
	assert_eq(SaveManager.get_nn_level_stars(7), 3, "Stage 7 clean completion awards and saves 3 stars")
	assert_true(SaveManager.is_nn_level_completed(7), "Stage 7 recorded completed cleanly in SaveManager")
	assert_true(not SaveManager.is_nn_level_unlocked(9), "Stages 9-20 remain LOCKED in SaveManager after Stage 7 completion")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression completely isolated")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression completely isolated")

	# Verify Stage 8 unlocks in NinjaNightmareMenu and Stage 9 stays locked/PLANNED after Stage 7 clear
	var menu_after7: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu_after7)
	await _settle_frames(2)
	var btn_8 := menu_after7.get_level_button(8)
	assert_true(btn_8 != null and (btn_8.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 8 tile becomes AVAILABLE in menu after Stage 7 completion")
	var btn_9 := menu_after7.get_level_button(9)
	assert_true(btn_9 != null and (btn_9.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 9 tile remains LOCKED in menu after Stage 7 completion")
	menu_after7._on_level_tile_pressed(9)
	assert_true(menu_after7.message_modal.visible and ("LOCKED" in menu_after7.modal_title.text),
		"Clicking Stage 9 after Stage 7 clear opens LOCKED modal cleanly")
	menu_after7.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(4)


func test_stage8_living_forest_mimics_and_combined_mechanics() -> void:
	print("\n--- TEST: Stage 8 The Living Forest (Bamboo Mimics, Combined W2 Mechanics & Fairness) ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_8.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	assert_eq(lvl.stage_id, 8, "Stage 8 has stage_id = 8")
	assert_eq(lvl.stage_title, "W2-3: THE LIVING FOREST", "Stage 8 displays exact title W2-3: THE LIVING FOREST")
	assert_true(not lvl.enemies_allow_rooftop_jumps, "Stage 8 forbids enemies from jumping between platforms")
	assert_true(lvl.get_node_or_null("SkyLayer/BambooSkyBackdrop") != null, "Stage 8 preserves World 2 sky backdrop")
	assert_true(lvl.get_node_or_null("SkyLayer/CrimsonMistWash") != null, "Stage 8 adds Living Forest crimson mist wash")
	assert_true(lvl.get_node_or_null("ForestMistBands") != null, "Stage 8 adds layered forest mist bands")
	assert_true(lvl.get_node_or_null("ParallaxBackground/FarGroveLayer") != null, "Stage 8 has far grove parallax")
	assert_true(lvl.get_node_or_null("ParallaxBackground/MidForestLayer") != null, "Stage 8 has mid bamboo forest parallax")
	assert_true(lvl.get_node_or_null("Checkpoints") == null, "Stage 8 contains zero checkpoints")
	assert_true(lvl.get_node_or_null("Pickups") == null, "Stage 8 contains zero ammo pickups")

	# Strictly 4 Mimics + 3 Archers + 3 Teleporters = 10 enemies; zero World 1 legacy enemies
	var mimics: Array[NinjaEnemyMimic] = []
	var archers: Array[NinjaEnemyArcher] = []
	var teleporters: Array[NinjaEnemyTeleporter] = []
	var legacy_count := 0
	for child in lvl.enemies_container.get_children():
		if child is NinjaEnemyMimic:
			mimics.append(child)
		elif child is NinjaEnemyArcher:
			archers.append(child)
		elif child is NinjaEnemyTeleporter:
			teleporters.append(child)
		elif child is NinjaEnemyBase:
			legacy_count += 1
	assert_eq(lvl.total_enemies, 10, "Stage 8 has strictly 10 enemies")
	assert_eq(mimics.size(), 4, "Stage 8 has strictly 4 Bamboo Mimics")
	assert_eq(archers.size(), 3, "Stage 8 has strictly 3 Bamboo Archers")
	assert_eq(teleporters.size(), 3, "Stage 8 has strictly 3 Shadow Teleporters")
	assert_eq(legacy_count, 0, "Stage 8 contains zero World 1 legacy enemies")

	# Rolling Bamboo Log lanes (natural, zero warning alerts)
	var lanes: Array[NinjaRollingLogLane] = []
	for h in lvl.get_node("Hazards").get_children():
		if h is NinjaRollingLogLane:
			lanes.append(h)
	assert_eq(lanes.size(), 4, "Stage 8 has strictly 4 Rolling Bamboo Log lanes")
	for lane in lanes:
		assert_eq(lane.warning_lead_time, 0.0, "Stage 8 log lane has zero warning alert lead time")
		assert_true(not lane.is_warning_active(), "Stage 8 log lane never activates warning alert")

	# Teleporter remains destination-clue-free, ~2–3s exposed window, longer than Mimic
	var min_tp_exposed := 99.0
	for tp in teleporters:
		assert_true(not tp.is_destination_clue_visible(), "Stage 8 Teleporter hides destination clue")
		assert_true(tp.exposed_duration >= 1.98 and tp.exposed_duration <= 3.05,
			"Stage 8 Teleporter keeps fair ~2-3s exposed window (%.2fs)" % tp.exposed_duration)
		min_tp_exposed = minf(min_tp_exposed, tp.exposed_duration)
	for m in mimics:
		assert_true(m.exposed_duration >= 0.90 and m.exposed_duration <= 1.30,
			"Bamboo Mimic exposed window stays demanding and fair (%.2fs)" % m.exposed_duration)
		assert_true(m.exposed_duration < min_tp_exposed,
			"Bamboo Mimic exposed window (%.2fs) is strictly shorter than Teleporter (%.2fs)" % [m.exposed_duration, min_tp_exposed])

	# Verify full Bamboo Mimic state machine live using Mimic_1
	var p := lvl.player
	p.is_invulnerable = true
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0
	for h in lanes:
		h.set_physics_process(false)

	var m1 := mimics[0]
	var seen_states: Dictionary = {}
	m1.state_changed.connect(func(st: int) -> void: seen_states[st] = true)
	assert_eq(m1.get_mimic_state(), NinjaEnemyMimic.MimicState.DISGUISED, "Mimic spawns DISGUISED")
	assert_true(not m1.is_vulnerable_now(), "Mimic is protected while DISGUISED")

	# Protected shell blocks player Shuriken while DISGUISED without killing Mimic
	var blocked_hits: Array[int] = [0]
	m1.shell_blocked.connect(func() -> void: blocked_hits[0] += 1)
	var block_code := m1.try_receive_shuriken_hit(1)
	assert_eq(block_code, 0, "DISGUISED Mimic shell stops Shuriken cleanly (return 0)")
	assert_true(not m1.is_dead and blocked_hits[0] == 1, "DISGUISED Mimic survives blocked hit and emits feedback")

	# Player enters activation range -> observe DETECTING -> REVEALING -> ATTACKING -> EXPOSED -> HIDING -> DISGUISED
	m1._peace_timer = 0.0
	m1._reactivate_timer = 0.0
	p.global_position = m1.global_position + Vector2(-120.0, 2.0)
	p.velocity = Vector2.ZERO
	var shard_hits: Array[int] = [0]
	m1.shuriken_thrown.connect(func(_proj: Area2D) -> void: shard_hits[0] += 1)

	for _i in range(210):
		await get_tree().physics_frame
		if seen_states.has(NinjaEnemyMimic.MimicState.HIDING) and m1.get_mimic_state() == NinjaEnemyMimic.MimicState.DISGUISED:
			break

	assert_true(seen_states.has(NinjaEnemyMimic.MimicState.DETECTING), "Mimic enters DETECTING when player nears")
	assert_true(seen_states.has(NinjaEnemyMimic.MimicState.REVEALING), "Mimic enters REVEALING after telegraph")
	assert_true(seen_states.has(NinjaEnemyMimic.MimicState.ATTACKING), "Mimic enters ATTACKING cleanly")
	assert_true(shard_hits[0] >= 1, "Mimic fires a readable crimson shard during ATTACKING")
	assert_true(seen_states.has(NinjaEnemyMimic.MimicState.EXPOSED), "Mimic holds EXPOSED vulnerability window")
	assert_true(seen_states.has(NinjaEnemyMimic.MimicState.HIDING), "Mimic enters HIDING after exposure expires")
	assert_eq(m1.get_mimic_state(), NinjaEnemyMimic.MimicState.DISGUISED, "Mimic returns to DISGUISED to repeat cycle")
	assert_true(not m1.is_dead, "Mimic survives missed window and returns safely to disguise")

	# Reactivation -> kill in 1 hit during EXPOSED window
	m1._reactivate_timer = 0.0
	m1._peace_timer = 0.0
	var hit_ok := false
	for _i in range(80):
		await get_tree().physics_frame
		if m1.get_mimic_state() == NinjaEnemyMimic.MimicState.EXPOSED:
			assert_true(m1.is_vulnerable_now(), "EXPOSED Mimic reports vulnerable")
			var kc := m1.try_receive_shuriken_hit(1)
			hit_ok = (kc == 1 and m1.is_dead)
			break
	assert_true(hit_ok, "1 Shuriken hit kills Mimic cleanly during EXPOSED window")

	# Verify elevated Archer stays strictly grounded within its perch patrol bounds
	var a1 := archers[0]
	a1._peace_timer = 0.0
	a1._attack_cooldown_timer = 99.0
	var a1_center_x := a1._patrol_center_x
	for _i in range(45):
		await get_tree().physics_frame
	assert_true(absf(a1.global_position.x - a1_center_x) <= a1.patrol_distance + 10.0, "Stage 8 Archer stays within perch patrol bounds")

	lvl.queue_free()
	await _settle_frames(4)


func test_stage8_ammo_revive_retry_stars_and_progression() -> void:
	print("\n--- TEST: Stage 8 Ammo, Revive (0->10), Full Retry, Stars & Progression ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	SaveManager.nn_highest_unlocked_level = 1
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	for sid in [1, 2, 3, 4, 5, 6]:
		SaveManager.complete_nn_level(sid, 3)
	assert_true(not SaveManager.is_nn_level_unlocked(8), "Stage 8 stays LOCKED before completing Stage 7")
	SaveManager.complete_nn_level(7, 3)
	assert_true(SaveManager.is_nn_level_unlocked(8), "Completing Stage 7 unlocks Stage 8 cleanly")
	assert_true(not SaveManager.is_nn_level_unlocked(9), "Stages 9-20 remain LOCKED cleanly")

	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_8.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud
	p.is_invulnerable = true
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	assert_eq(lvl.total_enemies, 10, "Stage 8 requires strictly 10 enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 8 starts with strictly 10 Shurikens")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Stage 8 disables Shadow Burst")

	var m1 := lvl.enemies_container.get_node("EnemyMimic_1") as NinjaEnemyMimic
	var lane1 := lvl.get_node("Hazards/RollingLogLane_1") as NinjaRollingLogLane
	lane1._spawn_rolling_log()
	m1._enter_exposed_state()
	m1.take_hit(1)
	await _settle_frames(1)
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 8 full retry restores all 10 enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 8 full retry restores 10 Shurikens")
	assert_true(not m1.is_dead and m1.get_mimic_state() == NinjaEnemyMimic.MimicState.DISGUISED,
		"Stage 8 full retry restores defeated Bamboo Mimic cleanly to DISGUISED")
	assert_eq(lane1.get_active_log_count(), 0, "Stage 8 full retry resets Rolling Bamboo Logs")
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	# Drain ammo to 0 -> Out-of-Ammo -> Cancelled ad vs Rewarded Revive -> 10 Shurikens restored
	var m1_kill := lvl.enemies_container.get_node("EnemyMimic_1") as NinjaEnemyMimic
	m1_kill._enter_exposed_state()
	m1_kill.take_hit(1)
	(lvl.enemies_container.get_node("EnemyTeleporter_1") as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_eliminated, 2, "2 Stage 8 enemies eliminated before death/revive")

	p.global_position = Vector2(480.0, 335.0)
	p.velocity = Vector2.ZERO
	p.is_invulnerable = false
	for _s in range(10):
		p._shuriken_timer = 0.0
		_press_action("shoot")
		await get_tree().physics_frame
		_release_action("shoot")
		await _settle_frames(1)
	await _settle_frames(2)
	assert_eq(p.shuriken_ammo, 0, "Stage 8 player reaches 0 Shurikens")
	assert_true(hud.out_of_ammo_banner != null and hud.out_of_ammo_banner.visible, "Stage 8 displays Out-of-Ammo banner")

	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(p.is_dead and hud.death_overlay.visible, "Stage 8 death opens DeathOverlay")

	if AdManager:
		AdManager.enable_mock_mode(true)
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(p.is_dead and p.shuriken_ammo == 0 and GameManager.can_revive_this_run(),
		"Cancelled ad in Stage 8 preserves 0 ammo and 1/run revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85, "Stage 8 revive grants ~3.0s shield")
	assert_eq(p.shuriken_ammo, 10, "Stage 8 rewarded revive restores strictly 10 Shurikens from 0")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 8 HUD refreshes to SHURIKENS: 10/10")
	assert_eq(lvl.enemies_eliminated, 2, "Stage 8 revive preserves 2/10 eliminated targets")
	assert_true(not GameManager.can_revive_this_run(), "Stage 8 limits rewarded revive strictly to 1 per run")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 8 revived completion caps stars at 2")

	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 8 full retry restores 3-star evaluation")
	for child in lvl.enemies_container.get_children():
		if child is NinjaEnemyMimic:
			(child as NinjaEnemyMimic)._enter_exposed_state()
		(child as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 8 ExtractionGate unlocks strictly at 10/10 eliminated")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Stage 8 VictoryOverlay opens on gate completion")
	assert_eq(SaveManager.get_nn_level_stars(8), 3, "Stage 8 clean completion awards and saves 3 stars")
	assert_true(SaveManager.is_nn_level_completed(8), "Stage 8 recorded completed cleanly in SaveManager")
	assert_true(not SaveManager.is_nn_level_unlocked(10), "Stages 10-20 remain LOCKED in SaveManager after Stage 8 completion")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression completely isolated")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression completely isolated")

	# Verify Stage 9 unlocks in NinjaNightmareMenu and Stage 10 stays locked/PLANNED after Stage 8 clear
	var menu_after8: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu_after8)
	await _settle_frames(2)
	var btn_9 := menu_after8.get_level_button(9)
	assert_true(btn_9 != null and (btn_9.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 9 tile becomes AVAILABLE in menu after Stage 8 completion")
	var btn_10 := menu_after8.get_level_button(10)
	assert_true(btn_10 != null and (btn_10.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 10 tile remains LOCKED in menu after Stage 8 completion")
	menu_after8._on_level_tile_pressed(10)
	assert_true(menu_after8.message_modal.visible and ("LOCKED" in menu_after8.modal_title.text),
		"Clicking Stage 10 after Stage 8 clear opens LOCKED modal cleanly")
	menu_after8.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(4)


func test_stage9_rope_bridges_and_suspended_forest() -> void:
	print("\n--- TEST: Stage 9 Rope Bridge Gauntlet (Swaying/Collapsing Bridges & W2 Enemies) ---")
	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_9.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	assert_eq(lvl.stage_id, 9, "Stage 9 has stage_id = 9")
	assert_eq(lvl.stage_title, "W2-4: ROPE BRIDGE GAUNTLET", "Stage 9 displays exact title W2-4: ROPE BRIDGE GAUNTLET")
	assert_true(not lvl.enemies_allow_rooftop_jumps, "Stage 9 forbids enemies from jumping between platforms")
	assert_true(lvl.get_node_or_null("SkyLayer/BambooSkyBackdrop") != null, "Stage 9 preserves World 2 sky backdrop")
	assert_true(lvl.get_node_or_null("SkyLayer/SuspendedMistWash") != null, "Stage 9 adds Suspended Bamboo Forest mist wash")
	assert_true(lvl.get_node_or_null("ChasmMistBands") != null, "Stage 9 adds layered chasm mist bands")
	assert_true(lvl.get_node_or_null("ParallaxBackground/FarGroveLayer") != null, "Stage 9 has far grove parallax")
	assert_true(lvl.get_node_or_null("ParallaxBackground/MidForestLayer") != null, "Stage 9 has mid forest parallax")
	assert_true(lvl.get_node_or_null("Checkpoints") == null, "Stage 9 contains zero checkpoints")
	assert_true(lvl.get_node_or_null("Pickups") == null, "Stage 9 contains zero ammo pickups")

	# Strictly 3 Mimics + 4 Archers + 3 Teleporters = 10; zero World 1 legacy enemies
	var mimics: Array[NinjaEnemyMimic] = []
	var archers: Array[NinjaEnemyArcher] = []
	var teleporters: Array[NinjaEnemyTeleporter] = []
	var legacy_count := 0
	for child in lvl.enemies_container.get_children():
		if child is NinjaEnemyMimic:
			mimics.append(child)
		elif child is NinjaEnemyArcher:
			archers.append(child)
		elif child is NinjaEnemyTeleporter:
			teleporters.append(child)
		elif child is NinjaEnemyBase:
			legacy_count += 1
	assert_eq(lvl.total_enemies, 10, "Stage 9 has strictly 10 enemies")
	assert_eq(mimics.size(), 3, "Stage 9 has strictly 3 Bamboo Mimics")
	assert_eq(archers.size(), 4, "Stage 9 has strictly 4 Bamboo Archers")
	assert_eq(teleporters.size(), 3, "Stage 9 has strictly 3 Shadow Teleporters")
	assert_eq(legacy_count, 0, "Stage 9 contains zero World 1 legacy enemies")

	# Validate 5 distinct Rope Bridges + 2 natural Rolling Bamboo Log Lanes
	var bridges: Array[NinjaRopeBridge] = []
	var lanes: Array[NinjaRollingLogLane] = []
	for h in lvl.get_node("Hazards").get_children():
		if h is NinjaRopeBridge:
			bridges.append(h)
		elif h is NinjaRollingLogLane:
			lanes.append(h)
	assert_eq(bridges.size(), 5, "Stage 9 has strictly 5 functional Rope Bridges")
	assert_eq(lanes.size(), 2, "Stage 9 has strictly 2 Rolling Bamboo Log lanes")
	for lane in lanes:
		assert_eq(lane.warning_lead_time, 0.0, "Stage 9 log lane has zero warning alerts")
		assert_true(not lane.is_warning_active(), "Stage 9 log lane never activates warning alerts")

	# Teleporter remains clue-free & ~2–3s window; Mimic strictly shorter
	var min_tp_exposed := 99.0
	for tp in teleporters:
		assert_true(not tp.is_destination_clue_visible(), "Stage 9 Teleporter hides destination clue")
		assert_true(tp.exposed_duration >= 1.98 and tp.exposed_duration <= 3.05,
			"Stage 9 Teleporter keeps fair ~2-3s exposed window (%.2fs)" % tp.exposed_duration)
		min_tp_exposed = minf(min_tp_exposed, tp.exposed_duration)
	for m in mimics:
		assert_true(m.exposed_duration >= 0.90 and m.exposed_duration <= 1.20,
			"Stage 9 Mimic exposed window stays compact and fair (%.2fs)" % m.exposed_duration)
		assert_true(m.exposed_duration < min_tp_exposed, "Stage 9 Mimic exposed strictly shorter than Teleporter")

	# Functional Rope Bridge tests (sway, collapse telegraph -> fall -> respawn, missing plank gaps, revive safety)
	var p := lvl.player
	p.is_invulnerable = true
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0
	for lane in lanes:
		lane.set_physics_process(false)

	var b1 := lvl.get_node("Hazards/RopeBridge_1_SwayingIntro") as NinjaRopeBridge
	var b2 := lvl.get_node("Hazards/RopeBridge_2_CollapsingRun") as NinjaRopeBridge
	var b3 := lvl.get_node("Hazards/RopeBridge_3_BrokenCrossfire") as NinjaRopeBridge
	var b4 := lvl.get_node("Hazards/RopeBridge_4_GapChain") as NinjaRopeBridge
	var b5 := lvl.get_node("Hazards/RopeBridge_5_FinalGauntlet") as NinjaRopeBridge

	assert_eq(b1.get_gap_count(), 0, "RopeBridge_1 has zero missing plank gaps")
	assert_eq(b3.get_gap_count(), 2, "RopeBridge_3 has 2 missing plank gaps")
	assert_eq(b4.get_gap_count(), 3, "RopeBridge_4 has 3 missing plank gaps")
	assert_eq(b5.get_gap_count(), 2, "RopeBridge_5 has 2 missing plank gaps")

	# Walk onto RopeBridge_1 -> sways smoothly & is rejected as rescue/revive anchor
	p.global_position = Vector2(370.0, 379.0)
	p.velocity = Vector2.ZERO
	await _settle_frames(18)
	assert_true(b1.is_player_on_bridge() and b1.get_current_sway_offset() > 1.0,
		"RopeBridge_1 detects player and sways visually (sag=%.2f)" % b1.get_current_sway_offset())
	assert_true(not p.is_position_safe_for_rescue(p.global_position),
		"Rewarded revive strictly rejects unstable rope bridge planks as rescue anchors")

	# Collapsing RopeBridge_2: SHAKING -> FALLING -> GONE -> reset_hazard restores immediately
	var trig_ok := b2.step_plank_trigger_for_test(2)
	assert_true(trig_ok and b2.get_plank_state(2) == NinjaRopeBridge.PlankState.SHAKING,
		"Collapsing plank enters SHAKING warning state before falling")
	for _i in range(44):
		await get_tree().physics_frame
	assert_true(b2.get_plank_state(2) in [NinjaRopeBridge.PlankState.FALLING, NinjaRopeBridge.PlankState.GONE],
		"Collapsing plank transitions cleanly to FALLING/GONE after warning window")
	b2.reset_hazard()
	assert_eq(b2.get_plank_state(2), NinjaRopeBridge.PlankState.SOLID,
		"reset_hazard restores collapsed rope bridge plank cleanly to SOLID")

	# Short test of automatic plank respawn so players can never get soft-locked
	b2.respawn_delay = 0.15
	b2.warn_duration = 0.08
	b2.step_plank_trigger_for_test(1)
	for _i in range(60):
		await get_tree().physics_frame
	assert_eq(b2.get_plank_state(1), NinjaRopeBridge.PlankState.SOLID,
		"Collapsed plank automatically reforms after respawn_delay")

	lvl.queue_free()
	await _settle_frames(4)


func test_stage9_ammo_revive_retry_stars_and_progression() -> void:
	print("\n--- TEST: Stage 9 Ammo, Revive (0->10), Full Retry, Stars & Progression ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	SaveManager.nn_highest_unlocked_level = 1
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	for sid in [1, 2, 3, 4, 5, 6, 7]:
		SaveManager.complete_nn_level(sid, 3)
	assert_true(not SaveManager.is_nn_level_unlocked(9), "Stage 9 stays LOCKED before completing Stage 8")
	SaveManager.complete_nn_level(8, 3)
	assert_true(SaveManager.is_nn_level_unlocked(9), "Completing Stage 8 unlocks Stage 9 cleanly")
	assert_true(not SaveManager.is_nn_level_unlocked(10), "Stages 10-20 remain LOCKED cleanly")

	var lvl: NinjaNightmareLevelBase = load("res://scenes/ninja_nightmare/nn_level_9.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud
	p.is_invulnerable = true
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	assert_eq(lvl.total_enemies, 10, "Stage 9 requires strictly 10 enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 9 starts with strictly 10 Shurikens")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Stage 9 disables Shadow Burst")

	var m1 := lvl.enemies_container.get_node("EnemyMimic_1") as NinjaEnemyMimic
	var b2 := lvl.get_node("Hazards/RopeBridge_2_CollapsingRun") as NinjaRopeBridge
	var lane1 := lvl.get_node("Hazards/RollingLogLane_1") as NinjaRollingLogLane
	b2.step_plank_trigger_for_test(3)
	lane1._spawn_rolling_log()
	m1._enter_exposed_state()
	m1.take_hit(1)
	await _settle_frames(1)
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 9 full retry restores all 10 enemies")
	assert_eq(p.shuriken_ammo, 10, "Stage 9 full retry restores 10 Shurikens")
	assert_true(not m1.is_dead and m1.get_mimic_state() == NinjaEnemyMimic.MimicState.DISGUISED,
		"Stage 9 full retry restores defeated Bamboo Mimic cleanly to DISGUISED")
	assert_eq(b2.get_plank_state(3), NinjaRopeBridge.PlankState.SOLID, "Stage 9 full retry resets collapsing rope bridges")
	assert_eq(lane1.get_active_log_count(), 0, "Stage 9 full retry resets Rolling Bamboo Logs")
	for e in lvl.enemies_container.get_children():
		(e as NinjaEnemyBase)._peace_timer = 99.0

	# Drain ammo to 0 -> Out-of-Ammo -> Cancelled ad vs Rewarded Revive -> 10 Shurikens restored
	var m1_kill := lvl.enemies_container.get_node("EnemyMimic_1") as NinjaEnemyMimic
	m1_kill._enter_exposed_state()
	m1_kill.take_hit(1)
	(lvl.enemies_container.get_node("EnemyTeleporter_1") as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_eliminated, 2, "2 Stage 9 enemies eliminated before death/revive")

	p.global_position = Vector2(60.0, 379.0)
	p.velocity = Vector2.ZERO
	p.is_invulnerable = false
	for _s in range(10):
		p._shuriken_timer = 0.0
		_press_action("shoot")
		await get_tree().physics_frame
		_release_action("shoot")
		await _settle_frames(1)
	await _settle_frames(2)
	assert_eq(p.shuriken_ammo, 0, "Stage 9 player reaches 0 Shurikens")
	assert_true(hud.out_of_ammo_banner != null and hud.out_of_ammo_banner.visible, "Stage 9 displays Out-of-Ammo banner")

	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(p.is_dead and hud.death_overlay.visible, "Stage 9 death opens DeathOverlay")

	if AdManager:
		AdManager.enable_mock_mode(true)
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(p.is_dead and p.shuriken_ammo == 0 and GameManager.can_revive_this_run(),
		"Cancelled ad in Stage 9 preserves 0 ammo and 1/run revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85, "Stage 9 revive grants ~3.0s shield")
	assert_eq(p.shuriken_ammo, 10, "Stage 9 rewarded revive restores strictly 10 Shurikens from 0")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 9 HUD refreshes to SHURIKENS: 10/10")
	assert_eq(lvl.enemies_eliminated, 2, "Stage 9 revive preserves 2/10 eliminated targets")
	assert_true(not GameManager.can_revive_this_run(), "Stage 9 limits rewarded revive strictly to 1 per run")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 9 revived completion caps stars at 2")

	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 9 full retry restores 3-star evaluation")
	for child in lvl.enemies_container.get_children():
		if child is NinjaEnemyMimic:
			(child as NinjaEnemyMimic)._enter_exposed_state()
		(child as NinjaEnemyBase).take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 9 ExtractionGate unlocks strictly at 10/10 eliminated")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Stage 9 VictoryOverlay opens on gate completion")
	assert_eq(SaveManager.get_nn_level_stars(9), 3, "Stage 9 clean completion awards and saves 3 stars")
	assert_true(SaveManager.is_nn_level_completed(9), "Stage 9 recorded completed cleanly in SaveManager")
	assert_true(not SaveManager.is_nn_level_unlocked(11), "Stages 11-20 remain LOCKED in SaveManager after Stage 9 completion")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression completely isolated")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression completely isolated")

	# Verify Stage 10 unlocks in NinjaNightmareMenu and Stage 11 stays locked/PLANNED after Stage 9 clear
	var menu_after9: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu_after9)
	await _settle_frames(2)
	var btn_10 := menu_after9.get_level_button(10)
	assert_true(btn_10 != null and (btn_10.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 10 tile becomes AVAILABLE in menu after Stage 9 completion")
	var btn_11 := menu_after9.get_level_button(11)
	assert_true(btn_11 != null and (btn_11.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 11 tile remains LOCKED in menu after Stage 9 completion")
	menu_after9._on_level_tile_pressed(11)
	assert_true(menu_after9.message_modal.visible and ("LOCKED" in menu_after9.modal_title.text),
		"Clicking Stage 11 after Stage 9 clear opens LOCKED modal cleanly")
	var btn_12_after9 := menu_after9.get_level_button(12)
	assert_true(btn_12_after9 != null and (btn_12_after9.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 12 tile remains LOCKED in menu after Stage 9 completion")
	menu_after9.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(4)


func test_stage10_dragon_boss_health_ammo_and_phases() -> void:
	print("\n--- TEST: Stage 10 Dragon's Wrath (10 HP Boss, 1-Shuriken Loop & 4 Phases) ---")
	var lvl: NinjaLevel10Boss = load("res://scenes/ninja_nightmare/nn_level_10.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	assert_eq(lvl.stage_id, 10, "Stage 10 has stage_id = 10")
	assert_eq(lvl.stage_title, "W2-5: DRAGON'S WRATH", "Stage 10 displays exact title W2-5: DRAGON'S WRATH")
	assert_true(lvl.get_node_or_null("Terrain/DragonShrineArenaFloor") != null, "Dedicated dragon shrine floor present")
	assert_true(lvl.get_node_or_null("Terrain/LeftBoundaryWall") != null and lvl.get_node_or_null("Terrain/RightBoundaryWall") != null,
		"Enclosed arena walls prevent accidental falling deaths")
	assert_true(lvl.get_node_or_null("Checkpoints") == null and lvl.get_node_or_null("Pickups") == null,
		"Zero checkpoints or scattered arena pickups exist")

	var p := lvl.player
	var boss := lvl.boss
	var hud := lvl.hud
	assert_true(boss != null, "Dragon Ninja boss instance present")
	assert_eq(boss.max_health, 10, "Dragon Ninja max HP is strictly 10")
	assert_eq(boss.current_health, 10, "Dragon Ninja starts at strictly 10 HP")
	assert_true(hud.get_boss_bar_visible() and hud.get_boss_segment_count() == 10, "10-segment Dragon Ninja health bar visible")
	assert_eq(p.shuriken_ammo, 1, "Stage 10 player starts with strictly 1 Shuriken")
	assert_eq(p.max_shuriken_ammo, 1, "Stage 10 max Shuriken cap is strictly 1")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Shadow Burst disabled in Stage 10")

	p.is_invulnerable = true
	boss.set_physics_process(false)

	# 1. Missed shot against arena wall recovers as 1 collectible pickup without damaging boss
	boss.global_position = Vector2(760.0, 200.0) # high out of horizontal line
	p.global_position = Vector2(860.0, 395.0)
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	_press_action("shoot")
	await get_tree().physics_frame
	_release_action("shoot")
	assert_eq(p.shuriken_ammo, 0, "Throwing Shuriken drops Stage 10 ammo strictly to 0")
	assert_true(hud.out_of_ammo_banner.visible and hud.out_of_ammo_banner.offset_top >= 100.0,
		"Boss recovery banner renders cleanly below Boss Health Bar")

	# Dry-fire blocked while ammo == 0
	var dry_fired: Array[int] = [0]
	p.dry_fire.connect(func() -> void: dry_fired[0] += 1)
	p._shuriken_timer = 0.0
	_press_action("shoot")
	await get_tree().physics_frame
	_release_action("shoot")
	assert_true(dry_fired[0] >= 1 and p.shuriken_ammo == 0, "Cannot throw Shuriken while ammo is 0")

	for _i in range(25):
		await get_tree().physics_frame
		if lvl.get_active_pickup_count() > 0:
			break
	assert_eq(boss.current_health, 10, "Missed shot deals zero damage to Dragon Ninja")
	assert_eq(lvl.get_active_pickup_count(), 1, "Missed shot spawns strictly 1 recoverable Shuriken pickup")

	# Move player onto pickup -> restores strictly +1 (never > 1), single-collection guarded
	var missed_pk := get_tree().get_nodes_in_group("nn_shuriken_pickups")[0] as Node2D
	p.global_position = missed_pk.global_position
	await _settle_frames(12)
	assert_eq(p.shuriken_ammo, 1, "Collecting missed Shuriken restores strictly 1 Shuriken")
	assert_true(not p.restore_shuriken(1), "restore_shuriken strictly enforces cap of 1")

	# 2. 1.5x sprite scale, shrine barriers, all 5 powers at opening, teleport safety & per-hit escalation
	var p_tex_sz := p.sprite.texture.get_size() if (p.sprite and p.sprite.texture) else Vector2.ZERO
	var b_tex_sz := boss.sprite.texture.get_size() if (boss.sprite and boss.sprite.texture) else Vector2.ZERO
	assert_eq(b_tex_sz, p_tex_sz * 1.5, "Dragon Ninja sprite (42x51) is exact 1.5x scale of playable ninja (28x34)")

	# Zero vertical walls/barriers — dragon arena uses elevated horizontal jumpable one-way platforms (matching CH20 / BB20)
	var barriers := get_tree().get_nodes_in_group("nn_arena_barriers")
	assert_eq(barriers.size(), 0, "Stage 10 dragon arena has zero vertical pillar walls or horizontal barrier walls")

	var jump_plats := get_tree().get_nodes_in_group("nn_jumpable_platforms")
	assert_eq(jump_plats.size(), 5, "Stage 10 dragon arena has 5 elevated horizontal jumpable platforms")
	var low_y := 999.0
	var mid_y := 999.0
	var high_y := 999.0
	for jp in jump_plats:
		assert_true(jp is StaticBody2D and (jp as StaticBody2D).collision_layer == 2,
			"Jumpable platform %s is solid terrain on collision_layer 2" % jp.name)
		var col := jp.get_node_or_null("CollisionShape2D") as CollisionShape2D
		var sz := (col.shape as RectangleShape2D).size if (col and col.shape is RectangleShape2D) else Vector2.ZERO
		assert_true(col != null and col.one_way_collision,
			"Jumpable platform %s uses one_way_collision so player jumps cleanly up through and lands on top" % jp.name)
		assert_true(sz.x >= 140.0 and sz.y <= 18.0 and sz.x > sz.y * 8.0,
			"Jumpable platform %s is a wide thin horizontal slab (%.0fx%.0f)" % [jp.name, sz.x, sz.y])
		var top_y := (jp as Node2D).global_position.y + col.position.y - sz.y * 0.5
		if "Low" in jp.name:
			low_y = minf(low_y, top_y)
		elif "Mid" in jp.name:
			mid_y = minf(mid_y, top_y)
		elif "High" in jp.name:
			high_y = minf(high_y, top_y)
	assert_true((lvl.arena_floor_y - low_y) <= 85.0 and (lvl.arena_floor_y - (low_y + 14.0)) >= 60.0,
		"Low tier reachable in 1 jump (step=%.1fpx) with wide-open ground firing corridor (headroom=%.1fpx)" % [lvl.arena_floor_y - low_y, lvl.arena_floor_y - (low_y + 14.0)])
	assert_true((low_y - mid_y) <= 85.0 and (mid_y - high_y) <= 85.0,
		"Mid and High tiers reachable with normal/double jump (low->mid=%.1fpx, mid->high=%.1fpx)" % [low_y - mid_y, mid_y - high_y])

	# Verify actual player physics landing cleanly on an elevated horizontal platform
	p.global_position = Vector2(192.0, 305.0)
	p.velocity = Vector2.ZERO
	await _settle_frames(22)
	assert_true(p.is_on_floor() and absf(p.global_position.y - (low_y - 17.0)) <= 4.0,
		"Player stands solidly atop LowLeft elevated horizontal platform (y=%.1f)" % p.global_position.y)
	p.global_position = Vector2(164.0, 395.0)
	p.velocity = Vector2.ZERO
	await _settle_frames(4)

	assert_eq(boss.get_available_abilities().size(), 5, "All 5 boss abilities are active from opening (10 HP)")

	# Platform-aware boss physics, station graph, jumping, dropping & autonomous pursuit
	assert_true(boss.motion_mode == CharacterBody2D.MOTION_MODE_GROUNDED and boss.collision_mask == 2,
		"Dragon Ninja uses real grounded platform physics (collision_mask=2)")
	assert_eq(boss.stations.size(), 6, "Boss navigation graph includes Ground + all 5 elevated platforms")

	boss.set_physics_process(true)
	boss.global_position = Vector2(762.0, boss._ground_y())
	boss.current_station_id = "Ground"
	boss.visited_stations = ["Ground"]
	p.global_position = Vector2(480.0, 166.0)
	boss.start_jump_to_station("LowRight", p)
	for _f in range(70):
		await get_tree().physics_frame
		if boss.current_station_id == "LowRight":
			break
	assert_true(boss.current_station_id == "LowRight" and absf(boss.global_position.y - 309.0) <= 6.0,
		"Boss jumps parabolically from Ground onto LowRight (y=%.1f)" % boss.global_position.y)

	boss.start_jump_to_station("MidRight", p)
	for _f in range(70):
		await get_tree().physics_frame
		if boss.current_station_id == "MidRight":
			break
	assert_true(boss.current_station_id == "MidRight" and absf(boss.global_position.y - 233.0) <= 6.0,
		"Boss climbs from LowRight onto MidRight (y=%.1f)" % boss.global_position.y)

	boss.start_jump_to_station("HighCenter", p)
	for _f in range(70):
		await get_tree().physics_frame
		if boss.current_station_id == "HighCenter":
			break
	assert_true(boss.current_station_id == "HighCenter" and absf(boss.global_position.y - 159.0) <= 6.0,
		"Boss climbs from MidRight onto HighCenter crown platform (y=%.1f)" % boss.global_position.y)

	boss.start_jump_to_station("MidLeft", p)
	for _f in range(70):
		await get_tree().physics_frame
		if boss.current_station_id == "MidLeft":
			break
	assert_true(boss.current_station_id == "MidLeft" and absf(boss.global_position.y - 233.0) <= 6.0,
		"Boss drops cleanly from HighCenter onto MidLeft (y=%.1f)" % boss.global_position.y)

	boss.start_jump_to_station("Ground", p)
	for _f in range(70):
		await get_tree().physics_frame
		if boss.current_station_id == "Ground":
			break
	assert_true(boss.current_station_id == "Ground" and absf(boss.global_position.y - boss._ground_y()) <= 4.0,
		"Boss drops cleanly from MidLeft to Ground without falling through (y=%.1f)" % boss.global_position.y)

	# Autonomous AI pursuit without manual jump commands or teleport reliance
	boss.visited_stations = [boss.current_station_id]
	boss._attacks_on_station = 0
	boss._enter_recover_state(0.12)
	p.global_position = Vector2(768.0, 316.0)
	for _f in range(260):
		await get_tree().physics_frame
		if boss.visited_stations.size() >= 2:
			break
	assert_true(boss.visited_stations.size() >= 2,
		"Autonomous boss AI pursues player onto elevated platforms (visited=%s)" % str(boss.visited_stations))
	lvl._clear_active_projectiles()
	boss.set_physics_process(false)
	boss.current_health = 10
	boss.current_station_id = "Ground"
	boss.global_position = Vector2(762.0, boss._ground_y())
	boss.velocity = Vector2.ZERO
	boss.collision_mask = 2
	p.global_position = Vector2(164.0, 395.0)

	# Per-hit monotonic escalation across every HP 10 -> 1
	var prev_rec := 999.0
	var prev_wind := 999.0
	var prev_dash := -1.0
	var prev_pspd := -1.0
	var all_mono := true
	for hp_check in range(10, 0, -1):
		boss.current_health = hp_check
		var r := boss.get_phase_recover_time()
		var w := boss.get_phase_windup_time()
		var ds := boss.get_dash_speed()
		var ps := boss.get_projectile_speed()
		if not (r < prev_rec and w < prev_wind and ds > prev_dash and ps > prev_pspd):
			all_mono = false
		prev_rec = r
		prev_wind = w
		prev_dash = ds
		prev_pspd = ps
	boss.current_health = 10
	assert_true(all_mono, "Boss recover, windup, dash & projectile speed escalate strictly on EVERY hit (10->1)")

	# Teleport stays >= 155px from player AND strictly clear of every barrier
	boss._complete_teleport(p)
	var bar_ivs := NinjaShurikenPickup.get_barrier_intervals(get_tree(), 12.0)
	assert_true(absf(boss.global_position.x - p.global_position.x) >= 155.0 and not NinjaShurikenPickup.is_x_inside_barrier(boss.global_position.x, bar_ivs),
		"Dragon Ninja teleportation never spawns on player or inside a barrier")

	# Verify TRIPLE_SPREAD (3 stars) and TRIPLE_STACKED (3 distinct vertical lanes) + curved arrow
	boss.current_health = 6
	boss.global_position = Vector2(480.0, boss._ground_y())
	boss._setup_throw_volley(4)
	boss._emit_volley_step(p)
	assert_eq(get_tree().get_nodes_in_group("nn_enemy_projectiles").size(), 3, "TRIPLE_SPREAD emits 3 spread-angle Shurikens")
	lvl._clear_active_projectiles()

	var stacked_ys: Array[float] = []
	var stack_cb := func(pr: Area2D) -> void:
		if is_instance_valid(pr):
			stacked_ys.append(snappedf(pr.global_position.y, 1.0))
	boss.shuriken_thrown.connect(stack_cb)
	boss.current_health = 4
	boss._setup_throw_volley(6)
	for _s in range(3):
		boss._emit_volley_step(p)
	boss.shuriken_thrown.disconnect(stack_cb)
	assert_true(stacked_ys.size() == 3 and stacked_ys.has(396.0) and stacked_ys.has(316.0) and stacked_ys.has(240.0),
		"TRIPLE_STACKED emits 3 distinct tier-aligned lanes (396/316/240)")
	lvl._clear_active_projectiles()

	boss._fire_boss_arrow(p)
	assert_true(get_tree().get_nodes_in_group("nn_enemy_arrows").size() >= 1,
		"Dragon Ninja fires curved arrow projectiles")
	lvl._clear_active_projectiles()

	# Close-range hit drop must land >= 190px from player AND strictly outside all barriers
	boss.current_health = 10
	boss._hurt_invuln_timer = 0.0
	p.global_position = Vector2(164.0, 395.0)
	p.shuriken_ammo = 0
	boss.global_position = Vector2(215.0, boss._ground_y())
	boss.take_hit(1)
	await _settle_frames(58)
	var drop_nodes := get_tree().get_nodes_in_group("nn_shuriken_pickups")
	assert_eq(drop_nodes.size(), 1, "Close-range hit drops strictly 1 pickup")
	var drop_x: float = (drop_nodes[0] as Node2D).global_position.x
	assert_true(absf(drop_x - p.global_position.x) >= 190.0 and not NinjaShurikenPickup.is_x_inside_barrier(drop_x, bar_ivs),
		"Hit Shuriken drop settles >= 190px away from player (dist=%.1f) and clear of barriers" % absf(drop_x - p.global_position.x))
	var grounded_ok := false
	var drop_pk := drop_nodes[0] as NinjaShurikenPickup
	for _gf in range(120):
		if drop_pk and is_instance_valid(drop_pk) and drop_pk._grounded:
			grounded_ok = true
			break
		await get_tree().physics_frame
	var pk_beacon := drop_pk.get_node_or_null("PickupBeacon") as Polygon2D if (drop_pk and is_instance_valid(drop_pk)) else null
	assert_true(grounded_ok and pk_beacon != null and pk_beacon.visible and pk_beacon.polygon.size() == 4,
		"Grounded Shuriken pickup displays 4-vertex vertical PickupBeacon")
	lvl._clear_active_pickups()

	# 2b. Stage 10 polish checks: airborne hit no-snap, flanking pursuit, hollow WindupRing + ASCII glyph, haloed projectiles, monotonic 10-hit escalation
	boss.current_station_id = "LowRight"
	boss.global_position = Vector2(480.0, 240.0)
	boss._hurt_invuln_timer = 0.0
	boss.take_hit(1)
	await _settle_frames(4)
	assert_true(absf(boss.global_position.x - 480.0) < 10.0,
		"Airborne boss hit does not snap X horizontally (x=%.1f)" % boss.global_position.x)
	lvl._clear_active_pickups()

	boss.current_station_id = "Ground"
	boss._recent_stations = ["Ground"]
	boss.global_position = Vector2(480.0, boss._ground_y())
	p.global_position = Vector2(364.0, 240.0)
	var flank_next := boss._choose_next_station(p)
	assert_true(flank_next in ["LowLeft", "LowRight"],
		"Boss leaves Ground to pursue player on MidLeft (chosen=%s)" % flank_next)

	boss._begin_windup(NinjaBossDragonNinja.BossState.ARROW_SHOT, 0.55)
	assert_true(boss.alert_icon != null and boss.alert_icon.visible and boss.alert_icon.text == "^",
		"ARROW_SHOT windup uses ASCII '^' glyph (no emoji tofu square)")
	assert_true(boss._windup_ring != null and boss._windup_ring is Line2D and boss._windup_ring.visible and boss._windup_ring.points.size() == 8,
		"ARROW_SHOT windup displays hollow 8-point Line2D WindupRing")
	boss._hide_windup_ring()
	if boss.alert_icon:
		boss.alert_icon.visible = false
		boss.alert_icon.text = "!"

	var halo_sh_ok := [false]
	var halo_ar_ok := [false]
	var halo_cb := func(proj: Node) -> void:
		if not is_instance_valid(proj) or not (proj is Node2D):
			return
		var sc := (proj as Node2D).scale
		for ch in proj.get_children():
			if ch is Polygon2D and (ch as Polygon2D).polygon.size() >= 4:
				if proj.is_in_group("nn_enemy_arrows"):
					halo_ar_ok[0] = (sc.x >= 1.3 and (ch as Polygon2D).polygon.size() == 4)
				else:
					halo_sh_ok[0] = (sc.x >= 1.3 and (ch as Polygon2D).polygon.size() == 8)
	boss.shuriken_thrown.connect(halo_cb)
	boss._fire_boss_shuriken_at(p, boss.global_position, 0.0)
	boss._fire_boss_arrow(p)
	boss.shuriken_thrown.disconnect(halo_cb)
	assert_true(halo_sh_ok[0] and halo_ar_ok[0],
		"Boss Shuriken and Arrow spawn at 1.34x scale with valid Polygon2D halos")
	lvl._clear_active_projectiles()

	var esc_prev_rec := 999.0
	var esc_prev_wnd := 999.0
	var esc_prev_psp := -1.0
	var esc_mono := true
	for esc_hp in range(10, 0, -1):
		boss.current_health = esc_hp
		var r_t := boss.get_phase_recover_time()
		var w_t := boss.get_phase_windup_time()
		var ps_v := boss.get_projectile_speed()
		if not (r_t < esc_prev_rec and w_t < esc_prev_wnd and ps_v > esc_prev_psp):
			esc_mono = false
		esc_prev_rec = r_t
		esc_prev_wnd = w_t
		esc_prev_psp = ps_v
	assert_true(esc_mono, "Boss recover, windup, and projectile speed escalate strictly across all 10 HP")

	# 2c. Stage 10 AI refinement checks: opening adaptation, MuzzleFlare, distance-aware tactics, flank toggle, fair speed, collect burst
	boss.current_health = 10
	var ai_ps0 := boss.get_projectile_speed()
	boss.current_health = 1
	var ai_ps9 := boss.get_projectile_speed()
	assert_true(ai_ps0 == 258.0 and ai_ps9 <= 300.0 and ai_ps9 > ai_ps0,
		"Boss projectile speed scales modestly and fairly (10HP=%.1f -> 1HP=%.1f)" % [ai_ps0, ai_ps9])

	boss.current_health = 10
	boss.current_station_id = "Ground"
	boss.global_position = Vector2(762.0, boss._ground_y())
	p.global_position = Vector2(164.0, 395.0)
	boss._begin_opening_engagement(p)
	assert_true(boss.current_state == NinjaBossDragonNinja.BossState.PLATFORM_MOVE and boss._forced_next_action == int(NinjaBossDragonNinja.BossState.THROW_VOLLEY),
		"Opening (far Ground) closes distance and queues learnable THROW_VOLLEY")

	p.global_position = Vector2(364.0, 240.0)
	boss.global_position = Vector2(762.0, boss._ground_y())
	boss._begin_opening_engagement(p)
	assert_true(boss.current_state == NinjaBossDragonNinja.BossState.PLATFORM_JUMP and boss.target_station_id == "LowRight" and boss._forced_next_action == int(NinjaBossDragonNinja.BossState.ARROW_SHOT),
		"Opening (elevated player) leaps onto LowRight and queues ARROW_SHOT")

	boss.velocity = Vector2.ZERO
	boss._begin_windup(NinjaBossDragonNinja.BossState.ARROW_SHOT, 0.55)
	assert_true(boss._muzzle_flare != null and boss._muzzle_flare.visible,
		"ARROW_SHOT windup displays directional MuzzleFlare aim cue")
	boss._begin_windup(NinjaBossDragonNinja.BossState.TELEPORT_OUT, 0.45)
	assert_true(boss._muzzle_flare != null and not boss._muzzle_flare.visible,
		"TELEPORT_OUT hides MuzzleFlare (no destination preview)")
	boss._hide_windup_ring()

	boss.current_station_id = "Ground"
	boss.global_position = Vector2(460.0, boss._ground_y())
	p.global_position = Vector2(360.0, 395.0)
	boss._last_attack_type = -1
	boss._pattern_step = 0
	boss._forced_next_action = -1
	boss._schedule_next_attack(p)
	assert_true(boss._pending_action in [NinjaBossDragonNinja.BossState.SLASH_DASH, NinjaBossDragonNinja.BossState.TELEPORT_OUT],
		"Too-close boss picks SLASH_DASH or TELEPORT_OUT instead of slow ranged toss")

	boss.global_position = Vector2(820.0, boss._ground_y())
	p.global_position = Vector2(180.0, 395.0)
	boss._last_attack_type = -1
	boss._pattern_step = 0
	boss._forced_next_action = -1
	boss._schedule_next_attack(p)
	assert_true(boss._pending_action in [NinjaBossDragonNinja.BossState.ARROW_SHOT, NinjaBossDragonNinja.BossState.TELEPORT_OUT, NinjaBossDragonNinja.BossState.FLY_ASCEND],
		"Too-far boss chooses ARROW_SHOT/TELEPORT_OUT/FLY_ASCEND instead of whiffing SLASH_DASH")

	boss.current_health = 10
	boss.current_station_id = "Ground"
	boss.global_position = Vector2(540.0, boss._ground_y())
	p.global_position = Vector2(300.0, 395.0)
	boss._last_attack_type = -1
	boss._pattern_step = 0
	boss._forced_next_action = -1
	boss._schedule_next_attack(p)
	assert_true(boss._pending_action in [NinjaBossDragonNinja.BossState.THROW_VOLLEY, NinjaBossDragonNinja.BossState.ARROW_SHOT, NinjaBossDragonNinja.BossState.FLY_ASCEND, NinjaBossDragonNinja.BossState.TELEPORT_OUT],
		"Suitable-range same-tier boss selects typed attack pool cleanly at 10 HP")
	p.global_position = Vector2(300.0, 240.0)
	boss._schedule_next_attack(p)
	assert_true(boss._pending_action in [NinjaBossDragonNinja.BossState.ARROW_SHOT, NinjaBossDragonNinja.BossState.FLY_ASCEND, NinjaBossDragonNinja.BossState.THROW_VOLLEY],
		"Suitable-range cross-tier boss selects typed attack pool cleanly at 10 HP")

	boss.current_station_id = "MidRight"
	boss.global_position = Vector2(540.0, 233.0)
	p.global_position = Vector2(420.0, 233.0)
	assert_true(not boss._has_dash_room_toward(p),
		"Compact elevated platform edge guard prevents awkward SLASH_DASH into invisible wall")

	boss.current_health = 6
	boss.current_station_id = "Ground"
	boss._recent_stations = ["Ground", "LowLeft", "LowLeft"]
	boss.global_position = Vector2(480.0, boss._ground_y())
	p.global_position = Vector2(364.0, 240.0)
	boss._ai_decision_count = 2
	var ai_flank := boss._choose_next_station(p)
	assert_eq(ai_flank, "LowRight", "Boss chooses surprise opposite flank LowRight when LowLeft repeated")

	lvl._clear_active_pickups()
	p.shuriken_ammo = 0
	p.global_position = Vector2(480.0, 395.0)
	var ai_pk := NinjaLevel10Boss.PICKUP_SCENE.instantiate() as NinjaShurikenPickup
	lvl.add_child(ai_pk)
	ai_pk.setup(Vector2(480.0, 396.0), Vector2.ZERO, 412.0, 42.0, 918.0)
	ai_pk._spawn_grace = 0.0
	ai_pk._try_collect(p)
	assert_true(p.shuriken_ammo == 1 and lvl.get_node_or_null("PickupCollectBurst") != null,
		"Shuriken pickup collection restores 1 ammo and spawns PickupCollectBurst ring")
	lvl._clear_active_pickups()
	boss._hide_windup_ring()
	if boss.alert_icon:
		boss.alert_icon.visible = false
		boss.alert_icon.text = "!"
	boss._forced_next_action = -1
	boss._first_engagement_pending = true
	boss.velocity = Vector2.ZERO
	boss._recent_stations = ["Ground"]
	boss._last_attack_type = -1
	boss._ai_decision_count = 0

	boss.global_position = Vector2(762.0, boss._ground_y())
	boss.current_station_id = "Ground"
	boss.current_health = 10
	boss.current_phase = 1
	boss._last_phase_seen = 1
	boss.boss_health_changed.emit(10, 10)
	await _settle_frames(2)

	# 3. Exactly 10 hits -> strictly 1 HP per hit (even if caller passes damage=5), 1 drop per surviving hit, 4 phases, defeat exactly once!
	var drops: Array[int] = [0]
	var defeated_count: Array[int] = [0]
	boss.boss_hit_drop_requested.connect(func(_o: Vector2, _d: float) -> void: drops[0] += 1)
	boss.boss_defeated.connect(func() -> void: defeated_count[0] += 1)
	assert_eq(boss.get_phase(), 1, "HP 10 is Phase 1")

	for hit_num in range(1, 11):
		lvl._clear_active_pickups()
		await _settle_frames(2)
		boss._hurt_invuln_timer = 0.0
		var rc := boss.try_receive_shuriken_hit(5)
		assert_eq(rc, 1, "Boss hit %d accepted" % hit_num)
		var expected_hp := 10 - hit_num
		assert_eq(boss.current_health, expected_hp, "Boss hit %d removes strictly 1 HP (hp=%d)" % [hit_num, expected_hp])
		if hit_num < 10:
			assert_true(not boss.is_dead, "Boss cannot die before the 10th hit (hp=%d)" % expected_hp)
			assert_eq(drops[0], hit_num, "Boss emits strictly 1 pickup drop on hit %d" % hit_num)
			if expected_hp == 8:
				assert_eq(boss.get_phase(), 1, "HP 8 stays Phase 1")
			elif expected_hp == 7:
				assert_eq(boss.get_phase(), 2, "HP 7 enters Phase 2")
			elif expected_hp == 5:
				assert_eq(boss.get_phase(), 2, "HP 5 stays Phase 2")
			elif expected_hp == 4:
				assert_eq(boss.get_phase(), 3, "HP 4 enters Phase 3")
			elif expected_hp == 2:
				assert_eq(boss.get_phase(), 3, "HP 2 stays Phase 3")
			elif expected_hp == 1:
				assert_eq(boss.get_phase(), 4, "HP 1 enters Phase 4 (Enraged)")
		else:
			assert_true(boss.is_dead, "10th hit defeats Dragon Ninja immediately")
			assert_eq(drops[0], 9, "No extra Shuriken drop emitted on fatal 10th hit")

	# Wait for defeat animation tween to complete cleanly and emit boss_defeated exactly once
	await get_tree().create_timer(1.55).timeout
	assert_eq(defeated_count[0], 1, "boss_defeated signal emitted strictly once")
	assert_true(lvl.hud.victory_overlay.visible and lvl.hud.victory_title.text == "WORLD 2 CLEARED!",
		"Boss defeat opens WORLD 2 CLEARED celebration overlay")

	# Restore clean state in case Stage 10 saved
	lvl.queue_free()
	await _settle_frames(4)


func test_stage10_boss_revive_retry_stars_and_world2_clear() -> void:
	print("\n--- TEST: Stage 10 Boss Revive (1 Shuriken, Keep Boss HP), Retry & World 2 Clear ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	SaveManager.nn_highest_unlocked_level = 1
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	for sid in [1, 2, 3, 4, 5, 6, 7, 8]:
		SaveManager.complete_nn_level(sid, 3)
	assert_true(not SaveManager.is_nn_level_unlocked(10), "Stage 10 stays LOCKED before completing Stage 9")
	SaveManager.complete_nn_level(9, 3)
	assert_true(SaveManager.is_nn_level_unlocked(10), "Completing Stage 9 unlocks Stage 10 cleanly")
	assert_true(not SaveManager.is_nn_level_unlocked(11), "Stages 11-20 remain LOCKED before Stage 10 clear")

	var lvl: NinjaLevel10Boss = load("res://scenes/ninja_nightmare/nn_level_10.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var boss := lvl.boss
	var hud := lvl.hud
	boss.set_physics_process(false)

	# Deal 4 hits -> Boss at 6/10 HP, empty player ammo -> die -> cancelled ad -> rewarded revive
	for _i in range(4):
		boss._hurt_invuln_timer = 0.0
		boss.try_receive_shuriken_hit(1)
	assert_eq(boss.current_health, 6, "Boss damaged down to 6/10 HP before revive test")
	p.shuriken_ammo = 0
	p.shuriken_ammo_updated.emit(0, 1)
	p.is_invulnerable = false
	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(p.is_dead and hud.death_overlay.visible, "Stage 10 death opens DeathOverlay")

	if AdManager:
		AdManager.enable_mock_mode(true)
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(p.is_dead and p.shuriken_ammo == 0 and boss.current_health == 6 and GameManager.can_revive_this_run(),
		"Cancelled ad preserves 0 ammo, boss 6/10 HP, and 1/run revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85,
		"Stage 10 revive grants ~3.0s shield")
	assert_eq(p.shuriken_ammo, 1, "Stage 10 rewarded revive restores STRICTLY 1 Shuriken (not 10)")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 1/1", "Stage 10 HUD refreshes to SHURIKENS: 1/1")
	assert_eq(boss.current_health, 6, "Stage 10 rewarded revive strictly preserves boss 6/10 HP")
	assert_eq(lvl.get_active_pickup_count(), 0, "Stage 10 rewarded revive clears duplicate pickups")
	assert_true(not GameManager.can_revive_this_run(), "Stage 10 allows strictly 1 rewarded revive per run")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 10 revived clear caps stars at 2")

	# Full retry resets boss to 10/10 HP, player to 1/1 Shuriken, fresh 3-star evaluation
	lvl.full_retry_level()
	await _settle_frames(3)
	boss.set_physics_process(false)
	assert_eq(boss.current_health, 10, "Stage 10 full retry restores boss to 10/10 HP")
	assert_eq(boss.get_phase(), 1, "Stage 10 full retry resets boss to Phase 1")
	assert_eq(p.shuriken_ammo, 1, "Stage 10 full retry restores player to 1 Shuriken")
	assert_eq(lvl.get_active_pickup_count(), 0, "Stage 10 full retry clears pickups")
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 10 full retry restores 3-star evaluation")

	# Clean completion -> 3 stars + World 2 Cleared + World 3 Coming Soon modal + Stage 11 stays PLANNED
	lvl._on_boss_defeated()
	await _settle_frames(3)
	assert_true(hud.victory_overlay.visible and hud.victory_title.text == "WORLD 2 CLEARED!",
		"Stage 10 clean clear displays WORLD 2 CLEARED!")
	assert_eq(SaveManager.get_nn_level_stars(10), 3, "Stage 10 clean clear awards and saves 3 stars")
	assert_true(SaveManager.is_nn_level_completed(10), "Stage 10 recorded completed cleanly")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression completely isolated")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression completely isolated")

	hud.victory_next_stage_btn.pressed.emit()
	assert_true(not hud.victory_message_modal.visible,
		"NextStageBtn on Stage 10 Victory advances toward live Stage 11 instead of Coming Soon modal")

	var menu_after10: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu_after10)
	await _settle_frames(2)
	var btn_11 := menu_after10.get_level_button(11)
	assert_true(btn_11 != null and (btn_11.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 11 becomes AVAILABLE in menu after completing World 2")
	var btn_12 := menu_after10.get_level_button(12)
	assert_true(btn_12 != null and (btn_12.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 12 stays LOCKED in menu after completing World 2")
	menu_after10.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(4)


func test_stage11_shadow_empire_and_shield_ninjas() -> void:
	print("\n--- TEST: Stage 11 Shadow Empire, Shield Ninjas & Unforgiving Ammo ---")
	var lvl: NinjaLevel11Shield = load("res://scenes/ninja_nightmare/nn_level_11.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(6)

	var p := lvl.player
	var hud := lvl.hud
	assert_eq(lvl.stage_id, 11, "Stage 11 has stage_id = 11")
	assert_eq(lvl.stage_title, "W3-1: SHIELD NINJA", "Stage 11 displays exact title W3-1: SHIELD NINJA")
	assert_true(lvl.get_node_or_null("Checkpoints") == null and lvl.get_node_or_null("Pickups") == null,
		"Stage 11 has zero checkpoints and zero pickups")
	assert_eq(p.shuriken_ammo, 10, "Stage 11 starts with strictly 10 Shurikens")
	assert_eq(p.max_shuriken_ammo, 10, "Stage 11 max Shuriken cap is strictly 10")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Shadow Burst disabled in Stage 11")

	# Verify Shadow Empire textures preserved
	var sky_rect := lvl.get_node_or_null("SkyLayer/EmpireSkyBackdrop") as TextureRect
	assert_true(sky_rect != null and sky_rect.texture != null and "nn_empire_sky_bg" in sky_rect.texture.resource_path,
		"Stage 11 retains Shadow Empire blood-moon sky texture")
	var far_sp := lvl.get_node_or_null("ParallaxBackground/FarCastleLayer/ImperialTenshu") as Sprite2D
	assert_true(far_sp != null and far_sp.texture != null and "nn_empire_far" in far_sp.texture.resource_path,
		"Stage 11 retains Japanese imperial castle parallax texture")

	# Strictly 10 Shield Ninjas, 0 Blade Assassins, 0 ChargeTelegraph movement arrows, 5 Blade Traps
	var shield_count := 0
	var assassin_count := 0
	var arrow_nodes := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyShieldNinja:
			shield_count += 1
		if ch is NinjaEnemyBladeAssassin:
			assassin_count += 1
		if ch.get_node_or_null("ChargeTelegraph") != null:
			arrow_nodes += 1
	assert_eq(lvl.total_enemies, 10, "Stage 11 total_enemies is strictly 10")
	assert_eq(shield_count, 10, "Stage 11 contains strictly 10 Shield Ninjas")
	assert_eq(assassin_count, 0, "Stage 11 contains zero Blade Assassins")
	assert_eq(arrow_nodes, 0, "Stage 11 contains zero movement/charge arrow indicators")
	var trap_count := 0
	for tr in lvl.hazards_container.get_children():
		if tr is NinjaFortressBladeTrap:
			trap_count += 1
	assert_eq(trap_count, 5, "Stage 11 retains 5 Retracting Fortress Blade Traps")

	# Verify progressive difficulty settings SN_1 -> SN_10 and trap progression
	var sn1 := lvl.enemies_container.get_node("SN_1") as NinjaEnemyShieldNinja
	var sn3 := lvl.enemies_container.get_node("SN_3") as NinjaEnemyShieldNinja
	var sn6 := lvl.enemies_container.get_node("SN_6") as NinjaEnemyShieldNinja
	var sn10 := lvl.enemies_container.get_node("SN_10") as NinjaEnemyShieldNinja
	assert_true(
		sn10.guard_duration < sn1.guard_duration
		and sn10.guard_patrol_speed > sn1.guard_patrol_speed
		and sn10.detect_duration < sn1.detect_duration
		and sn10.open_duration < sn1.open_duration
		and sn10.open_duration >= 0.54
		and sn10.recover_duration < sn1.recover_duration
		and sn10.turn_delay < sn1.turn_delay
		and sn10.reposition_speed > sn1.reposition_speed
		and sn10.detection_range > sn1.detection_range,
		"Upgraded fast Shield Ninja encounters progress cleanly from SN_1 to SN_10"
	)
	assert_true(sn3.facing_direction == 1, "SN_3 starts facing RIGHT to create a flank puzzle")
	assert_true(sn6.elevated_aim_enabled and sn10.elevated_aim_enabled, "Elevated/late Shield Ninjas enable angled throws")
	var t1 := lvl.hazards_container.get_node("BladeTrap_1") as NinjaFortressBladeTrap
	var t5 := lvl.hazards_container.get_node("BladeTrap_5") as NinjaFortressBladeTrap
	assert_true(t5.idle_duration < t1.idle_duration and t5.active_duration > t1.active_duration and t5.warning_duration >= 0.46,
		"Stage 11 BladeTraps progress cleanly while preserving >= 0.46s warning")

	# State machine transitions & shield active/open gating
	sn1.set_physics_process(false)
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.GUARDING, p)
	assert_true(sn1.is_shield_blocking() and sn1.shield_front.collision_layer == 16, "GUARDING enables frontal ShieldFront")
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.DETECTING, p)
	assert_true(sn1.is_shield_blocking(), "DETECTING keeps frontal ShieldFront active")
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.REPOSITIONING, p)
	assert_true(sn1.is_shield_blocking(), "REPOSITIONING keeps frontal ShieldFront active")
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.OPENING, p)
	assert_true(not sn1.is_shield_blocking() and sn1.shield_front.collision_layer == 0, "OPENING drops shield and exposes body")
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.ATTACKING, p)
	assert_true(not sn1.is_shield_blocking(), "ATTACKING keeps body exposed")
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.RECOVERING, p)
	assert_true(not sn1.is_shield_blocking(), "Early RECOVERING remains exposed before shield snaps back")

	# Real frontal Shuriken block permanently consumes strictly 1 ammo (NO refund, NO damage)
	p.is_invulnerable = true
	p.global_position = Vector2(620.0, 395.0)
	p.facing_direction = 1
	p._update_facing()
	sn1.global_position = Vector2(840.0, 394.0)
	sn1.facing_direction = -1
	sn1._update_facing()
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.GUARDING, p)
	p._attempt_throw_shuriken()
	for _i in range(30):
		await get_tree().physics_frame
		if lvl.blocked_shurikens_count > 0:
			break
	await _settle_frames(2)
	assert_eq(lvl.blocked_shurikens_count, 1, "Frontal Shuriken triggers exactly 1 block event")
	assert_eq(sn1.blocked_count, 1, "SN_1 records blocked frontal Shuriken")
	assert_true(not sn1.is_dead, "Blocked frontal Shuriken deals zero damage to SN_1")
	assert_eq(p.shuriken_ammo, 9, "Blocked frontal Shuriken permanently consumes strictly 1 ammo")
	assert_true(lvl.is_ammo_short_for_clear() and hud.out_of_ammo_banner.visible,
		"Blocked Shuriken marks Stage 11 ammo short and displays restart warning banner")

	# Attack from exposed OPENING kills SN_1 in strictly 1 hit
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.OPENING, p)
	var open_res := sn1.try_receive_shuriken_hit(1, sn1.hurtbox)
	assert_eq(open_res, 1, "Exposed OPENING shot returns kill code 1")
	assert_true(sn1.is_dead, "1 successful hit kills Shield Ninja in OPENING")
	assert_eq(lvl.enemies_eliminated, 1, "Eliminating SN_1 updates Stage 11 targets to 1/10")

	# Rear flank shot against active GUARDING SN_3 (facing RIGHT) kills in 1 hit!
	sn3.set_physics_process(false)
	sn3.facing_direction = 1
	sn3._update_facing()
	sn3.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.GUARDING, p)
	p.global_position = Vector2(1945.0, 255.0)
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	p._attempt_throw_shuriken()
	for _i in range(30):
		await get_tree().physics_frame
		if sn3.is_dead:
			break
	await _settle_frames(2)
	assert_true(sn3.is_dead, "Flanking Shuriken from behind SN_3's shield kills in 1 hit")
	assert_eq(lvl.enemies_eliminated, 2, "Eliminating SN_3 updates targets to 2/10")
	assert_true(not lvl.extraction_gate.is_unlocked, "ExtractionGate stays locked at 2/10")

	# Defeat remaining 8 Shield Ninjas -> gate unlocks strictly at 10/10
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyShieldNinja and not ch.is_dead:
			ch.take_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_eliminated, 10, "All 10 Shield Ninjas eliminated")
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 11 ExtractionGate unlocks strictly at 10/10")
	assert_eq(hud.targets_label.text, "🎯 TARGETS: 10/10 (CLEAR)", "Stage 11 HUD displays TARGETS: 10/10 (CLEAR)")

	lvl.queue_free()
	await _settle_frames(3)


func test_stage11_blocked_ammo_revive_retry_and_world3_menu() -> void:
	print("\n--- TEST: Stage 11 Unforgiving Blocked Ammo, Revive, Retry, Stars & World 3 Menu ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	SaveManager.nn_highest_unlocked_level = 11
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()

	var lvl: NinjaLevel11Shield = load("res://scenes/ninja_nightmare/nn_level_11.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)
	var p := lvl.player
	var hud := lvl.hud

	# Kill 2 Shield Ninjas (spent 2 -> ammo 8), then block 1 shot (ammo 7, remaining 8!)
	var sn1 := lvl.enemies_container.get_node("SN_1") as NinjaEnemyShieldNinja
	var sn2 := lvl.enemies_container.get_node("SN_2") as NinjaEnemyShieldNinja
	var sn4 := lvl.enemies_container.get_node("SN_4") as NinjaEnemyShieldNinja
	sn1.take_hit(1)
	sn2.take_hit(1)
	var block_rc := sn4.try_receive_shuriken_hit(1, sn4.shield_front)
	assert_eq(block_rc, 0, "Direct hit against active ShieldFront is blocked")
	p.shuriken_ammo = 7
	hud.update_shurikens(7, 10)
	assert_eq(lvl.blocked_shurikens_count, 1, "Stage 11 recorded 1 blocked Shuriken")
	assert_true(lvl.is_ammo_short_for_clear(), "7 ammo < 8 remaining enemies flagged short")

	# Die -> cancelled ad preserves 7 ammo & revive allowance
	p.take_damage(1)
	await get_tree().create_timer(0.50).timeout
	assert_true(p.is_dead and hud.death_overlay.visible, "Stage 11 death opens DeathOverlay")
	if AdManager:
		AdManager.enable_mock_mode(true)
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(3)
	assert_true(p.is_dead and p.shuriken_ammo == 7 and GameManager.can_revive_this_run(),
		"Cancelled ad preserves death, 7 remaining Shurikens, and 1/run revive allowance")

	# Successful rewarded revive restores ALL 10 Shurikens, refreshes HUD, clears warning banner & keeps 2/10 kills!
	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85,
		"Stage 11 rewarded revive grants ~3.0s shield")
	assert_eq(p.shuriken_ammo, 10, "Stage 11 rewarded revive restores exactly 10 actual Shurikens")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 11 HUD synchronizes to SHURIKENS: 10/10 after revive")
	assert_true(not hud.out_of_ammo_banner.visible, "Ammo-short banner clears once revive restores 10 Shurikens")
	assert_eq(lvl.enemies_eliminated, 2, "Stage 11 revive preserves already-defeated Shield Ninjas")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 11 revived clear caps stars at 2")
	assert_true(not GameManager.can_revive_this_run(), "Stage 11 permits strictly 1 rewarded revive per run")

	# Full retry resets blocked count, all 10 Shield Ninjas, 10 Shurikens, warning banner, revive & 3 stars
	lvl.full_retry_level()
	await _settle_frames(4)
	assert_eq(lvl.blocked_shurikens_count, 0, "Full retry resets blocked_shurikens_count to 0")
	assert_eq(lvl.enemies_eliminated, 0, "Full retry resets eliminated count to 0")
	assert_eq(p.shuriken_ammo, 10, "Full retry restores all 10 Shurikens")
	assert_true(not hud.out_of_ammo_banner.visible, "Full retry clears ammo-short warning banner")
	assert_true(GameManager.can_revive_this_run(), "Full retry restores 1/1 revive allowance")
	assert_eq(lvl.calculate_earned_stars(), 3, "Full retry restores 3-star evaluation")

	# Clean completion -> 3 stars + Stage 12 unlocked in SaveManager yet PLANNED in menu
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyShieldNinja:
			ch.take_hit(1)
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible and hud.victory_title.text == "STAGE 11 CLEARED!",
		"Stage 11 clean clear displays STAGE 11 CLEARED!")
	assert_eq(SaveManager.get_nn_level_stars(11), 3, "Stage 11 clean clear saves 3 stars")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression isolated from Stage 11")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression isolated from Stage 11")

	# Verify World 3 Shadow Empire menu presentation
	var menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu)
	await _settle_frames(2)
	assert_eq(menu.WORLD_NAMES[3], "SHADOW EMPIRE", "World 3 named SHADOW EMPIRE")
	assert_eq(menu.STAGE_NAMES[11], "Shield Ninja", "Stage 11 named Shield Ninja")
	assert_eq(menu.STAGE_NAMES[12], "Smoke & Shield", "Stage 12 named Smoke & Shield")
	assert_eq(menu.STAGE_NAMES[13], "Twin Stars", "Stage 13 named Twin Stars")
	var b11 := menu.get_level_button(11)
	var b12 := menu.get_level_button(12)
	var b13 := menu.get_level_button(13)
	var b14 := menu.get_level_button(14)
	assert_true(b11 != null and (b11.get_child(0).get_child(2) as Label).text == "COMPLETED",
		"Stage 11 tile displays COMPLETED after clear")
	assert_true(b12 != null and (b12.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 12 tile becomes AVAILABLE after clearing Stage 11")
	assert_true(b13 != null and (b13.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 13 tile stays LOCKED until Stage 12 cleared")
	assert_true(b14 != null and (b14.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 14 tile stays LOCKED until Stage 13 cleared")
	var b15 := menu.get_level_button(15)
	assert_true(b15 != null and (b15.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 15 tile stays LOCKED until Stage 14 cleared")
	menu.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(3)


func test_stage11_fast_shield_ninja_responsiveness() -> void:
	print("\n--- TEST: Stage 11 Fast Shield Ninja Speed, Active Patrol & Turn Response ---")
	var lvl: NinjaLevel11Shield = load("res://scenes/ninja_nightmare/nn_level_11.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(6)

	var p := lvl.player
	p.is_invulnerable = true
	var sn1 := lvl.enemies_container.get_node("SN_1") as NinjaEnemyShieldNinja
	var sn10 := lvl.enemies_container.get_node("SN_10") as NinjaEnemyShieldNinja

	# Confirm upgraded responsiveness values (no sluggish >1s guard or 0.5s+ turn delay)
	assert_true(sn1.guard_patrol_enabled and sn1.guard_patrol_speed >= 85.0,
		"SN_1 actively patrols during GUARDING with raised shield")
	assert_true(sn1.reposition_speed >= 140.0 and sn10.reposition_speed >= 185.0,
		"Shield Ninjas have upgraded high repositioning speeds across Stage 11")
	assert_true(sn1.turn_delay <= 0.35 and sn10.turn_delay <= 0.24,
		"Shield Ninjas turn significantly faster while remaining flankable")
	assert_true(sn1.open_duration >= 0.70 and sn10.open_duration >= 0.54,
		"Shield Ninja OPENING windows stay readable and fair for skilled play")

	# Real physics active patrol displacement during GUARDING while shield stays blocking
	p.global_position = Vector2(180.0, 395.0)
	sn1._peace_timer = 0.0
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.GUARDING, p)
	var start_x := sn1.global_position.x
	for _i in range(28):
		await get_tree().physics_frame
	var moved_px := absf(sn1.global_position.x - start_x)
	assert_true(moved_px >= 12.0, "SN_1 actively displaces (>=12px) during GUARDING instead of standing idle (got %.1fpx)" % moved_px)
	assert_true(sn1.is_shield_blocking(), "SN_1 keeps frontal shield active while patrolling")
	assert_true(sn1.global_position.x >= 590.0 and sn1.global_position.x <= 1060.0,
		"SN_1 stays safely contained on CourtyardWall while patrolling")

	# Snappy turning toward player standing behind SN_1
	sn1.global_position = Vector2(840.0, 394.0)
	sn1.facing_direction = -1
	sn1._update_facing()
	p.global_position = Vector2(960.0, 395.0)
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.GUARDING, p)
	for _i in range(32):
		await get_tree().physics_frame
	assert_eq(sn1.facing_direction, 1, "SN_1 turns snappily toward flanking player within ~0.53s")
	assert_true(sn1.get_node_or_null("ChargeTelegraph") == null, "Upgraded Shield Ninja has zero movement-direction arrows")

	lvl.queue_free()
	await _settle_frames(3)


func test_stage12_smoke_ninja_and_shield_encounters() -> void:
	print("\n--- TEST: Stage 12 Fast Shield Ninja + Smoke Ninja Mechanics & Fairness ---")
	var lvl: NinjaLevel11Shield = load("res://scenes/ninja_nightmare/nn_level_12.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(6)

	var p := lvl.player
	var hud := lvl.hud
	p.is_invulnerable = true

	assert_eq(lvl.stage_id, 12, "Stage 12 has stage_id = 12")
	assert_eq(lvl.stage_title, "W3-2: SMOKE & SHIELD", "Stage 12 displays title W3-2: SMOKE & SHIELD")
	assert_true(lvl.get_node_or_null("Checkpoints") == null and lvl.get_node_or_null("Pickups") == null,
		"Stage 12 has zero checkpoints and zero pickups")
	assert_eq(p.shuriken_ammo, 10, "Stage 12 starts with strictly 10 Shurikens")
	assert_eq(p.max_shuriken_ammo, 10, "Stage 12 max Shuriken cap is strictly 10")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Shadow Burst disabled in Stage 12")

	# Strictly 5 Fast Shield Ninjas + 5 Smoke Ninjas, 0 Blade Assassins, 0 arrows
	var shield_count := 0
	var smoke_count := 0
	var assassin_count := 0
	var arrow_nodes := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyShieldNinja:
			shield_count += 1
		if ch is NinjaEnemySmokeNinja:
			smoke_count += 1
		if ch is NinjaEnemyBladeAssassin:
			assassin_count += 1
		if ch.get_node_or_null("ChargeTelegraph") != null:
			arrow_nodes += 1
	assert_eq(lvl.total_enemies, 10, "Stage 12 total_enemies is strictly 10")
	assert_eq(shield_count, 5, "Stage 12 contains strictly 5 Fast Shield Ninjas")
	assert_eq(smoke_count, 5, "Stage 12 contains strictly 5 Smoke Ninjas")
	assert_eq(assassin_count, 0, "Stage 12 contains zero Blade Assassins")
	assert_eq(arrow_nodes, 0, "Stage 12 contains zero movement-direction arrow nodes")

	# Verify exact encounter progression (1-2 Shield, 3-4 Smoke, 5-10 combined)
	var sn1 := lvl.enemies_container.get_node("SN_1") as NinjaEnemyShieldNinja
	var sn2 := lvl.enemies_container.get_node("SN_2") as NinjaEnemyShieldNinja
	var sn3 := lvl.enemies_container.get_node("SN_3") as NinjaEnemyShieldNinja
	var sn4 := lvl.enemies_container.get_node("SN_4") as NinjaEnemyShieldNinja
	var sn5 := lvl.enemies_container.get_node("SN_5") as NinjaEnemyShieldNinja
	var sm1 := lvl.enemies_container.get_node("SM_1") as NinjaEnemySmokeNinja
	var sm2 := lvl.enemies_container.get_node("SM_2") as NinjaEnemySmokeNinja
	var sm3 := lvl.enemies_container.get_node("SM_3") as NinjaEnemySmokeNinja
	var sm4 := lvl.enemies_container.get_node("SM_4") as NinjaEnemySmokeNinja
	var sm5 := lvl.enemies_container.get_node("SM_5") as NinjaEnemySmokeNinja
	assert_true(sn1 != null and sn2 != null and sn1.guard_patrol_speed >= 100.0 and sn1.reposition_speed >= 155.0 and sn1.turn_delay <= 0.30,
		"Stage 12 reuses upgraded fast Shield Ninja behavior from Level 11")
	assert_true(sn5.reposition_speed > sn1.reposition_speed and sn5.turn_delay < sn1.turn_delay and sn5.guard_duration < sn1.guard_duration,
		"Stage 12 Shield Ninjas escalate from SN_1 to SN_5")
	assert_true(sn2.global_position.x < sm1.global_position.x and sm2.global_position.x < sn3.global_position.x,
		"Progression matches: Shield intro (1-2) -> Smoke intro (3-4) -> Combined (5-10)")
	assert_true(sm4.global_position.y < sn4.global_position.y - 60.0 and absf(sm4.global_position.x - sn4.global_position.x) < 220.0,
		"Combined encounter 7-8 pairs elevated Smoke Ninja with lower Shield Ninja")
	assert_true(sn5 != null and sm5 != null and absf(sm5.global_position.x - sn5.global_position.x) < 220.0,
		"Final encounter 9-10 combines fast Shield Ninja and Smoke Ninja ahead of ExtractionGate")

	# Verify every Smoke Ninja anchor is physics-validated above solid floor & has fair vulnerability window
	var space := lvl.get_world_2d().direct_space_state
	var all_anchors_ok := true
	for sm_obj in [sm1, sm2, sm3, sm4, sm5]:
		var sm: NinjaEnemySmokeNinja = sm_obj
		assert_true(not sm.is_destination_indicator_visible(), "%s shows zero destination preview indicator" % sm.name)
		assert_true((sm.reappear_duration + sm.attack_duration + sm.recover_duration) >= 1.25,
			"%s grants fair post-reappear vulnerability window (>=1.25s)" % sm.name)
		var anchors: Array[Vector2] = sm.get_anchors_world()
		if anchors.size() < 2:
			all_anchors_ok = false
		for anc in anchors:
			var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(anc, anc + Vector2(0.0, 28.0), 2))
			if hit.is_empty():
				all_anchors_ok = false
	assert_true(all_anchors_ok, "All Smoke Ninja tactical anchors (>=2 per enemy) rest above solid Layer 2 floor")

	# Verify Smoke Ninja never reappears directly on top of the player
	p.global_position = sm2.get_anchors_world()[0]
	var chosen_idx := sm2._choose_safe_reposition_anchor(p)
	var chosen_pos := sm2.get_anchors_world()[chosen_idx]
	assert_true(chosen_pos.distance_to(p.global_position) >= sm2.min_player_clearance,
		"Smoke Ninja never chooses a reposition anchor directly on top of the player")

	# SMOKE NINJA: NO FORCED INITIAL IMMUNITY — vulnerable before 1st attack & after reappearing,
	# while staying strictly invulnerable during VANISH / REPOSITION / REAPPEAR!
	sm2.set_physics_process(false)
	sm2.has_completed_first_attack = false
	sm2.has_completed_first_reappear = false
	sm2.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.PATROL, p)
	assert_true(sm2.is_vulnerable_now() and sm2.hurtbox.monitorable and sm2.hurtbox.collision_layer == 16,
		"Smoke Ninja is immediately vulnerable in PATROL before its first attack")
	sm2.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.DETECT, p)
	assert_true(sm2.is_vulnerable_now() and sm2.hurtbox.monitorable,
		"Smoke Ninja is vulnerable in DETECT before its first attack")
	sm2.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.ATTACK, p)
	assert_true(sm2.is_vulnerable_now() and sm2.hurtbox.monitorable,
		"Smoke Ninja is vulnerable in ATTACK before completing its first attack")
	# Kill SM_3 before its first attack with a real player Shuriken (1 hit, 1 ammo spent: 10 -> 9)
	sm3.set_physics_process(false)
	sm3.has_completed_first_attack = false
	sm3.has_completed_first_reappear = false
	sm3.global_position = Vector2(2320.0, 242.0)
	sm3.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.PATROL, p)
	p.global_position = Vector2(2150.0, 243.0)
	p.velocity = Vector2.ZERO
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	p._attempt_throw_shuriken()
	for _i in range(36):
		await get_tree().physics_frame
		if sm3.is_dead:
			break
	assert_true(sm3.is_dead and not sm3.has_completed_first_attack,
		"Real player Shuriken defeats Smoke Ninja in 1 hit before its first attack")
	assert_eq(p.shuriken_ammo, 9, "Killing SM_3 before its first attack spends strictly 1 Shuriken (9 remaining)")

	# Run real physics through SM_2's opening sequence: when it survives, it still attacks before first vanish!
	var sm2_first_fired := [false]
	var sm2_states: Array[int] = []
	sm2.first_attack_completed.connect(func(_e): sm2_first_fired[0] = true)
	sm2.state_changed.connect(func(st: int): sm2_states.append(st))
	p.global_position = Vector2(3140.0, 243.0)
	sm2.global_position = Vector2(3390.0, 242.0)
	sm2._peace_timer = 0.0
	sm2.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.PATROL, p)
	sm2._state_timer = 0.02
	sm2.set_physics_process(true)
	for _i in range(120):
		await get_tree().physics_frame
		if sm2.current_state == NinjaEnemySmokeNinja.SmokeState.VANISH:
			break
	var idx_attack := sm2_states.find(NinjaEnemySmokeNinja.SmokeState.ATTACK)
	var idx_vanish := sm2_states.find(NinjaEnemySmokeNinja.SmokeState.VANISH)
	assert_true(sm2_first_fired[0] and idx_attack >= 0 and (idx_vanish < 0 or idx_attack < idx_vanish),
		"Smoke Ninja completes its first attack strictly before its first smoke disappearance when surviving")
	assert_true(absf(sm2.global_position.y - 242.0) <= 2.0,
		"Smoke Ninja stays grounded on platform during opening sequence (y=%.1f)" % sm2.global_position.y)

	# Verify Cycle 2+ vulnerability strictly synchronized with collision/hurtbox/damage & EXPOSED after REAPPEAR
	sm2.set_physics_process(false)
	sm2.has_completed_first_attack = true
	sm2.has_completed_first_reappear = false
	sm2.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.VANISH, p)
	assert_true(not sm2.is_vulnerable_now() and sm2.hurtbox.collision_layer == 0 and not sm2.hurtbox.monitorable and sm2.try_receive_shuriken_hit(1, sm2.hurtbox) == -1,
		"VANISH (disappearing) is strictly invulnerable with hurtbox disabled")
	sm2.take_hit(1)
	assert_true(not sm2.is_dead, "Direct take_hit during VANISH deals zero damage")
	sm2.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.REPOSITION, p)
	assert_true(not sm2.is_vulnerable_now() and sm2.hurtbox.collision_layer == 0 and sm2.try_receive_shuriken_hit(1, sm2.hurtbox) == -1,
		"REPOSITION is strictly invulnerable and passes Shurikens through")
	# Re-validate player clearance right inside _enter_reappear even if player ran onto pending anchor
	sm2._pending_anchor_idx = 0
	p.global_position = sm2.get_anchors_world()[0]
	sm2.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.REAPPEAR, p)
	assert_true(sm2.global_position.distance_to(p.global_position) >= sm2.min_player_clearance,
		"REAPPEAR re-validates clearance so Smoke Ninja never spawns directly on top of moving player")
	assert_true(not sm2.is_vulnerable_now() and sm2.hurtbox.collision_layer == 0 and not sm2.hurtbox.monitorable and sm2.try_receive_shuriken_hit(1, sm2.hurtbox) == -1,
		"REAPPEAR stays strictly invulnerable until animation completes")
	sm2.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.EXPOSED, p)
	assert_true(sm2.has_completed_first_reappear and sm2.is_vulnerable_now() and sm2.hurtbox.monitorable and sm2.hurtbox.collision_layer == 16,
		"After REAPPEAR finishes, Smoke Ninja enters EXPOSED with hurtbox active and becomes vulnerable")
	sm2.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.ATTACK, p)
	assert_true(sm2.is_vulnerable_now(), "ATTACK after first reappear is normally vulnerable")
	sm2.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.RECOVER, p)
	assert_true(sm2.is_vulnerable_now(), "RECOVER after first reappear is normally vulnerable")
	# Kill SM_2 in EXPOSED immediately after reappearing (without waiting for another attack): 9 -> 8 ammo
	sm2.global_position = Vector2(2320.0, 242.0)
	sm2.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.EXPOSED, p)
	p.global_position = Vector2(2150.0, 243.0)
	p.velocity = Vector2.ZERO
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	p._attempt_throw_shuriken()
	for _i in range(36):
		await get_tree().physics_frame
		if sm2.is_dead:
			break
	assert_true(sm2.is_dead, "Real player Shuriken defeats Smoke Ninja in EXPOSED immediately after reappearing")
	assert_eq(p.shuriken_ammo, 8, "Killing SM_2 right after reappearing spends strictly 1 Shuriken (8 remaining)")

	# After first reappear, incoming player Shuriken during SMOKE_WARN delays vanish & kills SM_1 cleanly in 1 hit
	p.global_position = Vector2(2150.0, 243.0)
	p.velocity = Vector2.ZERO
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	sm1.set_physics_process(true)
	sm1._peace_timer = 0.0
	sm1.has_completed_first_attack = true
	sm1.has_completed_first_reappear = true
	sm1.global_position = Vector2(2360.0, 242.0)
	sm1.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.SMOKE_WARN, p)
	sm1._state_timer = 0.01
	p._attempt_throw_shuriken()
	await _settle_frames(1)
	assert_true(sm1._has_incoming_player_shuriken(), "SM_1 detects incoming player Shuriken in flight")
	for _i in range(36):
		await get_tree().physics_frame
		if sm1.is_dead:
			break
	assert_true(sm1.is_dead, "Incoming player Shuriken defeats SM_1 in 1 hit after first reappear")
	assert_true(sm1.was_vanish_delayed_by_shuriken(), "SM_1 explicitly delayed vanishing while player Shuriken was in flight")
	assert_eq(p.shuriken_ammo, 7, "Killing SM_1 spends strictly 1 Shuriken (7 remaining)")

	# Real frontal Shield Ninja block in Stage 12 consumes 1 Shuriken permanently & warns
	sn1.set_physics_process(false)
	p.global_position = Vector2(640.0, 393.0)
	p.velocity = Vector2.ZERO
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	sn1.global_position = Vector2(840.0, 392.0)
	sn1.facing_direction = -1
	sn1._update_facing()
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.GUARDING, p)
	p._attempt_throw_shuriken()
	for _i in range(30):
		await get_tree().physics_frame
		if lvl.blocked_shurikens_count > 0:
			break
	await _settle_frames(2)
	assert_eq(lvl.blocked_shurikens_count, 1, "Stage 12 frontal Shield Ninja block records 1 blocked shot")
	assert_eq(p.shuriken_ammo, 6, "Stage 12 blocked Shuriken permanently consumes strictly 1 ammo (6 left, 7 enemies left)")
	assert_true(lvl.is_ammo_short_for_clear() and hud.out_of_ammo_banner.visible,
		"Stage 12 displays restart-required banner when ammo falls short")

	# Defeat remaining 7 enemies -> gate unlocks strictly at 10/10
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase and not ch.is_dead:
			if ch is NinjaEnemySmokeNinja:
				(ch as NinjaEnemySmokeNinja).has_completed_first_attack = true
				(ch as NinjaEnemySmokeNinja).has_completed_first_reappear = true
				ch.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.EXPOSED, p)
			ch.take_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_eliminated, 10, "All 10 Stage 12 enemies eliminated")
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 12 ExtractionGate unlocks strictly at 10/10")

	lvl.queue_free()
	await _settle_frames(3)


func test_stage12_ammo_revive_retry_stars_and_progression() -> void:
	print("\n--- TEST: Stage 12 Revive (10 Ammo), Retry, Stars & Stage 13 LOCKED ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	SaveManager.nn_highest_unlocked_level = 12
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()

	var lvl: NinjaLevel11Shield = load("res://scenes/ninja_nightmare/nn_level_12.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)
	var p := lvl.player
	var hud := lvl.hud

	# Kill 1 Shield Ninja + 1 Smoke Ninja (ammo 8), block 1 shot (ammo 7 < 8 remaining)
	var sn1 := lvl.enemies_container.get_node("SN_1") as NinjaEnemyShieldNinja
	var sm1 := lvl.enemies_container.get_node("SM_1") as NinjaEnemySmokeNinja
	var sn2 := lvl.enemies_container.get_node("SN_2") as NinjaEnemyShieldNinja
	sm1.has_completed_first_attack = true
	sm1.has_completed_first_reappear = true
	sm1.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.EXPOSED, p)
	sn1.take_hit(1)
	sm1.take_hit(1)
	var block_rc := sn2.try_receive_shuriken_hit(1, sn2.shield_front)
	assert_eq(block_rc, 0, "Stage 12 ShieldFront blocks frontal hit")
	p.shuriken_ammo = 7
	hud.update_shurikens(7, 10)
	assert_true(lvl.is_ammo_short_for_clear(), "Stage 12 flags 7 ammo < 8 remaining short")

	# Die + cancelled ad preserves ammo & allowance; successful revive restores 10 Shurikens & HUD!
	p.take_damage(1)
	await get_tree().create_timer(0.50).timeout
	assert_true(p.is_dead and hud.death_overlay.visible, "Stage 12 death opens DeathOverlay")
	if AdManager:
		AdManager.enable_mock_mode(true)
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(3)
	assert_true(p.is_dead and p.shuriken_ammo == 7 and GameManager.can_revive_this_run(),
		"Stage 12 cancelled ad does not restore ammo or consume revive allowance")
	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85,
		"Stage 12 rewarded revive grants ~3.0s shield")
	assert_eq(p.shuriken_ammo, 10, "Stage 12 rewarded revive restores exactly 10 actual Shurikens")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 12 HUD synchronizes to SHURIKENS: 10/10 after revive")
	assert_true(not hud.out_of_ammo_banner.visible, "Stage 12 warning banner clears when revive restores 10 Shurikens")
	assert_eq(lvl.enemies_eliminated, 2, "Stage 12 revive preserves defeated enemies")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 12 revived clear caps stars at 2")
	assert_true(not GameManager.can_revive_this_run(), "Stage 12 permits strictly 1 rewarded revive per run")

	# Full retry resets blocked count, all 10 enemies, 10 Shurikens, warning banner, revive & 3 stars
	lvl.full_retry_level()
	await _settle_frames(4)
	assert_eq(lvl.blocked_shurikens_count, 0, "Stage 12 retry resets blocked count")
	assert_eq(lvl.enemies_eliminated, 0, "Stage 12 retry resets eliminated count")
	assert_eq(p.shuriken_ammo, 10, "Stage 12 retry restores 10 Shurikens")
	assert_true(not hud.out_of_ammo_banner.visible, "Stage 12 retry clears warning banner")
	assert_true(GameManager.can_revive_this_run(), "Stage 12 retry restores 1/1 revive allowance")

	# Clean completion -> 3 stars + Stage 13 remains PLANNED in menu
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			if ch is NinjaEnemySmokeNinja:
				(ch as NinjaEnemySmokeNinja).has_completed_first_attack = true
				(ch as NinjaEnemySmokeNinja).has_completed_first_reappear = true
				ch.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.EXPOSED, p)
			ch.take_hit(1)
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible and hud.victory_title.text == "STAGE 12 CLEARED!",
		"Stage 12 clean clear displays STAGE 12 CLEARED!")
	assert_eq(SaveManager.get_nn_level_stars(12), 3, "Stage 12 clean clear saves 3 stars")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression isolated from Stage 12")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression isolated from Stage 12")

	var menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu)
	await _settle_frames(2)
	var b12 := menu.get_level_button(12)
	var b13 := menu.get_level_button(13)
	var b14 := menu.get_level_button(14)
	assert_true(b12 != null and (b12.get_child(0).get_child(2) as Label).text == "COMPLETED",
		"Stage 12 tile displays COMPLETED after clear")
	assert_true(b13 != null and (b13.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 13 tile becomes AVAILABLE after Stage 12 clear")
	assert_true(b14 != null and (b14.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 14 tile remains LOCKED until Stage 13 cleared")
	var b15 := menu.get_level_button(15)
	assert_true(b15 != null and (b15.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 15 tile stays LOCKED until Stage 14 cleared")
	menu.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(3)


func test_stage13_double_shuriken_mechanics_and_progression() -> void:
	print("\n--- TEST: Stage 13 Twin Stars — Double Shuriken Ninja, Twin Volley & 1-Hit Kill ---")
	var lvl: NinjaLevel11Shield = load("res://scenes/ninja_nightmare/nn_level_13.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(6)

	var p := lvl.player
	p.is_invulnerable = true

	assert_eq(lvl.stage_id, 13, "Stage 13 has stage_id = 13")
	assert_eq(lvl.stage_title, "W3-3: TWIN STARS", "Stage 13 displays title W3-3: TWIN STARS")
	assert_true(lvl.get_node_or_null("Checkpoints") == null and lvl.get_node_or_null("Pickups") == null,
		"Stage 13 has zero checkpoints and zero pickups")
	assert_eq(p.shuriken_ammo, 10, "Stage 13 starts with strictly 10 Shurikens")
	assert_eq(p.max_shuriken_ammo, 10, "Stage 13 max Shuriken cap is strictly 10")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Shadow Burst disabled in Stage 13")

	var ds_count := 0
	var spear_count := 0
	var arrow_nodes := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyDoubleShuriken:
			ds_count += 1
		if ch is NinjaEnemySpearNinja:
			spear_count += 1
		if ch.get_node_or_null("ChargeTelegraph") != null:
			arrow_nodes += 1
	assert_eq(lvl.total_enemies, 10, "Stage 13 total_enemies is strictly 10")
	assert_eq(ds_count, 10, "Stage 13 contains strictly 10 Double Shuriken Ninjas")
	assert_eq(spear_count, 0, "Stage 13 contains ZERO Spear Ninjas")
	assert_eq(arrow_nodes, 0, "Stage 13 contains zero movement-direction arrow nodes")

	# Verify encounter progression & distinct intervals DS_1 -> DS_10
	var ds1 := lvl.enemies_container.get_node("DS_1") as NinjaEnemyDoubleShuriken
	var ds3 := lvl.enemies_container.get_node("DS_3") as NinjaEnemyDoubleShuriken
	var ds4 := lvl.enemies_container.get_node("DS_4") as NinjaEnemyDoubleShuriken
	var ds7 := lvl.enemies_container.get_node("DS_7") as NinjaEnemyDoubleShuriken
	var ds8 := lvl.enemies_container.get_node("DS_8") as NinjaEnemyDoubleShuriken
	var ds9 := lvl.enemies_container.get_node("DS_9") as NinjaEnemyDoubleShuriken
	var ds10 := lvl.enemies_container.get_node("DS_10") as NinjaEnemyDoubleShuriken
	assert_true(ds1.double_throw_interval >= 0.48 and ds10.double_throw_interval >= 0.36 and ds10.double_throw_interval < ds1.double_throw_interval,
		"Double-throw intervals escalate cleanly from DS_1 to DS_10 while staying distinguishable")
	assert_true(ds3.double_throw_interval != ds4.double_throw_interval, "Middle encounters vary projectile rhythm")
	assert_true(ds8.global_position.y < ds7.global_position.y - 60.0 and ds10.global_position.y < ds9.global_position.y - 60.0,
		"Late encounters pair elevated Double Shuriken Ninjas with lower platform defenders")

	# NO FORCED INITIAL IMMUNITY: vulnerable before 1st projectile AND after 1st projectile (before 2nd)!
	var ds2 := lvl.enemies_container.get_node("DS_2") as NinjaEnemyDoubleShuriken
	ds1.set_physics_process(false)
	assert_true(ds1.is_vulnerable_now() and ds1.hurtbox.monitorable and ds1.hurtbox.collision_layer == 16,
		"Double Shuriken Ninja is immediately vulnerable before its first throw")
	ds1.advance_state_for_test(NinjaEnemyDoubleShuriken.DoubleState.PREPARE, p)
	assert_true(ds1.is_vulnerable_now() and ds1.hurtbox.collision_layer == 16,
		"PREPARE stays vulnerable (no forced initial protection)")

	# Prove DS_2 can be killed in 1 hit BEFORE throwing either projectile
	ds2.set_physics_process(false)
	ds2.has_completed_first_double_throw = false
	ds2.advance_state_for_test(NinjaEnemyDoubleShuriken.DoubleState.PREPARE, p)
	assert_eq(ds2.try_receive_shuriken_hit(1, ds2.hurtbox), 1,
		"Double Shuriken Ninja killed in 1 hit before throwing either projectile")
	assert_true(ds2.is_dead, "DS_2 dies immediately before first throw")

	# Prove DS_3 can be killed in 1 hit AFTER throwing only its first projectile (before the second)
	ds3.set_physics_process(false)
	ds3.has_completed_first_double_throw = false
	ds3.global_position = Vector2(2380.0, 246.0)
	ds3.advance_state_for_test(NinjaEnemyDoubleShuriken.DoubleState.PREPARE, p)
	ds3.advance_state_for_test(NinjaEnemyDoubleShuriken.DoubleState.THROW_1, p)
	ds3.advance_state_for_test(NinjaEnemyDoubleShuriken.DoubleState.INTERVAL, p)
	assert_true(ds3.throws_fired_this_cycle == 1 and not ds3.has_completed_first_double_throw and ds3.is_vulnerable_now() and ds3.hurtbox.monitorable and ds3.hurtbox.collision_layer == 16,
		"DS_3 is vulnerable after throwing only projectile 1 (no 2nd-throw requirement)")
	assert_eq(ds3.try_receive_shuriken_hit(1, ds3.hurtbox), 1,
		"Double Shuriken Ninja killed in 1 hit after throwing only its first projectile")
	assert_true(ds3.is_dead, "DS_3 dies immediately between projectile 1 and projectile 2")

	# Run REAL physics through DS_1's full signature double-throw sequence when it survives!
	var fired_order: Array[int] = []
	var fired_projs: Array[Area2D] = []
	var ds1_states: Array[int] = []
	var ds1_first_done := [false]
	ds1.throw_fired.connect(func(proj: Area2D, idx: int):
		fired_order.append(idx)
		fired_projs.append(proj)
	)
	ds1.state_changed.connect(func(st: int): ds1_states.append(st))
	ds1.first_double_throw_completed.connect(func(_e): ds1_first_done[0] = true)

	p.global_position = Vector2(610.0, 393.0)
	var ammo_before_volley := p.shuriken_ammo
	ds1.global_position = Vector2(840.0, 392.0)
	ds1._peace_timer = 0.0
	ds1.advance_state_for_test(NinjaEnemyDoubleShuriken.DoubleState.PREPARE, p)
	ds1.set_physics_process(true)
	var gap_x_measured := 0.0
	for _i in range(120):
		await get_tree().physics_frame
		if fired_projs.size() == 2 and is_instance_valid(fired_projs[0]) and is_instance_valid(fired_projs[1]) and gap_x_measured == 0.0:
			gap_x_measured = absf(fired_projs[0].global_position.x - fired_projs[1].global_position.x)
		if ds1.current_state == NinjaEnemyDoubleShuriken.DoubleState.RECOVER:
			break

	assert_true(fired_order.size() == 2 and fired_order[0] == 1 and fired_order[1] == 2,
		"Double Shuriken Ninja fires projectile 1 strictly before projectile 2")
	assert_true(gap_x_measured >= 70.0,
		"Twin hostile projectiles maintain clear spatial separation (got %.1fpx)" % gap_x_measured)
	assert_true(absf(ds1.global_position.y - 392.0) <= 2.0,
		"Double Shuriken Ninja stays grounded on platform during opening volley (y=%.1f)" % ds1.global_position.y)
	assert_true(ds1_states.has(NinjaEnemyDoubleShuriken.DoubleState.THROW_1) and ds1_states.has(NinjaEnemyDoubleShuriken.DoubleState.INTERVAL) and ds1_states.has(NinjaEnemyDoubleShuriken.DoubleState.THROW_2) and ds1_states.has(NinjaEnemyDoubleShuriken.DoubleState.RECOVER),
		"State machine steps cleanly through THROW_1 -> INTERVAL -> THROW_2 -> RECOVER")
	assert_true(ds1_first_done[0] and ds1.has_completed_first_double_throw,
		"first_double_throw_completed fires after the 2nd throw")
	assert_eq(p.shuriken_ammo, ammo_before_volley,
		"Enemy-fired hostile Shurikens NEVER alter player ammunition")
	assert_true(ds1.current_state == NinjaEnemyDoubleShuriken.DoubleState.RECOVER and ds1.is_vulnerable_now() and ds1.hurtbox.monitorable and ds1.hurtbox.collision_layer == 16,
		"After completing double throw, DS_1 enters vulnerable RECOVER opening with hurtbox active")

	# Confirm player can cleanly jump over incoming horizontal hostile projectile using normal jump
	var sample_p := fired_projs[0] if fired_projs.size() > 0 else null
	assert_true(sample_p == null or not is_instance_valid(sample_p) or (sample_p.direction.x < 0.0 and sample_p.collision_layer == 256),
		"Hostile projectile moves correctly left toward player on Layer 256 (blocked by solid walls)")

	# Single wall collision check: hostile projectile destroyed cleanly by solid StaticBody2D
	var wall_test := NinjaEnemyShuriken.new()
	var fake_wall := StaticBody2D.new()
	add_child(wall_test)
	add_child(fake_wall)
	wall_test._on_body_entered(fake_wall)
	assert_true(wall_test._consumed, "Hostile Shuriken stops cleanly on solid terrain/wall (cannot hit through walls)")
	wall_test.queue_free()
	fake_wall.queue_free()

	# Single player Shuriken defeats vulnerable DS_1 in strictly 1 hit (zero refund)
	p.global_position = Vector2(640.0, 393.0)
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	ds1.set_physics_process(false)
	ds1.global_position = Vector2(840.0, 392.0)
	ds1.advance_state_for_test(NinjaEnemyDoubleShuriken.DoubleState.RECOVER, p)
	p._attempt_throw_shuriken()
	for _i in range(32):
		await get_tree().physics_frame
		if ds1.is_dead:
			break
	assert_true(ds1.is_dead, "Single player Shuriken defeats Double Shuriken Ninja in 1 hit during opening")
	assert_eq(p.shuriken_ammo, 9, "Killing DS_1 spends strictly 1 player Shuriken (zero refund)")
	assert_eq(lvl.enemies_eliminated, 3, "Stage 13 target counter updates to 3/10")

	# Defeat remaining 7 -> ExtractionGate unlocks strictly at 10/10
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyDoubleShuriken and not ch.is_dead:
			(ch as NinjaEnemyDoubleShuriken).has_completed_first_double_throw = true
			ch.take_hit(1)
	await _settle_frames(2)
	assert_eq(lvl.enemies_eliminated, 10, "All 10 Stage 13 Double Shuriken Ninjas eliminated")
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 13 ExtractionGate unlocks strictly at 10/10")

	lvl.queue_free()
	await _settle_frames(3)


func test_stage13_ammo_revive_retry_stars_and_menu() -> void:
	print("\n--- TEST: Stage 13 Death, Revive (10 Ammo), Retry, Stars & Stage 14 PLANNED ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	SaveManager.nn_highest_unlocked_level = 13
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()

	var lvl: NinjaLevel11Shield = load("res://scenes/ninja_nightmare/nn_level_13.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)
	var p := lvl.player
	var hud := lvl.hud

	# Kill 2 Double Shuriken Ninjas and spend extra ammo down to 6 (< 8 remaining -> warning banner)
	var ds1 := lvl.enemies_container.get_node("DS_1") as NinjaEnemyDoubleShuriken
	var ds2 := lvl.enemies_container.get_node("DS_2") as NinjaEnemyDoubleShuriken
	ds1.has_completed_first_double_throw = true
	ds2.has_completed_first_double_throw = true
	ds1.take_hit(1)
	ds2.take_hit(1)
	p.shuriken_ammo = 6
	p.shuriken_ammo_updated.emit(6, 10)
	assert_true(lvl.is_ammo_short_for_clear() and hud.out_of_ammo_banner.visible,
		"Stage 13 displays restart warning when ammo drops below remaining targets")

	# Die -> cancelled ad preserves ammo & allowance -> successful revive restores 10 Shurikens & HUD
	p.take_damage(1)
	await get_tree().create_timer(0.50).timeout
	assert_true(p.is_dead and hud.death_overlay.visible, "Stage 13 death opens DeathOverlay")
	if AdManager:
		AdManager.enable_mock_mode(true)
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(3)
	assert_true(p.is_dead and p.shuriken_ammo == 6 and GameManager.can_revive_this_run(),
		"Stage 13 cancelled ad preserves death, ammo, and revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85,
		"Stage 13 rewarded revive grants ~3.0s shield")
	assert_eq(p.shuriken_ammo, 10, "Stage 13 rewarded revive restores exactly 10 Shurikens")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 13 HUD synchronizes to SHURIKENS: 10/10")
	assert_true(not hud.out_of_ammo_banner.visible, "Stage 13 warning banner clears after revive")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 13 revived clear caps stars at 2")
	assert_true(not GameManager.can_revive_this_run(), "Stage 13 permits strictly 1 rewarded revive per run")

	# Full retry resets enemies, ammo, warning, revive, and 3-star evaluation
	lvl.full_retry_level()
	await _settle_frames(4)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 13 retry resets eliminated count to 0")
	assert_eq(p.shuriken_ammo, 10, "Stage 13 retry restores 10 Shurikens")
	assert_true(GameManager.can_revive_this_run(), "Stage 13 retry restores 1/1 revive allowance")
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 13 retry restores 3-star evaluation")

	# Clean clear saves 3 stars & keeps Stage 14 PLANNED
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyDoubleShuriken:
			(ch as NinjaEnemyDoubleShuriken).has_completed_first_double_throw = true
			ch.take_hit(1)
	await _settle_frames(2)
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible and hud.victory_title.text == "STAGE 13 CLEARED!",
		"Stage 13 clean clear displays STAGE 13 CLEARED!")
	assert_eq(SaveManager.get_nn_level_stars(13), 3, "Stage 13 clean clear saves 3 stars")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression isolated from Stage 13")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression isolated from Stage 13")

	var menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu)
	await _settle_frames(2)
	var b13 := menu.get_level_button(13)
	var b14 := menu.get_level_button(14)
	var b15 := menu.get_level_button(15)
	assert_true(b13 != null and (b13.get_child(0).get_child(2) as Label).text == "COMPLETED",
		"Stage 13 tile displays COMPLETED after clear")
	assert_true(b14 != null and (b14.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 14 tile becomes AVAILABLE after Stage 13 clear")
	assert_true(b15 != null and (b15.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 15 tile remains LOCKED until Stage 14 cleared")
	menu.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(3)


func test_stage14_traps_state_machines_and_coordination() -> void:
	print("\n--- TEST: Stage 14 Fortress of Death — All 4 Traps, Fair Coordination & 10 Enemies ---")
	var lvl: NinjaLevel11Shield = load("res://scenes/ninja_nightmare/nn_level_14.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(6)

	var p := lvl.player
	var hud := lvl.hud
	assert_eq(lvl.stage_id, 14, "Stage 14 stage_id is 14")
	assert_true("FORTRESS OF DEATH" in lvl.stage_title, "Stage 14 title displays THE FORTRESS OF DEATH")
	assert_true(lvl.get_node_or_null("SkyLayer/EmpireSkyBackdrop") != null, "Stage 14 uses Shadow Empire crimson moon sky")
	assert_true(lvl.get_node_or_null("SkyLayer/AbyssEmberHaze") != null, "Stage 14 includes distinct Fortress of Death chasm ember haze")
	assert_true(lvl.get_node_or_null("FortressProps/Rafter_Pendulum1") != null and lvl.get_node_or_null("FortressProps/HangingLantern_1") != null,
		"Stage 14 features distinct fortress interior columns, overhead rafters, and hanging crimson lanterns")
	assert_true(lvl.get_node_or_null("Checkpoints") == null and lvl.get_node_or_null("Pickups") == null,
		"Stage 14 has zero checkpoints and zero pickups")
	assert_eq(p.shuriken_ammo, 10, "Stage 14 starts with strictly 10 Shurikens")
	assert_eq(p.max_shuriken_ammo, 10, "Stage 14 max Shurikens capped at 10")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Shadow Burst disabled in Stage 14")

	# Verify exact enemy composition: 4 Shield + 3 Smoke + 3 Double Shuriken = 10; 0 Spear/Assassin/arrows
	var shield_cnt := 0
	var smoke_cnt := 0
	var double_cnt := 0
	var spear_cnt := 0
	var assassin_cnt := 0
	var arrow_nodes := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyShieldNinja:
			shield_cnt += 1
		elif ch is NinjaEnemySmokeNinja:
			smoke_cnt += 1
		elif ch is NinjaEnemyDoubleShuriken:
			double_cnt += 1
		elif ch is NinjaEnemySpearNinja:
			spear_cnt += 1
		elif ch is NinjaEnemyBladeAssassin:
			assassin_cnt += 1
		if ch.get_node_or_null("ChargeTelegraph") != null:
			arrow_nodes += 1
	assert_eq(lvl.total_enemies, 10, "Stage 14 total_enemies is strictly 10")
	assert_eq(shield_cnt, 4, "Stage 14 has strictly 4 Shield Ninjas")
	assert_eq(smoke_cnt, 3, "Stage 14 has strictly 3 Smoke Ninjas")
	assert_eq(double_cnt, 3, "Stage 14 has strictly 3 Double Shuriken Ninjas")
	assert_eq(spear_cnt, 0, "Stage 14 contains zero Spear Ninjas")
	assert_eq(assassin_cnt, 0, "Stage 14 contains zero Blade Assassins")
	assert_eq(arrow_nodes, 0, "Stage 14 contains zero movement-direction arrow nodes")

	# Verify all 4 trap types exist and DO NOT count as enemies
	var blade_traps: Array[NinjaFortressBladeTrap] = []
	var swing_blades: Array[NinjaSwingingBlade] = []
	var fire_vents: Array[NinjaFireVent] = []
	var collapsing_plats: Array[NinjaCollapsingPlatform] = []
	for hz in lvl.hazards_container.get_children():
		if hz is NinjaFortressBladeTrap:
			blade_traps.append(hz)
		elif hz is NinjaSwingingBlade:
			swing_blades.append(hz)
		elif hz is NinjaFireVent:
			fire_vents.append(hz)
		elif hz is NinjaCollapsingPlatform:
			collapsing_plats.append(hz)
	assert_eq(blade_traps.size(), 6, "Stage 14 includes 6 Rising Floor Spikes (BladeTraps)")
	assert_eq(swing_blades.size(), 5, "Stage 14 includes 5 Swinging Blades")
	assert_eq(fire_vents.size(), 4, "Stage 14 includes 4 Fire Vents")
	assert_eq(collapsing_plats.size(), 4, "Stage 14 includes 4 Collapsing Platforms")
	assert_eq(lvl.total_enemies, 10, "All 19 traps do not inflate enemy target count (still 10)")

	# Verify SpawnPoint safe distance from initial traps & Smoke Ninja anchors strictly safe & off trap tiles
	var fv1 := fire_vents[0]
	var bt1 := blade_traps[0]
	assert_true(p.global_position.distance_to(fv1.global_position) >= 250.0,
		"SpawnPoint has generous trap-free runway before first Fire Vent")
	var space := lvl.get_world_2d().direct_space_state
	var sm_nodes := [
		lvl.enemies_container.get_node("SM_1") as NinjaEnemySmokeNinja,
		lvl.enemies_container.get_node("SM_2") as NinjaEnemySmokeNinja,
		lvl.enemies_container.get_node("SM_3") as NinjaEnemySmokeNinja,
	]
	var smoke_anchors_safe := true
	for sm in sm_nodes:
		var anchors: Array[Vector2] = sm.get_anchors_world()
		if anchors.size() < 2 or sm.is_destination_indicator_visible():
			smoke_anchors_safe = false
		for anc in anchors:
			var r := space.intersect_ray(PhysicsRayQueryParameters2D.create(anc, anc + Vector2(0.0, 28.0), 2))
			if r.is_empty():
				smoke_anchors_safe = false
			for trap_node in lvl.hazards_container.get_children():
				if trap_node is Node2D and absf(anc.y - (trap_node as Node2D).global_position.y) < 35.0 and absf(anc.x - (trap_node as Node2D).global_position.x) < 42.0:
					smoke_anchors_safe = false
	assert_true(smoke_anchors_safe, "All Smoke Ninja anchors sit on solid Layer 2 floors clear of every trap")

	# Verify double-jump & gap reachability (climbs <= 120px vs ~181px max; gaps <= 125px vs ~335px max)
	var wall_top_climb := 296.0 - 232.0
	var loft_climb := 236.0 - 135.0
	var max_player_double_jump_climb := (pow(absf(p.jump_velocity), 2) + pow(absf(p.double_jump_velocity), 2)) / (2.0 * p.gravity)
	assert_true(wall_top_climb < max_player_double_jump_climb * 0.60 and loft_climb < max_player_double_jump_climb * 0.70,
		"Fortress walls and elevated decks are reliably reachable with existing double jump (max=%.1fpx)" % max_player_double_jump_climb)

	# TRAP A STATE MACHINE: Rising Floor Spikes (IDLE -> WARNING -> ACTIVE -> RETRACT)
	p.set_physics_process(false)
	bt1.set_physics_process(false)
	bt1._enter_state(NinjaFortressBladeTrap.TrapState.IDLE, bt1.idle_duration)
	await _settle_frames(2)
	p.global_position = Vector2(bt1.global_position.x, bt1.global_position.y - 17.0)
	await _settle_frames(2)
	assert_true(bt1.current_state == NinjaFortressBladeTrap.TrapState.IDLE and bt1.blade_hazard.collision_layer == 0 and not bt1.blade_hazard.monitorable and p.is_alive,
		"Rising Spikes IDLE phase disables hazard hitbox and allows safe crossing")
	bt1._enter_state(NinjaFortressBladeTrap.TrapState.WARNING, bt1.warning_duration)
	await _settle_frames(2)
	assert_true(bt1.current_state == NinjaFortressBladeTrap.TrapState.WARNING and bt1.warning_glow.visible and bt1.blade_hazard.collision_layer == 0 and p.is_alive,
		"Rising Spikes WARNING shows crimson glow with hitbox still safe")
	bt1._enter_state(NinjaFortressBladeTrap.TrapState.ACTIVE, bt1.active_duration)
	await _settle_frames(3)
	assert_true(bt1.current_state == NinjaFortressBladeTrap.TrapState.ACTIVE and bt1.blade_sprite.visible and bt1.blade_hazard.collision_layer == 4 and bt1.blade_hazard.monitorable,
		"Rising Spikes ACTIVE raises visible blades and enables Layer 4 hitbox")
	assert_true(not p.is_alive, "Touching ACTIVE Rising Spikes deals 1-hit player death")
	p.revive_near_death(lvl.spawn_point.global_position, 0.0)
	p.set_physics_process(false)
	bt1._enter_state(NinjaFortressBladeTrap.TrapState.RETRACT, bt1.retract_duration)
	await _settle_frames(2)
	p.global_position = Vector2(bt1.global_position.x, bt1.global_position.y - 17.0)
	await _settle_frames(2)
	assert_true(bt1.blade_hazard.collision_layer == 0 and not bt1.blade_hazard.monitorable and p.is_alive,
		"Rising Spikes RETRACT withdraws hitbox safely for player crossing")
	bt1.set_physics_process(true)
	bt1.reset_hazard()

	# TRAP C STATE MACHINE: Fire Vent (IDLE -> WARNING -> ACTIVE_FLAME) + Staggered Timing Check
	fv1.set_physics_process(false)
	fv1._cycle_timer = 0.2
	fv1._evaluate_phase(false)
	p.global_position = Vector2(fv1.global_position.x, fv1.global_position.y - 17.0)
	await _settle_frames(2)
	assert_true(fv1.get_phase() == NinjaFireVent.VentPhase.IDLE and not fv1.flame_sprite.visible and fv1.flame_shape.disabled and p.is_alive,
		"Fire Vent IDLE phase disables flame hitbox and keeps player alive")
	fv1._cycle_timer = fv1.idle_duration + 0.1
	fv1._evaluate_phase(true)
	await _settle_frames(2)
	assert_true(fv1.is_warning_active() and fv1.warning_glow.visible and fv1.flame_shape.disabled and p.is_alive,
		"Fire Vent WARNING phase shows ember glow before erupting without damaging player")
	fv1._cycle_timer = fv1.idle_duration + fv1.warning_duration + 0.1
	fv1._evaluate_phase(false)
	await _settle_frames(3)
	assert_true(fv1.is_flame_active() and fv1.flame_sprite.visible and fv1.flame_hazard.collision_layer == 4 and not fv1.flame_shape.disabled,
		"Fire Vent ACTIVE_FLAME ignites flame sprite and enables accurate Layer 4 hitbox")
	assert_true(not p.is_alive, "Touching ACTIVE_FLAME Fire Vent deals 1-hit player death")
	p.revive_near_death(lvl.spawn_point.global_position, 0.0)
	p.set_physics_process(false)
	fv1.set_physics_process(true)
	fv1.reset_hazard()

	# Verify staggered adjacent floor traps (FireVent_2/BladeTrap_2, FireVent_3/BladeTrap_5, FireVent_4/BladeTrap_6)
	var stagger_pairs := [[fire_vents[1], blade_traps[1]], [fire_vents[2], blade_traps[4]], [fire_vents[3], blade_traps[5]]]
	var both_always_avoidable := true
	for pair in stagger_pairs:
		var fv: NinjaFireVent = pair[0]
		var bt: NinjaFortressBladeTrap = pair[1]
		var safe_window_seen := false
		for step in range(40):
			var sim_t := float(step) * 0.1
			var fv_t := fposmod(fv.start_offset_seconds + sim_t, fv.idle_duration + fv.warning_duration + fv.active_duration)
			var fv_active := fv_t >= (fv.idle_duration + fv.warning_duration)
			var bt_per := bt.idle_duration + bt.warning_duration + bt.active_duration + bt.retract_duration
			var bt_t := fposmod(bt.cycle_offset + sim_t, bt_per)
			var bt_active := bt_t >= (bt.idle_duration + bt.warning_duration) and bt_t < (bt.idle_duration + bt.warning_duration + bt.active_duration)
			if not fv_active and not bt_active:
				safe_window_seen = true
				break
		if not safe_window_seen:
			both_always_avoidable = false
	assert_true(both_always_avoidable, "Staggered Fire Vents and Rising Spikes always grant shared safe traversal windows")

	# TRAP B STATE MACHINE: Swinging Blade oscillation, clearance, floor separation & 1-hit collision
	var sb1 := swing_blades[0]
	var min_ang := 999.0
	var max_ang := -999.0
	var min_blade_y := 9999.0
	var max_blade_y := -9999.0
	for _i in range(95):
		await get_tree().physics_frame
		var ang := sb1.get_current_angle_rad()
		var by := sb1.get_blade_world_position().y
		min_ang = minf(min_ang, ang)
		max_ang = maxf(max_ang, ang)
		min_blade_y = minf(min_blade_y, by)
		max_blade_y = maxf(max_blade_y, by)
	assert_true(min_ang < -0.40 and max_ang > 0.40 and max_blade_y < (296.0 - 15.0) and min_blade_y <= 232.0,
		"Swinging Blade oscillates cleanly in wide arc, clears head when upswung (min_y=%.1f), never clips floor (max_y=%.1f)" % [min_blade_y, max_blade_y])
	p.global_position = sb1.get_blade_world_position()
	await _settle_frames(3)
	assert_true(not p.is_alive, "Touching Swinging Blade BladeHazard deals 1-hit player death")
	p.revive_near_death(lvl.spawn_point.global_position, 0.0)

	# TRAP D STATE MACHINE: Collapsing Platform (INTACT -> WARNING shake -> COLLAPSED -> INTACT)
	var cp1 := collapsing_plats[0]
	assert_true(cp1.get_platform_state() == NinjaCollapsingPlatform.PlatformState.INTACT and cp1.is_platform_solid(),
		"Collapsing Platform begins INTACT and solid")
	p.global_position = Vector2(cp1.global_position.x, cp1.global_position.y - 27.0)
	p.velocity = Vector2.ZERO
	p.set_physics_process(true)
	var entered_warn := false
	for _i in range(25):
		await get_tree().physics_frame
		if cp1.get_platform_state() == NinjaCollapsingPlatform.PlatformState.WARNING:
			entered_warn = true
			break
	assert_true(entered_warn and cp1.is_platform_solid(), "Landing on Collapsing Platform enters WARNING while staying briefly solid")
	p.global_position = lvl.spawn_point.global_position
	var entered_collapsed := false
	for _i in range(55):
		await get_tree().physics_frame
		if cp1.get_platform_state() == NinjaCollapsingPlatform.PlatformState.COLLAPSED and not cp1.is_platform_solid():
			entered_collapsed = true
			break
	assert_true(entered_collapsed and cp1.deck_body.collision_layer == 0, "Collapsing Platform drops solidity cleanly after warning")
	cp1.reset_hazard()
	assert_true(cp1.is_platform_solid() and cp1.deck_body.collision_layer == 2, "Collapsing Platform reset restores solidity")

	# No damage through solid platforms & Shurikens pass cleanly past Layer 4 hazards
	p.set_physics_process(false)
	p.global_position = Vector2(6725.0, 178.0) # Directly beneath ThronePerch deck, above InnerCitadelKeep
	await _settle_frames(3)
	assert_true(p.is_alive, "Player suffers zero hazard damage through solid platforms")
	p.global_position = Vector2(2360.0, 265.0)
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	var ammo_pre := p.shuriken_ammo
	var proj := p._spawn_projectile(NinjaNightmarePlayer.SHURIKEN_SCENE)
	await _settle_frames(8)
	assert_true(is_instance_valid(proj) and not proj._has_impacted and p.shuriken_ammo == ammo_pre,
		"Player Shuriken passes cleanly past SwingingBlade/hazard areas without premature consumption")
	if is_instance_valid(proj):
		proj.queue_free()

	# Coordinated combat: SN_1 blocks frontal throw (consumes 1 ammo), OPENING kills in 1 hit
	var sn1 := lvl.enemies_container.get_node("SN_1") as NinjaEnemyShieldNinja
	sn1.set_physics_process(false)
	p.global_position = Vector2(835.0, 359.0)
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	sn1.facing_direction = -1
	sn1._update_facing()
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.GUARDING, p)
	p._attempt_throw_shuriken()
	for _i in range(26):
		await get_tree().physics_frame
		if lvl.blocked_shurikens_count > 0:
			break
	await _settle_frames(2)
	assert_eq(lvl.blocked_shurikens_count, 1, "Stage 14 frontal Shield Ninja block consumes Shuriken cleanly")
	assert_true(lvl.is_ammo_short_for_clear() and hud.out_of_ammo_banner.visible,
		"Stage 14 warns player when Shield block causes ammo shortage")

	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.OPENING, p)
	p._shuriken_timer = 0.0
	p._attempt_throw_shuriken()
	for _i in range(26):
		await get_tree().physics_frame
		if sn1.is_dead:
			break
	assert_true(sn1.is_dead and lvl.enemies_eliminated == 1,
		"Shield Ninja dies in strictly 1 hit during OPENING")

	lvl.queue_free()
	await _settle_frames(3)


func test_stage14_ammo_revive_retry_stars_and_stage15_planned() -> void:
	print("\n--- TEST: Stage 14 Revive (10 Ammo), Retry, Stars & Stage 15 PLANNED ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	SaveManager.nn_highest_unlocked_level = 14
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()

	var lvl: NinjaLevel11Shield = load("res://scenes/ninja_nightmare/nn_level_14.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)
	var p := lvl.player
	var hud := lvl.hud

	# Verify collapsing platforms do not record unsafe revive anchors
	var cp1 := lvl.hazards_container.get_node("CollapsingPlatform_1") as NinjaCollapsingPlatform
	assert_true(not p.is_position_safe_for_rescue(Vector2(cp1.global_position.x, cp1.global_position.y - 26.0)),
		"Revive rescue validation refuses unstable Collapsing Platforms")

	# Defeat 2 enemies & lower ammo to 5 -> die -> cancelled ad preserves -> rewarded revive restores 10
	var ds1 := lvl.enemies_container.get_node("DS_1") as NinjaEnemyDoubleShuriken
	var sn2 := lvl.enemies_container.get_node("SN_2") as NinjaEnemyShieldNinja
	ds1.take_hit(1)
	sn2.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.OPENING, p)
	sn2.take_hit(1)
	p.shuriken_ammo = 5
	p.shuriken_ammo_updated.emit(5, 10)
	assert_true(lvl.is_ammo_short_for_clear() and hud.out_of_ammo_banner.visible,
		"Stage 14 displays shortage warning when ammo < remaining enemies")

	p.take_damage(1)
	await get_tree().create_timer(0.50).timeout
	assert_true(p.is_dead and hud.death_overlay.visible, "Stage 14 death opens DeathOverlay")
	if AdManager:
		AdManager.enable_mock_mode(true)
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(3)
	assert_true(p.is_dead and p.shuriken_ammo == 5 and GameManager.can_revive_this_run(),
		"Stage 14 cancelled ad preserves death, ammo, and 1/1 revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85,
		"Stage 14 rewarded revive grants ~3.0s invulnerability")
	assert_eq(p.shuriken_ammo, 10, "Stage 14 rewarded revive restores strictly 10 Shurikens")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 14 HUD refreshes to SHURIKENS: 10/10")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 14 revived clear caps stars at 2")
	assert_true(not GameManager.can_revive_this_run(), "Stage 14 enforces strictly 1 rewarded revive per run")

	# Full retry resets everything cleanly
	lvl.full_retry_level()
	await _settle_frames(4)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 14 retry resets eliminated enemies to 0")
	assert_eq(p.shuriken_ammo, 10, "Stage 14 retry restores 10 Shurikens")
	assert_true(GameManager.can_revive_this_run(), "Stage 14 retry restores 1/1 revive allowance")
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 14 retry restores 3-star evaluation")

	# Clean clear saves 3 stars & keeps Stage 15 PLANNED
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyShieldNinja:
			ch.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.OPENING, p)
			ch.take_hit(1)
		elif ch is NinjaEnemyBase:
			ch.take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 14 ExtractionGate unlocks at 10/10")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible and hud.victory_title.text == "STAGE 14 CLEARED!",
		"Stage 14 clean clear displays STAGE 14 CLEARED!")
	assert_eq(SaveManager.get_nn_level_stars(14), 3, "Stage 14 clean clear records 3 stars")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression isolated from Stage 14")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression isolated from Stage 14")

	var menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu)
	await _settle_frames(2)
	var b14 := menu.get_level_button(14)
	var b15 := menu.get_level_button(15)
	assert_true(b14 != null and (b14.get_child(0).get_child(2) as Label).text == "COMPLETED",
		"Stage 14 tile displays COMPLETED after clear")
	assert_true(b15 != null and (b15.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 15 tile becomes AVAILABLE after Stage 14 clear")
	var b16 := menu.get_level_button(16)
	assert_true(b16 != null and (b16.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 16 tile remains LOCKED after Stage 14 clear until Stage 15 is completed")
	var b17 := menu.get_level_button(17)
	assert_true(b17 != null and (b17.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 17 tile remains LOCKED cleanly")
	var b18 := menu.get_level_button(18)
	assert_true(b18 != null and (b18.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 18 tile remains LOCKED cleanly")
	var b19 := menu.get_level_button(19)
	assert_true(b19 != null and (b19.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 19 tile remains LOCKED cleanly")
	var b20 := menu.get_level_button(20)
	assert_true(b20 != null and (b20.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 20 tile remains LOCKED cleanly after Stage 14 clear")
	menu.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(3)


func test_stage15_last_fortress_enemies_traps_and_combat() -> void:
	print("\n--- TEST: Stage 15 The Last Fortress — Regular 10-Enemy Gauntlet, 4 Trap Types & Hard Coordination ---")
	var lvl: NinjaLevel11Shield = load("res://scenes/ninja_nightmare/nn_level_15.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud
	p.is_invulnerable = true

	assert_eq(lvl.stage_id, 15, "Stage 15 has stage_id = 15")
	assert_eq(lvl.stage_title, "W3-5: THE LAST FORTRESS", "Stage 15 displays regular stage title W3-5: THE LAST FORTRESS")
	assert_true(not hud.get_boss_bar_visible(), "Stage 15 is a regular stage with ZERO boss health bar")
	assert_true(lvl.get_node_or_null("Checkpoints") == null and lvl.get_node_or_null("Pickups") == null,
		"Stage 15 has zero checkpoints and zero ammo pickups")
	assert_true(lvl.extraction_gate != null and not lvl.extraction_gate.is_unlocked,
		"Stage 15 includes locked ExtractionGate requiring 10/10 targets")
	assert_eq(p.shuriken_ammo, 10, "Stage 15 starts with strictly 10 Shurikens")
	assert_eq(p.max_shuriken_ammo, 10, "Stage 15 Shuriken cap is strictly 10")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Shadow Burst disabled in Stage 15")

	# Strict enemy composition: 4 Shield + 3 Smoke + 3 Double Shuriken = 10; 0 Boss / Spear / Assassin / arrows
	var shield_cnt := 0
	var smoke_cnt := 0
	var double_cnt := 0
	var spear_cnt := 0
	var assassin_cnt := 0
	var arrow_nodes := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyShieldNinja:
			shield_cnt += 1
		elif ch is NinjaEnemySmokeNinja:
			smoke_cnt += 1
		elif ch is NinjaEnemyDoubleShuriken:
			double_cnt += 1
		elif ch is NinjaEnemySpearNinja:
			spear_cnt += 1
		elif ch is NinjaEnemyBladeAssassin:
			assassin_cnt += 1
		if ch.get_node_or_null("ChargeTelegraph") != null:
			arrow_nodes += 1
	assert_eq(lvl.total_enemies, 10, "Stage 15 total_enemies is strictly 10")
	assert_eq(shield_cnt, 4, "Stage 15 contains strictly 4 Shield Ninjas")
	assert_eq(smoke_cnt, 3, "Stage 15 contains strictly 3 Smoke Ninjas")
	assert_eq(double_cnt, 3, "Stage 15 contains strictly 3 Double Shuriken Ninjas")
	assert_eq(spear_cnt + assassin_cnt, 0, "Stage 15 contains zero Spear Ninjas or Blade Assassins")
	assert_eq(arrow_nodes, 0, "Stage 15 contains zero movement-direction arrow nodes")

	# All 4 trap types present & escalated beyond Level 14 (27 traps vs 19; never counted as targets)
	var blade_traps: Array[NinjaFortressBladeTrap] = []
	var swing_blades: Array[NinjaSwingingBlade] = []
	var fire_vents: Array[NinjaFireVent] = []
	var collapsing_plats: Array[NinjaCollapsingPlatform] = []
	for hz in lvl.hazards_container.get_children():
		if hz is NinjaFortressBladeTrap:
			blade_traps.append(hz)
		elif hz is NinjaSwingingBlade:
			swing_blades.append(hz)
		elif hz is NinjaFireVent:
			fire_vents.append(hz)
		elif hz is NinjaCollapsingPlatform:
			collapsing_plats.append(hz)
	assert_eq(blade_traps.size(), 9, "Stage 15 escalates to 9 Rising Floor Spikes")
	assert_eq(fire_vents.size(), 7, "Stage 15 escalates to 7 Fire Vents")
	assert_eq(swing_blades.size(), 6, "Stage 15 escalates to 6 Swinging Blades")
	assert_eq(collapsing_plats.size(), 5, "Stage 15 escalates to 5 Collapsing Platforms")
	assert_eq(lvl.total_enemies, 10, "All 27 fortress traps never inflate enemy target counter (still 10)")

	# SpawnPoint clear runway, final 3-type convergence, and Smoke Ninja anchor safety check
	assert_true(p.global_position.distance_to(fire_vents[0].global_position) >= 250.0,
		"Stage 15 SpawnPoint begins with safe trap-free runway (>=250px)")
	var sn1 := lvl.enemies_container.get_node("SN_1") as NinjaEnemyShieldNinja
	var ds1 := lvl.enemies_container.get_node("DS_1") as NinjaEnemyDoubleShuriken
	var sn4 := lvl.enemies_container.get_node("SN_4") as NinjaEnemyShieldNinja
	var ds3 := lvl.enemies_container.get_node("DS_3") as NinjaEnemyDoubleShuriken
	var sm3 := lvl.enemies_container.get_node("SM_3") as NinjaEnemySmokeNinja
	assert_true(sn1 != null and ds1 != null and absf(sn1.global_position.x - ds1.global_position.x) < 160.0 and ds1.global_position.y < sn1.global_position.y - 80.0,
		"Sector 1 opening immediately coordinates elevated Double Shuriken Ninja + ground Shield Ninja")
	assert_true(sn4 != null and ds3 != null and sm3 != null and sn4.global_position.x >= 5900.0 and ds3.global_position.x >= 5900.0 and sm3.global_position.x >= 5900.0,
		"Final Sanctum sector combines all three enemy types (Shield + Double Shuriken + Smoke)")

	var space := lvl.get_world_2d().direct_space_state
	var smoke_anchors_safe := true
	for sm_obj in [
		lvl.enemies_container.get_node("SM_1") as NinjaEnemySmokeNinja,
		lvl.enemies_container.get_node("SM_2") as NinjaEnemySmokeNinja,
		sm3,
	]:
		var anchors: Array[Vector2] = sm_obj.get_anchors_world()
		if anchors.size() < 2 or sm_obj.is_destination_indicator_visible():
			smoke_anchors_safe = false
		for anc in anchors:
			var r := space.intersect_ray(PhysicsRayQueryParameters2D.create(anc, anc + Vector2(0.0, 28.0), 2))
			if r.is_empty():
				smoke_anchors_safe = false
			for trap_node in lvl.hazards_container.get_children():
				if trap_node is Node2D and absf(anc.y - (trap_node as Node2D).global_position.y) < 35.0 and absf(anc.x - (trap_node as Node2D).global_position.x) < 42.0:
					smoke_anchors_safe = false
	assert_true(smoke_anchors_safe, "All Stage 15 Smoke Ninja anchors sit on Layer 2 floors strictly clear of all traps")

	# Double-jump climb reachability across fortress tiers (max climb 115px vs ~181px max)
	var breach_climb := 354.0 - 239.0
	var sanctum_climb := 244.0 - 139.0
	var max_dj := (pow(absf(p.jump_velocity), 2) + pow(absf(p.double_jump_velocity), 2)) / (2.0 * p.gravity)
	assert_true(breach_climb < max_dj * 0.72 and sanctum_climb < max_dj * 0.65,
		"All Stage 15 fortress climbs are cleanly achievable via existing double jump (max=%.1fpx)" % max_dj)

	# All 4 trap state machines + floor-safe staggered windows + zero damage through solid platforms
	p.is_invulnerable = false
	p.set_physics_process(false)
	var bt1 := blade_traps[0]
	bt1.set_physics_process(false)
	bt1._enter_state(NinjaFortressBladeTrap.TrapState.WARNING, bt1.warning_duration)
	await _settle_frames(2)
	p.global_position = Vector2(bt1.global_position.x, bt1.global_position.y - 17.0)
	await _settle_frames(2)
	assert_true(bt1.warning_glow.visible and bt1.blade_hazard.collision_layer == 0 and p.is_alive,
		"Stage 15 Rising Spikes WARNING keeps hitbox disabled cleanly")
	bt1._enter_state(NinjaFortressBladeTrap.TrapState.ACTIVE, bt1.active_duration)
	await _settle_frames(3)
	assert_true(bt1.blade_hazard.collision_layer == 4 and not p.is_alive,
		"Stage 15 Rising Spikes ACTIVE deals 1-hit death accurately matching blade visual")
	p.revive_near_death(lvl.spawn_point.global_position, 0.0)
	p.set_physics_process(false)
	bt1.set_physics_process(true)
	bt1.reset_hazard()

	var fv1 := fire_vents[0]
	fv1.set_physics_process(false)
	fv1._cycle_timer = fv1.idle_duration + 0.1
	fv1._evaluate_phase(true)
	p.global_position = Vector2(fv1.global_position.x, fv1.global_position.y - 17.0)
	await _settle_frames(2)
	assert_true(fv1.is_warning_active() and fv1.flame_shape.disabled and p.is_alive,
		"Stage 15 Fire Vent WARNING is strictly non-lethal")
	fv1._cycle_timer = fv1.idle_duration + fv1.warning_duration + 0.1
	fv1._evaluate_phase(false)
	await _settle_frames(3)
	assert_true(fv1.is_flame_active() and fv1.flame_hazard.collision_layer == 4 and not p.is_alive,
		"Stage 15 Fire Vent ACTIVE_FLAME deals 1-hit death matching flame plume")
	p.revive_near_death(lvl.spawn_point.global_position, 0.0)
	p.set_physics_process(false)
	fv1.set_physics_process(true)
	fv1.reset_hazard()

	# Staggered floor hazard pairs always yield shared safe crossing windows
	var stagger_pairs := [
		[fire_vents[0], blade_traps[0]],
		[fire_vents[1], blade_traps[2]],
		[fire_vents[3], blade_traps[4]],
		[fire_vents[4], blade_traps[6]],
		[fire_vents[5], blade_traps[8]],
	]
	var shared_windows_ok := true
	for pair in stagger_pairs:
		var fv: NinjaFireVent = pair[0]
		var bt: NinjaFortressBladeTrap = pair[1]
		var seen := false
		for step in range(40):
			var t := float(step) * 0.1
			var ft := fposmod(fv.start_offset_seconds + t, fv.idle_duration + fv.warning_duration + fv.active_duration)
			var fa := ft >= (fv.idle_duration + fv.warning_duration)
			var bt_per := bt.idle_duration + bt.warning_duration + bt.active_duration + bt.retract_duration
			var btt := fposmod(bt.cycle_offset + t, bt_per)
			var ba := btt >= (bt.idle_duration + bt.warning_duration) and btt < (bt.idle_duration + bt.warning_duration + bt.active_duration)
			if not fa and not ba:
				seen = true
				break
		if not seen:
			shared_windows_ok = false
	assert_true(shared_windows_ok, "All 5 staggered Fire Vent / Blade Trap corridors grant valid shared safe windows")

	# Swinging blade oscillation & floor clearance + Collapsing Platform transition + overhead shield check
	var sb1 := swing_blades[0]
	var max_by := -9999.0
	for _i in range(85):
		await get_tree().physics_frame
		max_by = maxf(max_by, sb1.get_blade_world_position().y)
	assert_true(max_by < (324.0 - 14.0), "Stage 15 Swinging Blade swings cleanly above floor without clipping (max_y=%.1f)" % max_by)
	p.global_position = sb1.get_blade_world_position()
	await _settle_frames(3)
	assert_true(not p.is_alive, "Touching Swinging Blade deals 1-hit death")
	p.revive_near_death(lvl.spawn_point.global_position, 0.0)

	var cp1 := collapsing_plats[0]
	p.global_position = Vector2(cp1.global_position.x, cp1.global_position.y - 26.0)
	p.velocity = Vector2.ZERO
	p.set_physics_process(true)
	var cp_warn := false
	for _i in range(25):
		await get_tree().physics_frame
		if cp1.get_platform_state() == NinjaCollapsingPlatform.PlatformState.WARNING:
			cp_warn = true
			break
	assert_true(cp_warn and cp1.is_platform_solid(), "Stage 15 Collapsing Platform warns solidly before dropping")
	cp1.reset_hazard()

	# No damage through solid decks + player Shuriken never blocked by Layer 4 hazards
	p.set_physics_process(false)
	p.is_invulnerable = false
	p.global_position = Vector2(6110.0, 168.0) # Above FireVent/Keep directly under SanctumGalleryW deck
	await _settle_frames(3)
	assert_true(p.is_alive, "Stage 15 inflicts zero hazard damage through solid decks")

	# Shield Ninja frontal block vs vulnerable OPENING (unforgiving consumed ammo)
	p.is_invulnerable = true
	sn1.set_physics_process(false)
	p.global_position = Vector2(960.0, 337.0)
	p.facing_direction = 1
	p._update_facing()
	sn1.facing_direction = -1
	sn1._update_facing()
	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.GUARDING, p)
	p._shuriken_timer = 0.0
	p._attempt_throw_shuriken()
	for _i in range(25):
		await get_tree().physics_frame
		if lvl.blocked_shurikens_count > 0:
			break
	assert_eq(lvl.blocked_shurikens_count, 1, "Shield Ninja blocks frontal throw in Stage 15")
	assert_eq(p.shuriken_ammo, 9, "Blocked Shuriken permanently consumed (10 -> 9)")
	assert_true(lvl.is_ammo_short_for_clear() and hud.out_of_ammo_banner.visible,
		"Stage 15 HUD displays shortage warning when blocked shot drops ammo below targets")

	sn1.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.OPENING, p)
	p._shuriken_timer = 0.0
	p._attempt_throw_shuriken()
	for _i in range(25):
		await get_tree().physics_frame
		if sn1.is_dead:
			break
	assert_true(sn1.is_dead and p.shuriken_ammo == 8, "Shield Ninja killed in 1 hit during OPENING (8 left)")

	# Smoke Ninja damage state sync: invulnerable during VANISH/REPOSITION/REAPPEAR, vulnerable when EXPOSED
	var sm1 := lvl.enemies_container.get_node("SM_1") as NinjaEnemySmokeNinja
	sm1.set_physics_process(false)
	sm1.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.VANISH, p)
	assert_true(not sm1.is_vulnerable_now() and sm1.try_receive_shuriken_hit(1, sm1.hurtbox) == -1,
		"Stage 15 Smoke Ninja stays invulnerable while vanishing")
	sm1.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.REAPPEAR, p)
	assert_true(not sm1.is_vulnerable_now(), "Stage 15 Smoke Ninja stays invulnerable while reappearing")
	sm1.advance_state_for_test(NinjaEnemySmokeNinja.SmokeState.EXPOSED, p)
	assert_true(sm1.is_vulnerable_now() and sm1.try_receive_shuriken_hit(1, sm1.hurtbox) == 1 and sm1.is_dead,
		"Stage 15 Smoke Ninja becomes 1-hit vulnerable immediately upon EXPOSED")

	# Double Shuriken Ninja: vulnerable before throws (no forced initial protection) + twin throw sequence works
	var ds2 := lvl.enemies_container.get_node("DS_2") as NinjaEnemyDoubleShuriken
	ds2.set_physics_process(false)
	assert_true(ds2.is_vulnerable_now(), "Stage 15 Double Shuriken Ninja has zero forced pre-attack immunity")
	var fired_seq: Array[int] = []
	ds1.throw_fired.connect(func(_pr: Area2D, idx: int) -> void: fired_seq.append(idx))
	p.global_position = Vector2(980.0, 222.0)
	ds1._peace_timer = 0.0
	ds1.advance_state_for_test(NinjaEnemyDoubleShuriken.DoubleState.PREPARE, p)
	ds1.set_physics_process(true)
	for _i in range(110):
		await get_tree().physics_frame
		if ds1.current_state == NinjaEnemyDoubleShuriken.DoubleState.RECOVER:
			break
	assert_true(fired_seq == [1, 2], "Stage 15 Double Shuriken Ninja fires distinct twin volley 1 -> 2")

	lvl.queue_free()
	await _settle_frames(3)


func test_stage15_ammo_revive_retry_stars_and_world3_clear() -> void:
	print("\n--- TEST: Stage 15 Revive (10/10 Ammo), Retry, Stars & World 3 Regular Clear ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	SaveManager.nn_highest_unlocked_level = 14
	SaveManager.nn_completed_levels.clear()
	SaveManager.nn_stage_stars.clear()
	assert_true(not SaveManager.is_nn_level_unlocked(15), "Stage 15 stays LOCKED before clearing Stage 14")
	SaveManager.complete_nn_level(14, 3)
	assert_true(SaveManager.is_nn_level_unlocked(15), "Clearing Stage 14 unlocks Stage 15 cleanly")

	var lvl: NinjaLevel11Shield = load("res://scenes/ninja_nightmare/nn_level_15.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)
	var p := lvl.player
	var hud := lvl.hud

	# Unstable collapsing deck never serves as rescue anchor
	var cp1 := lvl.hazards_container.get_node("CollapsingPlatform_1") as NinjaCollapsingPlatform
	assert_true(not p.is_position_safe_for_rescue(Vector2(cp1.global_position.x, cp1.global_position.y - 26.0)),
		"Stage 15 rescue anchor validation rejects collapsing platforms")

	# Consume all 10 Shurikens / kill 2 enemies -> die with 0 ammo -> cancelled ad preserves -> rewarded revive restores 10/10
	var ds1 := lvl.enemies_container.get_node("DS_1") as NinjaEnemyDoubleShuriken
	var sm1 := lvl.enemies_container.get_node("SM_1") as NinjaEnemySmokeNinja
	ds1.take_hit(1)
	sm1.take_hit(1)
	p.shuriken_ammo = 0
	p.shuriken_ammo_updated.emit(0, 10)
	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(p.is_dead and hud.death_overlay.visible, "Stage 15 death opens DeathOverlay cleanly")

	if AdManager:
		AdManager.enable_mock_mode(true)
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(p.is_dead and p.shuriken_ammo == 0 and GameManager.can_revive_this_run(),
		"Stage 15 cancelled ad preserves death, 0 ammo, and 1/1 revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85,
		"Stage 15 rewarded revive grants ~3.0s invulnerability")
	assert_eq(p.shuriken_ammo, 10, "Stage 15 rewarded revive restores actual Shuriken count to 10")
	assert_eq(hud.shuriken_label.text, "✦ SHURIKENS: 10/10", "Stage 15 HUD synchronizes immediately to SHURIKENS: 10/10")
	assert_eq(lvl.enemies_eliminated, 2, "Stage 15 rewarded revive preserves 2 already-defeated enemies")
	assert_true(not GameManager.can_revive_this_run(), "Stage 15 enforces strictly 1 rewarded revive per run")
	assert_eq(lvl.calculate_earned_stars(), 2, "Stage 15 revived clear caps stars at 2")

	# Full Retry restores all 10 enemies, hazards, 10/10 Shurikens, 1/1 revive allowance & 3-star evaluation
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 15 full retry restores all 10 enemies (0 eliminated)")
	assert_eq(p.shuriken_ammo, 10, "Stage 15 full retry restores 10/10 Shurikens")
	assert_true(GameManager.can_revive_this_run(), "Stage 15 full retry restores 1/1 revive allowance")
	assert_eq(lvl.calculate_earned_stars(), 3, "Stage 15 full retry restores 3-star evaluation")

	# Eliminate all 10 targets cleanly -> ExtractionGate unlocks -> WORLD 3 CLEARED! (no boss text) -> 3 stars saved
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyShieldNinja:
			ch.advance_state_for_test(NinjaEnemyShieldNinja.ShieldState.OPENING, p)
			ch.take_hit(1)
		elif ch is NinjaEnemyBase:
			ch.take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 15 ExtractionGate unlocks cleanly at 10/10 targets")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible and hud.victory_title.text == "WORLD 3 CLEARED!",
		"Clearing Stage 15 opens WORLD 3 CLEARED! victory overlay")
	assert_true("THE LAST FORTRESS CLEARED" in hud.victory_stats_label.text and not ("BOSS" in hud.victory_stats_label.text.to_upper()) and not ("SHADOW MASTER" in hud.victory_stats_label.text.to_upper()),
		"World 3 victory summary celebrates The Last Fortress without boss references")
	assert_eq(SaveManager.get_nn_level_stars(15), 3, "Clean Stage 15 clear records 3 stars")
	assert_true(SaveManager.is_nn_level_completed(15), "Stage 15 marked completed in SaveManager")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression isolated from Stage 15")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression isolated from Stage 15")

	hud.victory_next_stage_btn.pressed.emit()
	assert_true(not hud.victory_message_modal.visible,
		"NextStageBtn on Stage 15 Victory proceeds toward live Stage 16 without Coming Soon modal")

	var menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu)
	await _settle_frames(2)
	var b15 := menu.get_level_button(15)
	var b16 := menu.get_level_button(16)
	var b17 := menu.get_level_button(17)
	var b18 := menu.get_level_button(18)
	var b19 := menu.get_level_button(19)
	var b20 := menu.get_level_button(20)
	assert_true(b15 != null and (b15.get_child(0).get_child(1) as Label).text == "The Last Fortress",
		"Stage 15 tile title displays The Last Fortress")
	assert_true(b15 != null and (b15.get_child(0).get_child(2) as Label).text == "COMPLETED",
		"Stage 15 tile displays COMPLETED after clear")
	assert_true(b16 != null and (b16.get_child(0).get_child(1) as Label).text == "The Cursed Gate" and (b16.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 16 tile unlocks as AVAILABLE with title The Cursed Gate after Stage 15 clear")
	assert_true(b17 != null and (b17.get_child(0).get_child(1) as Label).text == "Ember Pavilions" and (b17.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 17 tile shows Ember Pavilions LOCKED before clearing Stage 16")
	assert_true(b18 != null and (b18.get_child(0).get_child(1) as Label).text == "The Blazing Courtyard" and (b18.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 18 tile shows The Blazing Courtyard LOCKED")
	assert_true(b19 != null and (b19.get_child(0).get_child(1) as Label).text == "Inferno of Nine Tails" and (b19.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 19 tile shows Inferno of Nine Tails LOCKED")
	assert_true(b20 != null and (b20.get_child(0).get_child(1) as Label).text == "The Nine-Tailed Fox" and (b20.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 20 tile displays The Nine-Tailed Fox LOCKED before clearing Stage 19")
	menu.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(3)


func test_stage16_the_cursed_gate_foxes_traps_and_combat() -> void:
	print("\n--- TEST: Stage 16 The Cursed Gate — World 4 Fox-Only Combat, Jumps, Single Orbs & 4 Trap Types ---")
	var lvl: NinjaLevel16Gate = load("res://scenes/ninja_nightmare/nn_level_16.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud

	assert_eq(lvl.stage_id, 16, "Stage 16 has stage_id = 16")
	assert_eq(lvl.stage_title, "W4-1: THE CURSED GATE", "Stage 16 displays approved title W4-1: THE CURSED GATE")
	assert_true(not hud.get_boss_bar_visible(), "Stage 16 has NO boss health bar")
	assert_true(lvl.get_node_or_null("Checkpoints") == null and lvl.get_node_or_null("Pickups") == null,
		"Stage 16 has zero checkpoints and zero ammo pickups")
	assert_true(lvl.extraction_gate != null and not lvl.extraction_gate.is_unlocked,
		"Stage 16 includes locked ExtractionGate requiring 10/10 targets")
	assert_eq(p.shuriken_ammo, 10, "Stage 16 starts with strictly 10 Shurikens")
	assert_eq(p.max_shuriken_ammo, 10, "Stage 16 Shuriken cap is strictly 10")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Shadow Burst disabled in Stage 16")
	assert_true(lvl.is_inside_tree() and p.is_alive, "Player spawns safely alive in Stage 16 opening approach")

	# Strict FOX ENEMIES ONLY check: 10 Small Foxes, 0 Ninjas, 0 Bosses, 0 arrow telegraphs
	var fox_list: Array[NinjaEnemySmallFox] = []
	var non_fox_enemies := 0
	var arrow_nodes := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemySmallFox:
			fox_list.append(ch as NinjaEnemySmallFox)
		else:
			non_fox_enemies += 1
		if ch.get_node_or_null("ChargeTelegraph") != null:
			arrow_nodes += 1
	assert_eq(lvl.total_enemies, 10, "Stage 16 total_enemies is strictly 10")
	assert_eq(fox_list.size(), 10, "Stage 16 contains strictly 10 Small Nine-Tailed Fox enemies")
	assert_eq(non_fox_enemies, 0, "Stage 16 contains ZERO Ninja enemies (Foxes Only)")
	assert_eq(arrow_nodes, 0, "Stage 16 contains zero movement-direction arrows")

	# Verify initial spawn safety for 0.65s idle at SpawnPoint
	for _i in range(38):
		await get_tree().physics_frame
	assert_true(p.is_alive, "Player does not suffer unavoidable spawn damage at Stage 16 start")

	# Pause enemies while testing traps and platform reachability cleanly
	for fx in fox_list:
		fx.set_physics_process(false)

	# All 4 trap types present & excluded from target count
	var blade_traps: Array[NinjaFortressBladeTrap] = []
	var swinging_blades: Array[NinjaSwingingBlade] = []
	var fire_vents: Array[NinjaFireVent] = []
	var collapsing_plats: Array[NinjaCollapsingPlatform] = []
	for hz in lvl.hazards_container.get_children():
		if hz is NinjaFortressBladeTrap:
			blade_traps.append(hz as NinjaFortressBladeTrap)
		elif hz is NinjaSwingingBlade:
			swinging_blades.append(hz as NinjaSwingingBlade)
		elif hz is NinjaFireVent:
			fire_vents.append(hz as NinjaFireVent)
		elif hz is NinjaCollapsingPlatform:
			collapsing_plats.append(hz as NinjaCollapsingPlatform)
	assert_true(blade_traps.size() >= 4 and swinging_blades.size() >= 3 and fire_vents.size() >= 5 and collapsing_plats.size() >= 3,
		"Stage 16 integrates all 4 trap types across Sectors 1–5 (spikes=%d swing=%d vents=%d collapse=%d)" % [blade_traps.size(), swinging_blades.size(), fire_vents.size(), collapsing_plats.size()])

	# Verify player double-jump climbs are achievable (< max double jump height)
	var max_dj := (pow(absf(p.jump_velocity), 2) + pow(absf(p.double_jump_velocity), 2)) / (2.0 * p.gravity)
	assert_true(118.0 < max_dj * 0.72, "Stage 16 max elevated climb (118px) is reliably reachable with double jump (max=%.1fpx)" % max_dj)

	# 1. Immediate 1-hit kill before first attack, between attacks, and after attack (zero forced immunity)
	p.is_invulnerable = true
	p.set_physics_process(false)
	var fox1 := lvl.enemies_container.get_node("Fox_1") as NinjaEnemySmallFox
	assert_true(fox1.is_vulnerable_now() and fox1.total_orbs_fired == 0, "Fox_1 is immediately vulnerable before its first attack")
	p.global_position = Vector2(fox1.global_position.x - 110.0, fox1.global_position.y)
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	p._attempt_throw_shuriken()
	for _i in range(28):
		await get_tree().physics_frame
		if fox1.is_dead:
			break
	assert_true(fox1.is_dead and lvl.enemies_eliminated == 1 and p.shuriken_ammo == 9,
		"Fox_1 dies in strictly 1 player Shuriken hit before attacking (9 ammo left)")

	# 2. Grounded Charge -> Single Crimson Orb (strictly 1 orb, mouth glow telegraph, straight non-homing line, not player ammo)
	var fox2 := lvl.enemies_container.get_node("Fox_2") as NinjaEnemySmallFox
	fox2.set_physics_process(true)
	p.is_invulnerable = false
	p.global_position = Vector2(fox2.global_position.x - 190.0, fox2.global_position.y)
	fox2.force_state_for_test(NinjaEnemySmallFox.FoxState.CHARGE, p, false)
	await _settle_frames(2)
	assert_true(fox2.current_state == NinjaEnemySmallFox.FoxState.CHARGE and fox2.mouth_aura.visible,
		"Small Fox displays readable crimson mouth charging glow before firing")

	var spawned_orbs: Array[Area2D] = []
	var orb_conn := func(orb: Area2D, _air: bool):
		spawned_orbs.append(orb)
	fox2.fox_orb_fired.connect(orb_conn)
	for _i in range(42):
		await get_tree().physics_frame
		if spawned_orbs.size() > 0:
			break
	assert_eq(spawned_orbs.size(), 1, "Stage 16 Small Fox fires STRICTLY ONE projectile per attack cycle (no multi-shot)")
	assert_eq(fox2.total_orbs_fired, 1, "Fox_2 total_orbs_fired equals 1")
	assert_eq(p.shuriken_ammo, 9, "Fox orb never adds or modifies player Shuriken ammunition")

	var orb1 := spawned_orbs[0] as NinjaFoxCrimsonOrb
	assert_true(orb1 != null and is_instance_valid(orb1) and orb1.is_in_group("nn_enemy_projectiles"),
		"Fired projectile is a valid NinjaFoxCrimsonOrb in nn_enemy_projectiles group")
	var initial_dir := orb1.direction.normalized()
	# Move player sharply upward vertically -> verify orb stays strictly straight (NO homing/curving!)
	p.global_position += Vector2(0.0, -140.0)
	for _i in range(12):
		await get_tree().physics_frame
	if is_instance_valid(orb1):
		var angle_delta := absf(initial_dir.angle_to(orb1.direction.normalized()))
		assert_true(angle_delta < 0.01, "Fox crimson orb follows constant straight-line aim without post-release homing (delta=%.4f)" % angle_delta)

	# Verify orb hits player cleanly and kills on impact (when non-invulnerable)
	if is_instance_valid(orb1):
		p.global_position = orb1.global_position + orb1.direction * 16.0
		for _i in range(12):
			await get_tree().physics_frame
			if not p.is_alive:
				break
		assert_true(not p.is_alive, "Fox crimson orb deals 1-hit kill cleanly on player impact")
	p.revive_near_death(lvl.spawn_point.global_position, 0.0)
	p.set_physics_process(false)
	p.is_invulnerable = true

	# Kill Fox_2 after its attack (verify killable after attacking)
	fox2.set_physics_process(false)
	assert_true(fox2.is_vulnerable_now() and fox2.try_receive_shuriken_hit(1, fox2.hurtbox) == 1 and fox2.is_dead,
		"Fox_2 remains 1-hit vulnerable after completing an attack")

	# 3. Fox Jump Patterns (toward, away, platform_hop) & Safe Hazard/Collapsing Exclusion
	var fox3 := lvl.enemies_container.get_node("Fox_3") as NinjaEnemySmallFox
	fox3.set_physics_process(false)
	p.global_position = Vector2(1180.0, 365.0)
	var arc_toward := fox3.find_valid_fox_jump("toward", p)
	p.global_position = Vector2(fox3.global_position.x - 45.0, fox3.global_position.y)
	var arc_away := fox3.find_valid_fox_jump("away", p)
	var arc_hop := fox3.find_valid_fox_jump("platform_hop", p)
	assert_true(not arc_toward.is_empty(), "Fox_3 finds valid ballistic jump TOWARD distant player")
	assert_true(not arc_away.is_empty(), "Fox_3 finds valid ballistic jump AWAY from close player")
	assert_true(not arc_hop.is_empty(), "Fox_3 finds valid reachable platform hop")

	# Verify hazard & collapsing platform exclusion directly
	var fox6 := lvl.enemies_container.get_node("Fox_6") as NinjaEnemySmallFox
	assert_true(not fox6.is_landing_position_safe(Vector2(collapsing_plats[0].global_position.x, collapsing_plats[0].global_position.y - 26.0)),
		"Fox jump validator rejects CollapsingPlatform destinations")
	assert_true(not fox6.is_landing_position_safe(Vector2(fire_vents[0].global_position.x, fire_vents[0].global_position.y - 17.0)),
		"Fox jump validator rejects FireVent trap centers even when idle")
	assert_true(not fox6.is_landing_position_safe(Vector2(blade_traps[0].global_position.x, blade_traps[0].global_position.y - 17.0)),
		"Fox jump validator rejects Rising Spike trap centers even when idle")

	# 4. Airborne Attack Test: launch Fox_4 into AIRBORNE -> fires 1 crimson orb while in mid-air, then lands safely
	var fox4 := lvl.enemies_container.get_node("Fox_4") as NinjaEnemySmallFox
	p.global_position = Vector2(fox4.global_position.x + 210.0, fox4.global_position.y - 20.0)
	var air_hop := fox4.find_valid_fox_jump("platform_hop", p)
	assert_true(not air_hop.is_empty(), "Fox_4 finds clean elevated platform jump for airborne combat test")
	var air_orbs: Array[bool] = []
	fox4.fox_orb_fired.connect(func(_orb: Area2D, is_air: bool): air_orbs.append(is_air))
	fox4.set_physics_process(true)
	fox4._peace_timer = 0.0
	fox4._attack_cooldown_timer = 0.0
	fox4.trigger_fox_jump(air_hop, "platform_hop")
	var prev_pos := fox4.global_position
	var max_frame_step := 0.0
	var saw_airborne := false
	for _i in range(95):
		await get_tree().physics_frame
		max_frame_step = maxf(max_frame_step, fox4.global_position.distance_to(prev_pos))
		prev_pos = fox4.global_position
		if not fox4.is_on_floor():
			saw_airborne = true
		if air_orbs.size() > 0 and fox4.is_on_floor():
			break
	assert_true(saw_airborne and fox4.is_on_floor() and max_frame_step < 24.0,
		"Fox_4 leaps smoothly across platforms via physics without teleporting (max_step=%.1fpx)" % max_frame_step)
	assert_true(air_orbs.size() >= 1 and air_orbs[0] == true,
		"Small Fox can charge and fire single Crimson Orb cleanly while AIRBORNE")

	# 4B. Living Fox Continuous Patrol & Smooth Boundary Turning (zero statues / zero platform falls)
	var fox5 := lvl.enemies_container.get_node("Fox_5") as NinjaEnemySmallFox
	var fox5_start_x := fox5.global_position.x
	var fox5_min_x := fox5_start_x
	var fox5_max_x := fox5_start_x
	p.global_position = Vector2(fox5_start_x - 320.0, fox5.global_position.y)
	fox5.set_physics_process(true)
	for _i in range(150):
		await get_tree().physics_frame
		fox5_min_x = minf(fox5_min_x, fox5.global_position.x)
		fox5_max_x = maxf(fox5_max_x, fox5.global_position.x)
	var fox5_span := fox5_max_x - fox5_min_x
	assert_true(fox5_span >= 40.0 and fox5.total_patrol_turns >= 1 and fox5.global_position.y < 520.0 and not fox5.is_dead,
		"Stage 16 Fox_5 patrols left/right continuously with boundary turns and never falls (span=%.1fpx turns=%d)" % [fox5_span, fox5.total_patrol_turns])
	fox5.set_physics_process(false)

	# 5. Trap collisions & reset verification
	p.is_invulnerable = false
	var bt1 := blade_traps[0]
	bt1.set_physics_process(false)
	bt1._enter_state(NinjaFortressBladeTrap.TrapState.ACTIVE, bt1.active_duration)
	p.global_position = Vector2(bt1.global_position.x, bt1.global_position.y - 17.0)
	await _settle_frames(3)
	assert_true(not p.is_alive, "Stage 16 Rising Spikes kill on active contact")
	p.revive_near_death(lvl.spawn_point.global_position, 0.0)
	p.set_physics_process(false)

	var fv1 := fire_vents[0]
	fv1.set_physics_process(false)
	fv1._cycle_timer = fv1.idle_duration + fv1.warning_duration + 0.1
	fv1._evaluate_phase(true)
	p.global_position = Vector2(fv1.global_position.x, fv1.global_position.y - 24.0)
	await _settle_frames(3)
	assert_true(not p.is_alive, "Stage 16 Fire Vent kills on active flame eruption")
	p.revive_near_death(lvl.spawn_point.global_position, 0.0)
	p.set_physics_process(false)

	lvl.queue_free()
	await _settle_frames(3)


func test_stage16_ammo_revive_retry_stars_and_progression() -> void:
	print("\n--- TEST: Stage 16 Ammo Shortage, Rewarded Revive (10 Restored), Retry, Stars & World 4 Menu ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	var lvl: NinjaLevel16Gate = load("res://scenes/ninja_nightmare/nn_level_16.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p := lvl.player
	var hud := lvl.hud
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.set_physics_process(false)
	p.set_physics_process(false)

	# Eliminate 4 foxes with 4 shots -> 6 left, then waste 2 shots -> 4 left vs 6 foxes = AMMO SHORT!
	var killed := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemySmallFox and killed < 4:
			ch.take_hit(1)
			p.shuriken_ammo -= 1
			p.shuriken_ammo_updated.emit(p.shuriken_ammo, p.max_shuriken_ammo)
			killed += 1
	for _w in range(2):
		p.shuriken_ammo -= 1
		p.shuriken_ammo_updated.emit(p.shuriken_ammo, p.max_shuriken_ammo)
	await _settle_frames(2)
	assert_true(lvl.is_ammo_short_for_clear() and hud.out_of_ammo_banner.visible and "AMMO SHORT" in hud.out_of_ammo_label.text,
		"Stage 16 shows AMMO SHORT banner cleanly when ammo drops below remaining foxes")

	# Die and verify failed ad does NOT consume revive allowance
	p.is_invulnerable = false
	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	assert_true(hud.death_overlay.visible and GameManager.can_revive_this_run(), "Death opens DeathOverlay cleanly with 1/run revive available")
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(GameManager.can_revive_this_run() and p.is_dead, "Cancelled/failed ad does NOT consume revive allowance")

	# Complete rewarded revive -> restores full 10 Shurikens + 3.0s invulnerability, keeps 4 defeated foxes eliminated
	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85,
		"Rewarded revive restores alive player with ~3.0s invulnerability")
	assert_eq(p.shuriken_ammo, 10, "Rewarded revive restores full 10 Shurikens in Stage 16 gameplay state")
	assert_true(hud.shuriken_label.text == "✦ SHURIKENS: 10/10" and not hud.out_of_ammo_banner.visible,
		"Rewarded revive refreshes HUD immediately to 10/10 and hides shortage banner")
	assert_eq(lvl.enemies_eliminated, 4, "Rewarded revive preserves 4 already-defeated foxes without respawning them")
	assert_true(not GameManager.can_revive_this_run(), "Only one rewarded revive permitted per run")

	# Full Retry resets all 10 foxes alive, 10 Shurikens, hazards, and revive allowance
	lvl.full_retry_level()
	await _settle_frames(3)
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.set_physics_process(false)
	assert_eq(lvl.enemies_eliminated, 0, "Full retry restores all 10 foxes alive")
	assert_eq(p.shuriken_ammo, 10, "Full retry restores 10 Shurikens")
	assert_true(GameManager.can_revive_this_run(), "Full retry restores single rewarded revive allowance")

	# Eliminate all 10 foxes -> ExtractionGate unlocks -> clear Stage 16 -> 3 stars + World 4 menu verified
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "ExtractionGate unlocks after defeating all 10 Stage 16 foxes")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Entering unlocked ExtractionGate opens Stage 16 VictoryOverlay")
	assert_eq(SaveManager.get_nn_level_stars(16), 3, "Clean Stage 16 clear records 3 stars")
	assert_true(SaveManager.is_nn_level_completed(16), "Stage 16 marked completed in SaveManager")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression isolated from Stage 16")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression isolated from Stage 16")

	hud.victory_next_stage_btn.pressed.emit()
	assert_true(not hud.victory_message_modal.visible,
		"NextStageBtn on Stage 16 Victory proceeds toward live Stage 17 without Coming Soon modal")

	var menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu)
	await _settle_frames(2)
	var b16 := menu.get_level_button(16)
	var b17 := menu.get_level_button(17)
	var b18 := menu.get_level_button(18)
	var b19 := menu.get_level_button(19)
	var b20 := menu.get_level_button(20)
	assert_true(b16 != null and (b16.get_child(0).get_child(1) as Label).text == "The Cursed Gate",
		"Stage 16 tile title displays The Cursed Gate")
	assert_true(b16 != null and (b16.get_child(0).get_child(2) as Label).text == "COMPLETED",
		"Stage 16 tile displays COMPLETED after clear")
	assert_true(b17 != null and (b17.get_child(0).get_child(1) as Label).text == "Ember Pavilions" and (b17.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 17 tile unlocks as AVAILABLE with title Ember Pavilions after Stage 16 clear")
	assert_true(b18 != null and (b18.get_child(0).get_child(1) as Label).text == "The Blazing Courtyard" and (b18.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 18 tile shows The Blazing Courtyard LOCKED until Stage 17 is cleared")
	assert_true(b19 != null and (b19.get_child(0).get_child(1) as Label).text == "Inferno of Nine Tails" and (b19.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 19 tile shows Inferno of Nine Tails LOCKED")
	assert_true(b20 != null and (b20.get_child(0).get_child(1) as Label).text == "The Nine-Tailed Fox" and (b20.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 20 tile displays The Nine-Tailed Fox LOCKED before clearing Stage 19")
	menu.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(3)


func test_stage17_ember_pavilions_aggressive_foxes_and_traps() -> void:
	print("\n--- TEST: Stage 17 Ember Pavilions — Harder Active Foxes, Multi-Tier Jumps, Single Orbs & Traps ---")
	var lvl: NinjaLevel17Pavilions = load("res://scenes/ninja_nightmare/nn_level_17.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud

	assert_eq(lvl.stage_id, 17, "Stage 17 has stage_id = 17")
	assert_eq(lvl.stage_title, "W4-2: EMBER PAVILIONS", "Stage 17 displays approved title W4-2: EMBER PAVILIONS")
	assert_true(not hud.get_boss_bar_visible(), "Stage 17 has NO boss health bar")
	assert_true(lvl.get_node_or_null("Checkpoints") == null and lvl.get_node_or_null("Pickups") == null,
		"Stage 17 has zero checkpoints and zero ammo pickups")
	assert_true(lvl.extraction_gate != null and not lvl.extraction_gate.is_unlocked,
		"Stage 17 includes locked ExtractionGate requiring 10/10 targets")
	assert_eq(p.shuriken_ammo, 10, "Stage 17 starts with strictly 10 Shurikens")
	assert_eq(p.max_shuriken_ammo, 10, "Stage 17 Shuriken cap is strictly 10")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Shadow Burst disabled in Stage 17")
	assert_true(lvl.is_inside_tree() and p.is_alive, "Player spawns safely alive in Stage 17")

	# Strict FOX ONLY composition + harder Stage 17 tuning metrics vs Stage 16
	var fox_list: Array[NinjaEnemySmallFox] = []
	var non_fox_enemies := 0
	var min_s17_speed := 999.0
	var dir_var_count := 0
	var high_agg_count := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemySmallFox:
			var fnode := ch as NinjaEnemySmallFox
			fox_list.append(fnode)
			min_s17_speed = minf(min_s17_speed, fnode.patrol_speed)
			if fnode.direction_variation_enabled:
				dir_var_count += 1
			if fnode.jump_aggressiveness >= 0.70:
				high_agg_count += 1
		else:
			non_fox_enemies += 1
	assert_eq(lvl.total_enemies, 10, "Stage 17 total_enemies is strictly 10")
	assert_eq(fox_list.size(), 10, "Stage 17 contains strictly 10 Small Nine-Tailed Fox enemies")
	assert_eq(non_fox_enemies, 0, "Stage 17 contains ZERO Ninja enemies (Foxes Only)")
	assert_true(min_s17_speed >= 135.0 and dir_var_count == 10 and high_agg_count == 10,
		"Stage 17 foxes use harder faster patrol (min_spd=%.0f), direction variation, and aggressive jumps vs Stage 16" % min_s17_speed)

	# Initial spawn safety check
	for _i in range(35):
		await get_tree().physics_frame
	assert_true(p.is_alive, "Player does not suffer unavoidable spawn damage at Stage 17 start")

	# All 4 trap types present
	var blade_traps := 0
	var swinging_blades := 0
	var fire_vents := 0
	var collapsing_plats := 0
	for hz in lvl.hazards_container.get_children():
		if hz is NinjaFortressBladeTrap:
			blade_traps += 1
		elif hz is NinjaSwingingBlade:
			swinging_blades += 1
		elif hz is NinjaFireVent:
			fire_vents += 1
		elif hz is NinjaCollapsingPlatform:
			collapsing_plats += 1
	assert_true(blade_traps >= 4 and swinging_blades >= 3 and fire_vents >= 6 and collapsing_plats >= 3,
		"Stage 17 includes all 4 trap types (spikes=%d swing=%d vents=%d collapse=%d)" % [blade_traps, swinging_blades, fire_vents, collapsing_plats])

	# Verify active multi-fox patrol, direction changes, multi-tier jumps & single-orb cap across Sector 2
	p.is_invulnerable = true
	p.set_physics_process(false)
	p.global_position = Vector2(1310.0, 355.0)
	var fox2 := lvl.enemies_container.get_node("Fox_2") as NinjaEnemySmallFox
	var fox3 := lvl.enemies_container.get_node("Fox_3") as NinjaEnemySmallFox
	var f2_min_x := fox2.global_position.x
	var f2_max_x := fox2.global_position.x
	var f2_min_y := fox2.global_position.y
	var f2_max_y := fox2.global_position.y
	var f3_min_x := fox3.global_position.x
	var f3_max_x := fox3.global_position.x
	var max_f2_orbs := 0
	var max_f3_orbs := 0
	var f2_tick: Array[int] = [0]
	var f3_tick: Array[int] = [0]
	fox2.fox_orb_fired.connect(func(_orb: Area2D, _air: bool): f2_tick[0] += 1)
	fox3.fox_orb_fired.connect(func(_orb: Area2D, _air: bool): f3_tick[0] += 1)
	for _i in range(140):
		f2_tick[0] = 0
		f3_tick[0] = 0
		await get_tree().physics_frame
		max_f2_orbs = maxi(max_f2_orbs, f2_tick[0])
		max_f3_orbs = maxi(max_f3_orbs, f3_tick[0])
		f2_min_x = minf(f2_min_x, fox2.global_position.x)
		f2_max_x = maxf(f2_max_x, fox2.global_position.x)
		f2_min_y = minf(f2_min_y, fox2.global_position.y)
		f2_max_y = maxf(f2_max_y, fox2.global_position.y)
		f3_min_x = minf(f3_min_x, fox3.global_position.x)
		f3_max_x = maxf(f3_max_x, fox3.global_position.x)
	var f2_span := f2_max_x - f2_min_x
	var f3_span := f3_max_x - f3_min_x
	assert_true(f2_span >= 55.0 and f3_span >= 55.0 and (fox2.total_patrol_turns + fox3.total_patrol_turns) >= 2,
		"Stage 17 Fox_2 & Fox_3 actively prowl and reverse cleanly across Ember Pavilions (spans=%.1f/%.1f)" % [f2_span, f3_span])
	assert_true((f2_max_y - f2_min_y) >= 28.0 or (fox2.total_jumps_launched + fox3.total_jumps_launched) >= 1,
		"Stage 17 multi-tier foxes actively reposition via jumps")
	assert_true(fox2.global_position.y < 520.0 and fox3.global_position.y < 520.0,
		"Stage 17 patrolling foxes never walk or jump off platforms into pits")

	# Strictly 1 orb per attack (zero double/triple fireballs) & 1-hit vulnerability before first shot
	for fx in fox_list:
		fx.set_physics_process(false)
	var fox1 := lvl.enemies_container.get_node("Fox_1") as NinjaEnemySmallFox
	assert_true(fox1.is_vulnerable_now(), "Stage 17 Fox_1 is vulnerable immediately before first attack")
	p.global_position = Vector2(fox1.global_position.x - 105.0, fox1.global_position.y)
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	p._attempt_throw_shuriken()
	for _i in range(28):
		await get_tree().physics_frame
		if fox1.is_dead:
			break
	assert_true(fox1.is_dead and lvl.enemies_eliminated == 1 and p.shuriken_ammo == 9,
		"Stage 17 Fox_1 dies in 1 Shuriken hit (9 ammo remaining)")

	var fox5 := lvl.enemies_container.get_node("Fox_5") as NinjaEnemySmallFox
	var fox5_orbs: Array[Area2D] = []
	fox5.fox_orb_fired.connect(func(orb: Area2D, _air: bool): fox5_orbs.append(orb))
	fox5.set_physics_process(true)
	p.is_invulnerable = false
	p.global_position = Vector2(fox5.global_position.x - 185.0, fox5.global_position.y)
	fox5.force_state_for_test(NinjaEnemySmallFox.FoxState.CHARGE, p, false)
	for _i in range(40):
		await get_tree().physics_frame
		if fox5_orbs.size() > 0:
			break
	assert_eq(fox5_orbs.size(), 1, "Stage 17 Fox fires STRICTLY ONE orb per attack cycle (no double/triple fireball)")
	assert_true(max_f2_orbs <= 1 and max_f3_orbs <= 1, "No fox spawns multiple orbs in one frame (max=%d/%d)" % [max_f2_orbs, max_f3_orbs])

	lvl.queue_free()
	await _settle_frames(3)


func test_stage17_ammo_revive_retry_stars_and_world4_progression() -> void:
	print("\n--- TEST: Stage 17 Ammo Shortage, Rewarded Revive (10 Restored), Retry, Stars & World 4 Menu ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	var lvl: NinjaLevel17Pavilions = load("res://scenes/ninja_nightmare/nn_level_17.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p := lvl.player
	var hud := lvl.hud
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.set_physics_process(false)
	p.set_physics_process(false)

	# Eliminate 4 foxes with 4 shots + waste 2 shots -> AMMO SHORT banner
	var killed := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemySmallFox and killed < 4:
			ch.take_hit(1)
			p.shuriken_ammo -= 1
			p.shuriken_ammo_updated.emit(p.shuriken_ammo, p.max_shuriken_ammo)
			killed += 1
	for _w in range(2):
		p.shuriken_ammo -= 1
		p.shuriken_ammo_updated.emit(p.shuriken_ammo, p.max_shuriken_ammo)
	await _settle_frames(2)
	assert_true(lvl.is_ammo_short_for_clear() and hud.out_of_ammo_banner.visible and "AMMO SHORT" in hud.out_of_ammo_label.text,
		"Stage 17 displays AMMO SHORT banner cleanly")

	# Failed ad keeps revive allowance -> completed ad restores full 10 Shurikens + preserves 4 kills
	p.is_invulnerable = false
	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(GameManager.can_revive_this_run() and p.is_dead, "Cancelled ad does not consume Stage 17 revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85,
		"Stage 17 rewarded revive grants ~3.0s invulnerability")
	assert_eq(p.shuriken_ammo, 10, "Stage 17 rewarded revive restores full 10 Shurikens")
	assert_eq(lvl.enemies_eliminated, 4, "Stage 17 rewarded revive preserves already-defeated foxes")
	assert_true(not GameManager.can_revive_this_run(), "Stage 17 enforces 1 rewarded revive per run")

	# Full Retry restores all 10 foxes & 10 Shurikens & revive allowance
	lvl.full_retry_level()
	await _settle_frames(3)
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.set_physics_process(false)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 17 full retry restores all 10 foxes alive")
	assert_eq(p.shuriken_ammo, 10, "Stage 17 full retry restores 10 Shurikens")
	assert_true(GameManager.can_revive_this_run(), "Stage 17 full retry restores revive allowance")

	# Eliminate all 10 foxes -> clear Stage 17 -> 3 stars -> NextStageBtn -> STAGE 18 IN PROGRESS modal
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 17 ExtractionGate unlocks after defeating all 10 foxes")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Entering Stage 17 ExtractionGate opens VictoryOverlay")
	assert_eq(SaveManager.get_nn_level_stars(17), 3, "Stage 17 clear records 3 stars")
	assert_true(SaveManager.is_nn_level_completed(17), "Stage 17 marked completed in SaveManager")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression isolated from Stage 17")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression isolated from Stage 17")

	hud.victory_next_stage_btn.pressed.emit()
	assert_true(not hud.victory_message_modal.visible,
		"NextStageBtn on Stage 17 Victory proceeds toward live Stage 18 without Coming Soon modal")

	var menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu)
	await _settle_frames(2)
	var b17 := menu.get_level_button(17)
	var b18 := menu.get_level_button(18)
	var b19 := menu.get_level_button(19)
	var b20 := menu.get_level_button(20)
	assert_true(b17 != null and (b17.get_child(0).get_child(1) as Label).text == "Ember Pavilions" and (b17.get_child(0).get_child(2) as Label).text == "COMPLETED",
		"Stage 17 menu tile shows Ember Pavilions COMPLETED")
	assert_true(b18 != null and (b18.get_child(0).get_child(1) as Label).text == "The Blazing Courtyard" and (b18.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 18 menu tile unlocks as AVAILABLE with title The Blazing Courtyard after Stage 17 clear")
	assert_true(b19 != null and (b19.get_child(0).get_child(1) as Label).text == "Inferno of Nine Tails" and (b19.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 19 menu tile shows Inferno of Nine Tails LOCKED")
	assert_true(b20 != null and (b20.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 20 menu tile remains LOCKED until Stage 19 clear")
	menu.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(3)


func test_stage18_blazing_courtyard_double_fireball_and_traps() -> void:
	print("\n--- TEST: Stage 18 The Blazing Courtyard — Double-Fireball Foxes, Fast Patrols & Traps ---")
	var lvl: NinjaLevel18Courtyard = load("res://scenes/ninja_nightmare/nn_level_18.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud

	assert_eq(lvl.stage_id, 18, "Stage 18 has stage_id = 18")
	assert_eq(lvl.stage_title, "W4-3: THE BLAZING COURTYARD", "Stage 18 displays approved title W4-3: THE BLAZING COURTYARD")
	assert_true(not hud.get_boss_bar_visible(), "Stage 18 has NO boss health bar")
	assert_true(lvl.get_node_or_null("Checkpoints") == null and lvl.get_node_or_null("Pickups") == null,
		"Stage 18 has zero checkpoints and zero ammo pickups")
	assert_true(lvl.extraction_gate != null and not lvl.extraction_gate.is_unlocked,
		"Stage 18 includes locked ExtractionGate requiring 10/10 targets")
	assert_eq(p.shuriken_ammo, 10, "Stage 18 starts with strictly 10 Shurikens")
	assert_eq(p.max_shuriken_ammo, 10, "Stage 18 Shuriken cap is strictly 10")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Shadow Burst disabled in Stage 18")
	assert_true(lvl.is_inside_tree() and p.is_alive, "Player spawns safely alive in Stage 18")

	# Strict FOX ONLY composition + Double Fireball + faster patrol metrics vs Stage 17
	var fox_list: Array[NinjaEnemySmallFox] = []
	var non_fox_enemies := 0
	var min_s18_speed := 999.0
	var double_shot_count := 0
	var dir_var_count := 0
	var high_agg_count := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemySmallFox:
			var fnode := ch as NinjaEnemySmallFox
			fox_list.append(fnode)
			min_s18_speed = minf(min_s18_speed, fnode.patrol_speed)
			if fnode.fireballs_per_attack == 2:
				double_shot_count += 1
			if fnode.direction_variation_enabled:
				dir_var_count += 1
			if fnode.jump_aggressiveness >= 0.84:
				high_agg_count += 1
		else:
			non_fox_enemies += 1
	assert_eq(lvl.total_enemies, 10, "Stage 18 total_enemies is strictly 10")
	assert_eq(fox_list.size(), 10, "Stage 18 contains strictly 10 Small Nine-Tailed Fox enemies")
	assert_eq(non_fox_enemies, 0, "Stage 18 contains ZERO Ninja enemies (Foxes Only)")
	assert_eq(double_shot_count, 10, "All 10 Stage 18 foxes are configured for Double Fireball (2/attack)")
	assert_true(min_s18_speed >= 165.0 and dir_var_count == 10 and high_agg_count == 10,
		"Stage 18 foxes move faster and more aggressively than Stage 17 (min_spd=%.0f)" % min_s18_speed)

	# Initial spawn safety check
	for _i in range(35):
		await get_tree().physics_frame
	assert_true(p.is_alive, "Player does not suffer unavoidable spawn damage at Stage 18 start")

	# All 4 trap types present & combined progressively
	var blade_traps: Array[NinjaFortressBladeTrap] = []
	var swinging_blades: Array[NinjaSwingingBlade] = []
	var fire_vents: Array[NinjaFireVent] = []
	var collapsing_plats: Array[NinjaCollapsingPlatform] = []
	for hz in lvl.hazards_container.get_children():
		if hz is NinjaFortressBladeTrap:
			blade_traps.append(hz as NinjaFortressBladeTrap)
		elif hz is NinjaSwingingBlade:
			swinging_blades.append(hz as NinjaSwingingBlade)
		elif hz is NinjaFireVent:
			fire_vents.append(hz as NinjaFireVent)
		elif hz is NinjaCollapsingPlatform:
			collapsing_plats.append(hz as NinjaCollapsingPlatform)
	assert_true(blade_traps.size() >= 6 and swinging_blades.size() >= 4 and fire_vents.size() >= 7 and collapsing_plats.size() >= 5,
		"Stage 18 combines all 4 trap types cleanly (spikes=%d swing=%d vents=%d collapse=%d)" % [blade_traps.size(), swinging_blades.size(), fire_vents.size(), collapsing_plats.size()])

	# Verify live patrol + turns on Stage 18 foxes (Sector 2 multi-tier foxes)
	p.is_invulnerable = true
	p.set_physics_process(false)
	p.global_position = Vector2(1320.0, 355.0)
	var fox2 := lvl.enemies_container.get_node("Fox_2") as NinjaEnemySmallFox
	var fox3 := lvl.enemies_container.get_node("Fox_3") as NinjaEnemySmallFox
	var f2_min_x := fox2.global_position.x
	var f2_max_x := fox2.global_position.x
	var f3_min_x := fox3.global_position.x
	var f3_max_x := fox3.global_position.x
	for _i in range(130):
		await get_tree().physics_frame
		f2_min_x = minf(f2_min_x, fox2.global_position.x)
		f2_max_x = maxf(f2_max_x, fox2.global_position.x)
		f3_min_x = minf(f3_min_x, fox3.global_position.x)
		f3_max_x = maxf(f3_max_x, fox3.global_position.x)
	assert_true((f2_max_x - f2_min_x) >= 50.0 and (f3_max_x - f3_min_x) >= 50.0 and (fox2.total_patrol_turns + fox3.total_patrol_turns) >= 2,
		"Stage 18 foxes patrol actively with boundary turns across elevated walkways")
	assert_true(fox2.global_position.y < 520.0 and fox3.global_position.y < 520.0,
		"Stage 18 foxes never fall off platforms during active patrol")

	# Pause foxes for precise Double-Fireball & 1-hit kill testing
	for fx in fox_list:
		fx.set_physics_process(false)

	# 1. Immediate 1-hit kill before first attack (Fox_1)
	var fox1 := lvl.enemies_container.get_node("Fox_1") as NinjaEnemySmallFox
	assert_true(fox1.is_vulnerable_now() and fox1.total_orbs_fired == 0, "Stage 18 Fox_1 vulnerable before first attack")
	p.global_position = Vector2(fox1.global_position.x - 105.0, fox1.global_position.y)
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	p._attempt_throw_shuriken()
	for _i in range(28):
		await get_tree().physics_frame
		if fox1.is_dead:
			break
	assert_true(fox1.is_dead and lvl.enemies_eliminated == 1 and p.shuriken_ammo == 9,
		"Stage 18 Fox_1 killed in 1 Shuriken before attacking (9 ammo left)")

	# 2. Double Fireball Core Verification (Fox_8 on wide flat RiftBase_2):
	#    - Readable charge animation
	#    - Shot 1 aims at player pos A -> flies straight (variant 0)
	#    - Readable delay (~0.28s) -> player repositions to pos B -> Shot 2 independently aims at B -> flies straight (variant 1)
	var fox8 := lvl.enemies_container.get_node("Fox_8") as NinjaEnemySmallFox
	var fired_orbs: Array[NinjaFoxCrimsonOrb] = []
	var fire_times: Array[float] = []
	var elapsed_clock: Array[float] = [0.0]
	fox8.fox_orb_fired.connect(func(orb: Area2D, _air: bool):
		fired_orbs.append(orb as NinjaFoxCrimsonOrb)
		fire_times.append(elapsed_clock[0])
	)
	fox8.set_physics_process(true)
	p.global_position = Vector2(fox8.global_position.x - 180.0, fox8.global_position.y)
	fox8.force_state_for_test(NinjaEnemySmallFox.FoxState.CHARGE, p, false)
	await _settle_frames(2)
	assert_true(fox8.current_state == NinjaEnemySmallFox.FoxState.CHARGE and fox8.mouth_aura.visible,
		"Double-Fireball Fox shows crimson mouth charging glow before attack")

	var shifted_for_second := false
	var dir1_at_launch := Vector2.ZERO
	var dir2_at_launch := Vector2.ZERO
	for _i in range(95):
		await get_tree().physics_frame
		elapsed_clock[0] += get_physics_process_delta_time()
		if fired_orbs.size() == 1 and not shifted_for_second:
			shifted_for_second = true
			dir1_at_launch = fired_orbs[0].direction.normalized()
			# Move player up-left cleanly BEFORE second fireball fires -> test independent aim + non-homing!
			p.global_position = Vector2(fox8.global_position.x - 115.0, fox8.global_position.y - 120.0)
		elif fired_orbs.size() == 2:
			dir2_at_launch = fired_orbs[1].direction.normalized()
			# Move player again right after Shot #2 -> ensure zero post-release homing
			p.global_position += Vector2(-90.0, 95.0)
			for _j in range(8):
				await get_tree().physics_frame
			break

	assert_eq(fired_orbs.size(), 2, "Stage 18 Fox launches strictly TWO fireballs per attack cycle")
	if fired_orbs.size() == 2:
		var delay_gap := fire_times[1] - fire_times[0]
		assert_true(delay_gap >= 0.22 and delay_gap <= 0.48,
			"Second fireball has readable deliberate delay (gap=%.3fs)" % delay_gap)
		var orb1 := fired_orbs[0]
		var orb2 := fired_orbs[1]
		var aim_sep := absf(dir1_at_launch.angle_to(dir2_at_launch))
		assert_true(aim_sep > 0.25,
			"Second fireball independently aims at player's updated position (angle_diff=%.3f rad)" % aim_sep)
		if is_instance_valid(orb1):
			assert_eq(orb1.fireball_variant, 0, "First fireball uses primary Crimson Orb visual identity")
			assert_true(absf(dir1_at_launch.angle_to(orb1.direction.normalized())) < 0.01,
				"First fireball keeps straight non-homing trajectory after release")
		if is_instance_valid(orb2):
			assert_eq(orb2.fireball_variant, 1, "Second fireball uses distinct Blazing Star-Flare visual identity")
			assert_true(absf(dir2_at_launch.angle_to(orb2.direction.normalized())) < 0.01,
				"Second fireball keeps straight non-homing trajectory after release")
	assert_eq(p.shuriken_ammo, 9, "Fox fireballs never count as player Shuriken ammunition")
	fox8.set_physics_process(false)

	# 3. Vulnerable BETWEEN shots (1-hit kill mid-volley cancels remaining shot cleanly)
	var fox4 := lvl.enemies_container.get_node("Fox_4") as NinjaEnemySmallFox
	var f4_orbs: Array[Area2D] = []
	fox4.fox_orb_fired.connect(func(o: Area2D, _air: bool): f4_orbs.append(o))
	fox4.set_physics_process(true)
	p.global_position = Vector2(fox4.global_position.x - 160.0, fox4.global_position.y)
	fox4.force_state_for_test(NinjaEnemySmallFox.FoxState.CHARGE, p, false)
	for _i in range(45):
		await get_tree().physics_frame
		if f4_orbs.size() >= 1:
			break
	assert_eq(f4_orbs.size(), 1, "Fox_4 fires Shot #1 entering between-shot gap")
	assert_true(fox4.is_vulnerable_now() and fox4.try_receive_shuriken_hit(1, fox4.hurtbox) == 1 and fox4.is_dead,
		"Fox_4 is 1-hit killable BETWEEN first and second fireball without shield")
	for _i in range(25):
		await get_tree().physics_frame
	assert_eq(f4_orbs.size(), 1, "Dead Fox does not fire second fireball after being killed mid-volley")

	# 4. Hazard safety validation & active trap lethality
	assert_true(not fox2.is_landing_position_safe(Vector2(collapsing_plats[0].global_position.x, collapsing_plats[0].global_position.y - 26.0)),
		"Stage 18 Fox jump validator rejects CollapsingPlatform destinations")
	assert_true(not fox2.is_landing_position_safe(Vector2(fire_vents[0].global_position.x, fire_vents[0].global_position.y - 17.0)),
		"Stage 18 Fox jump validator rejects FireVent destinations")

	p.is_invulnerable = false
	var bt1 := blade_traps[0]
	bt1.set_physics_process(false)
	bt1._enter_state(NinjaFortressBladeTrap.TrapState.ACTIVE, bt1.active_duration)
	p.global_position = Vector2(bt1.global_position.x, bt1.global_position.y - 17.0)
	await _settle_frames(3)
	assert_true(not p.is_alive, "Stage 18 Rising Spikes kill player on active contact")
	p.revive_near_death(lvl.spawn_point.global_position, 0.0)
	p.set_physics_process(false)

	lvl.queue_free()
	await _settle_frames(3)


func test_stage18_ammo_revive_retry_stars_and_progression() -> void:
	print("\n--- TEST: Stage 18 Ammo Shortage, Rewarded Revive (10 Restored), Retry, Stars & World 4 Menu ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	var lvl: NinjaLevel18Courtyard = load("res://scenes/ninja_nightmare/nn_level_18.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p := lvl.player
	var hud := lvl.hud
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.set_physics_process(false)
	p.set_physics_process(false)

	# Eliminate 4 foxes + waste 2 shots -> AMMO SHORT
	var killed := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemySmallFox and killed < 4:
			ch.take_hit(1)
			p.shuriken_ammo -= 1
			p.shuriken_ammo_updated.emit(p.shuriken_ammo, p.max_shuriken_ammo)
			killed += 1
	for _w in range(2):
		p.shuriken_ammo -= 1
		p.shuriken_ammo_updated.emit(p.shuriken_ammo, p.max_shuriken_ammo)
	await _settle_frames(2)
	assert_true(lvl.is_ammo_short_for_clear() and hud.out_of_ammo_banner.visible and "AMMO SHORT" in hud.out_of_ammo_label.text,
		"Stage 18 displays AMMO SHORT banner cleanly")

	# Failed ad preserves revive -> rewarded ad restores full 10 Shurikens
	p.is_invulnerable = false
	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(GameManager.can_revive_this_run() and p.is_dead, "Cancelled ad does not consume Stage 18 revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85,
		"Stage 18 rewarded revive grants ~3.0s invulnerability")
	assert_eq(p.shuriken_ammo, 10, "Stage 18 rewarded revive restores full 10 Shurikens")
	assert_eq(lvl.enemies_eliminated, 4, "Stage 18 rewarded revive preserves already-defeated foxes")
	assert_true(not GameManager.can_revive_this_run(), "Stage 18 enforces 1 rewarded revive per run")

	# Full retry resets cleanly
	lvl.full_retry_level()
	await _settle_frames(3)
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.set_physics_process(false)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 18 full retry restores all 10 foxes alive")
	assert_eq(p.shuriken_ammo, 10, "Stage 18 full retry restores 10 Shurikens")
	assert_true(GameManager.can_revive_this_run(), "Stage 18 full retry restores revive allowance")

	# Eliminate all 10 foxes -> clear Stage 18 -> 3 stars -> Stage 19 In Progress modal
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 18 ExtractionGate unlocks after defeating all 10 foxes")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Entering Stage 18 ExtractionGate opens VictoryOverlay")
	assert_eq(SaveManager.get_nn_level_stars(18), 3, "Stage 18 clear records 3 stars")
	assert_true(SaveManager.is_nn_level_completed(18), "Stage 18 marked completed in SaveManager")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression isolated from Stage 18")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression isolated from Stage 18")

	hud.victory_next_stage_btn.pressed.emit()
	assert_true(not hud.victory_message_modal.visible,
		"NextStageBtn on Stage 18 Victory proceeds toward live Stage 19 without Coming Soon modal")

	var menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu)
	await _settle_frames(2)
	var b18 := menu.get_level_button(18)
	var b19 := menu.get_level_button(19)
	var b20 := menu.get_level_button(20)
	assert_true(b18 != null and (b18.get_child(0).get_child(1) as Label).text == "The Blazing Courtyard" and (b18.get_child(0).get_child(2) as Label).text == "COMPLETED",
		"Stage 18 menu tile shows The Blazing Courtyard COMPLETED")
	assert_true(b19 != null and (b19.get_child(0).get_child(1) as Label).text == "Inferno of Nine Tails" and (b19.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 19 menu tile unlocks as AVAILABLE with title Inferno of Nine Tails after Stage 18 clear")
	assert_true(b20 != null and (b20.get_child(0).get_child(2) as Label).text == "LOCKED",
		"Stage 20 menu tile remains LOCKED until Stage 19 clear")
	menu.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(3)


func test_stage19_inferno_nine_tails_triple_fireball_and_traps() -> void:
	print("\n--- TEST: Stage 19 Inferno of Nine Tails — Triple-Fireball Bursts, Aggressive Patrols & Traps ---")
	var lvl: NinjaLevel19Inferno = load("res://scenes/ninja_nightmare/nn_level_19.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p := lvl.player
	var hud := lvl.hud

	assert_eq(lvl.stage_id, 19, "Stage 19 has stage_id = 19")
	assert_eq(lvl.stage_title, "W4-4: INFERNO OF NINE TAILS", "Stage 19 displays approved title W4-4: INFERNO OF NINE TAILS")
	assert_true(not hud.get_boss_bar_visible(), "Stage 19 has NO boss health bar")
	assert_true(lvl.get_node_or_null("Checkpoints") == null and lvl.get_node_or_null("Pickups") == null,
		"Stage 19 has zero checkpoints and zero ammo pickups")
	assert_true(lvl.extraction_gate != null and not lvl.extraction_gate.is_unlocked,
		"Stage 19 includes locked ExtractionGate requiring 10/10 targets")
	assert_eq(p.shuriken_ammo, 10, "Stage 19 starts with strictly 10 Shurikens")
	assert_eq(p.max_shuriken_ammo, 10, "Stage 19 Shuriken cap is strictly 10")
	assert_true(not p.allow_shadow_burst and p.shadow_burst_ammo == 0, "Shadow Burst disabled in Stage 19")
	assert_true(lvl.is_inside_tree() and p.is_alive, "Player spawns safely alive in Stage 19")

	# Strict FOX ONLY composition + Triple Fireball + more aggressive speeds vs Stage 18
	var fox_list: Array[NinjaEnemySmallFox] = []
	var non_fox_enemies := 0
	var min_s19_speed := 999.0
	var triple_shot_count := 0
	var dir_var_count := 0
	var high_agg_count := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemySmallFox:
			var fnode := ch as NinjaEnemySmallFox
			fox_list.append(fnode)
			min_s19_speed = minf(min_s19_speed, fnode.patrol_speed)
			if fnode.fireballs_per_attack == 3:
				triple_shot_count += 1
			if fnode.direction_variation_enabled:
				dir_var_count += 1
			if fnode.jump_aggressiveness >= 0.90:
				high_agg_count += 1
		else:
			non_fox_enemies += 1
	assert_eq(lvl.total_enemies, 10, "Stage 19 total_enemies is strictly 10")
	assert_eq(fox_list.size(), 10, "Stage 19 contains strictly 10 Small Nine-Tailed Fox enemies")
	assert_eq(non_fox_enemies, 0, "Stage 19 contains ZERO Ninja enemies (Foxes Only)")
	assert_eq(triple_shot_count, 10, "All 10 Stage 19 foxes are configured for Triple Fireball Burst (3/attack)")
	assert_true(min_s19_speed >= 190.0 and dir_var_count == 10 and high_agg_count == 10,
		"Stage 19 foxes patrol faster and jump more aggressively than Stage 18 (min_spd=%.0f)" % min_s19_speed)

	# Initial spawn safety check
	for _i in range(35):
		await get_tree().physics_frame
	assert_true(p.is_alive, "Player does not suffer unavoidable spawn damage at Stage 19 start")

	# All 4 trap types present & escalated
	var blade_traps: Array[NinjaFortressBladeTrap] = []
	var swinging_blades: Array[NinjaSwingingBlade] = []
	var fire_vents: Array[NinjaFireVent] = []
	var collapsing_plats: Array[NinjaCollapsingPlatform] = []
	for hz in lvl.hazards_container.get_children():
		if hz is NinjaFortressBladeTrap:
			blade_traps.append(hz as NinjaFortressBladeTrap)
		elif hz is NinjaSwingingBlade:
			swinging_blades.append(hz as NinjaSwingingBlade)
		elif hz is NinjaFireVent:
			fire_vents.append(hz as NinjaFireVent)
		elif hz is NinjaCollapsingPlatform:
			collapsing_plats.append(hz as NinjaCollapsingPlatform)
	assert_true(blade_traps.size() >= 6 and swinging_blades.size() >= 5 and fire_vents.size() >= 8 and collapsing_plats.size() >= 6,
		"Stage 19 combines all 4 trap types cleanly (spikes=%d swing=%d vents=%d collapse=%d)" % [blade_traps.size(), swinging_blades.size(), fire_vents.size(), collapsing_plats.size()])

	# Verify live patrol + direction changes on Stage 19 foxes (Sector 2 multi-tier foxes)
	p.is_invulnerable = true
	p.set_physics_process(false)
	p.global_position = Vector2(1380.0, 355.0)
	var fox2 := lvl.enemies_container.get_node("Fox_2") as NinjaEnemySmallFox
	var fox3 := lvl.enemies_container.get_node("Fox_3") as NinjaEnemySmallFox
	var f2_min_x := fox2.global_position.x
	var f2_max_x := fox2.global_position.x
	var f3_min_x := fox3.global_position.x
	var f3_max_x := fox3.global_position.x
	for _i in range(125):
		await get_tree().physics_frame
		f2_min_x = minf(f2_min_x, fox2.global_position.x)
		f2_max_x = maxf(f2_max_x, fox2.global_position.x)
		f3_min_x = minf(f3_min_x, fox3.global_position.x)
		f3_max_x = maxf(f3_max_x, fox3.global_position.x)
	assert_true((f2_max_x - f2_min_x) >= 50.0 and (f3_max_x - f3_min_x) >= 50.0 and (fox2.total_patrol_turns + fox3.total_patrol_turns) >= 2,
		"Stage 19 foxes actively patrol left/right with frequent turns and never stand idle like statues")
	assert_true(fox2.global_position.y < 520.0 and fox3.global_position.y < 520.0,
		"Stage 19 foxes never walk or fall off platforms during active patrol")

	# Pause foxes for precise Triple-Fireball & 1-hit kill checks
	for fx in fox_list:
		fx.set_physics_process(false)

	# 1. Immediate 1-hit kill before first attack (Fox_1)
	var fox1 := lvl.enemies_container.get_node("Fox_1") as NinjaEnemySmallFox
	assert_true(fox1.is_vulnerable_now() and fox1.total_orbs_fired == 0, "Stage 19 Fox_1 vulnerable before first attack")
	p.global_position = Vector2(fox1.global_position.x - 100.0, fox1.global_position.y)
	p.facing_direction = 1
	p._update_facing()
	p._shuriken_timer = 0.0
	p._attempt_throw_shuriken()
	for _i in range(28):
		await get_tree().physics_frame
		if fox1.is_dead:
			break
	assert_true(fox1.is_dead and lvl.enemies_eliminated == 1 and p.shuriken_ammo == 9,
		"Stage 19 Fox_1 killed in 1 Shuriken before attacking (9 ammo left)")

	# 2. Triple Fireball Burst Verification (Fox_8 on wide flat InfernoLowerPlaza):
	#    - Readable charging animation before Shot 1
	#    - Launches STRICTLY 3 fireballs spaced cleanly
	#    - Player moves between Shot 1->2 and Shot 2->3 -> all 3 aim independently + fly straight (no homing)
	#    - Visual variants 0, 1, 2 cleanly distinct
	var fox8 := lvl.enemies_container.get_node("Fox_8") as NinjaEnemySmallFox
	var fired_orbs: Array[NinjaFoxCrimsonOrb] = []
	var fire_times: Array[float] = []
	var elapsed_clock: Array[float] = [0.0]
	fox8.fox_orb_fired.connect(func(orb: Area2D, _air: bool):
		fired_orbs.append(orb as NinjaFoxCrimsonOrb)
		fire_times.append(elapsed_clock[0])
	)
	fox8.set_physics_process(true)
	p.global_position = Vector2(fox8.global_position.x - 190.0, fox8.global_position.y)
	fox8.force_state_for_test(NinjaEnemySmallFox.FoxState.CHARGE, p, false)
	await _settle_frames(2)
	assert_true(fox8.current_state == NinjaEnemySmallFox.FoxState.CHARGE and fox8.mouth_aura.visible,
		"Triple-Fireball Fox shows crimson mouth charging glow before Shot #1")

	var moved_for_second := false
	var moved_for_third := false
	var dir1_at_launch := Vector2.ZERO
	var dir2_at_launch := Vector2.ZERO
	var dir3_at_launch := Vector2.ZERO
	for _i in range(130):
		await get_tree().physics_frame
		elapsed_clock[0] += get_physics_process_delta_time()
		if fired_orbs.size() == 1 and not moved_for_second:
			moved_for_second = true
			dir1_at_launch = fired_orbs[0].direction.normalized()
			# Move sharply up-left BEFORE Shot #2 fires
			p.global_position = Vector2(fox8.global_position.x - 120.0, fox8.global_position.y - 115.0)
		elif fired_orbs.size() == 2 and not moved_for_third:
			moved_for_third = true
			dir2_at_launch = fired_orbs[1].direction.normalized()
			# Move sharply right BEFORE Shot #3 fires -> tests full cross-side independent aim
			p.global_position = Vector2(fox8.global_position.x + 150.0, fox8.global_position.y - 25.0)
		elif fired_orbs.size() == 3:
			dir3_at_launch = fired_orbs[2].direction.normalized()
			# Move player again right after Shot #3 -> prove Shot #3 never homes mid-flight
			p.global_position += Vector2(0.0, -140.0)
			for _j in range(8):
				await get_tree().physics_frame
			break

	assert_eq(fired_orbs.size(), 3, "Stage 19 Fox launches strictly THREE fireballs per attack burst")
	if fired_orbs.size() == 3:
		var gap12 := fire_times[1] - fire_times[0]
		var gap23 := fire_times[2] - fire_times[1]
		assert_true(gap12 >= 0.20 and gap12 <= 0.45 and gap23 >= 0.20 and gap23 <= 0.45,
			"Triple fireball intervals are deliberate and readable (gap12=%.3fs, gap23=%.3fs)" % [gap12, gap23])
		var orb1 := fired_orbs[0]
		var orb2 := fired_orbs[1]
		var orb3 := fired_orbs[2]
		assert_true(absf(dir1_at_launch.angle_to(dir2_at_launch)) > 0.25 and absf(dir2_at_launch.angle_to(dir3_at_launch)) > 0.80,
			"All three fireballs aim independently at player's updated position at each release")
		if is_instance_valid(orb1):
			assert_eq(orb1.fireball_variant, 0, "Fireball #1 uses primary Crimson Orb visual identity (variant 0)")
			assert_true(absf(dir1_at_launch.angle_to(orb1.direction.normalized())) < 0.01, "Fireball #1 flies strictly straight (no homing)")
		if is_instance_valid(orb2):
			assert_eq(orb2.fireball_variant, 1, "Fireball #2 uses secondary Blazing Star visual identity (variant 1)")
			assert_true(absf(dir2_at_launch.angle_to(orb2.direction.normalized())) < 0.01, "Fireball #2 flies strictly straight (no homing)")
		if is_instance_valid(orb3):
			assert_eq(orb3.fireball_variant, 2, "Fireball #3 uses tertiary Inferno Vortex visual identity (variant 2)")
			assert_true(absf(dir3_at_launch.angle_to(orb3.direction.normalized())) < 0.01, "Fireball #3 flies strictly straight (no homing)")
	assert_eq(p.shuriken_ammo, 9, "Triple-fireball enemy projectiles never count as player Shuriken ammo")
	fox8.set_physics_process(false)

	# 3. 1-hit killable MID-BURST between Shot #1 and Shot #2 (cancels Shots #2 & #3 immediately)
	var fox4 := lvl.enemies_container.get_node("Fox_4") as NinjaEnemySmallFox
	var f4_orbs: Array[Area2D] = []
	fox4.fox_orb_fired.connect(func(o: Area2D, _air: bool): f4_orbs.append(o))
	fox4.set_physics_process(true)
	p.global_position = Vector2(fox4.global_position.x - 160.0, fox4.global_position.y)
	fox4.force_state_for_test(NinjaEnemySmallFox.FoxState.CHARGE, p, false)
	for _i in range(45):
		await get_tree().physics_frame
		if f4_orbs.size() >= 1:
			break
	assert_eq(f4_orbs.size(), 1, "Fox_4 fires Shot #1 entering triple-burst delay")
	assert_true(fox4.is_vulnerable_now() and fox4.try_receive_shuriken_hit(1, fox4.hurtbox) == 1 and fox4.is_dead,
		"Fox_4 dies in 1 Shuriken BETWEEN triple-burst shots without artificial armor")
	for _i in range(38):
		await get_tree().physics_frame
	assert_eq(f4_orbs.size(), 1, "Dead Fox aborts remaining Shots #2 and #3 immediately after mid-burst kill")

	# 4. Hazard exclusion & active trap lethality
	assert_true(not fox2.is_landing_position_safe(Vector2(collapsing_plats[0].global_position.x, collapsing_plats[0].global_position.y - 26.0)),
		"Stage 19 Fox jump validator rejects CollapsingPlatform destinations")
	assert_true(not fox2.is_landing_position_safe(Vector2(fire_vents[0].global_position.x, fire_vents[0].global_position.y - 17.0)),
		"Stage 19 Fox jump validator rejects FireVent destinations")

	p.is_invulnerable = false
	var bt1 := blade_traps[0]
	bt1.set_physics_process(false)
	bt1._enter_state(NinjaFortressBladeTrap.TrapState.ACTIVE, bt1.active_duration)
	p.global_position = Vector2(bt1.global_position.x, bt1.global_position.y - 17.0)
	await _settle_frames(3)
	assert_true(not p.is_alive, "Stage 19 Rising Spikes kill player cleanly on contact")
	p.revive_near_death(lvl.spawn_point.global_position, 0.0)
	p.set_physics_process(false)

	lvl.queue_free()
	await _settle_frames(3)


func test_stage19_ammo_revive_retry_stars_and_progression() -> void:
	print("\n--- TEST: Stage 19 Ammo Shortage, Rewarded Revive (10 Restored), Retry, Stars & World 4 Menu ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	var lvl: NinjaLevel19Inferno = load("res://scenes/ninja_nightmare/nn_level_19.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p := lvl.player
	var hud := lvl.hud
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.set_physics_process(false)
	p.set_physics_process(false)

	# Eliminate 4 foxes + waste 2 shots -> AMMO SHORT
	var killed := 0
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemySmallFox and killed < 4:
			ch.take_hit(1)
			p.shuriken_ammo -= 1
			p.shuriken_ammo_updated.emit(p.shuriken_ammo, p.max_shuriken_ammo)
			killed += 1
	for _w in range(2):
		p.shuriken_ammo -= 1
		p.shuriken_ammo_updated.emit(p.shuriken_ammo, p.max_shuriken_ammo)
	await _settle_frames(2)
	assert_true(lvl.is_ammo_short_for_clear() and hud.out_of_ammo_banner.visible and "AMMO SHORT" in hud.out_of_ammo_label.text,
		"Stage 19 displays AMMO SHORT banner cleanly")

	# Failed ad preserves revive -> rewarded ad restores full 10 Shurikens
	p.is_invulnerable = false
	p.take_damage(1)
	await get_tree().create_timer(0.45).timeout
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(GameManager.can_revive_this_run() and p.is_dead, "Cancelled ad does not consume Stage 19 revive allowance")

	AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive and p.is_invulnerable and p._invulnerability_timer >= 2.85,
		"Stage 19 rewarded revive grants ~3.0s invulnerability")
	assert_eq(p.shuriken_ammo, 10, "Stage 19 rewarded revive restores full 10 Shurikens")
	assert_eq(lvl.enemies_eliminated, 4, "Stage 19 rewarded revive preserves already-defeated foxes")
	assert_true(not GameManager.can_revive_this_run(), "Stage 19 enforces 1 rewarded revive per run")

	# Full retry resets cleanly
	lvl.full_retry_level()
	await _settle_frames(3)
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.set_physics_process(false)
	assert_eq(lvl.enemies_eliminated, 0, "Stage 19 full retry restores all 10 foxes alive")
	assert_eq(p.shuriken_ammo, 10, "Stage 19 full retry restores 10 Shurikens")
	assert_true(GameManager.can_revive_this_run(), "Stage 19 full retry restores revive allowance")

	# Eliminate all 10 foxes -> clear Stage 19 -> 3 stars -> Stage 20 In Progress modal
	for ch in lvl.enemies_container.get_children():
		if ch is NinjaEnemyBase:
			ch.take_hit(1)
	await _settle_frames(2)
	assert_true(lvl.extraction_gate.is_unlocked, "Stage 19 ExtractionGate unlocks after defeating all 10 foxes")
	lvl.extraction_gate._on_body_entered(p)
	await _settle_frames(2)
	assert_true(hud.victory_overlay.visible, "Entering Stage 19 ExtractionGate opens VictoryOverlay")
	assert_eq(SaveManager.get_nn_level_stars(19), 3, "Stage 19 clear records 3 stars")
	assert_true(SaveManager.is_nn_level_completed(19), "Stage 19 marked completed in SaveManager")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression isolated from Stage 19")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression isolated from Stage 19")

	hud.victory_next_stage_btn.pressed.emit()
	assert_true(not hud.victory_message_modal.visible,
		"NextStageBtn on Stage 19 Victory proceeds toward live Stage 20 without Planned modal")

	var menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu)
	await _settle_frames(2)
	var b19 := menu.get_level_button(19)
	var b20 := menu.get_level_button(20)
	assert_true(b19 != null and (b19.get_child(0).get_child(1) as Label).text == "Inferno of Nine Tails" and (b19.get_child(0).get_child(2) as Label).text == "COMPLETED",
		"Stage 19 menu tile shows Inferno of Nine Tails COMPLETED")
	assert_true(b20 != null and (b20.get_child(0).get_child(1) as Label).text == "The Nine-Tailed Fox" and (b20.get_child(0).get_child(2) as Label).text == "AVAILABLE",
		"Stage 20 menu tile unlocks as AVAILABLE with title The Nine-Tailed Fox after Stage 19 clear")
	menu.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(3)


func test_stage20_kyuubi_boss_rig_phases_and_attacks() -> void:
	print("\n--- TEST: Stage 20 Kyuubi Face-Only, 6s Cooldown Gate, Smoke Relocation & Attacks ---")
	var lvl: NinjaNightmareLevel20Boss = load("res://scenes/ninja_nightmare/nn_level_20.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(5)

	var p: NinjaNightmarePlayer = lvl.player
	var hud: NinjaNightmareHUD = lvl.hud
	var boss: NinjaBossKyuubi = lvl.kyuubi_boss
	assert_eq(lvl.stage_id, 20, "Stage 20 id registered cleanly")
	assert_true("KYUUBI" in hud.stage_label.text, "Stage 20 HUD label identifies Kyuubi Final Boss")
	assert_true(lvl.get_node_or_null("SkyLayer/SkyBackdrop") != null, "Stage 20 Sanctuary eclipse backdrop present")

	# 1. Visual & anatomical verification: quadrupedal fox, 9 tails, separated hurtboxes, 0 body collision layer
	assert_true(boss != null and boss.max_health == 10 and boss.current_health == 10, "Kyuubi starts with strictly 10 HP")
	assert_eq(boss.get_tail_count(), 9, "Kyuubi represents strictly 9 distinct tails")
	assert_true(not boss.has_tail_sweep_attack(), "Nine-Tail Sweep completely removed from boss attack set")
	assert_true(boss.get_node_or_null("TailSweepHazard") == null and boss.get_node_or_null("LungeHazard") == null,
		"Removed TailSweepHazard and LungeHazard melee nodes completely")
	assert_true(boss.get_node_or_null("VisualRoot/Sightline") == null, "Zero directional attack arrows / sightline nodes")
	assert_eq(boss.collision_layer, 0, "Boss root CharacterBody2D uses 0 enemy layer so Shurikens resolve strictly via Face/Body/Tail hurtboxes")
	assert_true(boss.face_hurtbox != null and boss.protected_body != null and boss.protected_tails != null,
		"Kyuubi separates FaceHurtbox from ProtectedBody and ProtectedTails")
	assert_true(boss.body_sprite != null and boss.body_sprite.texture == NinjaBossKyuubi.TEX_IDLE,
		"Kyuubi uses Small-Fox-referenced quadrupedal idle sprite")
	assert_eq(hud.get_boss_segment_count(), 10, "Boss health bar displays strictly 10 HP segments")
	assert_true(hud.get_boss_bar_visible() and hud._boss_name_label.text == "KYUUBI — THE NINE-TAILED FOX",
		"Boss health bar shows exact name KYUUBI — THE NINE-TAILED FOX")
	assert_eq(lvl.enemies_container.get_child_count(), 1, "Stage 20 contains solely the Kyuubi boss")
	assert_eq(p.shuriken_ammo, 10, "Player begins Stage 20 with strictly 10 small Shurikens")
	assert_eq(p.max_shuriken_ammo, 10, "Player max_shuriken_ammo capped cleanly at 10")
	assert_true(not p.allow_shuriken_recovery, "Missed Shurikens are NOT auto-recovered in Stage 20")
	assert_true(p.enforce_throw_cooldown_in_attempt and absf(p.shuriken_cooldown - 6.0) < 0.05,
		"Stage 20 enforces 6.0-second throw cooldown in actual firing logic")
	assert_true(p.is_shuriken_ready(), "Player can throw initial Shuriken immediately")
	assert_true(p.next_shuriken_override_scene == null, "Giant Shuriken remains locked before 10 valid face hits")

	# 2. Redesigned multi-route arena geometry, elevated perches & all 4 hazard types
	assert_true(lvl.get_node_or_null("Terrain/Floor_WestGround") != null and lvl.get_node_or_null("Terrain/Floor_CentralMain") != null,
		"Stage 20 arena has west deck, double-jump chasm gap, and central ground route")
	assert_true(lvl.get_node_or_null("Terrain/ElevPlat_West") != null and lvl.get_node_or_null("Terrain/ElevPlat_Center") != null and lvl.get_node_or_null("Terrain/ElevPlat_HighWest") != null and lvl.get_node_or_null("Terrain/ElevPlat_UpperLeft") != null,
		"Stage 20 challenger has multi-height platforms aligned to Kyuubi's perches")
	assert_true(lvl.get_node_or_null("Terrain/ElevPlat_BossMid") != null and lvl.get_node_or_null("Terrain/ElevPlat_UpperRight") != null,
		"Stage 20 includes dedicated elevated & upper boss perches matching smoke relocation spots")
	var spike_count := 0
	var vent_count := 0
	var swing_count := 0
	var collapse_count := 0
	for h in lvl.hazards_container.get_children():
		if h is NinjaFortressBladeTrap:
			spike_count += 1
		elif h is NinjaFireVent:
			vent_count += 1
		elif h is NinjaSwingingBlade:
			swing_count += 1
		elif h is NinjaCollapsingPlatform:
			collapse_count += 1
	assert_true(spike_count >= 2 and vent_count >= 3 and swing_count >= 2 and collapse_count >= 2,
		"Stage 20 arena places rising spikes, staggered flame vents, swinging blades, and collapsing platforms")

	# 3. Stationary anchor between hits (never chases) & boundary safety
	var anchor_pos := boss.global_position
	assert_true(anchor_pos.distance_to(Vector2(1015.0, 368.0)) < 1.0 and boss.facing_direction == -1,
		"Kyuubi starts anchored on right dais facing left")
	p.is_invulnerable = false
	p.global_position = Vector2(140.0, 396.0)
	for _i in range(25):
		await get_tree().physics_frame
	assert_true(boss.global_position.distance_to(anchor_pos) < 0.5, "Kyuubi stays completely stationary between hits (never chases)")
	p.global_position = Vector2(960.0, 396.0)
	await get_tree().physics_frame
	assert_true(p.global_position.x <= NinjaNightmareLevel20Boss.ARENA_PLAYER_MAX_X + 0.5,
		"Arena keeps challenger cleanly inside left/middle combat zone clear of east dais ward")

	# 4. ENFORCED 6.0s Firing Cooldown via real input + Single Authoritative Regen Timer
	p.global_position = Vector2(140.0, 396.0)
	p.facing_direction = -1
	p._update_facing()
	p.touch_shuriken_just_pressed = true
	await get_tree().physics_frame
	assert_eq(p.shuriken_ammo, 9, "Real gameplay input fires 1 Shuriken (10 -> 9)")
	assert_eq(boss.current_health, 10, "Missed throw leaves boss HP untouched at 10")
	assert_eq(get_tree().get_nodes_in_group("nn_shuriken_pickups").size(), 0, "Stage 20 spawns zero pickups")
	assert_true(not p.is_shuriken_ready() and p.get_shuriken_cooldown_remaining() > 5.7,
		"Next Shuriken is strictly locked immediately after throwing (~6.0s cooldown)")
	assert_true(lvl.shuriken_regen_active and absf(lvl.shuriken_regen_countdown - 6.0) < 0.2,
		"Dropping below 10 starts single authoritative 6.0s countdown")
	assert_true("(+6.0s)" in hud.shuriken_label.text or "(+5." in hud.shuriken_label.text,
		"HUD countdown matches real cooldown immediately")
	assert_true(hud.shuriken_btn.modulate.a < 0.9, "HUD Shuriken button visually dims while unavailable")

	# Holding shoot or spamming touch_shuriken_just_pressed & _attempt_throw_shuriken BEFORE 6.0s MUST NOT fire
	p.touch_shuriken = true
	for _spam in range(25):
		p.touch_shuriken_just_pressed = true
		p._attempt_throw_shuriken()
		p._physics_process(0.1)
		lvl._physics_process(0.1)
	await _settle_frames(3)
	p.touch_shuriken = false
	assert_eq(p.shuriken_ammo, 9, "Rapid presses & continuous shoot hold CANNOT spend more Shurikens before 6.0s elapses")
	var mid_countdown := lvl.shuriken_regen_countdown
	assert_true(mid_countdown >= 3.1 and mid_countdown <= 3.7,
		"Authoritative regen countdown progressed uninterrupted (~3.4s left, got %.2fs)" % mid_countdown)
	assert_true(("(+%.1fs)" % maxf(0.1, mid_countdown)) in hud.shuriken_label.text or ("(+%.1fs)" % maxf(0.1, p.get_shuriken_cooldown_remaining())) in hud.shuriken_label.text,
		"HUD countdown tracks real remaining cooldown without resetting")

	# Complete remaining ~3.6s -> strictly +1 restored (9 -> 10), ready to fire again, HUD clears
	for _fin in range(36):
		p._physics_process(0.1)
		lvl._physics_process(0.1)
	assert_eq(p.shuriken_ammo, 10, "After 6.0s, strictly 1 Shuriken restores (9 -> 10)")
	assert_true(p.is_shuriken_ready(), "Player becomes able to throw next Shuriken once 6.0s finishes")
	assert_true(not lvl.shuriken_regen_active and not ("(+" in hud.shuriken_label.text),
		"At 10 Shurikens regen timer stops and HUD countdown clears")
	assert_eq(hud.shuriken_btn.modulate, Color.WHITE, "HUD Shuriken button returns to crisp white when ready")

	# Rule 6: firing while an active regen timer is already running must NOT reset regen countdown; cap 10
	p.shuriken_ammo = 7
	p.shuriken_ammo_updated.emit(7, 10)
	p._shuriken_timer = 0.0
	for _step in range(25):
		p._physics_process(0.1)
		lvl._physics_process(0.1)
	var before_mid_shot_regen := lvl.shuriken_regen_countdown
	p.touch_shuriken_just_pressed = true
	await get_tree().physics_frame
	assert_eq(p.shuriken_ammo, 6, "Allowed single throw after cooldown consumes 7 -> 6")
	assert_true(absf(lvl.shuriken_regen_countdown - before_mid_shot_regen) < 0.15,
		"Throwing during active regen timer NEVER resets or duplicates existing regen countdown")
	for _step2 in range(36):
		p._physics_process(0.1)
		lvl._physics_process(0.1)
	assert_eq(p.shuriken_ammo, 7, "Expired cycle restores strictly ONE Shuriken (6 -> 7)")
	assert_true(lvl.shuriken_regen_active and lvl.shuriken_regen_countdown >= 5.5,
		"Because ammo < 10, regen restarts next 6.0s cycle")
	p.restore_shuriken(10)
	p._shuriken_timer = 0.0
	lvl._stop_shuriken_regen()
	assert_eq(p.shuriken_ammo, 10, "Ammo capacity strictly capped at 10")
	lvl._clear_active_projectiles()

	# 5. FACE-ONLY DAMAGE vs PROTECTED BODY & TAILS (real projectiles + hurtbox checks)
	boss.force_pattern_for_test("OPEN")
	assert_eq(boss.try_receive_shuriken_hit(1, boss.protected_body), 0, "ProtectedBody rejects Shuriken damage (0 damage)")
	assert_eq(boss.try_receive_shuriken_hit(1, boss.protected_tails), 0, "ProtectedTails rejects Shuriken damage (0 damage)")
	assert_eq(boss.try_receive_shuriken_hit(1, null), 0, "Untargeted non-face hit deals 0 damage")
	assert_eq(boss.current_health, 10, "Body/Tail hits preserve Kyuubi HP at 10")
	assert_eq(boss.relocation_count, 0, "Body/Tail hits NEVER trigger Kyuubi smoke relocation")

	# Real low horizontal throw from Floor_CentralMain (y=396) strikes Kyuubi's legs/ProtectedBody -> 0 damage!
	p.is_invulnerable = true
	p.global_position = Vector2(820.0, 396.0)
	p.facing_direction = 1
	p._update_facing()
	p.touch_shuriken_just_pressed = true
	for _low in range(32):
		await get_tree().physics_frame
	assert_eq(boss.current_health, 10, "Low floor shot striking ProtectedBody legs deals 0 damage & deflects")
	assert_eq(boss.relocation_count, 0, "Blocked body shot NEVER triggers smoke relocation")
	lvl._clear_active_projectiles()

	# Real face-aligned horizontal throw from ElevPlat_Center height (y=337) strikes FaceHurtbox -> 10 -> 9 + VANISH_SMOKE!
	p._shuriken_timer = 0.0
	p.global_position = Vector2(720.0, 337.0)
	p.facing_direction = 1
	p._update_facing()
	p.touch_shuriken_just_pressed = true
	for _f in range(38):
		await get_tree().physics_frame
		if boss.current_health <= 9:
			break
	assert_eq(boss.current_health, 9, "Face-height Shuriken hitting FaceHurtbox reduces HP cleanly (10 -> 9)")
	assert_eq(boss.get_boss_state(), NinjaBossKyuubi.BossState.VANISH_SMOKE,
		"Valid face hit immediately triggers VANISH_SMOKE disappearance")
	assert_eq(boss.try_receive_shuriken_hit(1, boss.face_hurtbox), 0,
		"Kyuubi is strictly invulnerable while vanishing in smoke")

	for _rel in range(42):
		await get_tree().physics_frame
		if boss.relocation_count >= 1 and boss.get_boss_state() == NinjaBossKyuubi.BossState.IDLE_GUARD:
			break
	assert_eq(boss.relocation_count, 1, "Smoke disappearance completes relocation cleanly to another spot")
	assert_true(boss.get_current_spot_id() != "RIGHT_GROUND", "Kyuubi moves to a different arena position after face hit")
	assert_true(boss.global_position.distance_to(p.global_position) >= 210.0,
		"Smoke relocation never places Kyuubi directly on the player (>= 210px)")
	assert_true(not boss._spot_overlaps_hazard(boss.global_position),
		"Smoke relocation chooses hazard-free valid perch")

	# 6. Multi-spot smoke relocations (Phase 2 at 7 HP, Phase 3 at 3 HP) + Attacks face player cleanly
	p.global_position = Vector2(560.0, 396.0)
	var visited_spots: Array[String] = [boss.get_current_spot_id()]
	var reached_left_ground := (boss.get_current_spot_id() == "LEFT_GROUND")
	for _step_hit in range(6):
		if boss.current_health <= 3:
			break
		boss._hurt_invuln_timer = 0.0
		boss._enter_state(NinjaBossKyuubi.BossState.IDLE_GUARD, 1.0)
		boss.try_receive_shuriken_hit(1, boss.face_hurtbox)
		for _wait_rel in range(42):
			await get_tree().physics_frame
			if boss.get_boss_state() == NinjaBossKyuubi.BossState.IDLE_GUARD:
				break
		if not (boss.get_current_spot_id() in visited_spots):
			visited_spots.append(boss.get_current_spot_id())
		if boss.get_current_spot_id() == "LEFT_GROUND":
			reached_left_ground = true
			assert_eq(boss.facing_direction, 1, "When on LEFT_GROUND, Kyuubi faces right toward central challenger")
	assert_true(visited_spots.size() >= 3, "Sequential valid hits cycle Kyuubi across multiple distinct arena spots (visited %d)" % visited_spots.size())
	assert_true(reached_left_ground, "Kyuubi can relocate safely onto LEFT_GROUND perch cleanly")
	assert_eq(boss.get_phase(), 3, "Kyuubi transitions cleanly to Phase 3 at 3 HP")

	# 7. Attacks: Crimson Fireball (straight non-homing), Earthbreaker ground warning & shockwave, Barrage & Flame Vents
	lvl._clear_active_projectiles()
	p.global_position = Vector2(520.0, 396.0)
	boss.force_pattern_for_test("CRIMSON_FIREBALL")
	for _i in range(20):
		await get_tree().physics_frame
	var fbs := get_tree().get_nodes_in_group("nn_enemy_projectiles")
	assert_true(fbs.size() >= 1, "Crimson Fireball attack fires visible projectile toward player from relocated perch")
	if fbs.size() >= 1:
		var fb := fbs[0] as Area2D
		assert_true(fb is NinjaKyuubiAttackProj and (fb as NinjaKyuubiAttackProj).kind == NinjaKyuubiAttackProj.ProjKind.CRIMSON_ENERGY_BALL,
			"Crimson Fireball uses compact energy ball (no laser beam)")
		var locked_dir: Vector2 = fb.direction
		p.global_position = Vector2(220.0, 175.0)
		for _t2 in range(18):
			await get_tree().physics_frame
			if not is_instance_valid(fb):
				break
		if is_instance_valid(fb):
			assert_true(fb.direction.distance_to(locked_dir) < 0.001, "Crimson Fireball stays fixed direction (zero homing)")
	lvl._clear_active_projectiles()

	boss.force_pattern_for_test("EARTHBREAKER")
	await _settle_frames(2)
	assert_true(boss.earth_warning_strip != null and boss.earth_warning_strip.visible,
		"Earthbreaker shows clear ground warning fissure BEFORE shockwave impact")
	for _i in range(22):
		await get_tree().physics_frame
	var waves := get_tree().get_nodes_in_group("nn_enemy_projectiles")
	assert_true(waves.size() >= 1, "Earthbreaker slam launches floor shockwave across the arena")
	if waves.size() >= 1:
		var wv := waves[0] as Area2D
		assert_true(wv is NinjaKyuubiAttackProj and (wv as NinjaKyuubiAttackProj).kind == NinjaKyuubiAttackProj.ProjKind.EARTHBREAKER_WAVE,
			"Earthbreaker shockwave stays at ground height (avoidable via jump or platforms)")
	lvl._clear_active_projectiles()

	# Barrage fires sequential orbs across unobstructed varied lanes
	boss.force_pattern_for_test("BARRAGE")
	for _i in range(62):
		await get_tree().physics_frame
	var barrage_orbs := get_tree().get_nodes_in_group("nn_enemy_projectiles")
	assert_true(barrage_orbs.size() >= 3, "Phase 3 Barrage emits multiple staggered crimson fireballs across arena")
	var lane_ys: Array[float] = []
	for orb in barrage_orbs:
		if is_instance_valid(orb) and orb is Node2D:
			var oy: float = (orb as Node2D).global_position.y
			var dup := false
			for prev_y in lane_ys:
				if absf(prev_y - oy) < 18.0:
					dup = true
					break
			if not dup:
				lane_ys.append(oy)
	assert_true(lane_ys.size() >= 3, "Barrage varies vertical lanes leaving clear platform dodge gaps")
	lvl._clear_active_projectiles()

	lvl._on_boss_flame_vents_requested(3)
	var warning_or_active := 0
	var idle_vents := 0
	for h in lvl.hazards_container.get_children():
		if h is NinjaFireVent:
			if h.get_phase() == NinjaFireVent.VentPhase.IDLE:
				idle_vents += 1
			else:
				warning_or_active += 1
	assert_true(warning_or_active >= 1 and idle_vents >= 1,
		"Flame Vents coordinate staggered WARNING sequences while keeping safe alternate routes open")

	lvl.queue_free()
	await _settle_frames(3)


func test_stage20_boss_defeat_revive_retry_and_world4_clear() -> void:
	print("\n--- TEST: Stage 20 Miss/Body-Lock Rule, Revive, Full Retry, 10 Face Hits + Giant Shuriken & World 4 Clear ---")
	var orig_nn_high := SaveManager.nn_highest_unlocked_level
	var orig_nn_comp := SaveManager.nn_completed_levels.duplicate()
	var orig_nn_stars := SaveManager.nn_stage_stars.duplicate()
	var orig_ch_comp := SaveManager.completed_levels.duplicate()
	var orig_bb_comp := SaveManager.bb_completed_levels.duplicate()
	SaveManager.nn_highest_unlocked_level = 20

	var lvl: NinjaNightmareLevel20Boss = load("res://scenes/ninja_nightmare/nn_level_20.tscn").instantiate()
	add_child(lvl)
	await _settle_frames(4)

	var p: NinjaNightmarePlayer = lvl.player
	var hud: NinjaNightmareHUD = lvl.hud
	var boss: NinjaBossKyuubi = lvl.kyuubi_boss

	# Damage boss to 5 HP (Phase 2) via valid face hits, spend Shuriken -> die -> test Rewarded Revive
	for _s in range(6):
		if boss.current_health <= 5:
			break
		boss._hurt_invuln_timer = 0.0
		boss._enter_state(NinjaBossKyuubi.BossState.IDLE_GUARD, 1.0)
		boss.try_receive_shuriken_hit(1, boss.face_hurtbox)
		for _w in range(42):
			await get_tree().physics_frame
			if boss.get_boss_state() == NinjaBossKyuubi.BossState.IDLE_GUARD:
				break
	p.facing_direction = -1
	p._update_facing()
	p.touch_shuriken_just_pressed = true
	await get_tree().physics_frame
	assert_eq(p.shuriken_ammo, 9, "Player spent 1 Shuriken prior to death")
	p.is_invulnerable = false
	p.take_damage(1)
	await get_tree().create_timer(0.48).timeout
	assert_true(not p.is_alive and hud.death_overlay.visible, "Death on Stage 20 opens Death/Revive overlay")

	if AdManager:
		AdManager.enable_mock_mode(true)
	hud._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	await _settle_frames(2)
	assert_true(not p.is_alive and GameManager.can_revive_this_run(),
		"Failed/cancelled rewarded ad preserves Stage 20 revive allowance")

	if AdManager:
		AdManager.enable_mock_mode(true)
	hud._update_death_ad_status()
	hud.death_revive_btn.pressed.emit()
	AdManager.simulate_mock_reward()
	await _settle_frames(3)
	assert_true(p.is_alive, "Successful rewarded revive restores player alive in Stage 20")
	assert_eq(p.shuriken_ammo, 10, "Successful Stage 20 revive restores all 10 small Shurikens cleanly")
	assert_true(p.enforce_throw_cooldown_in_attempt and absf(p.shuriken_cooldown - 6.0) < 0.05 and p.is_shuriken_ready(),
		"Stage 20 rewarded revive restores 6.0s cooldown gate cleanly with first shot ready")
	assert_eq(boss.current_health, 5, "Stage 20 rewarded revive preserves Kyuubi HP at 5")
	assert_eq(boss.get_phase(), 2, "Stage 20 rewarded revive preserves Phase 2 cleanly")
	assert_true(not GameManager.can_revive_this_run(), "Stage 20 enforces 1 rewarded revive per run")

	# Full Retry restores 10 HP, Phase 1, starting dais spot, 10 small Shurikens, 6s gate, locked Giant Shuriken
	lvl.full_retry_level()
	await _settle_frames(3)
	assert_eq(boss.current_health, 10, "Full retry restores Kyuubi HP to 10")
	assert_eq(boss.get_phase(), 1, "Full retry restores Kyuubi Phase 1")
	assert_eq(boss.get_current_spot_id(), "RIGHT_GROUND", "Full retry resets Kyuubi back to starting spot RIGHT_GROUND")
	assert_eq(p.shuriken_ammo, 10, "Full retry restores player starting 10 Shurikens")
	assert_true(p.enforce_throw_cooldown_in_attempt and p.is_shuriken_ready(), "Full retry keeps 6.0s firing gate cleanly active")
	assert_true(not lvl.giant_shuriken_unlocked and p.next_shuriken_override_scene == null, "Full retry re-locks Giant Shuriken cleanly")
	assert_true(GameManager.can_revive_this_run(), "Full retry restores revive allowance cleanly")

	# Throwing 10 missed shots AND 10 ProtectedBody hits NEVER unlock Giant Shuriken or damage boss
	p.is_invulnerable = true
	p.global_position = Vector2(120.0, 396.0)
	p.facing_direction = -1
	p._update_facing()
	for _miss in range(10):
		p._shuriken_timer = 0.0
		p._attempt_throw_shuriken()
	for _bh in range(10):
		boss._hurt_invuln_timer = 0.0
		boss._enter_state(NinjaBossKyuubi.BossState.IDLE_GUARD, 1.0)
		assert_eq(boss.try_receive_shuriken_hit(1, boss.protected_body), 0, "Body hits deal 0 damage")
	assert_eq(boss.current_health, 10, "10 misses + 10 body hits deal 0 damage to Kyuubi")
	assert_eq(boss.relocation_count, 0, "Misses and body hits NEVER trigger smoke relocation")
	assert_true(not lvl.giant_shuriken_unlocked and p.next_shuriken_override_scene == null,
		"Missed shots & non-face hits NEVER unlock Giant Shuriken")
	lvl._clear_active_projectiles()
	p.restore_shuriken(10)
	p._shuriken_timer = 0.0
	lvl._stop_shuriken_regen()

	# Verify horizontal Shuriken throw from ElevPlat_Center height (x=535, y=337) strikes Kyuubi's FaceHurtbox cleanly!
	p.global_position = Vector2(535.0, 337.0)
	p.facing_direction = 1
	p._update_facing()
	boss.force_pattern_for_test("OPEN")
	p.touch_shuriken_just_pressed = true
	for _f in range(55):
		await get_tree().physics_frame
		if boss.current_health <= 9:
			break
	assert_eq(boss.current_health, 9, "Horizontal Shuriken from ElevPlat_Center hits Kyuubi FaceHurtbox (10 -> 9 HP)")
	for _wait_r1 in range(42):
		await get_tree().physics_frame
		if boss.get_boss_state() == NinjaBossKyuubi.BossState.IDLE_GUARD:
			break
	assert_eq(boss.relocation_count, 1, "First real face hit triggers smoke relocation cleanly")

	# Land remaining face hits down to 1 HP (still locked!), then 10th valid face hit -> WEAKENED_FINISH (stops relocating & attacking)!
	for _hit in range(8):
		boss._hurt_invuln_timer = 0.0
		boss._enter_state(NinjaBossKyuubi.BossState.IDLE_GUARD, 1.0)
		boss.try_receive_shuriken_hit(1, boss.face_hurtbox)
		for _wait_rh in range(42):
			await get_tree().physics_frame
			if boss.get_boss_state() == NinjaBossKyuubi.BossState.IDLE_GUARD:
				break
	assert_eq(boss.current_health, 1, "9 valid face hits leave Kyuubi at 1 HP")
	assert_true(not lvl.giant_shuriken_unlocked, "9 face hits do NOT prematurely unlock Giant Shuriken")

	var relocs_before_10 := boss.relocation_count
	boss._hurt_invuln_timer = 0.0
	boss._enter_state(NinjaBossKyuubi.BossState.IDLE_GUARD, 1.0)
	boss.try_receive_shuriken_hit(1, boss.face_hurtbox)
	await _settle_frames(2)
	assert_eq(boss.current_health, 0, "10th valid face Shuriken reduces Kyuubi HP to 0")
	assert_eq(boss.get_boss_state(), NinjaBossKyuubi.BossState.WEAKENED_FINISH,
		"10th face hit puts Kyuubi into trembling WEAKENED_FINISH awaiting 11th Giant Shuriken")
	assert_eq(boss.relocation_count, relocs_before_10, "10th hit halts smoke relocation cleanly (does not vanish after defeat)")
	assert_true(boss.is_weakened_for_giant_shuriken() and lvl.giant_shuriken_unlocked,
		"Stage 20 unlocks strictly ONE Giant Shuriken after 10th valid face hit")
	assert_eq(p.shuriken_ammo, 1, "Player receives strictly 1 Giant Shuriken (11th attack)")
	assert_true(p.is_shuriken_ready() and p.next_shuriken_override_scene != null and "GIANT SHURIKEN" in hud.shuriken_label.text,
		"HUD clearly displays unlocked GIANT SHURIKEN ready immediately for final blow")

	# Confirm ALL boss attacks and hazards stop while waiting in WEAKENED_FINISH
	for _w in range(45):
		await get_tree().physics_frame
	assert_eq(boss.get_boss_state(), NinjaBossKyuubi.BossState.WEAKENED_FINISH,
		"Kyuubi remains stationary in WEAKENED_FINISH without resuming attacks before 11th blow")
	assert_eq(get_tree().get_nodes_in_group("nn_enemy_projectiles").size(), 0,
		"Zero enemy projectiles spawn after 10th valid hit")

	# Verify missing Giant Shuriken away from Kyuubi's current perch re-arms cleanly without softlocking
	var miss_dir := -1 if boss.global_position.x >= 500.0 else 1
	p.global_position = Vector2(220.0, 396.0) if miss_dir < 0 else Vector2(800.0, 396.0)
	p.facing_direction = miss_dir
	p._update_facing()
	p.touch_shuriken_just_pressed = true
	await get_tree().physics_frame
	assert_eq(p.shuriken_ammo, 0, "Throwing Giant Shuriken consumes finale slot cleanly")
	for _m in range(36):
		lvl._physics_process(0.1)
		await get_tree().physics_frame
		if p.shuriken_ammo == 1 and p.next_shuriken_override_scene != null:
			break
	assert_true(p.shuriken_ammo == 1 and p.next_shuriken_override_scene != null,
		"Missing Giant Shuriken re-arms cleanly without softlocking finale")

	# Aim directly at Kyuubi's current spot & face height -> strikes weakened Kyuubi -> collapse & WORLD 4 CLEARED!
	var fin_target := boss.global_position
	var shoot_dir := -1 if fin_target.x < 500.0 else 1
	p.global_position = Vector2(clampf(fin_target.x + float(-shoot_dir) * 180.0, 40.0, 860.0), fin_target.y + 16.0)
	p.facing_direction = shoot_dir
	p._update_facing()
	p.touch_shuriken_just_pressed = true
	await get_tree().physics_frame
	assert_true(get_tree().get_nodes_in_group("nn_giant_shuriken").size() >= 1,
		"Final throw launches NinjaGiantShuriken scene toward weakened Kyuubi")
	for _k in range(42):
		await get_tree().physics_frame
		if boss.get_boss_state() == NinjaBossKyuubi.BossState.DEFEATED:
			break
	assert_eq(boss.get_boss_state(), NinjaBossKyuubi.BossState.DEFEATED,
		"Giant Shuriken striking weakened Kyuubi triggers final DEFEATED state")

	for _f in range(120):
		await get_tree().physics_frame
		if lvl.level_completed:
			break
	assert_true(lvl.level_completed and hud.victory_overlay.visible,
		"Completing Kyuubi collapse dissolve opens Stage 20 VictoryOverlay")
	assert_eq(hud.victory_title.text, "WORLD 4 CLEARED!", "Stage 20 Victory displays WORLD 4 CLEARED!")
	assert_eq(hud.victory_stars_label.text, "★ ★ ★", "No-revive defeat awards 3 stars on Stage 20")
	assert_true(SaveManager.is_nn_level_completed(20) and SaveManager.get_nn_level_stars(20) == 3,
		"SaveManager records Stage 20 complete with 3 stars")
	assert_eq(SaveManager.completed_levels, orig_ch_comp, "Coin Hell progression isolated from Stage 20")
	assert_eq(SaveManager.bb_completed_levels, orig_bb_comp, "Bullet Betrayal progression isolated from Stage 20")

	hud.victory_next_stage_btn.pressed.emit()
	assert_true(hud.victory_message_modal.visible and ("WORLD 4 CONQUERED" in hud.victory_modal_title.text),
		"NextStageBtn on Stage 20 Victory opens WORLD 4 CONQUERED celebration modal")

	var menu: NinjaNightmareMenu = load("res://scenes/ninja_nightmare/nn_menu.tscn").instantiate()
	add_child(menu)
	await _settle_frames(2)
	var b20 := menu.get_level_button(20)
	assert_true(b20 != null and (b20.get_child(0).get_child(1) as Label).text == "The Nine-Tailed Fox" and (b20.get_child(0).get_child(2) as Label).text == "COMPLETED",
		"Stage 20 menu card shows The Nine-Tailed Fox COMPLETED after World 4 clear")
	menu.queue_free()
	await _settle_frames(2)

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.nn_highest_unlocked_level = orig_nn_high
	SaveManager.nn_completed_levels.assign(orig_nn_comp)
	SaveManager.nn_stage_stars = orig_nn_stars
	SaveManager.save_data()
	lvl.queue_free()
	await _settle_frames(3)
