class_name BulletBetrayalLevel20
extends Node2D

## Stage 20 Controller: THE LAST INFERNO — THE DRAGON THAT HUNTS YOU.
## Coordinates the persistent hunting Elder Fire Dragon, 10 mini-dragon productions,
## 1:1 per-kill fireball pattern escalation across 10 distinct phases, physical
## 11th Dragon-Slayer bullet pickup unlock & collection (Option A), vertical camera, and victory.

const STAGE_ID := 20
const TOTAL_MINI_DRAGONS := 10
const MAX_CONCURRENT_MINI_DRAGONS := 2
const FIRST_SPAWN_DELAY := 1.0
const MINI_SPAWN_INTERVAL := 3.1
const ARENA_WIDTH := 1480.0
const ARENA_HEIGHT := 920.0
const FLOOR_TOP_Y := 820.0
const VOID_KILL_Y := 940.0

const MENU_SCENE := "res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn"
const ARCADE_SCENE := "res://scenes/ui/main_menu.tscn"
const MEGA_DRAKE_SCENE: PackedScene = preload("res://scenes/bullet_betrayal/bb_mega_drake.tscn")
const SLAYER_BULLET_SCENE: PackedScene = preload("res://scenes/bullet_betrayal/bb_slayer_bullet.tscn")
const SLAYER_PICKUP_SCENE: PackedScene = preload("res://scenes/bullet_betrayal/bb_slayer_pickup.tscn")

var mini_dragons_spawned: int = 0
var mini_dragons_alive: int = 0
var mini_dragons_killed: int = 0
var current_boss_phase: int = 1
var active_mega_drakes: Array[BulletBetrayalMegaDrake] = []
var spawn_timestamps: Array[float] = []
var _counted_dead_drake_ids: Dictionary = {}

var special_pickup_spawned: bool = false
var special_pickup_collected: bool = false
var special_bullets_granted_this_run: int = 0
var special_bullet_unlocked: bool = false
var special_bullet_spent: bool = false
var boss_defeated: bool = false
var level_completed: bool = false

var _encounter_elapsed: float = 0.0
var _next_spawn_countdown: float = FIRST_SPAWN_DELAY
var _spawning_telegraph_active: bool = false
var _drake_fire_stagger_timer: float = 0.0
var _empty_ammo_warned: bool = false
var _ambient_time: float = 0.0
var _active_slayer_pickup: BulletBetrayalSlayerPickup = null
var _active_slayer_bullet: Node = null

var _boss_strip_panel: PanelContainer = null
var _boss_phase_label: Label = null
var _slayer_status_label: Label = null
var _center_alert_label: Label = null
var _banner_clear_token: int = 0

@onready var player: BulletBetrayalPlayer = $Player
@onready var hud: BulletBetrayalHUD = $HUD
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var mini_spawn_anchors: Node2D = $MiniDragonSpawns
@onready var pickup_anchors: Node2D = get_node_or_null("PickupAnchors")
@onready var pickups_container: Node2D = get_node_or_null("Pickups")
@onready var enemies_container: Node2D = $Enemies
@onready var projectiles_container: Node2D = $Projectiles
@onready var giant_dragon: BulletBetrayalGiantInfernalDragon = $GiantInfernalDragon
@onready var lava_trough_glow: ColorRect = get_node_or_null("Terrain/LavaTroughGlow")

func _ready() -> void:
	if GameManager:
		GameManager.current_level_id = STAGE_ID
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1
		GameManager.is_gameplay_active = true

	_apply_stage_audio_policy()
	_reset_encounter_state()
	_setup_giant_dragon()
	_setup_player()
	_setup_hud()
	_build_stage20_boss_overlay_ui()
	_update_boss_hud_strip()

	if get_viewport() and not get_viewport().size_changed.is_connected(_update_camera_framing):
		get_viewport().size_changed.connect(_update_camera_framing)

	_show_center_banner("STAGE 20 — THE DRAGON THAT HUNTS YOU! SLAY 10 MINI-DRAGONS!", Color(1.0, 0.72, 0.24, 1.0), 3.0)

