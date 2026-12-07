class_name NinjaNightmareHUD
extends CanvasLayer

## Self-contained mobile-first gameplay HUD for Ninja Nightmare.
## Tracks LIFE, SHURIKENS, SHADOW BURST, TARGETS, CHECKPOINT, and PAUSE,
## manages the ergonomic 5-button touch layout, and enforces strict run/session validation
## across Checkpoint Respawn, Rewarded-Ad Revive, and Full Stage Retry.

signal checkpoint_respawn_requested
signal rewarded_revive_requested
signal full_retry_requested
signal menu_requested
signal arcade_requested

@onready var top_bar_panel: PanelContainer = $TopBar
@onready var health_label: Label = $TopBar/Margin/HBox/HealthLabel
@onready var shuriken_label: Label = $TopBar/Margin/HBox/ShurikenLabel
@onready var shadow_burst_label: Label = $TopBar/Margin/HBox/ShadowBurstLabel
@onready var targets_label: Label = $TopBar/Margin/HBox/TargetsLabel
@onready var checkpoint_label: Label = $TopBar/Margin/HBox/CheckpointLabel
@onready var stage_label: Label = $TopBar/Margin/HBox/StageLabel
@onready var pause_btn: Button = $TopBar/Margin/HBox/PauseBtn
@onready var out_of_ammo_banner: PanelContainer = get_node_or_null("OutOfAmmoBanner")
@onready var out_of_ammo_label: Label = get_node_or_null("OutOfAmmoBanner/WarningLabel")

# Touch Controls (5 buttons: Left, Right, Shuriken, ShadowBurst, Jump)
@onready var touch_controls: Control = $TouchControls
@onready var left_btn: TouchButton = $TouchControls/LeftBtn
@onready var right_btn: TouchButton = $TouchControls/RightBtn
@onready var shuriken_btn: TouchButton = $TouchControls/ShurikenBtn
@onready var shadow_burst_btn: TouchButton = $TouchControls/ShadowBurstBtn
@onready var jump_btn: TouchButton = $TouchControls/JumpBtn

# Overlays
@onready var pause_overlay: Control = $Overlays/PauseOverlay
@onready var pause_resume_btn: Button = $Overlays/PauseOverlay/Panel/VBox/ResumeBtn
@onready var pause_restart_btn: Button = $Overlays/PauseOverlay/Panel/VBox/RestartBtn
@onready var pause_level_select_btn: Button = $Overlays/PauseOverlay/Panel/VBox/LevelSelectBtn
@onready var pause_arcade_btn: Button = $Overlays/PauseOverlay/Panel/VBox/ArcadeMenuBtn
@onready var pause_sfx_btn: Button = $Overlays/PauseOverlay/Panel/VBox/SfxBtn

@onready var death_overlay: Control = $Overlays/DeathOverlay
@onready var death_revive_btn: Button = $Overlays/DeathOverlay/Panel/VBox/ReviveBtn
@onready var death_ad_status: Label = $Overlays/DeathOverlay/Panel/VBox/AdStatusLabel
@onready var death_checkpoint_btn: Button = $Overlays/DeathOverlay/Panel/VBox/CheckpointBtn
@onready var death_retry_btn: Button = $Overlays/DeathOverlay/Panel/VBox/RetryBtn
@onready var death_level_select_btn: Button = $Overlays/DeathOverlay/Panel/VBox/LevelSelectBtn

@onready var victory_overlay: Control = $Overlays/VictoryOverlay
@onready var victory_stats_label: Label = $Overlays/VictoryOverlay/Panel/VBox/StatsLabel
@onready var victory_replay_btn: Button = $Overlays/VictoryOverlay/Panel/VBox/ReplayBtn
@onready var victory_level_select_btn: Button = $Overlays/VictoryOverlay/Panel/VBox/LevelSelectBtn
@onready var victory_arcade_btn: Button = $Overlays/VictoryOverlay/Panel/VBox/ArcadeMenuBtn

