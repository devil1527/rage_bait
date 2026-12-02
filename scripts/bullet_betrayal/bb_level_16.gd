class_name BulletBetrayalLevel16
extends Node2D

## World 4 Stage 1 (Stage 16): "Ashen Gates" — First entry into THE INFERNAL ABYSS.
## Volcanic obsidian ruins over molten lava chasms featuring:
## 1. Collapsing obsidian bridges over bubbling magma.
## 2. Embedded hellfire Scorch Runes & timed Magma Geyser vents.
## 3. Infernal Energy Gates, Pyroclast strikes, Gatehouse crusher, and double-tap Infernal Gunners.
## 4. Subtle Dragon foreshadowing (claw scars, shadowed smoke silhouette, slit eyes, distant roar).
## Mandatory Rules: 10 bullets, 10 enemies, 1-hit kills, 0 ammo pickups, locked portal until 10/10.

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
@onready var crumbling_ledges_container: Node2D = get_node_or_null("CrumblingLedges")
@onready var geysers_container: Node2D = get_node_or_null("MagmaGeysers")
@onready var runes_container: Node2D = get_node_or_null("ScorchRunes")
@onready var lasers_container: Node2D = get_node_or_null("CableLasers")
@onready var artillery_container: Node2D = get_node_or_null("ArtilleryHazards")
@onready var crushers_container: Node2D = get_node_or_null("CrusherPistons")
@onready var hanging_bars_container: Node2D = get_node_or_null("HangingBars")
@onready var dragon_eyes: Sprite2D = get_node_or_null("AbyssForeshadow/DragonEyes")
@onready var lava_glow_strip: ColorRect = get_node_or_null("MoltenPitFloor/LavaSurfaceGlow")

var _enemies_eliminated: int = 0
var _is_completed: bool = false
var _ambient_time: float = 0.0
var _sanctum_awakened: bool = false
var _alert_tween: Tween = null
var _tremor_time: float = 0.0

func _ready() -> void:
	if GameManager:
		GameManager.is_gameplay_active = true
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1

	if hud and player:
		hud.current_stage_id = 16
		hud.stage_clear_subtitle = "ASHEN GATES BREACHED"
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

	if ambushes_container:
		var sanctum_trig := ambushes_container.get_node_or_null("AmbushTrigger_AshenSanctum")
		if sanctum_trig and sanctum_trig is Area2D:
			sanctum_trig.body_entered.connect(_on_sanctum_entered)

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
	cam.limit_right = 2920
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

func _on_sanctum_entered(body: Node2D) -> void:
	if _sanctum_awakened:
		return
	if body and (body is BulletBetrayalPlayer or body.is_in_group("player")):
		_sanctum_awakened = true
		call_deferred("_trigger_dragon_omen")

func _trigger_dragon_omen() -> void:
	_tremor_time = 0.55
	if AudioManager:
		AudioManager.play_sfx("dragon_roar")
	_show_alert_banner("⚠ AN ANCIENT SHADOW STIRS IN THE ASHES ⚠", Color(1.0, 0.36, 0.20, 1.0), 2.1)

func _process(delta: float) -> void:
	_ambient_time += delta
	if lava_glow_strip:
		lava_glow_strip.color = Color(0.95, 0.24, 0.06, 0.28 + 0.12 * sin(_ambient_time * 2.4))
	if dragon_eyes:
		var base_a := 0.52 if _sanctum_awakened else 0.22
		var amp := 0.22 if _sanctum_awakened else 0.10
		dragon_eyes.modulate.a = base_a + amp * sin(_ambient_time * 1.4)
	if player:
		var cam: Camera2D = player.get_node_or_null("Camera2D")
		if cam:
			if _tremor_time > 0.0:
				_tremor_time = maxf(0.0, _tremor_time - delta)
				cam.offset = Vector2(sin(_ambient_time * 52.0) * 2.4, cos(_ambient_time * 47.0) * 1.8)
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
		hud.complete_and_record_stage(16, "ASHEN GATES BREACHED", player.current_ammo if player else 0)
	else:
		var earned_stars: int = 2 if (GameManager and GameManager.revives_used_this_run > 0) else 3
		if SaveManager:
			SaveManager.complete_bb_level(16, earned_stars)
		if AudioManager:
			AudioManager.play_sfx("complete")

func _reset_hazards_safely() -> void:
	for container in [crumbling_ledges_container, geysers_container, runes_container, lasers_container, artillery_container, crushers_container]:
		if not container:
			continue
		for node in container.get_children():
			if node and is_instance_valid(node) and node.has_method("reset"):
				node.call("reset")

func _on_player_revived() -> void:
	_reset_hazards_safely()
	if player:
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
