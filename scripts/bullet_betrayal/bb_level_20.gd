class_name BulletBetrayalLevel20
extends Node2D

## Bullet Betrayal — Stage 20: THE LAST INFERNO (World 4-5 — Campaign Finale)
## "Obsidian Caldera Sanctum"
## Mandatory Rules Enforced:
## - Phase 1: 10 Mega-Drakes (~5x size) spawn 1 at a time (~0.8s first, ~6.0s interval, max 2 active),
##   each strictly 1-hit killable by normal bullets.
## - Player starts with exactly 10 normal bullets; NO ammo pickups; NO ExtractionBeacon.
## - Special 11th Slayer Bullet granted STRICTLY once per run at 10/10 mini-dragon kills,
##   with 0.55s anti-misfire chambering lock & fresh-tap requirement.
## - Reaching 0 normal bullets before 10/10 kills NEVER grants the Slayer Bullet (player dies).
## - Option A Approved: Once the 10/10 Special Bullet is granted/spent, a rewarded revive
##   NEVER duplicates, replenishes, or rechambers another special bullet.
## - Slayer Bullet damages ONLY the Giant Final Dragon; normal bullets deal 0 damage to it.
## - Giant Final Dragon defeat triggers dramatic collapse animation + Campaign Complete modal.

const STAGE_ID: int = 20
const TOTAL_MINI_DRAGONS: int = 10
const FIRST_SPAWN_DELAY: float = 0.8
const SPAWN_INTERVAL: float = 6.0
const MAX_CONCURRENT_MINI_DRAGONS: int = 2
const SPECIAL_CHAMBER_LOCK_SECONDS: float = 0.55
const ARENA_WIDTH: float = 1360.0
const VOID_KILL_Y: float = 520.0
const SPAWN_TELEGRAPH_SECONDS: float = 0.85

const MENU_SCENE: String = "res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn"
const ARCADE_SCENE: String = "res://scenes/ui/main_menu.tscn"
const MEGA_DRAKE_SCENE: PackedScene = preload("res://scenes/bullet_betrayal/bb_mega_drake.tscn")
const SLAYER_BULLET_SCENE: PackedScene = preload("res://scenes/bullet_betrayal/bb_slayer_bullet.tscn")

const STAGE_SFX_PALETTE: Array[String] = [
	"jump", "shoot", "dry_fire", "fireball", "dragon_roar",
	"unlock", "explosion", "enemy_kill", "player_hit", "death",
	"complete", "victory", "click", "warning"
]

var mini_dragons_spawned: int = 0
var mini_dragons_alive: int = 0
var mini_dragons_killed: int = 0
var active_mega_drakes: Array[BulletBetrayalMegaDrake] = []
var spawn_timestamps: Array[float] = []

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

var _boss_strip_panel: PanelContainer = null
var _boss_phase_label: Label = null
var _slayer_status_label: Label = null
var _center_alert_label: Label = null

@onready var player: BulletBetrayalPlayer = $Player
@onready var hud: BulletBetrayalHUD = $HUD
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var enemies_container: Node2D = $Enemies
@onready var mini_spawn_anchors: Node2D = $MiniDragonSpawns
@onready var projectiles_container: Node2D = $Projectiles
@onready var giant_dragon: BulletBetrayalGiantDragon = $GiantInfernalDragon
@onready var magma_chasm_glow: ColorRect = get_node_or_null("Terrain/MagmaChasmGlow")

func _ready() -> void:
	if GameManager:
		GameManager.current_level_id = STAGE_ID
		GameManager.is_gameplay_active = true
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1

	_apply_stage_audio_policy()
	_reset_encounter_counters()
	_setup_giant_dragon()
	_setup_player()
	_setup_hud()
	_build_stage20_boss_overlay_ui()
	_update_boss_hud_strip()
	_show_banner("OBSIDIAN CALDERA — SLAUGHTER 10 MEGA-DRAKES!", Color(1.0, 0.72, 0.24, 1.0), 2.1)

func _exit_tree() -> void:
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())

