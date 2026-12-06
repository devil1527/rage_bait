class_name BulletBetrayalHUD
extends CanvasLayer

## Mobile-first gameplay HUD for Bullet Betrayal.
## Manages 1-life health indicator, ammunition counters, target/enemy trackers,
## dry-fire alerts, on-screen multitouch controls, rewarded ad revives,
## and Coin Hell-standard pause/popup overlays.

signal restart_requested
signal menu_requested
signal arcade_requested
signal revive_requested

@onready var health_label: Label = $TopBar/Margin/HBox/HealthBox/HealthLabel
@onready var ammo_label: Label = $TopBar/Margin/HBox/AmmoBox/AmmoLabel
@onready var targets_label: Label = get_node_or_null("TopBar/Margin/HBox/TargetsBox/TargetsLabel")
@onready var stage_label: Label = $TopBar/Margin/HBox/StageBox/StageLabel
@onready var pause_btn: Button = $TopBar/Margin/HBox/PauseBtn

# Touch buttons
@onready var left_btn: TextureButton = $TouchControls/LeftBtn
@onready var right_btn: TextureButton = $TouchControls/RightBtn
@onready var jump_btn: TextureButton = $TouchControls/JumpBtn
@onready var shoot_btn: TextureButton = $TouchControls/ShootBtn

# Overlays
@onready var pause_overlay: Control = $Overlays/PauseOverlay
@onready var death_overlay: Control = $Overlays/DeathOverlay
@onready var victory_overlay: Control = $Overlays/VictoryOverlay

# Pause Overlay elements (Coin Hell 4-button layout)
@onready var pause_resume_btn: Button = $Overlays/PauseOverlay/Panel/VBox/ResumeBtn
@onready var pause_restart_btn: Button = $Overlays/PauseOverlay/Panel/VBox/RestartBtn
@onready var pause_level_select_btn: Button = get_node_or_null("Overlays/PauseOverlay/Panel/VBox/LevelSelectBtn")
@onready var pause_mission_btn: Button = pause_level_select_btn if pause_level_select_btn else get_node_or_null("Overlays/PauseOverlay/Panel/VBox/MissionSelectBtn")
@onready var pause_arcade_btn: Button = get_node_or_null("Overlays/PauseOverlay/Panel/VBox/ArcadeMenuBtn")
@onready var pause_sfx_btn: Button = $Overlays/PauseOverlay/Panel/VBox/SfxBtn

# Confirmation Modal inside PauseOverlay (null-safe fallback)
@onready var confirm_modal: Control = get_node_or_null("Overlays/PauseOverlay/ConfirmModal")
@onready var modal_title: Label = get_node_or_null("Overlays/PauseOverlay/ConfirmModal/Panel/VBox/TitleLabel")
@onready var modal_message: Label = get_node_or_null("Overlays/PauseOverlay/ConfirmModal/Panel/VBox/MessageLabel")
@onready var modal_cancel_btn: Button = get_node_or_null("Overlays/PauseOverlay/ConfirmModal/Panel/VBox/HBox/CancelBtn")
@onready var modal_confirm_btn: Button = get_node_or_null("Overlays/PauseOverlay/ConfirmModal/Panel/VBox/HBox/ConfirmBtn")

# Death Overlay elements
@onready var death_revive_btn: Button = get_node_or_null("Overlays/DeathOverlay/Panel/VBox/ReviveBtn")
@onready var death_ad_status: Label = get_node_or_null("Overlays/DeathOverlay/Panel/VBox/AdStatusLabel")
@onready var death_retry_btn: Button = $Overlays/DeathOverlay/Panel/VBox/RetryBtn
@onready var death_mission_btn: Button = get_node_or_null("Overlays/DeathOverlay/Panel/VBox/MissionSelectBtn")
@onready var death_level_select_btn: Button = get_node_or_null("Overlays/DeathOverlay/Panel/VBox/LevelSelectBtn")
@onready var death_arcade_btn: Button = get_node_or_null("Overlays/DeathOverlay/Panel/VBox/ArcadeMenuBtn")