func _exit_tree() -> void:
	if AudioManager:
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())

func _apply_stage_audio_policy() -> void:
	if AudioManager:
		AudioManager.set_stage_sfx_allowlist(
			PackedStringArray([
				"click",
				"jump",
				"land",
				"death",
				"unlock",
				"complete",
				"warning",
				"shoot",
				"enemy_hit",
				"enemy_kill",
				"ammo_pickup",
				"player_hit",
				"victory",
				"dry_fire",
				"explosion",
				"dragon_roar",
				"fireball",
			]),
			get_instance_id()
		)

func _reset_encounter_state() -> void:
	mini_dragons_spawned = 0
	mini_dragons_alive = 0
	mini_dragons_killed = 0
	current_boss_phase = 1
	active_mega_drakes.clear()
	spawn_timestamps.clear()
	_counted_dead_drake_ids.clear()
	special_pickup_spawned = false
	special_pickup_collected = false
	special_bullets_granted_this_run = 0
	special_bullet_unlocked = false
	special_bullet_spent = false
	boss_defeated = false
	level_completed = false
	_encounter_elapsed = 0.0
	_next_spawn_countdown = FIRST_SPAWN_DELAY
	_spawning_telegraph_active = false
	_drake_fire_stagger_timer = 0.0
	_empty_ammo_warned = false
	_active_slayer_pickup = null
	_active_slayer_bullet = null

func _setup_giant_dragon() -> void:
	if not giant_dragon:
		return
	giant_dragon.projectiles_parent = projectiles_container
	giant_dragon.arena_min_x = 120.0
	giant_dragon.arena_max_x = ARENA_WIDTH - 120.0
	giant_dragon.arena_min_y = 135.0
	giant_dragon.arena_max_y = FLOOR_TOP_Y - 65.0
	giant_dragon.floor_surface_y = FLOOR_TOP_Y
	giant_dragon.set_fireball_phase(1, false)
	current_boss_phase = giant_dragon.current_phase
	if not giant_dragon.boss_defeated.is_connected(_on_giant_dragon_defeated):
		giant_dragon.boss_defeated.connect(_on_giant_dragon_defeated)
	if not giant_dragon.normal_bullet_deflected.is_connected(_on_boss_deflected_normal_bullet):
		giant_dragon.normal_bullet_deflected.connect(_on_boss_deflected_normal_bullet)
	if not giant_dragon.phase_changed.is_connected(_on_boss_phase_changed):
		giant_dragon.phase_changed.connect(_on_boss_phase_changed)

func _setup_player() -> void:
	if not player:
		return
	if spawn_point:
		player.global_position = spawn_point.global_position
	player.revive_min_x = 64.0
	player.revive_max_x = ARENA_WIDTH - 64.0
	player.revive_min_y = 60.0
	player.revive_max_y = FLOOR_TOP_Y + 30.0
	player.initial_ammo = 10
	player.max_ammo = 10
	player.current_ammo = 10
	player.special_bullet_scene = SLAYER_BULLET_SCENE
	player.prioritize_special_ammo = true
	player.special_ammo = 0
	player.max_special_ammo = 1
	player.special_chamber_lock_timer = 0.0
	player.facing_direction = 1

	_update_camera_framing()
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam:
		cam.reset_smoothing()

	if not player.player_died.is_connected(_on_player_died):
		player.player_died.connect(_on_player_died)
	if player.has_signal("special_bullet_fired") and not player.special_bullet_fired.is_connected(_on_special_bullet_fired):
		player.special_bullet_fired.connect(_on_special_bullet_fired)
	if not player.dry_fire.is_connected(_on_player_dry_fire):
		player.dry_fire.connect(_on_player_dry_fire)