func _apply_stage_audio_policy() -> void:
	if not AudioManager:
		return
	AudioManager.stop_all_sfx()
	AudioManager.set_stage_sfx_allowlist(PackedStringArray(STAGE_SFX_PALETTE), get_instance_id())

func _reset_encounter_counters() -> void:
	mini_dragons_spawned = 0
	mini_dragons_alive = 0
	mini_dragons_killed = 0
	active_mega_drakes.clear()
	spawn_timestamps.clear()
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

func _setup_giant_dragon() -> void:
	if not giant_dragon:
		return
	if not giant_dragon.boss_defeated.is_connected(_on_giant_dragon_defeated):
		giant_dragon.boss_defeated.connect(_on_giant_dragon_defeated)
	if not giant_dragon.normal_bullet_deflected.is_connected(_on_boss_deflected_normal_bullet):
		giant_dragon.normal_bullet_deflected.connect(_on_boss_deflected_normal_bullet)
	if not giant_dragon.attack_telegraph_started.is_connected(_on_boss_attack_telegraph):
		giant_dragon.attack_telegraph_started.connect(_on_boss_attack_telegraph)

func _setup_player() -> void:
	if not player:
		return
	if spawn_point:
		player.global_position = spawn_point.global_position
	player.revive_min_x = 56.0
	player.revive_max_x = 910.0
	player.initial_ammo = 10
	player.max_ammo = 10
	player.current_ammo = 10
	player.special_bullet_scene = SLAYER_BULLET_SCENE
	player.prioritize_special_ammo = true
	player.special_ammo = 0
	player.max_special_ammo = 1
	player.special_chamber_lock_timer = 0.0
	player.facing_direction = 1

	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam:
		cam.limit_left = 0
		cam.limit_right = int(ARENA_WIDTH)
		cam.limit_top = 32
		cam.limit_bottom = 528
		var vp := get_viewport()
		var vis_size: Vector2 = vp.get_visible_rect().size if vp else Vector2(960.0, 540.0)
		var base_zoom: float = clampf(vis_size.y / 440.0, 1.0, 1.32)
		cam.zoom = Vector2(base_zoom, base_zoom)

	if not player.player_died.is_connected(_on_player_died):
		player.player_died.connect(_on_player_died)
	if player.has_signal("special_bullet_fired") and not player.special_bullet_fired.is_connected(_on_special_bullet_fired):
		player.special_bullet_fired.connect(_on_special_bullet_fired)
	if not player.dry_fire.is_connected(_on_player_dry_fire):
		player.dry_fire.connect(_on_player_dry_fire)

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
	if hud.get_node_or_null("Stage20BossStrip"):
		_boss_strip_panel = hud.get_node_or_null("Stage20BossStrip") as PanelContainer
		return

	_boss_strip_panel = PanelContainer.new()
	_boss_strip_panel.name = "Stage20BossStrip"
	_boss_strip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_strip_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_strip_panel.offset_left = 136.0
	_boss_strip_panel.offset_right = -136.0
	_boss_strip_panel.offset_top = 46.0
	_boss_strip_panel.offset_bottom = 78.0

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.04, 0.07, 0.86)
	sb.set_border_width_all(1)
	sb.border_color = Color(1.0, 0.42, 0.16, 0.85)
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
	_center_alert_label.offset_top = 78.0
	_center_alert_label.offset_bottom = 104.0
	_center_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_alert_label.add_theme_font_size_override("font_size", 15)
	_center_alert_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_center_alert_label.add_theme_constant_override("shadow_offset_x", 2)
	_center_alert_label.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(_center_alert_label)

func _physics_process(delta: float) -> void:
	_ambient_time += delta * 3.0
	if magma_chasm_glow:
		var m := 0.5 + 0.5 * sin(_ambient_time)
		magma_chasm_glow.color = Color(1.0, 0.34 + 0.22 * m, 0.08, 0.52 + 0.22 * m)

	if level_completed or boss_defeated:
		return

	_drake_fire_stagger_timer = maxf(0.0, _drake_fire_stagger_timer - delta)
	_prune_defeated_drakes()

	if not player or not player.is_alive:
		return

	player.global_position.x = clampf(player.global_position.x, 38.0, 1320.0)
	if player.global_position.y > VOID_KILL_Y:
		player.take_damage(1)
		return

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

	_next_spawn_countdown -= delta
	if _next_spawn_countdown <= 0.0:
		_start_telegraphed_mini_spawn()

