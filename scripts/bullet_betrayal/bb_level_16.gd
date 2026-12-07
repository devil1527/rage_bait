class_name BulletBetrayalLevel16
extends Node2D

## World 4 Stage 1 (Stage 16): "Ashen Gates — Dragon Infestation"
## Four distinct organic dragon-lair zones across 3840px:
## 1. DRAGON NEST       — Fire Drakes & Boiling Lava Pools over sunken nest stones.
## 2. TEETH CORRIDOR    — Staggered floor/ceiling Dragon Teeth & jaw-choke timing.
## 3. THE ROARING PATH  — Twin Dragon Roar pulses fracturing sequential bone slabs across the abyss.
## 4. DRAGON'S DEN      — Converging Claw Strikes, Upper Jaw gallery, Boiling Cauldron, & Abyss Matriarch.
## Mandatory Rules Preserved: 10 Fire Drakes (1-bullet kill each), 10 starting bullets,
## 0 ammo pickups, 1-hit player death, rewarded 1-revive (2★ vs 3★ clean), beacon locked until 10/10.

const MENU_SCENE: String = "res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn"
const ARCADE_SCENE: String = "res://scenes/ui/main_menu.tscn"
const TOTAL_REQUIRED_ENEMIES: int = 10
const STAGE_REVIVE_MIN_X: float = 50.0
const STAGE_REVIVE_MAX_X: float = 3780.0
const STAGE_SFX_PALETTE: PackedStringArray = ["shoot", "fireball", "dragon_roar", "jump"]

@onready var player: BulletBetrayalPlayer = $Player
@onready var hud: BulletBetrayalHUD = $HUD
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var extraction_beacon: BulletBetrayalExtractionBeacon = $ExtractionBeacon
@onready var intro_banner: Control = get_node_or_null("HUD/IntroBanner")
@onready var alert_banner: Label = get_node_or_null("HUD/AlertBanner")
@onready var enemies_container: Node2D = $Enemies
@onready var ambushes_container: Node2D = get_node_or_null("Ambushes")
@onready var boiling_pools_container: Node2D = get_node_or_null("BoilingPools")
@onready var dragon_teeth_container: Node2D = get_node_or_null("DragonTeeth")
@onready var roar_slabs_container: Node2D = get_node_or_null("RoarSlabs")
@onready var claw_strikes_container: Node2D = get_node_or_null("DragonClawStrikes")
@onready var dragon_eyes: Sprite2D = get_node_or_null("AbyssForeshadow/DragonEyes")
@onready var roar_silhouette: Sprite2D = get_node_or_null("AbyssForeshadow/RoarSilhouette")
@onready var lava_glow_strip: ColorRect = get_node_or_null("MoltenPitFloor/LavaSurfaceGlow")

var _enemies_eliminated: int = 0
var _is_completed: bool = false
var _ambient_time: float = 0.0
var _sanctum_awakened: bool = false
var _alert_tween: Tween = null
var _tremor_time: float = 0.0
var _roar_flash_alpha: float = 0.0
var _roar_pulse_count: int = 0

func _ready() -> void:
	if GameManager:
		GameManager.is_gameplay_active = true
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1

	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.set_stage_sfx_allowlist(STAGE_SFX_PALETTE, get_instance_id())

	if player:
		player.revive_min_x = STAGE_REVIVE_MIN_X
		player.revive_max_x = STAGE_REVIVE_MAX_X
		if not player.player_died.is_connected(_on_player_died):
			player.player_died.connect(_on_player_died)

	if hud and player:
		hud.current_stage_id = 16
		hud.stage_clear_subtitle = "ASHEN GATES CLEARED"
		hud.update_stage_title(16)
		hud.connect_player(player)
		hud.restart_requested.connect(restart_level)
		hud.menu_requested.connect(return_to_menu)
		hud.arcade_requested.connect(_on_arcade_requested)
		hud.revive_requested.connect(_on_player_revived)
		hud.update_targets(_enemies_eliminated, TOTAL_REQUIRED_ENEMIES)

	_update_camera_framing()
	if get_viewport() and not get_viewport().size_changed.is_connected(_update_camera_framing):
		get_viewport().size_changed.connect(_update_camera_framing)
	if player:
		var cam: Camera2D = player.get_node_or_null("Camera2D")
		if cam:
			cam.reset_smoothing()

	if extraction_beacon:
		extraction_beacon.required_enemies = TOTAL_REQUIRED_ENEMIES
		extraction_beacon.update_target_progress(_enemies_eliminated, TOTAL_REQUIRED_ENEMIES)
		extraction_beacon.extraction_reached.connect(_on_extraction_reached)

	_connect_lair_triggers()

	if alert_banner:
		alert_banner.visible = false

	_setup_enemy_signals()
	_animate_intro_banner()