var _player_ref: NinjaNightmarePlayer = null
var current_session_token: int = 1
var revives_used_in_run: int = 0
var _has_active_checkpoint: bool = false
var _last_shuriken_ammo: int = 10
var _last_shadow_burst_ammo: int = 2
var _last_enemies_eliminated: int = 0
var _last_total_enemies: int = 10
var _stage_cleared: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	revives_used_in_run = 0

	pause_btn.pressed.connect(_on_pause_pressed)
	pause_btn.gui_input.connect(_on_pause_gui_input)
	pause_resume_btn.pressed.connect(_on_pause_resume_pressed)
	pause_restart_btn.pressed.connect(_on_full_retry_pressed)
	pause_level_select_btn.pressed.connect(_on_level_select_pressed)
	pause_arcade_btn.pressed.connect(_on_arcade_pressed)
	pause_sfx_btn.pressed.connect(_on_sfx_toggle_pressed)

	death_revive_btn.pressed.connect(_on_revive_ad_pressed)
	death_checkpoint_btn.pressed.connect(_on_checkpoint_respawn_pressed)
	death_retry_btn.pressed.connect(_on_full_retry_pressed)
	death_level_select_btn.pressed.connect(_on_level_select_pressed)

	victory_replay_btn.pressed.connect(_on_full_retry_pressed)
	victory_level_select_btn.pressed.connect(_on_level_select_pressed)
	victory_arcade_btn.pressed.connect(_on_arcade_pressed)

	if AdManager:
		AdManager.initialization_completed.connect(func(_ok): if death_overlay.visible: _update_death_ad_status())
		AdManager.rewarded_ad_loaded.connect(func(): if death_overlay.visible: _update_death_ad_status())
		AdManager.rewarded_ad_failed_to_load.connect(func(_t, _c, _m): if death_overlay.visible: _update_death_ad_status())
		AdManager.network_state_changed.connect(func(_n): if death_overlay.visible: _update_death_ad_status())

	hide_all_overlays()
	_update_sfx_btn_text()
	apply_responsive_touch_layout()
	if get_viewport() and not get_viewport().size_changed.is_connected(_on_viewport_size_changed):
		get_viewport().size_changed.connect(_on_viewport_size_changed)


func _on_viewport_size_changed() -> void:
	apply_responsive_touch_layout()


func set_session_token(token: int) -> void:
	current_session_token = token


func set_stage_title(title_text: String) -> void:
	if stage_label:
		stage_label.text = title_text


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if pause_overlay.visible:
			_on_pause_resume_pressed()
		elif not death_overlay.visible and not victory_overlay.visible:
			_on_pause_pressed()


func connect_player(player: NinjaNightmarePlayer) -> void:
	_player_ref = player
	if not player.health_updated.is_connected(update_health):
		player.health_updated.connect(update_health)
	if not player.shuriken_ammo_updated.is_connected(update_shurikens):
		player.shuriken_ammo_updated.connect(update_shurikens)
	if not player.shadow_burst_ammo_updated.is_connected(update_shadow_bursts):
		player.shadow_burst_ammo_updated.connect(update_shadow_bursts)

	# Wire 5 independent virtual touch controls (action_name="" on buttons avoids double-triggering keyboard actions)
	_wire_touch_button(left_btn,
		func(): if is_instance_valid(_player_ref): _player_ref.touch_left = true,
		func(): if is_instance_valid(_player_ref): _player_ref.touch_left = false
	)
	_wire_touch_button(right_btn,
		func(): if is_instance_valid(_player_ref): _player_ref.touch_right = true,
		func(): if is_instance_valid(_player_ref): _player_ref.touch_right = false
	)
	_wire_touch_button(jump_btn,
		func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_jump = true
				_player_ref.touch_jump_just_pressed = true,
		func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_jump = false
				_player_ref.touch_jump_just_released = true
	)
	_wire_touch_button(shuriken_btn,
		func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_shuriken = true
				_player_ref.touch_shuriken_just_pressed = true,
		func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_shuriken = false
	)
	_wire_touch_button(shadow_burst_btn,
		func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_shadow_burst = true
				_player_ref.touch_shadow_burst_just_pressed = true,
		func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_shadow_burst = false
	)

	update_health(player.current_health, player.max_health)
	update_shurikens(player.shuriken_ammo, player.INITIAL_SHURIKENS)
	update_shadow_bursts(player.shadow_burst_ammo, player.INITIAL_SHADOW_BURSTS)


