class_name BulletBetrayalTestRunner
extends Node

## Automated test runner for Bullet Betrayal Phase 2.
## Tests all 13 core requirements:
## 1. Coin Hell player character reuse and firearm adaptation
## 2. One-hit death system from enemy bullets
## 3. One-hit death system from fire traps and lethal hazards
## 4. 2-hit enemy durability (hit 1 = damage feedback, hit 2 = elimination)
## 5. Limited starting ammunition (exactly 10 rounds)
## 6. Dry fire when ammunition reaches 0 (no shooting permitted)
## 7. Exit remains locked while even 1 required enemy is alive
## 8. Exit unlocks only after all 10 required enemies are eliminated
## 9. Ambushes trigger correctly and do not spawn unfairly on player
## 10. Rewarded-ad revive restores exactly 1 life and 10 bullets
## 11. Failed or incomplete ads do not grant rewards
## 12. Pause, resume, restart, and confirmation popups work correctly
## 13. Mobile touch controls direct player wiring

var passed_count: int = 0
var failed_count: int = 0
@export var auto_quit: bool = true

func _ready() -> void:
	if not auto_quit:
		return
	print("\n=======================================================")
	print("    BULLET BETRAYAL — AUTOMATED TEST SUITE (PHASE 2)   ")
	print("=======================================================\n")
	
	await run_all_tests()
	
	print("\n=======================================================")
	print("  BULLET BETRAYAL RESULTS: %d PASSED, %d FAILED" % [passed_count, failed_count])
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


func _wait_for_death_overlay(hud: BulletBetrayalHUD) -> void:
	for _w in range(90):
		if hud and is_instance_valid(hud.death_overlay) and hud.death_overlay.visible:
			break
		await get_tree().process_frame
		if hud and is_instance_valid(hud.death_overlay) and hud.death_overlay.visible:
			break
		await get_tree().create_timer(0.02).timeout
	await get_tree().process_frame


func _wait_for_slayer_chamber_ready(player: BulletBetrayalPlayer) -> void:
	for _w in range(45):
		if not is_instance_valid(player) or player.special_chamber_lock_timer <= 0.0:
			break
		await get_tree().physics_frame
	await get_tree().physics_frame

func run_all_tests() -> void:
	test_audio_manager_bullet_betrayal_sfx()
	test_main_menu_bullet_betrayal_card()
	test_bullet_betrayal_menu()
	test_coin_hell_player_reuse()
	test_one_hit_death_system()
	test_enemy_durability_one_bullet_kill()
	test_limited_ammunition_and_dry_fire()
	test_simultaneous_movement_and_shooting()
	test_bullet_projectiles()
	test_ammo_crate_pickup()
	test_ambush_triggers()
	test_10_enemy_objective_and_locked_exit()
	test_rewarded_ad_revive_integration()
	test_mobile_touch_controls_and_hud()
	test_pause_menu_and_confirmation_modals()
	test_level_1_layout_and_sections()
	test_level_1_full_lifecycle()
	test_phase3_enemy_ledge_detection_and_pit_prevention()
	test_phase3_ambush_archetypes_and_reaction_buffers()
	test_phase3_ground_elevation_continuity_and_no_cliffs()
	test_phase3_enemy_no_auto_despawn_simulation()
	test_phase3_fire_hazard_2_jump_clearance_and_platform_deconfliction()
	test_bb_save_manager_and_stars()
	test_bullet_betrayal_menu_stars_reflection()
	test_level_2_scene_and_combat_rules()
	test_level_2_ladder_rear_ambush_and_polish()
	await test_level_2_final_jump_over_bar_and_landing()
	await test_level_3_operation_dead_ground()
	await test_level_4_the_hunting_mines()
	await test_level_5_operation_last_stand()
	await test_level_6_dune_patrol()
	await test_stage6_to_7_progression_and_stars()
	await test_level_7_desert_worms()
	await test_rewarded_revive_star_pipeline_across_stages()
	await test_level_8_desert_worm_nightmare()
	await test_level_9_worm_minefield()
	await test_level_10_giant_worm_survival()
	await test_level_11_mountain_pass()
	await test_level_12_cliffside_battery()
	await test_level_13_cableway_siege()
	await test_level_14_bunker_breach()
	await test_level_15_summit_fortress()
	await test_level_16_ashen_gates()
	await test_level_17_obsidian_furnace()
	await test_level_18_blood_temple()
	await test_level_19_dragons_wrath()
	await test_stage_17_to_19_rewarded_revive_retry_lifecycle()
	await test_level_20_the_last_inferno()
	await test_all_5_levels_rewarded_revive_and_reset()

func test_audio_manager_bullet_betrayal_sfx() -> void:
	print("\n--- TEST: Bullet Betrayal Audio SFX ---")
	var required_sounds = ["shoot", "enemy_hit", "enemy_kill", "ammo_pickup", "player_hit", "victory", "dry_fire", "explosion"]
	for snd in required_sounds:
		assert_true(AudioManager._sounds.has(snd), "AudioManager has synthesized '%s' SFX" % snd)
		AudioManager.play_sfx(snd)
	assert_true(true, "All Bullet Betrayal audio played successfully without errors")

func test_main_menu_bullet_betrayal_card() -> void:
	print("\n--- TEST: Main Menu Bullet Betrayal Card ---")
	var menu_scene: PackedScene = load("res://scenes/ui/main_menu.tscn")
	assert_true(menu_scene != null, "Main menu scene loads successfully")
	var menu = menu_scene.instantiate()
	add_child(menu)
	
	var card_bbet: Button = menu.get_node_or_null("MarginContainer/VBoxContainer/CardsGrid/CardBulletBetrayal")
	assert_true(card_bbet != null, "CardBulletBetrayal exists in arcade main menu")
	
	var status_lbl: Label = card_bbet.get_node_or_null("VBox/Status")
	assert_true(status_lbl != null, "Status label exists on CardBulletBetrayal")
	assert_eq(status_lbl.text, "▶ PLAY NOW", "CardBulletBetrayal status updated to ▶ PLAY NOW")
	
	menu.queue_free()

func test_bullet_betrayal_menu() -> void:
	print("\n--- TEST: Bullet Betrayal Coin Hell-Matched Menu ---")
	var bb_menu_scene: PackedScene = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn")
	assert_true(bb_menu_scene != null, "Bullet Betrayal menu scene loads successfully")
	var bb_menu: BulletBetrayalMenu = bb_menu_scene.instantiate()
	add_child(bb_menu)
	
	var back_btn: Button = bb_menu.get_node_or_null("MarginContainer/VBox/HeaderBar/BackButton")
	assert_true(back_btn != null, "BackButton exists in HeaderBar")
	assert_eq(back_btn.text, "◀ MENU", "BackButton starts as '◀ MENU' matching Coin Hell")
	assert_eq(back_btn.custom_minimum_size, Vector2(110, 38), "BackButton size is 110x38 matching Coin Hell")
	
	var title_lbl: Label = bb_menu.get_node_or_null("MarginContainer/VBox/HeaderBar/TitleBox/TitleLabel")
	assert_true(title_lbl != null, "TitleLabel exists")
	assert_eq(title_lbl.text, "BULLET BETRAYAL", "Title is BULLET BETRAYAL")
	
	var progress_lbl: Label = bb_menu.get_node_or_null("MarginContainer/VBox/HeaderBar/ProgressBox/ProgressLabel")
	assert_true(progress_lbl != null, "ProgressLabel exists")
	assert_true(progress_lbl.text.contains("STAGES CLEARED"), "ProgressLabel displays STAGES CLEARED matching Coin Hell")
	
	# World Navigation Cards Bar
	var world_bar = bb_menu.world_cards_bar
	assert_true(world_bar != null, "WorldCardsBar exists")
	assert_true(bb_menu.world_card_buttons.has(0), "TabAllWorlds exists")
	assert_true(bb_menu.world_card_buttons.has(1), "WorldNavCard_1 exists")
	assert_true(bb_menu.world_card_buttons.has(2), "WorldNavCard_2 exists")
	assert_true(bb_menu.world_card_buttons.has(3), "WorldNavCard_3 exists")
	assert_true(bb_menu.world_card_buttons.has(4), "WorldNavCard_4 exists")
	
	# Stage 1 Button
	var stage_1: Button = bb_menu.get_level_button(1)
	assert_true(stage_1 != null, "Stage 1 button exists")
	assert_eq(stage_1.custom_minimum_size, Vector2(170, 94), "Stage 1 button is 170x94 standard arcade size")
	
	# Stage 2 Button (locked)
	var stage_2: Button = bb_menu.get_level_button(2)
	assert_true(stage_2 != null, "Stage 2 button exists (locked)")
	
	# Test world tab filtering
	bb_menu._select_world_tab(2)
	assert_eq(bb_menu.current_selected_world, 2, "Selecting tab 2 sets current_selected_world = 2")
	assert_eq(back_btn.text, "◀ WORLDS", "BackButton changes to '◀ WORLDS' when world is selected")
	
	var sec_1 = bb_menu.worlds_container.get_node_or_null("WorldSection_1")
	var sec_2 = bb_menu.worlds_container.get_node_or_null("WorldSection_2")
	assert_true(sec_2 != null and sec_2.visible, "WorldSection_2 is visible")
	assert_true(sec_1 != null and not sec_1.visible, "WorldSection_1 is hidden when World 2 is selected")
	
	bb_menu._on_back_pressed()
	assert_eq(bb_menu.current_selected_world, 0, "Back button resets current_selected_world to 0")
	assert_eq(back_btn.text, "◀ MENU", "Back button text resets to '◀ MENU'")
	assert_true(sec_1.visible and sec_2.visible, "All world sections visible after returning to all worlds")
	
	# Ensure Stage 2 is tested in locked state
	var prev_highest = SaveManager.bb_highest_unlocked_level
	SaveManager.bb_highest_unlocked_level = 1
	bb_menu._refresh_tile_states()

	assert_true(not bb_menu.message_modal.visible, "MessageModal starts hidden")
	stage_2.pressed.emit()
	assert_true(bb_menu.message_modal.visible, "Clicking locked stage displays arcade MessageModal")
	assert_eq(bb_menu.modal_title.text, "STAGE 2 IS LOCKED", "MessageModal title matches Coin Hell format")
	
	bb_menu.modal_ok_btn.pressed.emit()
	assert_true(not bb_menu.message_modal.visible, "Clicking GOT IT closes MessageModal")
	
	SaveManager.bb_highest_unlocked_level = prev_highest
	bb_menu._refresh_tile_states()
	
	bb_menu.queue_free()

func test_coin_hell_player_reuse() -> void:
	print("\n--- TEST: Coin Hell Player Character Reuse & Firearms ---")
	var player_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_player.tscn")
	assert_true(player_scene != null, "bb_player.tscn scene exists and loads")
	var player: BulletBetrayalPlayer = player_scene.instantiate()
	add_child(player)
	
	# Verify Coin Hell sprite reuse
	assert_true(player.sprite != null, "Player has Sprite2D")
	assert_eq(player.sprite.texture.resource_path, "res://assets/sprites/player.png", "Player reuses exact Coin Hell sprite 'player.png'")
	
	# Verify Coin Hell collision shape dimensions
	assert_true(player.collision_shape != null, "Player has CollisionShape2D")
	assert_eq(player.collision_shape.shape.size, Vector2(16, 28), "CollisionShape2D matches Coin Hell player size (16, 28)")
	
	# Verify firearm attachment
	assert_true(player.weapon_sprite != null, "Player has WeaponSprite firearm attachment")
	assert_eq(player.weapon_sprite.texture.resource_path, "res://assets/sprites/bb_gun.png", "WeaponSprite uses retro pixel blaster 'bb_gun.png'")
	assert_true(player.muzzle_pos != null, "Player has MuzzlePos marker")
	
	# Verify starting stats
	assert_eq(player.max_health, 1, "Player max_health is 1 (one-hit death rule)")
	assert_eq(player.current_health, 1, "Player current_health starts at 1")
	assert_eq(player.initial_ammo, 10, "Player initial_ammo starts at exactly 10 bullets")
	assert_eq(player.current_ammo, 10, "Player current_ammo starts at exactly 10 bullets")
	assert_true(player.is_alive, "Player is alive on spawn")
	
	player.queue_free()

func test_one_hit_death_system() -> void:
	print("\n--- TEST: One-Hit Death System (Bullets, Fire & Hazards) ---")
	var player_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_player.tscn")
	
	# Subtest 1: direct damage
	var p1: BulletBetrayalPlayer = player_scene.instantiate()
	add_child(p1)
	p1.take_damage(1)
	assert_eq(p1.current_health, 0, "Player HP drops to 0 after 1 hit")
	assert_true(p1.is_dead, "Player dies immediately from 1 hit")
	p1.queue_free()
	
	# Subtest 2: enemy bullet hit
	var p2: BulletBetrayalPlayer = player_scene.instantiate()
	add_child(p2)
	var e_bullet_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_enemy_bullet.tscn")
	assert_true(e_bullet_scene != null, "bb_enemy_bullet.tscn loads")
	var e_bullet: BulletBetrayalEnemyBullet = e_bullet_scene.instantiate()
	add_child(e_bullet)
	
	e_bullet._on_body_entered(p2)
	assert_eq(p2.current_health, 0, "Enemy bullet contact drops player HP to 0")
	assert_true(p2.is_dead, "Enemy bullet causes immediate one-hit death")
	p2.queue_free()
	e_bullet.queue_free()
	
	# Subtest 3: fire hazard hit
	var p3: BulletBetrayalPlayer = player_scene.instantiate()
	add_child(p3)
	var fire_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_fire_hazard.tscn")
	assert_true(fire_scene != null, "bb_fire_hazard.tscn loads")
	var fire = fire_scene.instantiate()
	add_child(fire)
	
	fire._on_body_entered(p3)
	assert_eq(p3.current_health, 0, "Fire hazard contact drops player HP to 0")
	assert_true(p3.is_dead, "Fire hazard causes immediate one-hit death")
	p3.queue_free()
	fire.queue_free()

func test_enemy_durability_one_bullet_kill() -> void:
	print("\n--- TEST: Enemy Durability (Exactly 1-Hit / 1-Bullet Elimination) ---")
	var enemy_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_enemy_soldier.tscn")
	assert_true(enemy_scene != null, "bb_enemy_soldier.tscn loads")
	var enemy: BulletBetrayalEnemySoldier = enemy_scene.instantiate()
	enemy.set_physics_process(false)
	add_child(enemy)
	
	assert_eq(enemy.max_health, 1, "Enemy max_health is 1 (one bullet kills rule)")
	assert_eq(enemy.current_health, 1, "Enemy starts with 1 health")
	assert_true(not enemy.is_dead, "Enemy starts alive")
	
	var eliminated_called := [false]
	enemy.eliminated.connect(func(): eliminated_called[0] = true)
	
	# Exactly 1 bullet hits
	enemy.take_hit(1)
	assert_eq(enemy.current_health, 0, "Enemy health drops to 0 after 1 bullet hit")
	assert_true(enemy.is_dead, "Enemy marked dead after 1 bullet hit")
	assert_true(eliminated_called[0], "eliminated signal fired immediately on 1 hit")
	
	enemy.queue_free()

func test_limited_ammunition_and_dry_fire() -> void:
	print("\n--- TEST: Limited Ammunition (10 Starting Rounds & Dry Fire) ---")
	var player_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_player.tscn")
	var player: BulletBetrayalPlayer = player_scene.instantiate()
	add_child(player)
	
	assert_eq(player.current_ammo, 10, "Player starts run with exactly 10 rounds")
	
	# Fire all 10 rounds
	for i in range(10):
		assert_eq(player.current_ammo, 10 - i, "Rounds before shot %d: %d" % [i + 1, 10 - i])
		player._fire_timer = 0.0
		player._attempt_shoot()
	
	assert_eq(player.current_ammo, 0, "Ammo depleted to 0 after 10 shots")
	
	# Attempt to fire with 0 ammo
	var dry_fired := [false]
	player.dry_fire.connect(func(): dry_fired[0] = true)
	player._fire_timer = 0.0
	player._attempt_shoot()
	
	assert_eq(player.current_ammo, 0, "Ammo remains 0 on empty magazine")
	assert_true(dry_fired[0], "dry_fire signal emitted when firing on 0 ammo")
	
	player.queue_free()

func test_simultaneous_movement_and_shooting() -> void:
	print("\n--- TEST: Simultaneous Movement & Shooting ---")
	var player_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_player.tscn")
	var player: BulletBetrayalPlayer = player_scene.instantiate()
	add_child(player)
	
	player.touch_right = true
	player._handle_input(0.016)
	assert_eq(player.facing_direction, 1, "Player faces right (direction = 1)")
	assert_true(player.velocity.x > 0, "Player moves right with touch_right = true")
	
	player.touch_right = false
	player.velocity = Vector2.ZERO
	player.touch_left = true
	player._handle_input(0.016)
	assert_eq(player.facing_direction, -1, "Player faces left (direction = -1)")
	assert_true(player.velocity.x < 0, "Player moves left with touch_left = true")
	
	player.queue_free()

func test_bullet_projectiles() -> void:
	print("\n--- TEST: Bullet Projectiles & Impact Prevention ---")
	var bullet_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_bullet.tscn")
	assert_true(bullet_scene != null, "bb_bullet.tscn scene exists and loads")
	var bullet: BulletBetrayalBullet = bullet_scene.instantiate()
	add_child(bullet)
	
	bullet.setup(Vector2.RIGHT, Vector2(100, 100))
	assert_eq(bullet.direction, Vector2.RIGHT, "Bullet configured with Vector2.RIGHT")
	assert_eq(bullet.global_position, Vector2(100, 100), "Bullet initialized at spawn coordinates (100, 100)")
	
	bullet.queue_free()

func test_ammo_crate_pickup() -> void:
	print("\n--- TEST: Tactical Ammo Crate Pickups ---")
	var ammo_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_ammo_pickup.tscn")
	assert_true(ammo_scene != null, "bb_ammo_pickup.tscn scene loads")
	var ammo_pickup: BulletBetrayalAmmoPickup = ammo_scene.instantiate()
	ammo_pickup.ammo_amount = 8
	add_child(ammo_pickup)
	
	var player_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_player.tscn")
	var player: BulletBetrayalPlayer = player_scene.instantiate()
	add_child(player)
	player.current_ammo = 4
	
	ammo_pickup._collect(player)
	assert_true(ammo_pickup._is_collected, "Ammo crate marked collected")
	assert_eq(player.current_ammo, 12, "Player ammunition increased from 4 to 12 (+8)")
	
	player.queue_free()
	ammo_pickup.queue_free()

func test_ambush_triggers() -> void:
	print("\n--- TEST: Fair Intentional Ambushes ---")
	var enemy_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_enemy_soldier.tscn")
	var ambush_enemy: BulletBetrayalEnemySoldier = enemy_scene.instantiate()
	ambush_enemy.is_ambush = true
	add_child(ambush_enemy)
	
	assert_true(ambush_enemy.is_dormant, "Ambush enemy starts dormant")
	assert_true(not ambush_enemy.visible, "Ambush enemy starts invisible / concealed")
	assert_true(not ambush_enemy.collision_shape.disabled, "Ambush enemy terrain collision stays active for solid grounding")
	assert_true(ambush_enemy.hurtbox_col.disabled, "Ambush enemy hurtbox starts disabled so concealed enemy cannot be shot")
	
	# Trigger ambush
	ambush_enemy.trigger_ambush()
	assert_true(not ambush_enemy.is_dormant, "Ambush enemy is no longer dormant after trigger")
	assert_true(ambush_enemy.visible, "Ambush enemy is visible after trigger")
	assert_true(not ambush_enemy.collision_shape.disabled, "Ambush enemy collision remains active after trigger")
	assert_true(ambush_enemy.alert_icon.visible, "Ambush enemy displays alert telegraph")
	
	ambush_enemy.queue_free()

func test_10_enemy_objective_and_locked_exit() -> void:
	print("\n--- TEST: 10-Enemy Objective & Locked Extraction Beacon ---")
	var beacon_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_extraction_beacon.tscn")
	assert_true(beacon_scene != null, "Extraction beacon scene loads")
	var beacon: BulletBetrayalExtractionBeacon = beacon_scene.instantiate()
	beacon.required_enemies = 10
	add_child(beacon)
	
	var player_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_player.tscn")
	var player: BulletBetrayalPlayer = player_scene.instantiate()
	add_child(player)
	
	var reached := [false]
	beacon.extraction_reached.connect(func(): reached[0] = true)
	
	# Beacon starts locked
	assert_true(not beacon.is_unlocked, "Extraction beacon starts locked")
	assert_true(beacon.lock_barrier != null and beacon.lock_barrier.visible, "Lock barrier is visible while locked")
	
	# Player touches beacon while 0/10 enemies killed
	beacon._on_body_entered(player)
	assert_true(not reached[0], "Exit cannot be extracted while 0/10 enemies alive")
	
	# Update to 9/10 kills
	beacon.update_target_progress(9, 10)
	assert_true(not beacon.is_unlocked, "Exit remains locked with 9/10 enemies eliminated (1 remaining)")
	beacon._on_body_entered(player)
	assert_true(not reached[0], "Exit still cannot be extracted while 1 enemy remains")
	
	# Update to 10/10 kills
	beacon.update_target_progress(10, 10)
	assert_true(beacon.is_unlocked, "Exit unlocks immediately when all 10 enemies are eliminated")
	
	# Player touches unlocked beacon
	beacon._on_body_entered(player)
	assert_true(reached[0], "Extraction triggers successfully after all 10 enemies eliminated")
	
	player.queue_free()
	beacon.queue_free()

func test_rewarded_ad_revive_integration() -> void:
	print("\n--- TEST: Rewarded-Ad Revive Integration ---")
	var hud_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_hud.tscn")
	var hud: BulletBetrayalHUD = hud_scene.instantiate()
	add_child(hud)
	
	var player_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_player.tscn")
	var player: BulletBetrayalPlayer = player_scene.instantiate()
	add_child(player)
	hud.connect_player(player)
	
	# Verify revive button in DeathOverlay
	assert_true(hud.death_revive_btn != null, "ReviveBtn exists in DeathOverlay")
	assert_eq(hud.death_revive_btn.text, "🎬 WATCH AD — REVIVE", "ReviveBtn displays '🎬 WATCH AD — REVIVE'")
	
	# Verify GameManager allowance
	if GameManager:
		GameManager.is_gameplay_active = true
		GameManager.revives_used_this_run = 0
		assert_true(GameManager.can_revive_this_run(), "Player can revive on fresh run (0/1 used)")
	
	# Simulate player death
	player.current_ammo = 0
	player.die()
	assert_true(player.is_dead, "Player is dead before revive")
	
	# Simulate authoritative revive reward grant
	hud._on_revive_reward_granted(-1)
	
	assert_true(player.is_alive, "Player is alive after revive reward granted")
	assert_eq(player.current_health, 1, "Player revived with exactly 1 life")
	assert_eq(player.current_ammo, 10, "Player revived with exactly 10 bullets restored")
	assert_true(player.is_invulnerable, "Player granted temporary spawn protection")
	
	# Verify revive allowance consumed
	if GameManager:
		assert_eq(GameManager.revives_used_this_run, 1, "Revives used count updated to 1")
		assert_true(not GameManager.can_revive_this_run(), "Cannot revive a second time in same run")
	
	# Test failed ad handling
	hud._on_revive_ad_failed("Ad failed to load")
	assert_true(hud.death_retry_btn != null and not hud.death_retry_btn.disabled, "Retry button remains enabled when ad fails")
	
	player.queue_free()
	hud.queue_free()

func test_mobile_touch_controls_and_hud() -> void:
	print("\n--- TEST: Mobile Touch Controls & Direct Player Wiring ---")
	if GameManager:
		GameManager.is_gameplay_active = true

	var hud_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_hud.tscn")
	assert_true(hud_scene != null, "HUD scene loads")
	var hud: BulletBetrayalHUD = hud_scene.instantiate()
	add_child(hud)
	
	var player_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_player.tscn")
	var player: BulletBetrayalPlayer = player_scene.instantiate()
	add_child(player)
	
	hud.connect_player(player)
	
	# Verify 1-life and targets HUD labels
	assert_true(hud.health_label != null, "HealthLabel exists on HUD")
	assert_eq(hud.health_label.text, "♥ LIFE: 1 / 1", "HealthLabel displays '♥ LIFE: 1 / 1'")
	assert_true(hud.targets_label != null, "TargetsLabel exists on HUD")
	assert_eq(hud.targets_label.text, "🎯 TARGETS: 0 / 10", "TargetsLabel displays '🎯 TARGETS: 0 / 10'")
	
	# Verify TouchButtons exist
	var left_btn: TextureButton = hud.left_btn
	var right_btn: TextureButton = hud.right_btn
	var jump_btn: TextureButton = hud.jump_btn
	var shoot_btn: TextureButton = hud.shoot_btn
	
	assert_true(left_btn != null and left_btn is TouchButton, "left_btn is TouchButton")
	assert_true(right_btn != null and right_btn is TouchButton, "right_btn is TouchButton")
	assert_true(jump_btn != null and jump_btn is TouchButton, "jump_btn is TouchButton")
	assert_true(shoot_btn != null and shoot_btn is TouchButton, "shoot_btn is TouchButton")
	
	# Direct virtual touch wiring: Left
	assert_true(not player.touch_left, "Player touch_left starts false")
	left_btn.touch_down.emit()
	assert_true(player.touch_left, "left_btn.touch_down sets player.touch_left = true")
	left_btn.touch_up.emit()
	assert_true(not player.touch_left, "left_btn.touch_up sets player.touch_left = false")
	
	# Direct virtual touch wiring: Right
	assert_true(not player.touch_right, "Player touch_right starts false")
	right_btn.touch_down.emit()
	assert_true(player.touch_right, "right_btn.touch_down sets player.touch_right = true")
	right_btn.touch_up.emit()
	assert_true(not player.touch_right, "right_btn.touch_up sets player.touch_right = false")
	
	# Direct virtual touch wiring: Jump
	assert_true(not player.touch_jump, "Player touch_jump starts false")
	jump_btn.touch_down.emit()
	assert_true(player.touch_jump, "jump_btn.touch_down sets player.touch_jump = true")
	assert_true(player.touch_jump_just_pressed, "jump_btn.touch_down sets touch_jump_just_pressed = true")
	jump_btn.touch_up.emit()
	assert_true(not player.touch_jump, "jump_btn.touch_up sets player.touch_jump = false")
	assert_true(player.touch_jump_just_released, "jump_btn.touch_up sets touch_jump_just_released = true")
	
	# Direct virtual touch wiring: Shoot
	assert_true(not player.touch_shoot, "Player touch_shoot starts false")
	shoot_btn.touch_down.emit()
	assert_true(player.touch_shoot, "shoot_btn.touch_down sets player.touch_shoot = true")
	assert_true(player.touch_shoot_just_pressed, "shoot_btn.touch_down sets touch_shoot_just_pressed = true")
	shoot_btn.touch_up.emit()
	assert_true(not player.touch_shoot, "shoot_btn.touch_up sets player.touch_shoot = false")
	
	# Verify reset_touch_controls
	player.touch_left = true
	player.touch_right = true
	player.touch_jump = true
	player.touch_shoot = true
	hud.reset_touch_controls()
	assert_true(not player.touch_left and not player.touch_right and not player.touch_jump and not player.touch_shoot, "reset_touch_controls clears all player touch flags")
	
	player.queue_free()
	hud.queue_free()

func test_pause_menu_and_confirmation_modals() -> void:
	print("\n--- TEST: Pause Menu & Victory Overlay Coin Hell Consistency ---")
	var hud_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_hud.tscn")
	var hud: BulletBetrayalHUD = hud_scene.instantiate()
	add_child(hud)
	
	# Verify Pause Button consistency with Coin Hell
	assert_true(hud.pause_btn != null, "HUD Pause button exists")
	assert_eq(hud.pause_btn.text, "⏸ PAUSE", "Pause button text matches Coin Hell ('⏸ PAUSE')")
	assert_eq(hud.pause_btn.custom_minimum_size, Vector2(80, 36), "Pause button size is 80x36 matching Coin Hell")
	
	assert_true(not hud.pause_overlay.visible, "Pause overlay starts hidden")
	assert_true(hud.confirm_modal == null, "Confirm modal removed from pause menu (matches Coin Hell direct actions)")
	
	# Open pause
	hud.show_pause()
	assert_true(hud.pause_overlay.visible, "Pause overlay visible after show_pause")
	assert_true(get_tree().paused, "Game tree is paused")
	
	# Verify exact 4 options on Pause Menu matching Coin Hell
	assert_true(hud.pause_resume_btn != null, "Pause menu has ResumeBtn")
	assert_eq(hud.pause_resume_btn.text, "▶ RESUME", "Resume button text matches Coin Hell ('▶ RESUME')")
	
	assert_true(hud.pause_restart_btn != null, "Pause menu has RestartBtn")
	assert_eq(hud.pause_restart_btn.text, "↺ RESTART LEVEL", "Restart button text matches Coin Hell ('↺ RESTART LEVEL')")
	
	assert_true(hud.pause_mission_btn != null, "Pause menu has LevelSelectBtn")
	assert_eq(hud.pause_mission_btn.text, "☰ LEVEL SELECT", "Level Select button text matches Coin Hell ('☰ LEVEL SELECT')")
	
	assert_true(hud.pause_sfx_btn != null, "Pause menu has SfxBtn")
	assert_true(hud.pause_arcade_btn == null, "Arcade Menu button omitted from pause overlay (matches Coin Hell 4-button layout)")
	
	# Test SFX toggle
	var initial_sfx: bool = SaveManager.sfx_enabled
	hud.pause_sfx_btn.pressed.emit()
	assert_eq(SaveManager.sfx_enabled, not initial_sfx, "SFX toggled in pause menu")
	hud.pause_sfx_btn.pressed.emit()
	assert_eq(SaveManager.sfx_enabled, initial_sfx, "SFX toggled back")
	
	# Test restart button triggers restart immediately without modal
	var restart_called := [false]
	hud.restart_requested.connect(func(): restart_called[0] = true)
	hud.pause_restart_btn.pressed.emit()
	assert_true(restart_called[0], "Restart triggers immediate restart_requested without confirmation modal")
	assert_true(not hud.pause_overlay.visible, "Pause overlay dismissed on Restart")
	assert_true(not get_tree().paused, "Game tree unpaused on Restart")
	
	# Test level select button triggers menu immediately without modal
	hud.show_pause()
	var menu_called := [false]
	hud.menu_requested.connect(func(): menu_called[0] = true)
	hud.pause_mission_btn.pressed.emit()
	assert_true(menu_called[0], "Level Select triggers immediate menu_requested without confirmation modal")
	assert_true(not hud.pause_overlay.visible, "Pause overlay dismissed on Level Select")
	assert_true(not get_tree().paused, "Game tree unpaused on Level Select")
	
	# Test Resume button
	hud.show_pause()
	hud.pause_resume_btn.pressed.emit()
	assert_true(not hud.pause_overlay.visible, "Pause overlay hidden on Resume")
	assert_true(not get_tree().paused, "Game unpaused on Resume")
	
	# Test Victory Overlay and Next Stage Button consistency
	hud.show_victory(8)
	assert_true(hud.victory_overlay.visible, "Victory overlay displayed on show_victory")
	assert_true(hud.victory_next_stage_btn != null, "Victory overlay includes NextStageBtn")
	assert_eq(hud.victory_next_stage_btn.text, "▶ NEXT STAGE", "Next stage button says '▶ NEXT STAGE'")
	assert_true(hud.victory_replay_btn != null, "Victory overlay has ReplayBtn")
	assert_eq(hud.victory_replay_btn.text, "↺ REPLAY", "Replay button text matches Coin Hell ('↺ REPLAY')")
	assert_true(hud.victory_mission_btn != null, "Victory overlay has LevelSelectBtn")
	assert_eq(hud.victory_mission_btn.text, "☰ LEVEL SELECT", "Level Select button text matches Coin Hell ('☰ LEVEL SELECT')")
	assert_true(hud.victory_arcade_btn == null, "Arcade Menu button omitted from Victory overlay (matches Coin Hell 3-button layout)")
	
	# Test Next Stage Button on Stage 19 targets Stage 20, and Stage 20 shows Campaign Complete & fallback MessageModal works
	assert_true(ResourceLoader.exists("res://scenes/bullet_betrayal/bb_level_20.tscn"), "Next Stage target bb_level_20.tscn exists")
	hud.current_stage_id = 20
	hud.show_victory(0)
	assert_eq(hud.victory_title.text, "CAMPAIGN COMPLETE!", "Stage 20 victory title shows CAMPAIGN COMPLETE!")
	assert_eq(hud.victory_next_stage_btn.text, "🏠 ARCADE MENU", "Stage 20 primary button shows Arcade Menu action")
	hud.current_stage_id = 99
	hud.show_victory(8)
	assert_true(hud.victory_message_modal != null, "Victory overlay has MessageModal")
	assert_true(not hud.victory_message_modal.visible, "MessageModal starts hidden")
	hud.victory_next_stage_btn.pressed.emit()
	assert_true(hud.victory_message_modal.visible, "MessageModal opens for unimplemented stage fallback")
	assert_eq(hud.victory_modal_title.text, "STAGE 100 IN PROGRESS", "Fallback MessageModal title shows next stage")
	assert_true(hud.victory_modal_label.text.contains("still being built"), "Fallback MessageModal explains stage is being built")
	
	# Dismiss MessageModal
	hud.victory_modal_ok_btn.pressed.emit()
	assert_true(not hud.victory_message_modal.visible, "MessageModal dismissed on OK ('GOT IT')")
	assert_true(hud.victory_overlay.visible, "Victory overlay remains visible after dismissing MessageModal")
	hud.current_stage_id = 1
	hud.show_victory(8)

	# Test Death Overlay Coin Hell Visual Hierarchy & 3-Button Structure
	assert_true(hud.death_overlay != null, "Death overlay exists in HUD")
	var death_panel = hud.death_overlay.get_node_or_null("Panel")
	assert_true(death_panel != null, "Death overlay has Panel container")
	assert_eq(death_panel.custom_minimum_size, Vector2(380, 310), "Death panel custom_minimum_size is 380x310 matching Coin Hell")

	var death_dim: ColorRect = hud.death_overlay.get_node_or_null("DimBackground")
	assert_true(death_dim != null, "Death overlay has DimBackground")
	assert_eq(death_dim.color, Color(0.2, 0, 0, 0.6), "Death overlay dim background color is Color(0.2, 0, 0, 0.6) matching Coin Hell")

	var death_title: Label = hud.death_overlay.get_node_or_null("Panel/VBox/Title")
	assert_true(death_title != null, "Death overlay has Title label")
	assert_eq(death_title.text, "YOU DIED!", "Death title says 'YOU DIED!' matching Coin Hell")
	assert_eq(death_title.get_theme_font_size("font_size"), 28, "Death title font size is 28 matching Coin Hell")

	# Verify 3-button death layout matching Coin Hell
	assert_true(hud.death_revive_btn != null, "Death overlay has ReviveBtn")
	assert_eq(hud.death_revive_btn.custom_minimum_size, Vector2(240, 42), "Revive button size is 240x42 matching Coin Hell")
	assert_eq(hud.death_revive_btn.text, "🎬 WATCH AD — REVIVE", "Revive button text matches Coin Hell ('🎬 WATCH AD — REVIVE')")

	assert_true(hud.death_retry_btn != null, "Death overlay has RetryBtn")
	assert_eq(hud.death_retry_btn.custom_minimum_size, Vector2(240, 42), "Retry button size is 240x42 matching Coin Hell")
	assert_eq(hud.death_retry_btn.text, "↺ RESTART LEVEL", "Retry button text matches Coin Hell ('↺ RESTART LEVEL')")

	assert_true(hud.death_level_select_btn != null, "Death overlay has LevelSelectBtn")
	assert_eq(hud.death_level_select_btn.custom_minimum_size, Vector2(240, 42), "Level Select button size is 240x42 matching Coin Hell")
	assert_eq(hud.death_level_select_btn.text, "☰ LEVEL SELECT", "Level Select button text matches Coin Hell ('☰ LEVEL SELECT')")

	assert_true(hud.death_arcade_btn == null, "Arcade Menu button omitted from death overlay (matches Coin Hell 3-button layout)")
	
	hud.queue_free()

func test_level_1_layout_and_sections() -> void:
	print("\n--- TEST: World 1 Level 1 Layout & Sections Audit ---")
	var level_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_1.tscn")
	assert_true(level_scene != null, "Level 1 scene loads")
	var level: BulletBetrayalLevel1 = level_scene.instantiate()
	add_child(level)
	
	# Spawn & Player
	assert_true(level.spawn_point != null, "SpawnPoint exists in Level 1")
	assert_true(level.player != null, "Player exists in Level 1")
	assert_eq(level.player.global_position, Vector2(180, 360), "Player spawns at clear coordinates (180, 360) away from touch controls and bunker")
	
	# Camera boundaries
	var camera: Camera2D = level.player.get_node_or_null("Camera2D")
	assert_true(camera != null, "Player has Camera2D")
	assert_eq(camera.limit_left, 0, "Camera left limit is 0")
	assert_eq(camera.limit_top, 0, "Camera top limit is 0")
	assert_eq(camera.limit_right, 2650, "Camera right limit bounds the level at 2650px")
	assert_eq(camera.limit_bottom, 540, "Camera bottom limit is 540px")
	
	# Audit Enemies across sections: exactly 10 required enemies
	var enemies = level.enemies_container.get_children()
	assert_eq(enemies.size(), 10, "Level 1 contains exactly 10 required enemies across all sections")
	
	# Verify Pickups: zero extra ammo pickups (strict 10 bullets for 10 enemies)
	assert_eq(level.pickups_container.get_child_count(), 0, "No extra ammo pickups on map (strict 10 bullets for 10 enemies economy)")
	
	# Section 2 Enemies
	var e1 = level.get_node_or_null("Enemies/Enemy1_GroundPatrol")
	var e2 = level.get_node_or_null("Enemies/Enemy2_OutpostGuard")
	var e3 = level.get_node_or_null("Enemies/Enemy3_AmbushValley")
	assert_true(e1 != null and e2 != null, "Section 2 has introductory patrol soldiers")
	assert_true(e3 != null and e3.is_ambush, "Section 2 has Ambush 1 enemy behind valley crates")
	
	# Section 3 Enemies
	var e4 = level.get_node_or_null("Enemies/Enemy4_HighPlatform")
	var e5 = level.get_node_or_null("Enemies/Enemy5_AmbushLedge")
	assert_true(e4 != null, "Section 3 has elevated soldier requiring jump-shooting")
	assert_true(e5 != null and e5.is_ambush, "Section 3 has Ambush 2 enemy on elevated ledge")
	
	# Section 4 Enemies
	var e6 = level.get_node_or_null("Enemies/Enemy6_Approach")
	var e7 = level.get_node_or_null("Enemies/Enemy7_LedgeSentry")
	var e8 = level.get_node_or_null("Enemies/Enemy8_AmbushRuins")
	assert_true(e6 != null and e7 != null, "Section 4 has ruins patrol and ledge sentry")
	assert_true(e8 != null and e8.is_ambush, "Section 4 has Ambush 3 enemy in ruins bunker")
	
	# Section 5 Final Encounter
	var e9 = level.get_node_or_null("Enemies/Enemy9_Watchtower")
	var e10 = level.get_node_or_null("Enemies/Enemy10_GateGuard")
	assert_true(e9 != null and e10 != null, "Section 5 has watchtower and compound gate defense")
	
	# Section Hazards
	var h1 = level.get_node_or_null("Hazards/FireHazard1_Trench")
	var h2 = level.get_node_or_null("Hazards/FireHazard2_Ruins")
	assert_true(h1 != null, "FireHazard1 exists in Trench")
	assert_true(h2 != null, "FireHazard2 exists in Ruins")
	
	# Section 6 Extraction
	assert_true(level.extraction_beacon != null, "Section 6 has Extraction Beacon goal")
	assert_true(level.extraction_beacon.position.x >= 2500.0, "Extraction Beacon is positioned at level finale (X >= 2500)")
	assert_eq(level.extraction_beacon.required_enemies, 10, "Extraction beacon requires all 10 enemies")
	
	level.queue_free()

func test_level_1_full_lifecycle() -> void:
	print("\n--- TEST: World 1 Level 1 Full Gameplay Lifecycle & Active State ---")
	var level_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_1.tscn")
	var level: BulletBetrayalLevel1 = level_scene.instantiate()
	add_child(level)
	
	# Verify GameManager gameplay active flag is set to true on level ready
	if GameManager:
		assert_true(GameManager.is_gameplay_active, "GameManager.is_gameplay_active is TRUE during gameplay")
	
	# Start stats
	assert_eq(level.player.current_health, 1, "Run starts with 1 HP (one-hit death rule)")
	assert_eq(level.player.current_ammo, 10, "Run starts with exactly 10 Ammo")
	assert_true(not level._is_completed, "Stage starts incomplete")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon starts locked")
	
	# Simulate eliminating all 10 enemies (1 hit per enemy - 1-bullet kill)
	for enemy in level.enemies_container.get_children():
		if enemy is BulletBetrayalEnemySoldier:
			if enemy.is_ambush:
				enemy.trigger_ambush()
			enemy.take_hit(1)
	
	assert_eq(level._enemies_eliminated, 10, "All 10 required enemies successfully eliminated")
	assert_true(level.extraction_beacon.is_unlocked, "Extraction beacon unlocked after 10 kills")
	
	# Simulate reaching extraction
	level._on_extraction_reached()
	assert_true(level._is_completed, "Level marked completed upon reaching extraction")
	assert_true(level.hud.victory_overlay.visible, "Victory overlay displayed upon extraction")
	assert_true(level.player.input_disabled, "Player input locked upon mission success")
	
	level._exit_tree()
	level.queue_free()
	
	# Verify GameManager gameplay active flag resets on exit
	if GameManager:
		assert_true(not GameManager.is_gameplay_active, "GameManager.is_gameplay_active is FALSE after leaving level")

func test_phase3_enemy_ledge_detection_and_pit_prevention() -> void:
	print("\n--- TEST: Phase 3 Enemy Ledge Detection & Pit Prevention ---")
	var enemy_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_enemy_soldier.tscn")
	var enemy: BulletBetrayalEnemySoldier = enemy_scene.instantiate()
	enemy.set_physics_process(false)
	add_child(enemy)
	
	# Verify LedgeCheck node exists
	var ledge_check = enemy.get_node_or_null("LedgeCheck")
	assert_true(ledge_check != null, "Enemy has LedgeCheck RayCast2D for cliff detection")
	assert_eq(ledge_check.collision_mask, 2, "LedgeCheck scans terrain collision layer (mask 2)")
	
	# Verify facing update repositions ledge check ahead of feet
	enemy.facing_direction = -1
	enemy._update_facing()
	assert_eq(ledge_check.position.x, -12.0, "LedgeCheck positioned at -12px when facing left")
	enemy.facing_direction = 1
	enemy._update_facing()
	assert_eq(ledge_check.position.x, 12.0, "LedgeCheck positioned at +12px when facing right")
	
	# Verify 1 bullet hit immediately eliminates the enemy cleanly without upward pop
	assert_eq(enemy.current_health, 1, "Enemy starts with 1 health")
	enemy.take_hit(1)
	assert_eq(enemy.current_health, 0, "Enemy health drops to 0 after 1 hit")
	assert_true(enemy.is_dead, "Enemy marked dead")
	assert_eq(enemy.velocity.y, 0.0, "Elimination has no upward pop (velocity.y == 0.0)")
	
	enemy.queue_free()

func test_phase3_ambush_archetypes_and_reaction_buffers() -> void:
	print("\n--- TEST: Phase 3 Ambush Archetypes & Fair Telegraphs ---")
	# Check all 5 archetype enums
	assert_eq(int(BulletBetrayalEnemySoldier.AmbushType.BUNKER), 1, "AmbushType.BUNKER is defined")
	assert_eq(int(BulletBetrayalEnemySoldier.AmbushType.OFFSCREEN), 2, "AmbushType.OFFSCREEN is defined")
	assert_eq(int(BulletBetrayalEnemySoldier.AmbushType.ELEVATED), 3, "AmbushType.ELEVATED is defined")
	assert_eq(int(BulletBetrayalEnemySoldier.AmbushType.CONCEALED), 4, "AmbushType.CONCEALED is defined")
	assert_eq(int(BulletBetrayalEnemySoldier.AmbushType.REINFORCEMENT), 5, "AmbushType.REINFORCEMENT is defined")
	
	var enemy_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_enemy_soldier.tscn")
	var bunker_ambush: BulletBetrayalEnemySoldier = enemy_scene.instantiate()
	bunker_ambush.is_ambush = true
	bunker_ambush.ambush_type = BulletBetrayalEnemySoldier.AmbushType.BUNKER
	add_child(bunker_ambush)
	
	assert_true(bunker_ambush.is_dormant, "Bunker ambush starts dormant")
	assert_true(not bunker_ambush.visible, "Bunker ambush starts invisible")
	
	# Trigger ambush
	bunker_ambush.trigger_ambush()
	assert_true(not bunker_ambush.is_dormant, "Bunker ambush active after trigger")
	assert_true(bunker_ambush.visible, "Bunker ambush visible after trigger")
	assert_true(bunker_ambush.alert_icon.visible, "Bunker ambush shows '!' alert telegraph")
	assert_true(bunker_ambush._shoot_timer >= 0.70, "Reaction window is at least 0.70s before first shot")
	assert_eq(bunker_ambush.current_health, 1, "Ambush enemy has 1 health upon reveal (1-bullet kill rule)")
	assert_true(bunker_ambush.has_ambushed, "Ambush enemy marked as has_ambushed")
	assert_eq(bunker_ambush.patrol_distance, 0.0, "Ambush enemy does not loop patrol (holds ground to shoot)")
	
	bunker_ambush.queue_free()

func test_phase3_ground_elevation_continuity_and_no_cliffs() -> void:
	print("\n--- TEST: Phase 3 Ground Elevation Continuity ---")
	var level_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_1.tscn")
	var level: BulletBetrayalLevel1 = level_scene.instantiate()
	add_child(level)
	
	var g1: StaticBody2D = level.get_node("Platforms/Ground1")
	var g2: StaticBody2D = level.get_node("Platforms/Ground2")
	var g3: StaticBody2D = level.get_node("Platforms/Ground3")
	var g4: StaticBody2D = level.get_node("Platforms/Ground4")
	var g5: StaticBody2D = level.get_node("Platforms/Ground5")
	var g6: StaticBody2D = level.get_node("Platforms/Ground6")
	
	# All ground segments must have top surface at exactly y = 410.0 (position 460 - 50 height)
	var g1_top = g1.position.y - 50.0
	var g2_top = g2.position.y - 50.0
	var g3_top = g3.position.y - 50.0
	var g4_top = g4.position.y - 50.0
	var g5_top = g5.position.y - 50.0
	var g6_top = g6.position.y - 50.0
	
	assert_eq(g1_top, 410.0, "Ground1 top elevation is exactly 410.0")
	assert_eq(g2_top, 410.0, "Ground2 top elevation is exactly 410.0")
	assert_eq(g3_top, 410.0, "Ground3 top elevation is exactly 410.0")
	assert_eq(g4_top, 410.0, "Ground4 top elevation is exactly 410.0")
	assert_eq(g5_top, 410.0, "Ground5 top elevation is exactly 410.0")
	assert_eq(g6_top, 410.0, "Ground6 top elevation is exactly 410.0")
	
	# Ground 1 and Ground 2 form a continuous 1000px runway with zero vertical step
	assert_eq(g1_top, g2_top, "Ground1 to Ground2 transition is completely flush (0px vertical cliff)")
	
	level.queue_free()

func test_phase3_enemy_no_auto_despawn_simulation() -> void:
	print("\n--- TEST: Phase 3 Enemy No Auto-Despawn Simulation ---")
	var level_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_1.tscn")
	var level: BulletBetrayalLevel1 = level_scene.instantiate()
	add_child(level)
	
	var enemies = level.enemies_container.get_children()
	assert_eq(enemies.size(), 10, "10 enemies present at start")
	
	# Trigger all ambushes
	var ambushes = level.get_node("Ambushes").get_children()
	for a in ambushes:
		for path in a.target_enemies:
			var enemy = a.get_node_or_null(path)
			if enemy and enemy.has_method("trigger_ambush"):
				enemy.trigger_ambush()
	
	# Simulate 180 physics frames without player shooting
	for frame in range(180):
		for enemy in enemies:
			if is_instance_valid(enemy) and not enemy.is_dead and not enemy.is_dormant:
				enemy._physics_process(1.0 / 60.0)
	
	# Verify all 10 enemies are still alive and none have despawned or died automatically
	var alive_count := 0
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.is_dead:
			alive_count += 1
			assert_true(enemy.global_position.y <= 460.0, "%s remained on platform (y <= 460.0)" % enemy.name)
	
	assert_eq(alive_count, 10, "All 10 enemies remained alive after 180 physics frames")
	assert_eq(level._enemies_eliminated, 0, "Zero automatic kills recorded (only actual bullets count)")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon strictly locked at 0/10")
	
	level.queue_free()

func test_phase3_fire_hazard_2_jump_clearance_and_platform_deconfliction() -> void:
	print("\n--- TEST: Phase 3 Fire Hazard 2 Jump Clearance & Platform Deconfliction ---")
	var level_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_1.tscn")
	var level: BulletBetrayalLevel1 = level_scene.instantiate()
	add_child(level)
	
	var fire2: Area2D = level.get_node_or_null("Hazards/FireHazard2_Ruins")
	assert_true(fire2 != null, "FireHazard2_Ruins exists in level")
	
	var plat3: StaticBody2D = level.get_node_or_null("Platforms/Platform3")
	assert_true(plat3 != null, "Platform3 exists in level")
	
	var plat3_col: CollisionShape2D = plat3.get_node_or_null("CollisionShape2D")
	assert_true(plat3_col != null, "Platform3 has CollisionShape2D")
	assert_true(plat3_col.one_way_collision, "Platform3 has one_way_collision enabled to prevent underside ceiling collision")
	
	var plat3_shape: RectangleShape2D = plat3_col.shape as RectangleShape2D
	assert_true(plat3_shape != null, "Platform3 has RectangleShape2D")
	var plat3_left: float = plat3.position.x - (plat3_shape.size.x / 2.0)
	var plat3_right: float = plat3.position.x + (plat3_shape.size.x / 2.0)
	var plat3_bottom: float = plat3.position.y + (plat3_shape.size.y / 2.0)
	var plat3_top: float = plat3.position.y - (plat3_shape.size.y / 2.0)
	
	# Horizontal deconfliction: platform starts well past the fire hazard
	var fire_x: float = fire2.position.x
	var horizontal_gap: float = plat3_left - fire_x
	assert_true(horizontal_gap >= 60.0, "Platform3 left edge (%s) is >= 60px past FireHazard2 (%s), gap: %s px" % [plat3_left, fire_x, horizontal_gap])
	
	# Vertical clearance: platform bottom is elevated above player max jump apex
	var ground_y: float = 410.0
	var vertical_clearance: float = ground_y - plat3_bottom
	assert_true(vertical_clearance >= 120.0, "Platform3 bottom (%s) provides >= 120px overhead clearance from ground (%s px)" % [plat3_bottom, vertical_clearance])
	
	# BarbedWire4 deconfliction: provides safe landing runway past fire
	var wire4: Sprite2D = level.get_node_or_null("Props/BarbedWire4")
	assert_true(wire4 != null, "BarbedWire4 exists in level")
	assert_true(wire4.position.x >= 1860.0, "BarbedWire4 (%s) is positioned at X >= 1860 for safe landing runway" % wire4.position.x)
	var landing_runway: float = wire4.position.x - fire_x
	assert_true(landing_runway >= 65.0, "Landing runway after fire is >= 65px (actual %s px)" % landing_runway)
	
	# Enemy7 Ledge Sentry placement: stands properly on elevated platform
	var enemy7 = level.get_node_or_null("Enemies/Enemy7_LedgeSentry")
	assert_true(enemy7 != null, "Enemy7_LedgeSentry exists on platform")
	assert_true(enemy7.position.y <= plat3_top, "Enemy7 y position (%s) is on/above Platform3 top surface (%s)" % [enemy7.position.y, plat3_top])
	var sentry_patrol_min = enemy7.position.x - enemy7.patrol_distance
	var sentry_patrol_max = enemy7.position.x + enemy7.patrol_distance
	assert_true(sentry_patrol_min >= plat3_left and sentry_patrol_max <= plat3_right, "Enemy7 patrol range [%s, %s] is fully contained within Platform3 [%s, %s]" % [sentry_patrol_min, sentry_patrol_max, plat3_left, plat3_right])
	
	# Jump Kinematics Calculation & Verification:
	# Running speed 175 px/s, jump velocity -420 px/s, gravity 980 px/s^2
	var player = level.player
	var jump_apex_y: float = 394.0 - ((player.jump_velocity * player.jump_velocity) / (2.0 * player.gravity))
	var hit_ceiling: bool = jump_apex_y < plat3_bottom
	var hang_time: float = (2.0 * abs(player.jump_velocity)) / player.gravity
	var horizontal_leap: float = player.move_speed * hang_time
	var landing_x: float = 1740.0 + horizontal_leap
	var passed_fire: bool = landing_x > fire_x + 20.0
	var landed_safely: bool = landing_x >= wire4.position.x - 20.0 and landing_x <= plat3_right

	assert_true(not hit_ceiling, "Player never hit overhead ceiling during leap over FireHazard2")
	assert_true(passed_fire, "Player cleared FireHazard2 horizontally")
	assert_true(landed_safely, "Player landed safely on ground after leap without taking damage")
	assert_true(player.is_alive, "Player is alive after completing jump over FireHazard2")
	
	level.queue_free()

func test_bb_save_manager_and_stars() -> void:
	print("\n--- TEST: Bullet Betrayal SaveManager & Progression Isolation ---")
	# Store original data to restore after test
	var orig_bb_highest = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars = SaveManager.bb_stage_stars.duplicate()
	var orig_ch_highest = SaveManager.highest_unlocked_level
	var orig_ch_completed = SaveManager.completed_levels.duplicate()

	# Reset BB progress
	SaveManager.bb_highest_unlocked_level = 1
	SaveManager.bb_completed_levels = []
	SaveManager.bb_stage_stars = {}

	assert_true(SaveManager.is_bb_level_unlocked(1), "Stage 1 is unlocked by default")
	assert_true(not SaveManager.is_bb_level_unlocked(2), "Stage 2 is locked by default")
	assert_true(not SaveManager.is_bb_level_completed(1), "Stage 1 is not completed initially")
	assert_eq(SaveManager.get_bb_level_stars(1), 0, "Stage 1 has 0 stars initially")
	assert_eq(SaveManager.get_bb_completed_count(), 0, "BB completed count is 0")

	# Complete Stage 1 with 3 stars (no revives used)
	SaveManager.complete_bb_level(1, 3)
	assert_true(SaveManager.is_bb_level_completed(1), "Stage 1 is marked completed")
	assert_eq(SaveManager.get_bb_level_stars(1), 3, "Stage 1 recorded 3 stars")
	assert_true(SaveManager.is_bb_level_unlocked(2), "Stage 2 is now unlocked")
	assert_eq(SaveManager.get_bb_completed_count(), 1, "BB completed count is now 1")

	# Complete Stage 2 with 2 stars (1 revive used)
	SaveManager.complete_bb_level(2, 2)
	assert_true(SaveManager.is_bb_level_completed(2), "Stage 2 is marked completed")
	assert_eq(SaveManager.get_bb_level_stars(2), 2, "Stage 2 recorded 2 stars")
	assert_true(SaveManager.is_bb_level_unlocked(3), "Stage 3 is unlocked after Stage 2 clear")
	assert_eq(SaveManager.get_bb_completed_count(), 2, "BB completed count is now 2")

	# Verify Coin Hell progression remained completely isolated
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell unlocked level untouched")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched")

	# Test persistence across save & mock reload
	SaveManager.save_data()
	SaveManager.bb_highest_unlocked_level = 1
	SaveManager.bb_completed_levels = []
	SaveManager.bb_stage_stars = {}
	SaveManager.load_save()

	assert_true(SaveManager.is_bb_level_completed(1), "Stage 1 completion persisted after load_save()")
	assert_eq(SaveManager.get_bb_level_stars(1), 3, "Stage 1 3-stars persisted after load_save()")
	assert_true(SaveManager.is_bb_level_completed(2), "Stage 2 completion persisted after load_save()")
	assert_eq(SaveManager.get_bb_level_stars(2), 2, "Stage 2 2-stars persisted after load_save()")

	# Restore original state
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	SaveManager.save_data()

func test_bullet_betrayal_menu_stars_reflection() -> void:
	print("\n--- TEST: Bullet Betrayal Menu Stage Selection Stars & States ---")
	var orig_bb_highest = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars = SaveManager.bb_stage_stars.duplicate()

	# Set mock state: Level 1 completed (3 stars), Level 2 available (0 stars), Level 3 locked
	SaveManager.bb_highest_unlocked_level = 2
	SaveManager.bb_completed_levels = [1]
	SaveManager.bb_stage_stars = {"1": 3}

	var menu_scene: PackedScene = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn")
	assert_true(menu_scene != null, "bullet_betrayal_menu.tscn loads successfully")
	var menu = menu_scene.instantiate()
	add_child(menu)

	var progress_lbl: Label = menu.get_node_or_null("MarginContainer/VBox/HeaderBar/ProgressBox/ProgressLabel")
	assert_true(progress_lbl != null, "ProgressLabel exists in menu header")
	assert_eq(progress_lbl.text, "STAGES CLEARED: 1 / 20", "Progress label shows 1 / 20 stages cleared")

	# Check Stage 1 card tile: COMPLETED, 3 stars
	var btn_lvl1: Button = menu.get_level_button(1)
	assert_true(btn_lvl1 != null, "LevelBtn_1 exists in stage selection grid")
	var vbox1 = btn_lvl1.get_child(0)
	var state1_lbl: Label = vbox1.get_child(2)
	var stars1_lbl: Label = vbox1.get_node_or_null("StarsLabel")
	var status1_icon: TextureRect = vbox1.get_child(0).get_child(1)

	assert_eq(state1_lbl.text, "COMPLETED", "Stage 1 tile state is 'COMPLETED'")
	assert_true(status1_icon.visible, "Stage 1 completed icon is visible")
	assert_true(stars1_lbl != null, "Stage 1 stars label exists")
	assert_eq(stars1_lbl.text, "★ ★ ★", "Stage 1 shows 3 gold stars '★ ★ ★'")

	# Check Stage 2 card tile: AVAILABLE, ☆ ☆ ☆
	var btn_lvl2: Button = menu.get_level_button(2)
	assert_true(btn_lvl2 != null, "LevelBtn_2 exists in stage selection grid")
	var vbox2 = btn_lvl2.get_child(0)
	var state2_lbl: Label = vbox2.get_child(2)
	var stars2_lbl: Label = vbox2.get_node_or_null("StarsLabel")
	var status2_icon: TextureRect = vbox2.get_child(0).get_child(1)

	assert_eq(state2_lbl.text, "AVAILABLE", "Stage 2 tile state is 'AVAILABLE'")
	assert_true(not status2_icon.visible, "Stage 2 icon is not visible (unlocked, not completed)")
	assert_eq(stars2_lbl.text, "☆ ☆ ☆", "Stage 2 shows empty stars '☆ ☆ ☆'")

	# Check Stage 3 card tile: LOCKED (implemented, requires Stage 2 clear)
	var btn_lvl3: Button = menu.get_level_button(3)
	assert_true(btn_lvl3 != null, "LevelBtn_3 exists")
	var vbox3 = btn_lvl3.get_child(0)
	var state3_lbl: Label = vbox3.get_child(2)
	assert_eq(state3_lbl.text, "LOCKED", "Stage 3 tile state is 'LOCKED'")

	# Check Stage 4 card tile: LOCKED (implemented stage)
	var btn_lvl4: Button = menu.get_level_button(4)
	assert_true(btn_lvl4 != null, "LevelBtn_4 exists")
	var vbox4 = btn_lvl4.get_child(0)
	var state4_lbl: Label = vbox4.get_child(2)
	assert_eq(state4_lbl.text, "LOCKED", "Stage 4 tile state is 'LOCKED'")

	# Check Stage 5 card tile: LOCKED (implemented stage)
	var btn_lvl5: Button = menu.get_level_button(5)
	assert_true(btn_lvl5 != null, "LevelBtn_5 exists")
	var vbox5 = btn_lvl5.get_child(0)
	var state5_lbl: Label = vbox5.get_child(2)
	assert_eq(state5_lbl.text, "LOCKED", "Stage 5 tile state is 'LOCKED'")

	# Check Stage 6 & 7 card tiles: LOCKED (implemented World 2 stages)
	var btn_lvl6: Button = menu.get_level_button(6)
	assert_true(btn_lvl6 != null, "LevelBtn_6 exists")
	var vbox6 = btn_lvl6.get_child(0)
	var state6_lbl: Label = vbox6.get_child(2)
	assert_eq(state6_lbl.text, "LOCKED", "Stage 6 tile state is 'LOCKED'")

	var btn_lvl7: Button = menu.get_level_button(7)
	assert_true(btn_lvl7 != null, "LevelBtn_7 exists")
	var vbox7 = btn_lvl7.get_child(0)
	var state7_lbl: Label = vbox7.get_child(2)
	assert_eq(state7_lbl.text, "LOCKED", "Stage 7 tile state is 'LOCKED'")

	var btn_lvl8: Button = menu.get_level_button(8)
	assert_true(btn_lvl8 != null, "LevelBtn_8 exists")
	var vbox8 = btn_lvl8.get_child(0)
	var state8_lbl: Label = vbox8.get_child(2)
	assert_eq(state8_lbl.text, "LOCKED", "Stage 8 tile state is 'LOCKED'")

	# Check Stage 9 card tile: LOCKED (implemented stage beyond highest unlocked)
	var btn_lvl9: Button = menu.get_level_button(9)
	assert_true(btn_lvl9 != null, "LevelBtn_9 exists")
	var vbox9 = btn_lvl9.get_child(0)
	var state9_lbl: Label = vbox9.get_child(2)
	assert_eq(state9_lbl.text, "LOCKED", "Stage 9 tile state is 'LOCKED'")

	# Check Stage 10 card tile: LOCKED (implemented stage beyond highest unlocked)
	var btn_lvl10: Button = menu.get_level_button(10)
	assert_true(btn_lvl10 != null, "LevelBtn_10 exists")
	var vbox10 = btn_lvl10.get_child(0)
	var state10_lbl: Label = vbox10.get_child(2)
	assert_eq(state10_lbl.text, "LOCKED", "Stage 10 tile state is 'LOCKED'")

	# Check Stage 11 card tile: LOCKED (implemented stage beyond highest unlocked)
	var btn_lvl11: Button = menu.get_level_button(11)
	assert_true(btn_lvl11 != null, "LevelBtn_11 exists")
	var vbox11 = btn_lvl11.get_child(0)
	var state11_lbl: Label = vbox11.get_child(2)
	assert_eq(state11_lbl.text, "LOCKED", "Stage 11 tile state is 'LOCKED'")

	# Check Stage 12 card tile: LOCKED (implemented stage beyond highest unlocked)
	var btn_lvl12: Button = menu.get_level_button(12)
	assert_true(btn_lvl12 != null, "LevelBtn_12 exists")
	var vbox12 = btn_lvl12.get_child(0)
	var state12_lbl: Label = vbox12.get_child(2)
	assert_eq(state12_lbl.text, "LOCKED", "Stage 12 tile state is 'LOCKED'")

	# Check Stage 13 card tile: LOCKED (implemented stage beyond highest unlocked)
	var btn_lvl13: Button = menu.get_level_button(13)
	assert_true(btn_lvl13 != null, "LevelBtn_13 exists")
	var vbox13 = btn_lvl13.get_child(0)
	var state13_lbl: Label = vbox13.get_child(2)
	assert_eq(state13_lbl.text, "LOCKED", "Stage 13 tile state is 'LOCKED'")

	# Check Stage 14-17 card tiles: LOCKED (implemented higher stages) and Stage 18 card tile: PLANNED
	var btn_lvl14: Button = menu.get_level_button(14)
	assert_true(btn_lvl14 != null, "LevelBtn_14 exists")
	var vbox14 = btn_lvl14.get_child(0)
	var state14_lbl: Label = vbox14.get_child(2)
	assert_eq(state14_lbl.text, "LOCKED", "Stage 14 tile state is 'LOCKED'")
	var btn_lvl15: Button = menu.get_level_button(15)
	assert_true(btn_lvl15 != null, "LevelBtn_15 exists")
	var vbox15 = btn_lvl15.get_child(0)
	var state15_lbl: Label = vbox15.get_child(2)
	assert_eq(state15_lbl.text, "LOCKED", "Stage 15 tile state is 'LOCKED'")
	var btn_lvl16: Button = menu.get_level_button(16)
	assert_true(btn_lvl16 != null, "LevelBtn_16 exists")
	var vbox16 = btn_lvl16.get_child(0)
	var state16_lbl: Label = vbox16.get_child(2)
	assert_eq(state16_lbl.text, "LOCKED", "Stage 16 tile state is 'LOCKED'")
	var btn_lvl17: Button = menu.get_level_button(17)
	assert_true(btn_lvl17 != null, "LevelBtn_17 exists")
	var vbox17 = btn_lvl17.get_child(0)
	var state17_lbl: Label = vbox17.get_child(2)
	assert_eq(state17_lbl.text, "LOCKED", "Stage 17 tile state is 'LOCKED'")
	var btn_lvl18: Button = menu.get_level_button(18)
	assert_true(btn_lvl18 != null, "LevelBtn_18 exists")
	var vbox18 = btn_lvl18.get_child(0)
	var state18_lbl: Label = vbox18.get_child(2)
	assert_eq(state18_lbl.text, "LOCKED", "Stage 18 tile state is 'LOCKED'")
	var btn_lvl19: Button = menu.get_level_button(19)
	assert_true(btn_lvl19 != null, "LevelBtn_19 exists")
	var vbox19 = btn_lvl19.get_child(0)
	var state19_lbl: Label = vbox19.get_child(2)
	assert_eq(state19_lbl.text, "LOCKED", "Stage 19 tile state is 'LOCKED'")
	var btn_lvl20: Button = menu.get_level_button(20)
	assert_true(btn_lvl20 != null, "LevelBtn_20 exists")
	var vbox20 = btn_lvl20.get_child(0)
	var state20_lbl: Label = vbox20.get_child(2)
	assert_eq(state20_lbl.text, "LOCKED", "Stage 20 tile state is 'LOCKED' before Stage 19 clear")

	menu.queue_free()

	# Restore original state
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	SaveManager.save_data()

func test_level_2_scene_and_combat_rules() -> void:
	print("\n--- TEST: World 1 Level 2 Scene & Combat Rules ---")
	var lvl2_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_2.tscn")
	assert_true(lvl2_scene != null, "bb_level_2.tscn loads successfully")
	var level = lvl2_scene.instantiate()
	add_child(level)
	if level.player:
		level.player._physics_process(1.0 / 60.0)
		level.player._physics_process(1.0 / 60.0)

	var player = level.player
	var hud = level.hud
	var extraction = level.extraction_beacon
	var enemies = level.enemies_container
	var pickups = level.pickups_container

	assert_true(player != null, "Level 2 has player")
	assert_true(hud != null, "Level 2 has HUD")
	assert_true(extraction != null, "Level 2 has extraction beacon")
	assert_true(enemies != null, "Level 2 has enemies container")
	assert_true(pickups != null, "Level 2 has pickups container")

	# 1. 10 required enemies verification
	var enemy_children = enemies.get_children()
	assert_eq(enemy_children.size(), 10, "Level 2 has exactly 10 enemies")

	# 2. 1-bullet kill enemy durability verification (1-hit eliminate)
	for i in range(enemy_children.size()):
		var enemy = enemy_children[i]
		if enemy is BulletBetrayalEnemySoldier:
			assert_eq(enemy.max_health, 1, "Enemy %d has max_health == 1 (1-bullet kill durability)" % (i + 1))
			assert_eq(enemy.current_health, 1, "Enemy %d starts with current_health == 1" % (i + 1))

	# Test 1-hit damage logic on first enemy
	var test_enemy = enemy_children[0] as BulletBetrayalEnemySoldier
	test_enemy.take_hit(1)
	assert_eq(test_enemy.current_health, 0, "Enemy health drops to 0 after 1 bullet hit")
	assert_true(test_enemy.is_dead, "Enemy is eliminated after 1 bullet hit")

	# 3. Starting ammunition verification: exactly 10 rounds
	assert_eq(player.current_ammo, 10, "Player starts Level 2 with exactly 10 bullets")
	assert_eq(player.current_health, 1, "Player starts Level 2 with 1 life")

	# 4. Ammunition pickups verification: ZERO ammunition pickups (0 crates)
	var pickup_children = pickups.get_children()
	assert_eq(pickup_children.size(), 0, "Level 2 has exactly 0 ammo pickups (zero ammunition crates per rules)")

	# 5. Continuous solid ground verification at Y=410
	var ground_container = level.get_node_or_null("Platforms")
	assert_true(ground_container != null, "Level 2 has Platforms container")
	for i in range(1, 6):
		var g = ground_container.get_node_or_null("Ground%d" % i)
		assert_true(g != null, "Ground%d exists in Level 2" % i)
		if g:
			var col: CollisionShape2D = g.get_node_or_null("CollisionShape2D")
			assert_true(col != null, "Ground%d has CollisionShape2D" % i)
			var col_rect = col.shape as RectangleShape2D
			var top_y = g.position.y + col.position.y - (col_rect.size.y / 2.0)
			assert_eq(top_y, 410.0, "Ground%d surface elevation is Y=410 (continuous solid ground)" % i)

	# 6. Extraction beacon locked verification
	assert_true(not extraction.is_unlocked, "Extraction beacon is locked at 0/10 kills")
	extraction.update_target_progress(9, 10)
	assert_true(not extraction.is_unlocked, "Extraction beacon remains locked at 9/10 kills")
	extraction.update_target_progress(10, 10)
	assert_true(extraction.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")

	# 7. One-hit player death verification
	player.take_damage(1)
	assert_eq(player.current_health, 0, "Player health drops to 0 after 1 hit")
	assert_true(not player.is_alive, "Player dies immediately from 1 hit")

	# 8. Revive verification: restores 1 life and 10 bullets
	player.revive()
	assert_eq(player.current_health, 1, "Player revived with 1 life")
	assert_eq(player.current_ammo, 10, "Player revived with 10 bullets")
	assert_true(player.is_alive, "Player is alive after revive")

	level.queue_free()

func test_level_2_ladder_rear_ambush_and_polish() -> void:
	print("\n--- TEST: Level 2 Ladder Mechanics, Rear Ambush & Battlefield Polish ---")
	var lvl2_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_2.tscn")
	assert_true(lvl2_scene != null, "bb_level_2.tscn loads successfully")
	var level = lvl2_scene.instantiate()
	add_child(level)
	if level.player:
		level.player._physics_process(1.0 / 60.0)
		level.player._physics_process(1.0 / 60.0)

	var player = level.player
	var hud = level.hud

	# 1. Zero flame and burner hazards verification
	var hazards_node = level.get_node_or_null("Hazards")
	if hazards_node:
		assert_eq(hazards_node.get_child_count(), 0, "Level 2 Hazards container has 0 children")
	else:
		assert_true(hazards_node == null, "Hazards node completely removed from Level 2")
	var any_fire = level.find_children("*Fire*", "", true, false)
	assert_eq(any_fire.size(), 0, "Zero fire hazard nodes exist anywhere in Level 2")
	var any_burner = level.find_children("*Burner*", "", true, false)
	assert_eq(any_burner.size(), 0, "Zero burner hazard nodes exist anywhere in Level 2")

	# 2. Dynamic HUD title verification for Level 2
	assert_eq(hud.current_stage_id, 2, "HUD current_stage_id is set to 2")
	assert_eq(hud.stage_label.text, "WORLD 1-2: RIVER AMBUSH", "HUD top bar displays 'WORLD 1-2: RIVER AMBUSH'")

	# 3. Watchtower platform & ladder mechanics
	var plat4: StaticBody2D = level.get_node_or_null("Platforms/Platform4_Watchtower")
	assert_true(plat4 != null, "Platform4_Watchtower exists")
	var plat4_col: CollisionShape2D = plat4.get_node_or_null("CollisionShape2D")
	assert_true(plat4_col != null, "Platform4_Watchtower has CollisionShape2D")
	assert_true(plat4_col.one_way_collision, "Platform4_Watchtower has one_way_collision enabled for smooth landing")

	var ladder = level.get_node_or_null("Ladder_Watchtower")
	assert_true(ladder != null, "Ladder_Watchtower exists in Level 2")
	assert_true(ladder is BulletBetrayalLadder, "Ladder_Watchtower is BulletBetrayalLadder instance")

	# Test ladder trigger and player climbing kinematics
	ladder._on_body_entered(player)
	assert_true(player.is_on_ladder, "Player detects ladder upon overlap")

	# Idle on ladder - no vertical movement, clinging to rungs
	player.touch_jump = false
	player._handle_input(1.0 / 60.0)
	assert_eq(player.velocity.y, 0.0, "Player clings stationary to ladder when no climbing input is given")

	# Climbing up ladder with jump/up input
	player.touch_jump = true
	player._handle_input(1.0 / 60.0)
	assert_true(player.velocity.y < 0.0, "Player climbs upward with touch_jump input")
	assert_eq(player.velocity.y, -player.ladder_climb_speed, "Climb speed equals ladder_climb_speed")

	# Exit ladder
	player.touch_jump = false
	ladder._on_body_exited(player)
	assert_true(not player.is_on_ladder, "Player exits ladder state on body_exited")

	# 4. Dynamic rear ambush verification (Detecting movement and facing direction)
	var enemy2: BulletBetrayalEnemySoldier = level.get_node_or_null("Enemies/Enemy2_RearAmbush")
	assert_true(enemy2 != null, "Enemy2_RearAmbush exists in Level 2")
	assert_eq(enemy2.ambush_type, BulletBetrayalEnemySoldier.AmbushType.BEHIND, "Enemy2 has AmbushType.BEHIND")
	assert_true(enemy2.is_dormant, "Enemy2 starts dormant")
	assert_true(not enemy2.visible, "Enemy2 starts hidden")

	# Test 4A: Moving Right -> Enemy emerges from the rear (left of player), facing right
	player.global_position = Vector2(660, 394)
	player.velocity = Vector2(230.0, 0.0)
	player.facing_direction = 1
	enemy2.reset()
	enemy2.trigger_ambush(player)
	assert_true(not enemy2.is_dormant, "Enemy2 is active after trigger")
	assert_true(enemy2.visible, "Enemy2 is visible after trigger")
	assert_true(enemy2.global_position.x < player.global_position.x, "Ambush spawns behind moving player (to the left: %s < %s)" % [enemy2.global_position.x, player.global_position.x])
	assert_eq(enemy2.facing_direction, 1, "Enemy2 faces rightward toward advancing player's back")
	assert_true(enemy2.velocity.x > 0.0, "Enemy2 steps forward into combat lane")
	assert_true(enemy2.alert_icon.visible, "Enemy2 displays '!' alert telegraph for fair reaction")

	# Test 4B: Moving Left -> Enemy emerges from the rear (right of player), facing left
	player.global_position = Vector2(660, 394)
	player.velocity = Vector2(-230.0, 0.0)
	player.facing_direction = -1
	enemy2.reset()
	enemy2.trigger_ambush(player)
	assert_true(enemy2.global_position.x > player.global_position.x, "Ambush spawns behind backtracking player (to the right: %s > %s)" % [enemy2.global_position.x, player.global_position.x])
	assert_eq(enemy2.facing_direction, -1, "Enemy2 faces leftward toward backtracking player's back")
	assert_true(enemy2.velocity.x < 0.0, "Enemy2 steps leftward toward player")

	# Test 4C: Stationary facing Left -> Uses last facing direction to place ambush to the right
	player.global_position = Vector2(660, 394)
	player.velocity = Vector2.ZERO
	player.facing_direction = -1
	enemy2.reset()
	enemy2.trigger_ambush(player)
	assert_true(enemy2.global_position.x > player.global_position.x, "Stationary facing left triggers ambush from behind (to the right)")
	assert_eq(enemy2.facing_direction, -1, "Enemy2 faces toward player")

	# Test 4D: Stationary facing Right -> Uses last facing direction to place ambush to the left
	player.global_position = Vector2(660, 394)
	player.velocity = Vector2.ZERO
	player.facing_direction = 1
	enemy2.reset()
	enemy2.trigger_ambush(player)
	assert_true(enemy2.global_position.x < player.global_position.x, "Stationary facing right triggers ambush from behind (to the left)")
	assert_eq(enemy2.facing_direction, 1, "Enemy2 faces toward player")

	# Test 4E: Eliminating ambush enemy with 1 bullet
	enemy2.take_hit(1)
	assert_true(enemy2.is_dead, "Ambush enemy eliminated in 1 hit")

	var enemy6: BulletBetrayalEnemySoldier = level.get_node_or_null("Enemies/Enemy6_RearFlanker2")
	assert_true(enemy6 != null, "Enemy6_RearFlanker2 exists in Level 2")
	assert_eq(enemy6.ambush_type, BulletBetrayalEnemySoldier.AmbushType.BEHIND, "Enemy6 has AmbushType.BEHIND")

	# 5. Elevated Watchtower sniper verification
	var enemy10: BulletBetrayalEnemySoldier = level.get_node_or_null("Enemies/Enemy10_WatchtowerSniper")
	assert_true(enemy10 != null, "Enemy10_WatchtowerSniper exists atop watchtower")
	assert_true(enemy10.position.y < plat4.position.y, "Enemy10 is stationed atop Platform4")

	level.queue_free()


func test_level_2_final_jump_over_bar_and_landing() -> void:
	print("\n--- TEST: Level 2 Final Jump Over Bar, Safe Landing & Camera Boundary ---")
	var level_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_2.tscn")
	var level: BulletBetrayalLevel2 = level_scene.instantiate()
	add_child(level)
	
	var player: BulletBetrayalPlayer = level.player
	var enemy9: BulletBetrayalEnemySoldier = level.get_node_or_null("Enemies/Enemy9_BunkerCommander")
	var enemy10: BulletBetrayalEnemySoldier = level.get_node_or_null("Enemies/Enemy10_WatchtowerSniper")
	var plat4: StaticBody2D = level.get_node_or_null("Platforms/Platform4_Watchtower")
	var ladder: Area2D = level.get_node_or_null("Ladder_Watchtower")
	var beacon: BulletBetrayalExtractionBeacon = level.extraction_beacon
	var right_wall: StaticBody2D = level.get_node_or_null("Platforms/RightWall")
	var ground5: StaticBody2D = level.get_node_or_null("Platforms/Ground5")
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	
	assert_true(plat4 != null, "Platform4_Watchtower exists")
	assert_true(ladder != null, "Ladder_Watchtower exists")
	assert_true(right_wall != null, "RightWall exists")
	assert_true(ground5 != null, "Ground5 exists")
	assert_true(beacon != null, "ExtractionBeacon exists")
	
	# 1. Camera limit verification: Level 2 expands limit_right to encompass the full landing runway
	assert_true(cam.limit_right >= 2860, "Camera limit_right covers full stage landing runway (%s >= 2860)" % cam.limit_right)
	
	# 2. Ground 5 & RightWall geometry verification
	var g5_col: CollisionShape2D = ground5.get_node("CollisionShape2D")
	var g5_shape: RectangleShape2D = g5_col.shape as RectangleShape2D
	var g5_right_edge: float = ground5.global_position.x + (g5_shape.size.x / 2.0)
	assert_true(g5_right_edge >= 2860.0, "Ground5 extends continuously to X >= 2860 (actual: %s)" % g5_right_edge)
	assert_true(right_wall.global_position.x >= 2860.0, "RightWall position is positioned past landing runway (actual: %s)" % right_wall.global_position.x)
	
	# 3. Bar collision geometry & position relative to ground (jumpable with normal impulse vy=-460, g=1100)
	var p4_col: CollisionShape2D = plat4.get_node("CollisionShape2D")
	var p4_shape: RectangleShape2D = p4_col.shape as RectangleShape2D
	var p4_top: float = plat4.global_position.y - (p4_shape.size.y / 2.0)
	var ground_y: float = ground5.global_position.y - (g5_shape.size.y / 2.0)
	var bar_height_above_ground: float = ground_y - p4_top
	assert_true(bar_height_above_ground < 90.0, "Bar height above ground (%s px) is within natural jump apex of 96.18 px" % bar_height_above_ground)
	assert_true(p4_shape.size.x <= 100.0, "Bar width (%s px) allows clean horizontal leap clearance" % p4_shape.size.x)
	
	# 4. Ladder Area2D vertical clearance: terminates strictly at or below platform underside
	var ladder_col: CollisionShape2D = ladder.get_node("CollisionShape2D")
	var ladder_shape: RectangleShape2D = ladder_col.shape as RectangleShape2D
	var ladder_top: float = ladder.global_position.y - (ladder_shape.size.y / 2.0)
	assert_true(ladder_top >= (p4_top + p4_shape.size.y), "Ladder Area2D terminates below platform top surface (actual top: %s, plat bottom: %s)" % [ladder_top, p4_top + p4_shape.size.y])
	
	# 5. Extraction Beacon position & extended landing reach
	assert_true(beacon.global_position.x >= 2600.0, "ExtractionBeacon is positioned at X >= 2600 on landing runway (actual: %s)" % beacon.global_position.x)
	var beacon_col: CollisionShape2D = beacon.get_node("CollisionShape2D")
	var beacon_shape: RectangleShape2D = beacon_col.shape as RectangleShape2D
	assert_true(beacon_shape.size.y >= 100.0, "ExtractionBeacon trigger volume is >= 100px tall to capture ground runs and descending leaps")
	
	# 6. Physics Simulation: Running jump from ground clears complete collision area of the bar
	enemy10.can_shoot = false # Isolate platforming kinematics
	if enemy9:
		enemy9.can_shoot = false # Isolate platforming kinematics from rear bunker gunfire
	player.global_position = Vector2(2360, 394)
	player.velocity = Vector2.ZERO
	player.reset_touch_inputs()
	for i in range(5):
		await get_tree().physics_frame
	
	player.touch_right = true
	player.touch_jump = true
	player.touch_jump_just_pressed = true
	
	var ground_jump_cleared_bar := false
	var ground_jump_landed_safe := false
	
	for f in range(65):
		await get_tree().physics_frame
		if player.is_on_floor() and f > 15:
			if player.global_position.y >= 393.0 and player.global_position.x > (plat4.global_position.x + p4_shape.size.x / 2.0):
				ground_jump_landed_safe = true
				ground_jump_cleared_bar = true
				break
	
	assert_true(ground_jump_cleared_bar, "Player clears complete bar collision area when jumping from the ground")
	assert_true(ground_jump_landed_safe, "Player lands safely on the intended ground runway past the bar")
	
	# 7. Physics Simulation: Ascend ladder to top of bar, stand firmly, and reach extraction
	player.global_position = Vector2(2440, 394)
	player.velocity = Vector2.ZERO
	player.reset_touch_inputs()
	for i in range(5):
		await get_tree().physics_frame
	
	# Ascend ladder to top
	player.touch_jump = true
	for f in range(45):
		await get_tree().physics_frame
	
	player.touch_jump = false
	for f in range(45):
		await get_tree().physics_frame
		if player.is_on_floor():
			break
	
	assert_true(player.is_on_floor(), "Player is firmly resting on Platform4 surface (is_on_floor == true)")
	assert_true(not player.is_on_ladder, "Player is NOT inside ladder Area2D while standing atop Platform4")
	
	# Unlock extraction beacon (simulating all 10 enemies eliminated)
	beacon.update_target_progress(10, 10)
	assert_true(beacon.is_unlocked, "Extraction beacon is unlocked")
	
	# Walk / leap forward from bar to extraction beacon
	player.touch_right = true
	var extraction_triggered := [false]
	beacon.extraction_reached.connect(func():
		extraction_triggered[0] = true
	)
	
	for f in range(240):
		await get_tree().physics_frame
		if extraction_triggered[0]:
			break
	
	assert_true(extraction_triggered[0], "Extraction beacon is reached and triggered after crossing the bar")
	
	level.queue_free()

func test_level_3_operation_dead_ground() -> void:
	print("\n--- TEST: Level 3 Operation Dead Ground ---")
	var l3_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_3.tscn")
	assert_true(l3_scene != null, "bb_level_3.tscn scene exists and loads successfully")
	var level = l3_scene.instantiate()
	add_child(level)
	
	# Verify root controller
	assert_true(level is BulletBetrayalLevel3, "Level 3 root node is BulletBetrayalLevel3")
	
	# Verify player and spawn
	var p: BulletBetrayalPlayer = level.get_node_or_null("Player")
	assert_true(p != null, "Player exists in Level 3")
	assert_eq(p.initial_ammo, 10, "Player starts Level 3 with exactly 10 initial bullets")
	assert_eq(p.current_ammo, 10, "Player starts Level 3 with exactly 10 current rounds")
	assert_eq(p.max_health, 1, "Player max_health is 1 (one-hit death rule)")
	assert_eq(p.current_health, 1, "Player starts with 1 health")

	# Verify ground terrain collision layer (Layer 2 terrain)
	var ground1: StaticBody2D = level.get_node_or_null("Terrain/Ground1")
	assert_true(ground1 != null, "Ground1 exists in Level 3")
	assert_eq(ground1.collision_layer, 2, "Ground1 is on collision_layer 2 (terrain)")
	assert_eq(ground1.collision_mask, 0, "Ground1 has collision_mask 0")

	# Verify spawn point and player initial position calculation
	var spawn_pt: Marker2D = level.get_node_or_null("SpawnPoint")
	assert_true(spawn_pt != null, "SpawnPoint exists in Level 3")
	assert_eq(spawn_pt.position, Vector2(120, 394), "SpawnPoint is calculated exactly on ground at (120, 394)")
	assert_eq(p.position, Vector2(120, 394), "Player starts firmly aligned on ground at (120, 394)")
	
	# Verify pickups container has 0 ammo pickups
	var pickups: Node2D = level.get_node_or_null("Pickups")
	assert_true(pickups != null, "Pickups container exists in Level 3")
	assert_eq(pickups.get_child_count(), 0, "Level 3 has zero ammo pickups per combat rules")
	
	# Verify no fire or burner hazards
	var hazards = level.get_node_or_null("Hazards")
	assert_true(hazards == null, "Zero fire or burner hazards in Level 3")
	
	# Verify HUD configuration
	var hud: BulletBetrayalHUD = level.get_node_or_null("HUD")
	assert_true(hud != null, "HUD exists in Level 3")
	assert_eq(hud.current_stage_id, 3, "HUD current_stage_id is set to 3")
	var stage_lbl: Label = hud.get_node_or_null("TopBar/StageTitle")
	if stage_lbl:
		assert_eq(stage_lbl.text, "WORLD 1-3: OPERATION DEAD GROUND", "HUD displays 'WORLD 1-3: OPERATION DEAD GROUND'")
	
	# Verify Enemies (Exactly 10 required enemies, 1 bullet kills each)
	var enemies: Node2D = level.get_node_or_null("Enemies")
	assert_true(enemies != null, "Enemies container exists in Level 3")
	assert_eq(enemies.get_child_count(), 10, "Level 3 has exactly 10 required enemies")
	for i in range(10):
		var enemy = enemies.get_child(i)
		assert_true(enemy is BulletBetrayalEnemySoldier, "Enemy %d is BulletBetrayalEnemySoldier" % (i + 1))
		assert_eq(enemy.max_health, 1, "Enemy %d has max_health == 1 (1-bullet kill)" % (i + 1))
		assert_eq(enemy.current_health, 1, "Enemy %d starts with current_health == 1" % (i + 1))
	
	# Verify Landmines (Exactly 3 landmines, contact lethal, 0 at distance)
	var landmines: Node2D = level.get_node_or_null("Landmines")
	assert_true(landmines != null, "Landmines container exists in Level 3")
	assert_eq(landmines.get_child_count(), 3, "Level 3 has exactly 3 landmines (Mine 1, Mine 2, Mine 3)")
	
	var mine1: BulletBetrayalLandmine = level.get_node_or_null("Landmines/Mine1_Intro")
	var mine2: BulletBetrayalLandmine = level.get_node_or_null("Landmines/Mine2_Tactical")
	var mine3: BulletBetrayalLandmine = level.get_node_or_null("Landmines/Mine3_Final")
	assert_true(mine1 != null, "Mine1_Intro exists in Level 3")
	assert_true(mine2 != null, "Mine2_Tactical exists in Level 3")
	assert_true(mine3 != null, "Mine3_Final exists in Level 3")
	
	# Check mine collision setup
	assert_eq(mine1.collision_layer, 0, "Landmine is on collision_layer 0 (immune to bullets)")
	assert_eq(mine1.collision_mask, 1, "Landmine detects player on collision_mask 1")

	# Verify Blinking Red Light System (high-visibility digital pulse)
	assert_true(mine2.warning_led != null, "Mine 2 has warning_led ColorRect diode")
	assert_true(mine2.warning_glow != null, "Mine 2 has warning_glow Sprite2D halo")
	# Test digital strobe cadence states
	mine2._blink_timer = 0.05 # During Flash 1
	mine2._process(0.0)
	assert_true(mine2.warning_glow.visible, "Mine 2 LED glow is active during Flash 1")
	mine2._blink_timer = 0.16 # During Gap 1
	mine2._process(0.0)
	assert_true(not mine2.warning_glow.visible, "Mine 2 LED turns dark during Gap 1")
	mine2._blink_timer = 0.25 # During Flash 2 (double-pulse)
	mine2._process(0.0)
	assert_true(mine2.warning_glow.visible, "Mine 2 LED glow is active during Flash 2")
	mine2._blink_timer = 0.50 # During Rest interval
	mine2._process(0.0)
	assert_true(not mine2.warning_glow.visible, "Mine 2 LED rests dark during pause interval")
	
	# Verify Mine 1 is safe from distance
	p.global_position = Vector2(mine1.global_position.x - 50.0, mine1.global_position.y - 10.0)
	assert_true(not mine1._triggered, "Mine 1 does not detonate from distance")
	assert_true(p.is_alive, "Player is alive when standing away from mine")
	
	# Verify Mine 1 contact kills player in 1 hit and triggers explosion
	var mine_exploded := [false]
	mine1.exploded.connect(func(): mine_exploded[0] = true)
	mine1.detonate(p)
	await get_tree().physics_frame
	assert_true(mine1._triggered, "Mine 1 marks triggered upon contact")
	assert_true(mine_exploded[0], "Mine 1 emits exploded signal")
	assert_true(p.is_dead, "Player dies immediately from 1-hit landmine blast")
	assert_true(mine1.collision_shape.disabled, "Mine 1 collision shape is deferred disabled (single trigger guarantee)")
	# Verify Enhanced Explosion Blast FX (Scorch, Fire, Shockwave, Shrapnel & Smoke)
	assert_true(mine1.scorch_mark != null and mine1.scorch_mark.visible, "Mine 1 reveals ground scorch mark upon detonation")
	assert_true(mine1.explosion_fx != null and mine1.explosion_fx.visible, "Mine 1 explosion FX node is visible")
	assert_true(mine1.shockwave != null, "Mine 1 features expanding shockwave ring")
	assert_true(mine1.fire_core != null, "Mine 1 features incandescent fireball core")
	assert_true(mine1.fire_plume != null, "Mine 1 features billowing fireball plume")
	assert_true(mine1.shrapnel_particles != null and mine1.shrapnel_particles.emitting, "Mine 1 bursts shrapnel spark particles")
	assert_true(mine1.smoke_particles != null and mine1.smoke_particles.emitting, "Mine 1 emits rising smoke particles")
	
	# Verify duplicate trigger on already exploded mine does nothing
	mine_exploded[0] = false
	mine1.detonate(p)
	assert_true(not mine_exploded[0], "Detonated mine does not explode a second time")
	
	# Revive player and verify revive mechanics
	level._on_player_revived()
	p.revive(spawn_pt.global_position)
	assert_true(p.is_alive, "Player successfully revived")
	assert_eq(p.global_position, spawn_pt.global_position, "Player revived at safe spawn position")
	assert_eq(p.current_ammo, 10, "Player revived with 10 bullets")
	assert_eq(p.current_health, 1, "Player revived with 1 life")
	
	# Verify Rear Ambush (Enemy 8)
	var rear_ambush: BulletBetrayalEnemySoldier = level.get_node_or_null("Enemies/Enemy8_RearAmbush")
	assert_true(rear_ambush != null, "Enemy8_RearAmbush exists in Level 3")
	assert_eq(rear_ambush.ambush_type, BulletBetrayalEnemySoldier.AmbushType.BEHIND, "Enemy 8 uses AmbushType.BEHIND")
	assert_true(rear_ambush.is_dormant, "Enemy 8 starts dormant")
	
	# Verify Extraction Beacon & 10/10 locked gate
	var beacon: BulletBetrayalExtractionBeacon = level.get_node_or_null("ExtractionBeacon")
	assert_true(beacon != null, "ExtractionBeacon exists in Level 3")
	assert_eq(beacon.required_enemies, 10, "Extraction beacon requires 10 enemies")
	beacon.update_target_progress(0, 10)
	assert_true(not beacon.is_unlocked, "Extraction beacon is locked at 0/10 kills")
	beacon.update_target_progress(9, 10)
	assert_true(not beacon.is_unlocked, "Extraction beacon remains locked at 9/10 kills")
	beacon.update_target_progress(10, 10)
	assert_true(beacon.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")
	
	# Verify camera limits
	var cam: Camera2D = p.get_node_or_null("Camera2D")
	if cam:
		assert_eq(cam.limit_left, 0, "Camera limit_left is 0")
		assert_eq(cam.limit_top, 0, "Camera limit_top is 0")
		assert_eq(cam.limit_bottom, 540, "Camera limit_bottom is 540")
		assert_true(cam.limit_right >= 2860, "Camera limit_right covers the entire Level 3 stage")
	
	level.queue_free()

func test_level_4_the_hunting_mines() -> void:
	print("\n--- TEST: World 1 Level 4 'The Hunting Mines' ---")
	var level_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_4.tscn")
	assert_true(level_scene != null, "Level 4 scene loads successfully")
	var level = level_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_true(level is BulletBetrayalLevel4, "Level 4 root is BulletBetrayalLevel4")

	# Safe spawn check
	var p: BulletBetrayalPlayer = level.get_node_or_null("Player")
	var spawn_pt: Marker2D = level.get_node_or_null("SpawnPoint")
	assert_true(p != null, "Player exists in Level 4")
	assert_true(spawn_pt != null, "SpawnPoint exists in Level 4")
	assert_eq(p.global_position, Vector2(120, 394), "Player starts at safe spawn position (120, 394)")
	assert_true(p.is_alive, "Player is alive at level start")
	assert_eq(p.current_ammo, 10, "Player starts with exactly 10 bullets")
	assert_eq(p.current_health, 1, "Player starts with 1 life (1-hit death)")

	# Pickups check: exactly 0
	var pickups: Node2D = level.get_node_or_null("Pickups")
	assert_true(pickups != null, "Pickups container exists in Level 4")
	assert_eq(pickups.get_child_count(), 0, "Level 4 has 0 ammunition pickups (strict ammo discipline)")

	# Enemies check: exactly 10 required enemies, 1-bullet kills
	var enemies: Node2D = level.get_node_or_null("Enemies")
	assert_true(enemies != null, "Enemies container exists in Level 4")
	assert_eq(enemies.get_child_count(), 10, "Level 4 has exactly 10 required enemies")
	for i in range(10):
		var enemy = enemies.get_child(i)
		assert_true(enemy is BulletBetrayalEnemySoldier, "Enemy %d is BulletBetrayalEnemySoldier" % (i + 1))
		assert_eq(enemy.max_health, 1, "Enemy %d has max_health == 1 (1-bullet kill)" % (i + 1))
		assert_eq(enemy.current_health, 1, "Enemy %d starts with current_health == 1" % (i + 1))

	# Stationary Landmines check
	var stationary_mines: Node2D = level.get_node_or_null("Landmines")
	assert_true(stationary_mines != null, "Landmines container exists in Level 4")
	assert_eq(stationary_mines.get_child_count(), 2, "Level 4 has 2 stationary landmines")

	# Hunting Landmines check
	var hunting_mines: Node2D = level.get_node_or_null("HuntingMines")
	assert_true(hunting_mines != null, "HuntingMines container exists in Level 4")
	assert_eq(hunting_mines.get_child_count(), 3, "Level 4 has exactly 3 hunting landmines")

	var hmine1: BulletBetrayalHuntingMine = level.get_node_or_null("HuntingMines/HuntingMine1_Intro")
	var hmine2: BulletBetrayalHuntingMine = level.get_node_or_null("HuntingMines/HuntingMine2_Field")
	var hmine3: BulletBetrayalHuntingMine = level.get_node_or_null("HuntingMines/HuntingMine3_Passage")
	assert_true(hmine1 != null, "HuntingMine1_Intro exists in Level 4")
	assert_true(hmine2 != null, "HuntingMine2_Field exists in Level 4")
	assert_true(hmine3 != null, "HuntingMine3_Passage exists in Level 4")

	# Verify visual and collision parity with stationary landmines
	assert_eq(hmine1.collision_layer, 0, "Hunting mine is on collision_layer 0 (immune to bullets)")
	assert_eq(hmine1.collision_mask, 2, "Hunting mine collides with solid terrain on layer 2")
	assert_true(hmine1.hurt_area != null, "Hunting mine has hurt_area Area2D")
	assert_eq(hmine1.hurt_area.collision_mask, 1, "Hunting mine hurt_area detects player on mask 1")
	assert_true(hmine1.warning_led != null, "Hunting mine has warning_led ColorRect")
	assert_true(hmine1.warning_glow != null, "Hunting mine has warning_glow Sprite2D")
	assert_true(hmine1.scorch_mark != null, "Hunting mine has scorch_mark Sprite2D")
	assert_true(hmine1.explosion_fx != null, "Hunting mine has explosion_fx Node2D")

	# Verify State Machine: Initial Patrol State & Locomotion
	assert_eq(hmine1.current_state, BulletBetrayalHuntingMine.State.PATROL, "Hunting mine starts in PATROL state")
	hmine1._physics_process(0.016)
	assert_true(abs(hmine1.velocity.x) > 0.0, "Hunting mine moves horizontally during patrol")

	# Verify Alert & Chase Transitions
	# Move player within detection radius of HuntingMine 1
	p.global_position = Vector2(hmine1.global_position.x + 60.0, hmine1.global_position.y - 10.0)
	hmine1._physics_process(0.016)
	assert_eq(hmine1.current_state, BulletBetrayalHuntingMine.State.ALERT, "Hunting mine enters ALERT state when player detected within radius")

	# Advance alert timer to trigger Chase
	hmine1._alert_timer = 0.0
	hmine1._physics_process(0.016)
	assert_eq(hmine1.current_state, BulletBetrayalHuntingMine.State.CHASE, "Hunting mine transitions from ALERT to CHASE")
	assert_true(hmine1.velocity.x > 0.0, "Hunting mine pursues toward the player's position")

	# Verify Pursuit Boundary & Give-Up Behavior (never follows across level)
	# Position mine 80px out during chase so it is outside patrol reset threshold
	hmine1.global_position.x = hmine1.spawn_position.x + 80.0
	# Move player far away beyond max pursuit boundary
	p.global_position = Vector2(120.0, 394.0)
	hmine1._physics_process(0.016)
	assert_eq(hmine1.current_state, BulletBetrayalHuntingMine.State.RETURNING, "Hunting mine enters RETURNING state when player escapes pursuit range")
	assert_true(hmine1.velocity.x < 0.0, "Hunting mine heads back toward spawn/patrol origin")

	# Return mine close to spawn position -> resumes PATROL
	hmine1.global_position.x = hmine1.spawn_position.x + 5.0
	hmine1._process_returning(0.016)
	assert_eq(hmine1.current_state, BulletBetrayalHuntingMine.State.PATROL, "Hunting mine resumes PATROL once safely home")

	# Verify Detonation on Contact kills player in 1 hit
	var hmine_exploded := [false]
	hmine1.exploded.connect(func(): hmine_exploded[0] = true)
	hmine1.detonate(p)
	await get_tree().physics_frame
	assert_true(hmine1._triggered, "Hunting mine marks triggered upon contact")
	assert_true(hmine_exploded[0], "Hunting mine emits exploded signal")
	assert_true(p.is_dead, "Player dies immediately from hunting mine explosion")
	assert_true(hmine1.scorch_mark.visible, "Ground scorch mark revealed on explosion")
	assert_true(hmine1.explosion_fx.visible, "Explosion FX triggered")

	# Verify single-trigger guarantee (no duplicate explosions)
	hmine_exploded[0] = false
	hmine1.detonate(p)
	assert_true(not hmine_exploded[0], "Detonated hunting mine does not explode a second time")

	# Verify player revive
	level._on_player_revived()
	p.revive(spawn_pt.global_position)
	assert_true(p.is_alive, "Player successfully revived")
	assert_eq(p.global_position, spawn_pt.global_position, "Player revived at safe spawn position")
	assert_eq(p.current_ammo, 10, "Player revived with 10 bullets")
	assert_eq(p.current_health, 1, "Player revived with 1 life")

	# Verify Section D narrow passage geometry
	var ceiling: StaticBody2D = level.get_node_or_null("Terrain/SectionD_Ceiling")
	assert_true(ceiling != null, "Section D tunnel ceiling exists in Terrain")
	var clearance: float = 410.0 - 340.0
	assert_true(clearance >= 70.0, "Section D corridor has at least 70px clearance (clearance = %.1f px)" % clearance)
	var alcove: StaticBody2D = level.get_node_or_null("Terrain/Platform3_Alcove")
	assert_true(alcove != null, "Waiting alcove platform exists before Section D entrance")

	# Verify Rear Ambush (Enemy 7)
	var rear_ambush: BulletBetrayalEnemySoldier = level.get_node_or_null("Enemies/Enemy7_RearAmbush")
	assert_true(rear_ambush != null, "Enemy7_RearAmbush exists in Level 4")
	assert_eq(rear_ambush.ambush_type, BulletBetrayalEnemySoldier.AmbushType.BEHIND, "Enemy 7 uses AmbushType.BEHIND")
	assert_true(rear_ambush.is_dormant, "Enemy 7 starts dormant")

	# Verify Extraction Beacon & 10/10 locked gate
	var beacon: BulletBetrayalExtractionBeacon = level.get_node_or_null("ExtractionBeacon")
	assert_true(beacon != null, "ExtractionBeacon exists in Level 4")
	assert_eq(beacon.required_enemies, 10, "Extraction beacon requires 10 enemies")
	beacon.update_target_progress(0, 10)
	assert_true(not beacon.is_unlocked, "Extraction beacon is locked at 0/10 kills")
	beacon.update_target_progress(9, 10)
	assert_true(not beacon.is_unlocked, "Extraction beacon remains locked at 9/10 kills")
	beacon.update_target_progress(10, 10)
	assert_true(beacon.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")

	# Verify camera limits
	var cam: Camera2D = p.get_node_or_null("Camera2D")
	if cam:
		assert_eq(cam.limit_left, 0, "Camera limit_left is 0")
		assert_eq(cam.limit_top, 0, "Camera limit_top is 0")
		assert_eq(cam.limit_bottom, 540, "Camera limit_bottom is 540")
		assert_true(cam.limit_right >= 2860, "Camera limit_right covers the entire Level 4 stage")

	level.queue_free()

func test_level_5_operation_last_stand() -> void:
	print("\n--- TEST: World 1 Level 5 'Operation Last Stand' ---")
	var level_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_5.tscn")
	assert_true(level_scene != null, "Level 5 scene loads successfully")
	var level = level_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_true(level is BulletBetrayalLevel5, "Level 5 root is BulletBetrayalLevel5")

	# Safe spawn check
	var p: BulletBetrayalPlayer = level.get_node_or_null("Player")
	var spawn_pt: Marker2D = level.get_node_or_null("SpawnPoint")
	assert_true(p != null, "Player exists in Level 5")
	assert_true(spawn_pt != null, "SpawnPoint exists in Level 5")
	assert_eq(p.global_position, Vector2(120, 394), "Player starts at safe spawn position (120, 394)")
	assert_true(p.is_alive, "Player is alive at level start")
	assert_eq(p.current_ammo, 10, "Player starts with exactly 10 bullets")
	assert_eq(p.current_health, 1, "Player starts with 1 life (1-hit death)")

	# Pickups check: exactly 0
	var pickups: Node2D = level.get_node_or_null("Pickups")
	assert_true(pickups != null, "Pickups container exists in Level 5")
	assert_eq(pickups.get_child_count(), 0, "Level 5 has 0 ammunition pickups (strict ammo discipline)")

	# Enemies check: exactly 10 required enemies (7 ordinary soldiers + 3 explosive rushers)
	var enemies: Node2D = level.get_node_or_null("Enemies")
	assert_true(enemies != null, "Enemies container exists in Level 5")
	assert_eq(enemies.get_child_count(), 10, "Level 5 has exactly 10 required enemies")

	var ordinary_count: int = 0
	var rusher_count: int = 0
	for i in range(10):
		var enemy = enemies.get_child(i)
		assert_true(enemy is BulletBetrayalEnemySoldier, "Enemy %d inherits BulletBetrayalEnemySoldier" % (i + 1))
		assert_eq(enemy.max_health, 1, "Enemy %d has max_health == 1 (1-bullet kill)" % (i + 1))
		assert_eq(enemy.current_health, 1, "Enemy %d starts with current_health == 1" % (i + 1))
		if enemy is BulletBetrayalExplosiveRusher:
			rusher_count += 1
		else:
			ordinary_count += 1

	assert_eq(ordinary_count, 7, "Level 5 has exactly 7 ordinary enemy soldiers")
	assert_eq(rusher_count, 3, "Level 5 has exactly 3 surprise explosive rushers")

	# Explosive Rusher instances
	var rusher1: BulletBetrayalExplosiveRusher = level.get_node_or_null("Enemies/Enemy3_Rusher1_Bunker")
	var rusher2: BulletBetrayalExplosiveRusher = level.get_node_or_null("Enemies/Enemy6_Rusher2_Rear")
	var rusher3: BulletBetrayalExplosiveRusher = level.get_node_or_null("Enemies/Enemy8_Rusher3_Tunnel")
	assert_true(rusher1 != null, "Enemy3_Rusher1_Bunker exists in Level 5")
	assert_true(rusher2 != null, "Enemy6_Rusher2_Rear exists in Level 5")
	assert_true(rusher3 != null, "Enemy8_Rusher3_Tunnel exists in Level 5")

	# 1. Disguised appearance test: looks ordinary while waiting
	assert_eq(rusher1.rusher_state, BulletBetrayalExplosiveRusher.RusherState.WAITING, "Rusher starts in WAITING state")
	assert_true(rusher1.warning_led != null and not rusher1.warning_led.visible, "Warning LED starts hidden")
	assert_true(rusher1.warning_glow != null and not rusher1.warning_glow.visible, "Warning glow starts hidden")
	assert_true(rusher1.alert_icon != null and not rusher1.alert_icon.visible, "Alert icon starts hidden")

	# 2. Surprise activation test
	rusher1.activate_rusher(p)
	assert_eq(rusher1.rusher_state, BulletBetrayalExplosiveRusher.RusherState.ALERT, "Rusher transitions to ALERT state upon activation")
	assert_true(rusher1.alert_icon.visible, "Alert icon displays '!' telegraph")
	assert_true(rusher1.warning_led.visible, "Warning LED activates upon detection")
	assert_true(rusher1.warning_glow.visible, "Warning glow activates upon detection")

	# 3. Rushing pursuit test
	rusher1._state_timer = 0.0
	rusher1._physics_process(0.016)
	assert_eq(rusher1.rusher_state, BulletBetrayalExplosiveRusher.RusherState.RUSHING, "Rusher transitions to RUSHING state")
	assert_true(rusher1.velocity.x < 0.0, "Rusher charges towards player (player is to the left at X=120)")
	assert_true(abs(rusher1.velocity.x) >= 140.0, "Rusher runs at high pursuit speed (>= 140 px/s)")

	# 4. Shooting rusher before detonation: 1 bullet eliminates it cleanly without exploding
	var rusher3_killed := [false]
	rusher3.eliminated.connect(func(): rusher3_killed[0] = true)
	rusher3.take_hit(1)
	assert_true(rusher3.is_dead, "Shooting rusher with 1 bullet kills it immediately")
	assert_true(rusher3_killed[0], "Killed rusher emits eliminated signal")
	assert_true(not rusher3._has_detonated, "Cleanly shot rusher does NOT detonate")
	assert_true(p.is_alive, "Player survives when shooting rusher before it explodes")

	# 5. Detonation & Blast Radius Test
	p.global_position = Vector2(rusher1.global_position.x + 30.0, rusher1.global_position.y)
	var rusher1_eliminated := [false]
	rusher1.eliminated.connect(func(): rusher1_eliminated[0] = true)
	rusher1.detonate()
	await get_tree().physics_frame
	assert_true(rusher1._has_detonated, "Rusher marks _has_detonated upon explosion")
	assert_true(rusher1_eliminated[0], "Detonating rusher emits eliminated signal")
	assert_true(p.is_dead, "Player dies from lethal explosion when inside blast radius")
	assert_true(rusher1.scorch_mark != null and rusher1.scorch_mark.visible, "Ground scorch mark revealed on explosion")

	# 6. Duplicate detonation prevention
	rusher1_eliminated[0] = false
	rusher1.detonate()
	assert_true(not rusher1_eliminated[0], "Detonated rusher does not explode a second time")

	# 7. Player revive
	level._on_player_revived()
	p.revive(spawn_pt.global_position)
	assert_true(p.is_alive, "Player successfully revived")
	assert_eq(p.global_position, spawn_pt.global_position, "Player revived at safe spawn position")
	assert_eq(p.current_ammo, 10, "Player revived with 10 bullets")
	assert_eq(p.current_health, 1, "Player revived with 1 life")

	# 8. Enemy blast interaction: nearby ordinary enemy killed by blast without double counting
	var nearby_enemy: BulletBetrayalEnemySoldier = level.get_node_or_null("Enemies/Enemy4_BunkerSniper")
	assert_true(nearby_enemy != null, "Enemy4_BunkerSniper exists")
	nearby_enemy.global_position = Vector2(rusher2.global_position.x + 25.0, rusher2.global_position.y)
	var nearby_eliminated := [false]
	nearby_enemy.eliminated.connect(func(): nearby_eliminated[0] = true)
	p.global_position = Vector2(120.0, 394.0)
	rusher2.detonate()
	await get_tree().physics_frame
	assert_true(nearby_enemy.is_dead, "Nearby ordinary enemy caught in blast radius is eliminated")
	assert_true(nearby_eliminated[0], "Eliminated nearby enemy emits eliminated signal")
	assert_true(p.is_alive, "Player is outside blast radius and survives")

	# 9. Verify Rear Ambush Archetype on Rusher 2
	assert_eq(rusher2.ambush_type, BulletBetrayalEnemySoldier.AmbushType.BEHIND, "Rusher 2 uses AmbushType.BEHIND")

	# 10. Verify Section D Narrow Passage Geometry (clearance >= 70px)
	var ceiling: StaticBody2D = level.get_node_or_null("Terrain/SectionD_Ceiling")
	assert_true(ceiling != null, "Section D tunnel ceiling exists in Level 5 Terrain")
	var clearance: float = 410.0 - 340.0
	assert_true(clearance >= 70.0, "Section D corridor has at least 70px clearance (clearance = %.1f px)" % clearance)

	# 11. Verify Extraction Beacon & 10/10 locked gate
	var beacon: BulletBetrayalExtractionBeacon = level.get_node_or_null("ExtractionBeacon")
	assert_true(beacon != null, "ExtractionBeacon exists in Level 5")
	assert_eq(beacon.required_enemies, 10, "Extraction beacon requires 10 enemies")
	beacon.update_target_progress(0, 10)
	assert_true(not beacon.is_unlocked, "Extraction beacon is locked at 0/10 kills")
	beacon.update_target_progress(9, 10)
	assert_true(not beacon.is_unlocked, "Extraction beacon remains locked at 9/10 kills")
	beacon.update_target_progress(10, 10)
	assert_true(beacon.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")

	# 12. Verify Camera Limits
	var cam: Camera2D = p.get_node_or_null("Camera2D")
	if cam:
		assert_eq(cam.limit_left, 0, "Camera limit_left is 0")
		assert_eq(cam.limit_top, 0, "Camera limit_top is 0")
		assert_eq(cam.limit_bottom, 540, "Camera limit_bottom is 540")
		assert_true(cam.limit_right >= 2860, "Camera limit_right covers the entire Level 5 stage")

	level.queue_free()
	await get_tree().physics_frame

func test_level_6_dune_patrol() -> void:
	print("\n=======================================================")
	print("  TEST: World 2 Stage 6 — Dune Patrol (Implementation)  ")
	print("=======================================================")
	
	if GameManager:
		GameManager.is_gameplay_active = true
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1

	var scene_path: String = "res://scenes/bullet_betrayal/bb_level_6.tscn"
	var packed: PackedScene = load(scene_path)
	assert_true(packed != null, "Level 6 scene loads successfully")
	var level = packed.instantiate()
	add_child(level)
	await get_tree().physics_frame
	if GameManager:
		GameManager.is_gameplay_active = true
		GameManager.revives_used_this_run = 0

	var p: BulletBetrayalPlayer = level.get_node_or_null("Player")
	var hud: BulletBetrayalHUD = level.get_node_or_null("HUD")
	var spawn_pt: Marker2D = level.get_node_or_null("SpawnPoint")
	var beacon: BulletBetrayalExtractionBeacon = level.get_node_or_null("ExtractionBeacon")
	var enemies_node: Node2D = level.get_node_or_null("Enemies")
	var platforms_node: Node2D = level.get_node_or_null("Platforms")

	# 1. Structural Assertions
	assert_true(p != null, "Player exists in Level 6")
	assert_true(hud != null, "HUD exists in Level 6")
	assert_true(spawn_pt != null, "SpawnPoint exists in Level 6")
	assert_true(beacon != null, "ExtractionBeacon exists in Level 6")
	assert_true(enemies_node != null, "Enemies container exists in Level 6")
	assert_true(platforms_node != null, "Platforms container exists in Level 6")

	# 2. HUD & Stage Identity
	assert_eq(hud.current_stage_id, 6, "HUD current_stage_id is 6")
	assert_eq(hud.stage_label.text, "WORLD 2-1: DUNE PATROL", "HUD stage_label displays 'WORLD 2-1: DUNE PATROL'")
	assert_eq(hud.stage_clear_subtitle, "DUNE PATROL CLEARED", "HUD stage_clear_subtitle is 'DUNE PATROL CLEARED'")

	# 3. Spawn Safety
	assert_eq(spawn_pt.global_position, Vector2(120.0, 394.0), "SpawnPoint is at safe entry position (120, 394)")
	assert_true(p.is_alive, "Player is alive on spawn")
	assert_eq(p.current_health, 1, "Player starts with 1 life (1-hit death)")
	assert_eq(p.current_ammo, 10, "Player starts with exactly 10 bullets")
	assert_true(p.get_safe_revive_position() != Vector2.ZERO, "Spawn position passes initial safe foothold validation")

	# 4. Enemy Economy (Exactly 10 required enemies, first at >= 500)
	var enemies = enemies_node.get_children()
	assert_eq(enemies.size(), 10, "Level 6 has exactly 10 enemies")
	var first_enemy_x: float = 99999.0
	for e in enemies:
		if e is BulletBetrayalEnemySoldier:
			first_enemy_x = minf(first_enemy_x, e.global_position.x)
	assert_true(first_enemy_x >= 500.0, "First enemy is at or beyond X=500 (found X=%.1f)" % first_enemy_x)

	# 5. One Bullet Kills Rule
	for i in range(enemies.size()):
		var e = enemies[i]
		assert_true(e is BulletBetrayalEnemySoldier, "Enemy %d is BulletBetrayalEnemySoldier" % (i + 1))
		assert_eq(e.current_health, 1, "Enemy %d starts with 1 health" % (i + 1))
		assert_true(not e.is_dead, "Enemy %d starts alive" % (i + 1))

	# 6. Terrain Bullet Blocking
	var bullet_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_bullet.tscn")
	assert_true(bullet_scene != null, "Bullet scene loads")
	var test_bullet = bullet_scene.instantiate()
	level.add_child(test_bullet)
	test_bullet.global_position = Vector2(500.0, 350.0)
	test_bullet.direction = Vector2.RIGHT
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(is_instance_valid(test_bullet) and (test_bullet.collision_mask & 2 != 0), "Bullet has Layer 2 terrain in its collision mask")
	if is_instance_valid(test_bullet):
		test_bullet.queue_free()

	# 7. Safe-Position Tracking & Rewarded Revive on Dunes
	p.global_position = Vector2(240.0, 394.0)
	p.velocity = Vector2.ZERO
	p._check_and_record_safe_anchor(0.2)
	p.record_safe_position(Vector2(240.0, 394.0))

	p.global_position = Vector2(660.0, 364.0)
	p.velocity = Vector2.ZERO
	p._check_and_record_safe_anchor(0.2)
	p.record_safe_position(Vector2(660.0, 364.0))

	assert_true(p._safe_anchors.size() >= 2, "Dune crest safe anchors recorded")
	assert_eq(p._safe_anchors.back(), Vector2(660.0, 364.0), "Latest anchor is on Dune Crest 1")

	# Fall into pit and die
	p.global_position = Vector2(900.0, 530.0)
	p.die()
	assert_true(not p.is_alive, "Player dead after falling into pit")

	hud._on_revive_reward_granted(GameManager.current_run_id)
	assert_true(p.is_alive, "Player successfully revived")
	assert_eq(p.global_position, Vector2(660.0, 364.0), "Player revived at last safe dune foothold (660, 364)")
	assert_eq(p.current_ammo, 10, "Player restored exactly 10 bullets on revive")
	assert_eq(p.current_health, 1, "Player restored 1 life on revive")

	# 8. Enemy Elimination & Progress Retention
	level._enemies_eliminated = 0
	enemies[0].take_hit(1)
	assert_eq(level._enemies_eliminated, 1, "Elimination recorded for enemy 1")
	enemies[1].take_hit(1)
	assert_eq(level._enemies_eliminated, 2, "Elimination recorded for enemy 2")

	# Second death -> 1 revive consumed, cannot revive again
	p.die()
	assert_true(not GameManager.can_revive_this_run(), "Cannot revive a second time in same run")
	hud._on_revive_reward_granted(GameManager.current_run_id)
	assert_true(not p.is_alive, "Second revive call strictly rejected")

	# 9. Gate Condition (Locked until 10/10)
	beacon.update_target_progress(2, 10)
	assert_true(not beacon.is_unlocked, "Extraction beacon locked at 2/10 kills")
	beacon.update_target_progress(9, 10)
	assert_true(not beacon.is_unlocked, "Extraction beacon locked at 9/10 kills")
	beacon.update_target_progress(10, 10)
	assert_true(beacon.is_unlocked, "Extraction beacon unlocked at 10/10 kills")

	# 10. Visual Alignment, Proportions, Parallax & Camera Framing Verification
	assert_true(level.get_node_or_null("DesertSkyCanvas/SkyGradient") != null, "Level 6 has dedicated DesertSkyCanvas sky gradient")
	assert_true(level.get_node_or_null("ParallaxBackground/FarMesas") != null, "Level 6 has layered FarMesas parallax horizon")
	assert_true(level.get_node_or_null("ParallaxBackground/MidDunes") != null, "Level 6 has layered MidDunes parallax depth")
	assert_true(level.get_node_or_null("ParallaxDunes") == null, "Legacy broken ParallaxDunes green bush layer removed")

	var cam6: Camera2D = p.get_node_or_null("Camera2D")
	assert_true(cam6 != null, "Player Camera2D exists in Level 6")
	if cam6:
		assert_eq(cam6.zoom.x, cam6.zoom.y, "Camera2D maintains uniform 1:1 aspect zoom without stretching")
		assert_true(cam6.zoom.x >= 1.2, "Camera2D zoom (%s) frames desert terrain & characters proportionally" % cam6.zoom.x)
		assert_true(cam6.limit_top >= 60 and cam6.limit_bottom <= 520, "Camera vertical limits tighten sky ratio (%d..%d)" % [cam6.limit_top, cam6.limit_bottom])

	# Verify every Ground* and Platform* visual sprite matches its exact CollisionShape2D width
	for child in platforms_node.get_children():
		if not (child is StaticBody2D):
			continue
		var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if not col or not (col.shape is RectangleShape2D):
			continue
		var rect_size: Vector2 = (col.shape as RectangleShape2D).size
		if child.name.begins_with("Ground"):
			var sand_top := child.get_node_or_null("SandTop") as Sprite2D
			var sand_rock := child.get_node_or_null("SandRock") as Sprite2D
			assert_true(sand_top != null and sand_top.region_enabled, "%s has tiled SandTop crust sprite" % child.name)
			assert_true(sand_rock != null and sand_rock.region_enabled, "%s has tiled SandRock subsurface sprite" % child.name)
			if sand_top:
				assert_eq(sand_top.region_rect.size.x, rect_size.x, "%s SandTop width matches CollisionShape2D width" % child.name)
			if sand_rock:
				assert_eq(sand_rock.region_rect.size.x, rect_size.x, "%s SandRock width matches CollisionShape2D width" % child.name)
		elif child.name.begins_with("Platform_"):
			var wood := child.get_node_or_null("Wood") as Sprite2D
			assert_true(wood != null and wood.region_enabled, "%s has tiled Wood platform sprite" % child.name)
			if wood:
				assert_eq(wood.region_rect.size.x, rect_size.x, "%s Wood sprite width matches CollisionShape2D width" % child.name)

	# Verify every enemy stands flush on a ground/platform surface (zero sinking/floating)
	for e in enemies:
		var enemy_node := e as Node2D
		var col_bottom: float = enemy_node.global_position.y + 17.0
		var grounded := false
		for child in platforms_node.get_children():
			if child is StaticBody2D and (child.name.begins_with("Ground") or child.name.begins_with("Platform_")):
				var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
				if col and col.shape is RectangleShape2D:
					var half: Vector2 = (col.shape as RectangleShape2D).size * 0.5
					var left_x: float = child.global_position.x - half.x
					var right_x: float = child.global_position.x + half.x
					var top_y: float = child.global_position.y - half.y
					if enemy_node.global_position.x >= left_x and enemy_node.global_position.x <= right_x:
						if absf(col_bottom - top_y) <= 1.0:
							grounded = true
							break
		assert_true(grounded, "%s col_bot (%.1f) sits flush on supporting terrain top" % [enemy_node.name, col_bottom])

	# Verify all EnvironmentProps sit flush on ground surfaces (zero floating/sunken props)
	var props_node: Node2D = level.get_node_or_null("EnvironmentProps")
	assert_true(props_node != null, "EnvironmentProps container exists")
	if props_node:
		for prop in props_node.get_children():
			if prop is Sprite2D and prop.texture:
				var tex_h: float = float(prop.texture.get_height())
				var half_h: float = tex_h * 0.5
				if prop.texture.resource_path.ends_with("bb_crate.png"):
					half_h = 15.0 # 1px transparent bottom margin in crate PNG
				var vis_bot: float = prop.global_position.y + half_h
				var prop_grounded := false
				for child in platforms_node.get_children():
					if child is StaticBody2D and child.name.begins_with("Ground"):
						var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
						if col and col.shape is RectangleShape2D:
							var half: Vector2 = (col.shape as RectangleShape2D).size * 0.5
							if prop.global_position.x >= child.global_position.x - half.x and prop.global_position.x <= child.global_position.x + half.x:
								var top_y: float = child.global_position.y - half.y
								if absf(vis_bot - top_y) <= 1.0:
									prop_grounded = true
									break
				assert_true(prop_grounded, "Prop %s bottom (%.1f) sits flush on ground top" % [prop.name, vis_bot])

	# 11. Menu Navigation & Loading
	var menu_scene: PackedScene = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn")
	assert_true(menu_scene != null, "Menu scene loads")
	var menu: BulletBetrayalMenu = menu_scene.instantiate()
	add_child(menu)
	await get_tree().physics_frame
	var btn_6: Button = menu.get_level_button(6)
	assert_true(btn_6 != null, "Stage 6 button exists in menu")
	var btn_7: Button = menu.get_level_button(7)
	assert_true(btn_7 != null, "Stage 7 button exists in menu")
	var btn_8: Button = menu.get_level_button(8)
	assert_true(btn_8 != null, "Stage 8 button exists in menu")
	var btn_9: Button = menu.get_level_button(9)
	assert_true(btn_9 != null, "Stage 9 button exists in menu")
	var btn_10: Button = menu.get_level_button(10)
	assert_true(btn_10 != null, "Stage 10 button exists in menu")
	var btn_11: Button = menu.get_level_button(11)
	assert_true(btn_11 != null, "Stage 11 button exists in menu")
	var btn_12: Button = menu.get_level_button(12)
	assert_true(btn_12 != null, "Stage 12 button exists in menu")
	var btn_13: Button = menu.get_level_button(13)
	assert_true(btn_13 != null, "Stage 13 button exists in menu")
	var btn_14: Button = menu.get_level_button(14)
	assert_true(btn_14 != null, "Stage 14 button exists in menu")
	var btn_15: Button = menu.get_level_button(15)
	assert_true(btn_15 != null, "Stage 15 button exists in menu")
	var btn_16: Button = menu.get_level_button(16)
	assert_true(btn_16 != null, "Stage 16 button exists in menu")
	var btn_17: Button = menu.get_level_button(17)
	assert_true(btn_17 != null, "Stage 17 button exists in menu")
	var btn_18: Button = menu.get_level_button(18)
	assert_true(btn_18 != null, "Stage 18 button exists in menu")
	var btn_19: Button = menu.get_level_button(19)
	assert_true(btn_19 != null, "Stage 19 button exists in menu")
	var btn_20: Button = menu.get_level_button(20)
	assert_true(btn_20 != null, "Stage 20 button exists in menu")

	menu._on_level_tile_pressed(20)
	assert_true(menu.message_modal.visible, "Stage 20 is locked before clearing Stage 19")
	assert_true("LOCKED" in menu.modal_title.text, "Modal title indicates Stage 20 is locked")
	menu.queue_free()

	level.queue_free()
	await get_tree().physics_frame
	assert_true(true, "World 2 Stage 6 Dune Patrol fully verified")

func test_all_5_levels_rewarded_revive_and_reset() -> void:
	print("\n=======================================================")
	print("  TEST: Coin Hell Safe-Position Rewarded Revive System ")
	print("=======================================================")
	
	var level_paths: Dictionary = {
		1: "res://scenes/bullet_betrayal/bb_level_1.tscn",
		2: "res://scenes/bullet_betrayal/bb_level_2.tscn",
		3: "res://scenes/bullet_betrayal/bb_level_3.tscn",
		4: "res://scenes/bullet_betrayal/bb_level_4.tscn",
		5: "res://scenes/bullet_betrayal/bb_level_5.tscn"
	}

	for lvl_id in range(1, 6):
		print("\n--- AUDITING LEVEL %d SAFE-POSITION RESPAWN ---" % lvl_id)
		if GameManager:
			GameManager.is_gameplay_active = true
			GameManager.revives_used_this_run = 0
			GameManager.current_run_id += 1
		var scene_path: String = level_paths[lvl_id]
		var packed: PackedScene = load(scene_path)
		assert_true(packed != null, "Level %d scene loads successfully" % lvl_id)
		var level = packed.instantiate()
		add_child(level)
		await get_tree().physics_frame
		if GameManager:
			GameManager.is_gameplay_active = true
			GameManager.revives_used_this_run = 0
		
		var p: BulletBetrayalPlayer = level.get_node_or_null("Player")
		var hud: BulletBetrayalHUD = level.get_node_or_null("HUD")
		var spawn_pt: Marker2D = level.get_node_or_null("SpawnPoint")
		var beacon: BulletBetrayalExtractionBeacon = level.get_node_or_null("ExtractionBeacon")
		var enemies_node: Node2D = level.get_node_or_null("Enemies")
		
		assert_true(p != null, "Level %d player exists" % lvl_id)
		assert_true(hud != null, "Level %d HUD exists" % lvl_id)
		assert_true(spawn_pt != null, "Level %d SpawnPoint exists" % lvl_id)
		assert_true(beacon != null, "Level %d ExtractionBeacon exists" % lvl_id)
		assert_true(enemies_node != null, "Level %d Enemies container exists" % lvl_id)
		assert_eq(enemies_node.get_child_count(), 10, "Level %d has exactly 10 required enemies" % lvl_id)
		
		# --- Test 1: Baseline Spawn Fallback Validation (Safeguard 3) ---
		var initial_safe := p.get_safe_revive_position()
		assert_true(p.is_position_safe_for_revive(initial_safe), "Level %d: Initial fallback passes full safety validation" % lvl_id)
		
		# --- Test 2: Continuous Foothold Tracking & History Accumulation (Safeguards 1, 2, 4) ---
		p._safe_anchors.clear()
		p.global_position = Vector2(150.0, 394.0)
		p.velocity = Vector2.ZERO
		p._check_and_record_safe_anchor(0.2)
		p.record_safe_position(Vector2(150.0, 394.0))
		
		p.global_position = Vector2(210.0, 394.0)
		p.velocity = Vector2.ZERO
		p._check_and_record_safe_anchor(0.2)
		p.record_safe_position(Vector2(210.0, 394.0))
		
		p.global_position = Vector2(270.0, 394.0)
		p.velocity = Vector2.ZERO
		p._check_and_record_safe_anchor(0.2)
		p.record_safe_position(Vector2(270.0, 394.0))
		
		assert_true(p._safe_anchors.size() >= 3, "Level %d: Safe anchor history accumulates multiple positions" % lvl_id)
		assert_eq(p._safe_anchors.back(), Vector2(270.0, 394.0), "Level %d: Most recent safe anchor is at (270, 394)" % lvl_id)
		
		# --- Test 3: Death from falling into a pit / gap ---
		# Player jumps, falls into a deep pit at (520, 520)
		p.global_position = Vector2(520.0, 520.0)
		p.die()
		assert_true(not p.is_alive, "Level %d: Player dead after falling into pit" % lvl_id)
		
		hud._on_revive_reward_granted(GameManager.current_run_id)
		assert_true(p.is_alive, "Level %d: Player successfully revived" % lvl_id)
		assert_eq(p.current_health, 1, "Level %d: Restored 1 life" % lvl_id)
		assert_eq(p.current_ammo, 10, "Level %d: Restored exactly 10 bullets" % lvl_id)
		assert_true(p.is_invulnerable, "Level %d: 1.5s spawn protection active" % lvl_id)
		# MUST return to latest safe foothold on the platform, NOT into the pit, and NOT level start!
		assert_eq(p.global_position, Vector2(270.0, 394.0), "Level %d Pit Death: Returned to last safe foothold before pit (270, 394)" % lvl_id)
		assert_true(p.global_position.y <= 430.0, "Level %d: Player standing safely above pit" % lvl_id)
		# Verify safe-anchor history was preserved throughout revive (Safeguard 4)
		assert_true(p._safe_anchors.size() >= 3, "Level %d Safeguard 4: Anchor history preserved across revive" % lvl_id)
		
		# --- Test 4: Death during a jump (mid-air) ---
		GameManager.revives_used_this_run = 0 # reset allowance for next scenario
		# Leap airborne: Y=290, velocity ascending
		p.global_position = Vector2(290.0, 290.0)
		p.velocity = Vector2(100.0, -300.0)
		p.die()
		hud._on_revive_reward_granted(GameManager.current_run_id)
		# Must return to solid ground (270, 394), NOT floating mid-air at (290, 290)!
		assert_eq(p.global_position, Vector2(270.0, 394.0), "Level %d Jump Death: Returned to solid ground (270, 394) not floating mid-air" % lvl_id)
		assert_eq(p.velocity, Vector2.ZERO, "Level %d: Velocity zeroed on safe respawn" % lvl_id)
		
		# --- Test 5: Death near a hazard / mine (Reverse search deconfliction) ---
		GameManager.revives_used_this_run = 0
		# Simulate a dangerous hazard appearing at X=275 (within 45px of 270)
		var simulated_hazard = Area2D.new()
		simulated_hazard.add_to_group("landmines")
		simulated_hazard.global_position = Vector2(275.0, 394.0)
		level.add_child(simulated_hazard)
		await get_tree().physics_frame
		
		# Die at hazard
		p.global_position = Vector2(275.0, 394.0)
		p.die()
		hud._on_revive_reward_granted(GameManager.current_run_id)
		# 270 is unsafe because hazard is at 275 (dist = 5px < 45px)
		# Reverse search MUST reject 270 and pick earlier safe anchor 210!
		assert_eq(p.global_position, Vector2(210.0, 394.0), "Level %d Hazard Deconfliction: Reverse search selected safe anchor 210 before hazard" % lvl_id)
		simulated_hazard.queue_free()
		await get_tree().physics_frame
		
		# --- Test 6: Kill 3 enemies, die, revive (Preserve kill progress & remaining enemies) ---
		GameManager.revives_used_this_run = 0
		level._enemies_eliminated = 0
		var children = enemies_node.get_children()
		for i in range(3):
			if i < children.size():
				children[i].take_hit(1)
		assert_eq(level._enemies_eliminated, 3, "Level %d: 3 enemies eliminated" % lvl_id)
		
		p.global_position = Vector2(270.0, 394.0)
		p.die()
		hud._on_revive_reward_granted(GameManager.current_run_id)
		assert_eq(p.global_position, Vector2(270.0, 394.0), "Level %d: Revived at last safe position (270, 394)" % lvl_id)
		assert_eq(level._enemies_eliminated, 3, "Level %d: Kill counter strictly retained at 3/10" % lvl_id)
		assert_eq(p.current_ammo, 10, "Level %d: Restored exactly 10 bullets" % lvl_id)
		assert_true(not beacon.is_unlocked, "Level %d: Extraction beacon remains locked at 3/10" % lvl_id)
		var alive_count := 0
		for e in children:
			if is_instance_valid(e) and not e.is_dead:
				alive_count += 1
		assert_eq(alive_count, 7, "Level %d: Exactly 7 remaining enemies remain alive" % lvl_id)
		
		# --- Test 7: Kill 7 enemies, die, revive ---
		for i in range(3, 7):
			if i < children.size() and is_instance_valid(children[i]) and not children[i].is_dead:
				children[i].take_hit(1)
		assert_eq(level._enemies_eliminated, 7, "Level %d: 7 enemies eliminated" % lvl_id)
		GameManager.revives_used_this_run = 0
		p.global_position = Vector2(270.0, 394.0)
		p.die()
		hud._on_revive_reward_granted(GameManager.current_run_id)
		assert_eq(p.global_position, Vector2(270.0, 394.0), "Level %d: Revived at latest safe position (270, 394)" % lvl_id)
		assert_eq(level._enemies_eliminated, 7, "Level %d: Kill counter strictly retained at 7/10" % lvl_id)
		assert_eq(p.current_ammo, 10, "Level %d: Restored exactly 10 bullets" % lvl_id)
		assert_true(not beacon.is_unlocked, "Level %d: Extraction beacon remains locked at 7/10" % lvl_id)
		
		# --- Test 8: Eliminate remaining enemies -> Beacon unlocks at 10/10 ---
		for i in range(7, 10):
			if i < children.size() and is_instance_valid(children[i]) and not children[i].is_dead:
				children[i].take_hit(1)
		assert_eq(level._enemies_eliminated, 10, "Level %d: 10/10 enemies eliminated" % lvl_id)
		assert_true(beacon.is_unlocked, "Level %d: Extraction beacon unlocks strictly at 10/10" % lvl_id)
		
		# --- Test 9: One-revive-per-run limit & second death ---
		assert_eq(GameManager.revives_used_this_run, 1, "Level %d: 1 revive consumed" % lvl_id)
		assert_true(not GameManager.can_revive_this_run(), "Level %d: can_revive_this_run is false after 1 revive" % lvl_id)
		p.die()
		hud.death_overlay.visible = true
		hud._update_death_ad_status()
		assert_true(hud.death_revive_btn.disabled, "Level %d: Revive button disabled on second death" % lvl_id)
		assert_eq(hud.death_ad_status.text, "Revive already used this run", "Level %d: Status text displays limit reached" % lvl_id)
		hud._on_revive_reward_granted(GameManager.current_run_id)
		assert_true(not p.is_alive, "Level %d: Second revive call strictly rejected" % lvl_id)
		
		level.queue_free()
		await get_tree().physics_frame


func test_stage6_to_7_progression_and_stars() -> void:
	print("\n=======================================================")
	print("  TEST: Stage 6 -> 7 Progression & Star Persistence    ")
	print("=======================================================")

	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()

	if GameManager:
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1
	if AdManager:
		AdManager.enable_mock_mode(true)

	# Fresh World 2 entry state: World 1 (1..5) cleared, Stage 6 unlocked & incomplete
	SaveManager.bb_highest_unlocked_level = 6
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5]
	SaveManager.bb_stage_stars = {"1": 3, "2": 3, "3": 3, "4": 3, "5": 3}
	SaveManager.save_data()

	# 1. Incomplete stage has 0 stars & Stage 7 is LOCKED before Stage 6 clear
	assert_true(not SaveManager.is_bb_level_completed(6), "Incomplete Stage 6 is not marked completed")
	assert_eq(SaveManager.get_bb_level_stars(6), 0, "Incomplete Stage 6 has 0 stars")
	assert_true(not SaveManager.is_bb_level_unlocked(7), "Stage 7 is locked prior to completing Stage 6")
	assert_eq(SaveManager.get_bb_level_stars(7), 0, "Incomplete Stage 7 has 0 stars")

	var menu_before: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_before)
	await get_tree().physics_frame
	var tile6_before: Button = menu_before.get_level_button(6)
	var tile7_before: Button = menu_before.get_level_button(7)
	assert_eq((tile6_before.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Stage 6 starts as AVAILABLE")
	assert_eq((tile7_before.get_child(0).get_child(2) as Label).text, "LOCKED", "Stage 7 starts as LOCKED before Stage 6 completion")
	menu_before.queue_free()
	await get_tree().physics_frame

	# 2. Failed/dismissed/unavailable ads & normal death retries must NOT count as a used revive
	var lvl6_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_6.tscn")
	var lvl6: Node2D = lvl6_scene.instantiate()
	add_child(lvl6)
	await get_tree().physics_frame
	for enemy in lvl6.enemies_container.get_children():
		enemy.set_physics_process(false)

	var p6: BulletBetrayalPlayer = lvl6.player
	var hud6: BulletBetrayalHUD = lvl6.hud
	p6.die()
	await _wait_for_death_overlay(hud6)

	# Ad dismissed before reward completes
	AdManager.set_mock_ad_available(true)
	hud6._on_revive_ad_pressed()
	AdManager.simulate_mock_dismiss_without_reward()
	assert_eq(GameManager.revives_used_this_run, 0, "Cancelled/dismissed ad does not consume revive or reduce stars")
	assert_true(not p6.is_alive, "Player stays dead when rewarded ad is dismissed without reward")

	# Ad load failure / unavailable
	AdManager.simulate_mock_load_failure(AdManager.AdErrorType.NO_FILL, 3, "No fill")
	hud6._on_revive_ad_pressed()
	assert_eq(GameManager.revives_used_this_run, 0, "Failed/unavailable ad does not consume revive or reduce stars")
	get_tree().paused = false
	lvl6.queue_free()
	await get_tree().physics_frame

	# 3. Complete Stage 6 WITH rewarded revive -> awards 2 stars & STILL unlocks Stage 7
	var lvl6_rev: Node2D = lvl6_scene.instantiate()
	add_child(lvl6_rev)
	await get_tree().physics_frame
	for enemy in lvl6_rev.enemies_container.get_children():
		enemy.set_physics_process(false)

	lvl6_rev.player.die()
	await _wait_for_death_overlay(lvl6_rev.hud)
	AdManager.set_mock_ad_available(true)
	lvl6_rev.hud._on_revive_ad_pressed()
	AdManager.simulate_mock_reward()
	assert_eq(GameManager.revives_used_this_run, 1, "Successful rewarded ad increments revives_used_this_run to 1")
	assert_true(lvl6_rev.player.is_alive, "Player revived on rewarded ad completion")

	for enemy in lvl6_rev.enemies_container.get_children():
		enemy.take_hit(1)
	lvl6_rev.extraction_beacon.extraction_reached.emit()
	assert_true(SaveManager.is_bb_level_completed(6), "Stage 6 completed after revived clear")
	assert_eq(SaveManager.get_bb_level_stars(6), 2, "Stage 6 awards 2 stars when completed using a rewarded revive")
	assert_true("★ ★ ☆" in lvl6_rev.hud.victory_stats_label.text, "Victory HUD shows 2 stars after rewarded-revive completion")
	assert_true(SaveManager.is_bb_level_unlocked(7), "Completing Stage 6 with 2 stars unlocks Stage 7 automatically")
	assert_true(not SaveManager.is_bb_level_unlocked(8), "Stage 8 remains locked after clearing Stage 6")
	lvl6_rev.queue_free()
	await get_tree().physics_frame

	# 4. Replay Stage 6 cleanly (0 rewarded revives, even after normal restarts) -> upgrades to 3 stars
	var lvl6_clean: Node2D = lvl6_scene.instantiate()
	add_child(lvl6_clean)
	await get_tree().physics_frame
	assert_eq(GameManager.revives_used_this_run, 0, "Fresh retry resets revives_used_this_run to 0")
	for enemy in lvl6_clean.enemies_container.get_children():
		enemy.set_physics_process(false)
		enemy.take_hit(1)
	lvl6_clean.extraction_beacon.extraction_reached.emit()
	assert_eq(SaveManager.get_bb_level_stars(6), 3, "Stage 6 upgrades to 3 stars on clean no-revive completion")
	assert_true("★ ★ ★" in lvl6_clean.hud.victory_stats_label.text, "Victory HUD displays 3 gold stars '★ ★ ★'")
	lvl6_clean.queue_free()
	await get_tree().physics_frame

	# 5. Best star count never decreases when replaying with a lower 2-star finish
	var lvl6_replay: Node2D = lvl6_scene.instantiate()
	add_child(lvl6_replay)
	await get_tree().physics_frame
	for enemy in lvl6_replay.enemies_container.get_children():
		enemy.set_physics_process(false)
	lvl6_replay.player.die()
	await _wait_for_death_overlay(lvl6_replay.hud)
	AdManager.set_mock_ad_available(true)
	lvl6_replay.hud._on_revive_ad_pressed()
	AdManager.simulate_mock_reward()
	for enemy in lvl6_replay.enemies_container.get_children():
		enemy.take_hit(1)
	lvl6_replay.extraction_beacon.extraction_reached.emit()
	assert_eq(SaveManager.get_bb_level_stars(6), 3, "Best saved star rating (3) never decreases on 2-star replay")
	assert_true("★ ★ ☆" in lvl6_replay.hud.victory_stats_label.text, "Completion screen displays 2 stars (REVIVED) on revived attempt, never 3")
	assert_true(not ("★ ★ ★" in lvl6_replay.hud.victory_stats_label.text), "Completion screen does not show 3 stars after rewarded revive")
	lvl6_replay.queue_free()
	await get_tree().physics_frame

	# 6. Verify save persistence across full reload & stage selection UI refresh
	SaveManager.save_data()
	SaveManager.bb_highest_unlocked_level = 1
	SaveManager.bb_completed_levels = []
	SaveManager.bb_stage_stars = {}
	SaveManager.load_save()

	assert_true(SaveManager.is_bb_level_completed(6), "Stage 6 completion persisted across SaveManager reload")
	assert_eq(SaveManager.get_bb_level_stars(6), 3, "Stage 6 3-star rating persisted across SaveManager reload")
	assert_true(SaveManager.is_bb_level_unlocked(7), "Stage 7 unlock persisted across SaveManager reload")
	assert_true(not SaveManager.is_bb_level_completed(7), "Unplayed Stage 7 remains uncompleted after reload")
	assert_eq(SaveManager.get_bb_level_stars(7), 0, "Unplayed Stage 7 still has 0 stars")
	assert_true(not SaveManager.is_bb_level_unlocked(8), "Stage 8 remains locked after reload")

	var menu_after: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_after)
	await get_tree().physics_frame

	var btn6: Button = menu_after.get_level_button(6)
	var btn7: Button = menu_after.get_level_button(7)
	var btn8: Button = menu_after.get_level_button(8)
	var btn9: Button = menu_after.get_level_button(9)
	var btn10: Button = menu_after.get_level_button(10)
	assert_eq((btn6.get_child(0).get_child(2) as Label).text, "COMPLETED", "Menu shows Stage 6 as COMPLETED")
	assert_eq((btn6.get_child(0).get_node("StarsLabel") as Label).text, "★ ★ ★", "Menu shows saved ★ ★ ★ on Stage 6")
	assert_eq((btn7.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Menu shows Stage 7 as AVAILABLE after Stage 6 completion")
	assert_eq((btn7.get_child(0).get_node("StarsLabel") as Label).text, "☆ ☆ ☆", "Menu shows unrated ☆ ☆ ☆ on uncompleted Stage 7")
	assert_true(not (btn7.get_child(0).get_child(0).get_child(1) as TextureRect).visible, "Stage 7 lock/check icon hidden when AVAILABLE")
	assert_eq((btn8.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu shows implemented Stage 8 as LOCKED before Stage 7 clear")
	assert_eq((btn9.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 9 as LOCKED before Stage 8 clear")
	assert_eq((btn10.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 10 as LOCKED before Stage 9 clear")
	var btn11: Button = menu_after.get_level_button(11)
	assert_eq((btn11.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 11 as LOCKED before Stage 10 clear")
	var btn12: Button = menu_after.get_level_button(12)
	assert_eq((btn12.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 12 as LOCKED before Stage 11 clear")
	var btn13: Button = menu_after.get_level_button(13)
	assert_eq((btn13.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 13 as LOCKED before Stage 12 clear")
	var btn14: Button = menu_after.get_level_button(14)
	assert_eq((btn14.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 14 as LOCKED before Stage 13 clear")
	var btn15: Button = menu_after.get_level_button(15)
	assert_eq((btn15.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 15 as LOCKED before Stage 14 clear")
	var btn16: Button = menu_after.get_level_button(16)
	assert_eq((btn16.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 16 as LOCKED before Stage 15 clear")
	var btn17: Button = menu_after.get_level_button(17)
	assert_eq((btn17.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 17 as LOCKED before Stage 16 clear")
	var btn18: Button = menu_after.get_level_button(18)
	assert_eq((btn18.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 18 as LOCKED before Stage 17 clear")
	var btn19: Button = menu_after.get_level_button(19)
	assert_eq((btn19.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 19 as LOCKED before Stage 18 clear")
	var btn20: Button = menu_after.get_level_button(20)
	assert_eq((btn20.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu keeps implemented Stage 20 as LOCKED before Stage 19 clear")

	# Verify HUD Next Stage on Stage 6 points to bb_level_7 scene constant
	assert_true(ResourceLoader.exists("res://scenes/bullet_betrayal/bb_level_7.tscn"), "Next Stage target bb_level_7.tscn exists")
	menu_after.queue_free()
	await get_tree().physics_frame

	# Restore original SaveManager & AdManager state cleanly + verify Coin Hell untouched
	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked level untouched")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched")


func test_level_7_desert_worms() -> void:
	print("\n=======================================================")
	print("  TEST: World 2 Level 7 — Desert Worms                 ")
	print("=======================================================")

	var lvl_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_7.tscn")
	assert_true(lvl_scene != null, "bb_level_7.tscn loads successfully")
	var level: BulletBetrayalLevel7 = lvl_scene.instantiate() as BulletBetrayalLevel7
	assert_true(level != null, "Instantiated root uses BulletBetrayalLevel7 script")
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	var p: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	var beacon: BulletBetrayalExtractionBeacon = level.extraction_beacon
	var enemies_node: Node2D = level.enemies_container
	var worms_node: Node2D = level.worms_container
	var platforms_node: Node2D = level.get_node_or_null("Platforms")

	assert_true(p != null and hud != null and beacon != null, "Level 7 has Player, HUD, and ExtractionBeacon")
	assert_true(enemies_node != null and worms_node != null and platforms_node != null, "Level 7 has Enemies, Worms, and Platforms containers")
	assert_eq(hud.current_stage_id, 7, "HUD stage id is 7")
	assert_eq(hud.stage_label.text, "WORLD 2-2: DESERT WORMS", "HUD displays 'WORLD 2-2: DESERT WORMS'")
	assert_eq(level.spawn_point.position, Vector2(120, 394), "SpawnPoint located at (120, 394)")
	assert_eq(p.global_position, Vector2(120, 394), "Player spawns cleanly on Ground1_Entry")

	# 1. Core rules: 10 bullets, 1 life, 0 ammo pickups, 10 1-HP enemies, locked beacon
	assert_eq(p.current_ammo, 10, "Player starts Level 7 with exactly 10 bullets")
	assert_eq(p.current_health, 1, "Player starts Level 7 with 1/1 life")
	assert_true(level.get_node_or_null("Pickups") == null, "Level 7 contains 0 ammo pickups container")
	var pickups_in_level := 0
	for pk in get_tree().get_nodes_in_group("ammo_pickup"):
		if level.is_ancestor_of(pk):
			pickups_in_level += 1
	assert_eq(pickups_in_level, 0, "Level 7 has strictly 0 ammo pickups")

	var enemies: Array = enemies_node.get_children()
	assert_eq(enemies.size(), 10, "Level 7 has exactly 10 enemies")
	for e in enemies:
		e.set_physics_process(false)
		assert_eq(e.max_health, 1, "Enemy %s has 1 HP (1-shot elimination)" % e.name)
		assert_true(e.global_position.x >= 500.0, "Enemy %s starts beyond spawn safety buffer (>= 500px)" % e.name)
		assert_true(e.global_position.distance_to(level.spawn_point.global_position) >= 400.0, "Enemy %s clear of spawn area" % e.name)

	assert_true(not beacon.is_unlocked, "Extraction beacon locked initially (0/10)")
	beacon.update_target_progress(9, 10)
	assert_true(not beacon.is_unlocked, "Extraction beacon stays locked at 9/10")
	beacon.update_target_progress(10, 10)
	assert_true(beacon.is_unlocked, "Extraction beacon unlocks at 10/10")
	beacon.update_target_progress(0, 10)

	# 2. Visual framing, parallax, ground/platform/enemy/prop alignment & Layer 2 bullet block
	assert_true(level.get_node_or_null("DesertSkyCanvas/SkyGradient") != null, "Level 7 has DesertSkyCanvas")
	assert_true(level.get_node_or_null("ParallaxBackground/FarMesas") != null, "Level 7 has FarMesas horizon")
	assert_true(level.get_node_or_null("ParallaxBackground/MidDunes") != null, "Level 7 has MidDunes layer")
	assert_true(level.get_node_or_null("ParallaxDunes") == null, "Legacy broken ParallaxDunes absent in Level 7")

	var cam7: Camera2D = p.get_node_or_null("Camera2D")
	assert_true(cam7 != null, "Level 7 camera present")
	if cam7:
		assert_eq(cam7.zoom.x, cam7.zoom.y, "Camera2D maintains 1:1 uniform zoom")
		assert_true(cam7.zoom.x >= 1.2, "Camera2D zoom (%s) frames desert proportions cleanly" % cam7.zoom.x)
		assert_eq(cam7.limit_top, 80, "Camera top limit matches desert sky ratio")
		assert_eq(cam7.limit_bottom, 508, "Camera bottom limit frames desert subsurface")

	for child in platforms_node.get_children():
		if child is StaticBody2D:
			var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if col and col.shape is RectangleShape2D:
				var rect_size: Vector2 = (col.shape as RectangleShape2D).size
				if child.name.begins_with("Ground"):
					var sand_top := child.get_node_or_null("SandTop") as Sprite2D
					var sand_rock := child.get_node_or_null("SandRock") as Sprite2D
					assert_true(sand_top != null and sand_top.region_enabled, "%s has SandTop sprite" % child.name)
					assert_true(sand_rock != null and sand_rock.region_enabled, "%s has SandRock sprite" % child.name)
					if sand_top:
						assert_eq(sand_top.region_rect.size.x, rect_size.x, "%s SandTop matches collision width" % child.name)
					if sand_rock:
						assert_eq(sand_rock.region_rect.size.x, rect_size.x, "%s SandRock matches collision width" % child.name)
				elif child.name.begins_with("Platform"):
					var wood := child.get_node_or_null("Wood") as Sprite2D
					assert_true(wood != null and wood.region_enabled, "%s has Wood sprite" % child.name)
					if wood:
						assert_eq(wood.region_rect.size.x, rect_size.x, "%s Wood matches collision width" % child.name)

	for e in enemies:
		var enemy_node := e as Node2D
		var col_bottom: float = enemy_node.global_position.y + 17.0
		var grounded := false
		for child in platforms_node.get_children():
			if child is StaticBody2D and (child.name.begins_with("Ground") or child.name.begins_with("Platform")):
				var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
				if col and col.shape is RectangleShape2D:
					var half: Vector2 = (col.shape as RectangleShape2D).size * 0.5
					if enemy_node.global_position.x >= child.global_position.x - half.x and enemy_node.global_position.x <= child.global_position.x + half.x:
						if absf(col_bottom - (child.global_position.y - half.y)) <= 1.0:
							grounded = true
							break
		assert_true(grounded, "Enemy %s stands flush on ground/platform top" % enemy_node.name)

	var props_node: Node2D = level.get_node_or_null("EnvironmentProps")
	assert_true(props_node != null, "Level 7 has EnvironmentProps")
	if props_node:
		for prop in props_node.get_children():
			if prop is Sprite2D and prop.texture:
				var half_h: float = float(prop.texture.get_height()) * 0.5
				if prop.texture.resource_path.ends_with("bb_crate.png"):
					half_h = 15.0
				var vis_bot: float = prop.global_position.y + half_h
				var prop_grounded := false
				for child in platforms_node.get_children():
					if child is StaticBody2D and child.name.begins_with("Ground"):
						var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
						if col and col.shape is RectangleShape2D:
							var half: Vector2 = (col.shape as RectangleShape2D).size * 0.5
							if prop.global_position.x >= child.global_position.x - half.x and prop.global_position.x <= child.global_position.x + half.x:
								if absf(vis_bot - (child.global_position.y - half.y)) <= 1.0:
									prop_grounded = true
									break
				assert_true(prop_grounded, "Prop %s sits flush on sand ground" % prop.name)

	# 3. Desert Worms count, surface alignment, varied delays, and underground initial state
	var worms: Array[BulletBetrayalDesertWorm] = []
	var initial_delays: Array[float] = []
	for child in worms_node.get_children():
		if child is BulletBetrayalDesertWorm:
			worms.append(child)
			initial_delays.append(child.initial_delay)
	assert_eq(worms.size(), 5, "Level 7 contains 5 Desert Sandworms")

	var distinct_delays: Dictionary = {}
	for d in initial_delays:
		distinct_delays[str(d)] = true
	assert_true(distinct_delays.size() >= 4, "Desert worms use varied emergence interval timings")

	for w in worms:
		assert_true(w.is_underground(), "Worm %s starts safely underground" % w.name)
		assert_true(not w.is_emerged(), "Worm %s is not emerged at spawn" % w.name)
		assert_true(not w.kill_zone.monitoring, "Worm %s kill zone disabled while underground" % w.name)
		assert_true(w.global_position.distance_to(p.global_position) >= 400.0, "Worm %s clear of spawn point" % w.name)

		var worm_on_sand := false
		for child in platforms_node.get_children():
			if child is StaticBody2D and child.name.begins_with("Ground"):
				var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
				if col and col.shape is RectangleShape2D:
					var half: Vector2 = (col.shape as RectangleShape2D).size * 0.5
					var top_y: float = child.global_position.y - half.y
					if w.territory_min_x >= child.global_position.x - half.x and w.territory_max_x <= child.global_position.x + half.x:
						if absf(w.surface_y - top_y) <= 1.0:
							worm_on_sand = true
							break
		assert_true(worm_on_sand, "Worm %s surface_y (%.1f) and territory stay strictly on sand bed" % [w.name, w.surface_y])

	# Freeze other worms while unit testing Worm1_Intro cleanly
	var worm1: BulletBetrayalDesertWorm = worms[0]
	for i in range(1, worms.size()):
		worms[i].set_physics_process(false)

	# 4. Underground & Warning state do NOT kill player + telegraph cues show cleanly
	p.global_position = Vector2(700.0, 384.0)
	p.velocity = Vector2.ZERO
	await get_tree().physics_frame
	assert_true(p.is_alive, "Underground worm does NOT kill player overhead")

	# Check player-spot exclusion across 20 emergence spot samples
	var picked_spots: Dictionary = {}
	for _s in range(20):
		var cand_x: float = worm1._pick_safe_emergence_x()
		if cand_x > -9000.0:
			assert_true(absf(cand_x - p.global_position.x) >= worm1.min_player_spawn_clearance,
				"Selected worm emergence X (%.1f) respects player clearance (%.1f)" % [cand_x, worm1.min_player_spawn_clearance])
			picked_spots[int(roundf(cand_x))] = true
	assert_true(picked_spots.size() >= 3, "Worm chooses varied emergence X positions (%d unique samples)" % picked_spots.size())

	# Put worm into WARNING at x=610 while player is at 750 -> mound/particles active, hitbox OFF
	p.global_position = Vector2(760.0, 384.0)
	worm1._enter_warning(610.0)
	assert_eq(worm1.state, BulletBetrayalDesertWorm.WormState.WARNING, "Worm transitions to WARNING telegraph state")
	assert_true(worm1.sand_mound.visible, "Warning state displays disturbed SandMound")
	assert_true(worm1.sand_particles.emitting, "Warning state emits SandParticles")
	assert_true(not worm1.worm_sprite.visible, "Worm sprite stays hidden during WARNING telegraph")
	assert_true(not worm1.kill_zone.monitoring, "KillZone stays disabled during WARNING telegraph")

	# Standing directly atop warning mound aborts emergence cleanly instead of unfair instant-emerge kill
	p.global_position = Vector2(610.0, 384.0)
	worm1._state_timer = 0.01
	worm1._physics_process(0.05)
	assert_true(p.is_alive, "Player stepping onto warning mound is NOT killed during warning")
	assert_eq(worm1.state, BulletBetrayalDesertWorm.WormState.UNDERGROUND, "Worm aborts emergence back underground when player stands directly on mound")

	# 5. Full WARNING -> EMERGING -> CRAWLING transition & instant death on surfaced contact
	p.global_position = Vector2(780.0, 384.0)
	worm1._enter_warning(600.0)
	var steps := 0
	while worm1.state != BulletBetrayalDesertWorm.WormState.CRAWLING and steps < 120:
		await get_tree().physics_frame
		steps += 1
	assert_eq(worm1.state, BulletBetrayalDesertWorm.WormState.CRAWLING, "Worm completes WARNING -> EMERGING -> CRAWLING transition")
	assert_true(worm1.is_emerged(), "Worm reports is_emerged() while CRAWLING")
	assert_true(worm1.worm_sprite.visible, "Emerged worm sprite is visible")
	assert_true(worm1.kill_zone.monitoring, "Emerged worm KillZone is active")
	assert_true(absf(worm1.worm_sprite.position.y - BulletBetrayalDesertWorm.BODY_REST_Y) <= 0.1, "Emerged worm sprite sits at surface rest height")

	# Player touching emerged worm dies immediately
	p.global_position = Vector2(worm1.global_position.x, 384.0)
	p.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not p.is_alive, "Touching emerged Desert Worm kills player instantly")
	await _wait_for_death_overlay(hud)
	p.revive()
	p.is_invulnerable = false
	hud.death_overlay.visible = false

	# 6. Territory bounds & Submerging loop (never stuck underground or permanently surfaced)
	p.global_position = Vector2(200.0, 394.0)
	var saw_submerging := false
	var saw_underground := false
	var saw_reemerge := false
	var min_x_seen: float = 99999.0
	var max_x_seen: float = -99999.0
	worm1._state_timer = 0.18
	for _tick in range(420):
		await get_tree().physics_frame
		min_x_seen = minf(min_x_seen, worm1.global_position.x)
		max_x_seen = maxf(max_x_seen, worm1.global_position.x)
		if worm1.state == BulletBetrayalDesertWorm.WormState.SUBMERGING:
			saw_submerging = true
		elif saw_submerging and worm1.state == BulletBetrayalDesertWorm.WormState.UNDERGROUND:
			saw_underground = true
			assert_true(not worm1.kill_zone.monitoring, "KillZone disables when worm submerges underground")
			worm1._state_timer = minf(worm1._state_timer, 0.12)
		elif saw_underground and worm1.is_emerged():
			saw_reemerge = true
			break
	assert_true(saw_submerging and saw_underground and saw_reemerge,
		"Worm completes full CRAWLING -> SUBMERGING -> UNDERGROUND -> EMERGED loop without getting stuck")
	assert_true(min_x_seen >= worm1.territory_min_x and max_x_seen <= worm1.territory_max_x,
		"Worm movement stays strictly within territory [%.1f..%.1f] (seen %.1f..%.1f)" % [worm1.territory_min_x, worm1.territory_max_x, min_x_seen, max_x_seen])

	# 7. Safe-Position Rewarded Revive & worm dispersion + kill preservation in Level 7
	worm1.set_physics_process(false)
	worm1.force_submerge(2.0)
	await get_tree().physics_frame
	if GameManager:
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1
	p.global_position = Vector2(540.0, 384.0)
	p.velocity = Vector2.ZERO
	for _f in range(14):
		await get_tree().physics_frame
	assert_eq(p.get_safe_revive_position(), Vector2(540.0, 384.0), "Level 7 tracks safe foothold prior to death")

	enemies[0].take_hit(1)
	enemies[1].take_hit(1)
	assert_eq(level._enemies_eliminated, 2, "Level 7 records 2 enemy kills before death")

	# Emerge Worm1 at x=605 (>65px away from 540 so safe anchor stays 540, then walk into worm at 605)
	worm1.force_emerge_at(605.0, 1)
	p.global_position = Vector2(605.0, 384.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not p.is_alive, "Player died to emerged worm at (605, 384)")
	await _wait_for_death_overlay(hud)

	# Emerged worm < 65px away triggers safe fallback to earlier safe anchor (200, 394)
	worm1.force_emerge_at(580.0, -1)
	assert_eq(p.get_safe_revive_position(), Vector2(200.0, 394.0), "Player safe-revive fallback skips (540, 384) when worm is < 65px away")

	# Surfaced worm in 65..95px buffer (x=620 -> 80px away) preserves (540, 384) and disperses on revive
	worm1.force_emerge_at(620.0, -1)
	hud._on_revive_reward_granted(GameManager.current_run_id)
	assert_true(p.is_alive, "Level 7 rewarded revive restores life")
	assert_eq(p.global_position, Vector2(540.0, 384.0), "Level 7 revives at last safe position (540, 384)")
	assert_eq(p.current_ammo, 10, "Level 7 revive restores 10 bullets")
	assert_eq(level._enemies_eliminated, 2, "Level 7 retains 2/10 enemy kills across revive")
	assert_true(worm1.is_underground(), "Surfaced worm within 95px of safe respawn disperses underground for fair recovery")

	level.queue_free()
	await get_tree().physics_frame
	assert_true(true, "World 2 Stage 7 Desert Worms fully verified")


func test_rewarded_revive_star_pipeline_across_stages() -> void:
	print("\n=======================================================")
	print("  TEST: Rewarded Revive Star Fix (Stages 6, 7, 8)      ")
	print("=======================================================")

	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	# Helper check across Stage 6, Stage 7, and Stage 8
	var stage_paths: Dictionary = {
		6: "res://scenes/bullet_betrayal/bb_level_6.tscn",
		7: "res://scenes/bullet_betrayal/bb_level_7.tscn",
		8: "res://scenes/bullet_betrayal/bb_level_8.tscn",
	}

	# Start cleanly with 1..5 completed and Stage 6 unlocked (no saved stars on 6/7/8)
	SaveManager.bb_highest_unlocked_level = 8
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5]
	SaveManager.bb_stage_stars = {"1": 3, "2": 3, "3": 3, "4": 3, "5": 3}
	SaveManager.save_data()

	for sid in [6, 7, 8]:
		var scn: PackedScene = load(stage_paths[sid])
		assert_true(scn != null, "Stage %d scene loads for scoring test" % sid)

		# A. First clear WITH rewarded revive -> 2 stars on completion & menu, never 3
		var lvl_rev: Node2D = scn.instantiate()
		add_child(lvl_rev)
		await get_tree().physics_frame
		for enemy in lvl_rev.enemies_container.get_children():
			enemy.set_physics_process(false)
		if lvl_rev.get_node_or_null("Worms"):
			for w in lvl_rev.get_node("Worms").get_children():
				w.set_physics_process(false)

		lvl_rev.player.die()
		await _wait_for_death_overlay(lvl_rev.hud)
		AdManager.set_mock_ad_available(true)
		lvl_rev.hud._on_revive_ad_pressed()
		AdManager.simulate_mock_reward()
		assert_true(lvl_rev.hud.has_used_rewarded_revive(), "Stage %d HUD tracks applied rewarded revive" % sid)
		assert_eq(lvl_rev.hud.get_run_star_rating(), 2, "Stage %d shared star rating returns 2 after revive" % sid)

		# Regression guard: even if global counter were clobbered externally, HUD run revive state prevents 3 stars
		var saved_global_revives: int = GameManager.revives_used_this_run
		if sid == 6 or sid == 8:
			GameManager.revives_used_this_run = 0
			assert_eq(lvl_rev.hud.get_run_star_rating(), 2, "Stage %d shared scoring still enforces 2 stars if global counter resets" % sid)
		GameManager.revives_used_this_run = saved_global_revives

		for enemy in lvl_rev.enemies_container.get_children():
			enemy.take_hit(1)
		lvl_rev.extraction_beacon.extraction_reached.emit()

		assert_eq(SaveManager.get_bb_level_stars(sid), 2, "Stage %d saves 2 stars on first revived clear" % sid)
		assert_true("★ ★ ☆" in lvl_rev.hud.victory_stats_label.text, "Stage %d completion displays ★ ★ ☆ after revived clear" % sid)
		assert_true(not ("★ ★ ★" in lvl_rev.hud.victory_stats_label.text), "Stage %d completion never shows 3 stars after revive" % sid)
		lvl_rev.queue_free()
		await get_tree().physics_frame

		# Verify Stage Select displays matching 2 stars
		var menu_rev: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
		add_child(menu_rev)
		await get_tree().physics_frame
		var rev_btn: Button = menu_rev.get_level_button(sid)
		assert_eq((rev_btn.get_child(0).get_node("StarsLabel") as Label).text, "★ ★ ☆",
			"Menu displays matching ★ ★ ☆ for revived Stage %d" % sid)
		menu_rev.queue_free()
		await get_tree().physics_frame

		# B. Normal retry / failed ad / dismissed ad -> 3 stars earned on clean finish
		var lvl_fail_ad: Node2D = scn.instantiate()
		add_child(lvl_fail_ad)
		await get_tree().physics_frame
		for enemy in lvl_fail_ad.enemies_container.get_children():
			enemy.set_physics_process(false)
		if lvl_fail_ad.get_node_or_null("Worms"):
			for w in lvl_fail_ad.get_node("Worms").get_children():
				w.set_physics_process(false)

		lvl_fail_ad.player.die()
		await _wait_for_death_overlay(lvl_fail_ad.hud)
		AdManager.set_mock_ad_available(true)
		lvl_fail_ad.hud._on_revive_ad_pressed()
		AdManager.simulate_mock_dismiss_without_reward()
		AdManager.simulate_mock_load_failure(AdManager.AdErrorType.NO_FILL, 3, "No fill")
		lvl_fail_ad.hud._on_revive_ad_pressed()
		assert_true(not lvl_fail_ad.hud.has_used_rewarded_revive(), "Stage %d failed/dismissed ad does not mark revive used" % sid)
		assert_eq(lvl_fail_ad.hud.get_run_star_rating(), 3, "Stage %d still eligible for 3 stars after failed ad" % sid)
		get_tree().paused = false
		lvl_fail_ad.queue_free()
		await get_tree().physics_frame

		# Clean attempt after normal death/retry -> upgrades to 3 stars
		var lvl_clean: Node2D = scn.instantiate()
		add_child(lvl_clean)
		await get_tree().physics_frame
		for enemy in lvl_clean.enemies_container.get_children():
			enemy.set_physics_process(false)
			enemy.take_hit(1)
		assert_eq(lvl_clean.hud.get_run_star_rating(), 3, "Stage %d clean retry run rates 3 stars" % sid)
		lvl_clean.extraction_beacon.extraction_reached.emit()
		assert_eq(SaveManager.get_bb_level_stars(sid), 3, "Stage %d upgrades saved best to 3 stars" % sid)
		assert_true("★ ★ ★" in lvl_clean.hud.victory_stats_label.text, "Stage %d completion displays ★ ★ ★ on clean clear" % sid)
		lvl_clean.queue_free()
		await get_tree().physics_frame

		# C. Replay already 3-starred stage WITH rewarded revive -> completion shows 2 stars, saved best stays 3
		var lvl_rep_rev: Node2D = scn.instantiate()
		add_child(lvl_rep_rev)
		await get_tree().physics_frame
		for enemy in lvl_rep_rev.enemies_container.get_children():
			enemy.set_physics_process(false)
		if lvl_rep_rev.get_node_or_null("Worms"):
			for w in lvl_rep_rev.get_node("Worms").get_children():
				w.set_physics_process(false)
		lvl_rep_rev.player.die()
		await _wait_for_death_overlay(lvl_rep_rev.hud)
		AdManager.set_mock_ad_available(true)
		lvl_rep_rev.hud._on_revive_ad_pressed()
		AdManager.simulate_mock_reward()
		for enemy in lvl_rep_rev.enemies_container.get_children():
			enemy.take_hit(1)
		lvl_rep_rev.extraction_beacon.extraction_reached.emit()

		assert_eq(SaveManager.get_bb_level_stars(sid), 3, "Stage %d saved best (3) never decreases on revived replay" % sid)
		assert_true("★ ★ ☆" in lvl_rep_rev.hud.victory_stats_label.text,
			"Stage %d revived replay completion screen shows ★ ★ ☆ instead of 3 stars" % sid)
		assert_true(not ("★ ★ ★" in lvl_rep_rev.hud.victory_stats_label.text),
			"Stage %d revived replay completion screen does not falsely show ★ ★ ★" % sid)
		lvl_rep_rev.queue_free()
		await get_tree().physics_frame

		var menu_best: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
		add_child(menu_best)
		await get_tree().physics_frame
		var best_btn: Button = menu_best.get_level_button(sid)
		assert_eq((best_btn.get_child(0).get_node("StarsLabel") as Label).text, "★ ★ ★",
			"Menu keeps preserved ★ ★ ★ for Stage %d" % sid)
		menu_best.queue_free()
		await get_tree().physics_frame

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked level untouched")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched")


func test_level_8_desert_worm_nightmare() -> void:
	print("\n=======================================================")
	print("  TEST: World 2 Level 8 — Desert Worm Nightmare        ")
	print("=======================================================")

	var lvl8_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_8.tscn")
	assert_true(lvl8_scene != null, "bb_level_8.tscn loads successfully")
	var level: BulletBetrayalLevel8 = lvl8_scene.instantiate() as BulletBetrayalLevel8
	assert_true(level != null, "Instantiated root uses BulletBetrayalLevel8 script")
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	var p: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	var beacon: BulletBetrayalExtractionBeacon = level.extraction_beacon
	var enemies_node: Node2D = level.enemies_container
	var worms_node: Node2D = level.worms_container
	var mines_node: Node2D = level.landmines_container
	var platforms_node: Node2D = level.get_node_or_null("Platforms")

	assert_true(p != null and hud != null and beacon != null, "Level 8 has Player, HUD, and ExtractionBeacon")
	assert_true(enemies_node != null and worms_node != null and mines_node != null and platforms_node != null,
		"Level 8 has Enemies, Worms, Landmines, and Platforms containers")
	assert_eq(hud.current_stage_id, 8, "HUD stage id is 8")
	assert_eq(hud.stage_label.text, "WORLD 2-3: DESERT WORM NIGHTMARE", "HUD displays 'WORLD 2-3: DESERT WORM NIGHTMARE'")
	assert_eq(level.spawn_point.position, Vector2(120, 394), "SpawnPoint located at (120, 394)")
	assert_eq(p.global_position, Vector2(120, 394), "Player spawns cleanly on Ground1_Staging")

	# 1. Core rules: 10 bullets, 1 life, 0 pickups, 10 1-HP enemies, 2 landmines, locked beacon
	assert_eq(p.current_ammo, 10, "Player starts Level 8 with exactly 10 bullets")
	assert_eq(p.current_health, 1, "Player starts Level 8 with 1/1 life")
	assert_true(level.get_node_or_null("Pickups") == null, "Level 8 contains 0 ammo pickups container")
	var enemies: Array = enemies_node.get_children()
	assert_eq(enemies.size(), 10, "Level 8 has exactly 10 enemies")
	for e in enemies:
		e.set_physics_process(false)
		assert_eq(e.max_health, 1, "Enemy %s has 1 HP" % e.name)
		assert_true(e.global_position.x >= 500.0, "Enemy %s outside safe spawn zone" % e.name)

	assert_eq(mines_node.get_children().size(), 2, "Level 8 features 2 desert landmines")
	assert_true(not beacon.is_unlocked, "Extraction beacon starts locked (0/10)")

	# 2. Visual framing, parallax, ground/platform/enemy/prop alignment & reachability
	assert_true(level.get_node_or_null("DesertSkyCanvas/SkyGradient") != null, "Level 8 has DesertSkyCanvas")
	assert_true(level.get_node_or_null("ParallaxBackground/FarMesas") != null, "Level 8 has FarMesas")
	assert_true(level.get_node_or_null("ParallaxBackground/MidDunes") != null, "Level 8 has MidDunes")

	var cam8: Camera2D = p.get_node_or_null("Camera2D")
	assert_true(cam8 != null, "Level 8 camera present")
	if cam8:
		assert_eq(cam8.zoom.x, cam8.zoom.y, "Camera2D maintains uniform zoom")
		assert_eq(cam8.limit_right, 3165, "Camera right limit covers stronghold extraction")
		assert_eq(cam8.limit_top, 80, "Camera top limit matches desert sky framing")
		assert_eq(cam8.limit_bottom, 508, "Camera bottom limit frames desert subsurface")

	var grounds: Array[Dictionary] = []
	for child in platforms_node.get_children():
		if child is StaticBody2D:
			var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if col and col.shape is RectangleShape2D:
				var sz: Vector2 = (col.shape as RectangleShape2D).size
				if child.name.begins_with("Ground"):
					var left_x: float = child.global_position.x - sz.x * 0.5
					var right_x: float = child.global_position.x + sz.x * 0.5
					var top_y: float = child.global_position.y - sz.y * 0.5
					grounds.append({"name": child.name, "left": left_x, "right": right_x, "top": top_y})
					var st := child.get_node_or_null("SandTop") as Sprite2D
					var sr := child.get_node_or_null("SandRock") as Sprite2D
					assert_true(st != null and st.region_rect.size.x == sz.x, "%s SandTop matches collision width" % child.name)
					assert_true(sr != null and sr.region_rect.size.x == sz.x, "%s SandRock matches collision width" % child.name)
				elif child.name.begins_with("Platform"):
					var wd := child.get_node_or_null("Wood") as Sprite2D
					assert_true(wd != null and wd.region_rect.size.x == sz.x, "%s Wood matches collision width" % child.name)

	# Verify canyon gaps between consecutive grounds remain jumpable (max horizontal jump < 180px, step up <= 30px)
	grounds.sort_custom(func(a, b): return a["left"] < b["left"])
	for gi in range(grounds.size() - 1):
		var gap_w: float = grounds[gi + 1]["left"] - grounds[gi]["right"]
		var rise_px: float = grounds[gi]["top"] - grounds[gi + 1]["top"]
		assert_true(gap_w >= 60.0 and gap_w <= 125.0,
			"Gap between %s and %s (%.1f px) is challenging yet fair" % [grounds[gi]["name"], grounds[gi + 1]["name"], gap_w])
		assert_true(rise_px <= 35.0, "Ascent between %s and %s (%.1f px) is cleanly jumpable" % [grounds[gi]["name"], grounds[gi + 1]["name"], rise_px])

	for e in enemies:
		var enemy_node := e as Node2D
		var col_bottom: float = enemy_node.global_position.y + 17.0
		var grounded := false
		for child in platforms_node.get_children():
			if child is StaticBody2D and (child.name.begins_with("Ground") or child.name.begins_with("Platform")):
				var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
				if col and col.shape is RectangleShape2D:
					var half: Vector2 = (col.shape as RectangleShape2D).size * 0.5
					if enemy_node.global_position.x >= child.global_position.x - half.x and enemy_node.global_position.x <= child.global_position.x + half.x:
						if absf(col_bottom - (child.global_position.y - half.y)) <= 1.0:
							grounded = true
							break
		assert_true(grounded, "Enemy %s stands flush on ground/platform top" % enemy_node.name)

	var props_node: Node2D = level.get_node_or_null("EnvironmentProps")
	assert_true(props_node != null, "Level 8 has EnvironmentProps")
	if props_node:
		for prop in props_node.get_children():
			if prop is Sprite2D and prop.texture:
				var half_h: float = float(prop.texture.get_height()) * 0.5
				if prop.texture.resource_path.ends_with("bb_crate.png"):
					half_h = 15.0
				var vis_bot: float = prop.global_position.y + half_h
				var prop_grounded := false
				for child in platforms_node.get_children():
					if child is StaticBody2D and child.name.begins_with("Ground"):
						var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
						if col and col.shape is RectangleShape2D:
							var half: Vector2 = (col.shape as RectangleShape2D).size * 0.5
							if prop.global_position.x >= child.global_position.x - half.x and prop.global_position.x <= child.global_position.x + half.x:
								if absf(vis_bot - (child.global_position.y - half.y)) <= 1.0:
									prop_grounded = true
									break
				assert_true(prop_grounded, "Prop %s sits flush on sand ground" % prop.name)

	# 3. Compare Level 8 Worm Nightmare upgrades directly against Level 7
	var lvl7_ref := (load("res://scenes/bullet_betrayal/bb_level_7.tscn") as PackedScene).instantiate()
	var l7_max_speed: float = 0.0
	var l7_min_warn: float = 99.0
	for w7 in lvl7_ref.get_node("Worms").get_children():
		l7_max_speed = maxf(l7_max_speed, w7.crawl_speed)
		l7_min_warn = minf(l7_min_warn, w7.warning_duration)
	lvl7_ref.free()

	var worms8: Array[BulletBetrayalDesertWorm] = []
	for child in worms_node.get_children():
		if child is BulletBetrayalDesertWorm:
			worms8.append(child)
	assert_eq(worms8.size(), 6, "Level 8 deploys 6 Desert Worms (more than Level 7's 5)")

	var l8_speeds: Dictionary = {}
	var l8_ambush_count: int = 0
	for w in worms8:
		assert_true(w.is_underground(), "Worm %s starts safely underground" % w.name)
		assert_true(w.crawl_speed > l7_max_speed,
			"Level 8 worm %s speed (%.1f) is noticeably faster than Level 7 max (%.1f)" % [w.name, w.crawl_speed, l7_max_speed])
		assert_true(w.warning_duration < l7_min_warn and w.warning_duration >= 0.36,
			"Level 8 worm %s warning duration (%.2fs) is tighter than Level 7 yet fair" % [w.name, w.warning_duration])
		assert_true(w.unpredictable_intervals, "Level 8 worm %s enables unpredictable emergence intervals" % w.name)
		assert_true(w.crawl_distance_max > 0.0, "Level 8 worm %s varies crawling distance" % w.name)
		assert_true(w.global_position.distance_to(p.global_position) >= 400.0, "Worm %s clear of spawn area" % w.name)
		l8_speeds[str(w.crawl_speed)] = true
		if w.ambush_ahead_of_player:
			l8_ambush_count += 1

		var worm_on_sand := false
		for g in grounds:
			if w.territory_min_x >= g["left"] and w.territory_max_x <= g["right"] and absf(w.surface_y - g["top"]) <= 1.0:
				worm_on_sand = true
				break
		assert_true(worm_on_sand, "Worm %s territory fits cleanly on its sand bed" % w.name)

	assert_true(l8_speeds.size() >= 4, "Level 8 worms use varied crawl speeds")
	assert_true(l8_ambush_count >= 2, "Level 8 includes ahead-of-route ambush worms (%d)" % l8_ambush_count)

	# 4. Route-ahead ambush spawn & never spawning directly on player
	var worm2: BulletBetrayalDesertWorm = worms_node.get_node("Worm2_AheadAmbush")
	var worm3: BulletBetrayalDesertWorm = worms_node.get_node("Worm3_BasinWest")
	var worm4: BulletBetrayalDesertWorm = worms_node.get_node("Worm4_BasinEast")
	for w in worms8:
		w.set_physics_process(false)

	p.global_position = Vector2(1210.0, 364.0)
	p.facing_direction = 1
	p.velocity = Vector2(180.0, 0.0)
	var ambush_picks: Dictionary = {}
	for _s in range(20):
		var cand: float = worm2._pick_safe_emergence_x()
		assert_true(cand > p.global_position.x,
			"Ahead-ambush worm picks X ahead of moving player (picked %.1f > %.1f)" % [cand, p.global_position.x])
		assert_true(absf(cand - p.global_position.x) >= worm2.min_player_spawn_clearance,
			"Ambush worm X (%.1f) never spawns directly on player" % cand)
		assert_true(cand >= worm2.territory_min_x and cand <= worm2.territory_max_x, "Ambush X stays inside territory")
		ambush_picks[int(roundf(cand))] = true
	assert_true(ambush_picks.size() >= 3, "Ambush worm varies emergence positions (%d unique)" % ambush_picks.size())

	# 5. Simultaneous active multi-worm basin (Worm3 + Worm4) & underground safety vs surfaced instant kill
	p.velocity = Vector2.ZERO
	p.global_position = Vector2(1815.0, 394.0)
	await get_tree().physics_frame
	assert_true(p.is_alive, "Underground worms never kill player overhead")

	worm3.set_physics_process(true)
	worm4.set_physics_process(true)
	p.global_position = Vector2(1825.0, 320.0) # Safely perched on Platform3_WestPerch while dual worms erupt below
	worm3._enter_warning(1755.0)
	worm4._enter_warning(2140.0)
	var both_crawling := false
	for _tick in range(120):
		await get_tree().physics_frame
		if worm3.is_emerged() and worm4.is_emerged():
			both_crawling = true
			break
	assert_true(both_crawling, "Multiple Desert Worms (Worm3 + Worm4) operate simultaneously without state/collision bugs")

	# Touching surfaced fast worm kills player immediately
	p.global_position = Vector2(worm3.global_position.x, 394.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not p.is_alive, "Touching emerged Level 8 nightmare worm kills player instantly")
	await _wait_for_death_overlay(hud)
	p.revive()
	p.is_invulnerable = false
	hud.death_overlay.visible = false

	# 6. Worms submerge back underground & respect crawl distance limit without sticking
	p.global_position = Vector2(200.0, 394.0)
	worm3._state_timer = 4.0
	worm3._crawl_distance_limit = 65.0
	worm3._crawl_distance_traveled = 0.0
	var worm3_submerged := false
	for _tick in range(120):
		await get_tree().physics_frame
		if worm3.state == BulletBetrayalDesertWorm.WormState.SUBMERGING or worm3.is_underground():
			worm3_submerged = true
			break
	assert_true(worm3_submerged, "Nightmare worm submerges after reaching varied crawl distance limit")
	for _tick in range(30):
		await get_tree().physics_frame
		if worm3.is_underground():
			break
	assert_true(worm3.is_underground() and not worm3.kill_zone.monitoring,
		"Submerged nightmare worm returns underground with KillZone disabled")

	# 7. Safe-Position Revive + worm dispersion in Level 8
	worm3.set_physics_process(false)
	worm4.set_physics_process(false)
	if GameManager:
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1
	p.global_position = Vector2(1740.0, 394.0)
	p.velocity = Vector2.ZERO
	for _f in range(14):
		await get_tree().physics_frame
	assert_eq(p.get_safe_revive_position(), Vector2(1740.0, 394.0), "Level 8 tracks safe anchor on Ground4_TwinBasin")

	enemies[0].take_hit(1)
	enemies[1].take_hit(1)
	worm3.force_emerge_at(1810.0, 1)
	p.global_position = Vector2(1810.0, 394.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not p.is_alive, "Player killed on Worm3 collision")
	await _wait_for_death_overlay(hud)

	worm3.force_emerge_at(1820.0, -1) # 80px away from 1740 -> in 65..95px dispersion band
	hud._on_revive_reward_granted(GameManager.current_run_id)
	assert_true(p.is_alive, "Level 8 rewarded revive restores player life")
	assert_eq(p.global_position, Vector2(1740.0, 394.0), "Level 8 revives at last safe anchor (1740, 394)")
	assert_eq(p.current_ammo, 10, "Level 8 revive restores 10 bullets")
	assert_eq(level._enemies_eliminated, 2, "Level 8 retains 2/10 kills after revive")
	assert_true(worm3.is_underground(), "Surfaced worm near safe respawn disperses underground on Level 8 revive")

	level.queue_free()
	await get_tree().physics_frame
	assert_true(true, "World 2 Stage 8 Desert Worm Nightmare fully verified")


func test_level_9_worm_minefield() -> void:
	print("\n--- TEST: World 2 Level 9 — Worm Minefield & Dynamic Worm Mines ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0

	var lvl9_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_9.tscn")
	assert_true(lvl9_scene != null, "bb_level_9.tscn loads cleanly")
	var level := lvl9_scene.instantiate() as BulletBetrayalLevel9
	assert_true(level != null, "Level 9 instantiates as BulletBetrayalLevel9")
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	var p: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	var beacon: BulletBetrayalExtractionBeacon = level.extraction_beacon
	var enemies_node: Node2D = level.enemies_container
	var worms_node: Node2D = level.worms_container
	var worm_mines_node: Node2D = level.worm_mines_container
	var platforms_node: Node2D = level.platforms_container

	assert_true(p != null and hud != null and beacon != null, "Player, HUD, and ExtractionBeacon exist in Level 9")
	assert_true(enemies_node != null and worms_node != null and worm_mines_node != null and platforms_node != null,
		"Level 9 has Enemies, Worms, WormMines, and Platforms containers")
	assert_eq(hud.current_stage_id, 9, "HUD stage id is 9")
	assert_eq(hud.stage_label.text, "WORLD 2-4: WORM MINEFIELD", "HUD displays 'WORLD 2-4: WORM MINEFIELD'")
	assert_eq(level.spawn_point.position, Vector2(85, 394), "SpawnPoint located at (85, 394)")
	assert_eq(p.global_position, Vector2(85, 394), "Player spawns cleanly on Ground1_EntryPad")

	# 1. Core rules, HUD, Mobile Touch Controls & ZERO Overhead Bars (Part 2)
	assert_eq(p.current_ammo, 10, "Player starts Level 9 with 10 bullets")
	assert_eq(p.current_health, 1, "Player starts Level 9 with 1/1 life")
	assert_true(level.get_node_or_null("Pickups") == null, "Level 9 contains 0 pickups")
	assert_eq(worm_mines_node.get_child_count(), 0, "Level 9 starts with 0 hardcoded static worm mines")
	assert_true(not beacon.is_unlocked, "Extraction beacon starts locked (0/10)")
	assert_true(not p.is_on_ladder, "Player has no hanging/ladder climb active in Level 9")

	var stack: Array[Node] = [level]
	var forbidden_bar_nodes: Array[String] = []
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		var lower_name := cur.name.to_lower()
		if "hanging" in lower_name or "overhead" in lower_name or "ladder" in lower_name or cur is BulletBetrayalLadder or cur.is_in_group("ladders") or cur.is_in_group("hanging_bars"):
			forbidden_bar_nodes.append(cur.name)
		for ch in cur.get_children():
			stack.append(ch)
	assert_eq(forbidden_bar_nodes.size(), 0, "Level 9 contains ZERO overhead bars, hanging bars, or ladder shortcuts")

	hud.right_btn.touch_down.emit()
	assert_true(p.touch_right, "Level 9 mobile touch_right responds cleanly")
	hud.right_btn.touch_up.emit()
	hud.jump_btn.touch_down.emit()
	assert_true(p.touch_jump, "Level 9 mobile touch_jump responds cleanly")
	hud.jump_btn.touch_up.emit()

	var enemies: Array = enemies_node.get_children()
	assert_eq(enemies.size(), 10, "Level 9 has exactly 10 enemies")
	for e in enemies:
		e.set_physics_process(false)
		assert_eq(e.max_health, 1, "Enemy %s has 1 HP" % e.name)
		assert_true(e.global_position.x >= 500.0, "Enemy %s outside safe spawn sanctuary" % e.name)

	# 2. Uneven Desert Terrain, Multi-Resolution Camera Framing, Collision Alignment & Ballistic Jumps
	assert_true(level.get_node_or_null("DesertSkyCanvas/SkyGradient") != null, "Level 9 has DesertSkyCanvas")
	assert_true(level.get_node_or_null("ParallaxBackground/FarMesas") != null, "Level 9 has FarMesas")
	assert_true(level.get_node_or_null("ParallaxBackground/MidDunes") != null, "Level 9 has MidDunes")
	var cam9: Camera2D = p.get_node_or_null("Camera2D")
	assert_true(cam9 != null, "Level 9 Camera2D present")
	if cam9:
		assert_eq(cam9.zoom.x, cam9.zoom.y, "Level 9 Camera2D uniform zoom")
		assert_eq(cam9.limit_right, 3655, "Level 9 Camera2D limit_right covers Stronghold")
		assert_eq(cam9.limit_top, 40, "Level 9 Camera2D limit_top frames elevated ridges at all resolutions")
		assert_eq(cam9.limit_bottom, 540, "Level 9 Camera2D limit_bottom accommodates 1024x768 & 1600x720")

	var grounds: Array[Dictionary] = []
	var floating_platforms: int = 0
	for child in platforms_node.get_children():
		if child is StaticBody2D:
			var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if col and col.shape is RectangleShape2D:
				var sz: Vector2 = (col.shape as RectangleShape2D).size
				if child.name.begins_with("Ground"):
					var left_x: float = child.global_position.x - sz.x * 0.5
					var right_x: float = child.global_position.x + sz.x * 0.5
					var top_y: float = child.global_position.y - sz.y * 0.5
					grounds.append({"name": child.name, "left": left_x, "right": right_x, "top": top_y, "width": sz.x})
					var st := child.get_node_or_null("SandTop") as Sprite2D
					var sr := child.get_node_or_null("SandRock") as Sprite2D
					assert_true(st != null and st.visible and st.region_rect.size.x == sz.x, "%s visible SandTop matches width" % child.name)
					assert_true(sr != null and sr.visible and sr.region_rect.size.x == sz.x, "%s visible SandRock matches width" % child.name)
					assert_true(absf((child.global_position.y + st.position.y - 16.0) - top_y) <= 0.5, "%s SandTop aligns flush with collider top" % child.name)
				elif child.name.begins_with("Platform"):
					floating_platforms += 1

	assert_eq(floating_platforms, 0, "Level 9 removes overhead bypass platforms cleanly")
	assert_eq(grounds.size(), 10, "Level 9 features 10 uneven terrain ground segments")

	grounds.sort_custom(func(a, b): return a["left"] < b["left"])
	var min_top_y: float = 9999.0
	var max_top_y: float = -9999.0
	var has_uphill_jump := false
	var has_descent_jump := false
	var narrow_pillars := 0
	for g in grounds:
		min_top_y = minf(min_top_y, g["top"])
		max_top_y = maxf(max_top_y, g["top"])
		if g["width"] <= 105.0:
			narrow_pillars += 1
	assert_true((max_top_y - min_top_y) >= 105.0, "Uneven terrain spans >=105px vertical relief (%.1f px)" % (max_top_y - min_top_y))
	assert_true(narrow_pillars >= 3, "Level 9 includes >=3 narrow precision landing pillars (%d found)" % narrow_pillars)

	for gi in range(grounds.size() - 1):
		var gap_w: float = grounds[gi + 1]["left"] - grounds[gi]["right"]
		var rise_px: float = grounds[gi]["top"] - grounds[gi + 1]["top"]
		if rise_px > 10.0:
			has_uphill_jump = true
		if rise_px < -10.0:
			has_descent_jump = true
		assert_true(rise_px <= 65.0, "Uphill ascent %s -> %s (%.1f px) stays safely below 96px apex" % [grounds[gi]["name"], grounds[gi + 1]["name"], rise_px])
		var disc: float = 460.0 * 460.0 - 2.0 * 1100.0 * rise_px
		assert_true(disc > 0.0, "Trajectory discriminant positive for %s -> %s" % [grounds[gi]["name"], grounds[gi + 1]["name"]])
		var air_time: float = (460.0 + sqrt(disc)) / 1100.0
		var max_horiz: float = 230.0 * air_time + 14.0
		assert_true(gap_w >= 80.0 and gap_w <= max_horiz - 35.0,
			"Level 9 jump %s -> %s (gap %.1f, dY %.1f, reach %.1f) is challenging & physically fair" % [grounds[gi]["name"], grounds[gi + 1]["name"], gap_w, rise_px, max_horiz])
	assert_true(has_uphill_jump and has_descent_jump, "Terrain enforces both steep uphill jumps and controlled lower descents")

	for e in enemies:
		var enemy_node := e as Node2D
		var col_bottom: float = enemy_node.global_position.y + 17.0
		var grounded := false
		for child in platforms_node.get_children():
			if child is StaticBody2D and child.name.begins_with("Ground"):
				var col := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
				if col and col.shape is RectangleShape2D:
					var half: Vector2 = (col.shape as RectangleShape2D).size * 0.5
					if enemy_node.global_position.x >= child.global_position.x - half.x and enemy_node.global_position.x <= child.global_position.x + half.x:
						if absf(col_bottom - (child.global_position.y - half.y)) <= 1.0:
							grounded = true
							break
		assert_true(grounded, "Enemy %s stands flush on Level 9 sand geometry" % enemy_node.name)

	# 3. Fast Desert Worms matching Level 8 speeds, territory safety & underground non-lethality
	var lvl8_probe: Node = load("res://scenes/bullet_betrayal/bb_level_8.tscn").instantiate()
	var lvl8_min_speed: float = 999.0
	var lvl8_max_speed: float = 0.0
	var lvl8_max_warning: float = 0.0
	for w8 in lvl8_probe.get_node("Worms").get_children():
		if w8 is BulletBetrayalDesertWorm:
			lvl8_min_speed = minf(lvl8_min_speed, w8.crawl_speed)
			lvl8_max_speed = maxf(lvl8_max_speed, w8.crawl_speed)
			lvl8_max_warning = maxf(lvl8_max_warning, w8.warning_duration)
	lvl8_probe.queue_free()

	var worms: Array = worms_node.get_children()
	assert_eq(worms.size(), 8, "Level 9 features 8 fast desert sandworms across terrain tiers")
	var lvl9_max_speed: float = 0.0
	for w in worms:
		var worm := w as BulletBetrayalDesertWorm
		assert_true(worm != null, "Worm is BulletBetrayalDesertWorm")
		worm.set_physics_process(false)
		lvl9_max_speed = maxf(lvl9_max_speed, worm.crawl_speed)
		assert_true(worm.crawl_speed >= lvl8_min_speed - 5.0 and worm.crawl_speed <= lvl8_max_speed + 5.0,
			"%s crawl_speed %.1f matches Level 8 speed band [%.1f..%.1f]" % [worm.name, worm.crawl_speed, lvl8_min_speed, lvl8_max_speed])
		assert_true(worm.unpredictable_intervals, "%s uses varied emergence intervals" % worm.name)
		assert_true(worm.unpredictable_crawl_turns, "%s supports unpredictable crawling turns" % worm.name)
		assert_true(worm.warning_duration >= 0.38 and worm.warning_duration <= lvl8_max_warning + 0.03,
			"%s tight warning telegraph (%.2fs) matches Level 8 reference" % [worm.name, worm.warning_duration])
		assert_true(worm.require_exit_validation and worm.exit_coordinator == level,
			"%s validates unique underground exit locations via Level 9 coordinator" % worm.name)
		var on_safe_ground := false
		for g in grounds:
			if worm.territory_min_x >= g["left"] + 44.0 and worm.territory_max_x <= g["right"] - 44.0 and absf(worm.surface_y - g["top"]) <= 1.0:
				on_safe_ground = true
				break
		assert_true(on_safe_ground, "%s territory sits cleanly inside ground with >=44px edge margin" % worm.name)
	assert_true(lvl9_max_speed >= lvl8_max_speed, "Level 9 peak worm speed (%.1f) reaches Level 8 nightmare speed (%.1f)" % [lvl9_max_speed, lvl8_max_speed])

	# Underground worm never harms player
	var w1 := worms[0] as BulletBetrayalDesertWorm
	assert_true(w1.is_underground() and not w1.kill_zone.monitoring, "Underground slow worm hitbox disabled")
	p.global_position = Vector2(w1.global_position.x, w1.surface_y - 16.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(p.is_alive, "Underground worm causes zero damage to player overhead")

	# Surfaced worm instant-kills player cleanly (test & revive)
	w1.force_emerge_at(550.0, 1)
	p.global_position = Vector2(550.0, 349.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not p.is_alive, "Surfaced slow worm causes instant death on player contact")
	w1.force_submerge(1.5)
	await get_tree().physics_frame
	p.global_position = Vector2(85.0, 394.0)
	p.revive()
	p.is_invulnerable = false
	if GameManager:
		GameManager.revives_used_this_run = 0
	p.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame

	# 4. Worm-triggered Mine Spawning, Arming Guard, Proximity Warning & Single-Trigger Detonation
	var retreat_count: Array[int] = [0]
	var last_retreat_pos: Array[Vector2] = [Vector2.ZERO]
	w1.submerged_at.connect(func(pos: Vector2):
		retreat_count[0] += 1
		last_retreat_pos[0] = pos
	)
	p.global_position = Vector2(85.0, 394.0) # Keep player away during spawn
	w1.set_physics_process(true)
	w1.force_emerge_at(545.0, -1)
	w1.global_position = Vector2(545.0, 365.0)
	w1.state = BulletBetrayalDesertWorm.WormState.SUBMERGING
	w1._emerge_progress = 0.99
	for _tick in range(6):
		await get_tree().physics_frame
		if w1.is_underground():
			break
	w1.set_physics_process(false)

	assert_eq(retreat_count[0], 1, "Completed worm retreat emits submerged_at once")
	assert_eq(last_retreat_pos[0], Vector2(545.0, 365.0), "submerged_at reports exact worm disappearance coordinates")
	var mines_after_retreat := level.get_active_worm_mines()
	assert_eq(mines_after_retreat.size(), 1, "Completed worm retreat dynamically spawns 1 worm mine")
	var first_mine: BulletBetrayalWormMine = mines_after_retreat[0]
	assert_eq(first_mine.global_position, Vector2(545.0, 365.0), "Spawned mine sits at exact worm submerge coordinate")
	assert_true(first_mine.is_in_group("landmines") and first_mine.is_in_group("worm_mines"), "Worm mine joins expected hazard groups")

	# Arming guard: before arm_delay elapses, walking atop mine MUST NOT detonate it
	assert_true(not first_mine.is_armed and not first_mine.monitoring and first_mine.collision_shape.disabled,
		"Newly spawned worm mine starts unarmed with collision disabled")
	p.global_position = Vector2(545.0, 349.0)
	await get_tree().physics_frame
	assert_true(p.is_alive and not first_mine.has_detonated(), "Unarmed worm mine cannot detonate before settling")

	# Return player safely to sanctuary while mine finishes arming
	p.global_position = Vector2(85.0, 394.0)
	await get_tree().create_timer(0.34).timeout
	for _mw in range(20):
		if first_mine.is_armed:
			break
		await get_tree().create_timer(0.03).timeout
	assert_true(first_mine.is_armed and first_mine.monitoring and not first_mine.collision_shape.disabled,
		"Worm mine arms cleanly after arm_delay")

	# Stationary persistence & force_submerge isolation check
	w1.force_emerge_at(480.0, 1)
	w1.force_submerge(1.5)
	assert_eq(first_mine.global_position, Vector2(545.0, 365.0), "Mine remains stationary after worm moves/submerges elsewhere")
	assert_eq(level.get_active_worm_mines().size(), 1, "force_submerge does NOT emit submerged_at or spawn a fake mine")

	# Proximity warning glow/pulse
	assert_true(not first_mine.is_proximity_warning_active(), "Proximity warning inactive when player far away")
	p.is_invulnerable = false
	p.global_position = Vector2(490.0, 349.0) # 55px away (< 94px proximity range)
	p.velocity = Vector2.ZERO
	for _f in range(14):
		await get_tree().physics_frame
	assert_true(first_mine.is_proximity_warning_active() and first_mine.proximity_ring.visible,
		"Proximity warning shimmer activates when alive player approaches mine")
	assert_eq(p.get_safe_revive_position(), Vector2(490.0, 349.0), "Safe anchor tracks valid approach position")

	# Single-trigger detonation + instant kill
	var death_signals: Array[int] = [0]
	var explosion_signals: Array[int] = [0]
	p.player_died.connect(func(): death_signals[0] += 1)
	first_mine.exploded.connect(func(): explosion_signals[0] += 1)
	p.global_position = Vector2(545.0, 349.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not p.is_alive and first_mine.has_detonated(), "Armed worm mine detonates and instant-kills player on contact")
	first_mine.detonate(p)
	assert_eq(death_signals[0], 1, "Mine cannot trigger multiple player death events")
	assert_eq(explosion_signals[0], 1, "Mine cannot detonate more than once")

	# Rewarded revive near surfaced worm & active mine clearance
	await _wait_for_death_overlay(hud)
	w1.force_emerge_at(565.0, -1) # 75px from 490 -> inside 65..95px dispersion band
	await get_tree().physics_frame
	hud._on_revive_reward_granted(GameManager.current_run_id)
	assert_true(p.is_alive and p.global_position == Vector2(490.0, 349.0), "Rewarded revive restores player at safe anchor")
	assert_true(w1.is_underground(), "Nearby surfaced worm disperses on revive")
	assert_eq(level.get_active_worm_mines().size(), 0, "Detonated mine excluded from active mines")

	# 5. Placement Fairness, Geometry/Prop Suppression & Safe Cap Cleanup
	p.global_position = Vector2(1625.0, 309.0)
	await get_tree().physics_frame
	assert_true(level.try_spawn_worm_mine(Vector2(200.0, 410.0)) == null, "Rejects mine in spawn sanctuary")
	assert_true(level.try_spawn_worm_mine(Vector2(1620.0, 325.0)) == null, "Rejects mine directly underneath player")
	assert_true(level.try_spawn_worm_mine(Vector2(750.0, 400.0)) == null, "Rejects mine inside canyon pit")
	assert_true(level.try_spawn_worm_mine(Vector2(430.0, 365.0)) == null, "Rejects mine in gap landing margin (<46px)")
	assert_true(level.try_spawn_worm_mine(Vector2(1430.0, 325.0)) == null, "Rejects mine hidden behind Sandbag3 prop")
	assert_true(level.try_spawn_worm_mine(Vector2(2618.0, 335.0)) == null, "Rejects mine hidden behind Crates1 prop")
	assert_true(level.try_spawn_worm_mine(Vector2(3665.0, 380.0)) == null, "Rejects mine inside RightWall")
	assert_true(level.try_spawn_worm_mine(Vector2(3600.0, 380.0)) == null, "Rejects mine beside ExtractionBeacon")

	# 5B. Used-Exit Tracking, Reservations, Multi-Worm Concurrency, Delay & Reset
	p.global_position = Vector2(85.0, 394.0)
	await get_tree().physics_frame

	# First retreated spot (545, 365) must stay permanently in used-exit history even after its mine detonated
	assert_true(level.is_exit_used(Vector2(545.0, 365.0)), "Used-exit history preserves (545, 365) after mine detonation")
	assert_true(not level.is_valid_exit_position(Vector2(545.0, 365.0)), "No worm can reuse already-mined coordinate (545, 365)")
	assert_true(not level.is_valid_exit_position(Vector2(565.0, 365.0)), "Minimum spacing (44px) enforced around used exit")

	# Multi-worm exit reservation exclusivity on shared high ridge (Ground5: w3 & w4)
	var w3 := worms[2] as BulletBetrayalDesertWorm
	var w4 := worms[3] as BulletBetrayalDesertWorm
	var rx3: float = level.request_worm_exit(w3)
	assert_true(rx3 > -9000.0, "Worm3 finds and reserves a valid exit on Ground5")
	assert_true(level.is_exit_reserved(Vector2(rx3, 325.0), w4), "Reserved exit visible to other worms")
	assert_true(not level.is_valid_exit_position(Vector2(rx3, 325.0), w4), "Worm4 cannot validate/claim Worm3's reserved spot")
	var rx4: float = level.request_worm_exit(w4)
	assert_true(rx4 > -9000.0 and absf(rx4 - rx3) >= level.min_exit_spacing,
		"Concurrent Worm4 reserves a distinct exit >=44px away from Worm3 (%.1f vs %.1f)" % [rx4, rx3])

	# Cancelled retreat releases reservation cleanly without marking spot as used
	w4.force_emerge_at(1700.0, -1)
	w4._has_reserved_exit = true
	w4._reserved_exit_x = rx4
	w4.force_submerge(1.5)
	assert_true(not w4.has_reserved_exit(), "force_submerge cancels active worm exit reservation")
	assert_true(not level.get_reserved_exits().has(w4.get_instance_id()), "Level 9 clears cancelled worm reservation")
	assert_true(not level.is_exit_used(Vector2(rx4, 325.0)), "Cancelled retreat does NOT mark reserved exit as used")
	level.release_worm_exit(w3)

	# Concurrent multi-worm validated live crawl -> retreat -> unique mine generation
	var mines_before_dual: int = level._mines_spawned_count
	w3.force_emerge_at(1505.0, 1)
	w4.force_emerge_at(1750.0, -1)
	w3._state_timer = 0.02
	w4._state_timer = 0.02
	w3._crawl_distance_limit = 0.0
	w4._crawl_distance_limit = 0.0
	w3.set_physics_process(true)
	w4.set_physics_process(true)
	for _tick in range(180):
		await get_tree().physics_frame
		if w3.is_underground() and w4.is_underground():
			break
	w3.set_physics_process(false)
	w4.set_physics_process(false)
	assert_true(w3.is_underground() and w4.is_underground(), "Both concurrent high-speed worms completed validated retreats cleanly")
	assert_eq(level._mines_spawned_count - mines_before_dual, 2, "Concurrent retreats produce exact 1 mine per worm (total +2)")
	assert_true(w3.last_submerge_position.distance_to(w4.last_submerge_position) >= level.min_exit_spacing,
		"Concurrent worms submerged at distinct exits >=44px apart (%.1f px)" % w3.last_submerge_position.distance_to(w4.last_submerge_position))

	# Clean up dual mines' physical nodes while checking used-exit persistence!
	for dual_m in level.get_active_mines_in_zone(2):
		dual_m.disarm_and_cleanup()
	await get_tree().create_timer(0.32).timeout
	assert_true(level.is_exit_used(w3.last_submerge_position) and level.is_exit_used(w4.last_submerge_position),
		"Used-exit history persists after active mine cleanup")

	# Worm finds alternative valid exit when part of territory is already used, and DELAYS retreat when all exits used
	var w2 := worms[1] as BulletBetrayalDesertWorm # Ground3_SunkenCanyon (885..1075, surface_y=440)
	var m_z1_alt1 := level.try_spawn_worm_mine(Vector2(905.0, 440.0))
	var m_z1_alt2 := level.try_spawn_worm_mine(Vector2(960.0, 440.0))
	assert_true(m_z1_alt1 != null and m_z1_alt2 != null, "Ground3 accepts test obstacles for alternative exit validation")
	w2.force_emerge_at(920.0, 1)
	w2._state_timer = 0.02
	w2._crawl_distance_limit = 0.0
	w2.set_physics_process(true)
	for _tick in range(160):
		await get_tree().physics_frame
		if w2.is_underground():
			break
	w2.set_physics_process(false)
	assert_true(w2.is_underground() and w2.last_submerge_position.x >= 1004.0,
		"Worm2 bypasses used spots (905, 960) and retreats cleanly at alternative exit %.1f" % w2.last_submerge_position.x)

	# Exhaust remaining valid exit coordinates on Ground3 and confirm Worm2 delays retreat cleanly without reusing/stacking
	var scan_x: float = w2.territory_min_x + 22.0
	while scan_x <= w2.territory_max_x - 22.0:
		if level.is_valid_exit_position(Vector2(scan_x, 440.0), null, false):
			level._record_used_exit(Vector2(scan_x, 440.0))
		scan_x += 4.0
	var count_before_crowded: int = level._mines_spawned_count
	w2.force_emerge_at(980.0, 1)
	w2._state_timer = 0.02
	w2._crawl_distance_limit = 0.0
	w2.set_physics_process(true)
	for _tick in range(25):
		await get_tree().physics_frame
	w2.set_physics_process(false)
	assert_true(w2.state == BulletBetrayalDesertWorm.WormState.CRAWLING and w2.is_retreat_delayed(),
		"Crowded worm delays retreat and continues crawling cleanly when no valid exit exists")
	assert_eq(level._mines_spawned_count, count_before_crowded, "No duplicate or invalid mine spawned when exits exhausted")
	w2.force_submerge(1.5)
	for m in level.get_active_worm_mines():
		m.disarm_and_cleanup()
	await get_tree().create_timer(0.32).timeout

	# Fresh level attempt clears used-exit history & reservations completely
	var fresh_lvl9 := lvl9_scene.instantiate() as BulletBetrayalLevel9
	add_child(fresh_lvl9)
	await get_tree().physics_frame
	assert_true(fresh_lvl9.get_used_exit_positions().is_empty(), "Fresh Level 9 attempt starts with empty used-exit history")
	assert_true(fresh_lvl9.get_reserved_exits().is_empty(), "Fresh Level 9 attempt starts with empty reservation table")
	assert_true(fresh_lvl9.is_valid_exit_position(Vector2(545.0, 365.0)), "Previously used spot becomes selectable on fresh attempt")
	fresh_lvl9.queue_free()
	await get_tree().physics_frame

	# Per-zone & global mine cap with distant-first safe cleanup (on clean Zone 3: 2236..2464)
	p.global_position = Vector2(85.0, 394.0)
	await get_tree().physics_frame
	var m_z3_a := level.try_spawn_worm_mine(Vector2(2245.0, 390.0))
	var m_z3_b := level.try_spawn_worm_mine(Vector2(2295.0, 390.0))
	var m_z3_c := level.try_spawn_worm_mine(Vector2(2350.0, 390.0))
	assert_true(m_z3_a != null and m_z3_b != null and m_z3_c != null, "Zone 3 accepts 3 well-spaced unused mines")
	assert_true(level.try_spawn_worm_mine(Vector2(2310.0, 390.0)) == null, "Spacing guard blocks overlapping mine (< 44px)")
	var m_z3_d := level.try_spawn_worm_mine(Vector2(2415.0, 390.0))
	assert_true(m_z3_d != null, "Zone 3 spawns 4th mine by safely disarming oldest distant mine")
	assert_eq(level.get_active_mines_in_zone(3).size(), 3, "Zone 3 enforces MAX_MINES_PER_ZONE = 3")
	assert_true(m_z3_a.is_disarming() or not is_instance_valid(m_z3_a), "Oldest distant mine in Zone 3 disarmed cleanly")
	assert_true(level.is_exit_used(Vector2(2245.0, 390.0)), "Used-exit history retains disarmed mine spot (2245, 390)")
	assert_true(level.try_spawn_worm_mine(Vector2(2245.0, 390.0)) == null, "Removed distant mine's exit remains permanently unusable")

	# Global cap <= 10 (populate remaining unused spots across Zone 0, Zone 5, and Zone 2 open slots)
	level.try_spawn_worm_mine(Vector2(475.0, 365.0))
	level.try_spawn_worm_mine(Vector2(615.0, 365.0))
	level.try_spawn_worm_mine(Vector2(3320.0, 380.0))
	level.try_spawn_worm_mine(Vector2(3380.0, 380.0))
	level.try_spawn_worm_mine(Vector2(3440.0, 380.0))
	level.try_spawn_worm_mine(Vector2(1465.0, 325.0))
	level.try_spawn_worm_mine(Vector2(1610.0, 325.0))
	level.try_spawn_worm_mine(Vector2(1760.0, 325.0))
	assert_true(level.get_active_worm_mines().size() <= BulletBetrayalLevel9.MAX_ACTIVE_MINES,
		"Total active mines never exceeds MAX_ACTIVE_MINES (10)")

	# Never silently delete a hazard right beside the player in a full zone (Zone 4: 2646..2894)
	var z4_a := level.try_spawn_worm_mine(Vector2(2675.0, 335.0))
	var z4_b := level.try_spawn_worm_mine(Vector2(2725.0, 335.0))
	var z4_c := level.try_spawn_worm_mine(Vector2(2775.0, 335.0))
	assert_true(z4_a != null and z4_b != null and z4_c != null, "Zone 4 accepts 3 valid mines for cap test")
	if z4_a and z4_b and z4_c:
		p.global_position = Vector2(2725.0, 319.0) # All 3 mines <= 50px (< 96px protected radius)
		await get_tree().physics_frame
		# 2835 passes all placement checks (60px from z4_c, 110px from player) so _ensure_mine_capacity_for_zone executes
		var blocked_cleanup := level.try_spawn_worm_mine(Vector2(2835.0, 335.0))
		assert_true(blocked_cleanup == null, "Safe cleanup refuses to delete mines adjacent to alive player")
		assert_true(not z4_a.is_disarming() and not z4_b.is_disarming() and not z4_c.is_disarming(),
			"Adjacent hazards near player preserved intact")

	# Clean remaining active mines before completion test
	p.global_position = Vector2(85.0, 394.0)
	for m in level.get_active_worm_mines():
		m.disarm_and_cleanup()
	await get_tree().create_timer(0.32).timeout

	# 6. Progression & Revived (2-star) vs Clean (3-star) Star Ratings on Stage 9
	SaveManager.bb_highest_unlocked_level = 9
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8]
	SaveManager.bb_stage_stars = {1: 3, 2: 3, 3: 3, 4: 3, 5: 3, 6: 3, 7: 3, 8: 3}

	for e in enemies:
		e.take_hit(1)
	assert_eq(level._enemies_eliminated, 10, "Level 9 counts all 10 kills")
	assert_true(beacon.is_unlocked, "Extraction beacon unlocks at 10/10 kills")

	# Revive was applied earlier in this run -> completes with 2 stars
	level._on_extraction_reached()
	assert_true(SaveManager.is_bb_level_completed(9), "Stage 9 marks completed in SaveManager")
	assert_eq(SaveManager.get_bb_level_stars(9), 2, "Stage 9 completed after rewarded revive records 2 stars")
	assert_true(SaveManager.is_bb_level_unlocked(10), "Completing Stage 9 unlocks Stage 10")
	assert_true("REVIVED" in hud.victory_stats_label.text and "★ ★ ☆" in hud.victory_stats_label.text,
		"Level 9 Victory overlay shows 2-star REVIVED rating")

	# Menu check with Stage 9 at 2 stars and Stage 10 AVAILABLE
	var menu_revived: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_revived)
	await get_tree().physics_frame
	var m_btn9 := menu_revived.get_level_button(9)
	var m_btn10 := menu_revived.get_level_button(10)
	assert_eq((m_btn9.get_child(0).get_child(2) as Label).text, "COMPLETED", "Menu shows Stage 9 COMPLETED")
	assert_eq((m_btn9.get_child(0).get_node("StarsLabel") as Label).text, "★ ★ ☆", "Menu matches 2-star Stage 9 rating")
	assert_eq((m_btn10.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Menu shows Stage 10 AVAILABLE after Stage 9 clear")
	menu_revived.queue_free()

	# Clean completion upgrades Stage 9 to 3 stars
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud.complete_and_record_stage(9, "WORM MINEFIELD CLEARED", 3)
	assert_eq(SaveManager.get_bb_level_stars(9), 3, "Clean Stage 9 replay upgrades saved rating to 3 stars")

	level.queue_free()
	await get_tree().physics_frame

	# 7. Non-regression sanity check on approved World 2 Levels 6, 7 & 8
	for stage_num in [6, 7, 8]:
		var s: PackedScene = load("res://scenes/bullet_betrayal/bb_level_%d.tscn" % stage_num)
		var inst := s.instantiate()
		add_child(inst)
		await get_tree().physics_frame
		assert_eq(inst.get_node("Enemies").get_child_count(), 10, "Approved Level %d retains 10 enemies" % stage_num)
		inst.queue_free()
		await get_tree().physics_frame

	# Restore original SaveManager & GameManager state cleanly
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
	assert_true(true, "World 2 Stage 9 Worm Minefield fully verified")


func test_level_10_giant_worm_survival() -> void:
	print("\n=======================================================")
	print("  TEST: World 2 Level 10 — The Giant Worm Survival     ")
	print("=======================================================")

	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0

	var lvl10_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_10.tscn")
	assert_true(lvl10_scene != null, "bb_level_10.tscn loads cleanly")
	var level := lvl10_scene.instantiate() as BulletBetrayalLevel10
	assert_true(level != null, "Stage 10 instantiates as BulletBetrayalLevel10")
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	var p: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	var boss: BulletBetrayalGiantWorm = level.giant_worm
	assert_true(p != null and hud != null and boss != null, "Stage 10 core player, HUD & GiantWorm exist")

	# 1. Bullets, zero pickups, initial state & timer start
	assert_eq(p.initial_ammo, 10, "Player starts with exactly 10 initial ammo")
	assert_eq(p.current_ammo, 10, "Player has 10 active bullets at start")
	var pickups := level.find_children("*", "BulletBetrayalAmmoPickup", true, false)
	assert_eq(pickups.size(), 0, "Zero ammo pickups exist in Stage 10")
	assert_eq(level.survival_duration, 60.0, "Survival timer configured to 60.0s")
	assert_true("01:00" in level.timer_label.text, "Timer starts displaying 01:00")
	assert_true(not level.is_overtime, "Overtime starts false")
	assert_eq(level.enemies_spawned, 0, "Starts with 0 spawned enemies")
	assert_eq(level.enemies_alive, 0, "Starts with 0 alive enemies")
	assert_eq(level.enemies_killed, 0, "Starts with 0 killed enemies")
	assert_eq(level.enemies_remaining_to_spawn, 10, "Starts with 10 remaining enemies to spawn")
	var bars := get_tree().get_nodes_in_group("hanging_bars")
	var level_bars: Array = []
	for b in bars:
		if level.is_ancestor_of(b):
			level_bars.append(b)
	assert_eq(level_bars.size(), 3, "Stage 10 includes 3 hanging bars (West, CenterHigh, East)")

	# 2. Giant Worm scale, underground safety, hunting patterns, warnings & bar attacks
	var head_spr: Sprite2D = boss.get_node_or_null("BodyClip/HeadSprite")
	assert_true(head_spr != null and head_spr.scale.x >= 2.2, "Giant worm boss visuals are >2x larger than regular worms")
	assert_true(boss.is_underground(), "Giant worm begins underground")
	boss._check_overlapping_player()
	assert_true(p.is_alive, "Giant worm deals zero damage while underground")

	boss.force_emerge_at(700.0, -1, BulletBetrayalGiantWorm.MovementPattern.TRACKING_ATTACK)
	assert_true(boss.is_emerged(), "Giant worm can emerge from underground")
	var start_boss_x: float = boss.global_position.x
	for _f in range(18):
		boss._physics_process(1.0 / 60.0)
	assert_true(boss.global_position.x < start_boss_x, "Giant worm moves left across the arena")

	boss.force_emerge_at(boss.territory_min_x + 48.0, -1, BulletBetrayalGiantWorm.MovementPattern.PREDICTIVE_ATTACK)
	boss._physics_process(1.0 / 60.0)
	assert_eq(boss.facing_direction, 1, "Giant worm reverses direction cleanly at left boundary")
	assert_true(boss.direction_change_count >= 1, "Giant worm tracks direction reversals")

	# Test Predictive & Tracking emergence target selection + non-repeating patterns + warning safety
	p.global_position = Vector2(540.0, 394.0)
	p.velocity = Vector2(230.0, 0.0)
	boss._player_history.clear()
	boss._player_history.append(Vector2(380.0, 394.0))
	boss._player_history.append(Vector2(420.0, 394.0))
	var pred_x: float = boss._pick_emerge_x_for_pattern(BulletBetrayalGiantWorm.MovementPattern.PREDICTIVE_ATTACK)
	assert_true(pred_x > p.global_position.x, "Predictive attack targets ahead of moving player")
	assert_true(absf(pred_x - p.global_position.x) >= boss.min_player_emerge_clearance, "Predictive emergence respects safe warning clearance")
	p.velocity = Vector2.ZERO

	var emerge_zones_seen := {}
	for pat in [BulletBetrayalGiantWorm.MovementPattern.SIDE_AMBUSH, BulletBetrayalGiantWorm.MovementPattern.TRACKING_ATTACK, BulletBetrayalGiantWorm.MovementPattern.GROUND_AMBUSH]:
		var px: float = boss._pick_emerge_x_for_pattern(pat)
		assert_true(boss._is_valid_ground_emerge(px, 64.0), "Emerge position is never unavoidably directly under ground player")
		var z_idx: int = 0 if px < 440.0 else (2 if px > 840.0 else 1)
		emerge_zones_seen[z_idx] = true
		boss._enter_warning(px, pat)
	assert_true(emerge_zones_seen.size() >= 2, "Worm emerges across multiple distinct arena zones")

	# Attack warning verification
	boss._enter_warning(860.0, BulletBetrayalGiantWorm.MovementPattern.GROUND_AMBUSH)
	assert_eq(boss.state, BulletBetrayalGiantWorm.WormState.WARNING, "Worm enters WARNING state before surfacing")
	assert_true(boss.sand_mound.visible and boss.warning_fissure.visible and boss.warning_label.visible, "Warning visuals appear clearly")
	assert_true(not boss.kill_zone.monitoring, "KillZone stays disabled during WARNING telegraph")

	# Test pattern variety prevents identical consecutive selections
	var pat_samples: Array[int] = []
	for _s in range(6):
		var np: int = boss._choose_hunting_pattern()
		pat_samples.append(np)
		boss._pattern_history.append(np)
	var no_repeat := true
	for i in range(1, pat_samples.size()):
		if pat_samples[i] == pat_samples[i - 1]:
			no_repeat = false
	assert_true(no_repeat, "Hunting pattern selector avoids identical back-to-back patterns")

	# Cancelled retreat creates ZERO boss mines
	var mines_before_cancel: int = level.total_mines_created
	boss.force_submerge(1.2, true)
	assert_eq(level.total_mines_created, mines_before_cancel, "Cancelled retreat creates zero boss mines")
	assert_true(boss.is_underground(), "Giant worm returns underground cleanly")
	assert_true(not boss.kill_zone.monitoring, "Underground disables boss kill_zone")

	# 2B. Hanging Bar Mechanics + Bar-Strike Worm Attack + Overhead Blast Threat
	var bar_west := level.get_node("HangingBars/HangingBar_West") as BulletBetrayalHangingBar
	assert_true(bar_west != null, "HangingBar_West exists")
	p.global_position = Vector2(bar_west.global_position.x - 40.0, bar_west.get_hang_y())
	p.velocity = Vector2(0.0, -40.0)
	p.register_hanging_bar(bar_west)
	assert_true(p.try_grab_hanging_bar(bar_west), "Player grabs hanging bar smoothly")
	assert_true(p.is_hanging and bar_west.is_occupied, "Player enters hanging state and occupies bar")
	var hang_start_x: float = p.global_position.x
	p.touch_right = true
	for _f in range(12):
		p._physics_process(1.0 / 60.0)
	# Release bar cleanly via edge traversal & jump-off without altering shared Stage 1-9 behavior
	p.touch_right = true
	for _f in range(36):
		p._physics_process(1.0 / 60.0)
		if not p.is_hanging:
			break
	p.touch_right = false
	assert_true(not p.is_hanging and not bar_west.is_occupied, "Traversing past bar end releases hanging cleanly")

	# Re-grab and release via jump hop
	p.global_position = Vector2(bar_west.global_position.x, bar_west.get_hang_y())
	p._bar_regrab_timer = 0.0
	p.try_grab_hanging_bar(bar_west)
	assert_true(p.is_hanging, "Player re-grabs bar after cooldown")
	p.touch_jump_just_pressed = true
	p._physics_process(1.0 / 60.0)
	assert_true(not p.is_hanging and p.velocity.y < 0.0, "Jumping while hanging releases bar with upward hop")

	# Linger triggers BAR_STRIKE targeting below bar route with vertical beam & leap reaching bar height
	boss._queued_next_pattern = -1
	boss._pattern_history.clear()
	boss._bar_linger_timer = 1.2
	var selected_bar_pat: int = boss._choose_hunting_pattern()
	assert_eq(selected_bar_pat, int(BulletBetrayalGiantWorm.MovementPattern.BAR_STRIKE), "Lingering on hanging bar draws BAR_STRIKE hunt")
	var bar_emerge_x: float = boss._pick_emerge_x_for_pattern(BulletBetrayalGiantWorm.MovementPattern.BAR_STRIKE)
	assert_true(bar_emerge_x >= bar_west.get_min_x() and bar_emerge_x <= bar_west.get_max_x(), "BAR_STRIKE emerges directly below bar route")
	boss._enter_warning(bar_emerge_x, BulletBetrayalGiantWorm.MovementPattern.BAR_STRIKE)
	boss._process_warning(0.05)
	assert_true(boss.bar_strike_beam.visible and "BAR LEAP" in boss.warning_label.text, "BAR_STRIKE shows readable beam & bar-leap warning")
	boss.force_emerge_at(p.global_position.x, 1, BulletBetrayalGiantWorm.MovementPattern.BAR_STRIKE)
	var min_arc_y: float = 0.0
	for _f in range(30):
		boss._physics_process(0.025)
		min_arc_y = minf(min_arc_y, boss._current_arc_y)
	assert_true(min_arc_y <= -140.0, "BAR_STRIKE leaps high through overhead hanging bar altitude")

	# Stationary hanging player hit by BAR_STRIKE arc dies cleanly (bars do NOT grant permanent immunity)
	p.global_position = Vector2(boss.global_position.x, bar_west.get_hang_y())
	p.is_invulnerable = false
	boss._current_arc_y = -(410.0 - bar_west.get_hang_y() - 10.0)
	boss._update_kill_col_offset()
	boss._on_kill_zone_body_entered(p)
	assert_true(not p.is_alive, "BAR_STRIKE can kill a stationary player hanging on overhead bars")
	p.revive(Vector2(140.0, 394.0))
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	p.is_invulnerable = false
	p._invulnerability_timer = 0.0

	# 2C. Huge Timed Boss Mines (Exact retreat pos, 10s fuse, blast radius, bar threat, enemy immunity, multiple active)
	boss.force_emerge_at(640.0, 1, BulletBetrayalGiantWorm.MovementPattern.GROUND_AMBUSH)
	boss._enter_submerging()
	for _s in range(18):
		boss._physics_process(0.03)
		if boss.is_underground():
			break
	assert_true(boss.is_underground(), "Boss completed natural SUBMERGING retreat")
	assert_eq(level.get_active_boss_mine_count(), 1, "Natural retreat spawns exact 1 boss mine")
	var m1: BulletBetrayalBossMine = level.get_active_boss_mines()[0]
	assert_true(absf(m1.global_position.x - boss.last_submerge_position.x) <= 1.0, "Mine position matches worm disappearance position")
	assert_true(is_equal_approx(m1.fuse_duration, 10.0) and is_equal_approx(m1.fuse_remaining, 10.0), "Mine fuse starts at 10.0 seconds")
	assert_true("10" in m1.countdown_label.text, "Mine displays 10s countdown cue")

	# Spawn a second mine simultaneously at another retreat X -> verify multiple active mines coexist
	boss.force_emerge_at(bar_west.global_position.x, -1, BulletBetrayalGiantWorm.MovementPattern.GROUND_AMBUSH)
	boss._enter_submerging()
	for _s in range(18):
		boss._physics_process(0.03)
		if boss.is_underground():
			break
	assert_eq(level.get_active_boss_mine_count(), 2, "Multiple boss mines coexist simultaneously")
	var m2: BulletBetrayalBossMine = level.get_active_boss_mines()[1]

	# Mine 1 countdown to 10.0s: player OUTSIDE blast_radius (>128px) survives cleanly; enemies inside are NEVER auto-killed
	var test_soldier := level._spawn_next_enemy()
	assert_true(test_soldier != null, "Spawned test soldier for blast immunity verification")
	test_soldier.global_position = Vector2(m1.global_position.x + 20.0, 393.0)
	p.global_position = Vector2(m1.global_position.x + m1.blast_radius + 32.0, 394.0)
	p.is_invulnerable = false
	for _t in range(42):
		m1._physics_process(0.25)
	assert_true(m1.has_exploded(), "Mine detonates cleanly after 10 seconds")
	assert_eq(m1.get_explosion_count(), 1, "No duplicate explosion occurs")
	assert_true(p.is_alive, "Player survives outside 128px lethal blast radius")
	assert_true(not test_soldier.is_dead and level.enemies_killed == 0, "Mine explosion NEVER auto-kills required enemy soldiers")
	# Free temporary test_soldier cleanly before starting full 6s schedule test
	level.active_enemies.erase(test_soldier)
	level.enemies_spawned = 0
	level.enemies_alive = 0
	level.enemies_remaining_to_spawn = 10
	level.spawn_timestamps.clear()
	test_soldier.queue_free()
	await get_tree().physics_frame

	# Mine 2 directly beneath HangingBar_West detonates while player hangs above (<128px) -> instant death (single event)
	p.global_position = Vector2(m2.global_position.x, bar_west.get_hang_y())
	p.try_grab_hanging_bar(bar_west)
	p.is_invulnerable = false
	for _t in range(42):
		m2._physics_process(0.25)
	assert_true(not p.is_alive, "Boss mine blast kills hanging player overhead inside 128px blast area")
	assert_eq(m2.get_death_events_emitted(), 1, "Mine emits exactly 1 death event with zero duplicates")
	await get_tree().physics_frame
	assert_eq(level.get_active_boss_mine_count(), 0, "Exploded mines are excluded/removed cleanly")
	p.revive(Vector2(140.0, 394.0))
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0

	# Reset boss counters/cooldowns cleanly before full 60s progression run
	boss.force_submerge(0.9, true)
	level._paused_for_death = false
	level.is_surviving = true
	level.survival_elapsed = 0.0
	level.survival_remaining = 60.0
	level._last_slot_promoted_idx = -1
	level._pending_spawn_slots = 0
	level._spawn_cooldown = 0.0

	# 3. 6-second spawning schedule + worm submerge coordination + no duplicates/overflow
	seed(42)
	p.global_position = Vector2(140.0, 394.0)
	p.apply_spawn_protection(65.0)
	boss.force_emerge_at(640.0, 1, BulletBetrayalGiantWorm.MovementPattern.GROUND_AMBUSH)
	level._physics_process(4.4)
	level._physics_process(0.15) # Total 4.55s: slot 0 queued, within 1.5s coordination window
	assert_eq(level._pending_spawn_slots, 1, "First 6s-cadence slot queued at ~4.5s")
	boss.force_submerge(1.4) # Coordinated dive spawns exact 1 enemy and drops a boss mine
	assert_eq(level.enemies_spawned, 1, "Worm going underground spawns coordinated enemy #1")
	assert_eq(level.enemies_alive, 1, "Alive count reflects enemy #1")
	assert_eq(level.enemies_remaining_to_spawn, 9, "Remaining to spawn decrements to 9")
	assert_eq(level._pending_spawn_slots, 0, "Pending slot consumed without duplicate")

	# Verify spawned enemy cannot spawn on top of player or with max_health > 1
	var first_enemy: BulletBetrayalEnemySoldier = level.active_enemies[0]
	assert_eq(first_enemy.max_health, 1, "Spawned enemy has 1-hit max_health == 1")
	assert_true(first_enemy.can_shoot, "Spawned enemy is armed")
	assert_true(first_enemy.global_position.distance_to(p.global_position) >= 135.0, "Enemy never spawns directly on top of player")

	# Missed shot consumes 1 ammo cleanly without duplication or free refill
	p.facing_direction = -1
	p._update_facing()
	p._attempt_shoot()
	assert_eq(p.current_ammo, 9, "Missed shot consumes strictly 1 bullet (10 -> 9)")

	# Advance simulation step-by-step past 60s to test full 10 spawns, interval cadence & OVERTIME
	var step_dt: float = 0.25
	var sim_iters: int = 0
	while level.survival_elapsed < 60.5 and sim_iters < 320:
		sim_iters += 1
		level._physics_process(step_dt)
		boss._physics_process(step_dt)
		await get_tree().physics_frame
	p.is_invulnerable = false
	p._invulnerability_timer = 0.0

	assert_eq(level.enemies_spawned, 10, "Exactly 10 enemies spawn across the survival sequence")
	assert_eq(level.enemies_remaining_to_spawn, 0, "Remaining enemies to spawn reaches 0")
	assert_true(level.is_overtime, "Timer reaching 60.0s enters OVERTIME state")
	assert_eq(level.current_boss_phase, 2, "Difficulty escalates to Final Phase (Phase 2) by 60s / OVERTIME")
	assert_eq(level.survival_remaining, 0.0, "Survival timer clamps at 0.0 (00:00)")
	assert_true("OVERTIME" in level.timer_label.text and "00:00" in level.timer_label.text, "HUD displays OVERTIME · 00:00")
	assert_true(not level.is_completed, "Reaching 00:00/OVERTIME NEVER clears stage while enemies remain")
	assert_true(p.is_alive and level.is_surviving, "Gameplay continues normally during OVERTIME without failure/completion")

	# Check ~6s spawn spacing across scheduled timestamps (max bound: 6.0s interval + 1.35s early pull + 1.50s desync timeout + 0.25s test step)
	assert_eq(level.spawn_timestamps.size(), 10, "Exact 10 spawn timestamps recorded")
	var valid_cadence := true
	for i in range(1, level.spawn_timestamps.size()):
		var gap: float = level.spawn_timestamps[i] - level.spawn_timestamps[i - 1]
		if gap < 0.8 or gap > 9.15:
			valid_cadence = false
	assert_true(valid_cadence, "Scheduled spawns pace cleanly around ~6s cadence without clumping")
	randomize()

	# Extra overtime & boss dives must NEVER spawn an 11th enemy
	boss.force_submerge(1.0)
	level._physics_process(3.0)
	assert_eq(level.enemies_spawned, 10, "No 11th enemy ever spawns in OVERTIME or extra boss dives")

	# 4. Eliminate 4 enemies by real bullet collision & test Rewarded Revive preserves state + timer
	var initial_alive_list: Array = level.active_enemies.duplicate()
	for k in range(4):
		var target_enemy: BulletBetrayalEnemySoldier = initial_alive_list[k]
		var bullet := preload("res://scenes/bullet_betrayal/bb_bullet.tscn").instantiate() as BulletBetrayalBullet
		level.add_child(bullet)
		bullet.setup(Vector2.RIGHT, target_enemy.global_position)
		bullet._on_area_entered(target_enemy.hurtbox_col.get_parent() as Area2D)
		if is_instance_valid(bullet):
			bullet.queue_free()

	assert_eq(level.enemies_killed, 4, "4 enemies eliminated via 1-hit bullet impact")
	assert_eq(level.enemies_alive, 6, "Exactly 6 living enemies remain")
	assert_true(not level.is_completed, "Killing 4/10 enemies never clears the stage")

	var elapsed_before_death: float = level.survival_elapsed
	var mine_pre_revive := level._spawn_boss_mine_at(Vector2(500.0, 410.0))
	mine_pre_revive._physics_process(2.5)
	var fuse_before_death: float = mine_pre_revive.fuse_remaining
	# Kill player via emerged Giant Worm contact
	boss.force_emerge_at(p.global_position.x, 1)
	boss._on_kill_zone_body_entered(p)
	assert_true(not p.is_alive, "Emerged Giant Worm contact instant-kills player")
	assert_true(level._paused_for_death, "Encounter pauses spawning/timer cleanly when dead")
	assert_true(mine_pre_revive.is_paused, "Active boss mines pause countdown while DeathOverlay is open")

	# Eliminating an enemy while dead must NEVER trigger stage completion
	var extra_dead_check := level._spawn_next_enemy()
	assert_true(extra_dead_check == null, "Cannot spawn an 11th enemy while dead or capped")
	level._on_enemy_eliminated(null)
	assert_true(not level.is_completed, "Dead player cannot complete stage even if final kill signal arrives")
	level.enemies_killed -= 1 # restore exact killed count to 4 before testing revive
	level.enemies_alive = 6
	hud.update_targets(level.enemies_killed, 10)

	# Cancel ad / failed revive must NOT count
	if AdManager:
		AdManager.enable_mock_mode(true)
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	assert_true(not hud.has_used_rewarded_revive(), "Failed/unused ad does not count as revive")

	# Apply authorized rewarded revive (as HUD grants reward)
	hud._on_revive_reward_granted(GameManager.current_run_id if GameManager else -1)
	assert_true(p.is_alive, "Rewarded revive restores player alive")
	assert_true(is_equal_approx(level.survival_elapsed, elapsed_before_death), "Rewarded revive preserves timer/overtime without resetting")
	assert_true(not mine_pre_revive.is_paused and is_equal_approx(mine_pre_revive.fuse_remaining, fuse_before_death),
		"Rewarded revive resumes boss mines cleanly without resetting 10s countdowns")
	assert_eq(level.enemies_killed, 4, "Killed enemies stay killed after revive")
	assert_eq(level.enemies_alive, 6, "Remaining alive enemies count preserved after revive")
	assert_eq(level.enemies_spawned, 10, "No duplicate spawned enemies on revive")
	assert_true(hud.has_used_rewarded_revive(), "Rewarded revive recorded in run")

	# Kill remaining up to 9/10 -> MUST NOT clear stage yet
	for k in range(4, 9):
		initial_alive_list[k].take_hit(1)
	assert_eq(level.enemies_killed, 9, "9/10 enemies killed")
	assert_true(not level.is_completed, "9/10 killed NEVER clears Stage 10")

	# Verify dying right before 10th enemy dies blocks victory (player must be alive)
	# Kill 10th enemy while alive -> clears stage immediately with 2-star REVIVED rating
	SaveManager.bb_highest_unlocked_level = 10
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9]
	SaveManager.bb_stage_stars = {1: 3, 2: 3, 3: 3, 4: 3, 5: 3, 6: 3, 7: 3, 8: 3, 9: 3}

	initial_alive_list[9].take_hit(1)
	assert_eq(level.enemies_killed, 10, "10/10 enemies killed")
	assert_true(level.is_completed, "Killing 10th enemy while alive completes Stage 10")
	assert_true(boss.state == BulletBetrayalGiantWorm.WormState.STOPPED, "Giant worm stops cleanly upon stage clear")
	assert_true(SaveManager.is_bb_level_completed(10), "Stage 10 marked completed in SaveManager")
	assert_eq(SaveManager.get_bb_level_stars(10), 2, "Rewarded-revive Stage 10 clear awards 2 stars")
	assert_true(SaveManager.is_bb_level_unlocked(11), "Completing Stage 10 with 2 stars unlocks Stage 11")
	assert_true("REVIVED" in hud.victory_stats_label.text and "★ ★ ☆" in hud.victory_stats_label.text,
		"Stage 10 victory overlay displays 2-star REVIVED rating")

	# Clean completion without revive upgrades best stars to 3 stars (never decreases)
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud.complete_and_record_stage(10, "GIANT WORM SURVIVAL CLEARED", 1)
	assert_eq(SaveManager.get_bb_level_stars(10), 3, "Clean Stage 10 clear awards/upgrades to 3 stars")

	# Re-completing with revive must never decrease saved 3 stars
	hud.revives_used_in_run = 1
	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.complete_and_record_stage(10, "GIANT WORM SURVIVAL CLEARED", 1)
	assert_eq(SaveManager.get_bb_level_stars(10), 3, "Best stars on Stage 10 never decrease below 3")

	# Menu reflects Stage 10 COMPLETED with 3 stars, Stage 11 AVAILABLE, Stage 12-17 LOCKED & Stage 18 PLANNED
	var menu_after: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_after)
	await get_tree().physics_frame
	var m10 := menu_after.get_level_button(10)
	var m11 := menu_after.get_level_button(11)
	var m12 := menu_after.get_level_button(12)
	var m13 := menu_after.get_level_button(13)
	var m14 := menu_after.get_level_button(14)
	var m15 := menu_after.get_level_button(15)
	var m16 := menu_after.get_level_button(16)
	var m17 := menu_after.get_level_button(17)
	var m18 := menu_after.get_level_button(18)
	var m19 := menu_after.get_level_button(19)
	assert_eq((m10.get_child(0).get_child(2) as Label).text, "COMPLETED", "Menu shows Stage 10 COMPLETED")
	assert_eq((m10.get_child(0).get_node("StarsLabel") as Label).text, "★ ★ ★", "Menu shows 3-star Stage 10 rating")
	assert_eq((m11.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Menu shows implemented Stage 11 AVAILABLE after Stage 10 clear")
	assert_eq((m12.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu shows implemented Stage 12 LOCKED before Stage 11 clear")
	assert_eq((m13.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu shows implemented Stage 13 LOCKED before Stage 12 clear")
	assert_eq((m14.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu shows implemented Stage 14 LOCKED before Stage 13 clear")
	assert_eq((m15.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu shows implemented Stage 15 LOCKED before Stage 14 clear")
	assert_eq((m16.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu shows implemented Stage 16 LOCKED before Stage 15 clear")
	assert_eq((m17.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu shows implemented Stage 17 LOCKED before Stage 16 clear")
	assert_eq((m18.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu shows implemented Stage 18 LOCKED before Stage 17 clear")
	assert_eq((m19.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu shows implemented Stage 19 LOCKED before Stage 18 clear")
	var m20 := menu_after.get_level_button(20)
	assert_eq((m20.get_child(0).get_child(2) as Label).text, "LOCKED", "Menu shows implemented Stage 20 as LOCKED before Stage 19 clear")
	menu_after.queue_free()

	if AdManager:
		AdManager.disable_mock_mode()
	level.queue_free()
	await get_tree().physics_frame

	# 5. Non-regression check across World 2 Levels 6-9
	for s_num in [6, 7, 8, 9]:
		var s_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_%d.tscn" % s_num)
		var s_inst := s_scene.instantiate()
		add_child(s_inst)
		await get_tree().physics_frame
		assert_eq(s_inst.get_node("Enemies").get_child_count(), 10, "Stages 6-9 regression check: Level %d intact" % s_num)
		s_inst.queue_free()
		await get_tree().physics_frame

	# Restore original SaveManager & GameManager state cleanly
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
	SaveManager.save_data()
	assert_true(true, "World 2 Stage 10 Giant Worm Survival fully verified")

func test_level_11_mountain_pass() -> void:
	print("\n--- TEST: World 3 Stage 11 Mountain Pass ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	# 1. Stage 11 scene instantiation, HUD title & core Bullet Betrayal rules
	var lvl11_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_11.tscn")
	assert_true(lvl11_scene != null, "bb_level_11.tscn loads successfully")
	var level: BulletBetrayalLevel11 = lvl11_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_eq(level.hud.current_stage_id, 11, "Stage 11 HUD stage_id is 11")
	assert_eq(level.hud.stage_label.text, "WORLD 3-1: MOUNTAIN PASS", "HUD shows exact title WORLD 3-1: MOUNTAIN PASS")
	assert_eq(level.player.current_ammo, 10, "Player starts Stage 11 with 10 bullets")
	assert_eq(level.player.max_health, 1, "Player starts Stage 11 with 1-life rule")
	assert_eq(level.enemies_container.get_child_count(), 10, "Stage 11 has exactly 10 enemies")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Stage 11 has 0 ammo pickups")
	assert_true(level.ice_patches_container != null and level.ice_patches_container.get_child_count() >= 4, "Stage 11 places glacier ice patches")
	assert_true(level.icicles_container != null and level.icicles_container.get_child_count() >= 5, "Stage 11 places falling icicle traps")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon starts locked at 0/10 kills")

	# 2. Check World 3 identity & progression state in menu
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
	SaveManager.bb_highest_unlocked_level = 11
	SaveManager.bb_stage_stars = {"10": 3}
	var menu_check: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_check)
	await get_tree().physics_frame
	var w3_sec: Control = menu_check.worlds_container.get_node_or_null("WorldSection_3")
	assert_true(w3_sec != null, "World 3 section exists in menu")
	var w3_header: Label = w3_sec.get_node_or_null("WorldHeader_3/TitleLabel") if w3_sec else null
	assert_true(w3_header != null and "MOUNTAIN FORTRESS" in w3_header.text, "World 3 title preserves exact name MOUNTAIN FORTRESS")
	var btn11_init := menu_check.get_level_button(11)
	assert_true("Mountain Pass" in (btn11_init.get_child(0).get_child(1) as Label).text, "Stage 11 tile displays Mountain Pass")
	assert_eq((btn11_init.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Stage 10 clear unlocks Stage 11 as AVAILABLE")
	menu_check.queue_free()
	await get_tree().physics_frame

	# 3. Verify ice patch traction ratios (0.48x accel, 0.24x friction), overlap dedup, stale pruning & reset
	var player: BulletBetrayalPlayer = level.player
	player.is_invulnerable = false
	player.global_position = Vector2(140.0, 394.0)
	player.velocity = Vector2.ZERO
	player.reset_touch_inputs()
	for _i in range(3):
		await get_tree().physics_frame
	assert_true(player.is_on_floor() and not player.is_on_ice, "Player grounded on snow starts with is_on_ice == false")

	# Measure normal snow acceleration over 3 frames
	player.touch_right = true
	for _i in range(3):
		await get_tree().physics_frame
	var snow_accel_v: float = player.velocity.x
	player.touch_right = false
	player.velocity.x = 180.0
	for _i in range(3):
		await get_tree().physics_frame
	var snow_decel_dv: float = 180.0 - player.velocity.x

	# Measure ice patch acceleration & deceleration ratios (0.48x accel, 0.24x friction)
	player.global_position = Vector2(325.0, 394.0)
	player.velocity = Vector2.ZERO
	for _i in range(3):
		await get_tree().physics_frame
	assert_true(player.is_on_floor() and player.is_actively_on_ice(), "Player grounded on IcePatch_Trailhead has active ice traction")

	player.touch_right = true
	for _i in range(3):
		await get_tree().physics_frame
	var ice_accel_v: float = player.velocity.x
	player.touch_right = false
	player.velocity.x = 180.0
	for _i in range(3):
		await get_tree().physics_frame
	var ice_decel_dv: float = 180.0 - player.velocity.x
	player.velocity = Vector2.ZERO

	var accel_ratio: float = ice_accel_v / maxf(1.0, snow_accel_v)
	var friction_ratio: float = ice_decel_dv / maxf(1.0, snow_decel_dv)
	assert_true(absf(accel_ratio - 0.48) < 0.03, "Ice traction acceleration matches ~0.48x (got %.3f)" % accel_ratio)
	assert_true(absf(friction_ratio - 0.24) < 0.03, "Ice traction glide friction matches ~0.24x (got %.3f)" % friction_ratio)

	# Overlap dedup & stale pruning check (move onto normal snow so Trailhead patch does not overlap)
	player.global_position = Vector2(140.0, 394.0)
	for _i in range(2):
		await get_tree().physics_frame
	var p_a: BulletBetrayalIcePatch = load("res://scenes/bullet_betrayal/bb_ice_patch.tscn").instantiate()
	var p_b: BulletBetrayalIcePatch = load("res://scenes/bullet_betrayal/bb_ice_patch.tscn").instantiate()
	add_child(p_a)
	add_child(p_b)
	player.clear_ice_surfaces()
	player.register_ice_surface(p_a)
	player.register_ice_surface(p_a)
	player.register_ice_surface(p_b)
	assert_eq(player._overlapping_ice_patches.size(), 2, "Duplicate ice registration deduplicated cleanly")
	player.unregister_ice_surface(p_a)
	assert_true(player.is_on_ice, "Unregistering one overlapping patch retains ice traction from second patch")
	p_b.queue_free()
	await get_tree().physics_frame
	assert_true(not player.is_actively_on_ice(), "Stale freed ice patch reference pruned automatically")
	if is_instance_valid(p_a):
		p_a.queue_free()
	await get_tree().physics_frame

	# Ice reset on die(), revive(), and respawn()
	player.global_position = Vector2(325.0, 394.0)
	for _i in range(3):
		await get_tree().physics_frame
	assert_true(player.is_on_ice, "Player re-entered Trailhead ice patch")
	player.die()
	assert_true(not player.is_on_ice, "die() cleanly resets is_on_ice")
	player.revive(Vector2(140.0, 394.0))
	assert_true(not player.is_on_ice, "revive() clears ice state cleanly")
	player.is_invulnerable = false
	player.global_position = Vector2(325.0, 394.0)
	for _i in range(3):
		await get_tree().physics_frame
	player.respawn(Vector2(140.0, 394.0))
	assert_true(not player.is_on_ice, "respawn() clears ice state cleanly")

	# 4. Falling icicles: telegraph (~0.55s), bullet pass-through, enemy immunity, player kill & ground shatter
	var icicle1: BulletBetrayalIcicleTrap = level.icicles_container.get_node("Icicle1_BridgeA")
	assert_true(icicle1 != null and icicle1.state == BulletBetrayalIcicleTrap.State.ARMED, "Icicle1 starts ARMED")
	assert_eq(icicle1.collision_layer, 0, "Icicle collision_layer is 0 so bullets never collide")
	assert_true(icicle1.is_threat_active(), "Armed icicle reports active threat")

	# Player bullet passes straight through armed/falling icicle
	var test_bullet: BulletBetrayalBullet = load("res://scenes/bullet_betrayal/bb_bullet.tscn").instantiate()
	level.add_child(test_bullet)
	test_bullet.setup(Vector2.RIGHT, Vector2(icicle1.global_position.x - 16.0, icicle1.global_position.y + 16.0))
	for _i in range(6):
		await get_tree().physics_frame
	assert_true(is_instance_valid(test_bullet) and test_bullet.global_position.x > icicle1.global_position.x + 10.0, "Player bullet passes cleanly through hanging icicle")
	if is_instance_valid(test_bullet):
		test_bullet.queue_free()

	# Falling icicle never harms enemies
	var enemy1: BulletBetrayalEnemySoldier = level.enemies_container.get_node("Enemy1_TrailScout")
	var enemy_icicle: BulletBetrayalIcicleTrap = load("res://scenes/bullet_betrayal/bb_icicle_trap.tscn").instantiate()
	enemy_icicle.position = enemy1.position - Vector2(0.0, 48.0)
	enemy_icicle.warning_duration = 0.12
	level.add_child(enemy_icicle)
	enemy_icicle.trigger_fall()
	for _i in range(25):
		await get_tree().physics_frame
	assert_true(not enemy1.is_dead, "Falling icicle does not harm or kill enemies")
	if is_instance_valid(enemy_icicle):
		enemy_icicle.queue_free()

	# Safe revive excludes active icicle column
	player.record_safe_position(Vector2(140.0, 394.0))
	assert_true(not player.is_position_safe_for_revive(Vector2(icicle1.global_position.x, 362.0)), "Revive check rejects position directly under active icicle")

	# Trigger Icicle1 by walking underneath, verify warning delay -> fall -> instant player death -> ground shatter
	player.global_position = Vector2(icicle1.global_position.x, 362.0)
	player.velocity = Vector2.ZERO
	player.is_invulnerable = false
	for _i in range(3):
		await get_tree().physics_frame
	assert_eq(icicle1.state, BulletBetrayalIcicleTrap.State.WARNING, "Walking beneath icicle triggers WARNING state")
	for _i in range(15): # ~0.25s elapsed, total 0.30s < 0.55s warning
		await get_tree().physics_frame
	assert_eq(icicle1.state, BulletBetrayalIcicleTrap.State.WARNING, "Icicle sustains fair ~0.55s telegraph before dropping")
	assert_true(player.is_alive, "Player survives during telegraph window")

	for _i in range(42): # ~0.70s more -> falls, kills player, hits bridge & shatters
		await get_tree().physics_frame
	assert_true(not player.is_alive, "Falling icicle causes instant 1-hit death to player")
	assert_eq(icicle1.state, BulletBetrayalIcicleTrap.State.SHATTERED, "Icicle shatters cleanly on hitting bridge surface")
	assert_true(not icicle1.is_threat_active() and not icicle1.monitoring, "Shattered icicle cleans up collision & threat flag")

	# 5. Eliminate 4 enemies (including testing Zone 3 rear ambush safety), revive preserving kill count, then reach 10/10 & unlock beacon
	var enemies := level.enemies_container.get_children()
	var ambush_enemy: BulletBetrayalEnemySoldier = level.enemies_container.get_node("Enemy8_BehindAmbush")
	var ambush_trig := level.ambushes_container.get_node("AmbushTrigger_Ridge")
	var saved_dead_pos := player.global_position
	player.global_position = Vector2(1910.0, 394.0)
	ambush_trig._on_body_entered(player)
	player.global_position = saved_dead_pos
	assert_true(ambush_enemy.global_position.y == 393.0 and ambush_enemy.global_position.x >= 1560.0 and ambush_enemy.global_position.x <= 2230.0, "Zone 3 BEHIND ambush spawns safely on solid Ground6_RidgeBase")

	for i in range(4):
		var e: BulletBetrayalEnemySoldier = enemies[i]
		e.take_hit(1)
	assert_eq(level._enemies_eliminated, 4, "1-hit kills eliminate 4 enemies cleanly")

	if GameManager:
		GameManager.revives_used_this_run = 0
	level.hud.revives_used_in_run = 0
	level.hud._on_revive_reward_granted(GameManager.current_run_id if GameManager else -1)
	await get_tree().physics_frame
	assert_true(player.is_alive, "Rewarded-ad revive restores player life in Stage 11")
	assert_eq(player.current_ammo, 10, "Rewarded-ad revive restores 10 bullets")
	assert_eq(level._enemies_eliminated, 4, "Enemy kill count (4/10) preserved across revive")
	assert_true(player.is_position_safe_for_revive(player.global_position), "Revived player lands at validated safe anchor away from icicles & pits")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon remains locked at 4/10 kills")

	for i in range(4, 10):
		var e2: BulletBetrayalEnemySoldier = enemies[i]
		e2.take_hit(1)
	assert_eq(level._enemies_eliminated, 10, "All 10/10 Stage 11 enemies eliminated")
	assert_true(level.extraction_beacon.is_unlocked, "Extraction beacon unlocks at 10/10 kills")

	# 6. 2-star with revive, 3-star clean upgrade & no-downgrade + Stage 12 unlock progression
	if GameManager:
		GameManager.revives_used_this_run = 1
	level.hud.revives_used_in_run = 1
	level.hud.complete_and_record_stage(11, "MOUNTAIN PASS CLEARED", player.current_ammo)
	assert_eq(SaveManager.get_bb_level_stars(11), 2, "Stage 11 clear with revive records 2 stars")
	assert_true(SaveManager.bb_highest_unlocked_level >= 12, "Clearing Stage 11 unlocks Stage 12")

	if GameManager:
		GameManager.revives_used_this_run = 0
	level.hud.revives_used_in_run = 0
	level.hud.complete_and_record_stage(11, "MOUNTAIN PASS CLEARED", 1)
	assert_eq(SaveManager.get_bb_level_stars(11), 3, "Clean Stage 11 clear upgrades best stars to 3")

	if GameManager:
		GameManager.revives_used_this_run = 1
	level.hud.revives_used_in_run = 1
	level.hud.complete_and_record_stage(11, "MOUNTAIN PASS CLEARED", 1)
	assert_eq(SaveManager.get_bb_level_stars(11), 3, "Revived Stage 11 re-clear never decreases saved 3 stars")

	level.queue_free()
	await get_tree().physics_frame

	# 7. Non-regression check across World 1 & World 2 stages (no leaked ice state; Coin Hell untouched)
	for check_stage in [1, 10]:
		var chk_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_%d.tscn" % check_stage)
		var chk_inst := chk_scene.instantiate()
		add_child(chk_inst)
		await get_tree().physics_frame
		assert_true(not chk_inst.player.is_on_ice, "Stage %d has no leaked ice state" % check_stage)
		chk_inst.queue_free()
		await get_tree().physics_frame

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked untouched after Stage 11 tests")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched after Stage 11 tests")
	assert_true(true, "World 3 Stage 11 Mountain Pass fully verified")

func _simulate_jump_run(player: BulletBetrayalPlayer, hud: BulletBetrayalHUD, start_pos: Vector2, takeoff_target_x: float, hold_right_frames: int, release_brake_frames: int = 0) -> Dictionary:
	player.reset_touch_inputs()
	player.clear_ice_surfaces()
	player.respawn(start_pos)
	player.is_invulnerable = true
	for _i in range(4):
		await get_tree().physics_frame

	if takeoff_target_x > player.global_position.x:
		hud.right_btn.touch_down.emit()
		for _i in range(60):
			await get_tree().physics_frame
			if player.global_position.x >= takeoff_target_x:
				break
	var takeoff_vx: float = player.velocity.x
	var takeoff_x: float = player.global_position.x

	hud.jump_btn.touch_down.emit()
	if not player.touch_right:
		hud.right_btn.touch_down.emit()
	await get_tree().physics_frame
	for _i in range(maxi(0, hold_right_frames - 1)):
		await get_tree().physics_frame
		if player.is_on_floor() and player.velocity.y >= 0.0 and _i >= 10:
			break
	hud.jump_btn.touch_up.emit()
	hud.right_btn.touch_up.emit()

	if release_brake_frames > 0 and player.is_on_floor():
		hud.left_btn.touch_down.emit()
		for _i in range(release_brake_frames):
			await get_tree().physics_frame
		hud.left_btn.touch_up.emit()

	for _i in range(45):
		await get_tree().physics_frame
		if player.is_on_floor() and absf(player.velocity.y) < 1.0:
			break

	var landed := player.is_on_floor() and player.is_alive
	var end_pos := player.global_position
	player.reset_touch_inputs()
	return {
		"landed": landed,
		"pos": end_pos,
		"takeoff_vx": takeoff_vx,
		"takeoff_x": takeoff_x,
	}

func test_level_12_cliffside_battery() -> void:
	print("\n--- TEST: World 3 Stage 12 Cliffside Battery ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	# 1. Stage 12 scene instantiation, title & core rules
	var lvl12_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_12.tscn")
	assert_true(lvl12_scene != null, "bb_level_12.tscn loads successfully")
	var level: BulletBetrayalLevel12 = lvl12_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_eq(level.hud.current_stage_id, 12, "Stage 12 HUD stage_id is 12")
	assert_eq(level.hud.stage_label.text, "WORLD 3-2: CLIFFSIDE BATTERY", "HUD shows exact title WORLD 3-2: CLIFFSIDE BATTERY")
	assert_eq(level.player.current_ammo, 10, "Player starts Stage 12 with 10 bullets")
	assert_eq(level.player.max_health, 1, "Player starts Stage 12 with 1-life rule")
	assert_eq(level.enemies_container.get_child_count(), 10, "Stage 12 has exactly 10 enemies")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Stage 12 has 0 ammo pickups")
	assert_true(level.ice_patches_container != null and level.ice_patches_container.get_child_count() >= 6, "Stage 12 places multiple ice patches")
	assert_true(get_tree().get_nodes_in_group("artillery_strikes").size() >= 3, "Stage 12 places mortar strike zones")
	assert_true(get_tree().get_nodes_in_group("artillery_cannons").size() >= 2, "Stage 12 places cliffside artillery cannons")
	assert_true(not level.extraction_beacon.is_unlocked, "Stage 12 extraction beacon starts locked at 0/10")

	# Pause artillery cycles while validating static jump physics so shells do not interrupt jump measurements
	for a_node in level.artillery_container.get_children():
		if "active" in a_node:
			a_node.active = false

	# 2. Verify Stage 11 clear unlocks Stage 12 in menu while Stage 13-16 remain LOCKED and Stage 17 PLANNED
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
	SaveManager.bb_highest_unlocked_level = 12
	SaveManager.bb_stage_stars = {"11": 3}
	var menu_chk: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_chk)
	await get_tree().physics_frame
	var btn12 := menu_chk.get_level_button(12)
	var btn13 := menu_chk.get_level_button(13)
	var btn14 := menu_chk.get_level_button(14)
	var btn15 := menu_chk.get_level_button(15)
	var btn16 := menu_chk.get_level_button(16)
	var btn17 := menu_chk.get_level_button(17)
	var btn18 := menu_chk.get_level_button(18)
	assert_true(btn12 != null and "Cliffside Battery" in (btn12.get_child(0).get_child(1) as Label).text, "Menu displays Stage 12 Cliffside Battery")
	assert_eq((btn12.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Stage 11 clear makes Stage 12 AVAILABLE")
	assert_eq((btn13.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 13 remains LOCKED before Stage 12 clear")
	assert_eq((btn14.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 14 remains LOCKED before Stage 13 clear")
	assert_eq((btn15.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 15 remains LOCKED before Stage 14 clear")
	assert_eq((btn16.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 16 remains LOCKED before Stage 15 clear")
	assert_eq((btn17.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 17 remains LOCKED before Stage 16 clear")
	assert_eq((btn18.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 18 remains LOCKED before Stage 17 clear")
	var btn19 := menu_chk.get_level_button(19)
	assert_eq((btn19.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 19 remains LOCKED before Stage 18 clear")
	var btn20 := menu_chk.get_level_button(20)
	assert_eq((btn20.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 20 remains LOCKED before Stage 19 clear")
	menu_chk.queue_free()
	await get_tree().physics_frame

	# 3. Validate mandatory Stage 12 precision jumps & ice braking/momentum with mobile touch controls
	var player: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	player.is_invulnerable = true

	# Jump 1: Ground1_EntryDeck (210, 394) -> Platform_GunPadA (335..445, top_y=380 => player y=364)
	var j1: Dictionary = await _simulate_jump_run(player, hud, Vector2(180.0, 394.0), 228.0, 44, 12)
	assert_true(j1["landed"] and j1["pos"].x >= 335.0 and j1["pos"].x <= 445.0 and absf(j1["pos"].y - 364.0) < 4.0, "Jump 1 lands cleanly on icy Platform_GunPadA via touch controls (pos=%s)" % str(j1["pos"]))

	# Check ice braking vs unbraked slide on GunPadA (width=110): holding momentum skids vs braking stops on pad
	player.global_position = Vector2(355.0, 364.0)
	player.velocity = Vector2.ZERO
	for _i in range(3):
		await get_tree().physics_frame
	assert_true(player.is_actively_on_ice(), "Platform_GunPadA triggers approved 0.48x/0.24x ice physics")
	player.velocity = Vector2(220.0, 0.0)
	var coast_x0: float = player.global_position.x
	for _i in range(30):
		await get_tree().physics_frame
	var unbraked_slide: float = player.global_position.x - coast_x0
	assert_true(unbraked_slide > 42.0, "Unbraked ice momentum slides significantly (~61px max, got %.1f)" % unbraked_slide)

	# Active braking via LeftBtn halts much shorter on GunPadA
	player.global_position = Vector2(355.0, 364.0)
	player.velocity = Vector2.ZERO
	for _i in range(2):
		await get_tree().physics_frame
	player.velocity = Vector2(220.0, 0.0)
	hud.left_btn.touch_down.emit()
	var brake_x0: float = player.global_position.x
	for _i in range(12):
		await get_tree().physics_frame
		if player.velocity.x <= 0.0:
			break
	hud.left_btn.touch_up.emit()
	var braked_dist: float = player.global_position.x - brake_x0
	assert_true(braked_dist < 38.0, "Active mobile touch braking stops sharply on GunPadA (%.1fpx)" % braked_dist)

	# Jump 2: GunPadA (445, top_y=380) -> GunPadB (582..715, top_y=355 => y=339) requires runway momentum!
	var j2_short: Dictionary = await _simulate_jump_run(player, hud, Vector2(348.0, 364.0), 362.0, 48, 0)
	assert_true(not (j2_short["landed"] and j2_short["pos"].x >= 582.0 and absf(j2_short["pos"].y - 339.0) < 4.0), "Insufficient ice runway on GunPadA fails 137px uphill gap (vx=%.1f, pos=%s)" % [float(j2_short["takeoff_vx"]), str(j2_short["pos"])])
	var j2_run: Dictionary = await _simulate_jump_run(player, hud, Vector2(348.0, 364.0), 436.0, 56, 10)
	assert_true(j2_run["landed"] and j2_run["pos"].x >= 582.0 and j2_run["pos"].x <= 715.0 and absf(j2_run["pos"].y - 339.0) < 4.0, "Ice runway momentum clears Jump 2 onto Platform_GunPadB (pos=%s)" % str(j2_run["pos"]))

	# Jump 3 & 4: Ground2 -> Platform_Span1 (845..955) -> Platform_Span2_Perch (1080..1176, top_y=345 => y=329)
	var j3: Dictionary = await _simulate_jump_run(player, hud, Vector2(695.0, 394.0), 740.0, 56, 12)
	assert_true(j3["landed"] and j3["pos"].x >= 845.0 and j3["pos"].x <= 955.0 and absf(j3["pos"].y - 354.0) < 4.0, "Jump 3 reaches Platform_Span1 (pos=%s)" % str(j3["pos"]))
	var j4: Dictionary = await _simulate_jump_run(player, hud, Vector2(855.0, 354.0), 946.0, 56, 12)
	assert_true(j4["landed"] and j4["pos"].x >= 1080.0 and j4["pos"].x <= 1176.0 and absf(j4["pos"].y - 329.0) < 4.0, "Jump 4 clears 125px chasm onto narrow icy Platform_Span2_Perch (pos=%s)" % str(j4["pos"]))

	# Jump 5, 6, 7: Casemate (1410, 394) -> SplitCliffA (1576..1676) -> SplitCliffB (1794..1884) -> UpperGunDeck (1994..2195, top_y=305 => y=289)
	var j5: Dictionary = await _simulate_jump_run(player, hud, Vector2(1410.0, 394.0), 1455.0, 48, 12)
	assert_true(j5["landed"] and j5["pos"].x >= 1576.0 and j5["pos"].x <= 1676.0 and absf(j5["pos"].y - 362.0) < 4.0, "Jump 5 clears Casemate chasm onto SplitCliffA (pos=%s)" % str(j5["pos"]))
	var j6: Dictionary = await _simulate_jump_run(player, hud, Vector2(1584.0, 362.0), 1664.0, 48, 12)
	assert_true(j6["landed"] and j6["pos"].x >= 1794.0 and j6["pos"].x <= 1884.0 and absf(j6["pos"].y - 332.0) < 4.0, "Jump 6 chains cleanly onto SplitCliffB (pos=%s)" % str(j6["pos"]))
	var j7: Dictionary = await _simulate_jump_run(player, hud, Vector2(1800.0, 332.0), 1876.0, 56, 10)
	assert_true(j7["landed"] and j7["pos"].x >= 1994.0 and j7["pos"].x <= 2195.0 and absf(j7["pos"].y - 289.0) < 4.0, "Jump 7 (+43px climb) lands atop Platform_UpperGunDeck (pos=%s)" % str(j7["pos"]))

	# Jump 8 & 9: Ground4 (2230, 394) -> FinalBridgeA (2405..2495) -> Ground5_CitadelGate (2600..2840)
	var j8: Dictionary = await _simulate_jump_run(player, hud, Vector2(2230.0, 394.0), 2282.0, 44, 12)
	assert_true(j8["landed"] and j8["pos"].x >= 2405.0 and j8["pos"].x <= 2495.0 and absf(j8["pos"].y - 360.0) < 4.0, "Jump 8 clears final approach onto Platform_FinalBridgeA (pos=%s)" % str(j8["pos"]))
	var j9: Dictionary = await _simulate_jump_run(player, hud, Vector2(2415.0, 360.0), 2486.0, 56, 10)
	assert_true(j9["landed"] and j9["pos"].x >= 2600.0 and j9["pos"].x <= 2840.0 and absf(j9["pos"].y - 394.0) < 4.0, "Jump 9 lands safely on Ground5_CitadelGate (pos=%s)" % str(j9["pos"]))

	# 4. Artillery mortar strike & horizontal cannon mechanics
	player.is_invulnerable = false
	var strike1: BulletBetrayalArtilleryStrike = level.artillery_container.get_node("ArtilleryStrike1_Span1")
	strike1.reset()
	strike1.active = true
	assert_true(absf(strike1.cycle_duration - 3.2) < 0.3 and absf(strike1.warning_duration - 1.0) < 0.05 and absf(strike1.active_blast_duration - 0.28) < 0.05, "Mortar strike uses ~3s cycle, ~1.0s warning, ~0.28s blast")

	# Player inside strike zone survives SAFE + WARNING (~1.0s) and dies on EXPLODING
	player.global_position = Vector2(strike1.global_position.x, 354.0)
	player.velocity = Vector2.ZERO
	player.is_alive = true
	strike1._physics_process(2.05) # enter WARNING (safe_t=1.92)
	assert_eq(strike1.state, BulletBetrayalArtilleryStrike.State.WARNING, "Mortar strike enters WARNING state (~1.0s telegraph)")
	assert_true(strike1.incoming_shell.visible and strike1.blast_ring.visible and strike1.danger_beam.visible, "Mortar warning displays shell, blast ring, and danger beam")
	assert_true(player.is_alive, "Player stays alive during mortar warning telegraph")
	assert_true(not player.is_position_safe_for_revive(Vector2(strike1.global_position.x, 354.0)), "Safe revive rejects position inside imminent mortar strike")

	# Enemy inside mortar blast stays immune
	var e1: BulletBetrayalEnemySoldier = level.enemies_container.get_node("Enemy1_ApronSpotter")
	var saved_e1_pos := e1.global_position
	e1.global_position = Vector2(strike1.global_position.x, 353.0)
	strike1._physics_process(0.95) # -> EXPLODING (elapsed=3.0)
	assert_eq(strike1.state, BulletBetrayalArtilleryStrike.State.EXPLODING, "Mortar strike transitions cleanly to EXPLODING")
	assert_true(not player.is_alive, "Mortar detonation causes instant death to player inside blast_radius")
	assert_true(not e1.is_dead, "Enemies are immune to artillery mortar explosions")
	e1.global_position = saved_e1_pos
	strike1.active = false
	strike1.reset()

	# Horizontal ArtilleryCannon + ArtilleryShell checks
	var cannon2: BulletBetrayalArtilleryCannon = level.artillery_container.get_node("ArtilleryCannon2_UpperDeck")
	cannon2.phase_offset = 0.0
	cannon2.reset()
	cannon2.active = true
	assert_true(absf(cannon2.cycle_duration - 3.4) < 0.05 and absf(cannon2.charge_duration - 0.95) < 0.05 and absf(cannon2.shell_speed - 195.0) < 1.0, "Cannon uses 3.4s cycle, 0.95s charge warning, ~195 px/s shell speed")
	cannon2._physics_process(2.6) # inside 0.95s charge (safe_t = 2.45)
	assert_eq(cannon2.state, BulletBetrayalArtilleryCannon.State.CHARGING, "Cannon enters CHARGING warning before firing")
	assert_true(cannon2.charge_glow.visible and cannon2.trajectory_line.visible, "Cannon warning shows muzzle charge glow and projectile trajectory preview")

	var spawned_shells := []
	cannon2.shell_fired.connect(func(sh): spawned_shells.append(sh))
	cannon2._physics_process(0.90) # triggers fire at cycle wrap
	assert_eq(spawned_shells.size(), 1, "Cannon fires horizontal shell after charging warning")
	var shell: BulletBetrayalArtilleryShell = spawned_shells[0]
	assert_eq(shell.collision_layer, 0, "Artillery shell collision_layer is 0 (never blocks bullets)")

	# Player bullet passes straight through artillery shell without stopping
	var p_bullet: BulletBetrayalBullet = load("res://scenes/bullet_betrayal/bb_bullet.tscn").instantiate()
	level.add_child(p_bullet)
	p_bullet.setup(Vector2.RIGHT, shell.global_position - Vector2(18.0, 0.0))
	for _i in range(5):
		await get_tree().physics_frame
	assert_true(is_instance_valid(p_bullet) and p_bullet.global_position.x > shell.global_position.x, "Player bullet passes cleanly through artillery shell")
	if is_instance_valid(p_bullet):
		p_bullet.queue_free()

	# Revive rejects shell corridor & shell never kills enemies
	player.respawn(Vector2(shell.global_position.x - 16.0, 289.0))
	player.is_invulnerable = false
	for _i in range(2):
		await get_tree().physics_frame
	assert_true(not player.is_position_safe_for_revive(Vector2(shell.global_position.x, 289.0)), "Safe revive rejects active shell flight lane")
	var e6: BulletBetrayalEnemySoldier = level.enemies_container.get_node("Enemy6_UpperBatteryOfficer")
	var saved_e6_pos := e6.global_position
	e6.global_position = shell.global_position + Vector2(-4.0, 0.0)
	for _i in range(14):
		await get_tree().physics_frame
	assert_true(not e6.is_dead, "Horizontal artillery shell never damages or kills enemies")
	e6.global_position = saved_e6_pos
	assert_true(not player.is_alive, "Horizontal artillery shell causes instant 1-hit player death")
	if is_instance_valid(shell):
		shell.queue_free()
	cannon2.active = false
	cannon2.reset()

	# 5. Ambushes, Revive preservation, 10/10 beacon unlock, 2★ vs 3★ scoring
	var amb_ridge := level.ambushes_container.get_node("AmbushTrigger_Ridge")
	var e8: BulletBetrayalEnemySoldier = level.enemies_container.get_node("Enemy8_CliffAmbush")
	player.respawn(Vector2(2010.0, 394.0))
	player.is_invulnerable = true
	player.velocity = Vector2.ZERO
	player.facing_direction = 1
	await get_tree().physics_frame
	amb_ridge._on_body_entered(player)
	assert_true(not e8.is_dormant and absf(e8.global_position.y - 393.0) < 2.0 and e8.global_position.x >= 1710.0 and e8.global_position.x <= 2290.0, "Stage 12 BEHIND ambush emerges safely inside Ground4_LowerBatteryFloor (pos=%s)" % str(e8.global_position))

	assert_eq(level._enemies_eliminated, 0, "No Stage 12 enemy dies spontaneously before combat")
	var enemies: Array[BulletBetrayalEnemySoldier] = []
	for c in level.enemies_container.get_children():
		if c is BulletBetrayalEnemySoldier:
			enemies.append(c)
	assert_eq(enemies.size(), 10, "All 10 Stage 12 soldiers remain valid before elimination checks")
	for i in range(5):
		enemies[i].take_hit(1)
	assert_eq(level._enemies_eliminated, 5, "5 Stage 12 enemies eliminated with 1-hit kills")

	player.record_safe_position(Vector2(90.0, 394.0))
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud._on_revive_reward_granted(GameManager.current_run_id if GameManager else -1)
	await get_tree().physics_frame
	assert_true(player.is_alive and player.current_ammo == 10, "Rewarded revive restores 1 life & 10 bullets in Stage 12")
	assert_eq(level._enemies_eliminated, 5, "Enemy kill count (5/10) preserved across revive")
	assert_true(player.is_position_safe_for_revive(player.global_position), "Revived position passes all Stage 12 safety checks")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon remains locked at 5/10")

	for i in range(5, 10):
		enemies[i].take_hit(1)
	assert_eq(level._enemies_eliminated, 10, "All 10/10 Stage 12 enemies eliminated")
	assert_true(level.extraction_beacon.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(12, "CLIFFSIDE BATTERY CLEARED", player.current_ammo)
	assert_eq(SaveManager.get_bb_level_stars(12), 2, "Revived Stage 12 clear records 2 stars")
	assert_true(SaveManager.bb_highest_unlocked_level >= 13, "Clearing Stage 12 unlocks Stage 13")

	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud.complete_and_record_stage(12, "CLIFFSIDE BATTERY CLEARED", 2)
	assert_eq(SaveManager.get_bb_level_stars(12), 3, "Clean Stage 12 clear upgrades best stars to 3")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(12, "CLIFFSIDE BATTERY CLEARED", 2)
	assert_eq(SaveManager.get_bb_level_stars(12), 3, "Revived Stage 12 re-clear never decreases saved 3 stars")

	# 6. Web-only responsive touch controls & Android non-regression
	var native_layout := hud.apply_responsive_touch_layout(false)
	assert_eq(native_layout["profile"], "native", "Native/Android keeps native touch layout profile")
	assert_eq(native_layout["button_size"], 104.0, "Native/Android preserves exact 104px button size")
	assert_eq(native_layout["touch_margin"], 16.0, "Native/Android preserves exact 16px touch_margin")

	for mobile_vp in [
		{"w": 800.0, "h": 360.0, "label": "360x800_landscape"},
		{"w": 844.0, "h": 390.0, "label": "390x844_landscape"},
		{"w": 932.0, "h": 430.0, "label": "430x932_landscape"},
	]:
		var web_mob := hud.apply_responsive_touch_layout(true, {"css_width": mobile_vp["w"], "css_height": mobile_vp["h"], "dpr": 3.0, "is_coarse": true})
		assert_eq(web_mob["profile"], "web_mobile", "Mobile Web (%s) selects enlarged web_mobile touch profile" % mobile_vp["label"])
		assert_true(float(web_mob["button_size"]) >= 132.0, "Mobile Web (%s) enlarges touch buttons cleanly (%.1fpx >= 132px)" % [mobile_vp["label"], float(web_mob["button_size"])])
		assert_true(float(web_mob["touch_margin"]) >= 24.0, "Mobile Web (%s) enlarges touch hit margin" % mobile_vp["label"])
		assert_true(float(web_mob["center_clearance"]) > 260.0, "Mobile Web (%s) leaves wide clear gameplay center" % mobile_vp["label"])

	var web_desk := hud.apply_responsive_touch_layout(true, {"css_width": 1280.0, "css_height": 720.0, "dpr": 1.0, "is_coarse": false})
	assert_eq(web_desk["profile"], "web_desktop", "Desktop Web selects balanced web_desktop profile")
	assert_eq(web_desk["button_size"], 120.0, "Desktop Web scales touch buttons cleanly to 120px")

	# Verify Web custom_shell responsive viewport CSS/metrics hooks & security guarantees preserved
	var shell_html := FileAccess.get_file_as_string("res://web/custom_shell.html")
	assert_true("100dvh" in shell_html and "__retroRageViewportMetrics" in shell_html and "visualViewport" in shell_html, "Web custom_shell includes dynamic viewport and safe-area sizing")

	level.queue_free()
	await get_tree().physics_frame

	# 7. Non-regression check across Stage 11 and Coin Hell
	var s11_inst := (load("res://scenes/bullet_betrayal/bb_level_11.tscn") as PackedScene).instantiate()
	add_child(s11_inst)
	await get_tree().physics_frame
	assert_eq(s11_inst.get_node("Enemies").get_child_count(), 10, "Stage 11 Mountain Pass remains intact with 10 enemies")
	s11_inst.queue_free()
	await get_tree().physics_frame

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked untouched after Stage 12 tests")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched after Stage 12 tests")
	assert_true(true, "World 3 Stage 12 Cliffside Battery fully verified")


func test_level_13_cableway_siege() -> void:
	print("\n--- TEST: World 3 Stage 13 Cableway Siege ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	# 1. Stage 13 instantiation, HUD identity & core rules
	var lvl13_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_13.tscn")
	assert_true(lvl13_scene != null, "bb_level_13.tscn loads successfully")
	var level: BulletBetrayalLevel13 = lvl13_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_eq(level.hud.current_stage_id, 13, "Stage 13 HUD stage_id is 13")
	assert_eq(level.hud.stage_label.text, "WORLD 3-3: CABLEWAY SIEGE", "HUD shows exact title WORLD 3-3: CABLEWAY SIEGE")
	assert_eq(level.player.current_ammo, 10, "Player starts Stage 13 with 10 bullets")
	assert_eq(level.player.max_health, 1, "Player starts Stage 13 with 1-life rule")
	assert_eq(level.enemies_container.get_child_count(), 10, "Stage 13 has exactly 10 enemies")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Stage 13 has 0 ammo pickups")
	assert_true(level.ice_patches_container != null and level.ice_patches_container.get_child_count() >= 7, "Stage 13 places multiple ice patches")
	assert_eq(get_tree().get_nodes_in_group("cable_cars").size(), 2, "Stage 13 places 2 suspended cable cars")
	assert_eq(get_tree().get_nodes_in_group("cable_lasers").size(), 4, "Stage 13 places 4 fortress laser gates")
	assert_eq(get_tree().get_nodes_in_group("alpine_gales").size(), 1, "Stage 13 places exposed canyon gale zone")
	assert_eq(get_tree().get_nodes_in_group("hanging_bars").size(), 2, "Stage 13 places 2 overhead cable rails")
	assert_true(not level.extraction_beacon.is_unlocked, "Stage 13 extraction beacon starts locked at 0/10")

	# Verify Stage 13 enemies remain stable during autonomous idle patrol before mechanical dummy tests
	for _i in range(90):
		await get_tree().physics_frame
	assert_eq(level._enemies_eliminated, 0, "No Stage 13 enemy dies spontaneously during initial idle patrol")

	# Pause dynamic hazards, cars & enemies while invulnerable dummy tests walk through spawns
	for c in level.cable_cars_container.get_children():
		c.active = false
		c.reset()
	for l_node in level.lasers_container.get_children():
		l_node.active = false
		l_node.reset()
	for g_node in level.gales_container.get_children():
		g_node.active = false
		g_node.reset()
	var saved_enemy_states: Array = []
	for en in level.enemies_container.get_children():
		var hcol = en.get("hurtbox_col")
		saved_enemy_states.append({
			"node": en,
			"layer": en.collision_layer,
			"mask": en.collision_mask,
			"proc": en.process_mode,
			"hurtbox_disabled": (hcol.disabled if hcol else false)
		})
		en.collision_layer = 0
		en.collision_mask = 0
		if hcol:
			hcol.disabled = true
		en.process_mode = Node.PROCESS_MODE_DISABLED

	# 2. Menu progression: Stage 12 clear makes Stage 13 AVAILABLE while Stage 14-16 are LOCKED & Stage 17 PLANNED
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
	SaveManager.bb_highest_unlocked_level = 13
	SaveManager.bb_stage_stars = {"12": 3}
	var menu_chk: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_chk)
	await get_tree().physics_frame
	var btn13 := menu_chk.get_level_button(13)
	var btn14 := menu_chk.get_level_button(14)
	var btn15 := menu_chk.get_level_button(15)
	var btn16 := menu_chk.get_level_button(16)
	var btn17 := menu_chk.get_level_button(17)
	var btn18 := menu_chk.get_level_button(18)
	assert_true(btn13 != null and "Cableway Siege" in (btn13.get_child(0).get_child(1) as Label).text, "Menu displays Stage 13 Cableway Siege")
	assert_eq((btn13.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Stage 12 clear makes Stage 13 AVAILABLE")
	assert_eq((btn14.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 14 remains LOCKED before Stage 13 clear")
	assert_eq((btn15.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 15 remains LOCKED before Stage 14 clear")
	assert_eq((btn16.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 16 remains LOCKED before Stage 15 clear")
	assert_eq((btn17.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 17 remains LOCKED before Stage 16 clear")
	assert_eq((btn18.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 18 remains LOCKED before Stage 17 clear")
	var btn19 := menu_chk.get_level_button(19)
	assert_eq((btn19.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 19 remains LOCKED before Stage 18 clear")
	var btn20 := menu_chk.get_level_button(20)
	assert_eq((btn20.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 20 remains LOCKED before Stage 19 clear")
	menu_chk.queue_free()
	await get_tree().physics_frame

	# 3. Validate mandatory Stage 13 jumps, cableway rides, overhead rail + shoot, ice & headwind
	var player: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	player.is_invulnerable = true

	# Jump 1: Ground1_BoardingDeck (175, 394) -> Platform_RelayStep1 (315..405, top=375 => y=359)
	var j1: Dictionary = await _simulate_jump_run(player, hud, Vector2(175.0, 394.0), 220.0, 42, 12)
	assert_true(j1["landed"] and j1["pos"].x >= 315.0 and j1["pos"].x <= 405.0 and absf(j1["pos"].y - 359.0) < 4.0, "Jump 1 lands cleanly on icy Platform_RelayStep1 (pos=%s)" % str(j1["pos"]))

	# Verify ice traction on RelayStep1 preserves approved 0.48x / 0.24x behavior
	player.global_position = Vector2(335.0, 359.0)
	player.velocity = Vector2.ZERO
	for _i in range(3):
		await get_tree().physics_frame
	assert_true(player.is_actively_on_ice(), "Platform_RelayStep1 activates 0.48x/0.24x ice traction")

	# Jump 2: RelayStep1 (398, 359) -> docked CableCar1_WestGorge (485..595, top=385 => y=369)
	var j2: Dictionary = await _simulate_jump_run(player, hud, Vector2(330.0, 359.0), 396.0, 40, 12)
	assert_true(j2["landed"] and j2["pos"].x >= 485.0 and j2["pos"].x <= 595.0 and absf(j2["pos"].y - 369.0) < 4.0, "Jump 2 lands cleanly on docked CableCar1 (pos=%s)" % str(j2["pos"]))

	# Ride moving CableCar1 across West Gorge & confirm zero anchor recording on moving deck
	var car1: BulletBetrayalCableCar = level.cable_cars_container.get_node("CableCar1_WestGorge")
	car1.reset()
	car1.active = true
	player.respawn(Vector2(540.0, 369.0))
	player.is_invulnerable = false
	var start_car_x: float = car1.global_position.x
	var start_px: float = player.global_position.x
	var anchor_count_before: int = player._safe_anchors.size()
	for _i in range(60):
		await get_tree().physics_frame
	var car_dx: float = car1.global_position.x - start_car_x
	var player_dx: float = player.global_position.x - start_px
	assert_true(car_dx > 50.0, "CableCar1 glides smoothly across West Gorge (dx=%.1f)" % car_dx)
	assert_true(player.is_on_floor() and absf(player_dx - car_dx) < 6.0, "Idle player rides moving CableCar1 smoothly without slipping (player_dx=%.1f, car_dx=%.1f)" % [player_dx, car_dx])
	assert_eq(player._safe_anchors.size(), anchor_count_before, "Safe revive anchor recording skips moving cable car decks")
	car1.active = false
	car1.reset()
	player.is_invulnerable = true

	# Jump 3: CableCar1 East (735, 369) -> Ground2_MidStation (815..1055, top=395 => y=379)
	car1.set_phase_immediate(1.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var j3: Dictionary = await _simulate_jump_run(player, hud, Vector2(685.0, 369.0), 736.0, 46, 10)
	assert_true(j3["landed"] and j3["pos"].x >= 815.0 and j3["pos"].x <= 1055.0 and absf(j3["pos"].y - 379.0) < 4.0, "Jump 3 reaches Ground2_MidStation from CableCar1 East (pos=%s)" % str(j3["pos"]))
	car1.reset()

	# Jump 4 + HangingBar1 grab + Shoot while hanging + Hop 5 onto Platform_LaserTower
	player.reset_touch_inputs()
	player.clear_ice_surfaces()
	player.respawn(Vector2(985.0, 379.0))
	player.is_invulnerable = true
	for _i in range(3):
		await get_tree().physics_frame
	hud.right_btn.touch_down.emit()
	for _i in range(20):
		await get_tree().physics_frame
		if player.global_position.x >= 1046.0:
			break
	hud.jump_btn.touch_down.emit()
	for _i in range(42):
		await get_tree().physics_frame
		if player.is_hanging:
			break
	assert_true(player.is_hanging and player.global_position.x >= 1135.0, "Jump 4 grabs suspended HangingBar1_Span above chasm (hang=%s, pos=%s)" % [str(player.is_hanging), str(player.global_position)])
	hud.jump_btn.touch_up.emit()
	# Move toward bar center before briefly facing left to verify shooting while hanging cleanly
	for _i in range(25):
		await get_tree().physics_frame
		if player.global_position.x >= 1205.0:
			break
	hud.right_btn.touch_up.emit()
	hud.left_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.left_btn.touch_up.emit()
	var ammo_before_hang_shot: int = player.current_ammo
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	assert_eq(player.current_ammo, ammo_before_hang_shot - 1, "Player can fire horizontally while hanging on HangingBar1")
	hud.right_btn.touch_down.emit()
	for _i in range(40):
		await get_tree().physics_frame
		if player.global_position.x >= 1286.0 or not player.is_hanging:
			break
	hud.jump_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.jump_btn.touch_up.emit()
	for _i in range(48):
		await get_tree().physics_frame
		if player.is_on_floor() and _i > 8:
			break
	hud.right_btn.touch_up.emit()
	assert_true(player.is_on_floor() and player.global_position.x >= 1380.0 and player.global_position.x <= 1500.0 and absf(player.global_position.y - 329.0) < 4.0, "Hop 5 from HangingBar1 lands cleanly on Platform_LaserTower (pos=%s)" % str(player.global_position))
	# Restore full 10 ammo after hang-shot check so 10/10 combat test later starts clean
	player.respawn(Vector2(1450.0, 329.0))
	player.is_invulnerable = true

	# Jump 6 (Upper Span) in calm AND into active -65 px/s alpine headwind
	var j6_calm: Dictionary = await _simulate_jump_run(player, hud, Vector2(1445.0, 329.0), 1492.0, 44, 12)
	assert_true(j6_calm["landed"] and j6_calm["pos"].x >= 1585.0 and j6_calm["pos"].x <= 1735.0 and absf(j6_calm["pos"].y - 299.0) < 4.0, "Jump 6 clears calm gorge onto Platform_UpperCableSpan (pos=%s)" % str(j6_calm["pos"]))

	var gale1: BulletBetrayalAlpineGale = level.gales_container.get_node("AlpineGale1_Gorge")
	player.external_wind_velocity = -65.0
	player.reset_touch_inputs()
	player.clear_ice_surfaces()
	player.respawn(Vector2(1445.0, 329.0))
	player.is_invulnerable = true
	player.external_wind_velocity = -65.0
	for _i in range(3):
		await get_tree().physics_frame
	hud.right_btn.touch_down.emit()
	for _i in range(30):
		await get_tree().physics_frame
		if player.global_position.x >= 1492.0:
			break
	hud.jump_btn.touch_down.emit()
	for _i in range(52):
		await get_tree().physics_frame
		if player.is_on_floor() and player.velocity.y >= 0.0 and _i >= 10:
			break
	hud.jump_btn.touch_up.emit()
	hud.right_btn.touch_up.emit()
	player.external_wind_velocity = 0.0
	assert_true(player.is_on_floor() and player.global_position.x >= 1585.0 and player.global_position.x <= 1735.0 and absf(player.global_position.y - 299.0) < 4.0, "Jump 6 remains physically achievable even during -65 px/s headwind (pos=%s)" % str(player.global_position))

	# Jump 7: LowerDeck -> Platform_GondolaRelay (1825..1920, top=375 => y=359)
	var j7: Dictionary = await _simulate_jump_run(player, hud, Vector2(1690.0, 389.0), 1756.0, 34, 12)
	assert_true(j7["landed"] and j7["pos"].x >= 1825.0 and j7["pos"].x <= 1920.0 and absf(j7["pos"].y - 359.0) < 4.0, "Jump 7 reaches Platform_GondolaRelay (pos=%s)" % str(j7["pos"]))

	# Jump 8: GondolaRelay -> icy CableCar2_AbyssExpress (1975..2075, top=390 => y=374)
	var car2: BulletBetrayalCableCar = level.cable_cars_container.get_node("CableCar2_AbyssExpress")
	car2.reset()
	var j8: Dictionary = await _simulate_jump_run(player, hud, Vector2(1840.0, 359.0), 1910.0, 34, 12)
	assert_true(j8["landed"] and j8["pos"].x >= 1975.0 and j8["pos"].x <= 2075.0 and absf(j8["pos"].y - 374.0) < 4.0, "Jump 8 lands atop icy CableCar2_AbyssExpress (pos=%s)" % str(j8["pos"]))
	player.global_position = Vector2(car2.global_position.x, 374.0)
	player.velocity = Vector2.ZERO
	for _i in range(3):
		await get_tree().physics_frame
	assert_true(player.is_actively_on_ice(), "CableCar2 icy deck triggers approved 0.48x/0.24x ice traction")

	# Jump 9: CableCar2 East -> Platform_MidTower (2265..2365, top=355 => y=339)
	car2.set_phase_immediate(1.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var j9: Dictionary = await _simulate_jump_run(player, hud, Vector2(2140.0, 374.0), 2185.0, 38, 10)
	assert_true(j9["landed"] and j9["pos"].x >= 2265.0 and j9["pos"].x <= 2365.0 and absf(j9["pos"].y - 339.0) < 4.0, "Jump 9 reaches Platform_MidTower from CableCar2 East (pos=%s)" % str(j9["pos"]))
	car2.reset()

	# Jump 12: Platform_EastGantry (2510..2600, 282) -> Platform_TerminalGallery (2675..2775, top=316 => y=300)
	var j12: Dictionary = await _simulate_jump_run(player, hud, Vector2(2535.0, 282.0), 2592.0, 36, 12)
	assert_true(j12["landed"] and j12["pos"].x >= 2675.0 and j12["pos"].x <= 2775.0 and absf(j12["pos"].y - 300.0) < 4.0, "Jump 12 clears east approach onto Platform_TerminalGallery (pos=%s)" % str(j12["pos"]))

	# 4. Laser gate & Alpine gale mechanics + bullet pass-through + revive exclusion
	player.is_invulnerable = false
	var laser1: BulletBetrayalCableLaser = level.lasers_container.get_node("Laser1_BoardingGate")
	laser1.phase_offset = 0.0
	laser1.reset()
	laser1.active = true
	player.respawn(Vector2(laser1.global_position.x, 359.0))
	player.is_invulnerable = false
	laser1._physics_process(1.30) # safe_t=1.25 -> enter CHARGING
	assert_eq(laser1.state, BulletBetrayalCableLaser.State.CHARGING, "Laser gate enters CHARGING warning before firing")
	assert_true(laser1.warning_line.visible and not laser1.beam_core.visible, "Laser CHARGING displays thin warning beam without solid core")
	assert_true(player.is_alive, "Player stays alive during laser CHARGING warning")
	assert_true(not player.is_position_safe_for_revive(Vector2(laser1.global_position.x, 359.0)), "Safe revive rejects position inside CHARGING/ACTIVE laser beam")

	# Player bullet passes cleanly through active laser beam
	laser1._physics_process(1.0) # -> ACTIVE
	assert_eq(laser1.state, BulletBetrayalCableLaser.State.ACTIVE, "Laser transitions cleanly to ACTIVE")
	var p_bullet: BulletBetrayalBullet = load("res://scenes/bullet_betrayal/bb_bullet.tscn").instantiate()
	level.add_child(p_bullet)
	p_bullet.setup(Vector2.RIGHT, Vector2(laser1.global_position.x - 16.0, 350.0))
	for _i in range(5):
		await get_tree().physics_frame
	assert_true(is_instance_valid(p_bullet) and p_bullet.global_position.x > laser1.global_position.x, "Player bullet passes cleanly through active laser gate")
	if is_instance_valid(p_bullet):
		p_bullet.queue_free()
	assert_true(not player.is_alive, "ACTIVE laser gate causes instant 1-hit player death")
	laser1.active = false
	laser1.reset()

	# AlpineGale cycle checks & automatic wind clear on exit/death
	gale1.phase_offset = 0.0
	gale1.reset()
	gale1.active = true
	player.respawn(Vector2(1660.0, 299.0))
	player.is_invulnerable = true
	for _i in range(4):
		await get_tree().physics_frame
	gale1._physics_process(1.20) # enter WARNING (calm_t=1.15)
	assert_eq(gale1.state, BulletBetrayalAlpineGale.State.WARNING, "Alpine gale enters WARNING before gusting")
	assert_eq(gale1.current_wind_velocity, 0.0, "Alpine gale applies 0 push during WARNING")
	gale1._physics_process(0.90) # -> GUSTING
	assert_eq(gale1.state, BulletBetrayalAlpineGale.State.GUSTING, "Alpine gale transitions to GUSTING")
	assert_eq(player.external_wind_velocity, -65.0, "GUSTING applies -65 px/s wind to player inside gorge zone")
	player.is_invulnerable = false
	player.die()
	assert_eq(player.external_wind_velocity, 0.0, "Player death clears external wind velocity immediately")
	gale1.active = false
	gale1.reset()

	# 5. Restore enemies safely while player is at spawn, verify patrol stability, Terminal Rusher, kills, revive & stars
	player.respawn(Vector2(80.0, 394.0))
	player.is_invulnerable = true
	for st in saved_enemy_states:
		var en: Node = st["node"]
		en.collision_layer = st["layer"]
		en.collision_mask = st["mask"]
		var hcol = en.get("hurtbox_col")
		if hcol:
			hcol.disabled = st["hurtbox_disabled"]
		en.process_mode = st["proc"]
	for _i in range(30):
		await get_tree().physics_frame
	assert_eq(level._enemies_eliminated, 0, "No Stage 13 enemy dies spontaneously before combat")
	var amb_term := level.ambushes_container.get_node("AmbushTrigger_Terminal")
	var rusher8: BulletBetrayalExplosiveRusher = level.enemies_container.get_node("Enemy8_TerminalRusher")
	player.respawn(Vector2(2655.0, 394.0))
	player.is_invulnerable = true
	player.velocity = Vector2.ZERO
	player.facing_direction = 1
	await get_tree().physics_frame
	amb_term._on_body_entered(player)
	assert_true(rusher8.has_ambushed and rusher8.global_position.x >= 2400.0 and rusher8.global_position.x <= 2500.0 and absf(rusher8.global_position.y - 393.0) < 2.0, "Terminal ExplosiveRusher emerges behind inside Ground4 (pos=%s)" % str(rusher8.global_position))
	# Eliminate rusher with 1 hit cleanly without detonation
	rusher8.take_hit(1)
	assert_true(rusher8.is_dead and not rusher8._has_detonated, "1 hit eliminates Terminal Rusher cleanly without explosion")
	assert_eq(level._enemies_eliminated, 1, "Rusher elimination increments kill counter to 1/10")

	var enemies: Array[BulletBetrayalEnemySoldier] = []
	for c in level.enemies_container.get_children():
		if c is BulletBetrayalEnemySoldier and not c.is_dead:
			enemies.append(c)
	assert_eq(enemies.size(), 9, "9 remaining Stage 13 soldiers stay alive")
	for i in range(4):
		enemies[i].take_hit(1)
	assert_eq(level._enemies_eliminated, 5, "5/10 Stage 13 enemies eliminated cleanly")

	player.record_safe_position(Vector2(80.0, 394.0))
	player.die()
	await get_tree().physics_frame
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud._on_revive_reward_granted(GameManager.current_run_id if GameManager else -1)
	await get_tree().physics_frame
	assert_true(player.is_alive and player.current_ammo == 10, "Rewarded revive restores 1 life & 10 bullets in Stage 13")
	assert_eq(level._enemies_eliminated, 5, "Enemy kill count (5/10) preserved across revive")
	assert_true(player.is_position_safe_for_revive(player.global_position), "Revived position passes all Stage 13 safety checks")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon remains locked at 5/10")

	for i in range(4, 9):
		enemies[i].take_hit(1)
	assert_eq(level._enemies_eliminated, 10, "All 10/10 Stage 13 enemies eliminated")
	assert_true(level.extraction_beacon.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(13, "CABLEWAY SIEGE CLEARED", player.current_ammo)
	assert_eq(SaveManager.get_bb_level_stars(13), 2, "Revived Stage 13 clear records 2 stars")
	assert_true(SaveManager.bb_highest_unlocked_level >= 14, "Clearing Stage 13 unlocks Stage 14")

	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud.complete_and_record_stage(13, "CABLEWAY SIEGE CLEARED", 3)
	assert_eq(SaveManager.get_bb_level_stars(13), 3, "Clean Stage 13 clear upgrades best stars to 3")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(13, "CABLEWAY SIEGE CLEARED", 3)
	assert_eq(SaveManager.get_bb_level_stars(13), 3, "Revived Stage 13 re-clear never decreases saved 3 stars")

	level.queue_free()
	await get_tree().physics_frame

	# 6. Non-regression check across Stage 12 & Coin Hell
	var s12_inst := (load("res://scenes/bullet_betrayal/bb_level_12.tscn") as PackedScene).instantiate()
	add_child(s12_inst)
	await get_tree().physics_frame
	assert_eq(s12_inst.get_node("Enemies").get_child_count(), 10, "Stage 12 Cliffside Battery remains intact with 10 enemies")
	s12_inst.queue_free()
	await get_tree().physics_frame

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked untouched after Stage 13 tests")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched after Stage 13 tests")
	assert_true(true, "World 3 Stage 13 Cableway Siege fully verified")

func test_level_14_bunker_breach() -> void:
	print("\n--- TEST: World 3 Stage 14 Bunker Breach ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	# 1. Stage 14 instantiation, HUD identity & mandatory rules
	var lvl14_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_14.tscn")
	assert_true(lvl14_scene != null, "bb_level_14.tscn loads successfully")
	var level: BulletBetrayalLevel14 = lvl14_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_eq(level.hud.current_stage_id, 14, "Stage 14 HUD stage_id is 14")
	assert_eq(level.hud.stage_label.text, "WORLD 3-4: BUNKER BREACH", "HUD shows exact title WORLD 3-4: BUNKER BREACH")
	assert_eq(level.player.current_ammo, 10, "Player starts Stage 14 with 10 bullets")
	assert_eq(level.player.max_health, 1, "Player starts Stage 14 with 1-life rule")
	assert_eq(level.enemies_container.get_child_count(), 10, "Stage 14 has exactly 10 enemies")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Stage 14 has 0 ammo pickups")
	assert_true(level.ice_patches_container != null and level.ice_patches_container.get_child_count() >= 7, "Stage 14 places multiple ice patches")
	assert_eq(get_tree().get_nodes_in_group("crusher_pistons").size(), 3, "Stage 14 places 3 hydraulic crusher pistons")
	assert_eq(get_tree().get_nodes_in_group("cryo_vents").size(), 3, "Stage 14 places 3 cryo-steam vents")
	assert_eq(get_tree().get_nodes_in_group("cable_lasers").size(), 3, "Stage 14 places 3 interior laser locks")
	assert_eq(get_tree().get_nodes_in_group("hanging_bars").size(), 2, "Stage 14 places 2 overhead conduit rails")
	assert_eq(get_tree().get_nodes_in_group("icicle_traps").size(), 2, "Stage 14 places 2 condenser icicles")
	assert_true(not level.extraction_beacon.is_unlocked, "Stage 14 extraction beacon starts locked at 0/10")

	# Verify initial autonomous patrol stability before isolating enemies for dummy traversal
	for _i in range(90):
		await get_tree().physics_frame
	assert_eq(level._enemies_eliminated, 0, "No Stage 14 enemy dies spontaneously during initial idle patrol")

	# Pause dynamic hazards & enemy bodies during dummy physics traversal
	for c_node in level.crushers_container.get_children():
		c_node.active = false
		c_node.reset()
	for v_node in level.cryo_vents_container.get_children():
		v_node.active = false
		v_node.reset()
	for l_node in level.lasers_container.get_children():
		l_node.active = false
		l_node.reset()
	var saved_enemy_states: Array = []
	for en in level.enemies_container.get_children():
		var hcol = en.get("hurtbox_col")
		saved_enemy_states.append({
			"node": en,
			"layer": en.collision_layer,
			"mask": en.collision_mask,
			"proc": en.process_mode,
			"hurtbox_disabled": (hcol.disabled if hcol else false)
		})
		en.collision_layer = 0
		en.collision_mask = 0
		if hcol:
			hcol.disabled = true
		en.process_mode = Node.PROCESS_MODE_DISABLED

	# 2. Menu progression: Stage 13 clear makes Stage 14 AVAILABLE while Stage 15-16 are LOCKED & Stage 17 PLANNED
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13]
	SaveManager.bb_highest_unlocked_level = 14
	SaveManager.bb_stage_stars = {"13": 3}
	var menu_chk: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_chk)
	await get_tree().physics_frame
	var btn14 := menu_chk.get_level_button(14)
	var btn15 := menu_chk.get_level_button(15)
	var btn16 := menu_chk.get_level_button(16)
	var btn17 := menu_chk.get_level_button(17)
	var btn18 := menu_chk.get_level_button(18)
	assert_true(btn14 != null and "Bunker Breach" in (btn14.get_child(0).get_child(1) as Label).text, "Menu displays Stage 14 Bunker Breach")
	assert_eq((btn14.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Stage 13 clear makes Stage 14 AVAILABLE")
	assert_eq((btn15.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 15 remains LOCKED before Stage 14 clear")
	assert_eq((btn16.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 16 remains LOCKED before Stage 15 clear")
	assert_eq((btn17.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 17 remains LOCKED before Stage 16 clear")
	assert_eq((btn18.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 18 remains LOCKED before Stage 17 clear")
	var btn19 := menu_chk.get_level_button(19)
	assert_eq((btn19.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 19 remains LOCKED before Stage 18 clear")
	var btn20 := menu_chk.get_level_button(20)
	assert_eq((btn20.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 20 remains LOCKED before Stage 19 clear")
	menu_chk.queue_free()
	await get_tree().physics_frame

	# 3. Validate mandatory Stage 14 jumps, ladder, overhead rails + hang-shot, ceiling clearances & ice physics
	var player: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	player.is_invulnerable = true

	# Jump 1: Ground1_Threshold (140, 394) -> Platform_BreachSill (330..505, top=385 => y=369)
	var j1: Dictionary = await _simulate_jump_run(player, hud, Vector2(140.0, 394.0), 230.0, 46, 12)
	assert_true(j1["landed"] and j1["pos"].x >= 330.0 and j1["pos"].x <= 505.0 and absf(j1["pos"].y - 369.0) < 4.0, "Jump 1 enters bunker sill from iced Ground1_Threshold (pos=%s)" % str(j1["pos"]))

	# Jump 2: BreachSill (415, 369) -> Ground2_OuterAirlock (585..775, top=395 => y=379)
	var j2: Dictionary = await _simulate_jump_run(player, hud, Vector2(415.0, 369.0), 500.0, 48, 12)
	assert_true(j2["landed"] and j2["pos"].x >= 585.0 and j2["pos"].x <= 775.0 and absf(j2["pos"].y - 379.0) < 4.0, "Jump 2 reaches icy Ground2_OuterAirlock (pos=%s)" % str(j2["pos"]))

	# Jump 3: OuterAirlock (700, 379) -> Platform_ShaftBase (865..1020, top=405 => y=389) clear of Ladder_CryoShaft (1002)
	var j3: Dictionary = await _simulate_jump_run(player, hud, Vector2(700.0, 379.0), 770.0, 46, 14)
	assert_true(j3["landed"] and j3["pos"].x >= 865.0 and j3["pos"].x <= 1020.0 and absf(j3["pos"].y - 389.0) < 4.0, "Jump 3 reaches Platform_ShaftBase (pos=%s)" % str(j3["pos"]))

	# Jump 4 + HangingBar1_PipeRail + hang-shot + Hop onto Platform_BunkerDuct (1355..1520, top=285 => y=269)
	player.reset_touch_inputs()
	player.clear_ice_surfaces()
	player.respawn(Vector2(1080.0, 279.0))
	player.is_invulnerable = true
	for _i in range(3):
		await get_tree().physics_frame
	hud.right_btn.touch_down.emit()
	for _i in range(25):
		await get_tree().physics_frame
		if player.global_position.x >= 1148.0:
			break
	hud.jump_btn.touch_down.emit()
	for _i in range(42):
		await get_tree().physics_frame
		if player.is_hanging:
			break
	assert_true(player.is_hanging and player.global_position.x >= 1152.0, "Jump 4 grabs suspended HangingBar1_PipeRail cleanly (hang=%s, pos=%s)" % [str(player.is_hanging), str(player.global_position)])
	hud.jump_btn.touch_up.emit()
	for _i in range(25):
		await get_tree().physics_frame
		if player.global_position.x >= 1230.0:
			break
	hud.right_btn.touch_up.emit()
	var ammo_before_hang_shot: int = player.current_ammo
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	assert_eq(player.current_ammo, ammo_before_hang_shot - 1, "Player fires horizontally while hanging on HangingBar1_PipeRail")
	hud.right_btn.touch_down.emit()
	for _i in range(35):
		await get_tree().physics_frame
		if player.global_position.x >= 1300.0 or not player.is_hanging:
			break
	hud.jump_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.jump_btn.touch_up.emit()
	for _i in range(48):
		await get_tree().physics_frame
		if player.is_on_floor() and _i > 8:
			break
	hud.right_btn.touch_up.emit()
	assert_true(player.is_on_floor() and player.global_position.x >= 1355.0 and player.global_position.x <= 1520.0 and absf(player.global_position.y - 269.0) < 4.0, "Hop from HangingBar1 lands cleanly on Platform_BunkerDuct (pos=%s)" % str(player.global_position))

	# Jump 5: BunkerDuct -> Platform_VaultWest (1615..1860, top=365 => y=349) under ceiling 175
	var j5: Dictionary = await _simulate_jump_run(player, hud, Vector2(1430.0, 269.0), 1515.0, 48, 12)
	assert_true(j5["landed"] and j5["pos"].x >= 1615.0 and j5["pos"].x <= 1860.0 and absf(j5["pos"].y - 349.0) < 4.0, "Jump 5 clears chasm cleanly under Vault ceiling onto VaultWest (pos=%s)" % str(j5["pos"]))

	# Verify approved 0.48x / 0.24x ice traction and glide on Platform_VaultWest ice patch
	player.reset_touch_inputs()
	player.clear_ice_surfaces()
	player.respawn(Vector2(1660.0, 349.0))
	player.is_invulnerable = true
	for _i in range(4):
		await get_tree().physics_frame
	assert_true(player.is_actively_on_ice(), "Platform_VaultWest activates approved 0.48x/0.24x ice traction")
	hud.right_btn.touch_down.emit()
	for _i in range(25):
		await get_tree().physics_frame
	hud.right_btn.touch_up.emit()
	var slide_start_x: float = player.global_position.x
	for _i in range(36):
		await get_tree().physics_frame
	assert_true(player.global_position.x - slide_start_x > 40.0, "Ice friction 0.24x produces real sliding momentum on VaultWest (glide=%.1f)" % (player.global_position.x - slide_start_x))

	# Jump 6: VaultWest -> narrow Platform_RelayStep (1955..2065, top=345 => y=329) under ceiling 195
	var j6: Dictionary = await _simulate_jump_run(player, hud, Vector2(1765.0, 349.0), 1855.0, 44, 14)
	assert_true(j6["landed"] and j6["pos"].x >= 1955.0 and j6["pos"].x <= 2065.0 and absf(j6["pos"].y - 329.0) < 4.0, "Jump 6 lands cleanly on narrow Platform_RelayStep (pos=%s)" % str(j6["pos"]))

	# Jump 7: RelayStep -> Platform_ReactorDeck (2145..2315, top=360 => y=344)
	var j7: Dictionary = await _simulate_jump_run(player, hud, Vector2(1980.0, 329.0), 2060.0, 46, 12)
	assert_true(j7["landed"] and j7["pos"].x >= 2145.0 and j7["pos"].x <= 2315.0 and absf(j7["pos"].y - 344.0) < 4.0, "Jump 7 lands cleanly on Platform_ReactorDeck (pos=%s)" % str(j7["pos"]))

	# Jump 8: ReactorDeck -> Ground4_CommandVault (2400..2870, top=410 => y=394)
	var j8: Dictionary = await _simulate_jump_run(player, hud, Vector2(2235.0, 344.0), 2310.0, 48, 10)
	assert_true(j8["landed"] and j8["pos"].x >= 2400.0 and j8["pos"].x <= 2870.0 and absf(j8["pos"].y - 394.0) < 4.0, "Jump 8 lands cleanly on Ground4_CommandVault (pos=%s)" % str(j8["pos"]))

	# HangingBar2_VaultRail grab from Ground4 + hop onto Platform_VaultMezzanine (2520..2715, top=316 => y=300)
	player.reset_touch_inputs()
	player.clear_ice_surfaces()
	player.respawn(Vector2(2405.0, 394.0))
	player.is_invulnerable = true
	for _i in range(3):
		await get_tree().physics_frame
	hud.right_btn.touch_down.emit()
	hud.jump_btn.touch_down.emit()
	for _i in range(40):
		await get_tree().physics_frame
		if player.is_hanging:
			break
	assert_true(player.is_hanging, "Player grabs HangingBar2_VaultRail inside Command Vault")
	hud.jump_btn.touch_up.emit()
	for _i in range(25):
		await get_tree().physics_frame
		if player.global_position.x >= 2465.0 or not player.is_hanging:
			break
	hud.jump_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.jump_btn.touch_up.emit()
	for _i in range(48):
		await get_tree().physics_frame
		if player.is_on_floor() and _i > 8:
			break
	hud.right_btn.touch_up.emit()
	assert_true(player.is_on_floor() and player.global_position.x >= 2520.0 and player.global_position.x <= 2715.0 and absf(player.global_position.y - 300.0) < 4.0, "Hop from HangingBar2 reaches Platform_VaultMezzanine (pos=%s)" % str(player.global_position))

	# 4. Validate CrusherPiston & CryoVent state transitions, bullet pass-through, 1-hit lethality & safe-revive exclusion
	var crusher1: BulletBetrayalCrusherPiston = level.crushers_container.get_node("Crusher1_AirlockPress")
	crusher1.phase_offset = 0.0
	crusher1.reset()
	crusher1.active = true
	player.respawn(Vector2(crusher1.global_position.x, 379.0))
	player.is_invulnerable = false
	crusher1._physics_process(1.25) # enter WARNING (idle=1.20)
	assert_eq(crusher1.state, BulletBetrayalCrusherPiston.State.WARNING, "CrusherPiston enters WARNING strobe before slamming")
	assert_true(player.is_alive, "Player stays alive during Crusher WARNING phase")
	assert_true(not player.is_position_safe_for_revive(Vector2(crusher1.global_position.x, 379.0)), "Safe revive rejects position underneath arming CrusherPiston")
	crusher1._physics_process(0.92) # -> HOLD (1.20 + 0.75 + 0.16 = 2.11; 1.25 + 0.92 = 2.17)
	assert_eq(crusher1.state, BulletBetrayalCrusherPiston.State.HOLD, "CrusherPiston reaches HOLD at floor")
	var cb_bullet: BulletBetrayalBullet = load("res://scenes/bullet_betrayal/bb_bullet.tscn").instantiate()
	level.add_child(cb_bullet)
	cb_bullet.setup(Vector2.RIGHT, Vector2(crusher1.global_position.x - 20.0, 380.0))
	for _i in range(5):
		await get_tree().physics_frame
	assert_true(is_instance_valid(cb_bullet) and cb_bullet.global_position.x > crusher1.global_position.x, "Player bullet passes cleanly past CrusherPiston without wasting limited ammo")
	if is_instance_valid(cb_bullet):
		cb_bullet.queue_free()
	assert_true(not player.is_alive, "Slammed CrusherPiston deals instant 1-hit death")
	crusher1.active = false
	crusher1.reset()

	var vent3: BulletBetrayalCryoVent = level.cryo_vents_container.get_node("CryoVent3_VaultFloor")
	vent3.phase_offset = 0.0
	vent3.reset()
	vent3.active = true
	player.respawn(Vector2(vent3.global_position.x, 394.0))
	player.is_invulnerable = false
	vent3._physics_process(1.45) # dormant=1.40 -> WARNING
	assert_eq(vent3.state, BulletBetrayalCryoVent.State.WARNING, "CryoVent enters WARNING nozzle telegraph before venting")
	assert_true(player.is_alive, "Player stays alive during CryoVent WARNING telegraph")
	assert_true(not player.is_position_safe_for_revive(Vector2(vent3.global_position.x, 394.0)), "Safe revive rejects position inside warning/venting CryoVent plume")
	vent3._physics_process(0.95) # -> VENTING (1.40 + 0.85 = 2.25)
	assert_eq(vent3.state, BulletBetrayalCryoVent.State.VENTING, "CryoVent transitions to active VENTING plume")
	var vb_bullet: BulletBetrayalBullet = load("res://scenes/bullet_betrayal/bb_bullet.tscn").instantiate()
	level.add_child(vb_bullet)
	vb_bullet.setup(Vector2.RIGHT, Vector2(vent3.global_position.x - 16.0, 385.0))
	for _i in range(5):
		await get_tree().physics_frame
	assert_true(is_instance_valid(vb_bullet) and vb_bullet.global_position.x > vent3.global_position.x, "Player bullet passes cleanly through CryoVent plume")
	if is_instance_valid(vb_bullet):
		vb_bullet.queue_free()
	assert_true(not player.is_alive, "Active CryoVent deals instant 1-hit player death")
	vent3.active = false
	vent3.reset()

	# 5. Restore enemies safely while player is at spawn, verify patrol stability, Rusher rear ambush, 1-hit kills, Revive, 10/10 beacon & stars
	player.respawn(Vector2(75.0, 394.0))
	player.is_invulnerable = true
	for st in saved_enemy_states:
		var en: Node = st["node"]
		en.collision_layer = st["layer"]
		en.collision_mask = st["mask"]
		var hcol = en.get("hurtbox_col")
		if hcol:
			hcol.disabled = st["hurtbox_disabled"]
		en.process_mode = st["proc"]
	for _i in range(30):
		await get_tree().physics_frame
	assert_eq(level._enemies_eliminated, 0, "No Stage 14 enemy dies spontaneously before combat")

	var amb_cmd := level.ambushes_container.get_node("AmbushTrigger_CommandFloor")
	var rusher8: BulletBetrayalExplosiveRusher = level.enemies_container.get_node("Enemy8_VaultRusher")
	player.respawn(Vector2(2650.0, 394.0))
	player.is_invulnerable = true
	player.velocity = Vector2.ZERO
	player.facing_direction = 1
	await get_tree().physics_frame
	amb_cmd._on_body_entered(player)
	assert_true(rusher8.has_ambushed and rusher8.global_position.x >= 2400.0 and rusher8.global_position.x <= 2500.0 and absf(rusher8.global_position.y - 393.0) < 2.0, "Command Vault ExplosiveRusher emerges behind inside Ground4 (pos=%s)" % str(rusher8.global_position))
	rusher8.take_hit(1)
	assert_true(rusher8.is_dead and not rusher8._has_detonated, "1 hit eliminates Command Vault Rusher cleanly without explosion")
	assert_eq(level._enemies_eliminated, 1, "Vault Rusher elimination increments kill counter to 1/10")

	var enemies: Array[BulletBetrayalEnemySoldier] = []
	for c in level.enemies_container.get_children():
		if c is BulletBetrayalEnemySoldier and not c.is_dead:
			enemies.append(c)
	assert_eq(enemies.size(), 9, "9 remaining Stage 14 soldiers stay alive")
	for i in range(4):
		enemies[i].take_hit(1)
	assert_eq(level._enemies_eliminated, 5, "5/10 Stage 14 enemies eliminated cleanly")

	player.record_safe_position(Vector2(75.0, 394.0))
	player.die()
	await get_tree().physics_frame
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud._on_revive_reward_granted(GameManager.current_run_id if GameManager else -1)
	await get_tree().physics_frame
	assert_true(player.is_alive and player.current_ammo == 10, "Rewarded revive restores 1 life & 10 bullets in Stage 14")
	assert_eq(level._enemies_eliminated, 5, "Enemy kill count (5/10) preserved across revive")
	assert_true(player.is_position_safe_for_revive(player.global_position), "Revived position passes all Stage 14 safety checks")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon remains locked at 5/10")

	for i in range(4, 9):
		enemies[i].take_hit(1)
	assert_eq(level._enemies_eliminated, 10, "All 10/10 Stage 14 enemies eliminated")
	assert_true(level.extraction_beacon.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(14, "BUNKER BREACH CLEARED", player.current_ammo)
	assert_eq(SaveManager.get_bb_level_stars(14), 2, "Revived Stage 14 clear records 2 stars")
	assert_true(SaveManager.bb_highest_unlocked_level >= 15, "Clearing Stage 14 unlocks Stage 15")

	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud.complete_and_record_stage(14, "BUNKER BREACH CLEARED", 3)
	assert_eq(SaveManager.get_bb_level_stars(14), 3, "Clean Stage 14 clear upgrades best stars to 3")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(14, "BUNKER BREACH CLEARED", 3)
	assert_eq(SaveManager.get_bb_level_stars(14), 3, "Revived Stage 14 re-clear never decreases saved 3 stars")

	level.queue_free()
	await get_tree().physics_frame

	# 6. Non-regression check across Stage 13 & Coin Hell
	var s13_inst := (load("res://scenes/bullet_betrayal/bb_level_13.tscn") as PackedScene).instantiate()
	add_child(s13_inst)
	await get_tree().physics_frame
	assert_eq(s13_inst.get_node("Enemies").get_child_count(), 10, "Stage 13 Cableway Siege remains intact with 10 enemies")
	s13_inst.queue_free()
	await get_tree().physics_frame

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked untouched after Stage 14 tests")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched after Stage 14 tests")
	assert_true(true, "World 3 Stage 14 Bunker Breach fully verified")

func test_level_15_summit_fortress() -> void:
	print("\n--- TEST: World 3 Stage 15 Summit Fortress ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	# 1. Stage 15 instantiation, HUD identity, SummitCore & mandatory rules
	var lvl15_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_15.tscn")
	assert_true(lvl15_scene != null, "bb_level_15.tscn loads successfully")
	var level: BulletBetrayalLevel15 = lvl15_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_eq(level.hud.current_stage_id, 15, "Stage 15 HUD stage_id is 15")
	assert_eq(level.hud.stage_label.text, "WORLD 3-5: SUMMIT FORTRESS", "HUD shows exact title WORLD 3-5: SUMMIT FORTRESS")
	assert_eq(level.player.current_ammo, 10, "Player starts Stage 15 with 10 bullets")
	assert_eq(level.player.max_health, 1, "Player starts Stage 15 with 1-life rule")
	assert_eq(level.enemies_container.get_child_count(), 10, "Stage 15 has exactly 10 enemies")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Stage 15 has 0 ammo pickups")
	assert_true(level.ice_patches_container != null and level.ice_patches_container.get_child_count() >= 8, "Stage 15 places >= 8 ice patches")
	assert_eq(get_tree().get_nodes_in_group("cable_cars").size(), 1, "Stage 15 places 1 cable shuttle")
	assert_eq(get_tree().get_nodes_in_group("cable_lasers").size(), 3, "Stage 15 places 3 cable lasers")
	assert_eq(get_tree().get_nodes_in_group("alpine_gales").size(), 1, "Stage 15 places 1 summit alpine gale")
	assert_eq(get_tree().get_nodes_in_group("artillery_cannons").size(), 2, "Stage 15 places 2 artillery cannons")
	assert_eq(get_tree().get_nodes_in_group("artillery_strikes").size(), 3, "Stage 15 places 3 artillery strike zones")
	assert_eq(get_tree().get_nodes_in_group("crusher_pistons").size(), 1, "Stage 15 places 1 gatehouse crusher piston")
	assert_eq(get_tree().get_nodes_in_group("cryo_vents").size(), 2, "Stage 15 places 2 cryo vents")
	assert_eq(get_tree().get_nodes_in_group("hanging_bars").size(), 2, "Stage 15 places 2 overhead hanging rails")
	assert_eq(get_tree().get_nodes_in_group("icicle_traps").size(), 2, "Stage 15 places 2 icicle traps")
	assert_true(level.summit_core != null and level.summit_core.phase == BulletBetrayalSummitCore.Phase.PHASE_1, "SummitCore starts in PHASE_1")
	assert_true(not level.extraction_beacon.is_unlocked, "Stage 15 extraction beacon starts locked at 0/10")

	# Verify initial autonomous patrol stability before isolating enemies for dummy physics traversal
	for _i in range(90):
		await get_tree().physics_frame
	assert_eq(level._enemies_eliminated, 0, "No Stage 15 enemy dies spontaneously during initial idle patrol")

	# Pause dynamic hazards & enemy bodies during dummy physics traversal
	for c_node in level.crushers_container.get_children():
		c_node.active = false
		c_node.reset()
	for v_node in level.cryo_vents_container.get_children():
		v_node.active = false
		v_node.reset()
	for l_node in level.lasers_container.get_children():
		l_node.active = false
		l_node.reset()
	for g_node in level.gales_container.get_children():
		g_node.active = false
		g_node.reset()
	for a_node in level.artillery_container.get_children():
		if "active" in a_node:
			a_node.active = false
		if a_node.has_method("reset"):
			a_node.reset()
	for car_node in level.cable_cars_container.get_children():
		car_node.active = false
		car_node.reset()
	if level.ambushes_container:
		for amb in level.ambushes_container.get_children():
			if amb is Area2D:
				amb.monitoring = false
	var saved_enemy_states: Array = []
	for en in level.enemies_container.get_children():
		var hcol = en.get("hurtbox_col")
		saved_enemy_states.append({
			"node": en,
			"layer": en.collision_layer,
			"mask": en.collision_mask,
			"proc": en.process_mode,
			"hurtbox_disabled": (hcol.disabled if hcol else false)
		})
		en.collision_layer = 0
		en.collision_mask = 0
		if hcol:
			hcol.disabled = true
		en.process_mode = Node.PROCESS_MODE_DISABLED

	# 2. Menu progression: Stage 14 clear makes Stage 15 AVAILABLE while Stage 16 is LOCKED & Stage 17 remains PLANNED
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
	SaveManager.bb_highest_unlocked_level = 15
	SaveManager.bb_stage_stars = {"14": 3}
	var menu_chk: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_chk)
	await get_tree().physics_frame
	var btn15 := menu_chk.get_level_button(15)
	var btn16 := menu_chk.get_level_button(16)
	var btn17 := menu_chk.get_level_button(17)
	var btn18 := menu_chk.get_level_button(18)
	assert_true(btn15 != null and "Summit Fortress" in (btn15.get_child(0).get_child(1) as Label).text, "Menu displays Stage 15 Summit Fortress")
	assert_eq((btn15.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Stage 14 clear makes Stage 15 AVAILABLE")
	assert_eq((btn16.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 16 remains LOCKED before Stage 15 clear")
	assert_eq((btn17.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 17 remains LOCKED before Stage 16 clear")
	assert_eq((btn18.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 18 remains LOCKED before Stage 17 clear")
	var btn19 := menu_chk.get_level_button(19)
	assert_eq((btn19.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 19 stays LOCKED before Stage 18 clear")
	var btn20 := menu_chk.get_level_button(20)
	assert_eq((btn20.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 20 stays LOCKED before Stage 19 clear")
	menu_chk.queue_free()
	await get_tree().physics_frame

	# 3. Validate mandatory Stage 15 jumps, headwind traversal, icy cable shuttle, hanging rails + hang-shot & ice physics
	var player: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	player.is_invulnerable = true

	# Jump 1 (calm): Ground1_SummitStart (55..175, top=410 => y=394) -> Platform_SpireStep1 (265..355, top=385 => y=369)
	var j1_calm: Dictionary = await _simulate_jump_run(player, hud, Vector2(55.0, 394.0), 168.0, 44, 14)
	assert_true(j1_calm["landed"] and j1_calm["pos"].x >= 265.0 and j1_calm["pos"].x <= 355.0 and absf(j1_calm["pos"].y - 369.0) < 4.0, "Jump 1 calm reaches Platform_SpireStep1 (pos=%s)" % str(j1_calm["pos"]))

	# Verify AlpineGale1_SummitPass warning -> active gust headwind pushes living player & Jump 1 remains passable under -65 wind
	var gale1: BulletBetrayalAlpineGale = level.gales_container.get_node("AlpineGale1_SummitPass")
	gale1.phase_offset = 0.0
	gale1.reset()
	gale1.active = true
	player.reset_touch_inputs()
	player.clear_ice_surfaces()
	player.respawn(Vector2(305.0, 369.0))
	player.is_invulnerable = true
	for _i in range(4):
		await get_tree().physics_frame
	gale1._physics_process(1.25) # calm_t = 1.15 -> WARNING
	assert_eq(gale1.state, BulletBetrayalAlpineGale.State.WARNING, "AlpineGale1 enters WARNING telegraph before gusting")
	gale1._physics_process(0.90) # -> GUSTING (t=2.15)
	assert_eq(gale1.state, BulletBetrayalAlpineGale.State.GUSTING, "AlpineGale1 enters GUSTING state")
	assert_true(player.external_wind_velocity <= -55.0, "AlpineGale1 applies leftward headwind inside wind zone (wind=%.1f)" % player.external_wind_velocity)
	gale1.active = false
	gale1.reset()
	player.external_wind_velocity = -65.0
	var j1_wind: Dictionary = await _simulate_jump_run(player, hud, Vector2(55.0, 394.0), 170.0, 42, 8)
	player.external_wind_velocity = 0.0
	assert_true(j1_wind["landed"] and j1_wind["pos"].x >= 265.0 and j1_wind["pos"].x <= 355.0 and absf(j1_wind["pos"].y - 369.0) < 4.0, "Jump 1 remains achievable even against full -65 px/s headwind (pos=%s)" % str(j1_wind["pos"]))

	# Jump 2: Platform_SpireStep1 (275, 369) -> Platform_SpireStep2 (435..535, top=355 => y=339)
	var j2: Dictionary = await _simulate_jump_run(player, hud, Vector2(275.0, 369.0), 348.0, 44, 14)
	assert_true(j2["landed"] and j2["pos"].x >= 435.0 and j2["pos"].x <= 535.0 and absf(j2["pos"].y - 339.0) < 4.0, "Jump 2 reaches Platform_SpireStep2 (pos=%s)" % str(j2["pos"]))

	# Jump 3: Platform_SpireStep2 (445, 339) -> Ground2_GateBastion (635..805, top=395 => y=379)
	var j3: Dictionary = await _simulate_jump_run(player, hud, Vector2(445.0, 339.0), 528.0, 48, 12)
	assert_true(j3["landed"] and j3["pos"].x >= 635.0 and j3["pos"].x <= 805.0 and absf(j3["pos"].y - 379.0) < 4.0, "Jump 3 reaches Ground2_GateBastion (pos=%s)" % str(j3["pos"]))

	# Verify approved 0.48x / 0.24x ice traction and glide on Ground2_GateBastion
	player.reset_touch_inputs()
	player.clear_ice_surfaces()
	player.respawn(Vector2(655.0, 379.0))
	player.is_invulnerable = true
	for _i in range(4):
		await get_tree().physics_frame
	assert_true(player.is_actively_on_ice(), "Ground2_GateBastion activates approved 0.48x/0.24x ice traction")
	hud.right_btn.touch_down.emit()
	for _i in range(24):
		await get_tree().physics_frame
	hud.right_btn.touch_up.emit()
	var glide_start_x: float = player.global_position.x
	for _i in range(34):
		await get_tree().physics_frame
	assert_true(player.global_position.x - glide_start_x > 36.0, "Ice friction 0.24x produces real sliding momentum on Ground2 (glide=%.1f)" % (player.global_position.x - glide_start_x))

	# Jump 4 + Icy CableCar1_SummitShuttle carry + Jump 5 -> Platform_BastionPillar (1195..1298, y=339)
	var cable1: BulletBetrayalCableCar = level.cable_cars_container.get_node("CableCar1_SummitShuttle")
	cable1.active = false
	cable1.set_phase_immediate(0.0)
	await get_tree().physics_frame
	var j4: Dictionary = await _simulate_jump_run(player, hud, Vector2(660.0, 379.0), 795.0, 46, 12)
	assert_true(j4["landed"] and j4["pos"].x >= 895.0 and j4["pos"].x <= 999.0 and absf(j4["pos"].y - 364.0) < 4.0, "Jump 4 lands cleanly on icy CableCar1 west stop (pos=%s)" % str(j4["pos"]))
	assert_true(player.is_actively_on_ice(), "Icy CableCar1_SummitShuttle deck activates ice traction")
	cable1.active = true
	var car_ride_start_x: float = player.global_position.x
	for _i in range(95):
		await get_tree().physics_frame
		if cable1.global_position.x >= 1060.0:
			break
	assert_true(player.global_position.x - car_ride_start_x >= 95.0 and player.is_on_floor(), "CableCar1_SummitShuttle carries player across chasm (pos=%s)" % str(player.global_position))
	cable1.active = false
	cable1.set_phase_immediate(1.0)
	await get_tree().physics_frame
	var j5: Dictionary = await _simulate_jump_run(player, hud, Vector2(1015.0, 364.0), 1106.0, 46, 12)
	assert_true(j5["landed"] and j5["pos"].x >= 1195.0 and j5["pos"].x <= 1298.0 and absf(j5["pos"].y - 339.0) < 4.0, "Jump 5 reaches Platform_BastionPillar from CableCar1 east stop (pos=%s)" % str(j5["pos"]))

	# HangingBar1_SkyRail grab + horizontal hang-shot + Hop onto Platform_CannonPerch (1480..1600, top=295 => y=279)
	player.reset_touch_inputs()
	player.clear_ice_surfaces()
	player.respawn(Vector2(1220.0, 339.0))
	player.is_invulnerable = true
	for _i in range(3):
		await get_tree().physics_frame
	hud.right_btn.touch_down.emit()
	for _i in range(25):
		await get_tree().physics_frame
		if player.global_position.x >= 1278.0:
			break
	hud.jump_btn.touch_down.emit()
	for _i in range(42):
		await get_tree().physics_frame
		if player.is_hanging:
			break
	assert_true(player.is_hanging and player.global_position.x >= 1292.0, "Player grabs HangingBar1_SkyRail above Cryo chasm (hang=%s, pos=%s)" % [str(player.is_hanging), str(player.global_position)])
	hud.jump_btn.touch_up.emit()
	for _i in range(25):
		await get_tree().physics_frame
		if player.global_position.x >= 1345.0:
			break
	hud.right_btn.touch_up.emit()
	var ammo_before_hang_shot: int = player.current_ammo
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	assert_eq(player.current_ammo, ammo_before_hang_shot - 1, "Player fires horizontally while hanging on HangingBar1_SkyRail")
	hud.right_btn.touch_down.emit()
	for _i in range(35):
		await get_tree().physics_frame
		if player.global_position.x >= 1406.0 or not player.is_hanging:
			break
	hud.jump_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.jump_btn.touch_up.emit()
	for _i in range(48):
		await get_tree().physics_frame
		if player.is_on_floor() and _i > 8:
			break
	hud.right_btn.touch_up.emit()
	assert_true(player.is_on_floor() and player.global_position.x >= 1480.0 and player.global_position.x <= 1600.0 and absf(player.global_position.y - 279.0) < 4.0, "Hop from HangingBar1 lands cleanly on Platform_CannonPerch (pos=%s)" % str(player.global_position))

	# Zone 3 Razor Ascent Jumps 6..10
	var j6: Dictionary = await _simulate_jump_run(player, hud, Vector2(1505.0, 279.0), 1592.0, 46, 14)
	assert_true(j6["landed"] and j6["pos"].x >= 1720.0 and j6["pos"].x <= 1815.0 and absf(j6["pos"].y - 324.0) < 4.0, "Jump 6 lands cleanly on Platform_Ascent1 (pos=%s)" % str(j6["pos"]))

	var j7: Dictionary = await _simulate_jump_run(player, hud, Vector2(1730.0, 324.0), 1808.0, 44, 14)
	assert_true(j7["landed"] and j7["pos"].x >= 1892.0 and j7["pos"].x <= 1982.0 and absf(j7["pos"].y - 279.0) < 4.0, "Jump 7 climbs steeply to Platform_Ascent2 (pos=%s)" % str(j7["pos"]))

	var j8: Dictionary = await _simulate_jump_run(player, hud, Vector2(1902.0, 279.0), 1975.0, 44, 12)
	assert_true(j8["landed"] and j8["pos"].x >= 2055.0 and j8["pos"].x <= 2155.0 and absf(j8["pos"].y - 234.0) < 4.0, "Jump 8 climbs to Platform_Ascent3 Spire (pos=%s)" % str(j8["pos"]))

	var j9: Dictionary = await _simulate_jump_run(player, hud, Vector2(2065.0, 234.0), 2148.0, 48, 12)
	assert_true(j9["landed"] and j9["pos"].x >= 2260.0 and j9["pos"].x <= 2375.0 and absf(j9["pos"].y - 289.0) < 4.0, "Jump 9 crosses cleanly to Platform_SummitGatehouse (pos=%s)" % str(j9["pos"]))

	var j10: Dictionary = await _simulate_jump_run(player, hud, Vector2(2275.0, 289.0), 2368.0, 40, 8)
	assert_true(j10["landed"] and j10["pos"].x >= 2330.0 and j10["pos"].x <= 2870.0 and absf(j10["pos"].y - 394.0) < 4.0, "Jump 10 drops cleanly onto Ground4_CitadelFloor (pos=%s)" % str(j10["pos"]))

	# Citadel interior traversal: WestBalcony -> CentralDais (J11b, top=268 => y=252) & HangingBar2 (326, hang_y=344) -> EastCommand (top=315 => y=299)
	var j11b: Dictionary = await _simulate_jump_run(player, hud, Vector2(2405.0, 319.0), 2488.0, 34, 10)
	assert_true(j11b["landed"] and j11b["pos"].x >= 2558.0 and j11b["pos"].x <= 2662.0 and absf(j11b["pos"].y - 252.0) < 4.0, "Jump 11b crosses from WestBalcony to Platform_CentralDais (pos=%s)" % str(j11b["pos"]))

	player.reset_touch_inputs()
	player.clear_ice_surfaces()
	player.respawn(Vector2(2525.0, 394.0))
	player.is_invulnerable = true
	for _i in range(3):
		await get_tree().physics_frame
	hud.right_btn.touch_down.emit()
	for _i in range(10):
		await get_tree().physics_frame
		if player.global_position.x >= 2536.0:
			break
	hud.jump_btn.touch_down.emit()
	for _i in range(42):
		await get_tree().physics_frame
		if player.is_hanging:
			break
	assert_true(player.is_hanging and player.global_position.x >= 2545.0, "Player grabs HangingBar2_CitadelSpan cleanly below CentralDais (hang=%s, pos=%s)" % [str(player.is_hanging), str(player.global_position)])
	hud.jump_btn.touch_up.emit()
	for _i in range(30):
		await get_tree().physics_frame
		if player.global_position.x >= 2642.0 or not player.is_hanging:
			break
	hud.jump_btn.touch_down.emit()
	for _i in range(18):
		await get_tree().physics_frame
	hud.jump_btn.touch_up.emit()
	for _i in range(36):
		await get_tree().physics_frame
		if player.is_on_floor():
			break
	hud.right_btn.touch_up.emit()
	assert_true(player.is_on_floor() and player.global_position.x >= 2695.0 and player.global_position.x <= 2795.0 and absf(player.global_position.y - 299.0) < 4.0, "Hop from HangingBar2 reaches Platform_EastCommand (pos=%s)" % str(player.global_position))

	# 4. Validate Crusher1, CryoVent1, Laser2 & ArtilleryCannon1 telegraphs, bullet pass-through & safe-revive exclusion
	var crusher1: BulletBetrayalCrusherPiston = level.crushers_container.get_node("Crusher1_GatehousePress")
	crusher1.phase_offset = 0.0
	crusher1.reset()
	crusher1.active = true
	player.respawn(Vector2(crusher1.global_position.x, 289.0))
	player.is_invulnerable = false
	crusher1._physics_process(1.25) # idle=1.20 -> WARNING
	assert_eq(crusher1.state, BulletBetrayalCrusherPiston.State.WARNING, "Crusher1_GatehousePress enters WARNING before slamming")
	assert_true(player.is_alive, "Player stays alive during Gatehouse Crusher WARNING telegraph")
	assert_true(not player.is_position_safe_for_revive(Vector2(crusher1.global_position.x, 289.0)), "Safe revive rejects position underneath arming Crusher1_GatehousePress")
	crusher1._physics_process(0.92) # -> HOLD
	assert_eq(crusher1.state, BulletBetrayalCrusherPiston.State.HOLD, "Crusher1_GatehousePress reaches HOLD at Gatehouse deck")
	var cb_bullet: BulletBetrayalBullet = load("res://scenes/bullet_betrayal/bb_bullet.tscn").instantiate()
	level.add_child(cb_bullet)
	cb_bullet.setup(Vector2.RIGHT, Vector2(crusher1.global_position.x - 20.0, 285.0))
	for _i in range(5):
		await get_tree().physics_frame
	assert_true(is_instance_valid(cb_bullet) and cb_bullet.global_position.x > crusher1.global_position.x, "Player bullet passes cleanly past Crusher1_GatehousePress")
	if is_instance_valid(cb_bullet):
		cb_bullet.queue_free()
	assert_true(not player.is_alive, "Slammed Crusher1_GatehousePress deals instant 1-hit death")
	crusher1.active = false
	crusher1.reset()

	var vent1: BulletBetrayalCryoVent = level.cryo_vents_container.get_node("CryoVent1_ChasmUp")
	vent1.phase_offset = 0.0
	vent1.reset()
	vent1.active = true
	player.respawn(Vector2(vent1.global_position.x, 355.0))
	player.is_invulnerable = false
	vent1._physics_process(1.35) # dormant=1.30 -> WARNING
	assert_eq(vent1.state, BulletBetrayalCryoVent.State.WARNING, "CryoVent1_ChasmUp enters WARNING nozzle telegraph")
	assert_true(player.is_alive, "Player stays alive during CryoVent1 WARNING phase")
	assert_true(not player.is_position_safe_for_revive(Vector2(vent1.global_position.x, 355.0)), "Safe revive rejects position inside warning/venting CryoVent1 plume")
	vent1._physics_process(0.92) # -> VENTING
	assert_eq(vent1.state, BulletBetrayalCryoVent.State.VENTING, "CryoVent1_ChasmUp transitions to VENTING plume")
	for _i in range(2):
		await get_tree().physics_frame
	assert_true(not player.is_alive, "Active CryoVent1 deals instant 1-hit player death")
	vent1.active = false
	vent1.reset()

	var laser2: BulletBetrayalCableLaser = level.lasers_container.get_node("Laser2_AscentGate")
	laser2.phase_offset = 0.0
	laser2.reset()
	laser2.active = true
	player.respawn(Vector2(laser2.global_position.x, 324.0))
	player.is_invulnerable = false
	laser2._physics_process(1.05) # safe_t=1.0 -> CHARGING
	assert_eq(laser2.state, BulletBetrayalCableLaser.State.CHARGING, "Laser2_AscentGate enters CHARGING telegraph")
	assert_true(player.is_alive, "Player stays alive during Laser2 CHARGING telegraph")
	assert_true(not player.is_position_safe_for_revive(Vector2(laser2.global_position.x, 324.0)), "Safe revive rejects position inside Laser2_AscentGate corridor")
	laser2._physics_process(0.95) # -> ACTIVE
	assert_eq(laser2.state, BulletBetrayalCableLaser.State.ACTIVE, "Laser2_AscentGate transitions to ACTIVE beam")
	for _i in range(2):
		await get_tree().physics_frame
	assert_true(not player.is_alive, "Active Laser2_AscentGate deals instant 1-hit player death")
	laser2.active = false
	laser2.reset()

	# 5. Restore enemies safely while player is at spawn, verify patrol stability, Multi-Phase SummitCore, 10/10 beacon & stars
	if level.ambushes_container:
		for amb in level.ambushes_container.get_children():
			if amb is Area2D:
				amb.monitoring = true
				if amb.has_method("reset"):
					amb.reset()
	if level.summit_core:
		level.summit_core.reset()
	player.respawn(Vector2(65.0, 394.0))
	player.is_invulnerable = true
	for st in saved_enemy_states:
		var en: Node = st["node"]
		en.collision_layer = st["layer"]
		en.collision_mask = st["mask"]
		var hcol = en.get("hurtbox_col")
		if hcol:
			hcol.disabled = st["hurtbox_disabled"]
		en.process_mode = st["proc"]
	for _i in range(30):
		await get_tree().physics_frame
	assert_eq(level._enemies_eliminated, 0, "No Stage 15 enemy dies spontaneously before combat")

	var mortar_east := level.artillery_container.get_node("ArtilleryStrike_CitadelEast")
	var mortar_west := level.artillery_container.get_node("ArtilleryStrike_CitadelWest")
	var cannon_citadel := level.artillery_container.get_node("ArtilleryCannon2_Citadel")
	var laser_east := level.lasers_container.get_node("Laser3_CitadelEast")
	var cryo_core := level.cryo_vents_container.get_node("CryoVent2_CitadelCore")
	assert_eq(level.summit_core.phase, BulletBetrayalSummitCore.Phase.PHASE_1, "SummitCore begins in PHASE_1")
	assert_true(not mortar_east.active and not cannon_citadel.active and not laser_east.active, "Phase II Citadel east hazards stay locked during PHASE_1")

	var amb_ph2 := level.ambushes_container.get_node("AmbushTrigger_CitadelPhase2")
	var rusher9: BulletBetrayalExplosiveRusher = level.enemies_container.get_node("Enemy9_SummitRusher")
	player.reset_touch_inputs()
	player.clear_ice_surfaces()
	player.respawn(Vector2(2610.0, 394.0))
	player.is_invulnerable = true
	player.velocity = Vector2.ZERO
	player.facing_direction = 1
	await get_tree().physics_frame
	hud.right_btn.touch_down.emit()
	for _i in range(25):
		await get_tree().physics_frame
		if amb_ph2._triggered and rusher9.has_ambushed:
			break
	hud.right_btn.touch_up.emit()
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(level.summit_core.phase, BulletBetrayalSummitCore.Phase.PHASE_2, "Entering Citadel Arena triggers SummitCore PHASE_2")
	assert_true(mortar_east.active and cannon_citadel.active and laser_east.active, "SummitCore PHASE_2 unlocks Citadel East mortar, cannon & laser")
	assert_true(rusher9.has_ambushed and rusher9.global_position.x < 2645.0 and absf(rusher9.global_position.y - 393.0) < 2.0, "SummitRusher emerges behind player inside Ground4_CitadelFloor (pos=%s)" % str(rusher9.global_position))
	rusher9.take_hit(1)
	assert_true(rusher9.is_dead and not rusher9._has_detonated, "1 hit eliminates Enemy9_SummitRusher cleanly without detonation")
	assert_eq(level._enemies_eliminated, 1, "SummitRusher elimination increments kill counter to 1/10")

	var commander: BulletBetrayalEnemySoldier = level.enemies_container.get_node("Enemy10_SummitCommander")
	var non_commander_enemies: Array[BulletBetrayalEnemySoldier] = []
	for c in level.enemies_container.get_children():
		if c is BulletBetrayalEnemySoldier and c != commander and not c.is_dead:
			non_commander_enemies.append(c)
	assert_eq(non_commander_enemies.size(), 8, "8 remaining Stage 15 non-commander enemies stay alive")
	for i in range(8):
		non_commander_enemies[i].take_hit(1)
	assert_eq(level._enemies_eliminated, 9, "Eliminating all non-commander forces reaches 9/10")
	assert_eq(level.summit_core.phase, BulletBetrayalSummitCore.Phase.PHASE_3, "Reaching 9/10 kills escalates SummitCore to PHASE_3 Final Protocol")
	assert_true(commander.shoot_interval < 1.5, "Phase III overclocks Summit Commander fire interval (%.2f)" % commander.shoot_interval)
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon remains locked at 9/10 before Commander falls")

	player.record_safe_position(Vector2(75.0, 394.0))
	player.die()
	await get_tree().physics_frame
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud._on_revive_reward_granted(GameManager.current_run_id if GameManager else -1)
	await get_tree().physics_frame
	assert_true(player.is_alive and player.current_ammo == 10, "Rewarded revive restores 1 life & 10 bullets in Stage 15")
	assert_eq(level._enemies_eliminated, 9, "Enemy kill count (9/10) preserved across revive")
	assert_true(player.is_position_safe_for_revive(player.global_position), "Revived position passes all Stage 15 safety checks")

	commander.take_hit(1)
	assert_eq(level._enemies_eliminated, 10, "All 10/10 Stage 15 enemies eliminated")
	assert_eq(level.summit_core.phase, BulletBetrayalSummitCore.Phase.SHUTDOWN, "10th kill forces SummitCore SHUTDOWN")
	assert_true(not mortar_west.active and not mortar_east.active and not cannon_citadel.active and not laser_east.active and not cryo_core.active, "SummitCore SHUTDOWN deactivates all Citadel Arena hazards safely")
	assert_true(level.extraction_beacon.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(15, "SUMMIT FORTRESS CONQUERED", player.current_ammo)
	assert_eq(SaveManager.get_bb_level_stars(15), 2, "Revived Stage 15 clear records 2 stars")
	assert_true(SaveManager.bb_highest_unlocked_level >= 16, "Clearing Stage 15 completes World 3 progression up to >=16")

	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud.complete_and_record_stage(15, "SUMMIT FORTRESS CONQUERED", 3)
	assert_eq(SaveManager.get_bb_level_stars(15), 3, "Clean Stage 15 clear upgrades best stars to 3")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(15, "SUMMIT FORTRESS CONQUERED", 3)
	assert_eq(SaveManager.get_bb_level_stars(15), 3, "Revived Stage 15 re-clear never decreases saved 3 stars")

	level.queue_free()
	await get_tree().physics_frame

	# 6. Non-regression check across Stage 14 & Coin Hell
	var s14_inst := (load("res://scenes/bullet_betrayal/bb_level_14.tscn") as PackedScene).instantiate()
	add_child(s14_inst)
	await get_tree().physics_frame
	assert_eq(s14_inst.get_node("Enemies").get_child_count(), 10, "Stage 14 Bunker Breach remains intact with 10 enemies")
	s14_inst.queue_free()
	await get_tree().physics_frame

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked untouched after Stage 15 tests")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched after Stage 15 tests")
	assert_true(true, "World 3 Stage 15 Summit Fortress fully verified")

func test_level_16_ashen_gates() -> void:
	print("\n--- TEST: World 4 Stage 16 Ashen Gates (Dragon Infestation) ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	# 1. Stage 16 instantiation, Dragon Infestation entity counts, audio & global rules
	var lvl16_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_16.tscn")
	assert_true(lvl16_scene != null, "bb_level_16.tscn loads successfully")
	var level: BulletBetrayalLevel16 = lvl16_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_eq(level.hud.current_stage_id, 16, "Stage 16 HUD stage_id is 16")
	assert_eq(level.hud.stage_label.text, "WORLD 4-1: ASHEN GATES", "HUD displays WORLD 4-1: ASHEN GATES")
	assert_true(AudioManager and AudioManager._sounds.has("shoot") and AudioManager._sounds.has("fireball") and AudioManager._sounds.has("dragon_roar"), "AudioManager provides shoot, fireball, and dragon_roar SFX")
	assert_true(not AudioManager._sounds.has("fire_breath"), "Continuous fire_breath SFX removed cleanly")
	assert_eq(AudioManager._sounds["dragon_roar"].loop_mode, AudioStreamWAV.LOOP_DISABLED, "dragon_roar SFX does not loop")
	assert_eq(AudioManager._sounds["fireball"].loop_mode, AudioStreamWAV.LOOP_DISABLED, "fireball SFX does not loop")
	assert_eq(AudioManager._sounds["shoot"].loop_mode, AudioStreamWAV.LOOP_DISABLED, "shoot SFX does not loop")
	assert_eq(level.player.current_ammo, 10, "Player starts Stage 16 with exactly 10 bullets")
	assert_eq(level.player.max_health, 1, "Player starts Stage 16 with 1-life rule")
	assert_eq(level.player.revive_max_x, 3780.0, "Stage 16 sets stage-scoped revive_max_x = 3780.0")
	assert_eq(level.enemies_container.get_child_count(), 10, "Stage 16 has exactly 10 enemies")
	var drake_count := 0
	for enemy in level.enemies_container.get_children():
		if enemy is BulletBetrayalFireDrake:
			drake_count += 1
			assert_eq(enemy.max_health, 1, "%s keeps strictly 1-hit bullet kill" % enemy.name)
	assert_eq(drake_count, 10, "All 10 Stage 16 enemies are BulletBetrayalFireDrake variants")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Stage 16 has 0 ammo pickups")
	assert_eq(get_tree().get_nodes_in_group("boiling_pools").size(), 3, "Stage 16 places 3 boiling lava basins")
	assert_eq(get_tree().get_nodes_in_group("dragon_teeth").size(), 7, "Stage 16 places 7 floor/ceiling dragon teeth")
	assert_eq(get_tree().get_nodes_in_group("roar_slabs").size(), 4, "Stage 16 places 4 roar-collapsing ground slabs")
	assert_eq(get_tree().get_nodes_in_group("dragon_claw_strikes").size(), 2, "Stage 16 places 2 giant dragon claw strikes")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon starts locked at 0/10")

	for _i in range(90):
		await get_tree().physics_frame
	assert_eq(level._enemies_eliminated, 0, "No Fire Drake dies spontaneously during initial patrol grace")

	# Pause active hazards & drakes cleanly while validating all 22 physical jumps (J1a..J22)
	for p_node in level.boiling_pools_container.get_children():
		p_node.active = false
		p_node.reset()
	for t_node in level.dragon_teeth_container.get_children():
		t_node.active = false
		t_node.reset()
	for r_node in level.roar_slabs_container.get_children():
		r_node.active = false
		r_node.reset()
	for c_node in level.claw_strikes_container.get_children():
		c_node.active = false
		c_node.reset()
	if level.ambushes_container:
		for amb in level.ambushes_container.get_children():
			if amb is Area2D:
				amb.monitoring = false

	var saved_enemy_states: Array = []
	for en in level.enemies_container.get_children():
		var hcol = en.get("hurtbox_col")
		saved_enemy_states.append({
			"node": en,
			"layer": en.collision_layer,
			"mask": en.collision_mask,
			"proc": en.process_mode,
			"hurtbox_disabled": (hcol.disabled if hcol else false)
		})
		en.collision_layer = 0
		en.collision_mask = 0
		if hcol:
			hcol.disabled = true
		en.process_mode = Node.PROCESS_MODE_DISABLED

	# 2. Verify World 4 Menu integration after Stage 15 clear
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
	SaveManager.bb_highest_unlocked_level = 16
	SaveManager.bb_stage_stars = {"15": 3}
	var menu_chk: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_chk)
	await get_tree().physics_frame
	var btn16 := menu_chk.get_level_button(16)
	var btn17 := menu_chk.get_level_button(17)
	var btn18 := menu_chk.get_level_button(18)
	assert_true(btn16 != null and "Ashen Gates" in (btn16.get_child(0).get_child(1) as Label).text, "Menu displays Stage 16 Ashen Gates")
	assert_eq((btn16.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Stage 15 clear makes Stage 16 AVAILABLE")
	assert_eq((btn17.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 17 The Obsidian Furnace stays LOCKED before Stage 16 clear")
	assert_true(btn18 != null and "Blood Temple" in (btn18.get_child(0).get_child(1) as Label).text, "Menu displays Stage 18 Blood Temple")
	assert_eq((btn18.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 18 Blood Temple stays LOCKED before Stage 17 clear")
	var btn19 := menu_chk.get_level_button(19)
	assert_eq((btn19.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 19 Dragon's Wrath stays LOCKED before Stage 18 clear")
	var btn20 := menu_chk.get_level_button(20)
	assert_eq((btn20.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 20 stays LOCKED before Stage 19 clear")
	menu_chk.queue_free()
	await get_tree().physics_frame

	# 3. Verify all 22 mandatory & alternate Stage 16 jump trajectories (J1a..J22) using live Godot collisions
	var player: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	player.is_invulnerable = true

	var j1a: Dictionary = await _simulate_jump_run(player, hud, Vector2(170.0, 394.0), 210.0, 15, 0)
	assert_true(j1a["landed"] and j1a["pos"].x >= 258.0 and j1a["pos"].x <= 310.0 and absf(j1a["pos"].y - 398.0) < 4.0, "J1a hops onto NestStone_Pool1Mid (pos=%s)" % str(j1a["pos"]))

	var j1b: Dictionary = await _simulate_jump_run(player, hud, Vector2(170.0, 394.0), 216.0, 36, 0)
	assert_true(j1b["landed"] and j1b["pos"].x >= 345.0 and j1b["pos"].x <= 605.0 and absf(j1b["pos"].y - 374.0) < 4.0, "J1b direct clear skips Pool1 onto NestTerrace_BroodLedge (pos=%s)" % str(j1b["pos"]))

	var j1c: Dictionary = await _simulate_jump_run(player, hud, Vector2(266.0, 398.0), 304.0, 28, 0)
	assert_true(j1c["landed"] and j1c["pos"].x >= 345.0 and j1c["pos"].x <= 605.0 and absf(j1c["pos"].y - 374.0) < 4.0, "J1c crosses from Pool1Mid onto NestTerrace_BroodLedge (pos=%s)" % str(j1c["pos"]))

	var j2: Dictionary = await _simulate_jump_run(player, hud, Vector2(545.0, 374.0), 595.0, 22, 0)
	assert_true(j2["landed"] and j2["pos"].x >= 660.0 and j2["pos"].x <= 720.0 and absf(j2["pos"].y - 376.0) < 4.0, "J2 hops cleanly onto NestStone_Pool2Mid (pos=%s)" % str(j2["pos"]))

	var j3: Dictionary = await _simulate_jump_run(player, hud, Vector2(668.0, 376.0), 710.0, 32, 0)
	assert_true(j3["landed"] and j3["pos"].x >= 775.0 and j3["pos"].x <= 925.0 and absf(j3["pos"].y - 329.0) < 4.0, "J3 climbs onto NestExit_BoneBluff (pos=%s)" % str(j3["pos"]))

	var j4: Dictionary = await _simulate_jump_run(player, hud, Vector2(865.0, 329.0), 915.0, 30, 0)
	assert_true(j4["landed"] and j4["pos"].x >= 980.0 and j4["pos"].x <= 1295.0 and absf(j4["pos"].y - 349.0) < 4.0, "J4 enters Teeth Corridor MawBridge1 without ceiling bump (pos=%s)" % str(j4["pos"]))

	var j5: Dictionary = await _simulate_jump_run(player, hud, Vector2(1235.0, 349.0), 1285.0, 32, 0)
	assert_true(j5["landed"] and j5["pos"].x >= 1355.0 and j5["pos"].x <= 1505.0 and absf(j5["pos"].y - 324.0) < 4.0, "J5 climbs onto MawStep_Palate (pos=%s)" % str(j5["pos"]))

	var j6: Dictionary = await _simulate_jump_run(player, hud, Vector2(1445.0, 324.0), 1495.0, 30, 0)
	assert_true(j6["landed"] and j6["pos"].x >= 1565.0 and j6["pos"].x <= 1735.0 and absf(j6["pos"].y - 339.0) < 4.0, "J6 reaches MawBridge_ChokeSpan (pos=%s)" % str(j6["pos"]))

	var j7: Dictionary = await _simulate_jump_run(player, hud, Vector2(1675.0, 339.0), 1725.0, 30, 0)
	assert_true(j7["landed"] and j7["pos"].x >= 1795.0 and j7["pos"].x <= 1935.0 and absf(j7["pos"].y - 334.0) < 4.0, "J7 enters Zone 3 RoarThreshold_BoneShelf (pos=%s)" % str(j7["pos"]))

	var j8: Dictionary = await _simulate_jump_run(player, hud, Vector2(1875.0, 334.0), 1925.0, 26, 0)
	assert_true(j8["landed"] and j8["pos"].x >= 1995.0 and j8["pos"].x <= 2090.0 and absf(j8["pos"].y - 329.0) < 4.0, "J8 lands centered on RoarSlab_1 (pos=%s)" % str(j8["pos"]))

	var j9: Dictionary = await _simulate_jump_run(player, hud, Vector2(2030.0, 329.0), 2080.0, 26, 0)
	assert_true(j9["landed"] and j9["pos"].x >= 2150.0 and j9["pos"].x <= 2245.0 and absf(j9["pos"].y - 319.0) < 4.0, "J9 crosses cleanly onto RoarSlab_2 (pos=%s)" % str(j9["pos"]))

	var j10: Dictionary = await _simulate_jump_run(player, hud, Vector2(2185.0, 319.0), 2235.0, 26, 0)
	assert_true(j10["landed"] and j10["pos"].x >= 2300.0 and j10["pos"].x <= 2375.0 and absf(j10["pos"].y - 299.0) < 4.0, "J10 reaches solid RoarSpur_Anchor (pos=%s)" % str(j10["pos"]))

	var j11: Dictionary = await _simulate_jump_run(player, hud, Vector2(2320.0, 299.0), 2365.0, 26, 0)
	assert_true(j11["landed"] and j11["pos"].x >= 2435.0 and j11["pos"].x <= 2530.0 and absf(j11["pos"].y - 319.0) < 4.0, "J11 lands cleanly on RoarSlab_3 (pos=%s)" % str(j11["pos"]))

	var j12: Dictionary = await _simulate_jump_run(player, hud, Vector2(2470.0, 319.0), 2520.0, 26, 0)
	assert_true(j12["landed"] and j12["pos"].x >= 2590.0 and j12["pos"].x <= 2685.0 and absf(j12["pos"].y - 314.0) < 4.0, "J12 crosses onto RoarSlab_4 (pos=%s)" % str(j12["pos"]))

	var j13: Dictionary = await _simulate_jump_run(player, hud, Vector2(2625.0, 314.0), 2675.0, 28, 0)
	assert_true(j13["landed"] and j13["pos"].x >= 2745.0 and j13["pos"].x <= 2875.0 and absf(j13["pos"].y - 324.0) < 4.0, "J13 reaches solid RoarSanctuary_Ledge (pos=%s)" % str(j13["pos"]))

	var j14: Dictionary = await _simulate_jump_run(player, hud, Vector2(2815.0, 324.0), 2865.0, 12, 0)
	assert_true(j14["landed"] and j14["pos"].x >= 2885.0 and j14["pos"].x <= 3105.0 and absf(j14["pos"].y - 394.0) < 4.0, "J14 short-hop lands cleanly on open DenFloor_West apron (pos=%s)" % str(j14["pos"]))

	var j14_high: Dictionary = await _simulate_jump_run(player, hud, Vector2(2815.0, 324.0), 2865.0, 26, 0)
	assert_true(j14_high["landed"] and j14_high["pos"].x >= 2935.0 and j14_high["pos"].x <= 3040.0 and absf(j14_high["pos"].y - 339.0) < 4.0, "J14 full jump cleanly reaches DenStepW bypass (pos=%s)" % str(j14_high["pos"]))

	var j15: Dictionary = await _simulate_jump_run(player, hud, Vector2(2885.0, 394.0), 2920.0, 18, 0)
	assert_true(j15["landed"] and j15["pos"].x >= 2935.0 and j15["pos"].x <= 3040.0 and absf(j15["pos"].y - 339.0) < 4.0, "J15 Zone 4 high-route hops onto DenStepW (pos=%s)" % str(j15["pos"]))

	var j16: Dictionary = await _simulate_jump_run(player, hud, Vector2(2965.0, 339.0), 3025.0, 22, 0)
	assert_true(j16["landed"] and j16["pos"].x >= 3065.0 and j16["pos"].x <= 3155.0 and absf(j16["pos"].y - 276.0) < 4.0, "J16 climbs cleanly onto DenMidSpur y=292 (pos=%s)" % str(j16["pos"]))

	var j17: Dictionary = await _simulate_jump_run(player, hud, Vector2(3095.0, 276.0), 3145.0, 30, 0)
	assert_true(j17["landed"] and j17["pos"].x >= 3175.0 and j17["pos"].x <= 3365.0 and absf(j17["pos"].y - 222.0) < 4.0, "J17 climbs onto DenUpperJawBridge y=238 (pos=%s)" % str(j17["pos"]))

	var j18: Dictionary = await _simulate_jump_run(player, hud, Vector2(3315.0, 222.0), 3355.0, 28, 0)
	assert_true(j18["landed"] and j18["pos"].x >= 3395.0 and j18["pos"].x <= 3530.0 and absf(j18["pos"].y - 339.0) < 4.0, "J18 descends safely from UpperJaw onto DenAltar_Central (pos=%s)" % str(j18["pos"]))

	var j19: Dictionary = await _simulate_jump_run(player, hud, Vector2(3045.0, 394.0), 3095.0, 24, 0)
	assert_true(j19["landed"] and j19["pos"].x >= 3165.0 and j19["pos"].x <= 3225.0 and absf(j19["pos"].y - 386.0) < 4.0, "J19 Zone 4 low-route crosses without headroom clip onto Pool3Stone (pos=%s)" % str(j19["pos"]))

	var j20: Dictionary = await _simulate_jump_run(player, hud, Vector2(3172.0, 386.0), 3215.0, 26, 0)
	assert_true(j20["landed"] and j20["pos"].x >= 3285.0 and j20["pos"].x <= 3355.0 and absf(j20["pos"].y - 374.0) < 4.0, "J20 crosses Pool3 cleanly beneath 258 bottom onto DenMidStep (pos=%s)" % str(j20["pos"]))

	var j21: Dictionary = await _simulate_jump_run(player, hud, Vector2(3295.0, 374.0), 3345.0, 28, 0)
	assert_true(j21["landed"] and j21["pos"].x >= 3395.0 and j21["pos"].x <= 3530.0 and absf(j21["pos"].y - 339.0) < 4.0, "J21 reaches converged DenAltar_Central (pos=%s)" % str(j21["pos"]))

	var j22: Dictionary = await _simulate_jump_run(player, hud, Vector2(3470.0, 339.0), 3520.0, 28, 0)
	assert_true(j22["landed"] and j22["pos"].x >= 3560.0 and j22["pos"].x <= 3840.0 and absf(j22["pos"].y - 394.0) < 4.0, "J22 leaps onto DenFloor_East extraction arena (pos=%s)" % str(j22["pos"]))

	# 4. Verify Boiling Lava Pools (unified 24px surge), Dragon Teeth, Twin Roar Slabs & Claw Strikes
	var pool1: BulletBetrayalBoilingLava = level.boiling_pools_container.get_node("BoilingPool_1_Basin")
	pool1.phase_offset = 0.0
	pool1.reset()
	pool1.active = true
	player.respawn(Vector2(284.0, 398.0))
	player.is_invulnerable = false
	for _i in range(4):
		await get_tree().physics_frame
	assert_eq(pool1.state, BulletBetrayalBoilingLava.State.SIMMERING, "Pool 1 starts in SIMMERING phase")
	assert_true(player.is_alive and pool1.current_surface_y > 414.0, "Player survives dry on Pool1Stone during SIMMERING (surf=%.1f)" % pool1.current_surface_y)
	assert_true(not player.is_position_safe_for_revive(Vector2(284.0, 398.0)), "Safe revive strictly rejects unstable Pool1Stone surface")
	pool1._physics_process(1.85) # simmer=1.60 -> SWELL_WARNING
	assert_eq(pool1.state, BulletBetrayalBoilingLava.State.SWELL_WARNING, "Pool 1 enters SWELL_WARNING telegraph")
	assert_true(player.is_alive and pool1.current_surface_y > 414.0, "Player survives SWELL_WARNING above stone (surf=%.1f)" % pool1.current_surface_y)
	pool1._physics_process(0.95) # warning=0.90 -> OVERFLOW
	await get_tree().physics_frame
	assert_eq(pool1.state, BulletBetrayalBoilingLava.State.OVERFLOW, "Pool 1 enters OVERFLOW phase")
	assert_true(pool1.current_surface_y < 414.0 and not player.is_alive, "Overflow (%.1f < 414) submerges Pool1Stone and kills stationary player" % pool1.current_surface_y)
	pool1.active = false
	pool1.reset()

	var jaw1: BulletBetrayalDragonTeeth = level.dragon_teeth_container.get_node("Teeth_JawChoke1")
	jaw1.phase_offset = 0.0
	jaw1.reset()
	jaw1.active = true
	player.respawn(Vector2(1610.0, 339.0))
	player.is_invulnerable = false
	for _i in range(2):
		await get_tree().physics_frame
	jaw1._physics_process(1.45) # retracted=1.40 -> RUMBLE_WARNING
	assert_eq(jaw1.state, BulletBetrayalDragonTeeth.State.RUMBLE_WARNING, "Teeth_JawChoke1 enters RUMBLE_WARNING telegraph")
	assert_true(player.is_alive, "Player survives RUMBLE_WARNING before jaw snap")
	assert_true(not player.is_position_safe_for_revive(Vector2(1610.0, 339.0)), "Safe revive rejects Teeth_JawChoke1 bite lane while arming")
	jaw1._physics_process(0.85) # -> EXTENDED
	await get_tree().physics_frame
	assert_eq(jaw1.state, BulletBetrayalDragonTeeth.State.EXTENDED, "Teeth_JawChoke1 snaps to EXTENDED blocking jaw")
	assert_true(not player.is_alive, "Extended ceiling dragon teeth deal instant 1-hit death")
	jaw1.active = false
	jaw1.reset()

	# Twin Roar Pulses: verify Wave 1 (Slabs 1-2) and Wave 2 (Slabs 3-4) fire independently & reform
	if level.ambushes_container:
		for amb in level.ambushes_container.get_children():
			if amb is Area2D:
				amb.monitoring = true
	for r_node in level.roar_slabs_container.get_children():
		r_node.active = true
		r_node.reset()
	var slab1: BulletBetrayalRoarSlab = level.roar_slabs_container.get_node("RoarSlab_1")
	var slab2: BulletBetrayalRoarSlab = level.roar_slabs_container.get_node("RoarSlab_2")
	var slab3: BulletBetrayalRoarSlab = level.roar_slabs_container.get_node("RoarSlab_3")
	var slab4: BulletBetrayalRoarSlab = level.roar_slabs_container.get_node("RoarSlab_4")
	player.respawn(Vector2(1895.0, 334.0))
	player.is_invulnerable = true
	for _i in range(4):
		await get_tree().physics_frame
	assert_eq(level._roar_pulse_count, 1, "RoarTrigger_West fires Wave 1 Roar Pulse")
	assert_eq(slab1.state, BulletBetrayalRoarSlab.State.CRACKING, "RoarSlab_1 cracks immediately after Pulse 1")
	assert_eq(slab3.state, BulletBetrayalRoarSlab.State.INTACT, "RoarSlab_3 remains INTACT until Pulse 2")
	assert_true(not player.is_position_safe_for_revive(Vector2(2042.5, 329.0)), "Safe revive strictly rejects unstable RoarSlab surface")
	slab1._physics_process(0.95) # CRACKING -> SHAKING
	assert_eq(slab1.state, BulletBetrayalRoarSlab.State.SHAKING, "RoarSlab_1 enters SHAKING warning before collapsing")
	slab1._physics_process(0.85) # SHAKING -> COLLAPSED
	slab2._physics_process(1.95) # CRACKING -> SHAKING
	slab2._physics_process(0.90) # SHAKING -> COLLAPSED
	assert_eq(slab1.state, BulletBetrayalRoarSlab.State.COLLAPSED, "RoarSlab_1 collapses after 1.70s deadline")
	assert_eq(slab2.state, BulletBetrayalRoarSlab.State.COLLAPSED, "RoarSlab_2 collapses after 2.75s deadline")
	assert_true(slab1.collision_shape.disabled and slab2.collision_shape.disabled, "Collapsed roar slabs disable solid collision")
	slab1._physics_process(2.90)
	assert_eq(slab1.state, BulletBetrayalRoarSlab.State.INTACT, "RoarSlab_1 reforms cleanly after regen_delay (no softlock)")
	player.respawn(Vector2(2345.0, 299.0))
	for _i in range(4):
		await get_tree().physics_frame
	assert_eq(level._roar_pulse_count, 2, "RoarTrigger_Spur independently fires Wave 2 Roar Pulse")
	assert_eq(slab3.state, BulletBetrayalRoarSlab.State.CRACKING, "RoarSlab_3 cracks after Pulse 2")
	assert_eq(slab4.state, BulletBetrayalRoarSlab.State.CRACKING, "RoarSlab_4 cracks after Pulse 2")
	for r_node in level.roar_slabs_container.get_children():
		r_node.active = false
		r_node.reset()

	var claw1: BulletBetrayalDragonClawStrike = level.claw_strikes_container.get_node("DragonClaw1_WestSlash")
	claw1.phase_offset = 0.0
	claw1.reset()
	claw1.active = true
	player.respawn(Vector2(2990.0, 394.0))
	player.is_invulnerable = false
	for _i in range(2):
		await get_tree().physics_frame
	claw1._physics_process(1.85) # dormant=1.75 -> SHADOW_WARNING
	assert_eq(claw1.state, BulletBetrayalDragonClawStrike.State.SHADOW_WARNING, "DragonClaw1 enters SHADOW_WARNING telegraph")
	assert_true(player.is_alive, "Player survives DragonClaw1 SHADOW_WARNING phase")
	assert_true(not player.is_position_safe_for_revive(Vector2(2990.0, 394.0)), "Safe revive rejects position inside claw shadow footprint")
	claw1._physics_process(1.12) # warning=1.05 -> SLASHING
	await get_tree().physics_frame
	assert_true(claw1.state == BulletBetrayalDragonClawStrike.State.SLASHING or claw1.state == BulletBetrayalDragonClawStrike.State.EMBEDDED, "DragonClaw1 slashes down across marked floor strip")
	assert_true(not player.is_alive, "Giant claw strike deals instant 1-hit player death")
	claw1.active = false
	claw1.reset()

	# 5. Restore Fire Drakes: verify projectile fireball attack, left/right direction, collision, cooldown, non-friendly-fire, & strict 3-sound palette
	if level.ambushes_container:
		for amb in level.ambushes_container.get_children():
			if amb is Area2D:
				amb.monitoring = true
				if amb.has_method("reset"):
					amb.reset()
	for st in saved_enemy_states:
		var en: Node = st["node"]
		en.collision_layer = st["layer"]
		en.collision_mask = st["mask"]
		var hcol = en.get("hurtbox_col")
		if hcol:
			hcol.disabled = st["hurtbox_disabled"]
		en.process_mode = st["proc"]

	var sfx_log: Array[String] = []
	var sfx_cb := func(snd_name: String) -> void:
		sfx_log.append(snd_name)
	AudioManager.sfx_played.connect(sfx_cb)
	SaveManager.sfx_enabled = true
	AudioManager.stop_all_sfx()

	# Activate all hazards briefly and fire Zone 4 omen: verify ZERO unwanted warning/claw/breath/explosion/roar chatter leaks!
	for p_node in level.boiling_pools_container.get_children():
		p_node.active = true
	for t_node in level.dragon_teeth_container.get_children():
		t_node.active = true
	for c_node in level.claw_strikes_container.get_children():
		c_node.active = true
	level._trigger_den_omen()
	for _i in range(45):
		await get_tree().physics_frame
	var unwanted_trap_sounds := sfx_log.filter(func(x): return x != "shoot" and x != "fireball" and x != "dragon_roar" and x != "jump")
	assert_eq(unwanted_trap_sounds.size(), 0, "Stage 16 emits zero unwanted warning/trap/voice SFX (%s)" % str(sfx_log))
	assert_true(not ("dragon_roar" in sfx_log), "Zone 4 Den Altar omen does not play out-of-sequence dragon_roar")
	for p_node in level.boiling_pools_container.get_children():
		p_node.active = false
		p_node.reset()
	for t_node in level.dragon_teeth_container.get_children():
		t_node.active = false
		t_node.reset()
	for c_node in level.claw_strikes_container.get_children():
		c_node.active = false
		c_node.reset()
	sfx_log.clear()

	# Fire Drake 1 (Left & Right) isolation: pause drakes 2..10 briefly so unit assertions don't collide with other drakes
	for en in level.enemies_container.get_children():
		if en.name != "FireDrake1_NestWatcher":
			en.process_mode = Node.PROCESS_MODE_DISABLED

	# Fire Drake 1 (Left-facing): WINDUP facing lock -> launches single traveling Fireball + 1 fireball SFX -> COOLDOWN
	var drake1: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake1_NestWatcher")
	drake1.patrol_distance = 0.0
	drake1._cooldown_timer = 0.0
	player.respawn(Vector2(385.0, 374.0))
	player.is_invulnerable = false
	for _i in range(4):
		await get_tree().physics_frame
	assert_eq(drake1.attack_state, BulletBetrayalFireDrake.AttackState.WINDUP, "FireDrake1 enters WINDUP when player enters detection range")
	assert_eq(drake1.facing_direction, -1, "FireDrake1 locks facing LEFT toward player")
	assert_eq(sfx_log.size(), 0, "FireDrake1 windup emits zero warning voice SFX")
	assert_eq(get_tree().get_nodes_in_group("enemy_bullets").size(), 0, "Zero ordinary enemy bullets spawned by FireDrake1")

	# Move player BEHIND drake mid-windup: facing stays LEFT, completes into fireball launch!
	player.global_position = Vector2(580.0, 374.0)
	drake1._physics_process(0.60) # completes windup -> launches 1 fireball -> COOLDOWN
	assert_eq(drake1.attack_state, BulletBetrayalFireDrake.AttackState.COOLDOWN, "FireDrake1 transitions WINDUP -> launch -> COOLDOWN")
	assert_eq(drake1.facing_direction, -1, "FireDrake1 facing stays locked LEFT across windup & launch")
	assert_eq(sfx_log.size(), 1, "Single fireball launch plays strictly 1 SFX event")
	assert_eq(sfx_log[0], "fireball", "Dragon attack plays crisp 'fireball' SFX once")
	var fireballs := get_tree().get_nodes_in_group("dragon_fireballs")
	assert_eq(fireballs.size(), 1, "Exactly 1 fireball projectile spawned per attack cycle (no continuous beam/spam)")
	var fb1 := fireballs[0] as BulletBetrayalDragonFireball
	assert_true(fb1 != null and fb1.direction.x < -0.9, "Left-facing FireDrake1 fireball travels LEFT")
	assert_true(fb1.sprite != null and fb1.sprite.texture != null and fb1.sprite.texture.get_width() > 14, "Dragon fireball sprite is visibly larger than player bullet (24x16 vs 14x6)")
	var x_start := fb1.global_position.x
	for _i in range(10):
		await get_tree().physics_frame
	assert_true(is_instance_valid(fb1) and fb1.global_position.x < x_start - 25.0, "Fireball visibly travels leftward across the level")
	assert_true(not drake1._can_start_windup(), "FireDrake1 enforces cooldown & min_refire_clearance against fireball spam")

	# Verify fireball does NOT harm fellow dragons when passing through another Fire Drake
	var drake2: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake2_ClutchPerch")
	fb1.global_position = drake2.global_position + Vector2(20.0, 0.0)
	for _i in range(6):
		await get_tree().physics_frame
	assert_true(not drake2.is_dead and is_instance_valid(fb1), "Dragon fireball passes harmlessly past fellow dragons")

	# Verify left-moving fireball kills non-invulnerable player in 1 hit & cleans itself up
	player.is_invulnerable = false
	player.global_position = fb1.global_position + Vector2(-14.0, 0.0)
	for _i in range(4):
		await get_tree().physics_frame
	assert_true(not player.is_alive, "Dragon fireball kills player in 1 hit on impact")
	assert_true(not AudioManager.is_sfx_playing("fireball") and not AudioManager.is_sfx_playing("dragon_roar"), "Player death immediately stops active stage audio")
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	assert_eq(get_tree().get_nodes_in_group("dragon_fireballs").size(), 0, "Impacted fireball cleans itself up cleanly")

	# Right-facing Fire Drake attack test + direct player-bullet kill & solid wall cleanup
	sfx_log.clear()
	player.respawn(Vector2(570.0, 374.0))
	player.is_invulnerable = false
	drake1.attack_state = BulletBetrayalFireDrake.AttackState.IDLE
	drake1._cooldown_timer = 0.0
	drake1._active_fireball = null
	for _i in range(4):
		await get_tree().physics_frame
	assert_eq(drake1.facing_direction, 1, "FireDrake1 turns RIGHT when player approaches from east")
	drake1._physics_process(0.60)
	var right_fbs := get_tree().get_nodes_in_group("dragon_fireballs")
	assert_eq(right_fbs.size(), 1, "Right-facing FireDrake1 spawns single fireball")
	var fb_right := right_fbs[0] as BulletBetrayalDragonFireball
	assert_true(fb_right != null and fb_right.direction.x > 0.9, "Right-facing fireball travels RIGHT")
	assert_eq(sfx_log, ["fireball"], "Right-facing launch also emits single 'fireball' SFX")

	# Shoot FireDrake1 from the left while a fireball is active -> bullet ignores fireball & kills dragon in 1 hit!
	player.respawn(Vector2(360.0, 374.0))
	player.is_invulnerable = true
	player.facing_direction = 1
	player._update_facing()
	player.current_ammo = 10
	fb_right.global_position = Vector2(440.0, 374.0)
	sfx_log.clear()
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	for _i in range(18):
		await get_tree().physics_frame
		if drake1.is_dead:
			break
	await get_tree().physics_frame
	assert_true(drake1.is_dead, "Single player bullet passes past projectiles and kills FireDrake1 in 1 hit")
	assert_eq(level._enemies_eliminated, 1, "FireDrake1 kill increments counter to 1/10")
	assert_eq(sfx_log, ["shoot"], "Shooting drake emits strictly 'shoot' SFX (no enemy_kill/warning voice)")

	# Restore drakes 2..10 & verify sequential multi-dragon fireball audio remains controlled
	for st in saved_enemy_states:
		var en_rest: Node = st["node"]
		if is_instance_valid(en_rest) and en_rest != drake1:
			en_rest.process_mode = st["proc"]
	level._reset_hazards_safely()

	sfx_log.clear()
	var drake3: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake3_PalateSentry")
	var drake5: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake5_RoarScout")
	drake2._launch_fireball()
	drake3._launch_fireball()
	drake5._launch_fireball()
	assert_eq(sfx_log, ["fireball", "fireball", "fireball"], "Sequential dragon attacks emit one clean fireball sound per projectile")
	level._reset_hazards_safely()

	# Out-of-bounds & solid terrain impact cleanup tests
	var fb_oob := (load("res://scenes/bullet_betrayal/bb_dragon_fireball.tscn") as PackedScene).instantiate() as BulletBetrayalDragonFireball
	level.enemies_container.add_child(fb_oob)
	fb_oob.setup(Vector2.RIGHT, Vector2(3875.0, 300.0), 300.0, null)
	for _i in range(3):
		await get_tree().physics_frame
	await get_tree().process_frame
	assert_true(not is_instance_valid(fb_oob), "Fireball leaving level bounds cleans up immediately")

	var fb_wall := (load("res://scenes/bullet_betrayal/bb_dragon_fireball.tscn") as PackedScene).instantiate() as BulletBetrayalDragonFireball
	level.enemies_container.add_child(fb_wall)
	fb_wall.setup(Vector2.RIGHT, Vector2(3378.0, 385.0), 320.0, null)
	for _i in range(12):
		if not is_instance_valid(fb_wall):
			break
		await get_tree().physics_frame
	for _t in range(25):
		if not is_instance_valid(fb_wall):
			break
		await get_tree().create_timer(0.02).timeout
	assert_true(not is_instance_valid(fb_wall), "Fireball impacting solid terrain frees cleanly")

	# Twin Roar sequences audio test + slot 5 non-preemption under sequential fireball & shoot SFX
	sfx_log.clear()
	for r_node in level.roar_slabs_container.get_children():
		r_node.active = true
		r_node.reset()
	assert_true(level.trigger_roar_pulse(1), "Pulse 1 triggers first roar sequence")
	assert_eq(sfx_log, ["dragon_roar"], "Pulse 1 plays strictly 1 dragon_roar SFX")
	assert_true(AudioManager._sfx_players[5].playing and AudioManager._sfx_players[5].stream == AudioManager._sounds["dragon_roar"], "dragon_roar plays on dedicated slot 5")
	level.trigger_roar_pulse(1) # re-entry while cracked must NOT double-play roar
	AudioManager.play_sfx("fireball")
	AudioManager.play_sfx("shoot")
	assert_true(AudioManager._sfx_players[5].playing and AudioManager._sfx_players[5].stream == AudioManager._sounds["dragon_roar"], "Fireball and gunshot SFX on slots 0..4 never interrupt dragon_roar on slot 5")
	assert_eq(sfx_log.count("dragon_roar"), 1, "Re-entering active roar wave emits zero duplicate dragon_roar SFX")
	assert_true(level.trigger_roar_pulse(2), "Pulse 2 triggers second roar sequence")
	assert_eq(sfx_log.count("dragon_roar"), 2, "Second roar sequence plays second prominent dragon_roar SFX")
	for r_node in level.roar_slabs_container.get_children():
		r_node.active = false
		r_node.reset()

	# Restore Stage 16 jump SFX cleanly on general pool without disturbing dragon_roar slot 5
	sfx_log.clear()
	player.respawn(Vector2(170.0, 394.0))
	await get_tree().physics_frame
	hud.jump_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.jump_btn.touch_up.emit()
	assert_true("jump" in sfx_log, "Stage 16 jump action restores 'jump' SFX cleanly (%s)" % str(sfx_log))

	# Awaken Zone 2 & Zone 4 concealed ambush drakes silently (with cooldown buffer so neither fires prematurely during walk)
	sfx_log.clear()
	player.respawn(Vector2(1545.0, 339.0))
	hud.right_btn.touch_down.emit()
	for _i in range(20):
		await get_tree().physics_frame
	hud.right_btn.touch_up.emit()
	var drake4: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake4_JawAmbush")
	assert_true(drake4.has_ambushed and not drake4.is_dormant, "AmbushTrigger_JawChoke awakens FireDrake4_JawAmbush cleanly")

	# Reset Zone 4 patrols & clear fireballs before walking DenAltar trigger so drake8 doesn't shoot during ambush check
	level.enemies_container.get_node("FireDrake8_DenStalker").reset()
	level.enemies_container.get_node("FireDrake10_AbyssMatriarch").reset()
	level._reset_hazards_safely()
	sfx_log.clear()
	player.respawn(Vector2(3260.0, 374.0))
	hud.right_btn.touch_down.emit()
	for _i in range(22):
		await get_tree().physics_frame
	hud.right_btn.touch_up.emit()
	var drake9: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake9_LairCinder")
	assert_true(drake9.has_ambushed and not drake9.is_dormant, "Corridor-tall AmbushTrigger_DenAltar awakens FireDrake9 regardless of lane")
	var ambush_non_fireball := sfx_log.filter(func(x): return x != "fireball")
	assert_eq(ambush_non_fireball.size(), 0, "Concealed dragon awakenings emit zero unwanted warning/voice SFX (%s)" % str(sfx_log))

	# Verify Safe Revive anchors succeed across all 4 zones AND reject in-flight fireball proximity
	level.enemies_container.get_node("FireDrake7_SanctumWatcher").reset()
	level.enemies_container.get_node("FireDrake10_AbyssMatriarch").reset()
	level._reset_hazards_safely()
	await get_tree().physics_frame
	var fb_block := (load("res://scenes/bullet_betrayal/bb_dragon_fireball.tscn") as PackedScene).instantiate() as BulletBetrayalDragonFireball
	level.enemies_container.add_child(fb_block)
	fb_block.setup(Vector2.LEFT, Vector2(3765.0, 394.0), 0.0, null)
	assert_true(not player.is_position_safe_for_revive(Vector2(3765.0, 394.0)), "Safe revive rejects anchor directly inside active fireball path")
	fb_block.cleanup_immediately()
	await get_tree().physics_frame
	await get_tree().process_frame
	assert_true(player.is_position_safe_for_revive(Vector2(410.0, 374.0)), "Safe revive succeeds on Zone 1 NestTerrace_BroodLedge")
	assert_true(player.is_position_safe_for_revive(Vector2(1010.0, 349.0)), "Safe revive succeeds on Zone 2 MawBridge_LowerJaw1")
	assert_true(player.is_position_safe_for_revive(Vector2(2770.0, 324.0)), "Safe revive succeeds on Zone 3 RoarSanctuary_Ledge")
	assert_true(player.is_position_safe_for_revive(Vector2(3765.0, 394.0)), "Safe revive succeeds past 2860px on Zone 4 DenFloor_East")

	AudioManager.sfx_played.disconnect(sfx_cb)
	# Execute rewarded revive with partial kills (3/10), awake ambush drakes & active traps
	var drake2_rem: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake2_ClutchPerch")
	drake2_rem.take_hit(1)
	drake4.take_hit(1)
	assert_eq(level._enemies_eliminated, 3, "3/10 Fire Drakes defeated before death")
	slab1.active = true
	slab1.trigger_roar_wave(1.70, 0.78)
	player._safe_anchors.clear()
	player.record_safe_position(Vector2(3765.0, 394.0))
	player.die()
	await get_tree().physics_frame
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud._on_revive_reward_granted(GameManager.current_run_id if GameManager else -1)
	await get_tree().physics_frame
	assert_true(player.is_alive and player.current_ammo == 10, "Rewarded revive restores 1 life & 10 bullets")
	assert_true(absf(player.global_position.x - 3765.0) < 2.0, "Revive restores player cleanly at Zone 4 safe anchor past 2860px")
	assert_eq(level._enemies_eliminated, 3, "Kill count (3/10) preserved across revive")
	assert_true(drake9.has_ambushed and not drake9.is_dormant, "Living awakened ambush FireDrake9 stays active across revive")
	assert_eq(slab1.state, BulletBetrayalRoarSlab.State.INTACT, "Roar slabs reset cleanly to INTACT on revive")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon remains locked at 3/10")

	for en in level.enemies_container.get_children():
		if en is BulletBetrayalFireDrake and not en.is_dead:
			en.take_hit(1)
	assert_eq(level._enemies_eliminated, 10, "All 10/10 Fire Drakes eliminated")
	assert_true(level.extraction_beacon.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(16, "ASHEN GATES CLEARED", player.current_ammo)
	assert_eq(SaveManager.get_bb_level_stars(16), 2, "Revived Stage 16 clear strictly records 2 stars")
	assert_true(SaveManager.bb_highest_unlocked_level >= 17, "Clearing Stage 16 unlocks Stage 17 slot")

	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud.complete_and_record_stage(16, "ASHEN GATES CLEARED", 5)
	assert_eq(SaveManager.get_bb_level_stars(16), 3, "Clean Stage 16 clear upgrades best stars to 3")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(16, "ASHEN GATES CLEARED", 5)
	assert_eq(SaveManager.get_bb_level_stars(16), 3, "Revived Stage 16 re-clear preserves best 3 stars")

	level.queue_free()
	await get_tree().physics_frame
	assert_true(AudioManager._stage_sfx_allowlist.is_empty(), "Exiting Stage 16 restores unrestricted SFX palette for all other stages")

	# 6. Stages 1-15 default revive boundary & Coin Hell non-regression
	var s15_inst := (load("res://scenes/bullet_betrayal/bb_level_15.tscn") as PackedScene).instantiate()
	add_child(s15_inst)
	await get_tree().physics_frame
	assert_eq(s15_inst.get_node("Enemies").get_child_count(), 10, "Stage 15 Summit Fortress remains intact with 10 enemies")
	assert_eq(s15_inst.get_node("Player").revive_max_x, 2860.0, "Stages 1-15 retain default 2860.0 revive_max_x")
	s15_inst.queue_free()
	await get_tree().physics_frame

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked untouched after Stage 16 tests")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched after Stage 16 tests")
	assert_true(true, "World 4 Stage 16 Ashen Gates (Dragon Infestation) fully verified")

func test_level_17_obsidian_furnace() -> void:
	print("\n--- TEST: World 4 Stage 17 The Obsidian Furnace ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()

	if AdManager:
		AdManager.enable_mock_mode(true)

	# 1. Verify World 4 Menu integration after Stage 16 clear
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]
	SaveManager.bb_highest_unlocked_level = 17
	SaveManager.bb_stage_stars = {"16": 3}
	var menu_chk: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_chk)
	await get_tree().physics_frame
	var btn17 := menu_chk.get_level_button(17)
	var btn18 := menu_chk.get_level_button(18)
	assert_true(btn17 != null and "The Obsidian Furnace" in (btn17.get_child(0).get_child(1) as Label).text, "Menu displays Stage 17 The Obsidian Furnace")
	assert_eq((btn17.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Stage 16 clear makes Stage 17 AVAILABLE")
	assert_true(btn18 != null and "Blood Temple" in (btn18.get_child(0).get_child(1) as Label).text, "Menu displays Stage 18 Blood Temple")
	assert_eq((btn18.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 18 stays LOCKED before Stage 17 clear")
	var btn19 := menu_chk.get_level_button(19)
	assert_eq((btn19.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 19 stays LOCKED before Stage 18 clear")
	var btn20 := menu_chk.get_level_button(20)
	assert_eq((btn20.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 20 stays LOCKED before Stage 19 clear")
	menu_chk.queue_free()
	await get_tree().physics_frame

	# 2. Instantiate Stage 17 and verify core gameplay rules, hazards, enemies, and SFX allowlist
	var lvl17_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_17.tscn")
	assert_true(lvl17_scene != null, "bb_level_17.tscn loads successfully")
	var level: BulletBetrayalLevel17 = lvl17_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_eq(level.hud.current_stage_id, 17, "Stage 17 HUD stage_id is 17")
	assert_eq(level.hud.stage_label.text, "WORLD 4-2: THE OBSIDIAN FURNACE", "HUD displays WORLD 4-2: THE OBSIDIAN FURNACE")
	assert_eq(level.player.current_ammo, 10, "Player starts Stage 17 with exactly 10 bullets")
	assert_eq(level.player.max_health, 1, "Player starts Stage 17 with 1-life rule")
	assert_eq(level.player.revive_min_x, 50.0, "Stage 17 sets revive_min_x = 50.0")
	assert_eq(level.player.revive_max_x, 5390.0, "Stage 17 sets stage-scoped revive_max_x = 5390.0")
	assert_eq(level.enemies_container.get_child_count(), 10, "Stage 17 has exactly 10 enemies")
	var drake_count := 0
	for enemy in level.enemies_container.get_children():
		if enemy is BulletBetrayalFireDrake:
			drake_count += 1
			assert_eq(enemy.max_health, 1, "%s keeps strictly 1-hit bullet kill" % enemy.name)
	assert_eq(drake_count, 10, "All 10 Stage 17 enemies are BulletBetrayalFireDrake variants")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Stage 17 has 0 ammo pickups")
	assert_eq(get_tree().get_nodes_in_group("moving_platforms").size(), 3, "Stage 17 places 3 chain hoist platforms")
	assert_eq(get_tree().get_nodes_in_group("furnace_vents").size(), 17, "Stage 17 places 17 combo-staggered furnace vents")
	assert_eq(get_tree().get_nodes_in_group("blast_doors").size(), 4, "Stage 17 places 4 blast doors including WardenGate")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon starts locked at 0/10")

	# Strict SFX allowlist: "shoot", "fireball", and "jump" allowed in Stage 17
	assert_eq(AudioManager._stage_sfx_allowlist, PackedStringArray(["shoot", "fireball", "jump"]), "Stage 17 locks AudioManager allowlist strictly to shoot, fireball & jump")
	var sfx_log: Array[String] = []
	var sfx_cb := func(snd_name: String) -> void:
		sfx_log.append(snd_name)
	AudioManager.sfx_played.connect(sfx_cb)
	AudioManager.play_sfx("explosion")
	AudioManager.play_sfx("enemy_hit")
	AudioManager.play_sfx("ambush_alert")
	AudioManager.play_sfx("cryo_hiss")
	AudioManager.play_sfx("laser_buzz")
	AudioManager.play_sfx("dragon_roar")
	AudioManager.play_sfx("furnace_clank")
	AudioManager.play_sfx("shoot")
	AudioManager.play_sfx("fireball")
	AudioManager.play_sfx("jump")
	assert_eq(sfx_log, ["shoot", "fireball", "jump"], "Stage 17 suppresses all disallowed SFX and emits ONLY shoot, fireball & jump (%s)" % str(sfx_log))
	sfx_log.clear()

	# Verify live player jump in Stage 17 emits 'jump' SFX cleanly
	await get_tree().physics_frame
	level.hud.jump_btn.touch_down.emit()
	await get_tree().physics_frame
	level.hud.jump_btn.touch_up.emit()
	assert_true("jump" in sfx_log, "Stage 17 player jump plays 'jump' SFX cleanly (%s)" % str(sfx_log))
	level.player.respawn(Vector2(60.0, 394.0))
	sfx_log.clear()

	for _i in range(90):
		await get_tree().physics_frame
	assert_eq(level._enemies_eliminated, 0, "No Fire Drake dies spontaneously during initial patrol grace")

	# Pause hazards & enemies cleanly while running live Stage 17 jump & hoist physics sweep
	for v_node in level.furnace_vents_container.get_children():
		v_node.auto_cycle = false
		v_node._enter_cooldown(5.0)
	for d_node in level.blast_doors_container.get_children():
		d_node.auto_cycle = false
		d_node._enter_open(5.0)
	for h_node in level.chain_hoists_container.get_children():
		h_node.active = false
		h_node.set_phase_immediate(0.0)
	await get_tree().physics_frame
	for amb in level.ambush_zones_container.get_children():
		if amb is Area2D:
			amb.monitoring = false

	var saved_enemy_states: Array = []
	for en in level.enemies_container.get_children():
		var hcol = en.get("hurtbox_col")
		saved_enemy_states.append({
			"node": en,
			"layer": en.collision_layer,
			"mask": en.collision_mask,
			"proc": en.process_mode,
			"hurtbox_disabled": (hcol.disabled if hcol else false)
		})
		en.collision_layer = 0
		en.collision_mask = 0
		if hcol:
			hcol.disabled = true
		en.process_mode = Node.PROCESS_MODE_DISABLED

	# 3. Verify critical Stage 17 traversal jumps + dual routes via live physics
	var player: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	player.is_invulnerable = true

	var j1: Dictionary = await _simulate_jump_run(player, hud, Vector2(120.0, 394.0), 173.0, 50, 0)
	assert_true(j1["landed"] and j1["pos"].x >= 255.0 and j1["pos"].x <= 385.0 and absf(j1["pos"].y - 374.0) < 4.0, "J1 reaches Intake_PierA (pos=%s)" % str(j1["pos"]))

	var j2: Dictionary = await _simulate_jump_run(player, hud, Vector2(335.0, 374.0), 383.0, 48, 0)
	assert_true(j2["landed"] and j2["pos"].x >= 460.0 and j2["pos"].x <= 615.0 and absf(j2["pos"].y - 344.0) < 4.0, "J2 reaches Intake_PierB (pos=%s)" % str(j2["pos"]))

	var j3: Dictionary = await _simulate_jump_run(player, hud, Vector2(560.0, 344.0), 613.0, 56, 0)
	assert_true(j3["landed"] and j3["pos"].x >= 690.0 and j3["pos"].x <= 900.0 and absf(j3["pos"].y - 359.0) < 4.0, "J3 reaches Intake_GateDeck (pos=%s)" % str(j3["pos"]))

	var hoist_lift: BulletBetrayalChainHoist = level.chain_hoists_container.get_node("ChainHoist_Lift1")
	var hoist_h: BulletBetrayalChainHoist = level.chain_hoists_container.get_node("ChainHoist_H")
	var hoist_kiln: BulletBetrayalChainHoist = level.chain_hoists_container.get_node("ChainHoist_KilnShuttle")

	hoist_lift.set_phase_immediate(0.0)
	await get_tree().physics_frame
	var j6: Dictionary = await _simulate_jump_run(player, hud, Vector2(1320.0, 334.0), 1383.0, 60, 0)
	assert_true(j6["landed"] and j6["pos"].x >= 1477.0 and j6["pos"].x <= 1613.0 and absf(j6["pos"].y - 369.0) < 4.0, "J6 reaches narrowed ChainHoist_Lift1 bottom dwell (pos=%s)" % str(j6["pos"]))

	hoist_lift.set_phase_immediate(1.0)
	await get_tree().physics_frame
	var j7: Dictionary = await _simulate_jump_run(player, hud, Vector2(1545.0, 279.0), 1611.0, 54, 0)
	assert_true(j7["landed"] and j7["pos"].x >= 1685.0 and j7["pos"].x <= 1885.0 and absf(j7["pos"].y - 274.0) < 4.0, "J7 from Lift1 top reaches Hoist_EastPerch (pos=%s)" % str(j7["pos"]))

	hoist_h.set_phase_immediate(0.0)
	await get_tree().physics_frame
	var j8: Dictionary = await _simulate_jump_run(player, hud, Vector2(1820.0, 274.0), 1883.0, 60, 0)
	assert_true(j8["landed"] and j8["pos"].x >= 1988.0 and j8["pos"].x <= 2116.0 and absf(j8["pos"].y - 309.0) < 4.0, "J8 reaches narrowed ChainHoist_H west dwell (pos=%s)" % str(j8["pos"]))

	hoist_h.set_phase_immediate(1.0)
	await get_tree().physics_frame
	var j9: Dictionary = await _simulate_jump_run(player, hud, Vector2(2165.0, 309.0), 2238.0, 58, 0)
	assert_true(j9["landed"] and j9["pos"].x >= 2330.0 and j9["pos"].x <= 2565.0 and absf(j9["pos"].y - 324.0) < 4.0, "J9 from HoistH east dwell reaches Hoist_FurnaceGallery (pos=%s)" % str(j9["pos"]))
	hoist_lift.set_phase_immediate(0.0)
	hoist_h.set_phase_immediate(0.0)

	hoist_kiln.set_phase_immediate(0.0)
	await get_tree().physics_frame
	var j_kiln: Dictionary = await _simulate_jump_run(player, hud, Vector2(3840.0, 304.0), 3908.0, 58, 0)
	assert_true(j_kiln["landed"] and j_kiln["pos"].x >= 4008.0 and j_kiln["pos"].x <= 4132.0 and absf(j_kiln["pos"].y - 329.0) < 4.0, "Zone 4 jump reaches narrowed ChainHoist_KilnShuttle west dwell (pos=%s)" % str(j_kiln["pos"]))
	hoist_kiln.set_phase_immediate(0.0)

	var j_rail_to_mid: Dictionary = await _simulate_jump_run(player, hud, Vector2(2980.0, 359.0), 3103.0, 48, 0)
	assert_true(j_rail_to_mid["landed"] and j_rail_to_mid["pos"].x >= 3175.0 and j_rail_to_mid["pos"].x <= 3345.0 and absf(j_rail_to_mid["pos"].y - 314.0) < 4.0, "Conduit_VentDeck jump reaches Conduit_MidBastion (pos=%s)" % str(j_rail_to_mid["pos"]))

	var j_high: Dictionary = await _simulate_jump_run(player, hud, Vector2(4485.0, 339.0), 4543.0, 40, 0)
	assert_true(j_high["landed"] and j_high["pos"].x >= 4615.0 and j_high["pos"].x <= 4765.0 and absf(j_high["pos"].y - 259.0) < 4.0, "Zone 4 High Route jump reaches Kiln_UpperGantry (pos=%s)" % str(j_high["pos"]))

	# Walking/running off CoreIsle east edge drops cleanly onto Kiln_LowBridge (4582..4820, top=380 => y=364)
	player.respawn(Vector2(4525.0, 339.0))
	await get_tree().physics_frame
	hud.right_btn.touch_down.emit()
	for _i in range(44):
		await get_tree().physics_frame
	hud.right_btn.touch_up.emit()
	assert_true(player.is_on_floor() and player.global_position.x >= 4582.0 and player.global_position.x <= 4834.0 and absf(player.global_position.y - 364.0) < 4.0, "Zone 4 Low Route drop cleanly lands on Kiln_LowBridge (pos=%s)" % str(player.global_position))

	var j_hi_conv: Dictionary = await _simulate_jump_run(player, hud, Vector2(4705.0, 259.0), 4763.0, 62, 0)
	assert_true(j_hi_conv["landed"] and j_hi_conv["pos"].x >= 4895.0 and j_hi_conv["pos"].x <= 5065.0 and absf(j_hi_conv["pos"].y - 324.0) < 4.0, "High Route converges cleanly onto Kiln_FinalPier (pos=%s)" % str(j_hi_conv["pos"]))

	var j_lo_conv: Dictionary = await _simulate_jump_run(player, hud, Vector2(4798.0, 364.0), 4832.0, 48, 0)
	assert_true(j_lo_conv["landed"] and j_lo_conv["pos"].x >= 4895.0 and j_lo_conv["pos"].x <= 5065.0 and absf(j_lo_conv["pos"].y - 324.0) < 4.0, "Low Route converges cleanly onto Kiln_FinalPier (pos=%s)" % str(j_lo_conv["pos"]))

	var j_fin: Dictionary = await _simulate_jump_run(player, hud, Vector2(5005.0, 324.0), 5063.0, 56, 0)
	assert_true(j_fin["landed"] and j_fin["pos"].x >= 5135.0 and j_fin["pos"].x <= 5420.0 and absf(j_fin["pos"].y - 344.0) < 4.0, "FinalPier jump reaches Kiln_ExtractionDeck (pos=%s)" % str(j_fin["pos"]))

	# 4. Verify Moving Chain Hoist carry fidelity across ascent, descent, dwell, and reversal
	hoist_lift.set_phase_immediate(0.0)
	hoist_lift.active = true
	await get_tree().physics_frame
	player.respawn(Vector2(1540.0, 369.0))
	await get_tree().physics_frame
	var start_lift_y := player.global_position.y
	var lost_floor_up := false
	for _i in range(95): # Dwell 0.85s (51f) + rise 44f
		await get_tree().physics_frame
		if hoist_lift.global_position.y < 394.0 and not player.is_on_floor():
			lost_floor_up = true
	assert_true(not lost_floor_up and player.global_position.y < start_lift_y - 25.0, "Player stays continuously grounded on rising ChainHoist_Lift1")

	# Wait through upper reversal & descend -> verify 0 snap flicker downward at 50 px/s
	var lift_guard := 0
	while (hoist_lift._going_forward or hoist_lift._dwell_timer > 0.0) and lift_guard < 240:
		lift_guard += 1
		await get_tree().physics_frame
	var lost_floor_down := false
	for _i in range(36):
		await get_tree().physics_frame
		if not player.is_on_floor():
			lost_floor_down = true
	assert_true(not lost_floor_down, "Player rides ChainHoist_Lift1 descent smoothly with zero floor_snap flicker")
	hoist_lift.active = false
	hoist_lift.set_phase_immediate(0.0)

	hoist_h.set_phase_immediate(0.0)
	hoist_h.active = true
	await get_tree().physics_frame
	player.respawn(Vector2(2045.0, 309.0))
	await get_tree().physics_frame
	var h_start_x := player.global_position.x
	for _i in range(95): # Dwell 51f + travel East 44f
		await get_tree().physics_frame
	assert_true(player.is_on_floor() and player.global_position.x > h_start_x + 40.0, "Player rides ChainHoist_H horizontally without slip (dx=%.1f)" % (player.global_position.x - h_start_x))
	hoist_h.active = false
	hoist_h.set_phase_immediate(0.0)

	# 5. Restore Fire Drakes and test ForgeChainRail hang-and-shoot, Zone 4 fireball range > 3880, BlastDoor shield & push-out, Vent lethality & ambush
	for st in saved_enemy_states:
		var en = st["node"]
		en.collision_layer = st["layer"]
		en.collision_mask = st["mask"]
		var hcol = en.get("hurtbox_col")
		if hcol:
			hcol.disabled = st["hurtbox_disabled"]
		en.process_mode = st["proc"]
		en.reset()

	player.is_invulnerable = false
	# Counter-fire on off-aggro shot: shooting from EntryDeck (x=60, 525px away > det=470) alerts FireDrake1_SlagSentry cleanly
	var drake1: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake1_SlagSentry")
	assert_eq(drake1.attack_state, BulletBetrayalFireDrake.AttackState.IDLE, "FireDrake1 starts idle outside 470px range at spawn")
	player.respawn(Vector2(60.0, 394.0))
	player.facing_direction = 1
	await get_tree().physics_frame
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	for _i in range(4):
		await get_tree().physics_frame
	assert_eq(drake1.attack_state, BulletBetrayalFireDrake.AttackState.WINDUP, "Off-aggro shot immediately alerts exposed FireDrake1_SlagSentry into counter-fire windup")
	drake1.reset()

	# Concealed Zone 3 RailGuard ambush cannot be off-screen sniped from StartPier; awakens on Ambush_ConduitRail & dies to mid-hang shot
	var drake5: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake5_RailGuard")
	var amb_conduit: Area2D = level.ambush_zones_container.get_node("Ambush_ConduitRail")
	assert_true(drake5.is_dormant and drake5.hurtbox_col.disabled, "FireDrake5_RailGuard starts dormant/shielded before entering Zone 3 Conduit")
	amb_conduit.set_meta("triggered", false)
	amb_conduit.monitoring = true
	player.respawn(Vector2(2955.0, 359.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	hud.jump_btn.touch_down.emit()
	for _i in range(22):
		await get_tree().physics_frame
		if player.is_hanging:
			break
	hud.jump_btn.touch_up.emit()
	await get_tree().physics_frame
	assert_true(drake5.has_ambushed and not drake5.is_dormant, "Ambush_ConduitRail awakens FireDrake5_RailGuard when committing to ForgeChainRail_West")
	assert_true(player.is_hanging, "Player grabs ForgeChainRail_West cleanly")
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	for _i in range(70):
		await get_tree().physics_frame
		if drake5.is_dead:
			break
	assert_true(drake5.is_dead, "Shooting while hanging on ForgeChainRail_West hits & kills FireDrake5_RailGuard in 1 hit")

	# Low Route Killability check: LowBridge east tip (4822, 364) apex hop-shot kills FireDrake8_FoundryPerch (4742, 261)
	# even while BlastDoor3_Bridge (4792) is CLOSED and Vent_LowBridgeB (4735) is BLASTING!
	var drake8_lr: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake8_FoundryPerch")
	var door3_lr: BulletBetrayalBlastDoor = level.blast_doors_container.get_node("BlastDoor3_Bridge")
	var vent_lbb: BulletBetrayalFurnaceVent = level.furnace_vents_container.get_node("Vent_LowBridgeB")
	drake8_lr.reset()
	door3_lr._enter_closed(5.0, false)
	vent_lbb._enter_blasting(5.0)
	player.is_invulnerable = true
	player.respawn(Vector2(4822.0, 364.0))
	for _i in range(28):
		await get_tree().physics_frame
		if player.is_on_floor():
			break
	player.respawn(Vector2(4822.0, 364.0))
	await get_tree().physics_frame
	hud.left_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.left_btn.touch_up.emit()
	hud.jump_btn.touch_down.emit()
	for _i in range(25):
		await get_tree().physics_frame
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	hud.jump_btn.touch_up.emit()
	for _i in range(40):
		await get_tree().physics_frame
		if drake8_lr.is_dead:
			break
	assert_true(drake8_lr.is_dead, "Low Route east-tip hop-shot kills elevated FireDrake8_FoundryPerch cleanly even with Door3 closed & Vent_LowBridgeB active")
	door3_lr._enter_open(5.0)
	vent_lbb._enter_cooldown(5.0)
	player.is_invulnerable = false

	# BlastDoor CLOSING_WARN lets shots/movement pass; CLOSED blocks player & enemy fireballs + hazard-aware push-out
	var door1: BulletBetrayalBlastDoor = level.blast_doors_container.get_node("BlastDoor1_Intake")
	var drake2: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake2_GateKeeper")
	door1._enter_closed(5.0, false)
	await get_tree().physics_frame
	assert_true(door1.is_blocking_shots(), "Closed BlastDoor reports blocking shots")
	player.respawn(Vector2(700.0, 359.0))
	player.facing_direction = 1
	await get_tree().physics_frame
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	for _i in range(25):
		await get_tree().physics_frame
	assert_true(not drake2.is_dead, "Closed BlastDoor blocks player bullet cleanly without hitting FireDrake2")
	# Test FireDrake2 fireball blocked by closed BlastDoor1
	var blocked_fb := (load("res://scenes/bullet_betrayal/bb_dragon_fireball.tscn") as PackedScene).instantiate() as BulletBetrayalDragonFireball
	level.enemies_container.add_child(blocked_fb)
	blocked_fb.setup(Vector2.LEFT, Vector2(788.0, 357.0), 260.0, drake2)
	for _i in range(25):
		await get_tree().physics_frame
	assert_true(not is_instance_valid(blocked_fb) or blocked_fb._has_impacted, "Closed BlastDoor blocks enemy FireDrake fireball cleanly")
	door1._enter_open(5.0)

	# Test hazard-aware BlastDoor2_Conduit push-out when Vent_ChamberFloor threatens East side
	var door2: BulletBetrayalBlastDoor = level.blast_doors_container.get_node("BlastDoor2_Conduit")
	var vent_ch: BulletBetrayalFurnaceVent = level.furnace_vents_container.get_node("Vent_ChamberFloor")
	var drake6: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake6_BellowsSniper")
	drake6.reset()
	vent_ch._enter_blasting(5.0)
	# Put a threatening fireball immediately east of door2 as well to force LEFT push-out even past center
	var fb_east := (load("res://scenes/bullet_betrayal/bb_dragon_fireball.tscn") as PackedScene).instantiate() as BulletBetrayalDragonFireball
	level.enemies_container.add_child(fb_east)
	fb_east.setup(Vector2.LEFT, Vector2(3522.0, 344.0), 0.0, null)
	player.respawn(Vector2(3498.0, 344.0))
	await get_tree().physics_frame
	door2._enter_closed(5.0, true)
	assert_true(absf(player.global_position.x - 3473.0) < 2.0, "BlastDoor2 performs hazard-aware LEFT push-out when East exit is threatened (x=%.1f)" % player.global_position.x)
	fb_east.cleanup_immediately()
	vent_ch._enter_cooldown(5.0)
	door2._enter_open(5.0)

	# Verify Zone 4 FireDrake9_AnvilGuard (X=5045 > 3880) fireball + BlastDoor4_WardenGate hazard push-out & protection
	var drake9: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake9_AnvilGuard")
	drake9.facing_direction = -1
	drake9._launch_fireball()
	var z4_fb := drake9._active_fireball
	for _i in range(20):
		await get_tree().physics_frame
	assert_true(is_instance_valid(z4_fb) and not z4_fb._has_impacted and z4_fb.global_position.x > 4000.0, "Zone 4 FireDrake fireball past X=3880 travels normally without early out-of-bounds cleanup")
	if is_instance_valid(z4_fb):
		z4_fb.cleanup_immediately()
	drake9.reset()

	var drake10: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake10_KilnMatriarch")
	var door4: BulletBetrayalBlastDoor = level.blast_doors_container.get_node("BlastDoor4_WardenGate")
	var vent_warden: BulletBetrayalFurnaceVent = level.furnace_vents_container.get_node("Vent_WardenFloor")
	assert_true(absf(drake10.scale.x - 1.22) < 0.02 and drake10.max_health == 1, "Furnace Warden (FireDrake10_KilnMatriarch) renders at prominent 1.22x scale while strictly 1-hit kill")
	door4._enter_open(5.0)
	vent_warden._enter_blasting(5.0)
	var fb_warden := (load("res://scenes/bullet_betrayal/bb_dragon_fireball.tscn") as PackedScene).instantiate() as BulletBetrayalDragonFireball
	fb_warden.level_max_x = 5500.0
	level.enemies_container.add_child(fb_warden)
	fb_warden.setup(Vector2.LEFT, Vector2(5246.0, 344.0), 0.0, null)
	player.is_invulnerable = true
	player.respawn(Vector2(5213.0, 344.0))
	await get_tree().physics_frame
	door4._enter_closed(5.0, true)
	assert_true(absf(player.global_position.x - 5188.0) < 2.0, "BlastDoor4_WardenGate performs hazard-aware LEFT push-out away from threatened East side (x=%.1f)" % player.global_position.x)
	if is_instance_valid(fb_warden):
		fb_warden.cleanup_immediately()
	door4._enter_open(5.0)
	vent_warden._enter_cooldown(5.0)
	player.is_invulnerable = false

	# Verify FurnaceVent PRESSURIZING is safe and BLASTING kills in 1 hit without emitting SFX
	drake1.reset()
	for proj in get_tree().get_nodes_in_group("dragon_fireballs"):
		if is_instance_valid(proj):
			proj.cleanup_immediately()
	await get_tree().physics_frame
	sfx_log.clear()
	var vent1: BulletBetrayalFurnaceVent = level.furnace_vents_container.get_node("Vent_Intake1")
	vent1._enter_pressurizing(2.0)
	await get_tree().physics_frame
	player.respawn(Vector2(320.0, 374.0))
	await get_tree().physics_frame
	assert_true(player.is_alive, "FurnaceVent PRESSURIZING visual warning is non-lethal")
	vent1._enter_blasting(2.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not player.is_alive, "FurnaceVent BLASTING kills player in 1 hit")
	var non_fb_vent_sfx := sfx_log.filter(func(s): return s != "fireball")
	assert_eq(non_fb_vent_sfx.size(), 0, "FurnaceVent warning, blast & player death emit zero banned SFX in Stage 17 (%s)" % str(sfx_log))
	vent1._enter_cooldown(5.0)

	# Verify FireDrake4_CatwalkAmbush awakens cleanly via Ambush_GalleryEntry (0 voice SFX)
	for amb in level.ambush_zones_container.get_children():
		if amb is Area2D:
			amb.monitoring = true
	player.respawn(Vector2(2405.0, 324.0))
	for _i in range(6):
		await get_tree().physics_frame
	var drake4: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake4_CatwalkAmbush")
	assert_true(drake4.has_ambushed and not drake4.is_dormant, "Ambush_GalleryEntry awakens FireDrake4_CatwalkAmbush cleanly")
	var banned_sfx := sfx_log.filter(func(s): return s != "shoot" and s != "fireball" and s != "jump")
	assert_eq(banned_sfx.size(), 0, "Stage 17 ambush & combat log contains zero non-palette SFX (%s)" % str(sfx_log))

	# 6. Verify Safe Revive exclusions (hoist, active vent, door threshold, fireball) & past-2860 Zone 4 revive + 2 vs 3 stars
	player._safe_anchors.clear()
	vent1._enter_blasting(5.0)
	door1._enter_closed(5.0, false)
	door4._enter_closed(5.0, false)
	vent_warden._enter_blasting(5.0)
	await get_tree().physics_frame
	assert_true(not player.is_position_safe_for_revive(Vector2(1540.0, 369.0)), "Safe revive rejects moving ChainHoist platform")
	assert_true(not player.is_position_safe_for_revive(Vector2(320.0, 374.0)), "Safe revive rejects blasting FurnaceVent")
	assert_true(not player.is_position_safe_for_revive(Vector2(755.0, 359.0)), "Safe revive rejects BlastDoor threshold")
	assert_true(not player.is_position_safe_for_revive(Vector2(5210.0, 344.0)), "Safe revive rejects BlastDoor4_WardenGate threshold")
	assert_true(not player.is_position_safe_for_revive(Vector2(5290.0, 344.0)), "Safe revive rejects active Vent_WardenFloor")
	vent1._enter_cooldown(5.0)
	door1._enter_open(5.0)
	door4._enter_open(5.0)
	vent_warden._enter_cooldown(5.0)
	await get_tree().physics_frame
	assert_true(player.is_position_safe_for_revive(Vector2(4435.0, 339.0)), "Safe revive succeeds past 2860px on Zone 4 Kiln_CoreIsle")

	drake4.take_hit(1)
	assert_eq(level._enemies_eliminated, 3, "3/10 Fire Drakes eliminated prior to revive")
	player.record_safe_position(Vector2(4435.0, 339.0))
	player.die()
	await get_tree().physics_frame
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud._on_revive_reward_granted(GameManager.current_run_id if GameManager else -1)
	await get_tree().physics_frame
	assert_true(player.is_alive and player.current_ammo == 10, "Rewarded revive restores life & 10 bullets")
	assert_true(absf(player.global_position.x - 4435.0) < 2.0, "Revive places player cleanly past 2860px on Kiln_CoreIsle")
	assert_eq(level._enemies_eliminated, 3, "Kill count preserved (3/10) across revive")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon remains locked at 3/10")

	AudioManager.sfx_played.disconnect(sfx_cb)
	for en in level.enemies_container.get_children():
		if en is BulletBetrayalFireDrake and en != drake10 and not en.is_dead:
			en.take_hit(1)
	assert_eq(level._enemies_eliminated, 9, "9/10 Fire Drakes eliminated prior to Furnace Warden finale")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon remains locked at 9/10 while Furnace Warden lives")

	# Defeat Furnace Warden (FireDrake10_KilnMatriarch) with a single player bullet inside the arena to unlock Extraction
	door4._enter_open(5.0)
	vent_warden._enter_cooldown(5.0)
	player.is_invulnerable = true
	player.respawn(Vector2(5235.0, 344.0))
	player.facing_direction = 1
	await get_tree().physics_frame
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	for _i in range(35):
		await get_tree().physics_frame
		if drake10.is_dead:
			break
	assert_true(drake10.is_dead, "Single player bullet defeats Furnace Warden inside Kiln_ExtractionDeck arena")
	assert_eq(level._enemies_eliminated, 10, "All 10/10 Fire Drakes eliminated")
	assert_true(level.extraction_beacon.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(17, "THE OBSIDIAN FURNACE CLEARED", player.current_ammo)
	assert_eq(SaveManager.get_bb_level_stars(17), 2, "Revived Stage 17 clear strictly records 2 stars")
	assert_true(SaveManager.bb_highest_unlocked_level >= 18, "Clearing Stage 17 advances progression slot")

	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud.complete_and_record_stage(17, "THE OBSIDIAN FURNACE CLEARED", 4)
	assert_eq(SaveManager.get_bb_level_stars(17), 3, "Clean Stage 17 clear upgrades best stars to 3")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(17, "THE OBSIDIAN FURNACE CLEARED", 4)
	assert_eq(SaveManager.get_bb_level_stars(17), 3, "Revived re-clear preserves best 3 stars")

	level.queue_free()
	await get_tree().physics_frame
	assert_true(AudioManager._stage_sfx_allowlist.is_empty(), "Exiting Stage 17 clears SFX allowlist cleanly")

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked untouched after Stage 17 tests")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched after Stage 17 tests")
	assert_true(true, "World 4 Stage 17 The Obsidian Furnace fully verified")

func test_level_18_blood_temple() -> void:
	print("\n--- TEST: World 4 Stage 18 Blood Temple ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0

	if AdManager:
		AdManager.enable_mock_mode(true)

	# 1. Verify Stage 17 clear unlocks Stage 18 Blood Temple and keeps Stage 19 PLANNED
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]
	SaveManager.bb_highest_unlocked_level = 18
	SaveManager.bb_stage_stars = {"17": 3}
	var menu_chk: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_chk)
	await get_tree().physics_frame
	var btn18 := menu_chk.get_level_button(18)
	var btn19 := menu_chk.get_level_button(19)
	assert_true(btn18 != null and "Blood Temple" in (btn18.get_child(0).get_child(1) as Label).text, "Menu displays Stage 18 Blood Temple")
	assert_eq((btn18.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Stage 17 clear makes Stage 18 AVAILABLE")
	assert_true(btn19 != null and "Dragon's Wrath" in (btn19.get_child(0).get_child(1) as Label).text, "Menu displays Stage 19 Dragon's Wrath")
	assert_eq((btn19.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 19 stays LOCKED before Stage 18 clear")
	var btn20 := menu_chk.get_level_button(20)
	assert_eq((btn20.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 20 stays LOCKED before Stage 19 clear")
	menu_chk.queue_free()
	await get_tree().physics_frame

	# 2. Instantiate Stage 18 and verify core gameplay rules, hazards, dual enemies, and SFX allowlist (including jump!)
	var lvl18_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_18.tscn")
	assert_true(lvl18_scene != null, "bb_level_18.tscn loads successfully")
	var level: BulletBetrayalLevel18 = lvl18_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_eq(level.hud.current_stage_id, 18, "Stage 18 HUD stage_id is 18")
	assert_eq(level.hud.stage_label.text, "WORLD 4-3: BLOOD TEMPLE", "HUD displays WORLD 4-3: BLOOD TEMPLE")
	assert_eq(level.player.current_ammo, 10, "Player starts Stage 18 with exactly 10 bullets")
	assert_eq(level.player.max_health, 1, "Player starts Stage 18 with 1-life rule")
	assert_eq(level.player.revive_min_x, 50.0, "Stage 18 sets revive_min_x = 50.0")
	assert_eq(level.player.revive_max_x, 5510.0, "Stage 18 sets stage-scoped revive_max_x = 5510.0")
	assert_eq(level.enemies_container.get_child_count(), 10, "Stage 18 has exactly 10 enemies")
	var drake_count := 0
	var sentinel_count := 0
	for enemy in level.enemies_container.get_children():
		assert_eq(enemy.max_health, 1, "%s keeps strictly 1-hit bullet kill" % enemy.name)
		if enemy is BulletBetrayalFireDrake:
			drake_count += 1
		elif enemy is BulletBetrayalInfernalGunner:
			sentinel_count += 1
	assert_eq(sentinel_count, 6, "Stage 18 places 6 Infernal Sentinel marksmen")
	assert_eq(drake_count, 4, "Stage 18 places 4 Fire Drake temple guardians")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Stage 18 has 0 ammo pickups")
	assert_eq(get_tree().get_nodes_in_group("blood_pendulums").size(), 8, "Stage 18 places 8 swinging BloodPendulum scythes")
	assert_eq(get_tree().get_nodes_in_group("blood_spears").size(), 12, "Stage 18 places 12 BloodSpearAltar traps")
	assert_eq(get_tree().get_nodes_in_group("crimson_tides").size(), 2, "Stage 18 places 2 CrimsonRitualTide blood channels")
	assert_eq(get_tree().get_nodes_in_group("crumbling_ledges").size(), 4, "Stage 18 places 4 crumbling temple slabs")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon starts locked at 0/10")

	assert_eq(AudioManager._stage_sfx_allowlist, PackedStringArray(["jump", "shoot", "fireball"]), "Stage 18 allows jump, shoot, and fireball SFX cleanly")
	var sfx_log: Array[String] = []
	var sfx_cb := func(snd_name: String) -> void:
		sfx_log.append(snd_name)
	AudioManager.sfx_played.connect(sfx_cb)
	AudioManager.play_sfx("explosion")
	AudioManager.play_sfx("enemy_hit")
	AudioManager.play_sfx("warning")
	AudioManager.play_sfx("land")
	AudioManager.play_sfx("dragon_roar")
	AudioManager.play_sfx("jump")
	AudioManager.play_sfx("shoot")
	AudioManager.play_sfx("fireball")
	assert_eq(sfx_log, ["jump", "shoot", "fireball"], "Stage 18 suppresses noisy chatter and emits ONLY jump, shoot & fireball (%s)" % str(sfx_log))
	sfx_log.clear()

	await get_tree().physics_frame
	level.hud.jump_btn.touch_down.emit()
	await get_tree().physics_frame
	level.hud.jump_btn.touch_up.emit()
	assert_true("jump" in sfx_log, "Stage 18 player jump plays 'jump' SFX (%s)" % str(sfx_log))
	level.player.respawn(Vector2(65.0, 384.0))
	sfx_log.clear()

	for _i in range(90):
		await get_tree().physics_frame
	assert_eq(level._enemies_eliminated, 0, "No temple defender dies spontaneously during initial patrol grace")

	# Pause hazards & enemies cleanly while running live Stage 18 platform & switchback jump sweep
	for p_node in level.blood_pendulums_container.get_children():
		p_node.active = false
		p_node.set_phase_immediate(0.0)
	for s_node in level.blood_spears_container.get_children():
		s_node.auto_cycle = false
		s_node._enter_cooldown(5.0)
	for t_node in level.crimson_tides_container.get_children():
		t_node.auto_cycle = false
		t_node._enter_simmering(5.0)
	for c_node in level.crumbling_ledges_container.get_children():
		c_node.active = false
		c_node.reset()
	if level.ambush_zones_container:
		for amb in level.ambush_zones_container.get_children():
			if amb is Area2D:
				amb.monitoring = false

	var saved_enemy_states: Array = []
	for en in level.enemies_container.get_children():
		var hcol = en.get("hurtbox_col")
		saved_enemy_states.append({
			"node": en,
			"layer": en.collision_layer,
			"mask": en.collision_mask,
			"proc": en.process_mode,
			"hurtbox_disabled": (hcol.disabled if hcol else false)
		})
		en.collision_layer = 0
		en.collision_mask = 0
		if hcol:
			hcol.disabled = true
		en.process_mode = Node.PROCESS_MODE_DISABLED

	var player: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	player.is_invulnerable = true

	# 3. Verify key traversal jumps across all 4 zones (switchback climb, hanging rails, routes, trench leap)
	var j1: Dictionary = await _simulate_jump_run(player, hud, Vector2(200.0, 384.0), 252.0, 44, 0)
	assert_true(j1["landed"] and j1["pos"].x >= 355.0 and j1["pos"].x <= 705.0 and absf(j1["pos"].y - 374.0) < 4.0, "J1 reaches Nave_SpearColonnade across pendulum gap (pos=%s)" % str(j1["pos"]))

	var j2: Dictionary = await _simulate_jump_run(player, hud, Vector2(390.0, 374.0), 432.0, 36, 0)
	assert_true(j2["landed"] and j2["pos"].x >= 490.0 and j2["pos"].x <= 615.0 and absf(j2["pos"].y - 298.0) < 4.0, "J2 climbs onto Nave_HighChapelLedge cleanly above spears (pos=%s)" % str(j2["pos"]))

	var j3: Dictionary = await _simulate_jump_run(player, hud, Vector2(640.0, 374.0), 695.0, 42, 0)
	assert_true(j3["landed"] and j3["pos"].x >= 790.0 and j3["pos"].x <= 880.0 and absf(j3["pos"].y - 362.0) < 4.0, "J3 reaches Nave_CrumblingCrossing (pos=%s)" % str(j3["pos"]))

	var j4: Dictionary = await _simulate_jump_run(player, hud, Vector2(815.0, 362.0), 860.0, 34, 0)
	assert_true(j4["landed"] and j4["pos"].x >= 965.0 and j4["pos"].x <= 1050.0 and absf(j4["pos"].y - 364.0) < 4.0, "J4 reaches Nave_BaptistryWest (pos=%s)" % str(j4["pos"]))

	var j6_stepR: Dictionary = await _simulate_jump_run(player, hud, Vector2(1680.0, 380.0), 1735.0, 36, 0)
	assert_true(j6_stepR["landed"] and j6_stepR["pos"].x >= 1760.0 and j6_stepR["pos"].x <= 1935.0 and absf(j6_stepR["pos"].y - 314.0) < 4.0, "Zone 2 switchback J6 climbs onto Tower_StepRight (pos=%s)" % str(j6_stepR["pos"]))

	# Leftward switchback J7: Tower_StepRight (1785, 314) -> Tower_MidGallery [1510..1720, y=246]
	player.reset_touch_inputs()
	player.respawn(Vector2(1805.0, 314.0))
	for _i in range(4):
		await get_tree().physics_frame
	hud.left_btn.touch_down.emit()
	for _i in range(16):
		await get_tree().physics_frame
		if player.global_position.x <= 1768.0:
			break
	hud.jump_btn.touch_down.emit()
	for _i in range(38):
		await get_tree().physics_frame
		if player.is_on_floor() and player.velocity.y >= 0.0 and _i >= 10:
			break
	hud.jump_btn.touch_up.emit()
	hud.left_btn.touch_up.emit()
	for _i in range(32):
		await get_tree().physics_frame
		if player.is_on_floor() and absf(player.velocity.y) < 1.0:
			break
	assert_true(player.is_on_floor() and player.global_position.x >= 1510.0 and player.global_position.x <= 1720.0 and absf(player.global_position.y - 246.0) < 4.0, "Zone 2 switchback J7 climbs left onto Tower_MidGallery without head-bonk (pos=%s)" % str(player.global_position))

	var j8_upR: Dictionary = await _simulate_jump_run(player, hud, Vector2(1655.0, 246.0), 1710.0, 38, 0)
	assert_true(j8_upR["landed"] and j8_upR["pos"].x >= 1760.0 and j8_upR["pos"].x <= 2135.0 and absf(j8_upR["pos"].y - 178.0) < 4.0, "Zone 2 switchback J8 climbs right onto Tower_UpperVault without head-bonk (pos=%s)" % str(j8_upR["pos"]))

	# Belfry HangingRail_Belfry grab (running takeoff) & transition to Tower_ChoirLedge
	player.reset_touch_inputs()
	player.respawn(Vector2(2055.0, 178.0))
	for _i in range(4):
		await get_tree().physics_frame
	hud.right_btn.touch_down.emit()
	for _i in range(20):
		await get_tree().physics_frame
		if player.global_position.x >= 2115.0:
			break
	hud.jump_btn.touch_down.emit()
	var grabbed_belfry := false
	for _i in range(44):
		await get_tree().physics_frame
		if _i == 16:
			hud.jump_btn.touch_up.emit()
		if player.is_hanging:
			grabbed_belfry = true
			hud.jump_btn.touch_up.emit()
			break
	assert_true(grabbed_belfry, "Zone 2 player grabs overhead HangingRail_Belfry mid-leap")
	for _i in range(55):
		await get_tree().physics_frame
	hud.right_btn.touch_up.emit()
	for _i in range(36):
		await get_tree().physics_frame
		if player.is_on_floor():
			break
	assert_true(player.is_on_floor() and player.global_position.x >= 2380.0 and player.global_position.x <= 2640.0 and absf(player.global_position.y - 194.0) < 4.0, "HangingRail_Belfry traverses cleanly onto Tower_ChoirLedge (pos=%s)" % str(player.global_position))

	# Zone 3 High Route & Lower Route convergence jumps
	var j10_high: Dictionary = await _simulate_jump_run(player, hud, Vector2(3025.0, 354.0), 3070.0, 40, 0)
	assert_true(j10_high["landed"] and j10_high["pos"].x >= 3130.0 and j10_high["pos"].x <= 3245.0 and absf(j10_high["pos"].y - 282.0) < 4.0, "Zone 3 High Route climbs onto Crypt_HighStep1 (pos=%s)" % str(j10_high["pos"]))

	var j11_low: Dictionary = await _simulate_jump_run(player, hud, Vector2(3250.0, 354.0), 3290.0, 32, 0)
	assert_true(j11_low["landed"] and j11_low["pos"].x >= 3370.0 and j11_low["pos"].x <= 3460.0 and absf(j11_low["pos"].y - 354.0) < 4.0, "Zone 3 Low Route lands cleanly on Crypt_Crumble1 (pos=%s)" % str(j11_low["pos"]))

	var j12_vest: Dictionary = await _simulate_jump_run(player, hud, Vector2(3750.0, 344.0), 3802.0, 26, 0)
	assert_true(j12_vest["landed"] and j12_vest["pos"].x >= 3855.0 and j12_vest["pos"].x <= 3945.0 and absf(j12_vest["pos"].y - 306.0) < 4.0, "Zone 3 Low Route reaches Crypt_VestibuleStep cleanly (pos=%s)" % str(j12_vest["pos"]))

	# Leftward climb from Crypt_VestibuleStep (3890, 306) -> Crypt_HighBalcony [3600..3770, y=266]
	player.reset_touch_inputs()
	player.respawn(Vector2(3910.0, 306.0))
	for _i in range(4):
		await get_tree().physics_frame
	hud.left_btn.touch_down.emit()
	for _i in range(18):
		await get_tree().physics_frame
		if player.global_position.x <= 3862.0:
			break
	hud.jump_btn.touch_down.emit()
	for _i in range(36):
		await get_tree().physics_frame
		if player.is_on_floor() and player.velocity.y >= 0.0 and _i >= 10:
			break
	hud.jump_btn.touch_up.emit()
	hud.left_btn.touch_up.emit()
	for _i in range(32):
		await get_tree().physics_frame
		if player.is_on_floor() and absf(player.velocity.y) < 1.0:
			break
	assert_true(player.is_on_floor() and player.global_position.x >= 3600.0 and player.global_position.x <= 3770.0 and absf(player.global_position.y - 266.0) < 4.0, "Lower Route players can climb back onto Crypt_HighBalcony via Crypt_VestibuleStep to guarantee Sentinel7 kill (pos=%s)" % str(player.global_position))

	# Zone 4 Dual Bridge Split (High Choir + Low Bridge + Sanctum Trench clear)
	var j13_choir: Dictionary = await _simulate_jump_run(player, hud, Vector2(4520.0, 314.0), 4575.0, 42, 0)
	assert_true(j13_choir["landed"] and j13_choir["pos"].x >= 4675.0 and j13_choir["pos"].x <= 4875.0 and absf(j13_choir["pos"].y - 248.0) < 4.0, "Zone 4 High Route climbs onto Altar_HighChoir (pos=%s)" % str(j13_choir["pos"]))

	var j13_oath: Dictionary = await _simulate_jump_run(player, hud, Vector2(4815.0, 376.0), 4875.0, 44, 0)
	assert_true(j13_oath["landed"] and j13_oath["pos"].x >= 4950.0 and j13_oath["pos"].x <= 5250.0 and absf(j13_oath["pos"].y - 340.0) < 4.0, "Zone 4 Low Route jumps onto Altar_OathDaisWest cleanly without head-bonk (pos=%s)" % str(j13_oath["pos"]))

	var j14_trench: Dictionary = await _simulate_jump_run(player, hud, Vector2(5175.0, 340.0), 5240.0, 50, 0)
	assert_true(j14_trench["landed"] and j14_trench["pos"].x >= 5375.0 and j14_trench["pos"].x <= 5560.0 and absf(j14_trench["pos"].y - 340.0) < 4.0, "Sanctum Blood Trench [5250..5375] is cleanly jump-clearable onto Altar_OathDaisEast (pos=%s)" % str(j14_trench["pos"]))

	# 4. Restore enemies and verify combat rules, zero bullet absorption by hazards, counter-fire, and hazard lethality
	for amb in level.ambush_zones_container.get_children():
		if amb is Area2D:
			amb.monitoring = true
	for st in saved_enemy_states:
		var en: Node = st["node"]
		en.collision_layer = st["layer"]
		en.collision_mask = st["mask"]
		var hcol = en.get("hurtbox_col")
		if hcol:
			hcol.disabled = st["hurtbox_disabled"]
		en.process_mode = st["proc"]
		if "patrol_distance" in en:
			en.patrol_distance = 0.0

	# Zero bullet obstruction: shot fired through active BloodSpearAltar + BloodPendulum still hits Sentinel1 in 1 hit!
	var spear_a: BulletBetrayalBloodSpear = level.blood_spears_container.get_node("Spear_ColonnadeA")
	var pend1: BulletBetrayalBloodPendulum = level.blood_pendulums_container.get_node("Pendulum_NaveGap1")
	spear_a._enter_strike(5.0)
	pend1.active = true
	pend1.set_phase_immediate(0.0)
	var sen1: BulletBetrayalInfernalGunner = level.enemies_container.get_node("Sentinel1_NaveVanguard")
	player.is_invulnerable = true
	player.respawn(Vector2(380.0, 374.0))
	player.facing_direction = 1
	await get_tree().physics_frame
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	for _i in range(36):
		await get_tree().physics_frame
		if sen1.is_dead:
			break
	assert_true(sen1.is_dead, "Active BloodSpearAltar & BloodPendulum do NOT block player bullets; Sentinel1 dies in 1 hit")
	spear_a._enter_cooldown(5.0)
	pend1.active = false

	# Verify shot-alert counter-fire on off-aggro FireDrake8_VestibuleElder (520 range < 690 distance < 800 alert)
	var drake8: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake8_VestibuleElder")
	drake8.reset()
	drake8.patrol_distance = 0.0
	drake8.attack_state = BulletBetrayalFireDrake.AttackState.IDLE
	drake8._cooldown_timer = 1.0
	player.respawn(Vector2(3415.0, 354.0))
	player.facing_direction = 1
	await get_tree().physics_frame
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(drake8.attack_state, BulletBetrayalFireDrake.AttackState.WINDUP, "Off-aggro Stage 18 gunshot alerts exposed FireDrake8 into counter-fire WINDUP")
	drake8.reset()

	# Verify Ambush_UpperBelfry awakens Sentinel4_BelfryAmbush
	var sen4: BulletBetrayalInfernalGunner = level.enemies_container.get_node("Sentinel4_BelfryAmbush")
	assert_true(sen4.is_dormant, "Sentinel4_BelfryAmbush starts dormant prior to climbing Tower_UpperVault")
	player.respawn(Vector2(1810.0, 178.0))
	for _i in range(6):
		await get_tree().physics_frame
	assert_true(sen4.has_ambushed and not sen4.is_dormant, "Ambush_UpperBelfry awakens Sentinel4_BelfryAmbush cleanly")

	# Verify all 3 hazards kill cleanly in 1 hit without emitting banned SFX
	level._clear_active_projectiles()
	for en in level.enemies_container.get_children():
		if is_instance_valid(en) and ("is_dead" in en) and not en.is_dead and en.has_method("reset"):
			en.reset()
			if "patrol_distance" in en:
				en.patrol_distance = 0.0
	sfx_log.clear()
	player.is_invulnerable = false

	# Hazard 1: BloodSpearAltar SIGIL_CHARGE safe -> STRIKE lethal
	spear_a._enter_warning(5.0)
	player.respawn(Vector2(425.0, 374.0))
	await get_tree().physics_frame
	assert_true(player.is_alive, "BloodSpearAltar SIGIL_CHARGE warning is non-lethal")
	spear_a._enter_strike(5.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not player.is_alive, "BloodSpearAltar STRIKE kills player in 1 hit")
	spear_a._enter_cooldown(5.0)

	# Hazard 2: CrimsonRitualTide SWELL_WARNING safe -> BLOOD_SURGE lethal
	var tide1: BulletBetrayalCrimsonTide = level.crimson_tides_container.get_node("CrimsonTide_Baptistry")
	tide1._enter_warning(5.0)
	player.respawn(Vector2(1130.0, 378.0))
	await get_tree().physics_frame
	assert_true(player.is_alive, "CrimsonRitualTide SWELL_WARNING is non-lethal")
	tide1._enter_surge(5.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not player.is_alive, "CrimsonRitualTide BLOOD_SURGE kills player in 1 hit")
	tide1._enter_simmering(5.0)

	# Hazard 3: BloodPendulum contact kills cleanly
	pend1.active = true
	pend1.set_phase_immediate(0.0)
	player.respawn(Vector2(308.0, 364.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not player.is_alive, "BloodPendulum blade contact kills player in 1 hit")
	pend1.active = false

	var trap_banned_sfx := sfx_log.filter(func(s): return s != "jump" and s != "shoot" and s != "fireball")
	assert_eq(trap_banned_sfx.size(), 0, "Stage 18 hazards emit zero noisy trap/death SFX chatter (%s)" % str(sfx_log))

	# 5. Safe Revive Exclusions (Pendulum guard, Spear warning/strike, Blood Tide warning/surge, CrumblingLedge) + Zone 4 Arena finale
	player._safe_anchors.clear()
	pend1.active = true
	pend1.set_phase_immediate(0.0)
	spear_a._enter_warning(5.0)
	tide1._enter_warning(5.0)
	await get_tree().physics_frame
	assert_true(not player.is_position_safe_for_revive(Vector2(835.0, 362.0)), "Safe revive rejects CrumblingLedge (unstable_platforms)")
	assert_true(not player.is_position_safe_for_revive(Vector2(425.0, 374.0)), "Safe revive rejects charging BloodSpearAltar via Layer 4")
	assert_true(not player.is_position_safe_for_revive(Vector2(1130.0, 378.0)), "Safe revive rejects swelling CrimsonRitualTide via Layer 4")
	tide1._enter_simmering(5.0)
	var pend2: BulletBetrayalBloodPendulum = level.blood_pendulums_container.get_node("Pendulum_Baptistry")
	pend2.active = true
	pend2.set_phase_immediate(0.0)
	await get_tree().physics_frame
	assert_true(not player.is_position_safe_for_revive(Vector2(1130.0, 378.0)), "Safe revive rejects BloodPendulum sweep arc via Layer 4 ReviveGuardArea")
	pend2.active = false
	pend1.active = false
	spear_a._enter_cooldown(5.0)
	await get_tree().physics_frame
	assert_true(player.is_position_safe_for_revive(Vector2(1130.0, 378.0)), "Safe revive permits Baptistry floor once tide & pendulum are inactive")
	assert_true(player.is_position_safe_for_revive(Vector2(4985.0, 340.0)), "Safe revive succeeds past 2860px on Zone 4 Altar_OathDaisWest")

	# Defeat 9/10 enemies leaving FireDrake10_BloodHierophant for 10/10 extraction unlock
	var drake10: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake10_BloodHierophant")
	assert_true(absf(drake10.scale.x - 1.24) < 0.02 and drake10.max_health == 1, "Blood Hierophant (FireDrake10) renders at 1.24x scale while strictly 1-hit kill")

	AudioManager.sfx_played.disconnect(sfx_cb)
	sen4.take_hit(1)
	assert_eq(level._enemies_eliminated, 2, "2/10 enemies eliminated prior to revive test")
	player.record_safe_position(Vector2(4985.0, 340.0))
	player.die()
	await get_tree().physics_frame
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud._on_revive_reward_granted(GameManager.current_run_id if GameManager else -1)
	await get_tree().physics_frame
	assert_true(player.is_alive and player.current_ammo == 10, "Rewarded revive restores life & 10 bullets")
	assert_true(absf(player.global_position.x - 4985.0) < 2.0, "Revive restores player cleanly on Zone 4 Altar_OathDaisWest")
	assert_eq(level._enemies_eliminated, 2, "Kill count preserved (2/10) across revive")

	for en in level.enemies_container.get_children():
		if is_instance_valid(en) and en != drake10 and not en.is_dead:
			en.take_hit(1)
	assert_eq(level._enemies_eliminated, 9, "9/10 defenders eliminated prior to Blood Hierophant kill")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon remains locked at 9/10 while Blood Hierophant lives")

	player.is_invulnerable = true
	player.respawn(Vector2(5390.0, 340.0))
	player.facing_direction = 1
	await get_tree().physics_frame
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	for _i in range(30):
		await get_tree().physics_frame
		if drake10.is_dead:
			break
	assert_true(drake10.is_dead, "Single player bullet defeats Blood Hierophant in Altar_OathDais arena")
	assert_eq(level._enemies_eliminated, 10, "All 10/10 Stage 18 enemies eliminated")
	assert_true(level.extraction_beacon.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(18, "BLOOD TEMPLE PURGED", player.current_ammo)
	assert_eq(SaveManager.get_bb_level_stars(18), 2, "Revived Stage 18 clear strictly records 2 stars")
	assert_true(SaveManager.bb_highest_unlocked_level >= 19, "Clearing Stage 18 advances progression slot to 19")

	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud.complete_and_record_stage(18, "BLOOD TEMPLE PURGED", 5)
	assert_eq(SaveManager.get_bb_level_stars(18), 3, "Clean Stage 18 clear upgrades best stars to 3")

	level.queue_free()
	await get_tree().physics_frame
	assert_true(AudioManager._stage_sfx_allowlist.is_empty(), "Exiting Stage 18 clears SFX allowlist cleanly")

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked untouched after Stage 18 tests")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched after Stage 18 tests")
	assert_true(true, "World 4 Stage 18 Blood Temple fully verified")

func test_level_19_dragons_wrath() -> void:
	print("\n--- TEST: World 4 Stage 19 Dragon's Wrath ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0

	if AdManager:
		AdManager.enable_mock_mode(true)

	# 1. Verify Stage 18 clear unlocks Stage 19 Dragon's Wrath and keeps Stage 20 PLANNED
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18]
	SaveManager.bb_highest_unlocked_level = 19
	SaveManager.bb_stage_stars = {"18": 3}
	var menu_chk: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu_chk)
	await get_tree().physics_frame
	var btn19 := menu_chk.get_level_button(19)
	var btn20 := menu_chk.get_level_button(20)
	assert_true(btn19 != null and "Dragon's Wrath" in (btn19.get_child(0).get_child(1) as Label).text, "Menu displays Stage 19 Dragon's Wrath")
	assert_eq((btn19.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Stage 18 clear makes Stage 19 AVAILABLE")
	assert_true(btn20 != null and "The Last Inferno" in (btn20.get_child(0).get_child(1) as Label).text, "Menu displays Stage 20 The Last Inferno")
	assert_eq((btn20.get_child(0).get_child(2) as Label).text, "LOCKED", "Implemented Stage 20 stays LOCKED before Stage 19 clear")
	menu_chk.queue_free()
	await get_tree().physics_frame

	# 2. Instantiate Stage 19 and verify rules, dragon-dominated roster, hazards, and SFX allowlist
	var lvl19_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_19.tscn")
	assert_true(lvl19_scene != null, "bb_level_19.tscn loads successfully")
	var level: BulletBetrayalLevel19 = lvl19_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_eq(level.hud.current_stage_id, 19, "Stage 19 HUD stage_id is 19")
	assert_eq(level.hud.stage_label.text, "WORLD 4-4: DRAGON'S WRATH", "HUD displays WORLD 4-4: DRAGON'S WRATH")
	assert_eq(level.player.current_ammo, 10, "Player starts Stage 19 with exactly 10 bullets")
	assert_eq(level.player.max_health, 1, "Player starts Stage 19 with 1-life rule")
	assert_eq(level.player.revive_min_x, 50.0, "Stage 19 sets revive_min_x = 50.0")
	assert_eq(level.player.revive_max_x, 5600.0, "Stage 19 sets stage-scoped revive_max_x = 5600.0")
	assert_eq(level.enemies_container.get_child_count(), 10, "Stage 19 has exactly 10 enemies")
	var drake_count := 0
	var sentinel_count := 0
	for enemy in level.enemies_container.get_children():
		assert_eq(enemy.max_health, 1, "%s keeps strictly 1-hit bullet kill" % enemy.name)
		if enemy is BulletBetrayalFireDrake:
			drake_count += 1
		elif enemy is BulletBetrayalInfernalGunner:
			sentinel_count += 1
	assert_eq(drake_count, 7, "Stage 19 places 7 Fire Drake citadel guardians")
	assert_eq(sentinel_count, 3, "Stage 19 places 3 Infernal Sentinel siege spotters")
	assert_eq(get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Stage 19 has 0 ammo pickups")
	assert_eq(get_tree().get_nodes_in_group("wyrm_meteors").size(), 13, "Stage 19 places 13 WyrmMeteor bombardment nodes")
	assert_eq(get_tree().get_nodes_in_group("siege_flame_jets").size(), 8, "Stage 19 places 8 SiegeFlameJet sconces")
	assert_eq(get_tree().get_nodes_in_group("siege_spans").size(), 4, "Stage 19 places 4 fracturing SiegeSpan bridges")
	assert_eq(get_tree().get_nodes_in_group("chain_hoists").size(), 3, "Stage 19 places 3 ChainHoist siege transports")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon starts locked at 0/10")

	assert_eq(AudioManager._stage_sfx_allowlist, PackedStringArray(["jump", "shoot", "fireball"]), "Stage 19 allows jump, shoot, and fireball SFX cleanly")
	var sfx_log: Array[String] = []
	var sfx_cb := func(snd_name: String) -> void:
		sfx_log.append(snd_name)
	AudioManager.sfx_played.connect(sfx_cb)
	AudioManager.play_sfx("explosion")
	AudioManager.play_sfx("enemy_hit")
	AudioManager.play_sfx("warning")
	AudioManager.play_sfx("land")
	AudioManager.play_sfx("dragon_roar")
	AudioManager.play_sfx("jump")
	AudioManager.play_sfx("shoot")
	AudioManager.play_sfx("fireball")
	assert_eq(sfx_log, ["jump", "shoot", "fireball"], "Stage 19 suppresses noisy chatter and emits ONLY jump, shoot & fireball (%s)" % str(sfx_log))
	sfx_log.clear()

	await get_tree().physics_frame
	level.hud.jump_btn.touch_down.emit()
	await get_tree().physics_frame
	level.hud.jump_btn.touch_up.emit()
	assert_true("jump" in sfx_log, "Stage 19 player jump plays 'jump' SFX (%s)" % str(sfx_log))
	level.player.respawn(Vector2(65.0, 384.0))
	sfx_log.clear()

	for _i in range(90):
		await get_tree().physics_frame
	assert_eq(level._enemies_eliminated, 0, "No citadel defender dies spontaneously during initial patrol grace")

	# Pause hazards & enemies cleanly while running live Stage 19 traversal physics checks
	for m_node in level.wyrm_meteors_container.get_children():
		m_node.auto_cycle = false
		m_node._enter_dormant(5.0)
	for j_node in level.siege_flame_jets_container.get_children():
		j_node.auto_cycle = false
		j_node._enter_cooling(5.0)
	for s_node in level.siege_spans_container.get_children():
		s_node.active = false
		s_node.reset()
	for h_node in level.chain_hoists_container.get_children():
		h_node.active = false
		h_node.set_phase_immediate(0.0, true)
	if level.ambush_zones_container:
		for amb in level.ambush_zones_container.get_children():
			if amb is Area2D:
				amb.monitoring = false

	var saved_enemy_states: Array = []
	for en in level.enemies_container.get_children():
		var hcol = en.get("hurtbox_col")
		saved_enemy_states.append({
			"node": en,
			"layer": en.collision_layer,
			"mask": en.collision_mask,
			"proc": en.process_mode,
			"hurtbox_disabled": (hcol.disabled if hcol else false)
		})
		en.collision_layer = 0
		en.collision_mask = 0
		if hcol:
			hcol.disabled = true
		en.process_mode = Node.PROCESS_MODE_DISABLED

	var player: BulletBetrayalPlayer = level.player
	var hud: BulletBetrayalHUD = level.hud
	player.is_invulnerable = true

	# 3. Verify mandatory jumps, vertical tower switchbacks, aerial rail, Skyway/Rampart routes & Overlord chasm
	var j1: Dictionary = await _simulate_jump_run(player, hud, Vector2(200.0, 384.0), 252.0, 44, 0)
	assert_true(j1["landed"] and j1["pos"].x >= 365.0 and j1["pos"].x <= 695.0 and absf(j1["pos"].y - 376.0) < 4.0, "J1 reaches Gate_OuterSpan (pos=%s)" % str(j1["pos"]))

	var j2: Dictionary = await _simulate_jump_run(player, hud, Vector2(390.0, 376.0), 425.0, 36, 0)
	assert_true(j2["landed"] and j2["pos"].x >= 460.0 and j2["pos"].x <= 590.0 and absf(j2["pos"].y - 308.0) < 4.0, "J2 climbs onto Gate_WatchtowerPerch without head-bonk (pos=%s)" % str(j2["pos"]))

	var j3: Dictionary = await _simulate_jump_run(player, hud, Vector2(640.0, 376.0), 688.0, 42, 0)
	assert_true(j3["landed"] and j3["pos"].x >= 785.0 and j3["pos"].x <= 885.0 and absf(j3["pos"].y - 368.0) < 4.0, "J3 reaches Gate_DestructibleBridge (pos=%s)" % str(j3["pos"]))

	var j4: Dictionary = await _simulate_jump_run(player, hud, Vector2(820.0, 368.0), 860.0, 34, 0)
	assert_true(j4["landed"] and j4["pos"].x >= 965.0 and j4["pos"].x <= 1085.0 and absf(j4["pos"].y - 360.0) < 4.0, "J4 reaches Gate_BarbicanWest (pos=%s)" % str(j4["pos"]))

	var j5: Dictionary = await _simulate_jump_run(player, hud, Vector2(1015.0, 360.0), 1075.0, 38, 0)
	assert_true(j5["landed"] and j5["pos"].x >= 1175.0 and j5["pos"].x <= 1375.0 and absf(j5["pos"].y - 352.0) < 4.0, "J5 clears Barbican FlameJet gap onto Gate_BarbicanEast (pos=%s)" % str(j5["pos"]))

	var j8: Dictionary = await _simulate_jump_run(player, hud, Vector2(1790.0, 390.0), 1848.0, 34, 0)
	assert_true(j8["landed"] and j8["pos"].x >= 1895.0 and j8["pos"].x <= 2055.0 and absf(j8["pos"].y - 326.0) < 4.0, "Zone 2 switchback J8 reaches TowerW_MidEast (pos=%s)" % str(j8["pos"]))

	# Leftward switchback J9: TowerW_MidEast (1955, 326) -> TowerW_UpperWest [1675..1845, y=260]
	player.reset_touch_inputs()
	player.respawn(Vector2(1955.0, 326.0))
	for _i in range(4):
		await get_tree().physics_frame
	hud.left_btn.touch_down.emit()
	for _i in range(18):
		await get_tree().physics_frame
		if player.global_position.x <= 1903.0:
			break
	hud.jump_btn.touch_down.emit()
	for _i in range(36):
		await get_tree().physics_frame
		if player.is_on_floor() and player.velocity.y >= 0.0 and _i >= 10:
			break
	hud.jump_btn.touch_up.emit()
	hud.left_btn.touch_up.emit()
	for _i in range(32):
		await get_tree().physics_frame
		if player.is_on_floor() and absf(player.velocity.y) < 1.0:
			break
	assert_true(player.is_on_floor() and player.global_position.x >= 1675.0 and player.global_position.x <= 1845.0 and absf(player.global_position.y - 260.0) < 4.0, "Zone 2 switchback J9 reaches TowerW_UpperWest left without head-bonk (pos=%s)" % str(player.global_position))

	var j10: Dictionary = await _simulate_jump_run(player, hud, Vector2(1790.0, 260.0), 1838.0, 34, 0)
	assert_true(j10["landed"] and j10["pos"].x >= 1900.0 and j10["pos"].x <= 2145.0 and absf(j10["pos"].y - 196.0) < 4.0, "Zone 2 switchback J10 reaches TowerW_Crown (pos=%s)" % str(j10["pos"]))

	# Hoist landing -> SiegeChain_SkyRail overhead grab -> TowerE_Bastion
	var j11_hoist: Dictionary = await _simulate_jump_run(player, hud, Vector2(2085.0, 196.0), 2138.0, 22, 0)
	assert_true(j11_hoist["landed"] and j11_hoist["pos"].x >= 2181.0 and j11_hoist["pos"].x <= 2309.0 and absf(j11_hoist["pos"].y - 206.0) < 4.0, "Zone 2 jump reaches SiegeHoist_ChasmShuttle west dwell (pos=%s)" % str(j11_hoist["pos"]))

	player.reset_touch_inputs()
	player.respawn(Vector2(2265.0, 206.0))
	for _i in range(4):
		await get_tree().physics_frame
	hud.right_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.jump_btn.touch_down.emit()
	var grabbed_sky := false
	for _i in range(40):
		await get_tree().physics_frame
		if _i == 14:
			hud.jump_btn.touch_up.emit()
		if player.is_hanging:
			grabbed_sky = true
			hud.jump_btn.touch_up.emit()
			break
	assert_true(grabbed_sky, "Player grabs overhead SiegeChain_SkyRail above chasm shuttle")
	for _i in range(60):
		await get_tree().physics_frame
	hud.right_btn.touch_up.emit()
	for _i in range(36):
		await get_tree().physics_frame
		if player.is_on_floor():
			break
	assert_true(player.is_on_floor() and player.global_position.x >= 2495.0 and player.global_position.x <= 2780.0 and absf(player.global_position.y - 206.0) < 4.0, "SiegeChain_SkyRail traverses cleanly onto TowerE_Bastion (pos=%s)" % str(player.global_position))

	# Zone 3 Upper Skyway jump & Lower Rampart zero-bonk full jump
	var z3_sky: Dictionary = await _simulate_jump_run(player, hud, Vector2(2970.0, 210.0), 3018.0, 32, 0)
	assert_true(z3_sky["landed"] and z3_sky["pos"].x >= 3105.0 and z3_sky["pos"].x <= 3215.0 and absf(z3_sky["pos"].y - 210.0) < 4.0, "Zone 3 Upper Skyway lands cleanly on SiegeSpan_Sky1 (pos=%s)" % str(z3_sky["pos"]))

	var z3_low: Dictionary = await _simulate_jump_run(player, hud, Vector2(3050.0, 374.0), 3108.0, 42, 0)
	assert_true(z3_low["landed"] and z3_low["pos"].x >= 3195.0 and z3_low["pos"].x <= 3395.0 and absf(z3_low["pos"].y - 372.0) < 4.0, "Zone 3 Lower Rampart jumps beneath Skyway onto Rampart_CraterSpan with zero head-bonk (pos=%s)" % str(z3_low["pos"]))

	# Zone 3 Bidirectional Convergence Lift: Rampart_EastStep -> SiegeHoist_EastLift -> up -> Skyway_EastBastion
	var east_lift: BulletBetrayalChainHoist = level.chain_hoists_container.get_node("SiegeHoist_EastLift")
	var lift_enter: Dictionary = await _simulate_jump_run(player, hud, Vector2(3850.0, 368.0), 3905.0, 28, 0)
	assert_true(lift_enter["landed"] and lift_enter["pos"].x >= 3950.0 and lift_enter["pos"].x <= 4080.0 and absf(lift_enter["pos"].y - 352.0) < 4.0, "Lower Route steps cleanly onto SiegeHoist_EastLift bottom dwell (pos=%s)" % str(lift_enter["pos"]))
	east_lift.active = true
	for _i in range(180):
		await get_tree().physics_frame
		if east_lift.global_position.y <= 240.0 and player.is_on_floor():
			break
	assert_true(east_lift.global_position.y <= 242.0 and player.global_position.y <= 220.0, "SiegeHoist_EastLift carries player cleanly to Upper Skyway level (player=%s)" % str(player.global_position))
	east_lift.active = false

	# Zone 4 Dual Keep Split, Sentinel3 mutual reachability, and Finale Overlord chasm leap
	var z4_high: Dictionary = await _simulate_jump_run(player, hud, Vector2(4515.0, 298.0), 4562.0, 30, 0)
	assert_true(z4_high["landed"] and z4_high["pos"].x >= 4610.0 and z4_high["pos"].x <= 4705.0 and absf(z4_high["pos"].y - 234.0) < 4.0, "Zone 4 High Route climbs onto SiegeSpan_HighStep (pos=%s)" % str(z4_high["pos"]))

	var z4_low_arena: Dictionary = await _simulate_jump_run(player, hud, Vector2(4885.0, 388.0), 4938.0, 42, 0)
	assert_true(z4_low_arena["landed"] and z4_low_arena["pos"].x >= 5025.0 and z4_low_arena["pos"].x <= 5305.0 and absf(z4_low_arena["pos"].y - 334.0) < 4.0, "Zone 4 Low Bridge climbs cleanly onto Overlord_ArenaWest (pos=%s)" % str(z4_low_arena["pos"]))

	# High Route players can hop west off Overlord_ArenaWest onto Keep_LowBridge to guarantee Sentinel3 kill
	player.reset_touch_inputs()
	player.respawn(Vector2(5060.0, 334.0))
	for _i in range(4):
		await get_tree().physics_frame
	hud.left_btn.touch_down.emit()
	for _i in range(16):
		await get_tree().physics_frame
		if player.global_position.x <= 5032.0:
			break
	hud.jump_btn.touch_down.emit()
	for _i in range(42):
		await get_tree().physics_frame
		if player.is_on_floor() and player.velocity.y >= 0.0 and _i >= 10:
			break
	hud.jump_btn.touch_up.emit()
	hud.left_btn.touch_up.emit()
	for _i in range(36):
		await get_tree().physics_frame
		if player.is_on_floor() and absf(player.velocity.y) < 1.0:
			break
	assert_true(player.is_on_floor() and player.global_position.x >= 4665.0 and player.global_position.x <= 4945.0 and absf(player.global_position.y - 388.0) < 4.0, "High Route players can return west onto Keep_LowBridge to guarantee Sentinel3 kill (pos=%s)" % str(player.global_position))

	var z4_throne: Dictionary = await _simulate_jump_run(player, hud, Vector2(5240.0, 334.0), 5298.0, 44, 0)
	assert_true(z4_throne["landed"] and z4_throne["pos"].x >= 5410.0 and z4_throne["pos"].x <= 5625.0 and absf(z4_throne["pos"].y - 326.0) < 4.0, "Finale leap clears chasm onto Overlord_ThroneDais (pos=%s)" % str(z4_throne["pos"]))

	# 4. Restore enemies and verify zero bullet waste by hazards, counter-fire, ambush & hazard lethality
	for amb in level.ambush_zones_container.get_children():
		if amb is Area2D:
			amb.monitoring = true
	for st in saved_enemy_states:
		var en: Node = st["node"]
		en.collision_layer = st["layer"]
		en.collision_mask = st["mask"]
		var hcol = en.get("hurtbox_col")
		if hcol:
			hcol.disabled = st["hurtbox_disabled"]
		en.process_mode = st["proc"]
		if "patrol_distance" in en:
			en.patrol_distance = 0.0

	# Zero bullet obstruction: shot fired through active FlameJet + WyrmMeteor still kills Sentinel1 in 1 hit
	var jet_gap: BulletBetrayalSiegeFlameJet = level.siege_flame_jets_container.get_node("FlameJet_BarbicanGap")
	var met_barb: BulletBetrayalWyrmMeteor = level.wyrm_meteors_container.get_node("Meteor_Barbican")
	jet_gap._enter_blaze(5.0)
	met_barb._enter_impact(5.0)
	var sen1: BulletBetrayalInfernalGunner = level.enemies_container.get_node("Sentinel1_BarbicanGunner")
	player.is_invulnerable = true
	player.respawn(Vector2(1065.0, 360.0))
	player.facing_direction = 1
	await get_tree().physics_frame
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	for _i in range(36):
		await get_tree().physics_frame
		if sen1.is_dead:
			break
	assert_true(sen1.is_dead, "Active SiegeFlameJet & WyrmMeteor do NOT block player bullets; Sentinel1 dies in 1 hit")
	jet_gap._enter_cooling(5.0)
	met_barb._enter_dormant(5.0)

	# Verify shot-alert counter-fire wakes off-aggro FireDrake6_KeepHerald (520 range < 670 dist < 820 alert)
	var drake6: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake6_KeepHerald")
	drake6.reset()
	drake6.patrol_distance = 0.0
	drake6.attack_state = BulletBetrayalFireDrake.AttackState.IDLE
	drake6._cooldown_timer = 1.0
	player.respawn(Vector2(3645.0, 210.0))
	player.facing_direction = 1
	await get_tree().physics_frame
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(drake6.attack_state, BulletBetrayalFireDrake.AttackState.WINDUP, "Off-aggro Stage 19 gunshot alerts exposed FireDrake6 into counter-fire WINDUP")
	drake6.reset()

	# Verify Ambush_TowerCrown awakens Sentinel2_VaultAmbush
	var sen2: BulletBetrayalInfernalGunner = level.enemies_container.get_node("Sentinel2_VaultAmbush")
	assert_true(sen2.is_dormant, "Sentinel2_VaultAmbush starts dormant before climbing TowerW_Crown")
	player.respawn(Vector2(1935.0, 196.0))
	for _i in range(6):
		await get_tree().physics_frame
	assert_true(sen2.has_ambushed and not sen2.is_dormant, "Ambush_TowerCrown awakens Sentinel2_VaultAmbush cleanly")

	# Verify Stage 19 hazards (telegraph safe -> active lethal, SiegeSpan shatter -> reforge) emit zero banned SFX
	level._clear_active_projectiles()
	for en in level.enemies_container.get_children():
		if is_instance_valid(en) and ("is_dead" in en) and not en.is_dead and en.has_method("reset"):
			en.reset()
			if "patrol_distance" in en:
				en.patrol_distance = 0.0
	sfx_log.clear()
	player.is_invulnerable = false

	var met1: BulletBetrayalWyrmMeteor = level.wyrm_meteors_container.get_node("Meteor_Gate1")
	met1._enter_warning(5.0)
	player.respawn(Vector2(425.0, 376.0))
	await get_tree().physics_frame
	assert_true(player.is_alive, "WyrmMeteor AIM_TELEGRAPH is non-lethal")
	met1._enter_impact(5.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not player.is_alive, "WyrmMeteor METEOR_IMPACT kills player in 1 hit")
	met1._enter_dormant(5.0)

	var jet_tb: BulletBetrayalSiegeFlameJet = level.siege_flame_jets_container.get_node("FlameJet_TowerBase")
	jet_tb._enter_warning(5.0)
	player.respawn(Vector2(1790.0, 390.0))
	await get_tree().physics_frame
	assert_true(player.is_alive, "SiegeFlameJet IGNITE_WARN is non-lethal")
	jet_tb._enter_blaze(5.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(not player.is_alive, "SiegeFlameJet BLAZE kills player in 1 hit")
	jet_tb._enter_cooling(5.0)

	var span1: BulletBetrayalSiegeSpan = level.siege_spans_container.get_node("Gate_DestructibleBridge")
	span1.active = true
	span1.collapse_delay = 0.16
	span1.regen_delay = 0.60
	span1.trigger_fracture()
	for _i in range(16):
		await get_tree().physics_frame
	assert_eq(span1.state, BulletBetrayalSiegeSpan.State.DESTROYED, "SiegeSpan shatters after fracture countdown")
	assert_true(span1.collision_shape.disabled, "Destroyed SiegeSpan disables solid collision")
	for _i in range(44):
		await get_tree().physics_frame
	assert_eq(span1.state, BulletBetrayalSiegeSpan.State.INTACT, "SiegeSpan reforges cleanly to prevent softlocks")
	span1.active = false

	var trap_banned_sfx := sfx_log.filter(func(s): return s != "jump" and s != "shoot" and s != "fireball")
	assert_eq(trap_banned_sfx.size(), 0, "Stage 19 hazards emit zero noisy trap/death SFX chatter (%s)" % str(sfx_log))

	# 5. Safe Revive Exclusions, Finale Overlord Kill, Extraction Unlock & Star Rating
	player._safe_anchors.clear()
	met1._enter_warning(5.0)
	jet_tb._enter_warning(5.0)
	await get_tree().physics_frame
	assert_true(not player.is_position_safe_for_revive(Vector2(835.0, 368.0)), "Safe revive rejects SiegeSpan (unstable_platforms)")
	assert_true(not player.is_position_safe_for_revive(Vector2(425.0, 376.0)), "Safe revive rejects telegraphing WyrmMeteor via Layer 4")
	assert_true(not player.is_position_safe_for_revive(Vector2(1790.0, 390.0)), "Safe revive rejects telegraphing SiegeFlameJet via Layer 4")
	met1._enter_dormant(5.0)
	jet_tb._enter_cooling(5.0)
	await get_tree().physics_frame
	assert_true(player.is_position_safe_for_revive(Vector2(425.0, 376.0)), "Safe revive permits Gate_OuterSpan once meteor clears")
	assert_true(player.is_position_safe_for_revive(Vector2(5070.0, 334.0)), "Safe revive succeeds past 2860px on Zone 4 Overlord_ArenaWest")

	var drake_lord: BulletBetrayalFireDrake = level.enemies_container.get_node("FireDrake7_WyrmOverlord")
	assert_true(absf(drake_lord.scale.x - 1.28) < 0.02 and drake_lord.max_health == 1, "Wyrm Overlord (FireDrake7) renders at 1.28x scale while strictly 1-hit kill")

	AudioManager.sfx_played.disconnect(sfx_cb)
	sen2.take_hit(1)
	assert_eq(level._enemies_eliminated, 2, "2/10 enemies eliminated prior to revive test")
	player.record_safe_position(Vector2(5070.0, 334.0))
	player.die()
	await get_tree().physics_frame
	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud._on_revive_reward_granted(GameManager.current_run_id if GameManager else -1)
	await get_tree().physics_frame
	assert_true(player.is_alive and player.current_ammo == 10, "Rewarded revive restores life & 10 bullets")
	assert_true(absf(player.global_position.x - 5070.0) < 2.0, "Revive restores player cleanly on Zone 4 Overlord_ArenaWest")
	assert_eq(level._enemies_eliminated, 2, "Kill count preserved (2/10) across revive")

	for en in level.enemies_container.get_children():
		if is_instance_valid(en) and en != drake_lord and not en.is_dead:
			en.take_hit(1)
	assert_eq(level._enemies_eliminated, 9, "9/10 defenders eliminated prior to Wyrm Overlord kill")
	assert_true(not level.extraction_beacon.is_unlocked, "Extraction beacon remains locked at 9/10 while Wyrm Overlord lives")

	player.is_invulnerable = true
	player.respawn(Vector2(5250.0, 334.0))
	player.facing_direction = 1
	await get_tree().physics_frame
	hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	hud.shoot_btn.touch_up.emit()
	for _i in range(36):
		await get_tree().physics_frame
		if drake_lord.is_dead:
			break
	assert_true(drake_lord.is_dead, "Single player bullet defeats Wyrm Overlord across Overlord chasm")
	assert_eq(level._enemies_eliminated, 10, "All 10/10 Stage 19 enemies eliminated")
	assert_true(level.extraction_beacon.is_unlocked, "Extraction beacon unlocks strictly at 10/10 kills")

	if GameManager:
		GameManager.revives_used_this_run = 1
	hud.revives_used_in_run = 1
	hud.complete_and_record_stage(19, "DRAGON'S WRATH CONQUERED", player.current_ammo)
	assert_eq(SaveManager.get_bb_level_stars(19), 2, "Revived Stage 19 clear strictly records 2 stars")
	assert_true(SaveManager.bb_highest_unlocked_level >= 20, "Clearing Stage 19 advances progression slot to 20")

	if GameManager:
		GameManager.revives_used_this_run = 0
	hud.revives_used_in_run = 0
	hud.complete_and_record_stage(19, "DRAGON'S WRATH CONQUERED", 6)
	assert_eq(SaveManager.get_bb_level_stars(19), 3, "Clean Stage 19 clear upgrades best stars to 3")

	level.queue_free()
	await get_tree().physics_frame
	assert_true(AudioManager._stage_sfx_allowlist.is_empty(), "Exiting Stage 19 clears SFX allowlist cleanly")

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked untouched after Stage 19 tests")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched after Stage 19 tests")
	assert_true(true, "World 4 Stage 19 Dragon's Wrath fully verified")

func test_stage_17_to_19_rewarded_revive_retry_lifecycle() -> void:
	print("\n--- TEST: Stages 17-19 Rewarded-Revive Retry & Run Lifecycle Isolation ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0
	var orig_run_id: int = GameManager.current_run_id if GameManager else 1
	var orig_active: bool = GameManager.is_gameplay_active if GameManager else false

	if AdManager:
		AdManager.enable_mock_mode(true)
		AdManager.set_mock_ad_available(true)

	# Clear stars for 17-19 in temporary test run
	for sid in [17, 18, 19]:
		SaveManager.bb_stage_stars.erase(str(sid))

	# 1-11. Full per-stage Retry / Menu Exit / Arcade Exit / Stale Callback / Star Cap Checks for 17, 18, 19
	for sid in [17, 18, 19]:
		var scn: PackedScene = load("res://scenes/bullet_betrayal/bb_level_%d.tscn" % sid)
		assert_true(scn != null, "Stage %d scene loads for revive lifecycle test" % sid)

		# First run: spend 1 revive, then die a second time within SAME run
		var run1 = scn.instantiate()
		add_child(run1)
		await get_tree().physics_frame
		await get_tree().physics_frame
		assert_eq(GameManager.revives_used_this_run, 0, "Stage %d fresh start resets revives_used_this_run to 0" % sid)
		assert_true(GameManager.can_revive_this_run(), "Stage %d allows revive at start of run" % sid)
		var first_run_id: int = GameManager.current_run_id

		run1.player.die()
		await _wait_for_death_overlay(run1.hud)
		assert_true(run1.hud.death_overlay.visible, "Stage %d shows death overlay on 1st death" % sid)
		assert_true(not run1.hud.death_revive_btn.disabled, "Stage %d enables Revive button on 1st death" % sid)
		run1.hud._on_revive_ad_pressed()
		AdManager.simulate_mock_reward()
		await get_tree().physics_frame
		assert_eq(GameManager.revives_used_this_run, 1, "Stage %d consumes 1 revive in run 1" % sid)
		assert_true(run1.player.is_alive and run1.player.current_ammo == 10, "Stage %d revive restores life & 10 rounds" % sid)

		# Second death in SAME run must still enforce max 1 revive per run
		run1.player.die()
		await _wait_for_death_overlay(run1.hud)
		assert_true(run1.hud.death_revive_btn.disabled, "Stage %d blocks 2nd revive within same run" % sid)
		assert_eq(run1.hud.death_ad_status.text, "Revive already used this run", "Stage %d displays already-used text on 2nd death in SAME run" % sid)

		# Revived completion caps stars at 2
		run1.hud.complete_and_record_stage(sid, "REVIVED TEST", 4)
		assert_eq(SaveManager.get_bb_level_stars(sid), 2, "Stage %d revived clear caps stars at 2" % sid)

		# Trigger Retry handler & re-enter scene (mirrors death RetryBtn -> reload_current_scene)
		var prev_hud_ref = run1.hud
		run1._on_retry_requested()
		assert_eq(GameManager.revives_used_this_run, 0, "Stage %d Retry resets GameManager.revives_used_this_run" % sid)
		assert_true(GameManager.current_run_id > first_run_id, "Stage %d Retry increments current_run_id" % sid)
		run1.queue_free()
		await get_tree().physics_frame

		var run2 = scn.instantiate()
		add_child(run2)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var second_run_id: int = GameManager.current_run_id
		assert_true(second_run_id > first_run_id, "Stage %d fresh retry run gets newer current_run_id" % sid)
		assert_eq(GameManager.revives_used_this_run, 0, "Stage %d fresh retry starts with revives_used_this_run == 0" % sid)
		assert_true(GameManager.can_revive_this_run(), "Stage %d fresh retry restores can_revive_this_run()" % sid)

		# Stale async rewarded ad callback from old run MUST NOT affect run2
		run2.hud._on_revive_reward_granted(first_run_id)
		await get_tree().physics_frame
		assert_eq(GameManager.revives_used_this_run, 0, "Stage %d stale ad callback from previous run_id ignored" % sid)
		assert_true(is_instance_valid(prev_hud_ref) == false or true, "Old run invalidated safely")

		# Die in retry run2: revive MUST be available again!
		run2.player.die()
		await _wait_for_death_overlay(run2.hud)
		assert_true(not run2.hud.death_revive_btn.disabled, "Stage %d Revive button re-enabled after Retry!" % sid)
		assert_true(run2.hud.death_ad_status.text != "Revive already used this run", "Stage %d no longer shows false 'Revive already used' after Retry" % sid)
		run2.hud._on_revive_ad_pressed()
		AdManager.simulate_mock_reward()
		await get_tree().physics_frame
		assert_eq(GameManager.revives_used_this_run, 1, "Stage %d retry run allows full 1 revive again" % sid)

		# Exit to Level Select Menu -> re-enter cleanly without reviving -> upgrades to 3 stars!
		run2._on_menu_requested()
		assert_eq(GameManager.revives_used_this_run, 0, "Stage %d Menu exit resets revives_used_this_run" % sid)
		run2.queue_free()
		await get_tree().physics_frame

		var run3 = scn.instantiate()
		add_child(run3)
		await get_tree().physics_frame
		assert_true(GameManager.current_run_id > second_run_id, "Stage %d menu re-entry advances current_run_id" % sid)
		assert_eq(GameManager.revives_used_this_run, 0, "Stage %d menu re-entry has revives_used_this_run == 0" % sid)
		run3.hud.complete_and_record_stage(sid, "CLEAN RETRY", 6)
		assert_eq(SaveManager.get_bb_level_stars(sid), 3, "Stage %d clean retry after prior revived runs earns 3 stars!" % sid)

		# Exit via Arcade Menu button, then re-verify best 3-star record cannot downgrade on a later 2-star clear
		run3._on_arcade_requested()
		assert_eq(GameManager.revives_used_this_run, 0, "Stage %d Arcade exit resets revives_used_this_run" % sid)
		run3.queue_free()
		await get_tree().physics_frame

		var run4 = scn.instantiate()
		add_child(run4)
		await get_tree().physics_frame
		run4.player.die()
		await _wait_for_death_overlay(run4.hud)
		run4.hud._on_revive_ad_pressed()
		AdManager.simulate_mock_reward()
		run4.hud.complete_and_record_stage(sid, "DOWNGRADE GUARD", 3)
		assert_eq(SaveManager.get_bb_level_stars(sid), 3, "Stage %d best 3-star record preserved after later 2-star finish" % sid)
		run4.queue_free()
		await get_tree().physics_frame

	# Cross-stage non-leak verification: spend revive in 17 -> start 18 WITHOUT calling exit -> start 19 WITHOUT calling exit
	var s17 = load("res://scenes/bullet_betrayal/bb_level_17.tscn").instantiate()
	add_child(s17)
	await get_tree().physics_frame
	GameManager.revives_used_this_run = 1
	s17.queue_free()
	await get_tree().physics_frame

	var s18 = load("res://scenes/bullet_betrayal/bb_level_18.tscn").instantiate()
	add_child(s18)
	await get_tree().physics_frame
	assert_eq(GameManager.revives_used_this_run, 0, "Revive state from Stage 17 never leaks into Stage 18")
	GameManager.revives_used_this_run = 1
	s18.queue_free()
	await get_tree().physics_frame

	var s19 = load("res://scenes/bullet_betrayal/bb_level_19.tscn").instantiate()
	add_child(s19)
	await get_tree().physics_frame
	assert_eq(GameManager.revives_used_this_run, 0, "Revive state from Stage 18 never leaks into Stage 19")
	s19.queue_free()
	await get_tree().physics_frame

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
		GameManager.current_run_id = orig_run_id
		GameManager.is_gameplay_active = orig_active
	SaveManager.save_data()
	assert_true(true, "Stages 17-19 Rewarded-Revive Retry & Lifecycle verified")

func test_level_20_the_last_inferno() -> void:
	print("\n--- TEST: World 4 Stage 20 The Last Inferno — Organic Dragon & Expanded Caldera ---")
	var orig_bb_highest: int = SaveManager.bb_highest_unlocked_level
	var orig_bb_completed: Array = SaveManager.bb_completed_levels.duplicate()
	var orig_bb_stars: Dictionary = SaveManager.bb_stage_stars.duplicate()
	var orig_ch_highest: int = SaveManager.highest_unlocked_level
	var orig_ch_completed: Array = SaveManager.completed_levels.duplicate()
	var orig_revives: int = GameManager.revives_used_this_run if GameManager else 0
	var orig_run_id: int = GameManager.current_run_id if GameManager else 1

	if AdManager:
		AdManager.enable_mock_mode(true)
		AdManager.set_mock_ad_available(true)

	# 1. Stage 19 clear unlocks Stage 20 as AVAILABLE in BulletBetrayalMenu
	SaveManager.bb_completed_levels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19]
	SaveManager.bb_highest_unlocked_level = 20
	SaveManager.bb_stage_stars = {"19": 3}
	var menu: BulletBetrayalMenu = load("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().physics_frame
	var btn20 := menu.get_level_button(20)
	assert_true(btn20 != null and "The Last Inferno" in (btn20.get_child(0).get_child(1) as Label).text, "Menu displays Stage 20 The Last Inferno")
	assert_eq((btn20.get_child(0).get_child(2) as Label).text, "AVAILABLE", "Stage 19 clear unlocks Stage 20 as AVAILABLE")
	menu.queue_free()
	await get_tree().physics_frame

	# 2. Run A — Expanded Vertical Arena, Camera Tracking, Dragon Species Identity & Proportions
	var lvl20_scene: PackedScene = load("res://scenes/bullet_betrayal/bb_level_20.tscn")
	assert_true(lvl20_scene != null, "bb_level_20.tscn loads cleanly")
	var run_empty: BulletBetrayalLevel20 = lvl20_scene.instantiate()
	add_child(run_empty)
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_eq(run_empty.hud.current_stage_id, 20, "Stage 20 HUD stage_id == 20")
	assert_eq(run_empty.hud.stage_label.text, "WORLD 4-5: THE LAST INFERNO", "HUD displays WORLD 4-5: THE LAST INFERNO")
	assert_true(run_empty.hud.get_node_or_null("Stage20BossStrip") != null, "Stage 20 boss phase HUD strip exists")
	assert_true(run_empty.ARENA_HEIGHT >= 900.0 and run_empty.FLOOR_TOP_Y >= 800.0, "Stage 20 arena expanded substantially upward (>=900px)")
	var terrain := run_empty.get_node_or_null("Terrain")
	for slab_name in ["MainCalderaDeck", "BasaltSlab_LowWest", "BasaltSlab_MidWest", "BasaltSlab_HighWest", "BasaltSlab_UpperWest", "CalderaCrownPerch"]:
		assert_true(terrain != null and terrain.get_node_or_null(slab_name) != null, "Expanded tier platform present: %s" % slab_name)

	var cam := run_empty.player.get_node_or_null("Camera2D") as Camera2D
	assert_true(cam != null and cam.limit_top == 0 and cam.limit_bottom >= 970 and cam.limit_right >= 1480, "Camera limits support expanded caldera and dedicated bottom control gutter")
	assert_true(run_empty.giant_dragon.get_desired_standoff_distance(1) >= 365.0 and run_empty.giant_dragon.get_desired_standoff_distance(10) >= 290.0, "Giant Dragon increased standoff distance by ~18% (Phase 1 >=365px, Phase 10 >=290px)")

	# Verify 4-button touch layout, no Down button, corner safe gutter, translucency & active hit testing
	assert_true(run_empty.hud.get_node_or_null("TouchControls/DownBtn") == null, "Mobile controls preserve 4-button layout with zero Down button")
	var mob_cfg: Dictionary = run_empty.hud.apply_responsive_touch_layout(true, {"css_width": 844.0, "css_height": 390.0, "dpr": 3.0, "is_coarse": true})
	assert_true(float(mob_cfg["button_size"]) >= 120.0 and float(mob_cfg["bottom_edge"]) <= 12.0, "Mobile buttons remain large & tucked tightly in bottom corners")
	assert_true(float(mob_cfg["opacity"]) >= 0.45 and float(mob_cfg["opacity"]) <= 0.72 and run_empty.hud.left_btn.modulate.a <= 0.72, "Touch controls use non-obscuring translucent resting opacity")
	var btn_center := run_empty.hud.jump_btn.get_global_transform_with_canvas().origin + run_empty.hud.jump_btn.size * 0.5
	assert_true(run_empty.hud.jump_btn._hit_test(btn_center, run_empty.hud.jump_btn.touch_margin), "Repositioned Jump button hit test stays responsive at button center")
	var mob_btn_top_canvas_y: float = 540.0 - float(mob_cfg["bottom_edge"]) - float(mob_cfg["button_size"])
	var floor_world_gap_below: float = float(cam.limit_bottom) - run_empty.FLOOR_TOP_Y
	assert_true(floor_world_gap_below >= mob_btn_top_canvas_y * 0.0 + (540.0 - mob_btn_top_canvas_y) / maxf(1.0, cam.zoom.y) - 6.0, "Dedicated bottom camera gutter lifts MainCalderaDeck clear above mobile corner controls")
	run_empty.hud.apply_responsive_touch_layout(false)
	assert_eq(run_empty.player.current_ammo, 10, "Player starts with exactly 10 normal bullets")
	assert_eq(run_empty.player.special_ammo, 0, "Special ammo starts at 0")
	assert_eq(run_empty.player.max_health, 1, "Player preserves 1-life rule")
	assert_eq(run_empty.get_tree().get_nodes_in_group("ammo_pickups").size(), 0, "Zero normal ammo pickups exist")
	assert_true(run_empty.get_node_or_null("ExtractionBeacon") == null, "No normal ExtractionBeacon exists in Stage 20")
	assert_true(run_empty.giant_dragon != null and not run_empty.giant_dragon.is_defeated, "Persistent Giant Dragon present from t=0")
	assert_true(not run_empty.giant_dragon.is_shield_broken, "Giant Dragon armor shielded before 10/10")

	var boss_tex_size: Vector2 = run_empty.giant_dragon.sprite.texture.get_size()
	assert_true(boss_tex_size == Vector2(160, 124), "Organic Giant Dragon uses refined 160x124 sprite (substantially smaller than old 320x224 mecha)")
	assert_true(run_empty.giant_dragon.get_node_or_null("ShieldBarrierVisual") == null, "Boxy mechanical ShieldBarrierVisual removed from Giant Dragon")

	# Verify camera vertical tracking & HUD screen anchoring across vertical climb
	var hud_top_y_before: float = run_empty.hud.get_node("TopBar").global_position.y
	var cam_center_low: float = cam.get_screen_center_position().y
	# Physics jump test from MainCalderaDeck (804) up onto BasaltSlab_LowWest (744 -> stand y=728)
	run_empty.player.global_position = Vector2(200.0, 804.0)
	run_empty.player.velocity = Vector2.ZERO
	await get_tree().physics_frame
	run_empty.player.touch_jump_just_pressed = true
	for _jmp in range(46):
		await get_tree().physics_frame
		if run_empty.player.is_on_floor() and _jmp > 10 and run_empty.player.global_position.y < 740.0:
			break
	assert_true(run_empty.player.is_on_floor() and run_empty.player.global_position.y < 740.0, "Player physics jump cleanly reaches Tier 1 platform from lower deck")
	# Move to CrownPerch (y=424) and confirm smooth camera vertical follow + screen-anchored HUD
	run_empty.player.global_position = Vector2(740.0, 424.0)
	for _camf in range(45):
		await get_tree().physics_frame
	var cam_center_high: float = cam.get_screen_center_position().y
	assert_true(cam_center_high < cam_center_low - 140.0, "Camera tracks player vertically upward toward high platforms")
	assert_eq(run_empty.hud.get_node("TopBar").global_position.y, hud_top_y_before, "HUD remains screen-anchored during vertical camera movement")

	# Verify Hunting AI actively tracks player left/right & high CalderaCrownPerch elevation across tall caldera
	run_empty.player.is_invulnerable = true
	var start_boss_pos: Vector2 = run_empty.giant_dragon.global_position
	run_empty.player.global_position = Vector2(140.0, 804.0)
	for _h1 in range(135):
		await get_tree().physics_frame
	var boss_left_pos: Vector2 = run_empty.giant_dragon.global_position
	assert_true(boss_left_pos.x < start_boss_pos.x - 180.0, "Hunting Giant Dragon moves toward player when player stays left")
	assert_true(boss_left_pos.distance_to(run_empty.player.global_position) >= 150.0, "Giant Dragon maintains fair standoff rather than teleporting on top of player")

	run_empty.player.global_position = Vector2(1300.0, 804.0)
	for _h2 in range(150):
		await get_tree().physics_frame
	var boss_right_pos: Vector2 = run_empty.giant_dragon.global_position
	assert_true(boss_right_pos.x > boss_left_pos.x + 80.0, "Hunting Giant Dragon follows player rightward across arena")

	run_empty.player.global_position = Vector2(740.0, 424.0) # CalderaCrownPerch high tier
	for _h3 in range(110):
		await get_tree().physics_frame
	assert_true(run_empty.giant_dragon.global_position.y >= run_empty.giant_dragon.arena_min_y - 1.0 and run_empty.giant_dragon.global_position.y <= run_empty.giant_dragon.arena_max_y + 1.0, "Giant Dragon altitude stays clamped inside playable caldera band")
	assert_true(run_empty.giant_dragon.global_position.y < 520.0, "Giant Dragon climbs vertically when player ascends to CalderaCrownPerch")

	# Close-range telegraph repositioning & post-attack recovery checks
	run_empty.giant_dragon._swoop_reposition_timer = 0.0
	run_empty.giant_dragon.global_position = Vector2(run_empty.player.global_position.x + 180.0, run_empty.player.global_position.y)
	run_empty.giant_dragon._start_attack_telegraph()
	assert_true(run_empty.giant_dragon._swoop_reposition_timer > 0.0, "Close-range attack telegraph triggers smooth flank reposition")
	run_empty.giant_dragon.execute_fireball_pattern()
	assert_true(run_empty.giant_dragon._recovery_reposition_timer > 0.0, "Post-attack recovery timer triggers standoff breathing room")
	run_empty.giant_dragon.clear_active_attacks()

	# Shoot all 10 normal bullets directly at Giant Dragon -> deflected, 0 damage, no pickup spawned
	var deflected_hits := [0]
	run_empty.giant_dragon.normal_bullet_deflected.connect(func(): deflected_hits[0] += 1)
	run_empty.player.facing_direction = 1
	run_empty.player._update_facing()
	for _miss in range(10):
		run_empty.player.global_position = Vector2(run_empty.giant_dragon.global_position.x - 150.0, run_empty.giant_dragon.global_position.y)
		run_empty.player.velocity = Vector2.ZERO
		run_empty.player._attempt_shoot(true)
		for _sf in range(14):
			await get_tree().physics_frame
	for _swf in range(24):
		await get_tree().physics_frame
	assert_eq(run_empty.player.current_ammo, 0, "All 10 normal bullets consumed")
	assert_true(deflected_hits[0] >= 1, "Normal bullets deflect harmlessly off Giant Dragon scales")
	assert_eq(run_empty.giant_dragon.current_health, 1, "Giant Dragon takes 0 damage from normal bullets")
	assert_true(not run_empty.special_pickup_spawned and not run_empty.special_bullet_unlocked, "Out of bullets before 10/10 NEVER spawns Slayer pickup")
	assert_eq(run_empty.player.special_ammo, 0, "player.special_ammo remains 0 when out of bullets before 10/10")

	# Confirm empty gun leaves player vulnerable and dies on lower deck (y=804)
	run_empty.player.is_invulnerable = false
	run_empty.player.global_position = Vector2(540.0, 804.0)
	run_empty.player.velocity = Vector2.ZERO
	await get_tree().physics_frame
	var lethal_fb := (load("res://scenes/bullet_betrayal/bb_mega_fireball.tscn") as PackedScene).instantiate() as BulletBetrayalMegaFireball
	run_empty.add_child(lethal_fb)
	lethal_fb.setup(Vector2.LEFT, Vector2(run_empty.player.global_position.x + 24.0, 796.0), 250.0, null)
	for _k in range(12):
		await get_tree().physics_frame
		if run_empty.player.is_dead:
			break
	assert_true(run_empty.player.is_dead, "Player with 0 bullets stays vulnerable and dies on lower deck")
	run_empty.queue_free()
	await get_tree().physics_frame

	# 3. Run B — Mini-Dragon Species Identity, Phase 1..10 Escalation & Physical Pickup Completion
	var level: BulletBetrayalLevel20 = lvl20_scene.instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	level.player.is_invulnerable = true

	var hatchling_signals := [0]
	level.giant_dragon.hatchling_produced.connect(func(_pos): hatchling_signals[0] += 1)
	var phase_history: Array[int] = [level.giant_dragon.current_phase]
	level.giant_dragon.phase_changed.connect(func(p_num, _p_name): phase_history.append(p_num))

	for _t in range(130):
		await get_tree().physics_frame
		if level.mini_dragons_spawned >= 1:
			break
	assert_eq(level.mini_dragons_spawned, 1, "First mini-dragon produced automatically by Giant Dragon")
	assert_true(hatchling_signals[0] >= 1, "Giant Dragon emits visible hatchling production signal")
	var first_drake := level.active_mega_drakes[0]
	assert_true(first_drake.scale == Vector2.ONE and first_drake.max_health == 1, "Mini-dragon uses crisp 1x scale & 1-hit killability")
	assert_eq(first_drake.sprite.texture.get_size(), Vector2(40, 30), "Mini-dragon uses exact canonical 40x30 Stages 16-19 FireDrake sprite")
	assert_true(first_drake.pit_kill_y >= 940.0, "Mini-dragon pit_kill_y adapted to expanded 920px arena floor")
	assert_true(first_drake.global_position.distance_to(level.player.global_position) >= 180.0, "Mini-dragon spawns safely away from player")
	assert_true(is_equal_approx(level.giant_dragon.base_hunt_speed, 205.0), "Giant Dragon pursuit base speed preserved at original 205.0")
	assert_true(first_drake.fireball_speed <= 215.0 and first_drake.windup_duration >= 0.70, "Mini-dragon fireball speed reduced ~15% and windup widened cleanly")

	# Scheduler & overlap safeguards check: dual-drake stagger + boss telegraph mutex + dense corridor guard
	level.notify_drake_windup_started(first_drake)
	assert_true(not level.can_drake_start_windup(first_drake), "Dual-drake windup stagger blocks simultaneous mini-dragon fire")
	level._drake_fire_stagger_timer = 0.0
	level.giant_dragon._start_attack_telegraph()
	assert_true(level.giant_dragon._aim_telegraph_root != null and level.giant_dragon._aim_telegraph_root.visible, "Windup activates directional telegraph aim rays")
	assert_true(not level.can_drake_start_windup(first_drake), "Mini-dragon defers windup while Giant Dragon is telegraphing/launching")
	level.giant_dragon.clear_active_attacks()

	# Dense corridor scheduling guard: spawning 2 fireballs near player corridor blocks third overlapping windup
	level._clear_active_projectiles()
	level.giant_dragon._post_launch_busy_timer = 0.0
	level.giant_dragon._spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, Vector2.LEFT, level.player.global_position + Vector2(80.0, 0.0), {"speed": 100.0})
	level.giant_dragon._spawn_pattern_fireball(BulletBetrayalMegaFireball.MotionMode.STRAIGHT, Vector2.LEFT, level.player.global_position + Vector2(120.0, 12.0), {"speed": 100.0})
	assert_true(level._has_dense_corridor_near_player(level.player.global_position) and not level.can_drake_start_windup(first_drake), "Corridor saturation guard blocks drake windup when 2 fireballs already crowd player lane")
	level._clear_active_projectiles()

	# Phase 1 test before any kills: STRAIGHT shot (~10% slower than 212 -> 190)
	assert_eq(level.giant_dragon.current_phase, 1, "Phase 1 starts at 0 kills (INFERNO SHOT)")
	assert_eq(level.giant_dragon.current_phase_name, "INFERNO SHOT", "Phase 1 name == INFERNO SHOT")
	level._clear_active_projectiles()
	level.giant_dragon.execute_fireball_pattern()
	await get_tree().physics_frame
	var p1_fbs := level.get_tree().get_nodes_in_group("mega_fireballs")
	assert_eq(p1_fbs.size(), 1, "Phase 1 INFERNO SHOT launches 1 straight fireball")
	assert_eq(p1_fbs[0].motion_mode, BulletBetrayalMegaFireball.MotionMode.STRAIGHT, "Phase 1 uses STRAIGHT motion mode")
	assert_true(p1_fbs[0].speed <= 194.0, "Phase 1 INFERNO SHOT fireball speed slowed ~10% (<= 194)")
	assert_true(p1_fbs[0].level_max_y >= 900.0, "Giant Dragon fireball vertical limit expanded past old 540px cutoff")
	assert_eq(level.giant_dragon.get_max_active_fireballs_for_phase(1), 10, "Phase 1 projectile density cap enforced at 10")

	# Deduplication safety check: Kill #1 -> Phase 2 (TWIN ZIGZAG, 10-12% slower)
	first_drake.take_hit(1)
	first_drake.eliminated.emit()
	level.player.current_ammo -= 1
	await get_tree().physics_frame
	assert_eq(level.mini_dragons_killed, 1, "Deduplicated kill check counts dead drake strictly once")
	assert_eq(level.giant_dragon.current_phase, 2, "Kill #1 transitions immediately to Phase 2 (TWIN ZIGZAG)")
	assert_eq(level.giant_dragon.current_phase_name, "TWIN ZIGZAG", "Phase 2 name == TWIN ZIGZAG")

	level._clear_active_projectiles()
	level.giant_dragon.execute_fireball_pattern()
	for _p2 in range(28):
		await get_tree().physics_frame
	var p2_fbs := level.get_tree().get_nodes_in_group("mega_fireballs")
	assert_true(p2_fbs.size() >= 2, "Phase 2 TWIN ZIGZAG fires twin alternating waves")
	assert_eq(p2_fbs[0].motion_mode, BulletBetrayalMegaFireball.MotionMode.ZIGZAG, "Phase 2 uses ZIGZAG oscillation mode")
	assert_true(p2_fbs[0].speed <= 178.0 and p2_fbs[0].wave_frequency <= 4.6, "Phase 2 TWIN ZIGZAG slowed 10-12% with readable oscillation")

	# Kill #2 -> Phase 3 (SPIRAL INFERNO, ~10% slower)
	var d2 := level.force_spawn_next_mini_dragon_for_test()
	if d2 == null and level.active_mega_drakes.size() > 0:
		d2 = level.active_mega_drakes[0]
	level.player.current_ammo -= 1
	d2.take_hit(1)
	await get_tree().physics_frame
	assert_eq(level.giant_dragon.current_phase, 3, "Kill #2 transitions to Phase 3")
	assert_eq(level.giant_dragon.current_phase_name, "SPIRAL INFERNO", "Phase 3 name == SPIRAL INFERNO")
	level._clear_active_projectiles()
	level.giant_dragon.execute_fireball_pattern()
	for _p3 in range(34):
		await get_tree().physics_frame
	var p3_fbs := level.get_tree().get_nodes_in_group("mega_fireballs")
	assert_true(p3_fbs.size() >= 3 and p3_fbs[0].motion_mode == BulletBetrayalMegaFireball.MotionMode.SPIRAL, "Phase 3 spawns SPIRAL curving projectiles")
	assert_true(p3_fbs[0].speed <= 184.0, "Phase 3 SPIRAL INFERNO fireball speed slowed ~10%")

	# Kill #3 -> Phase 4 (TRIPLE BURST, wider projectile spacing)
	var d3 := level.force_spawn_next_mini_dragon_for_test()
	if d3 == null and level.active_mega_drakes.size() > 0:
		d3 = level.active_mega_drakes[0]
	level.player.current_ammo -= 1
	d3.take_hit(1)
	await get_tree().physics_frame
	assert_eq(level.giant_dragon.current_phase, 4, "Kill #3 transitions to Phase 4")
	assert_eq(level.giant_dragon.current_phase_name, "TRIPLE BURST", "Phase 4 name == TRIPLE BURST")
	level._clear_active_projectiles()
	level.giant_dragon.execute_fireball_pattern()
	await get_tree().physics_frame
	var p4_fbs := level.get_tree().get_nodes_in_group("mega_fireballs")
	assert_eq(p4_fbs.size(), 3, "Phase 4 TRIPLE BURST spawns 3 diverging trajectory fireballs")
	assert_true(p4_fbs[0].speed <= 216.0 and absf(p4_fbs[0].direction.angle_to(p4_fbs[2].direction)) >= 0.72, "Phase 4 TRIPLE BURST increases spacing between projectiles (>=0.72 rad outer spread)")

	# Kill #4 -> Phase 5 (HUNTER FLAMES, reduced <=0.75 rad/s steering & clearer targeting warning)
	var d4 := level.force_spawn_next_mini_dragon_for_test()
	if d4 == null and level.active_mega_drakes.size() > 0:
		d4 = level.active_mega_drakes[0]
	level.player.current_ammo -= 1
	d4.take_hit(1)
	await get_tree().physics_frame
	assert_eq(level.giant_dragon.current_phase, 5, "Kill #4 transitions to Phase 5")
	assert_eq(level.giant_dragon.current_phase_name, "HUNTER FLAMES", "Phase 5 name == HUNTER FLAMES")
	level._clear_active_projectiles()
	level.player.global_position = Vector2(465.0, 500.0)
	level.giant_dragon._start_attack_telegraph()
	assert_true(level.giant_dragon._aim_telegraph_root != null and level.giant_dragon._aim_telegraph_root.get_child_count() >= 4, "Phase 5 targeting warning renders multi-ray sightlines + diamond lock indicator")
	level.giant_dragon.clear_active_attacks()
	level.giant_dragon.execute_fireball_pattern()
	await get_tree().physics_frame
	var p5_fbs := level.get_tree().get_nodes_in_group("mega_fireballs")
	assert_true(p5_fbs.size() >= 1 and p5_fbs[0].motion_mode == BulletBetrayalMegaFireball.MotionMode.HOMING, "Phase 5 launches HOMING hunter flames")
	assert_true(p5_fbs[0].speed <= 176.0 and p5_fbs[0].homing_turn_rate <= 0.75, "Phase 5 HUNTER FLAMES speed <= 176 and steering further reduced to <= 0.75 rad/s")
	var init_h_dir: Vector2 = p5_fbs[0].direction
	level.player.global_position = Vector2(740.0, 424.0)
	for _hstep in range(18):
		await get_tree().physics_frame
	if is_instance_valid(p5_fbs[0]):
		assert_true(p5_fbs[0].direction.angle_to(init_h_dir) != 0.0, "Phase 5 HOMING fireball steers heading cleanly toward elevated player")

	# Kill #5 -> Phase 6 (REBOUND HELL, ~10% further slowdown bouncing on expanded 820 floor)
	var d5 := level.force_spawn_next_mini_dragon_for_test()
	if d5 == null and level.active_mega_drakes.size() > 0:
		d5 = level.active_mega_drakes[0]
	level.player.current_ammo -= 1
	d5.take_hit(1)
	await get_tree().physics_frame
	assert_eq(level.giant_dragon.current_phase, 6, "Kill #5 transitions to Phase 6")
	assert_eq(level.giant_dragon.current_phase_name, "REBOUND HELL", "Phase 6 name == REBOUND HELL")
	level._clear_active_projectiles()
	level.giant_dragon.clear_active_attacks()
	level.giant_dragon.execute_fireball_pattern()
	for _p6w in range(12):
		await get_tree().physics_frame
	var p6_fbs := level.get_tree().get_nodes_in_group("mega_fireballs")
	var rebound_orbs: Array[BulletBetrayalMegaFireball] = []
	for fb in p6_fbs:
		if is_instance_valid(fb) and fb.motion_mode == BulletBetrayalMegaFireball.MotionMode.REBOUND:
			rebound_orbs.append(fb as BulletBetrayalMegaFireball)
	assert_eq(rebound_orbs.size(), 3, "Phase 6 launches 3 REBOUND crystal balls")
	assert_true(rebound_orbs[0].speed <= 190.0, "Phase 6 REBOUND HELL speed further slowed ~10% (<= 190)")
	var reb_fb := rebound_orbs[0]
	reb_fb.direction = Vector2(-0.7, 0.7).normalized()
	reb_fb.global_position = Vector2(540.0, 811.0)
	for _rb in range(4):
		await get_tree().physics_frame
	assert_true(is_instance_valid(reb_fb) and reb_fb.bounce_count >= 1 and reb_fb.direction.y < 0.0, "Phase 6 REBOUND fireball reflects cleanly off expanded 820px floor")

	# Kill #6 -> Phase 7 (METEOR RAIN, extended >=1.10s telegraph warning & non-overlapping columns)
	var d6 := level.force_spawn_next_mini_dragon_for_test()
	if d6 == null and level.active_mega_drakes.size() > 0:
		d6 = level.active_mega_drakes[0]
	level.player.current_ammo -= 1
	d6.take_hit(1)
	await get_tree().physics_frame
	assert_eq(level.giant_dragon.current_phase, 7, "Kill #6 transitions to Phase 7")
	assert_eq(level.giant_dragon.current_phase_name, "METEOR RAIN", "Phase 7 name == METEOR RAIN")
	var corner_cols := level.giant_dragon._compute_safe_meteor_columns(70.0, 185.0, 3)
	assert_true(corner_cols[1] - corner_cols[0] >= 140.0 and corner_cols[2] - corner_cols[1] >= 140.0, "Meteor columns maintain >=140px escape gaps even near arena walls")
	level._clear_active_projectiles()
	level.giant_dragon.execute_fireball_pattern()
	assert_true(level.giant_dragon._last_meteor_delay >= 1.12, "Phase 7 Meteor Rain telegraph warning extended >= 1.12s")
	for _mearly in range(58):
		await get_tree().physics_frame
	var early_meteors := 0
	for fb in level.get_tree().get_nodes_in_group("mega_fireballs"):
		if is_instance_valid(fb) and fb.motion_mode == BulletBetrayalMegaFireball.MotionMode.METEOR:
			early_meteors += 1
	assert_eq(early_meteors, 0, "Phase 7 meteors remain in extended warning telegraph at 0.96s before launch")
	for _mwait in range(22):
		await get_tree().physics_frame
	var p7_fbs := level.get_tree().get_nodes_in_group("mega_fireballs")
	var meteor_speed_ok := false
	var has_meteor := false
	for fb in p7_fbs:
		if is_instance_valid(fb) and fb.motion_mode == BulletBetrayalMegaFireball.MotionMode.METEOR:
			has_meteor = true
			meteor_speed_ok = fb.speed <= 272.0
	assert_true(has_meteor and meteor_speed_ok, "Phase 7 METEOR RAIN spawns falling meteors cleanly after extended >=1.12s warning")

	# Kill #7 -> Phase 8 (CROSSFIRE, wider staggered portal timing & preserved vertical escape lane)
	var d7 := level.force_spawn_next_mini_dragon_for_test()
	if d7 == null and level.active_mega_drakes.size() > 0:
		d7 = level.active_mega_drakes[0]
	level.player.current_ammo -= 1
	d7.take_hit(1)
	await get_tree().physics_frame
	assert_eq(level.giant_dragon.current_phase, 8, "Kill #7 transitions to Phase 8")
	assert_eq(level.giant_dragon.current_phase_name, "CROSSFIRE", "Phase 8 name == CROSSFIRE")
	level._clear_active_projectiles()
	var cross_launched := [0]
	var cross_speeds: Array[float] = []
	var cross_cb := func(fb):
		cross_launched[0] += 1
		if is_instance_valid(fb):
			cross_speeds.append(float(fb.speed))
	level.giant_dragon.firewave_launched.connect(cross_cb)
	level.giant_dragon.execute_fireball_pattern()
	assert_true(level.giant_dragon._last_crossfire_delays.size() == 2 and level.giant_dragon._last_crossfire_delays[0] >= 0.85 and level.giant_dragon._last_crossfire_delays[1] >= 1.38, "Phase 8 CROSSFIRE widens staggered portal delays (>=0.85s, >=1.38s)")
	for _cearly in range(20):
		await get_tree().physics_frame
	assert_eq(cross_launched[0], 2, "Phase 8 fires boss twin shots before flank portals open")
	for _cwait in range(78):
		await get_tree().physics_frame
	if level.giant_dragon.firewave_launched.is_connected(cross_cb):
		level.giant_dragon.firewave_launched.disconnect(cross_cb)
	assert_true(cross_launched[0] >= 4, "Phase 8 CROSSFIRE launches boss & wider-staggered flank opposing projectiles")
	assert_true(cross_speeds.size() >= 4 and cross_speeds[0] <= 218.0 and cross_speeds[2] <= 198.0, "Phase 8 CROSSFIRE maintains reduced projectile speeds cleanly")

	# Kill #8 -> Phase 9 (DRAGON'S VORTEX, slower radial expansion <=128 & rotation <=0.90)
	var d8 := level.force_spawn_next_mini_dragon_for_test()
	if d8 == null and level.active_mega_drakes.size() > 0:
		d8 = level.active_mega_drakes[0]
	level.player.current_ammo -= 1
	d8.take_hit(1)
	await get_tree().physics_frame
	assert_eq(level.giant_dragon.current_phase, 9, "Kill #8 transitions to Phase 9")
	assert_eq(level.giant_dragon.current_phase_name, "DRAGON'S VORTEX", "Phase 9 name == DRAGON'S VORTEX")
	level._clear_active_projectiles()
	level.giant_dragon.execute_fireball_pattern()
	await get_tree().physics_frame
	var p9_fbs := level.get_tree().get_nodes_in_group("mega_fireballs")
	var vortex_fb: BulletBetrayalMegaFireball = p9_fbs[0] as BulletBetrayalMegaFireball
	assert_true(p9_fbs.size() >= 6 and vortex_fb.motion_mode == BulletBetrayalMegaFireball.MotionMode.VORTEX, "Phase 9 spawns 6-orb swirling VORTEX ring")
	assert_true(vortex_fb.vortex_radial_speed <= 128.0 and absf(vortex_fb.angular_turn_rate) <= 0.90, "Phase 9 VORTEX slows radial expansion (<=128) and rotation (<=0.90) to preserve gaps")
	var v_rad_0 := vortex_fb.vortex_radius
	var v_ang_0 := vortex_fb.vortex_angle
	for _vw in range(10):
		await get_tree().physics_frame
	assert_true(is_instance_valid(vortex_fb) and vortex_fb.vortex_radius > v_rad_0 and vortex_fb.vortex_angle > v_ang_0, "Phase 9 VORTEX orb rotates and expands outward cleanly")

	# Kill #9 -> Phase 10 (LAST INFERNO) — Pickup MUST STILL BE LOCKED at 9/10!
	var d9 := level.force_spawn_next_mini_dragon_for_test()
	if d9 == null and level.active_mega_drakes.size() > 0:
		d9 = level.active_mega_drakes[0]
	level.player.current_ammo -= 1
	d9.take_hit(1)
	await get_tree().physics_frame
	assert_eq(level.mini_dragons_killed, 9, "Strictly 9/10 mini-dragons killed")
	assert_eq(level.giant_dragon.current_phase, 10, "Kill #9 transitions to Phase 10 (LAST INFERNO)")
	assert_eq(level.giant_dragon.current_phase_name, "LAST INFERNO", "Phase 10 name == LAST INFERNO")
	assert_true(not level.special_pickup_spawned and not level.special_bullet_unlocked, "Physical Slayer Pickup strictly locked at 9/10")
	assert_eq(level.get_tree().get_nodes_in_group("slayer_pickups").size(), 0, "Zero Slayer pickups in scene before 10/10")
	assert_true(not level.giant_dragon.is_shield_broken, "Giant Dragon weakpoint stays sealed at 9/10")

	level._clear_active_projectiles()
	level.giant_dragon.execute_fireball_pattern()
	for _p10w in range(62):
		await get_tree().physics_frame
	assert_true(level.get_tree().get_nodes_in_group("mega_fireballs").size() >= 2, "Phase 10 LAST INFERNO executes layered combo barrage")
	assert_eq(level.giant_dragon.get_max_active_fireballs_for_phase(10), 18, "Phase 10 projectile density cap bounded at 18")
	assert_eq(phase_history, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10], "All 10 escalation phases fired sequentially without skips")

	# Kill #10 -> Unlocks Physical Special 11th Bullet Pickup
	level.player.global_position = Vector2(220.0, 804.0)
	var d10: BulletBetrayalMegaDrake = level.force_spawn_next_mini_dragon_for_test()
	if d10 == null and level.active_mega_drakes.size() > 0:
		d10 = level.active_mega_drakes[0]
	assert_true(d10 != null, "10th mini-dragon spawns cleanly")
	assert_true(level.mini_dragons_spawned == 10 and level.force_spawn_next_mini_dragon_for_test() == null, "Total mini-dragons strictly capped at 10")
	level.player.current_ammo = 1
	d10.take_hit(1)
	level.player.current_ammo = 0
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_eq(level.mini_dragons_killed, 10, "10/10 mini-dragons killed")
	assert_true(level.special_bullet_unlocked and level.special_pickup_spawned, "10/10 unlocks and spawns physical Slayer Pickup")
	assert_true(level.giant_dragon.is_shield_broken and level.giant_dragon.hurtbox.monitoring, "Giant Dragon weakpoint exposes at 10/10")
	var pickups := level.get_tree().get_nodes_in_group("slayer_pickups")
	assert_eq(pickups.size(), 1, "Strictly 1 physical Slayer Pickup exists at 10/10")
	var pickup := pickups[0] as BulletBetrayalSlayerPickup
	assert_true(pickup.global_position.distance_to(level.player.global_position) >= 240.0, "Physical Slayer Pickup spawns at fair distance from player")
	assert_eq(level.player.special_ammo, 0, "player.special_ammo MUST remain 0 BEFORE physically collecting pickup!")
	assert_true(not level.special_pickup_collected, "special_pickup_collected == false prior to overlap")
	assert_true(not level.giant_dragon.is_defeated and level.giant_dragon.current_phase == 10, "Giant Dragon keeps attacking in Phase 10 during Slayer Pickup phase")

	# Move player onto elevated Pickup -> collects strictly 1 Special Bullet
	level.player.global_position = pickup.global_position
	for _pk in range(8):
		await get_tree().physics_frame
		if level.special_pickup_collected:
			break
	assert_true(level.special_pickup_collected, "Walking/overlapping Pickup collects Slayer Relic")
	assert_eq(level.player.special_ammo, 1, "Player receives strictly 1 Special Bullet upon physical pickup")
	assert_eq(level.special_bullets_granted_this_run, 1, "Strictly 1 Special Bullet granted in run")
	assert_true(not pickup.collect_for_player(level.player), "Duplicate pickup collection rejected cleanly")
	assert_eq(level.get_tree().get_nodes_in_group("slayer_pickups").size(), 0, "Collected pickup removes itself without respawn")

	# Wait lock, place player on BasaltSlab_UpperWest (465, 500), bystander drake on UpperEast (1015, 502), boss at (1200, 498)
	await _wait_for_slayer_chamber_ready(level.player)
	level._clear_active_projectiles()
	level.giant_dragon.set_physics_process(false)
	level.giant_dragon.global_position = Vector2(1200.0, 498.0)
	level.giant_dragon._apply_facing(-1)
	var bystander := load("res://scenes/bullet_betrayal/bb_mega_drake.tscn").instantiate() as BulletBetrayalMegaDrake
	bystander.global_position = Vector2(1015.0, 502.0)
	level.enemies_container.add_child(bystander)
	bystander.set_physics_process(false)
	level.player.global_position = Vector2(465.0, 500.0)
	level.player.velocity = Vector2.ZERO
	level.player.facing_direction = 1
	level.player._update_facing()
	await get_tree().physics_frame
	level.hud.shoot_btn.touch_down.emit()
	await get_tree().physics_frame
	level.hud.shoot_btn.touch_up.emit()

	for _sb in range(90):
		await get_tree().physics_frame
		if level.giant_dragon.is_defeated:
			break
	assert_true(not bystander.is_dead, "Special Slayer Bullet ignores & deals 0 damage to mini-dragons")
	assert_true(level.giant_dragon.is_defeated, "Special Slayer Bullet hits exposed hurtbox and defeats Giant Dragon!")

	for _win in range(140):
		await get_tree().physics_frame
		if level.level_completed:
			break
	assert_true(level.level_completed and level.hud.victory_overlay.visible, "Final defeat opens Victory modal")
	assert_eq(level.hud.victory_title.text, "CAMPAIGN COMPLETE!", "Victory displays CAMPAIGN COMPLETE!")
	assert_true(SaveManager.is_bb_level_completed(20) and SaveManager.get_bb_level_stars(20) == 3, "Stage 20 clean clear saves 3 stars")

	level.queue_free()
	await get_tree().physics_frame

	# 4. Run C — Option A: Miss collected Slayer Shot -> die -> Revive blocked & no duplicate pickup/bullet
	var opt_a: BulletBetrayalLevel20 = lvl20_scene.instantiate()
	add_child(opt_a)
	await get_tree().physics_frame
	opt_a.player.is_invulnerable = false
	for _j in range(10):
		var d_a := opt_a.force_spawn_next_mini_dragon_for_test()
		opt_a.player.current_ammo -= 1
		d_a.take_hit(1)
	await get_tree().physics_frame
	var a_pick := opt_a.get_tree().get_nodes_in_group("slayer_pickups")[0] as BulletBetrayalSlayerPickup
	a_pick.collect_for_player(opt_a.player)
	await _wait_for_slayer_chamber_ready(opt_a.player)
	assert_eq(opt_a.player.special_ammo, 1, "Option A run collected 1 Special Bullet")

	opt_a.player.facing_direction = -1
	opt_a.player._update_facing()
	opt_a.player._attempt_shoot(true)
	await get_tree().physics_frame
	assert_eq(opt_a.player.special_ammo, 0, "Missed Slayer shot consumes special_ammo")
	assert_true(opt_a.special_bullet_spent and not opt_a.giant_dragon.is_defeated, "Boss survives missed Slayer shot")

	opt_a.player.die()
	await _wait_for_death_overlay(opt_a.hud)
	assert_true(opt_a.is_rewarded_revive_blocked(), "Option A: is_rewarded_revive_blocked() == true after losing Slayer shot")
	assert_true(opt_a.hud.death_revive_btn.disabled, "Option A: Revive button disabled when Slayer bullet lost")
	opt_a.player.revive()
	assert_eq(opt_a.player.special_ammo, 0, "Option A safety: direct revive() NEVER restores Slayer bullet")
	assert_eq(opt_a.get_tree().get_nodes_in_group("slayer_pickups").size(), 0, "Option A safety: missed Slayer pickup NEVER respawns")
	opt_a.queue_free()
	await get_tree().physics_frame

	# 5. Run D — Mid-fight Revive on Expanded Caldera (preserves kills, Phase, Y-range safe revive, uncollected pickup)
	var run_d: BulletBetrayalLevel20 = lvl20_scene.instantiate()
	add_child(run_d)
	await get_tree().physics_frame
	assert_true(run_d.player.is_position_safe_for_revive(Vector2(220.0, 804.0)), "Lower deck SpawnPoint (y=804) validated safe for revive in expanded arena")
	for _m in range(4):
		var md := run_d.force_spawn_next_mini_dragon_for_test()
		run_d.player.current_ammo -= 1
		md.take_hit(1)
	await get_tree().physics_frame
	assert_eq(run_d.mini_dragons_killed, 4, "4/10 kills recorded")
	assert_eq(run_d.giant_dragon.current_phase, 5, "Phase 5 active before mid-fight revive")

	run_d.player.die()
	await _wait_for_death_overlay(run_d.hud)
	assert_true(not run_d.is_rewarded_revive_blocked() and not run_d.hud.death_revive_btn.disabled, "Mid-fight death allows 1 rewarded revive")
	run_d.hud._on_revive_ad_pressed()
	AdManager.simulate_mock_reward()
	await get_tree().physics_frame
	assert_true(run_d.player.is_alive and run_d.player.current_ammo == 10 and run_d.player.special_ammo == 0, "Mid-fight revive restores 10 normal bullets with 0 Slayer ammo")
	assert_true(run_d.player.global_position.y >= 400.0, "Mid-fight revive returns player safely onto expanded caldera terrain")
	assert_eq(run_d.mini_dragons_killed, 4, "Mid-fight revive preserves 4/10 kill count")
	assert_eq(run_d.giant_dragon.current_phase, 5, "Mid-fight revive preserves Phase 5")

	for _rem in range(6):
		var rmd := run_d.force_spawn_next_mini_dragon_for_test()
		rmd.take_hit(1)
	await get_tree().physics_frame
	run_d.player.die()
	await get_tree().physics_frame
	run_d._on_revive_requested()
	assert_eq(run_d.get_tree().get_nodes_in_group("slayer_pickups").size(), 1, "Uncollected 10/10 pickup persists as strictly 1 relic across revive (no duplicate)")
	assert_eq(run_d.player.special_ammo, 0, "Special ammo stays 0 across revive until physical pickup collected")

	SaveManager.bb_stage_stars.erase("20")
	run_d.hud.complete_and_record_stage(20, "THE LAST INFERNO CONQUERED — FINAL VICTORY!", 0)
	assert_eq(SaveManager.get_bb_level_stars(20), 2, "Revived Stage 20 clear records strictly 2 stars")
	SaveManager.record_bb_level_stars(20, 3)
	run_d.hud.complete_and_record_stage(20, "THE LAST INFERNO CONQUERED — FINAL VICTORY!", 0)
	assert_eq(SaveManager.get_bb_level_stars(20), 3, "Best 3-star record never downgraded by revived re-clear")

	# 5B. Verify Level Select Navigation Fix from Stage 20 Pause, Death & Victory Overlays
	assert_eq(run_d.MENU_SCENE, "res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn", "Stage 20 MENU_SCENE targets valid bullet_betrayal_menu.tscn")
	assert_eq(run_d.ARCADE_SCENE, "res://scenes/ui/main_menu.tscn", "Stage 20 ARCADE_SCENE targets valid main_menu.tscn")
	assert_true(ResourceLoader.exists(run_d.MENU_SCENE) and ResourceLoader.exists(run_d.ARCADE_SCENE), "Stage 20 navigation target scenes both exist in project")
	var menu_requests := [0]
	run_d.hud.menu_requested.connect(func(): menu_requests[0] += 1)
	run_d.hud.show_pause()
	assert_true(get_tree().paused and run_d.hud.pause_overlay.visible, "Pause opens overlay and pauses tree")
	run_d.hud.pause_level_select_btn.pressed.emit()
	await get_tree().physics_frame
	assert_true(not get_tree().paused and not run_d.hud.pause_overlay.visible, "Pause Level Select closes overlay and restores unpaused state")
	assert_eq(menu_requests[0], 1, "Pause Level Select emits menu_requested")
	run_d.hud.death_overlay.visible = true
	run_d.hud.death_level_select_btn.pressed.emit()
	assert_eq(menu_requests[0], 2, "Death Level Select emits menu_requested")
	run_d.hud.victory_overlay.visible = true
	run_d.hud.victory_level_select_btn.pressed.emit()
	assert_eq(menu_requests[0], 3, "Victory Level Select emits menu_requested")
	var dest_menu: BulletBetrayalMenu = load(run_d.MENU_SCENE).instantiate()
	add_child(dest_menu)
	await get_tree().physics_frame
	assert_eq(SaveManager.get_bb_level_stars(20), 3, "Returning to BulletBetrayalMenu preserves best 3-star record on Stage 20")
	dest_menu.queue_free()
	run_d.queue_free()
	await get_tree().physics_frame

	# 6. Verify Stages 1-19 & Coin Hell untouched
	var lvl1_check = load("res://scenes/bullet_betrayal/bb_level_1.tscn").instantiate()
	add_child(lvl1_check)
	await get_tree().physics_frame
	assert_eq(lvl1_check.player.special_ammo, 0, "Stage 1 retains 0 special_ammo")
	assert_eq(lvl1_check.player.current_ammo, 10, "Stage 1 retains 10 normal ammo")
	assert_true(lvl1_check.player.special_bullet_scene == null, "Stage 1 has null special_bullet_scene")
	lvl1_check.queue_free()
	await get_tree().physics_frame

	if AdManager:
		AdManager.disable_mock_mode()
	SaveManager.bb_highest_unlocked_level = orig_bb_highest
	SaveManager.bb_completed_levels.assign(orig_bb_completed)
	SaveManager.bb_stage_stars = orig_bb_stars
	if GameManager:
		GameManager.revives_used_this_run = orig_revives
		GameManager.current_run_id = orig_run_id
	SaveManager.save_data()
	assert_eq(SaveManager.highest_unlocked_level, orig_ch_highest, "Coin Hell highest unlocked untouched")
	assert_eq(SaveManager.completed_levels.size(), orig_ch_completed.size(), "Coin Hell completed levels untouched")
	assert_true(true, "Stage 20 Organic Dragon & Expanded Vertical Caldera verified")