func _start_telegraphed_mini_spawn() -> void:
	if mini_dragons_spawned >= TOTAL_MINI_DRAGONS:
		return
	_spawning_telegraph_active = true
	var spawn_idx: int = mini_dragons_spawned
	var anchor_pos: Vector2 = _select_safe_spawn_anchor(spawn_idx)

	# Visual fiery rift telegraph before materializing the Mega-Drake
	var telegraph := _create_spawn_rift_telegraph(anchor_pos)
	add_child(telegraph)
	get_tree().create_timer(SPAWN_TELEGRAPH_SECONDS).timeout.connect(func():
		if is_instance_valid(telegraph):
			telegraph.queue_free()
		_spawning_telegraph_active = false
		if is_instance_valid(self) and not level_completed and not boss_defeated and mini_dragons_spawned < TOTAL_MINI_DRAGONS:
			_spawn_mini_dragon_at(anchor_pos)
	)

func _select_safe_spawn_anchor(spawn_idx: int) -> Vector2:
	var candidates: Array[Vector2] = []
	if mini_spawn_anchors:
		for child in mini_spawn_anchors.get_children():
			if child is Marker2D:
				candidates.append(child.global_position)
	if candidates.is_empty():
		candidates = [
			Vector2(862.0, 348.0),
			Vector2(108.0, 348.0),
			Vector2(715.0, 274.0),
			Vector2(252.0, 274.0),
		]

	var player_pos: Vector2 = player.global_position if player else Vector2(190.0, 394.0)
	var best_pos: Vector2 = candidates[spawn_idx % candidates.size()]
	var best_score: float = -1e9
	for i in range(candidates.size()):
		var pos: Vector2 = candidates[(spawn_idx + i) % candidates.size()]
		var dist_player: float = pos.distance_to(player_pos)
		var min_drake_dist: float = 999.0
		for d in active_mega_drakes:
			if is_instance_valid(d):
				min_drake_dist = minf(min_drake_dist, pos.distance_to(d.global_position))
		var score: float = minf(dist_player, 420.0) + minf(min_drake_dist, 340.0)
		if dist_player < 210.0:
			score -= 600.0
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
	col.offset_left = -36.0
	col.offset_top = -62.0
	col.offset_right = 36.0
	col.offset_bottom = 60.0
	col.color = Color(1.0, 0.42, 0.14, 0.28)
	node.add_child(col)

	var tag := Label.new()
	tag.offset_left = -45.0
	tag.offset_top = -84.0
	tag.offset_right = 45.0
	tag.offset_bottom = -64.0
	tag.text = "⚠ DRAKE INCOMING"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 11)
	tag.add_theme_color_override("font_color", Color(1.0, 0.72, 0.24, 1.0))
	node.add_child(tag)

	var tw := node.create_tween().set_loops()
	tw.tween_property(col, "color:a", 0.56, 0.16)
	tw.tween_property(col, "color:a", 0.18, 0.16)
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
	var p_x: float = player.global_position.x if player else 190.0
	drake.initial_facing = -1 if pos.x >= p_x else 1
	if enemies_container:
		enemies_container.add_child(drake)
	else:
		add_child(drake)

	drake.eliminated.connect(_on_mini_dragon_eliminated.bind(drake))
	active_mega_drakes.append(drake)
	mini_dragons_spawned += 1
	mini_dragons_alive = active_mega_drakes.size()
	spawn_timestamps.append(_encounter_elapsed)
	_next_spawn_countdown = SPAWN_INTERVAL
	_update_boss_hud_strip()
	return drake