func _wire_touch_button(btn: TouchButton, on_down: Callable, on_up: Callable) -> void:
	if not btn:
		return
	btn.action_name = ""
	for c in btn.touch_down.get_connections():
		btn.touch_down.disconnect(c["callable"])
	for c in btn.touch_up.get_connections():
		btn.touch_up.disconnect(c["callable"])
	btn.touch_down.connect(on_down)
	btn.touch_up.connect(on_up)


func apply_responsive_touch_layout(force_web: bool = false, metrics_override: Dictionary = {}, viewport_override: Vector2 = Vector2.ZERO) -> Dictionary:
	var vis_size := viewport_override
	if vis_size == Vector2.ZERO:
		vis_size = get_viewport().get_visible_rect().size if get_viewport() else Vector2(960.0, 540.0)
	if vis_size.x <= 0.0 or vis_size.y <= 0.0:
		vis_size = Vector2(960.0, 540.0)

	var is_compact := vis_size.x <= 890.0 or vis_size.y <= 430.0
	var btn_size := 76.0 if is_compact else (92.0 if vis_size.x <= 1020.0 else 102.0)
	var sb_size := roundf(btn_size * 0.80)
	var gap := 14.0 if is_compact else 16.0
	var sb_gap := 16.0 if is_compact else 18.0
	var left_edge := 12.0 if is_compact else 18.0
	var right_edge := 12.0 if is_compact else 18.0
	var bottom_edge := 10.0 if is_compact else 14.0
	var touch_pad := 6.0 if is_compact else 7.0
	var drag_pad := 28.0 if is_compact else 36.0
	var rest_opacity := 0.62
	var profile := "compact_844" if is_compact else ("base_960" if vis_size.x <= 1040.0 else "desktop_1280")

	if force_web or not metrics_override.is_empty():
		var m := metrics_override
		if not m.is_empty() and bool(m.get("is_coarse", false)):
			rest_opacity = 0.58

	var rects := {}
	if left_btn:
		_place_bottom_left_btn(left_btn, left_edge, bottom_edge, btn_size, touch_pad, drag_pad, rest_opacity)
		rects["left"] = Rect2(left_edge, vis_size.y - bottom_edge - btn_size, btn_size, btn_size)
	if right_btn:
		var rx := left_edge + btn_size + gap
		_place_bottom_left_btn(right_btn, rx, bottom_edge, btn_size, touch_pad, drag_pad, rest_opacity)
		rects["right"] = Rect2(rx, vis_size.y - bottom_edge - btn_size, btn_size, btn_size)
	if jump_btn:
		_place_bottom_right_btn(jump_btn, -(right_edge + btn_size), -(bottom_edge + btn_size), btn_size, touch_pad, drag_pad, rest_opacity)
		rects["jump"] = Rect2(vis_size.x - right_edge - btn_size, vis_size.y - bottom_edge - btn_size, btn_size, btn_size)
	if shuriken_btn:
		var sl := -(right_edge + btn_size * 2.0 + gap)
		var st := -(bottom_edge + btn_size)
		_place_bottom_right_btn(shuriken_btn, sl, st, btn_size, touch_pad, drag_pad, rest_opacity)
		rects["shuriken"] = Rect2(vis_size.x + sl, vis_size.y + st, btn_size, btn_size)
	if shadow_burst_btn:
		var sbl := -(right_edge + btn_size * 2.0 + gap) + roundf((btn_size - sb_size) * 0.5)
		var sbt := -(bottom_edge + btn_size + sb_gap + sb_size)
		_place_bottom_right_btn(shadow_burst_btn, sbl, sbt, sb_size, touch_pad, drag_pad, rest_opacity)
		rects["shadow_burst"] = Rect2(vis_size.x + sbl, vis_size.y + sbt, sb_size, sb_size)

	var left_cluster_right: float = left_edge + btn_size * 2.0 + gap
	var right_cluster_left: float = vis_size.x - (right_edge + btn_size * 2.0 + gap)
	var top_bar_h: float = 40.0 if is_compact else 46.0
	if top_bar_panel:
		top_bar_panel.offset_bottom = top_bar_h
	_adjust_topbar_fonts(11 if is_compact else 13)

	return {
		"profile": profile,
		"viewport": vis_size,
		"button_size": btn_size,
		"shadow_burst_size": sb_size,
		"touch_margin": touch_pad,
		"rects": rects,
		"top_bar_bottom": top_bar_h,
		"center_clearance": right_cluster_left - left_cluster_right,
	}