# Victory Overlay elements (Coin Hell 3-button layout + Next Stage modal)
const STAGE_TITLES: Dictionary = {
	1: "WORLD 1-1: BORDER INFILTRATION",
	2: "WORLD 1-2: RIVER AMBUSH",
	3: "WORLD 1-3: OPERATION DEAD GROUND",
	4: "WORLD 1-4: THE HUNTING MINES",
	5: "WORLD 1-5: OPERATION LAST STAND",
	6: "WORLD 2-1: DUNE PATROL",
	7: "WORLD 2-2: DESERT WORMS",
	8: "WORLD 2-3: DESERT WORM NIGHTMARE",
	9: "WORLD 2-4: WORM MINEFIELD",
	10: "WORLD 2-5: THE GIANT WORM",
	11: "WORLD 3-1: MOUNTAIN PASS",
	12: "WORLD 3-2: CLIFFSIDE BATTERY",
	13: "WORLD 3-3: CABLEWAY SIEGE",
	14: "WORLD 3-4: BUNKER BREACH",
	15: "WORLD 3-5: SUMMIT FORTRESS",
	16: "WORLD 4-1: ASHEN GATES",
	17: "WORLD 4-2: THE OBSIDIAN FURNACE",
	18: "WORLD 4-3: BLOOD TEMPLE",
	19: "WORLD 4-4: DRAGON'S WRATH",
	20: "WORLD 4-5: THE LAST INFERNO",
}

@export var current_stage_id: int = 1:
	set(val):
		current_stage_id = val
		if is_node_ready() and stage_label:
			stage_label.text = STAGE_TITLES.get(current_stage_id, "WORLD 1-%d" % current_stage_id)
@export var stage_clear_subtitle: String = "BORDER INFILTRATION SUCCESSFUL"
@onready var victory_title: Label = get_node_or_null("Overlays/VictoryOverlay/Panel/VBox/Title")
@onready var victory_next_stage_btn: Button = get_node_or_null("Overlays/VictoryOverlay/Panel/VBox/NextStageBtn")
@onready var victory_replay_btn: Button = $Overlays/VictoryOverlay/Panel/VBox/ReplayBtn
@onready var victory_level_select_btn: Button = get_node_or_null("Overlays/VictoryOverlay/Panel/VBox/LevelSelectBtn")
@onready var victory_mission_btn: Button = victory_level_select_btn if victory_level_select_btn else get_node_or_null("Overlays/VictoryOverlay/Panel/VBox/MissionSelectBtn")
@onready var victory_arcade_btn: Button = get_node_or_null("Overlays/VictoryOverlay/Panel/VBox/ArcadeMenuBtn")
@onready var victory_stats_label: Label = $Overlays/VictoryOverlay/Panel/VBox/StatsLabel

# Victory Message Modal (Coin Hell style for unreleased Stage 2)
@onready var victory_message_modal: Control = get_node_or_null("Overlays/VictoryOverlay/MessageModal")
@onready var victory_modal_title: Label = get_node_or_null("Overlays/VictoryOverlay/MessageModal/Panel/VBox/TitleLabel")
@onready var victory_modal_label: Label = get_node_or_null("Overlays/VictoryOverlay/MessageModal/Panel/VBox/MessageLabel")
@onready var victory_modal_ok_btn: Button = get_node_or_null("Overlays/VictoryOverlay/MessageModal/Panel/VBox/OkButton")