func _update_camera_framing() -> void:
	if not player:
		return
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if not cam:
		return
	cam.limit_left = 0
	cam.limit_right = int(ARENA_WIDTH)
	cam.limit_top = 0
	# Reserve bottom sub-floor apron (820..978) as dedicated safe control gutter so touch buttons do not hide walkable deck/platforms
	cam.limit_bottom = int(FLOOR_TOP_Y + 158.0)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.5

	var vp := get_viewport()
	var vis_size: Vector2 = vp.get_visible_rect().size if vp else Vector2(960.0, 540.0)
	if vis_size.x <= 0.0 or vis_size.y <= 0.0:
		vis_size = Vector2(960.0, 540.0)

	# Keep ~500px vertical world view across desktop, mobile & square viewports so upward platforms & aerial dragon remain clear
	var target_zoom_y: float = vis_size.y / 500.0
	var max_zoom_for_width: float = vis_size.x / 600.0
	var base_zoom: float = clampf(minf(target_zoom_y, max_zoom_for_width), 0.94, 1.60)
	cam.zoom = Vector2(base_zoom, base_zoom)

func _update_camera_lookahead(delta: float) -> void:
	if not player or not player.is_alive:
		return
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if not cam:
		return
	var desired_offset := Vector2(0.0, -34.0)
	if giant_dragon and is_instance_valid(giant_dragon) and not giant_dragon.is_defeated:
		var dx := clampf((giant_dragon.global_position.x - player.global_position.x) * 0.14, -64.0, 64.0)
		var dy := clampf((giant_dragon.global_position.y - player.global_position.y) * 0.22 - 30.0, -86.0, 32.0)
		desired_offset = Vector2(dx, dy)
	cam.offset = cam.offset.lerp(desired_offset, clampf(delta * 4.5, 0.0, 1.0))

func _setup_hud() -> void:
	if not hud:
		return
	hud.current_stage_id = STAGE_ID
	hud.stage_clear_subtitle = "THE LAST INFERNO CONQUERED — FINAL VICTORY!"
	hud.update_stage_title(STAGE_ID)
	if player:
		hud.connect_player(player)
	hud.update_targets(mini_dragons_killed, TOTAL_MINI_DRAGONS)

	if not hud.restart_requested.is_connected(_on_retry_requested):
		hud.restart_requested.connect(_on_retry_requested)
	if not hud.menu_requested.is_connected(_on_menu_requested):
		hud.menu_requested.connect(_on_menu_requested)
	if not hud.arcade_requested.is_connected(_on_arcade_requested):
		hud.arcade_requested.connect(_on_arcade_requested)
	if not hud.revive_requested.is_connected(_on_revive_requested):
		hud.revive_requested.connect(_on_revive_requested)

func _build_stage20_boss_overlay_ui() -> void:
	if not hud:
		return
	var existing_strip := hud.get_node_or_null("Stage20BossStrip") as PanelContainer
	if existing_strip:
		_boss_strip_panel = existing_strip
		_boss_phase_label = existing_strip.find_child("BossPhaseLabel", true, false) as Label
		_slayer_status_label = existing_strip.find_child("SlayerStatusLabel", true, false) as Label
		_center_alert_label = hud.get_node_or_null("Stage20Banner") as Label
		return

	_boss_strip_panel = PanelContainer.new()
	_boss_strip_panel.name = "Stage20BossStrip"
	_boss_strip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_strip_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_strip_panel.offset_left = 128.0
	_boss_strip_panel.offset_right = -128.0
	_boss_strip_panel.offset_top = 46.0
	_boss_strip_panel.offset_bottom = 78.0

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.04, 0.07, 0.88)
	sb.set_border_width_all(1)
	sb.border_color = Color(1.0, 0.42, 0.16, 0.88)
	sb.set_corner_radius_all(6)
	_boss_strip_panel.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_strip_panel.add_child(hbox)

	_boss_phase_label = Label.new()
	_boss_phase_label.name = "BossPhaseLabel"
	_boss_phase_label.add_theme_font_size_override("font_size", 12)
	_boss_phase_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.24, 1.0))
	hbox.add_child(_boss_phase_label)

	_slayer_status_label = Label.new()
	_slayer_status_label.name = "SlayerStatusLabel"
	_slayer_status_label.add_theme_font_size_override("font_size", 12)
	_slayer_status_label.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85, 1.0))
	hbox.add_child(_slayer_status_label)

	hud.add_child(_boss_strip_panel)

	_center_alert_label = Label.new()
	_center_alert_label.name = "Stage20Banner"
	_center_alert_label.visible = false
	_center_alert_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_alert_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_center_alert_label.offset_top = 80.0
	_center_alert_label.offset_bottom = 108.0
	_center_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_alert_label.add_theme_font_size_override("font_size", 15)
	_center_alert_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_center_alert_label.add_theme_constant_override("shadow_offset_x", 2)
	_center_alert_label.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(_center_alert_label)

	var overlays_node := hud.get_node_or_null("Overlays")
	if overlays_node:
		var overlay_idx := overlays_node.get_index()
		hud.move_child(_center_alert_label, overlay_idx)
		hud.move_child(_boss_strip_panel, overlay_idx)