func _place_bottom_left_btn(btn: TouchButton, left_x: float, bottom_margin: float, sz: float, tpad: float, dpad: float, opacity: float) -> void:
	btn.anchor_left = 0.0
	btn.anchor_right = 0.0
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_left = left_x
	btn.offset_right = left_x + sz
	btn.offset_top = -(bottom_margin + sz)
	btn.offset_bottom = -bottom_margin
	btn.pivot_offset = Vector2(sz * 0.5, sz * 0.5)
	btn.touch_margin = tpad
	btn.drag_margin = dpad
	btn.set_base_opacity(opacity)


func _place_bottom_right_btn(btn: TouchButton, left_offset: float, top_offset: float, sz: float, tpad: float, dpad: float, opacity: float) -> void:
	btn.anchor_left = 1.0
	btn.anchor_right = 1.0
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_left = left_offset
	btn.offset_right = left_offset + sz
	btn.offset_top = top_offset
	btn.offset_bottom = top_offset + sz
	btn.pivot_offset = Vector2(sz * 0.5, sz * 0.5)
	btn.touch_margin = tpad
	btn.drag_margin = dpad
	btn.set_base_opacity(opacity)


func _adjust_topbar_fonts(font_px: int) -> void:
	for lbl in [health_label, shuriken_label, shadow_burst_label, targets_label, checkpoint_label, stage_label]:
		if lbl:
			lbl.add_theme_font_size_override("font_size", font_px)
	if pause_btn:
		pause_btn.add_theme_font_size_override("font_size", font_px)


func reset_touch_controls() -> void:
	for btn in [left_btn, right_btn, shuriken_btn, shadow_burst_btn, jump_btn]:
		if btn:
			btn.reset()
	if _player_ref and is_instance_valid(_player_ref):
		_player_ref.reset_touch_inputs()


func hide_all_overlays() -> void:
	if pause_overlay:
		pause_overlay.visible = false
	if death_overlay:
		death_overlay.visible = false
	if victory_overlay:
		victory_overlay.visible = false


func update_health(current: int, max_amount: int) -> void:
	if not health_label:
		return
	health_label.text = "♥ LIFE: %d/%d" % [current, max_amount]
	health_label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.65, 1.0) if current > 0 else Color(1.0, 0.25, 0.35, 1.0))


func update_shurikens(current: int, max_amount: int) -> void:
	_last_shuriken_ammo = current
	if shuriken_label:
		shuriken_label.text = "✦ SHURIKEN: %d/%d" % [current, max_amount]
		if current <= 0:
			shuriken_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.4, 1.0))
		elif current <= 3:
			shuriken_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1.0))
		else:
			shuriken_label.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0, 1.0))
	_refresh_out_of_ammo_warning()