func _connect_lair_triggers() -> void:
	if not ambushes_container:
		return
	var roar_trig_west := ambushes_container.get_node_or_null("RoarTrigger_West")
	if roar_trig_west and roar_trig_west is Area2D and not roar_trig_west.body_entered.is_connected(_on_roar_pulse_west_entered):
		roar_trig_west.body_entered.connect(_on_roar_pulse_west_entered)
	var roar_trig_spur := ambushes_container.get_node_or_null("RoarTrigger_Spur")
	if roar_trig_spur and roar_trig_spur is Area2D and not roar_trig_spur.body_entered.is_connected(_on_roar_pulse_spur_entered):
		roar_trig_spur.body_entered.connect(_on_roar_pulse_spur_entered)
	var den_trig := ambushes_container.get_node_or_null("AmbushTrigger_DenAltar")
	if den_trig and den_trig is Area2D and not den_trig.body_entered.is_connected(_on_den_altar_entered):
		den_trig.body_entered.connect(_on_den_altar_entered)

func _update_camera_framing() -> void:
	if not player:
		return
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if not cam:
		return
	cam.limit_left = 0
	cam.limit_right = 3840
	cam.limit_top = 40
	cam.limit_bottom = 508

	var vp := get_viewport()
	var vis_size: Vector2 = vp.get_visible_rect().size if vp else Vector2(960.0, 540.0)
	if vis_size.x <= 0.0 or vis_size.y <= 0.0:
		vis_size = Vector2(960.0, 540.0)

	var target_vis_height: float = 360.0
	var base_zoom: float = clampf(vis_size.y / target_vis_height, 1.30, 1.60)
	var max_horz_zoom: float = vis_size.x / 640.0
	var final_zoom: float = clampf(minf(base_zoom, max_horz_zoom), 1.20, 1.60)
	cam.zoom = Vector2(final_zoom, final_zoom)

func _exit_tree() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())

func _on_player_died() -> void:
	_tremor_time = 0.0
	if AudioManager:
		AudioManager.stop_all_sfx()

func _setup_enemy_signals() -> void:
	if not enemies_container:
		return
	for enemy in enemies_container.get_children():
		if enemy is BulletBetrayalEnemySoldier:
			if not enemy.eliminated.is_connected(_on_enemy_eliminated):
				enemy.eliminated.connect(_on_enemy_eliminated)

func _animate_intro_banner() -> void:
	if not intro_banner:
		return
	intro_banner.visible = true
	intro_banner.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(intro_banner, "modulate:a", 1.0, 0.4)
	tween.tween_interval(2.0)
	tween.tween_property(intro_banner, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): if is_instance_valid(intro_banner): intro_banner.visible = false)

func _show_alert_banner(msg: String, tint: Color, hold_sec: float = 1.9) -> void:
	if not alert_banner:
		return
	if _alert_tween and _alert_tween.is_valid():
		_alert_tween.kill()
	alert_banner.text = msg
	alert_banner.modulate = Color(tint.r, tint.g, tint.b, 0.0)
	alert_banner.visible = true
	_alert_tween = create_tween()
	_alert_tween.tween_property(alert_banner, "modulate:a", 1.0, 0.16)
	_alert_tween.tween_interval(hold_sec)
	_alert_tween.tween_property(alert_banner, "modulate:a", 0.0, 0.4)
	_alert_tween.tween_callback(func(): if is_instance_valid(alert_banner): alert_banner.visible = false)

func _on_roar_pulse_west_entered(body: Node2D) -> void:
	if body and (body is BulletBetrayalPlayer or body.is_in_group("player")):
		trigger_roar_pulse(1)

func _on_roar_pulse_spur_entered(body: Node2D) -> void:
	if body and (body is BulletBetrayalPlayer or body.is_in_group("player")):
		trigger_roar_pulse(2)

## Independently triggers Roar Pulse 1 (RoarSlab_1 & RoarSlab_2) or
## Roar Pulse 2 (RoarSlab_3 & RoarSlab_4). Only triggers when target slabs are INTACT.
func trigger_roar_pulse(wave_id: int) -> bool:
	if not roar_slabs_container:
		return false
	var slab_specs: Array = []
	if wave_id == 1:
		slab_specs = [
			["RoarSlab_1", 1.70, 0.78],
			["RoarSlab_2", 2.75, 0.85],
		]
	else:
		slab_specs = [
			["RoarSlab_3", 1.70, 0.78],
			["RoarSlab_4", 2.75, 0.85],
		]

	# Require both slabs intact before firing a fresh roar wave so continuous re-entries don't desync
	for spec in slab_specs:
		var node := roar_slabs_container.get_node_or_null(spec[0]) as BulletBetrayalRoarSlab
		if not node or not node.active or node.state != BulletBetrayalRoarSlab.State.INTACT:
			return false

	for spec in slab_specs:
		var slab := roar_slabs_container.get_node_or_null(spec[0]) as BulletBetrayalRoarSlab
		if slab:
			slab.trigger_roar_wave(float(spec[1]), float(spec[2]))

	_roar_pulse_count += 1
	_tremor_time = 0.60
	_roar_flash_alpha = 0.82
	if AudioManager:
		AudioManager.play_sfx("dragon_roar")
	var banner_msg := "⚠ THE ABYSS ROARS — CROSS BEFORE IT SHATTERS! ⚠" if wave_id == 1 else "⚠ SECOND ROAR — SPRINT TO THE SANCTUARY! ⚠"
	_show_alert_banner(banner_msg, Color(1.0, 0.42, 0.16, 1.0), 1.85)
	return true