func _physics_process(delta: float) -> void:
	_ambient_time += delta * 3.0
	if lava_trough_glow:
		var m := 0.5 + 0.5 * sin(_ambient_time)
		lava_trough_glow.color = Color(1.0, 0.34 + 0.22 * m, 0.08, 0.36 + 0.18 * m)

	if level_completed or boss_defeated:
		return

	_drake_fire_stagger_timer = maxf(0.0, _drake_fire_stagger_timer - delta)
	_prune_defeated_drakes()

	if not player or not player.is_alive:
		return

	player.global_position.x = clampf(player.global_position.x, 40.0, ARENA_WIDTH - 40.0)
	if player.global_position.y > VOID_KILL_Y:
		player.take_damage(1)
		return

	_update_camera_lookahead(delta)
	_encounter_elapsed += delta
	_process_mini_dragon_schedule(delta)
	_check_ammo_exhausted_warning()

func _prune_defeated_drakes() -> void:
	var kept: Array[BulletBetrayalMegaDrake] = []
	for d in active_mega_drakes:
		if is_instance_valid(d) and not d.is_dead:
			kept.append(d)
	active_mega_drakes = kept
	mini_dragons_alive = active_mega_drakes.size()

func _process_mini_dragon_schedule(delta: float) -> void:
	if mini_dragons_spawned >= TOTAL_MINI_DRAGONS:
		return
	if _spawning_telegraph_active:
		return
	if mini_dragons_alive >= MAX_CONCURRENT_MINI_DRAGONS:
		return

	if mini_dragons_alive == 0 and _next_spawn_countdown > 1.35:
		_next_spawn_countdown = 1.35

	_next_spawn_countdown -= delta
	if _next_spawn_countdown <= 0.0:
		_start_boss_hatchling_spawn()

func _start_boss_hatchling_spawn() -> void:
	if mini_dragons_spawned >= TOTAL_MINI_DRAGONS:
		return
	_spawning_telegraph_active = true
	var spawn_idx: int = mini_dragons_spawned
	var anchor_pos: Vector2 = _select_safe_spawn_anchor(spawn_idx)

	var telegraph := _create_spawn_rift_telegraph(anchor_pos)
	add_child(telegraph)

	var arrive_cb := func():
		if is_instance_valid(telegraph):
			telegraph.queue_free()
		_spawning_telegraph_active = false
		if is_instance_valid(self) and not level_completed and not boss_defeated and mini_dragons_spawned < TOTAL_MINI_DRAGONS:
			_spawn_mini_dragon_at(anchor_pos)

	if giant_dragon and is_instance_valid(giant_dragon) and not giant_dragon.is_defeated:
		giant_dragon.trigger_hatchling_production(anchor_pos, arrive_cb)
	else:
		get_tree().create_timer(0.42).timeout.connect(arrive_cb)