func force_spawn_next_mini_dragon_for_test() -> BulletBetrayalMegaDrake:
	if mini_dragons_spawned >= TOTAL_MINI_DRAGONS:
		return null
	_spawning_telegraph_active = false
	var pos: Vector2 = _select_safe_spawn_anchor(mini_dragons_spawned)
	return _spawn_mini_dragon_at(pos)

func can_drake_start_windup(_drake: Node) -> bool:
	return _drake_fire_stagger_timer <= 0.0

func notify_drake_windup_started(_drake: Node) -> void:
	_drake_fire_stagger_timer = 0.95

func _on_mini_dragon_eliminated(drake: BulletBetrayalMegaDrake) -> void:
	active_mega_drakes.erase(drake)
	mini_dragons_alive = active_mega_drakes.size()
	mini_dragons_killed += 1

	if AudioManager:
		AudioManager.play_sfx("enemy_kill")
	if hud:
		hud.update_targets(mini_dragons_killed, TOTAL_MINI_DRAGONS)

	if mini_dragons_killed == 4 or mini_dragons_killed == 8:
		if giant_dragon:
			giant_dragon.trigger_milestone_roar()
		_show_banner("ARCHON FURY ESCALATES (%d / 10 DRAKES)" % mini_dragons_killed, Color(1.0, 0.52, 0.24, 1.0), 1.6)

	if mini_dragons_killed >= TOTAL_MINI_DRAGONS:
		_unlock_special_slayer_bullet()

	_update_boss_hud_strip()

func _unlock_special_slayer_bullet() -> void:
	# Strictly grant ONCE per run and ONLY when all 10 mini dragons are dead!
	if mini_dragons_killed < TOTAL_MINI_DRAGONS:
		return
	if special_bullet_unlocked or special_bullets_granted_this_run >= 1:
		return

	special_bullet_unlocked = true
	special_bullets_granted_this_run = 1

	if player:
		player.grant_special_ammo(1, SPECIAL_CHAMBER_LOCK_SECONDS)
		player.facing_direction = 1
		player._update_facing()
	if giant_dragon:
		giant_dragon.break_shield()
	if AudioManager:
		AudioManager.play_sfx("unlock")
	if hud and player:
		hud.update_ammo(player.current_ammo, player.max_ammo)
		hud.update_targets(TOTAL_MINI_DRAGONS, TOTAL_MINI_DRAGONS)

	_update_boss_hud_strip()
	_show_banner("★ 11TH SLAYER BULLET UNLOCKED — PIERCE THE ARCHON! ★", Color(0.32, 0.96, 1.0, 1.0), 2.8)

func _on_special_bullet_fired(_bullet: Area2D) -> void:
	special_bullet_spent = true
	_update_boss_hud_strip()

func _on_boss_deflected_normal_bullet() -> void:
	if level_completed or boss_defeated:
		return
	if special_bullet_unlocked:
		_show_banner("IMMUNE TO NORMAL AMMO — FIRE THE 11TH SLAYER BULLET!", Color(1.0, 0.45, 0.28, 1.0), 1.4)
	else:
		_show_banner("ARCHON SHIELDED! DEFEAT ALL 10 MINI DRAGONS FIRST!", Color(1.0, 0.58, 0.22, 1.0), 1.4)

func _on_boss_attack_telegraph(attack_name: String) -> void:
	if attack_name == "firewave":
		_show_banner("⚠ ARCHON GREAT-FIREWAVE INCOMING — JUMP! ⚠", Color(1.0, 0.42, 0.22, 1.0), 1.2)
	else:
		_show_banner("⚠ ASHFALL CINDERS — DODGE GLOWING ZONES! ⚠", Color(1.0, 0.58, 0.24, 1.0), 1.2)

func _check_ammo_exhausted_warning() -> void:
	if _empty_ammo_warned or not player:
		return
	if player.current_ammo == 0 and player.special_ammo == 0 and mini_dragons_killed < TOTAL_MINI_DRAGONS:
		for child in get_children():
			if child is BulletBetrayalBullet:
				return
		_empty_ammo_warned = true
		_update_boss_hud_strip()
		_show_banner("OUT OF AMMO BEFORE 10/10 — SPECIAL BULLET LOCKED!", Color(1.0, 0.28, 0.28, 1.0), 2.6)