func update_shadow_bursts(current: int, max_amount: int) -> void:
	_last_shadow_burst_ammo = current
	if shadow_burst_label:
		shadow_burst_label.text = "⚡ BURST: %d/%d" % [current, max_amount]
		shadow_burst_label.add_theme_color_override("font_color", Color(0.84, 0.56, 1.0, 1.0) if current > 0 else Color(0.6, 0.55, 0.7, 0.85))
	_refresh_out_of_ammo_warning()


func update_targets(eliminated: int, total: int) -> void:
	_last_enemies_eliminated = eliminated
	_last_total_enemies = total
	if targets_label:
		targets_label.text = "🎯 %d/%d" % [eliminated, total]
		targets_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.72, 1.0) if eliminated >= total else Color(1.0, 0.88, 0.45, 1.0))
	_refresh_out_of_ammo_warning()


func set_stage_cleared(cleared: bool) -> void:
	_stage_cleared = cleared
	_refresh_out_of_ammo_warning()


func _refresh_out_of_ammo_warning() -> void:
	if not out_of_ammo_banner:
		return
	var no_ammo := (_last_shuriken_ammo <= 0) and (_last_shadow_burst_ammo <= 0)
	var enemies_remain := (_last_total_enemies > 0) and (_last_enemies_eliminated < _last_total_enemies)
	out_of_ammo_banner.visible = no_ammo and enemies_remain and not _stage_cleared


func update_checkpoint(is_lit: bool) -> void:
	_has_active_checkpoint = is_lit
	if not checkpoint_label:
		return
	if is_lit:
		checkpoint_label.text = "⛩ CP: LIT"
		checkpoint_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.9, 1.0))
	else:
		checkpoint_label.text = "⛩ CP: START"
		checkpoint_label.add_theme_color_override("font_color", Color(0.75, 0.8, 0.92, 0.85))


func _on_pause_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		pause_btn.accept_event()
		_on_pause_pressed()


func _on_pause_pressed() -> void:
	if death_overlay.visible or victory_overlay.visible or pause_overlay.visible:
		return
	reset_touch_controls()
	if AudioManager:
		AudioManager.play_sfx("click")
	_update_sfx_btn_text()
	pause_overlay.visible = true
	get_tree().paused = true


func _on_pause_resume_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	pause_overlay.visible = false
	get_tree().paused = false
	reset_touch_controls()


func _on_sfx_toggle_pressed() -> void:
	if SaveManager:
		SaveManager.toggle_sfx()
	_update_sfx_btn_text()
	if AudioManager:
		AudioManager.play_sfx("click")


func _update_sfx_btn_text() -> void:
	if not pause_sfx_btn or not SaveManager:
		return
	pause_sfx_btn.text = "SFX: ON" if SaveManager.sfx_enabled else "SFX: OFF"


func show_death_overlay(has_checkpoint: bool) -> void:
	_has_active_checkpoint = has_checkpoint
	reset_touch_controls()
	pause_overlay.visible = false
	victory_overlay.visible = false
	death_checkpoint_btn.visible = has_checkpoint
	death_checkpoint_btn.disabled = false
	death_retry_btn.disabled = false
	death_overlay.visible = true
	_update_death_ad_status()


func _update_death_ad_status() -> void:
	if not death_overlay or not death_overlay.visible:
		return

	if not AdManager or (not AdManager.is_ads_supported() and not AdManager.is_mock_mode()):
		death_revive_btn.disabled = true
		death_ad_status.text = AdManager.get_status_text() if AdManager else "Ad unavailable"
		return

	if GameManager and not GameManager.can_revive_this_run():
		death_revive_btn.disabled = true
		death_ad_status.text = "Revive already used this run (1/1)"
		return

	if AdManager.is_rewarded_ad_ready():
		death_revive_btn.disabled = false
		death_ad_status.text = "Watch ad to rescue near death spot (3s shield)"
		death_ad_status.add_theme_color_override("font_color", Color(0.5, 1.0, 0.72, 1.0))
	else:
		death_revive_btn.disabled = true
		death_ad_status.text = AdManager.get_status_text()
		death_ad_status.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9, 0.85))