func _select_safe_spawn_anchor(spawn_idx: int) -> Vector2:
	var candidates: Array[Vector2] = []
	if mini_spawn_anchors:
		for child in mini_spawn_anchors.get_children():
			if child is Marker2D:
				candidates.append(child.global_position)
	if candidates.is_empty():
		candidates = [
			Vector2(740.0, 806.0),
			Vector2(110.0, 806.0),
			Vector2(1370.0, 806.0),
			Vector2(435.0, 654.0),
			Vector2(1045.0, 654.0),
		]

	var player_pos: Vector2 = player.global_position if player else Vector2(220.0, 804.0)
	var best_pos: Vector2 = candidates[spawn_idx % candidates.size()]
	var best_score: float = -1e9
	for i in range(candidates.size()):
		var pos: Vector2 = candidates[(spawn_idx + i) % candidates.size()]
		var dist_player: float = pos.distance_to(player_pos)
		var min_drake_dist: float = 999.0
		for d in active_mega_drakes:
			if is_instance_valid(d):
				min_drake_dist = minf(min_drake_dist, pos.distance_to(d.global_position))
		var score: float = minf(dist_player, 440.0) + minf(min_drake_dist, 340.0)
		if dist_player < 220.0:
			score -= 700.0
		if min_drake_dist < 200.0:
			score -= 450.0
		if score > best_score:
			best_score = score
			best_pos = pos
	return best_pos

func _create_spawn_rift_telegraph(pos: Vector2) -> Node2D:
	var node := Node2D.new()
	node.global_position = pos
	node.z_index = 2

	var col := ColorRect.new()
	col.offset_left = -22.0
	col.offset_top = -24.0
	col.offset_right = 22.0
	col.offset_bottom = 14.0
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.color = Color(1.0, 0.42, 0.14, 0.34)
	node.add_child(col)

	var tag := Label.new()
	tag.offset_left = -46.0
	tag.offset_top = -44.0
	tag.offset_right = 46.0
	tag.offset_bottom = -26.0
	tag.text = "HATCHING!"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 10)
	tag.add_theme_color_override("font_color", Color(1.0, 0.72, 0.24, 1.0))
	node.add_child(tag)

	var tw := node.create_tween().set_loops()
	tw.tween_property(col, "color:a", 0.62, 0.14)
	tw.tween_property(col, "color:a", 0.18, 0.14)
	return node

func _spawn_mini_dragon_at(pos: Vector2) -> BulletBetrayalMegaDrake:
	if mini_dragons_spawned >= TOTAL_MINI_DRAGONS or not MEGA_DRAKE_SCENE:
		return null
	var drake := MEGA_DRAKE_SCENE.instantiate() as BulletBetrayalMegaDrake
	var spawn_num: int = mini_dragons_spawned + 1
	drake.name = "MegaDrake_%d" % spawn_num
	drake.global_position = pos
	drake.arena_controller = self
	drake.play_ambush_sfx = false
	drake.play_hit_sfx = false
	var p_x: float = player.global_position.x if player else 220.0
	drake.initial_facing = -1 if pos.x >= p_x else 1
	if enemies_container:
		enemies_container.add_child(drake)
	else:
		add_child(drake)

	drake.eliminated.connect(_on_mini_dragon_eliminated.bind(drake))
	active_mega_drakes.append(drake)
	spawn_timestamps.append(_encounter_elapsed)
	mini_dragons_spawned += 1
	mini_dragons_alive = active_mega_drakes.size()
	_next_spawn_countdown = MINI_SPAWN_INTERVAL
	return drake

func force_spawn_next_mini_dragon_for_test() -> BulletBetrayalMegaDrake:
	if mini_dragons_spawned >= TOTAL_MINI_DRAGONS:
		return null
	var anchor := _select_safe_spawn_anchor(mini_dragons_spawned)
	return _spawn_mini_dragon_at(anchor)

func can_drake_fire_now() -> bool:
	return can_drake_start_windup(null)

func can_drake_start_windup(_drake: Node = null) -> bool:
	if _drake_fire_stagger_timer > 0.0 or boss_defeated or level_completed:
		return false
	if giant_dragon and is_instance_valid(giant_dragon) and giant_dragon.has_method("is_attack_telegraph_or_busy"):
		if bool(giant_dragon.call("is_attack_telegraph_or_busy")):
			return false
	if player and is_instance_valid(player) and _has_dense_corridor_near_player(player.global_position):
		return false
	return true