var _player_ref: BulletBetrayalPlayer = null
var _pending_confirm_action: String = ""
var revives_used_in_run: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	revives_used_in_run = 0
	update_stage_title(current_stage_id)

	# Pause button inputs (both click and touchscreen touch)
	pause_btn.pressed.connect(_on_pause_pressed)
	pause_btn.gui_input.connect(_on_pause_gui_input)

	# Pause menu buttons - direct action matching Coin Hell!
	pause_resume_btn.pressed.connect(_on_pause_resume_pressed)
	pause_restart_btn.pressed.connect(_on_restart_pressed)
	if pause_level_select_btn:
		pause_level_select_btn.pressed.connect(_on_mission_pressed)
	elif pause_mission_btn:
		pause_mission_btn.pressed.connect(_on_mission_pressed)
	if pause_arcade_btn:
		pause_arcade_btn.pressed.connect(_on_arcade_pressed)
	pause_sfx_btn.pressed.connect(_on_sfx_toggle_pressed)

	# Confirm modal buttons (fallback if present)
	if modal_cancel_btn:
		modal_cancel_btn.pressed.connect(_close_confirm)
	if modal_confirm_btn:
		modal_confirm_btn.pressed.connect(_execute_confirm)

	# Death menu buttons
	if death_revive_btn:
		death_revive_btn.pressed.connect(_on_revive_ad_pressed)
	death_retry_btn.pressed.connect(_on_restart_pressed)
	if death_level_select_btn:
		death_level_select_btn.pressed.connect(_on_mission_pressed)
	elif death_mission_btn:
		death_mission_btn.pressed.connect(_on_mission_pressed)
	if death_arcade_btn:
		death_arcade_btn.pressed.connect(_on_arcade_pressed)

	# Victory menu buttons
	if victory_next_stage_btn:
		victory_next_stage_btn.pressed.connect(_on_next_stage_pressed)
	victory_replay_btn.pressed.connect(_on_restart_pressed)
	if victory_level_select_btn:
		victory_level_select_btn.pressed.connect(_on_mission_pressed)
	elif victory_mission_btn:
		victory_mission_btn.pressed.connect(_on_mission_pressed)
	if victory_arcade_btn:
		victory_arcade_btn.pressed.connect(_on_arcade_pressed)
	if victory_modal_ok_btn:
		victory_modal_ok_btn.pressed.connect(_on_victory_modal_ok_pressed)

	# AdManager signals
	if AdManager:
		AdManager.initialization_completed.connect(func(_ok): if death_overlay.visible: _update_death_ad_status())
		AdManager.rewarded_ad_loaded.connect(func(): if death_overlay.visible: _update_death_ad_status())
		AdManager.rewarded_ad_failed_to_load.connect(func(_t, _c, _m): if death_overlay.visible: _update_death_ad_status())
		AdManager.network_state_changed.connect(func(_n): if death_overlay.visible: _update_death_ad_status())

	# Initial overlay states
	pause_overlay.visible = false
	if confirm_modal:
		confirm_modal.visible = false
	if victory_message_modal:
		victory_message_modal.visible = false
	death_overlay.visible = false
	victory_overlay.visible = false
	_update_sfx_btn_text()
	apply_responsive_touch_layout()
	if get_viewport() and not get_viewport().size_changed.is_connected(apply_responsive_touch_layout):
		get_viewport().size_changed.connect(apply_responsive_touch_layout)

func _query_web_viewport_metrics() -> Dictionary:
	var vis_rect := get_viewport().get_visible_rect().size if get_viewport() else Vector2(960.0, 540.0)
	var metrics := {
		"css_width": vis_rect.x,
		"css_height": vis_rect.y,
		"dpr": 1.0,
		"is_coarse": false,
	}
	if not OS.has_feature("web") or not ClassDB.class_exists("JavaScriptBridge"):
		return metrics
	var raw: Variant = JavaScriptBridge.eval(
		"(function(){var m=window.__retroRageViewportMetrics||{};var w=m.cssWidth||window.innerWidth||0;var h=m.cssHeight||window.innerHeight||0;var c=Boolean(m.isMobileTouch||(window.matchMedia&&(window.matchMedia('(pointer: coarse)').matches||window.matchMedia('(any-pointer: coarse)').matches))||(navigator.maxTouchPoints&&navigator.maxTouchPoints>0));return JSON.stringify({css_width:w,css_height:h,dpr:window.devicePixelRatio||1,is_coarse:c});}())",
		true
	)
	if typeof(raw) == TYPE_STRING and not String(raw).is_empty():
		var json := JSON.new()
		if json.parse(String(raw)) == OK and typeof(json.get_data()) == TYPE_DICTIONARY:
			var parsed: Dictionary = json.get_data()
			metrics["css_width"] = float(parsed.get("css_width", vis_rect.x))
			metrics["css_height"] = float(parsed.get("css_height", vis_rect.y))
			metrics["dpr"] = float(parsed.get("dpr", 1.0))
			metrics["is_coarse"] = bool(parsed.get("is_coarse", false))
	return metrics