func _on_player_dry_fire() -> void:
	_check_ammo_exhausted_warning()

func _on_giant_dragon_defeated() -> void:
	if level_completed:
		return
	boss_defeated = true
	level_completed = true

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
	if AudioManager:
		AudioManager.stop_all_sfx()

## Option A Enforcement:
## - Once the 10/10 Slayer bullet has been spent in a failed attempt against the boss,
##   rewarded revive is blocked on the death screen so no player wastes an ad on an
##   unwinnable state; even if triggered directly, revive() never creates a Slayer bullet.
func is_rewarded_revive_blocked() -> bool:
	return special_bullet_spent and not boss_defeated

func _on_revive_requested() -> void:
	_clear_active_projectiles()
	if giant_dragon:
		giant_dragon.clear_active_attacks()
	for d in active_mega_drakes:
		if is_instance_valid(d) and not d.is_dead:
			d.reset_for_revive()
	_apply_stage_audio_policy()
	_empty_ammo_warned = false

	# Option A hard safety: never replenish or duplicate Special 11th Bullet on revive
	if player and special_bullet_spent:
		player.special_ammo = 0
		player.special_ammo_updated.emit(0, player.max_special_ammo)

	if hud:
		hud.reset_touch_controls()
		hud.update_targets(mini_dragons_killed, TOTAL_MINI_DRAGONS)
		if player:
			hud.update_ammo(player.current_ammo, player.max_ammo)
			hud.update_health(player.current_health, player.max_health)
	_update_boss_hud_strip()

func _update_boss_hud_strip() -> void:
	if not _boss_phase_label or not _slayer_status_label:
		return
	if boss_defeated:
		_boss_phase_label.text = "ARCHON: SLAIN!"
		_boss_phase_label.add_theme_color_override("font_color", Color(0.32, 1.0, 0.58, 1.0))
		_slayer_status_label.text = "★ CAMPAIGN CONQUERED"
		_slayer_status_label.add_theme_color_override("font_color", Color(0.32, 1.0, 0.58, 1.0))
	elif special_bullet_unlocked:
		_boss_phase_label.text = "PHASE 2: ARCHON EXPOSED"
		_boss_phase_label.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0, 1.0))
		if player and player.special_ammo > 0:
			_slayer_status_label.text = "★ 11TH BULLET READY (1/1)"
			_slayer_status_label.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0, 1.0))
		else:
			_slayer_status_label.text = "★ 11TH BULLET SPENT (0/1)"
			_slayer_status_label.add_theme_color_override("font_color", Color(1.0, 0.36, 0.28, 1.0))
	else:
		_boss_phase_label.text = "PHASE 1: SHIELDED (%d/10)" % mini_dragons_killed
		_boss_phase_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.24, 1.0))
		_slayer_status_label.text = "11TH BULLET: LOCKED"
		_slayer_status_label.add_theme_color_override("font_color", Color(0.85, 0.78, 0.68, 1.0))

func _show_banner(text: String, col: Color, duration: float = 1.6) -> void:
	if not _center_alert_label:
		return
	_center_alert_label.text = text
	_center_alert_label.add_theme_color_override("font_color", col)
	_center_alert_label.visible = true
	_center_alert_label.modulate.a = 1.0
	var tw := _center_alert_label.create_tween()
	tw.tween_interval(duration)
	tw.tween_property(_center_alert_label, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func():
		if is_instance_valid(_center_alert_label):
			_center_alert_label.visible = false
	)

func _clear_active_projectiles() -> void:
	var tree := get_tree()
	if tree:
		for proj in tree.get_nodes_in_group("dragon_fireballs"):
			if is_instance_valid(proj):
				if proj.has_method("cleanup_immediately"):
					proj.cleanup_immediately()
				else:
					proj.queue_free()
	if projectiles_container:
		for p in projectiles_container.get_children():
			if is_instance_valid(p):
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