func notify_drake_windup_started(_drake: Node = null) -> void:
	_drake_fire_stagger_timer = 0.95

func notify_drake_fired() -> void:
	_drake_fire_stagger_timer = maxf(_drake_fire_stagger_timer, 0.85)

func _has_dense_corridor_near_player(player_pos: Vector2) -> bool:
	var near_count := 0
	for fb in get_tree().get_nodes_in_group("dragon_fireballs"):
		if not is_instance_valid(fb) or not (fb is Node2D):
			continue
		var pos := (fb as Node2D).global_position
		if absf(pos.x - player_pos.x) <= 260.0 and absf(pos.y - player_pos.y) <= 54.0:
			near_count += 1
			if near_count >= 2:
				return true
	return false

func _on_mini_dragon_eliminated(drake: BulletBetrayalMegaDrake) -> void:
	if level_completed or boss_defeated or not drake:
		return
	var drake_id: int = drake.get_instance_id()
	if _counted_dead_drake_ids.has(drake_id):
		return
	_counted_dead_drake_ids[drake_id] = true

	if drake in active_mega_drakes:
		active_mega_drakes.erase(drake)
	mini_dragons_killed = clampi(mini_dragons_killed + 1, 0, TOTAL_MINI_DRAGONS)
	mini_dragons_alive = active_mega_drakes.size()

	if hud:
		hud.update_targets(mini_dragons_killed, TOTAL_MINI_DRAGONS)

	if mini_dragons_killed >= TOTAL_MINI_DRAGONS:
		current_boss_phase = 10
		if giant_dragon:
			giant_dragon.break_shield_and_expose_weakpoint()
		_unlock_and_spawn_slayer_pickup()
	else:
		var next_phase: int = clampi(mini_dragons_killed + 1, 1, 10)
		current_boss_phase = next_phase
		if giant_dragon:
			giant_dragon.set_fireball_phase(next_phase, true)
			_show_center_banner(
				"PHASE %d/10: %s! (%d/%d MINI-DRAGONS)" % [next_phase, giant_dragon.current_phase_name, mini_dragons_killed, TOTAL_MINI_DRAGONS],
				Color(1.0, 0.56, 0.18, 1.0),
				2.3
			)

	_update_boss_hud_strip()

func _unlock_and_spawn_slayer_pickup() -> void:
	if special_bullet_unlocked or special_pickup_spawned or special_bullets_granted_this_run > 0:
		return
	if mini_dragons_killed < TOTAL_MINI_DRAGONS:
		return

	special_bullet_unlocked = true
	special_pickup_spawned = true

	var pickup_pos := _select_fair_pickup_anchor()
	if SLAYER_PICKUP_SCENE:
		var pickup := SLAYER_PICKUP_SCENE.instantiate() as BulletBetrayalSlayerPickup
		pickup.global_position = pickup_pos
		if pickups_container:
			pickups_container.add_child(pickup)
		else:
			add_child(pickup)
		pickup.collected.connect(_on_slayer_pickup_collected)
		_active_slayer_pickup = pickup

	if AudioManager:
		AudioManager.play_sfx("unlock")
	_update_boss_hud_strip()
	_show_center_banner("★ 10/10 SLAIN! COLLECT THE DRAGON-SLAYER RELIC!", Color(0.32, 0.96, 1.0, 1.0), 3.4)

func _select_fair_pickup_anchor() -> Vector2:
	var candidates: Array[Vector2] = []
	if pickup_anchors:
		for child in pickup_anchors.get_children():
			if child is Marker2D:
				candidates.append(child.global_position)
	if candidates.is_empty():
		candidates = [
			Vector2(740.0, 408.0),
			Vector2(465.0, 484.0),
			Vector2(1015.0, 484.0),
			Vector2(740.0, 560.0),
		]

	var player_pos: Vector2 = player.global_position if player else Vector2(220.0, 804.0)
	var boss_pos: Vector2 = giant_dragon.global_position if giant_dragon else Vector2(1140.0, 560.0)
	var best_pos: Vector2 = candidates[0]
	var best_score: float = -1e9
	for pos in candidates:
		var d_player := pos.distance_to(player_pos)
		var d_boss := pos.distance_to(boss_pos)
		var score := minf(d_player, 540.0) + minf(d_boss, 360.0) * 0.65
		if d_player < 260.0:
			score -= 800.0
		if d_boss < 160.0:
			score -= 500.0
		if score > best_score:
			best_score = score
			best_pos = pos
	return best_pos

