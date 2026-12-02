class_name BulletBetrayalLevel15
extends Node2D

## World 3 Level 5 (Stage 15): "Summit Fortress" — World 3 Finale for Bullet Betrayal.
## Combines all World 3 mechanics at maximum fair difficulty:
## 1. Wind-lashed staggered iced granite ledges over lethal summit drops.
## 2. Fast icy sky-chasm cable shuttle beneath laser sweep, overhead hanging rail, cryo pit, and cannon fire.
## 3. Razor Ascent steep precision climb under bisecting lasers, mortar strikes, icicles, and gatehouse crusher.
## 4. Multi-phase Summit Citadel Core finale (Phases I -> II -> III -> Shutdown at 10/10 kills).
## Mandatory Rules: 10 starting bullets, 10 required enemies, 1-hit enemy kills,
## 0 ammo pickups, locked extraction beacon requiring 10 kills, safe-position revive.

const MENU_SCENE: String = "res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn"
const ARCADE_SCENE: String = "res://scenes/ui/main_menu.tscn"
const TOTAL_REQUIRED_ENEMIES: int = 10

@onready var player: BulletBetrayalPlayer = $Player
@onready var hud: BulletBetrayalHUD = $HUD
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var extraction_beacon: BulletBetrayalExtractionBeacon = $ExtractionBeacon
@onready var intro_banner: Control = get_node_or_null("HUD/IntroBanner")
@onready var alert_banner: Label = get_node_or_null("HUD/AlertBanner")
@onready var enemies_container: Node2D = $Enemies
@onready var ambushes_container: Node2D = get_node_or_null("Ambushes")
@onready var ice_patches_container: Node2D = get_node_or_null("IcePatches")
@onready var cable_cars_container: Node2D = get_node_or_null("CableCars")
@onready var lasers_container: Node2D = get_node_or_null("CableLasers")
@onready var gales_container: Node2D = get_node_or_null("AlpineGales")
@onready var artillery_container: Node2D = get_node_or_null("ArtilleryHazards")
@onready var crushers_container: Node2D = get_node_or_null("CrusherPistons")
@onready var cryo_vents_container: Node2D = get_node_or_null("CryoVents")
@onready var icicles_container: Node2D = get_node_or_null("Icicles")
@onready var hanging_bars_container: Node2D = get_node_or_null("HangingBars")
@onready var summit_core: BulletBetrayalSummitCore = get_node_or_null("SummitCore")
@onready var searchlight_beam_1: Polygon2D = get_node_or_null("BackdropSearchlights/Beam1")
@onready var searchlight_beam_2: Polygon2D = get_node_or_null("BackdropSearchlights/Beam2")

var _enemies_eliminated: int = 0
var _is_completed: bool = false
var _sweep_time: float = 0.0
var _alert_tween: Tween = null

func _ready() -> void:
	if GameManager:
		GameManager.is_gameplay_active = true
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1

	if hud and player:
		hud.current_stage_id = 15
		hud.stage_clear_subtitle = "SUMMIT FORTRESS CONQUERED"
		hud.update_stage_title(15)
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

	if summit_core:
		if not summit_core.phase_changed.is_connected(_on_summit_core_phase_changed):
			summit_core.phase_changed.connect(_on_summit_core_phase_changed)
		summit_core.apply_kill_count(_enemies_eliminated)

	if ambushes_container:
		var phase2_trig := ambushes_container.get_node_or_null("AmbushTrigger_CitadelPhase2")
		if phase2_trig and phase2_trig is Area2D:
			phase2_trig.body_entered.connect(_on_citadel_phase2_entered)

	if alert_banner:
		alert_banner.visible = false

	_setup_enemy_signals()
	_animate_intro_banner()

func _update_camera_framing() -> void:
	if not player:
		return
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if not cam:
		return
	cam.limit_left = 0
	cam.limit_right = 2905
	cam.limit_top = 80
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