func apply_responsive_touch_layout(force_web: bool = false, metrics_override: Dictionary = {}) -> Dictionary:
	var is_web := force_web or OS.has_feature("web")
	var vis_size := get_viewport().get_visible_rect().size if get_viewport() else Vector2(960.0, 540.0)
	if vis_size.x <= 0.0 or vis_size.y <= 0.0:
		vis_size = Vector2(960.0, 540.0)

	var btn_size := 104.0
	var gap := 14.0
	var left_edge := 16.0
	var right_edge := 16.0
	var bottom_edge := 10.0
	var touch_pad := 16.0
	var drag_pad := 40.0
	var rest_opacity := 0.62
	var profile := "native"

	if is_web:
		var metrics: Dictionary = metrics_override if not metrics_override.is_empty() else _query_web_viewport_metrics()
		var css_w := float(metrics.get("css_width", vis_size.x))
		var css_h := float(metrics.get("css_height", vis_size.y))
		var is_coarse := bool(metrics.get("is_coarse", false))
		var is_mobile_web := is_coarse or css_h <= 540.0 or minf(css_w, css_h) <= 500.0
		var target_btn := 132.0 if is_mobile_web else 120.0
		gap = 12.0 if is_mobile_web else 14.0
		left_edge = 12.0 if is_mobile_web else 16.0
		right_edge = 12.0 if is_mobile_web else 16.0
		bottom_edge = 8.0 if is_mobile_web else 10.0
		touch_pad = 24.0 if is_mobile_web else 20.0
		drag_pad = 52.0 if is_mobile_web else 46.0
		rest_opacity = 0.58 if is_mobile_web else 0.64
		profile = "web_mobile" if is_mobile_web else "web_desktop"

		# Keep controls tucked into extreme bottom corners with wide unobstructed center and clear platform visibility.
		var max_cluster_w := vis_size.x * 0.36
		var max_w_btn := (max_cluster_w - left_edge - gap) * 0.5
		var max_h_btn := maxf(84.0, vis_size.y - 96.0)
		btn_size = clampf(minf(target_btn, minf(max_w_btn, max_h_btn)), 88.0, 140.0)

	if left_btn:
		left_btn.offset_left = left_edge
		left_btn.offset_right = left_edge + btn_size
		left_btn.offset_top = -(bottom_edge + btn_size)
		left_btn.offset_bottom = -bottom_edge
		left_btn.pivot_offset = Vector2(btn_size * 0.5, btn_size * 0.5)
		if "touch_margin" in left_btn:
			left_btn.touch_margin = touch_pad
		if "drag_margin" in left_btn:
			left_btn.drag_margin = drag_pad
		if left_btn.has_method("set_base_opacity"):
			left_btn.set_base_opacity(rest_opacity)
	if right_btn:
		right_btn.offset_left = left_edge + btn_size + gap
		right_btn.offset_right = left_edge + btn_size * 2.0 + gap
		right_btn.offset_top = -(bottom_edge + btn_size)
		right_btn.offset_bottom = -bottom_edge
		right_btn.pivot_offset = Vector2(btn_size * 0.5, btn_size * 0.5)
		if "touch_margin" in right_btn:
			right_btn.touch_margin = touch_pad
		if "drag_margin" in right_btn:
			right_btn.drag_margin = drag_pad
		if right_btn.has_method("set_base_opacity"):
			right_btn.set_base_opacity(rest_opacity)
	if shoot_btn:
		shoot_btn.offset_left = -(right_edge + btn_size * 2.0 + gap)
		shoot_btn.offset_right = -(right_edge + btn_size + gap)
		shoot_btn.offset_top = -(bottom_edge + btn_size)
		shoot_btn.offset_bottom = -bottom_edge
		shoot_btn.pivot_offset = Vector2(btn_size * 0.5, btn_size * 0.5)
		if "touch_margin" in shoot_btn:
			shoot_btn.touch_margin = touch_pad
		if "drag_margin" in shoot_btn:
			shoot_btn.drag_margin = drag_pad
		if shoot_btn.has_method("set_base_opacity"):
			shoot_btn.set_base_opacity(rest_opacity)
	if jump_btn:
		jump_btn.offset_left = -(right_edge + btn_size)
		jump_btn.offset_right = -right_edge
		jump_btn.offset_top = -(bottom_edge + btn_size)
		jump_btn.offset_bottom = -bottom_edge
		jump_btn.pivot_offset = Vector2(btn_size * 0.5, btn_size * 0.5)
		if "touch_margin" in jump_btn:
			jump_btn.touch_margin = touch_pad
		if "drag_margin" in jump_btn:
			jump_btn.drag_margin = drag_pad
		if jump_btn.has_method("set_base_opacity"):
			jump_btn.set_base_opacity(rest_opacity)

	return {
		"profile": profile,
		"button_size": btn_size,
		"gap": gap,
		"bottom_edge": bottom_edge,
		"opacity": rest_opacity,
		"touch_margin": touch_pad,
		"drag_margin": drag_pad,
		"center_clearance": vis_size.x - ((left_edge + btn_size * 2.0 + gap) + (right_edge + btn_size * 2.0 + gap)),
	}