func _on_slayer_pickup_collected(_pickup: Node) -> void:
	special_pickup_collected = true
	special_bullets_granted_this_run += 1
	_active_slayer_pickup = null
	_update_boss_hud_strip()
	_show_center_banner("★ SLAYER BULLET LOADED! SHOOT THE GIANT DRAGON!", Color(0.32, 0.96, 1.0, 1.0), 3.0)

func _check_ammo_exhausted_warning() -> void:
	if not player or special_bullet_unlocked or _empty_ammo_warned:
		return
	if player.current_ammo <= 0 and mini_dragons_killed < TOTAL_MINI_DRAGONS:
		_empty_ammo_warned = true
		_update_boss_hud_strip()
		_show_center_banner("OUT OF BULLETS BEFORE 10 KILLS! SURVIVAL LOST!", Color(1.0, 0.34, 0.24, 1.0), 3.0)

func _on_player_dry_fire() -> void:
	if not special_bullet_unlocked:
		_show_center_banner("NO AMMO — SLAYER BULLET UNLOCKS AT 10/10!", Color(1.0, 0.38, 0.24, 1.0), 1.8)

func _on_boss_deflected_normal_bullet() -> void:
	if boss_defeated:
		return
	if not special_bullet_unlocked:
		_show_center_banner("SCALES IMPERVIOUS TO NORMAL BULLETS! KILL ALL 10 MINI-DRAGONS!", Color(1.0, 0.66, 0.22, 1.0), 2.1)
	elif not special_pickup_collected:
		_show_center_banner("NORMAL BULLET DEFLECTED! COLLECT THE SLAYER RELIC FIRST!", Color(0.32, 0.96, 1.0, 1.0), 2.1)
	else:
		_show_center_banner("USE THE SLAYER BULLET TO PIERCE THE GIANT DRAGON!", Color(0.32, 0.96, 1.0, 1.0), 2.0)

func _on_boss_phase_changed(phase_num: int, _phase_name: String) -> void:
	current_boss_phase = phase_num
	_update_boss_hud_strip()

func _on_special_bullet_fired(bullet_node: Node) -> void:
	special_bullet_spent = true
	_active_slayer_bullet = bullet_node
	_update_boss_hud_strip()
	if bullet_node and is_instance_valid(bullet_node):
		bullet_node.tree_exited.connect(func():
			if is_instance_valid(self) and not boss_defeated and not level_completed:
				_update_boss_hud_strip()
				_show_center_banner("★ SLAYER SHOT MISSED! FATE SEALED!", Color(1.0, 0.32, 0.22, 1.0), 2.8)
		)

func _on_giant_dragon_defeated() -> void:
	if level_completed:
		return
	boss_defeated = true
	level_completed = true
	_active_slayer_bullet = null

	if GameManager:
		GameManager.is_gameplay_active = false
	if player:
		player.set_physics_process(false)
	_clear_active_projectiles()
	_update_boss_hud_strip()

	if AudioManager:
		AudioManager.stop_all_sfx()
	if hud:
		hud.complete_and_record_stage(STAGE_ID, "THE LAST INFERNO CONQUERED — FINAL VICTORY!", player.current_ammo if player else 0)

func _on_player_died() -> void:
	_clear_active_projectiles()
	if giant_dragon:
		giant_dragon.clear_active_attacks()
	if AudioManager:
		AudioManager.stop_all_sfx()

func is_rewarded_revive_blocked() -> bool:
	return special_bullet_spent and not boss_defeated