func _show_alert_banner(msg: String, tint: Color, hold_sec: float = 1.8) -> void:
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
	_alert_tween.tween_property(alert_banner, "modulate:a", 0.0, 0.35)
	_alert_tween.tween_callback(func(): if is_instance_valid(alert_banner): alert_banner.visible = false)

func _on_citadel_phase2_entered(body: Node2D) -> void:
	if body and (body is BulletBetrayalPlayer or body.is_in_group("player")):
		if summit_core:
			summit_core.call_deferred("force_phase_2")

func _on_summit_core_phase_changed(new_phase: int) -> void:
	match new_phase:
		BulletBetrayalSummitCore.Phase.PHASE_2:
			_show_alert_banner("⚠ CITADEL PHASE II — OVERRIDE ACTIVE ⚠", Color(1.0, 0.72, 0.22, 1.0), 1.8)
		BulletBetrayalSummitCore.Phase.PHASE_3:
			_show_alert_banner("⚠ FINAL PROTOCOL — ELIMINATE SUMMIT COMMANDER ⚠", Color(1.0, 0.28, 0.34, 1.0), 2.0)
		BulletBetrayalSummitCore.Phase.SHUTDOWN:
			_show_alert_banner("CITADEL CORE OFFLINE — EXTRACTION OPEN", Color(0.24, 1.0, 0.55, 1.0), 2.2)

func _process(delta: float) -> void:
	_sweep_time += delta
	if searchlight_beam_1:
		searchlight_beam_1.rotation = deg_to_rad(sin(_sweep_time * 0.75) * 15.0)
	if searchlight_beam_2:
		searchlight_beam_2.rotation = deg_to_rad(sin(_sweep_time * 0.64 + 1.1) * 16.0)

func _physics_process(_delta: float) -> void:
	if player and player.is_alive and player.global_position.y > 520.0:
		player.die()

func _on_enemy_eliminated() -> void:
	_enemies_eliminated += 1
	if hud:
		hud.update_targets(_enemies_eliminated, TOTAL_REQUIRED_ENEMIES)
	if extraction_beacon:
		extraction_beacon.update_target_progress(_enemies_eliminated, TOTAL_REQUIRED_ENEMIES)
	if summit_core:
		summit_core.apply_kill_count(_enemies_eliminated)

func _on_extraction_reached() -> void:
	if _is_completed or _enemies_eliminated < TOTAL_REQUIRED_ENEMIES:
		return
	_is_completed = true

	if player:
		player.input_disabled = true
		player.velocity = Vector2.ZERO
		player.external_wind_velocity = 0.0

	if hud:
		hud.complete_and_record_stage(15, "SUMMIT FORTRESS CONQUERED", player.current_ammo if player else 0)
	else:
		var earned_stars: int = 2 if (GameManager and GameManager.revives_used_this_run > 0) else 3
		if SaveManager:
			SaveManager.complete_bb_level(15, earned_stars)
		if AudioManager:
			AudioManager.play_sfx("complete")

func _on_player_revived() -> void:
	if player:
		player.clear_ice_surfaces()
		player.external_wind_velocity = 0.0
		var safe_pos: Vector2 = player.get_safe_revive_position()
		player.global_position = safe_pos
		player.velocity = Vector2.ZERO
		var cam: Camera2D = player.get_node_or_null("Camera2D")
		if cam:
			cam.reset_smoothing()
	if hud:
		hud.update_targets(_enemies_eliminated, TOTAL_REQUIRED_ENEMIES)

func restart_level() -> void:
	if hud:
		hud.reset_touch_controls()
	get_tree().paused = false
	get_tree().reload_current_scene()

func return_to_menu() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	if hud:
		hud.reset_touch_controls()
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)

func _on_arcade_requested() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	if hud:
		hud.reset_touch_controls()
	get_tree().paused = false
	get_tree().change_scene_to_file(ARCADE_SCENE)