func connect_player(player: BulletBetrayalPlayer) -> void:
	_player_ref = player
	revives_used_in_run = 0
	player.health_updated.connect(update_health)
	player.ammo_updated.connect(update_ammo)
	if player.has_signal("special_ammo_updated") and not player.special_ammo_updated.is_connected(_on_special_ammo_updated):
		player.special_ammo_updated.connect(_on_special_ammo_updated)
	player.dry_fire.connect(_on_dry_fire)
	player.player_died.connect(_on_player_died)

	# Direct virtual touch wiring to player
	left_btn.touch_down.connect(func(): player.touch_left = true)
	left_btn.touch_up.connect(func(): player.touch_left = false)

	right_btn.touch_down.connect(func(): player.touch_right = true)
	right_btn.touch_up.connect(func(): player.touch_right = false)

	jump_btn.touch_down.connect(func():
		player.touch_jump = true
		player.touch_jump_just_pressed = true
	)
	jump_btn.touch_up.connect(func():
		player.touch_jump = false
		player.touch_jump_just_released = true
	)

	shoot_btn.touch_down.connect(func():
		player.touch_shoot = true
		player.touch_shoot_just_pressed = true
	)
	shoot_btn.touch_up.connect(func():
		player.touch_shoot = false
	)

	update_health(player.current_health, player.max_health)
	update_ammo(player.current_ammo, player.max_ammo)
	update_targets(0, 10)

## One-hit death system: displays single life status
func update_health(current: int, _max_amount: int) -> void:
	if not health_label:
		return
	if current > 0:
		health_label.text = "♥ LIFE: 1 / 1"
		health_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.5, 1.0))
	else:
		health_label.text = "♥ LIFE: 0 / 1"
		health_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25, 1.0))

func _on_special_ammo_updated(_current: int, _max_amount: int) -> void:
	if _player_ref and is_instance_valid(_player_ref):
		update_ammo(_player_ref.current_ammo, _player_ref.max_ammo)

func update_ammo(current: int, _max_amount: int) -> void:
	if not ammo_label:
		return
	if current_stage_id == 20 and _player_ref and is_instance_valid(_player_ref) and "special_ammo" in _player_ref and _player_ref.special_ammo > 0:
		if current > 0:
			ammo_label.text = "AMMO: %d | ★ SLAYER: %d" % [current, _player_ref.special_ammo]
		else:
			ammo_label.text = "★ SLAYER: %d / 1" % _player_ref.special_ammo
		ammo_label.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0, 1.0))
		return

	ammo_label.text = "AMMO: %d" % current
	if current == 0:
		ammo_label.text = "AMMO: 0 (EMPTY)"
		ammo_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2, 1.0))
	elif current <= 3:
		ammo_label.add_theme_color_override("font_color", Color(1.0, 0.7, 0.2, 1.0))
	else:
		ammo_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.2, 1.0))

func update_targets(current: int, required: int = 10) -> void:
	if not targets_label:
		return
	targets_label.text = "🎯 TARGETS: %d / %d" % [current, required]
	if current >= required:
		targets_label.text = "🎯 TARGETS: %d / %d (CLEAR)" % [current, required]
		targets_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.5, 1.0))
	else:
		targets_label.add_theme_color_override("font_color", Color(0.0, 0.92, 1.0, 1.0))

func update_stage_title(stage_id: int = -1) -> void:
	if stage_id != -1:
		current_stage_id = stage_id
	elif stage_label:
		stage_label.text = STAGE_TITLES.get(current_stage_id, "WORLD 1-%d" % current_stage_id)

func _on_dry_fire() -> void:
	if not ammo_label:
		return
	var tween := create_tween()
	tween.tween_property(ammo_label, "modulate", Color(2.0, 0.2, 0.2, 1.0), 0.05)
	tween.tween_property(ammo_label, "modulate", Color.WHITE, 0.1)