func _on_revive_requested() -> void:
	_clear_active_projectiles()
	if giant_dragon:
		giant_dragon.reset_for_revive()
	for d in active_mega_drakes:
		if is_instance_valid(d) and not d.is_dead:
			d.reset_for_revive()
	_apply_stage_audio_policy()
	_empty_ammo_warned = false

	if player:
		if special_bullet_spent or not special_pickup_collected:
			player.special_ammo = 0
		else:
			player.special_ammo = 1
		player.special_ammo_updated.emit(player.special_ammo, player.max_special_ammo)
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.offset = Vector2(0.0, -34.0)
			cam.reset_smoothing()

	if hud:
		hud.reset_touch_controls()
		hud.update_targets(mini_dragons_killed, TOTAL_MINI_DRAGONS)
	_update_boss_hud_strip()

func _update_boss_hud_strip() -> void:
	var p_name: String = giant_dragon.current_phase_name if giant_dragon else "INFERNO SHOT"
	if _boss_phase_label:
		_boss_phase_label.text = "PHASE %d/10: %s" % [current_boss_phase, p_name]
		_boss_phase_label.add_theme_color_override(
			"font_color",
			Color(0.32, 0.96, 1.0, 1.0) if current_boss_phase == 10 and special_bullet_unlocked else Color(1.0, 0.62, 0.24, 1.0)
		)

	if _slayer_status_label:
		if boss_defeated:
			_slayer_status_label.text = "★ BOSS VANQUISHED ★"
			_slayer_status_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55, 1.0))
		elif special_bullet_spent:
			_slayer_status_label.text = "★ SLAYER SHOT: SPENT"
			_slayer_status_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.28, 1.0))
		elif special_pickup_collected:
			_slayer_status_label.text = "★ SLAYER BULLET: LOADED (1/1)"
			_slayer_status_label.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0, 1.0))
		elif special_bullet_unlocked:
			_slayer_status_label.text = "★ RELIC SPAWNED — COLLECT IT!"
			_slayer_status_label.add_theme_color_override("font_color", Color(0.55, 0.98, 1.0, 1.0))
		else:
			_slayer_status_label.text = "SLAYER RELIC: %d/10 KILLS" % mini_dragons_killed
			_slayer_status_label.add_theme_color_override("font_color", Color(0.84, 0.84, 0.90, 1.0))

func _show_center_banner(msg: String, color: Color, duration: float = 2.4) -> void:
	if not _center_alert_label:
		return
	_banner_clear_token += 1
	var my_token := _banner_clear_token
	_center_alert_label.text = msg
	_center_alert_label.add_theme_color_override("font_color", color)
	_center_alert_label.visible = true
	get_tree().create_timer(duration).timeout.connect(func():
		if is_instance_valid(_center_alert_label) and _banner_clear_token == my_token:
			_center_alert_label.visible = false
	)

func _clear_active_projectiles() -> void:
	for grp in ["mega_fireballs", "dragon_fireballs", "player_bullets", "slayer_bullets"]:
		for p in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(p):
				if p.has_method("cleanup_immediately"):
					p.cleanup_immediately()
				else:
					p.queue_free()
	if projectiles_container:
		for p in projectiles_container.get_children():
			if is_instance_valid(p):
				if p.has_method("cleanup_immediately"):
					p.cleanup_immediately()
				else:
					p.queue_free()
	for node in get_children():
		if is_instance_valid(node) and (node is BulletBetrayalBullet or node is BulletBetrayalSlayerBullet):
			node.queue_free()

func _on_retry_requested() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1
	_clear_active_projectiles()
	if giant_dragon:
		giant_dragon.clear_active_attacks()
	if AudioManager:
		AudioManager.stop_all_sfx()
	get_tree().paused = false
	if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
		return
	get_tree().reload_current_scene()

func _on_menu_requested() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1
	_clear_active_projectiles()
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())
	get_tree().paused = false
	if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
		return
	get_tree().change_scene_to_file(MENU_SCENE)

func _on_arcade_requested() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1
	_clear_active_projectiles()
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())
	get_tree().paused = false
	if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
		return
	get_tree().change_scene_to_file(ARCADE_SCENE)