func _on_revive_ad_pressed() -> void:
	if not AdManager or (not AdManager.is_ads_supported() and not AdManager.is_mock_mode()):
		_update_death_ad_status()
		return
	if not GameManager or not GameManager.can_revive_this_run():
		_update_death_ad_status()
		return
	if not _player_ref or not is_instance_valid(_player_ref) or _player_ref.is_alive:
		_update_death_ad_status()
		return

	if AudioManager:
		AudioManager.play_sfx("click")
	death_revive_btn.disabled = true
	death_checkpoint_btn.disabled = true
	death_retry_btn.disabled = true
	death_ad_status.text = "Preparing ad..."
	get_tree().paused = true

	var target_run_id: int = GameManager.current_run_id if GameManager else -1
	var target_token: int = current_session_token
	var started := AdManager.show_rewarded_ad_for_revive(
		func(): _on_revive_reward_granted(target_run_id, target_token),
		_on_revive_ad_failed
	)
	if not started:
		get_tree().paused = false
		death_checkpoint_btn.disabled = false
		death_retry_btn.disabled = false
		_update_death_ad_status()


func _on_revive_reward_granted(expected_run_id: int, expected_session_token: int) -> void:
	if not is_inside_tree():
		return
	if expected_run_id != -1 and (not GameManager or GameManager.current_run_id != expected_run_id):
		return
	if expected_session_token != current_session_token:
		return
	if GameManager and not GameManager.can_revive_this_run():
		get_tree().paused = false
		_update_death_ad_status()
		return
	if not _player_ref or not is_instance_valid(_player_ref) or _player_ref.is_alive:
		get_tree().paused = false
		death_overlay.visible = false
		return

	revives_used_in_run += 1
	if GameManager:
		GameManager.revives_used_this_run += 1

	death_overlay.visible = false
	death_revive_btn.disabled = false
	death_checkpoint_btn.disabled = false
	death_retry_btn.disabled = false
	get_tree().paused = false
	reset_touch_controls()
	rewarded_revive_requested.emit()


func _on_revive_ad_failed(reason: String) -> void:
	get_tree().paused = false
	death_checkpoint_btn.disabled = false
	death_retry_btn.disabled = false
	death_ad_status.text = reason
	death_ad_status.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45, 1.0))
	_update_death_ad_status()


func _on_checkpoint_respawn_pressed() -> void:
	if not _has_active_checkpoint:
		return
	if AudioManager:
		AudioManager.play_sfx("click")
	if AdManager:
		AdManager.cancel_current_transaction()
	death_overlay.visible = false
	get_tree().paused = false
	reset_touch_controls()
	checkpoint_respawn_requested.emit()


func _on_full_retry_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	if AdManager:
		AdManager.cancel_current_transaction()
	hide_all_overlays()
	get_tree().paused = false
	reset_touch_controls()
	full_retry_requested.emit()


func _on_level_select_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	if AdManager:
		AdManager.cancel_current_transaction()
	hide_all_overlays()
	get_tree().paused = false
	reset_touch_controls()
	menu_requested.emit()


func _on_arcade_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	if AdManager:
		AdManager.cancel_current_transaction()
	hide_all_overlays()
	get_tree().paused = false
	reset_touch_controls()
	arcade_requested.emit()


func show_victory_overlay(stars: int, shurikens_left: int, bursts_left: int, enemies_killed: int, total_enemies: int) -> void:
	set_stage_cleared(true)
	reset_touch_controls()
	pause_overlay.visible = false
	death_overlay.visible = false
	if victory_stats_label:
		var star_text := "★".repeat(stars) + "☆".repeat(3 - stars)
		victory_stats_label.text = "%s\nTargets Eliminated: %d / %d\nShurikens Left: %d  |  Shadow Bursts Left: %d" % [
			star_text, enemies_killed, total_enemies, shurikens_left, bursts_left
		]
	victory_overlay.visible = true