func reset_touch_controls() -> void:
	if left_btn and left_btn.has_method("reset"):
		left_btn.reset()
	if right_btn and right_btn.has_method("reset"):
		right_btn.reset()
	if jump_btn and jump_btn.has_method("reset"):
		jump_btn.reset()
	if shoot_btn and shoot_btn.has_method("reset"):
		shoot_btn.reset()
	if _player_ref and _player_ref.has_method("reset_touch_inputs"):
		_player_ref.reset_touch_inputs()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if pause_overlay and pause_overlay.visible:
			if confirm_modal and confirm_modal.visible:
				_close_confirm()
			else:
				_on_pause_resume_pressed()
		else:
			_on_pause_pressed()
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()

func _on_pause_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		pause_btn.accept_event()
		_on_pause_pressed()

func _on_pause_pressed() -> void:
	if pause_overlay.visible or death_overlay.visible or victory_overlay.visible:
		return
	show_pause()

func show_pause() -> void:
	reset_touch_controls()
	AudioManager.play_sfx("click")
	_update_sfx_btn_text()
	if confirm_modal:
		confirm_modal.visible = false
	pause_overlay.visible = true
	get_tree().paused = true

func _on_pause_resume_pressed() -> void:
	AudioManager.play_sfx("click")
	if confirm_modal:
		confirm_modal.visible = false
	pause_overlay.visible = false
	reset_touch_controls()
	get_tree().paused = false

func _update_sfx_btn_text() -> void:
	if pause_sfx_btn:
		pause_sfx_btn.text = "SFX: ON" if SaveManager.sfx_enabled else "SFX: OFF"

func _on_sfx_toggle_pressed() -> void:
	SaveManager.toggle_sfx()
	_update_sfx_btn_text()
	AudioManager.play_sfx("click")

func _open_confirm(action: String) -> void:
	AudioManager.play_sfx("click")
	_pending_confirm_action = action
	match action:
		"restart":
			modal_title.text = "RESTART LEVEL?"
			modal_message.text = "Restart mission from the beginning? Current progress will be lost."
			modal_confirm_btn.text = "↺ RESTART"
		"mission_select":
			modal_title.text = "RETURN TO MENU?"
			modal_message.text = "Return to stage selection? Current mission progress will be lost."
			modal_confirm_btn.text = "CONFIRM"
		"arcade_menu":
			modal_title.text = "RETURN TO ARCADE?"
			modal_message.text = "Exit to Retro Rage Arcade main menu?"
			modal_confirm_btn.text = "CONFIRM"
	confirm_modal.visible = true

func _close_confirm() -> void:
	AudioManager.play_sfx("click")
	confirm_modal.visible = false
	_pending_confirm_action = ""

func _execute_confirm() -> void:
	AudioManager.play_sfx("click")
	var action := _pending_confirm_action
	confirm_modal.visible = false
	_pending_confirm_action = ""
	match action:
		"restart":
			_on_restart_pressed()
		"mission_select":
			_on_mission_pressed()
		"arcade_menu":
			_on_arcade_pressed()

func _on_restart_pressed() -> void:
	AudioManager.play_sfx("click")
	revives_used_in_run = 0
	pause_overlay.visible = false
	death_overlay.visible = false
	victory_overlay.visible = false
	reset_touch_controls()
	get_tree().paused = false
	restart_requested.emit()

func _on_mission_pressed() -> void:
	AudioManager.play_sfx("click")
	pause_overlay.visible = false
	death_overlay.visible = false
	victory_overlay.visible = false
	reset_touch_controls()
	get_tree().paused = false
	menu_requested.emit()

func _on_arcade_pressed() -> void:
	AudioManager.play_sfx("click")
	pause_overlay.visible = false
	death_overlay.visible = false
	victory_overlay.visible = false
	reset_touch_controls()
	get_tree().paused = false
	arcade_requested.emit()

func _on_player_died() -> void:
	reset_touch_controls()
	var death_timer := get_tree().create_timer(0.4)
	death_timer.timeout.connect(func():
		death_overlay.visible = true
		_update_death_ad_status()
		# Proactively load rewarded ad if eligible
		if GameManager and GameManager.can_revive_this_run():
			if AdManager and AdManager.is_ads_supported() and not AdManager.is_rewarded_ad_ready() and not AdManager.is_loading() and AdManager.is_plugin_initialized():
				AdManager.load_rewarded_ad()
	)