func _on_den_altar_entered(body: Node2D) -> void:
	if _sanctum_awakened:
		return
	if body and (body is BulletBetrayalPlayer or body.is_in_group("player")):
		_sanctum_awakened = true
		call_deferred("_trigger_den_omen")

func _trigger_den_omen() -> void:
	_tremor_time = 0.52
	_show_alert_banner("⚠ ENTERING THE DRAGON'S DEN ⚠", Color(1.0, 0.34, 0.18, 1.0), 2.0)

func _process(delta: float) -> void:
	_ambient_time += delta
	if lava_glow_strip:
		lava_glow_strip.color = Color(0.95, 0.24, 0.06, 0.28 + 0.12 * sin(_ambient_time * 2.4))
	if dragon_eyes:
		var base_a := 0.56 if _sanctum_awakened else 0.24
		var amp := 0.22 if _sanctum_awakened else 0.10
		dragon_eyes.modulate.a = base_a + amp * sin(_ambient_time * 1.4)
	if roar_silhouette:
		_roar_flash_alpha = maxf(0.14, _roar_flash_alpha - delta * 0.28)
		roar_silhouette.modulate.a = _roar_flash_alpha + 0.06 * sin(_ambient_time * 1.6)
	if player:
		var cam: Camera2D = player.get_node_or_null("Camera2D")
		if cam:
			if _tremor_time > 0.0:
				_tremor_time = maxf(0.0, _tremor_time - delta)
				cam.offset = Vector2(sin(_ambient_time * 52.0) * 2.5, cos(_ambient_time * 47.0) * 1.9)
			elif cam.offset != Vector2.ZERO:
				cam.offset = Vector2.ZERO

func _physics_process(_delta: float) -> void:
	if player and player.is_alive and player.global_position.y > 495.0:
		player.die()

func _on_enemy_eliminated() -> void:
	_enemies_eliminated += 1
	if hud:
		hud.update_targets(_enemies_eliminated, TOTAL_REQUIRED_ENEMIES)
	if extraction_beacon:
		extraction_beacon.update_target_progress(_enemies_eliminated, TOTAL_REQUIRED_ENEMIES)

func _on_extraction_reached() -> void:
	if _is_completed or _enemies_eliminated < TOTAL_REQUIRED_ENEMIES:
		return
	_is_completed = true

	if player:
		player.input_disabled = true
		player.velocity = Vector2.ZERO
		player.external_wind_velocity = 0.0

	if hud:
		hud.complete_and_record_stage(16, "ASHEN GATES CLEARED", player.current_ammo if player else 0)
	else:
		var earned_stars: int = 2 if (GameManager and GameManager.revives_used_this_run > 0) else 3
		if SaveManager:
			SaveManager.complete_bb_level(16, earned_stars)
		if AudioManager:
			AudioManager.play_sfx("complete")

func _reset_hazards_safely() -> void:
	var tree := get_tree()
	if tree:
		for fb in tree.get_nodes_in_group("dragon_fireballs"):
			if fb and is_instance_valid(fb):
				if fb.has_method("cleanup_immediately"):
					fb.call("cleanup_immediately")
				else:
					fb.queue_free()
	for container in [boiling_pools_container, dragon_teeth_container, roar_slabs_container, claw_strikes_container]:
		if not container:
			continue
		for node in container.get_children():
			if node and is_instance_valid(node) and node.has_method("reset"):
				node.call("reset")
	if enemies_container:
		for enemy in enemies_container.get_children():
			if enemy and is_instance_valid(enemy) and "is_dead" in enemy and not enemy.is_dead:
				if enemy.has_method("extinguish_and_cool_down"):
					enemy.call("extinguish_and_cool_down")

func _on_player_revived() -> void:
	if AudioManager:
		AudioManager.stop_all_sfx()
	_reset_hazards_safely()
	if player:
		player.revive_min_x = STAGE_REVIVE_MIN_X
		player.revive_max_x = STAGE_REVIVE_MAX_X
		player.clear_ice_surfaces()
		player.external_wind_velocity = 0.0
		var safe_pos: Vector2 = player.get_safe_revive_position()
		player.global_position = safe_pos
		player.velocity = Vector2.ZERO
		var cam: Camera2D = player.get_node_or_null("Camera2D")
		if cam:
			cam.offset = Vector2.ZERO
			cam.reset_smoothing()
	if hud:
		hud.update_targets(_enemies_eliminated, TOTAL_REQUIRED_ENEMIES)

func restart_level() -> void:
	if AudioManager:
		AudioManager.stop_all_sfx()
	if hud:
		hud.reset_touch_controls()
	get_tree().paused = false
	get_tree().reload_current_scene()

func return_to_menu() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())
	if hud:
		hud.reset_touch_controls()
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)

func _on_arcade_requested() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())
	if hud:
		hud.reset_touch_controls()
	get_tree().paused = false
	get_tree().change_scene_to_file(ARCADE_SCENE)