func _update_death_ad_status() -> void:
	if not death_overlay or not death_overlay.visible:
		return
	if not death_revive_btn or not death_ad_status:
		return

	if not AdManager:
		death_revive_btn.disabled = true
		death_ad_status.text = "Ad service unavailable"
		death_ad_status.modulate = Color(0.8, 0.8, 0.8, 0.7)
		return

	if not AdManager.is_ads_supported() and not AdManager.is_mock_mode():
		death_revive_btn.disabled = true
		death_ad_status.text = AdManager.get_status_text()
		death_ad_status.modulate = Color(0.78, 0.82, 0.9, 0.8)
		death_retry_btn.disabled = false
		return

	var stage_node := get_parent()
	if stage_node and stage_node.has_method("is_rewarded_revive_blocked") and bool(stage_node.call("is_rewarded_revive_blocked")):
		death_revive_btn.disabled = true
		death_ad_status.text = "Special bullet lost — use Retry"
		death_ad_status.modulate = Color(1.0, 0.58, 0.28, 0.95)
		return

	# Authoritative run allowance check
	if GameManager and not GameManager.can_revive_this_run():
		death_revive_btn.disabled = true
		death_ad_status.text = "Revive already used this run"
		death_ad_status.modulate = Color(0.8, 0.8, 0.8, 0.7)
		return

	if AdManager.is_rewarded_ad_ready():
		death_revive_btn.disabled = false
		death_ad_status.text = "Watch a short ad to revive!"
		death_ad_status.modulate = Color(0.5, 1.0, 0.6, 0.9)
	elif AdManager.is_initializing():
		death_revive_btn.disabled = true
		death_ad_status.text = "Initializing ad service..."
		death_ad_status.modulate = Color(1.0, 0.85, 0.3, 0.9)
	elif AdManager.is_loading():
		death_revive_btn.disabled = true
		death_ad_status.text = "Loading ad..."
		death_ad_status.modulate = Color(1.0, 0.85, 0.3, 0.9)
	else:
		death_revive_btn.disabled = true
		death_ad_status.text = AdManager.get_status_text()
		death_ad_status.modulate = Color(0.8, 0.8, 0.8, 0.7)

func _on_revive_ad_pressed() -> void:
	var stage_node := get_parent()
	if stage_node and stage_node.has_method("is_rewarded_revive_blocked") and bool(stage_node.call("is_rewarded_revive_blocked")):
		_update_death_ad_status()
		return
	if not AdManager or (not AdManager.is_ads_supported() and not AdManager.is_mock_mode()):
		_update_death_ad_status()
		return
	if not GameManager or not GameManager.can_revive_this_run():
		_update_death_ad_status()
		return

	AudioManager.play_sfx("click")
	if death_revive_btn:
		death_revive_btn.disabled = true
	death_retry_btn.disabled = true
	if death_ad_status:
		death_ad_status.text = "Preparing ad..."
		death_ad_status.modulate = Color(1.0, 0.9, 0.4, 1.0)
	get_tree().paused = true

	var target_run_id: int = GameManager.current_run_id if GameManager else -1
	var started := AdManager.show_rewarded_ad_for_revive(
		func(): _on_revive_reward_granted(target_run_id),
		_on_revive_ad_failed
	)
	if not started:
		get_tree().paused = false
		death_retry_btn.disabled = false
		_update_death_ad_status()

func _on_revive_reward_granted(expected_run_id: int = -1) -> void:
	if expected_run_id != -1 and GameManager and GameManager.current_run_id != expected_run_id:
		get_tree().paused = false
		death_overlay.visible = false
		return

	if GameManager and not GameManager.can_revive_this_run():
		get_tree().paused = false
		_update_death_ad_status()
		return

	var stage_node := get_parent()
	if stage_node and stage_node.has_method("is_rewarded_revive_blocked") and bool(stage_node.call("is_rewarded_revive_blocked")):
		get_tree().paused = false
		_update_death_ad_status()
		return

	if not _player_ref or not is_instance_valid(_player_ref) or _player_ref.is_alive:
		get_tree().paused = false
		death_overlay.visible = false
		return

	# Revive player authoritatively with 1 life and 10 bullets
	revives_used_in_run += 1
	if GameManager:
		GameManager.revives_used_this_run += 1

	_player_ref.revive()

	death_overlay.visible = false
	if death_revive_btn:
		death_revive_btn.disabled = false
	death_retry_btn.disabled = false
	reset_touch_controls()
	get_tree().paused = false
	revive_requested.emit()

func _on_revive_ad_failed(reason: String) -> void:
	get_tree().paused = false
	death_retry_btn.disabled = false
	if death_ad_status:
		death_ad_status.text = reason
		death_ad_status.modulate = Color(1.0, 0.4, 0.4, 1.0)
	_update_death_ad_status()

func has_used_rewarded_revive() -> bool:
	return revives_used_in_run > 0 or (GameManager != null and GameManager.revives_used_this_run > 0)

func get_run_star_rating() -> int:
	return 2 if has_used_rewarded_revive() else 3

func complete_and_record_stage(stage_id: int, subtitle: String, ammo_remaining: int) -> int:
	var earned_stars: int = get_run_star_rating()
	if SaveManager:
		SaveManager.complete_bb_level(stage_id, earned_stars)
	if AudioManager:
		AudioManager.play_sfx("complete")
	current_stage_id = stage_id
	stage_clear_subtitle = subtitle
	show_victory(ammo_remaining, earned_stars)
	return earned_stars

func show_victory(ammo_remaining: int, earned_stars: int = -1) -> void:
	reset_touch_controls()
	if victory_title:
		victory_title.text = "CAMPAIGN COMPLETE!" if current_stage_id == 20 else ("STAGE %d CLEARED!" % current_stage_id)
	if victory_next_stage_btn:
		victory_next_stage_btn.text = "🏠 ARCADE MENU" if current_stage_id == 20 else "▶ NEXT STAGE"
	var run_stars: int = earned_stars if earned_stars >= 0 else get_run_star_rating()
	if has_used_rewarded_revive():
		run_stars = mini(run_stars, 2)
	if victory_stats_label:
		var stars_str := "★ ★ ★  (PERFECT)"
		if run_stars == 2:
			stars_str = "★ ★ ☆  (REVIVED)"
		elif run_stars < 2:
			stars_str = "★ ☆ ☆"
		if current_stage_id == 20:
			victory_stats_label.text = "%s\nRATING: %s\nALL 20 MISSIONS CONQUERED!" % [stage_clear_subtitle, stars_str]
		else:
			victory_stats_label.text = "%s\nRATING: %s\nAMMO REMAINING: %d ROUNDS" % [stage_clear_subtitle, stars_str, ammo_remaining]
	if victory_message_modal:
		victory_message_modal.visible = false
	victory_overlay.visible = true

func _on_next_stage_pressed() -> void:
	AudioManager.play_sfx("click")
	if current_stage_id == 1:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_2.tscn")
	elif current_stage_id == 2:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_3.tscn")
	elif current_stage_id == 3:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_4.tscn")
	elif current_stage_id == 4:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_5.tscn")
	elif current_stage_id == 5:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_6.tscn")
	elif current_stage_id == 6:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_7.tscn")
	elif current_stage_id == 7:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_8.tscn")
	elif current_stage_id == 8:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_9.tscn")
	elif current_stage_id == 9:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_10.tscn")
	elif current_stage_id == 10:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_11.tscn")
	elif current_stage_id == 11:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_12.tscn")
	elif current_stage_id == 12:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_13.tscn")
	elif current_stage_id == 13:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_14.tscn")
	elif current_stage_id == 14:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_15.tscn")
	elif current_stage_id == 15:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_16.tscn")
	elif current_stage_id == 16:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_17.tscn")
	elif current_stage_id == 17:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_18.tscn")
	elif current_stage_id == 18:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_19.tscn")
	elif current_stage_id == 19:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bb_level_20.tscn")
	elif current_stage_id == 20:
		if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
			return
		_on_arcade_pressed()
	else:
		if victory_message_modal:
			if victory_modal_title:
				victory_modal_title.text = "STAGE %d IN PROGRESS" % (current_stage_id + 1)
			if victory_modal_label:
				victory_modal_label.text = "Stage %d is unlocked, but it's still being built. Replay earlier stages for now." % (current_stage_id + 1)
			victory_message_modal.visible = true

func _on_victory_modal_ok_pressed() -> void:
	AudioManager.play_sfx("click")
	if victory_message_modal:
		victory_message_modal.visible = false
