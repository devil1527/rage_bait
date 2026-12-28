class_name NinjaNightmareHUD
extends CanvasLayer

## Self-contained mobile-first gameplay HUD for Ninja Nightmare.
## Matches Coin Hell & Bullet Betrayal top-bar and overlay conventions:
## LIFE, SHURIKENS, TARGETS, STAGE, PAUSE (no checkpoints in ordinary gameplay),
## clean 4-button touch controls (Left, Right, Shuriken, Jump), Out-of-Ammo warning,
## standardized Pause, Death/Rewarded-Revive, and Victory overlays with next-stage modal.

signal rewarded_revive_requested
signal full_retry_requested
signal menu_requested
signal arcade_requested

@export var current_stage_id: int = 1
const HIGHEST_IMPLEMENTED_STAGE: int = 20
const LEVEL_2_SCENE: String = "res://scenes/ninja_nightmare/nn_level_2.tscn"
const LEVEL_3_SCENE: String = "res://scenes/ninja_nightmare/nn_level_3.tscn"
const LEVEL_4_SCENE: String = "res://scenes/ninja_nightmare/nn_level_4.tscn"
const LEVEL_5_SCENE: String = "res://scenes/ninja_nightmare/nn_level_5.tscn"
const LEVEL_6_SCENE: String = "res://scenes/ninja_nightmare/nn_level_6.tscn"
const LEVEL_7_SCENE: String = "res://scenes/ninja_nightmare/nn_level_7.tscn"
const LEVEL_8_SCENE: String = "res://scenes/ninja_nightmare/nn_level_8.tscn"
const LEVEL_9_SCENE: String = "res://scenes/ninja_nightmare/nn_level_9.tscn"
const LEVEL_10_SCENE: String = "res://scenes/ninja_nightmare/nn_level_10.tscn"
const LEVEL_11_SCENE: String = "res://scenes/ninja_nightmare/nn_level_11.tscn"
const LEVEL_12_SCENE: String = "res://scenes/ninja_nightmare/nn_level_12.tscn"
const LEVEL_13_SCENE: String = "res://scenes/ninja_nightmare/nn_level_13.tscn"
const LEVEL_14_SCENE: String = "res://scenes/ninja_nightmare/nn_level_14.tscn"
const LEVEL_15_SCENE: String = "res://scenes/ninja_nightmare/nn_level_15.tscn"
const LEVEL_16_SCENE: String = "res://scenes/ninja_nightmare/nn_level_16.tscn"
const LEVEL_17_SCENE: String = "res://scenes/ninja_nightmare/nn_level_17.tscn"
const LEVEL_18_SCENE: String = "res://scenes/ninja_nightmare/nn_level_18.tscn"
const LEVEL_19_SCENE: String = "res://scenes/ninja_nightmare/nn_level_19.tscn"
const LEVEL_20_SCENE: String = "res://scenes/ninja_nightmare/nn_level_20.tscn"

@onready var top_bar_panel: PanelContainer = $TopBar
@onready var health_label: Label = $TopBar/Margin/HBox/HealthBox/HealthLabel
@onready var shuriken_label: Label = $TopBar/Margin/HBox/ShurikenBox/ShurikenLabel
@onready var targets_label: Label = $TopBar/Margin/HBox/TargetsBox/TargetsLabel
@onready var stage_label: Label = $TopBar/Margin/HBox/StageBox/StageLabel
@onready var pause_btn: Button = $TopBar/Margin/HBox/PauseBtn
@onready var out_of_ammo_banner: PanelContainer = get_node_or_null("OutOfAmmoBanner")
@onready var out_of_ammo_label: Label = get_node_or_null("OutOfAmmoBanner/WarningLabel")

# 4-button virtual touch controls (Left, Right, Shuriken, Jump)
@onready var touch_controls: Control = $TouchControls
@onready var left_btn: TouchButton = $TouchControls/LeftBtn
@onready var right_btn: TouchButton = $TouchControls/RightBtn
@onready var shuriken_btn: TouchButton = $TouchControls/ShurikenBtn
@onready var jump_btn: TouchButton = $TouchControls/JumpBtn

# Pause Overlay (Coin Hell / Bullet Betrayal 4-button structure)
@onready var pause_overlay: Control = $Overlays/PauseOverlay
@onready var pause_resume_btn: Button = $Overlays/PauseOverlay/Panel/VBox/ResumeBtn
@onready var pause_restart_btn: Button = $Overlays/PauseOverlay/Panel/VBox/RestartBtn
@onready var pause_level_select_btn: Button = $Overlays/PauseOverlay/Panel/VBox/LevelSelectBtn
@onready var pause_sfx_btn: Button = $Overlays/PauseOverlay/Panel/VBox/SfxBtn

# Death / Revive Overlay (No checkpoints — Ad Revive or Full Restart)
@onready var death_overlay: Control = $Overlays/DeathOverlay
@onready var death_revive_btn: Button = $Overlays/DeathOverlay/Panel/VBox/ReviveBtn
@onready var death_ad_status: Label = $Overlays/DeathOverlay/Panel/VBox/AdStatusLabel
@onready var death_retry_btn: Button = $Overlays/DeathOverlay/Panel/VBox/RetryBtn
@onready var death_level_select_btn: Button = $Overlays/DeathOverlay/Panel/VBox/LevelSelectBtn

# Victory Overlay + Unbuilt-Next-Stage Modal
@onready var victory_overlay: Control = $Overlays/VictoryOverlay
@onready var victory_title: Label = $Overlays/VictoryOverlay/Panel/VBox/Title
@onready var victory_stars_label: Label = $Overlays/VictoryOverlay/Panel/VBox/StarsLabel
@onready var victory_stats_label: Label = $Overlays/VictoryOverlay/Panel/VBox/StatsLabel
@onready var victory_next_stage_btn: Button = $Overlays/VictoryOverlay/Panel/VBox/NextStageBtn
@onready var victory_replay_btn: Button = $Overlays/VictoryOverlay/Panel/VBox/ReplayBtn
@onready var victory_level_select_btn: Button = $Overlays/VictoryOverlay/Panel/VBox/LevelSelectBtn
@onready var victory_message_modal: Control = $Overlays/VictoryOverlay/MessageModal
@onready var victory_modal_title: Label = $Overlays/VictoryOverlay/MessageModal/Panel/VBox/TitleLabel
@onready var victory_modal_label: Label = $Overlays/VictoryOverlay/MessageModal/Panel/VBox/MessageLabel
@onready var victory_modal_ok_btn: Button = $Overlays/VictoryOverlay/MessageModal/Panel/VBox/OkButton

var _player_ref: NinjaNightmarePlayer = null
var current_session_token: int = 1
var revives_used_in_run: int = 0
var _last_shuriken_ammo: int = 10
var _last_enemies_eliminated: int = 0
var _last_total_enemies: int = 10
var _stage_cleared: bool = false
var _stage_clear_subtitle: String = "MOONLIT ROOFTOPS COMPLETE"
var _boss_mode: bool = false
var _boss_bar_panel: PanelContainer = null
var _boss_name_label: Label = null
var _boss_hp_label: Label = null
var _boss_segments: Array[ColorRect] = []
var _boss_max_hp: int = 10
var _boss_current_hp: int = 10
var _custom_ammo_banner_text: String = ""
var _giant_shuriken_active: bool = false
var _regen_active: bool = false
var _regen_seconds_left: float = 0.0
var _last_max_ammo: int = 10
var _boss_intro_panel: PanelContainer = null
var _boss_intro_title: Label = null
var _boss_intro_sub: Label = null
var _boss_intro_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	revives_used_in_run = 0

	pause_btn.pressed.connect(_on_pause_pressed)
	pause_btn.gui_input.connect(_on_pause_gui_input)
	pause_resume_btn.pressed.connect(_on_pause_resume_pressed)
	pause_restart_btn.pressed.connect(_on_full_retry_pressed)
	pause_level_select_btn.pressed.connect(_on_level_select_pressed)
	pause_sfx_btn.pressed.connect(_on_sfx_toggle_pressed)

	death_revive_btn.pressed.connect(_on_revive_ad_pressed)
	death_ad_status.mouse_filter = Control.MOUSE_FILTER_STOP
	death_ad_status.gui_input.connect(_on_ad_status_gui_input)
	death_retry_btn.pressed.connect(_on_full_retry_pressed)
	death_level_select_btn.pressed.connect(_on_level_select_pressed)

	victory_next_stage_btn.pressed.connect(_on_next_stage_pressed)
	victory_replay_btn.pressed.connect(_on_full_retry_pressed)
	victory_level_select_btn.pressed.connect(_on_level_select_pressed)
	victory_modal_ok_btn.pressed.connect(_on_victory_modal_ok_pressed)

	if AdManager:
		AdManager.initialization_completed.connect(func(_ok): if death_overlay.visible: _update_death_ad_status())
		AdManager.rewarded_ad_loaded.connect(func(): if death_overlay.visible: _update_death_ad_status())
		AdManager.rewarded_ad_failed_to_load.connect(func(_t, _c, _m): if death_overlay.visible: _update_death_ad_status())
		AdManager.network_state_changed.connect(func(_n): if death_overlay.visible: _update_death_ad_status())

	_build_boss_health_bar_ui()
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
	var parts := title_text.split(":")
	if parts.size() >= 2:
		_stage_clear_subtitle = "%s COMPLETE" % parts[1].strip_edges()
	elif not title_text.strip_edges().is_empty():
		_stage_clear_subtitle = "%s COMPLETE" % title_text.strip_edges()


func set_stage_clear_subtitle(subtitle_text: String) -> void:
	_stage_clear_subtitle = subtitle_text


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if pause_overlay.visible:
			_on_pause_resume_pressed()
		elif not death_overlay.visible and not victory_overlay.visible:
			_on_pause_pressed()
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()


func connect_player(player: NinjaNightmarePlayer) -> void:
	_player_ref = player
	if not player.health_updated.is_connected(update_health):
		player.health_updated.connect(update_health)
	if not player.shuriken_ammo_updated.is_connected(update_shurikens):
		player.shuriken_ammo_updated.connect(update_shurikens)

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

	update_health(player.current_health, player.max_health)
	update_shurikens(player.shuriken_ammo, player.INITIAL_SHURIKENS)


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
	var btn_size := 78.0 if is_compact else (92.0 if vis_size.x <= 1020.0 else 102.0)
	var gap := 14.0 if is_compact else 16.0
	var left_edge := 14.0 if is_compact else 18.0
	var right_edge := 14.0 if is_compact else 18.0
	var bottom_edge := 12.0 if is_compact else 14.0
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

	var left_cluster_right: float = left_edge + btn_size * 2.0 + gap
	var right_cluster_left: float = vis_size.x - (right_edge + btn_size * 2.0 + gap)
	var top_bar_h: float = 40.0 if is_compact else 44.0
	if top_bar_panel:
		top_bar_panel.offset_bottom = top_bar_h
	_adjust_topbar_fonts(12 if is_compact else 14)

	return {
		"profile": profile,
		"viewport": vis_size,
		"button_size": btn_size,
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
	for lbl in [health_label, shuriken_label, targets_label, stage_label]:
		if lbl:
			lbl.add_theme_font_size_override("font_size", font_px)
	if pause_btn:
		pause_btn.add_theme_font_size_override("font_size", maxi(11, font_px - 1))


func reset_touch_controls() -> void:
	for btn in [left_btn, right_btn, shuriken_btn, jump_btn]:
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
	if victory_message_modal:
		victory_message_modal.visible = false
	hide_boss_intro_banner()
	if current_stage_id == 20:
		hide_boss_health_bar()


func update_health(current: int, max_amount: int) -> void:
	if not health_label:
		return
	health_label.text = "♥ LIFE: %d/%d" % [current, max_amount]
	health_label.add_theme_color_override("font_color", Color(0.24, 0.98, 0.65, 1.0) if current > 0 else Color(1.0, 0.25, 0.35, 1.0))


func update_shurikens(current: int, max_amount: int) -> void:
	_last_shuriken_ammo = current
	_last_max_ammo = maxi(1, max_amount)
	if shuriken_label:
		if _giant_shuriken_active:
			shuriken_label.text = "★ GIANT SHURIKEN: %d/%d" % [current, _last_max_ammo]
			shuriken_label.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0, 1.0))
		else:
			if _regen_active and current_stage_id == 20 and current < _last_max_ammo:
				shuriken_label.text = "✦ SHURIKENS: %d/%d (+%.1fs)" % [current, _last_max_ammo, _regen_seconds_left]
			else:
				shuriken_label.text = "✦ SHURIKENS: %d/%d" % [current, _last_max_ammo]
			if current <= 0:
				shuriken_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.4, 1.0))
			elif current <= 3:
				shuriken_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1.0))
			else:
				shuriken_label.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0, 1.0))
	_refresh_out_of_ammo_warning()


func update_shadow_bursts(_current: int, _max_amount: int) -> void:
	_refresh_out_of_ammo_warning()


func update_targets(eliminated: int, total: int) -> void:
	_last_enemies_eliminated = eliminated
	_last_total_enemies = total
	if targets_label:
		if eliminated >= total and total > 0:
			targets_label.text = "🎯 TARGETS: %d/%d (CLEAR)" % [eliminated, total]
			targets_label.add_theme_color_override("font_color", Color(0.24, 1.0, 0.72, 1.0))
		else:
			targets_label.text = "🎯 TARGETS: %d/%d" % [eliminated, total]
			targets_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
	_refresh_out_of_ammo_warning()


func set_stage_cleared(cleared: bool) -> void:
	_stage_cleared = cleared
	_refresh_out_of_ammo_warning()


func set_boss_mode(enabled: bool) -> void:
	_boss_mode = enabled
	if not enabled:
		hide_boss_health_bar()
	_refresh_out_of_ammo_warning()


func _build_boss_health_bar_ui() -> void:
	if _boss_bar_panel:
		return
	var panel := PanelContainer.new()
	panel.name = "BossHealthBar"
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -260.0
	panel.offset_right = 260.0
	panel.offset_top = 52.0
	panel.offset_bottom = 100.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.025, 0.06, 0.90)
	sb.set_border_width_all(2)
	sb.border_color = Color(1.0, 0.24, 0.42, 0.95)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 6.0
	panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var name_lbl := Label.new()
	name_lbl.text = "DRAGON NINJA"
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34, 1.0))
	hdr.add_child(name_lbl)

	var hp_lbl := Label.new()
	hp_lbl.text = "10 / 10"
	hp_lbl.add_theme_font_size_override("font_size", 12)
	hp_lbl.add_theme_color_override("font_color", Color(1.0, 0.46, 0.56, 1.0))
	hdr.add_child(hp_lbl)

	var seg_row := HBoxContainer.new()
	seg_row.add_theme_constant_override("separation", 4)
	vb.add_child(seg_row)

	add_child(panel)
	_boss_bar_panel = panel
	_boss_name_label = name_lbl
	_boss_hp_label = hp_lbl
	_boss_bar_panel.set_meta("seg_row", seg_row)


func setup_boss_health_bar(boss_name: String, max_hp: int) -> void:
	if not _boss_bar_panel:
		_build_boss_health_bar_ui()
	_boss_max_hp = maxi(1, max_hp)
	_boss_current_hp = _boss_max_hp
	_boss_name_label.text = boss_name
	var seg_row := _boss_bar_panel.get_meta("seg_row") as HBoxContainer
	for c in seg_row.get_children():
		c.queue_free()
	_boss_segments.clear()
	for i in range(_boss_max_hp):
		var seg := ColorRect.new()
		seg.custom_minimum_size = Vector2(0, 12)
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.color = Color(0.98, 0.20, 0.38, 1.0)
		seg_row.add_child(seg)
		_boss_segments.append(seg)
	_boss_bar_panel.visible = true
	update_boss_health(_boss_current_hp, _boss_max_hp)


func update_boss_health(current_hp: int, max_hp: int) -> void:
	_boss_max_hp = maxi(1, max_hp)
	var prev_hp := _boss_current_hp
	_boss_current_hp = clampi(current_hp, 0, _boss_max_hp)
	if _boss_hp_label:
		_boss_hp_label.text = "%d / %d" % [_boss_current_hp, _boss_max_hp]
	if _boss_bar_panel and _boss_current_hp < prev_hp:
		_boss_bar_panel.pivot_offset = _boss_bar_panel.size * 0.5
		var btw := create_tween()
		btw.tween_property(_boss_bar_panel, "scale", Vector2(1.03, 1.08), 0.06)
		btw.tween_property(_boss_bar_panel, "scale", Vector2.ONE, 0.14)
		var sb := _boss_bar_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.border_color = Color(1.0, 0.92, 0.62, 1.0)
			var bctw := create_tween()
			bctw.tween_property(sb, "border_color", Color(1.0, 0.24, 0.42, 0.95), 0.22)
	for i in range(_boss_segments.size()):
		var seg := _boss_segments[i]
		if not is_instance_valid(seg):
			continue
		if i < _boss_current_hp:
			seg.color = Color(1.0, 0.72, 0.16, 1.0) if _boss_current_hp <= 1 else Color(0.98, 0.20, 0.38, 1.0)
		elif i < prev_hp:
			seg.color = Color(1.0, 0.94, 0.76, 1.0)
			var tw := create_tween()
			tw.tween_property(seg, "color", Color(0.18, 0.08, 0.14, 0.85), 0.22)
		else:
			seg.color = Color(0.18, 0.08, 0.14, 0.85)


func hide_boss_health_bar() -> void:
	if _boss_bar_panel:
		_boss_bar_panel.visible = false


func get_boss_bar_visible() -> bool:
	return _boss_bar_panel != null and _boss_bar_panel.visible


func get_boss_segment_count() -> int:
	return _boss_segments.size()


func set_custom_ammo_banner_text(custom_text: String) -> void:
	_custom_ammo_banner_text = custom_text
	_refresh_out_of_ammo_warning()


func set_giant_shuriken_hud_state(active: bool) -> void:
	_giant_shuriken_active = active
	if shuriken_btn:
		shuriken_btn.modulate = Color(0.55, 1.0, 1.0, 1.0) if active else Color.WHITE
	update_shurikens(_last_shuriken_ammo, 1 if active else _last_max_ammo)


func set_shuriken_regen_progress(active: bool, seconds_left: float) -> void:
	_regen_active = active
	_regen_seconds_left = maxf(0.0, seconds_left)
	if shuriken_btn and not _giant_shuriken_active:
		shuriken_btn.modulate = Color(0.58, 0.72, 0.85, 0.70) if active else Color.WHITE
	update_shurikens(_last_shuriken_ammo, _last_max_ammo)


func show_boss_intro_banner(title_text: String, subtitle_text: String, duration: float = 2.4) -> void:
	if not _boss_intro_panel:
		_build_boss_intro_banner_ui()
	if _boss_intro_title:
		_boss_intro_title.text = title_text
	if _boss_intro_sub:
		_boss_intro_sub.text = subtitle_text
	if _boss_intro_tween and _boss_intro_tween.is_valid():
		_boss_intro_tween.kill()
	_boss_intro_panel.visible = true
	_boss_intro_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var hold := maxf(0.4, duration - 0.55)
	_boss_intro_tween = create_tween()
	_boss_intro_tween.tween_property(_boss_intro_panel, "modulate:a", 1.0, 0.22)
	_boss_intro_tween.tween_interval(hold)
	_boss_intro_tween.tween_property(_boss_intro_panel, "modulate:a", 0.0, 0.35)
	_boss_intro_tween.tween_callback(hide_boss_intro_banner)


func hide_boss_intro_banner() -> void:
	if _boss_intro_tween and _boss_intro_tween.is_valid():
		_boss_intro_tween.kill()
	if _boss_intro_panel:
		_boss_intro_panel.visible = false
		_boss_intro_panel.modulate = Color.WHITE


func _build_boss_intro_banner_ui() -> void:
	if _boss_intro_panel:
		return
	var panel := PanelContainer.new()
	panel.name = "BossIntroBanner"
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -280.0
	panel.offset_right = 280.0
	panel.offset_top = 114.0
	panel.offset_bottom = 182.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.015, 0.04, 0.86)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.98, 0.20, 0.36, 0.92)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)
	panel.add_child(vb)

	var t_lbl := Label.new()
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_size_override("font_size", 18)
	t_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38, 1.0))
	t_lbl.add_theme_color_override("font_outline_color", Color(0.18, 0.02, 0.06, 1.0))
	t_lbl.add_theme_constant_override("outline_size", 4)
	vb.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_lbl.add_theme_font_size_override("font_size", 12)
	s_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.64, 1.0))
	vb.add_child(s_lbl)

	add_child(panel)
	_boss_intro_panel = panel
	_boss_intro_title = t_lbl
	_boss_intro_sub = s_lbl


func _refresh_out_of_ammo_warning() -> void:
	if not out_of_ammo_banner:
		return
	if out_of_ammo_label:
		if not _custom_ammo_banner_text.is_empty():
			out_of_ammo_label.text = _custom_ammo_banner_text
		else:
			out_of_ammo_label.text = "RECOVER YOUR SHURIKEN" if _boss_mode else "OUT OF AMMO — OPEN PAUSE FOR FULL RETRY"
	out_of_ammo_banner.offset_top = 108.0 if _boss_mode else 50.0
	out_of_ammo_banner.offset_bottom = 136.0 if _boss_mode else 80.0
	var no_ammo := (_last_shuriken_ammo <= 0)
	var enemies_remain := (_last_total_enemies > 0) and (_last_enemies_eliminated < _last_total_enemies)
	out_of_ammo_banner.visible = no_ammo and enemies_remain and not _stage_cleared


func _on_pause_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		pause_btn.accept_event()
		_on_pause_pressed()


func _on_pause_pressed() -> void:
	if death_overlay.visible or victory_overlay.visible or pause_overlay.visible:
		return
	show_pause()


func show_pause() -> void:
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


func show_death_overlay() -> void:
	reset_touch_controls()
	pause_overlay.visible = false
	victory_overlay.visible = false
	death_retry_btn.disabled = false
	death_level_select_btn.disabled = false
	death_overlay.visible = true
	_update_death_ad_status()
	if GameManager and GameManager.can_revive_this_run():
		if AdManager and AdManager.is_ads_supported() and not AdManager.is_rewarded_ad_ready() and not AdManager.is_loading() and AdManager.is_plugin_initialized():
			AdManager.load_rewarded_ad()


func _update_death_ad_status() -> void:
	if not death_overlay or not death_overlay.visible:
		return

	if not AdManager or (not AdManager.is_ads_supported() and not AdManager.is_mock_mode()):
		death_revive_btn.disabled = true
		death_ad_status.text = AdManager.get_status_text() if AdManager else "Ad unavailable — use Restart Level"
		death_ad_status.add_theme_color_override("font_color", Color(0.82, 0.85, 0.92, 0.85))
		return

	if GameManager and not GameManager.can_revive_this_run():
		death_revive_btn.disabled = true
		death_ad_status.text = "Revive already used this run (1/1)"
		death_ad_status.add_theme_color_override("font_color", Color(0.82, 0.82, 0.88, 0.78))
		return

	if AdManager.is_rewarded_ad_ready():
		death_revive_btn.disabled = false
		death_ad_status.text = "Watch a short ad to revive here! (3s shield)"
		death_ad_status.add_theme_color_override("font_color", Color(0.5, 1.0, 0.65, 0.95))
	elif AdManager.is_initializing():
		death_revive_btn.disabled = true
		death_ad_status.text = "Initializing ad service..."
		death_ad_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 0.9))
	elif AdManager.is_loading():
		death_revive_btn.disabled = true
		death_ad_status.text = "Loading ad..."
		death_ad_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 0.9))
	else:
		death_revive_btn.disabled = true
		death_ad_status.text = AdManager.get_status_text()
		death_ad_status.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9, 0.85))


func _on_ad_status_gui_input(event: InputEvent) -> void:
	if AdManager and not AdManager.is_ads_supported() and not AdManager.is_mock_mode():
		return
	var is_click := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		is_click = true
	elif event is InputEventScreenTouch and event.pressed:
		is_click = true
	if is_click and AdManager and not AdManager.is_rewarded_ad_ready() and not AdManager.is_loading() and not AdManager.is_initializing():
		if AudioManager:
			AudioManager.play_sfx("click")
		death_ad_status.text = "Loading ad..."
		death_ad_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 0.9))
		AdManager.retry_load_ad()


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
	death_retry_btn.disabled = true
	death_ad_status.text = "Preparing ad..."
	death_ad_status.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4, 1.0))
	get_tree().paused = true

	var target_run_id: int = GameManager.current_run_id if GameManager else -1
	var target_token: int = current_session_token
	var started := AdManager.show_rewarded_ad_for_revive(
		func(): _on_revive_reward_granted(target_run_id, target_token),
		func(reason: String): _on_revive_ad_failed(reason, target_run_id, target_token)
	)
	if not started:
		get_tree().paused = false
		death_retry_btn.disabled = false
		_update_death_ad_status()


func _on_revive_reward_granted(expected_run_id: int, expected_session_token: int) -> void:
	if not is_inside_tree():
		return
	if expected_run_id != -1 and (not GameManager or GameManager.current_run_id != expected_run_id):
		return
	if expected_session_token != current_session_token:
		return
	if revives_used_in_run >= 1 or (GameManager and not GameManager.can_revive_this_run()):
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
	death_retry_btn.disabled = false
	get_tree().paused = false
	reset_touch_controls()
	rewarded_revive_requested.emit()


func _on_revive_ad_failed(reason: String, expected_run_id: int = -1, expected_session_token: int = -1) -> void:
	if expected_run_id != -1 and (not GameManager or GameManager.current_run_id != expected_run_id):
		return
	if expected_session_token != -1 and expected_session_token != current_session_token:
		return
	get_tree().paused = false
	death_retry_btn.disabled = false
	_update_death_ad_status()
	death_ad_status.text = reason
	death_ad_status.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45, 1.0))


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


func show_victory_overlay(stars: int, shurikens_left: int, _bursts_left: int, enemies_killed: int, total_enemies: int) -> void:
	set_stage_cleared(true)
	reset_touch_controls()
	pause_overlay.visible = false
	death_overlay.visible = false
	if victory_message_modal:
		victory_message_modal.visible = false

	hide_boss_intro_banner()
	if current_stage_id == 20:
		hide_boss_health_bar()
	if victory_title:
		if current_stage_id == 10:
			victory_title.text = "WORLD 2 CLEARED!"
		elif current_stage_id == 15:
			victory_title.text = "WORLD 3 CLEARED!"
		elif current_stage_id == 20:
			victory_title.text = "WORLD 4 CLEARED!"
		else:
			victory_title.text = "STAGE %d CLEARED!" % current_stage_id
	if victory_stars_label:
		var clamped := clampi(stars, 1, 3)
		if clamped == 3:
			victory_stars_label.text = "★ ★ ★"
			victory_stars_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15, 1.0))
		elif clamped == 2:
			victory_stars_label.text = "★ ★ ☆"
			victory_stars_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.25, 1.0))
		else:
			victory_stars_label.text = "★ ☆ ☆"
			victory_stars_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9, 1.0))

	if victory_stats_label:
		var rating_txt := "PERFECT CLEAR! (NO REVIVES)" if stars >= 3 else "REVIVED CLEAR (2 STARS)"
		if current_stage_id == 10:
			victory_stats_label.text = "BAMBOO SHRINE CONQUERED — DRAGON NINJA DEFEATED!\nWORLD 2 COMPLETE  |  %s" % rating_txt
		elif current_stage_id == 15:
			victory_stats_label.text = "SHADOW EMPIRE CONQUERED — THE LAST FORTRESS CLEARED!\nTARGETS: %d / %d  |  SHURIKENS: %d\nWORLD 3 COMPLETE  |  %s" % [
				enemies_killed, total_enemies, shurikens_left, rating_txt
			]
		elif current_stage_id == 20:
			victory_stats_label.text = "CURSE OF THE NINE TAILS CONQUERED — KYUUBI DEFEATED!\nWORLD 4 COMPLETE  |  %s" % rating_txt
		else:
			victory_stats_label.text = "%s\nTARGETS: %d / %d  |  SHURIKENS: %d\n%s" % [
				_stage_clear_subtitle, enemies_killed, total_enemies, shurikens_left, rating_txt
			]
	victory_overlay.visible = true


func _on_next_stage_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	var next_stage := current_stage_id + 1
	if next_stage > HIGHEST_IMPLEMENTED_STAGE and victory_message_modal:
		if current_stage_id == 10:
			if victory_modal_title:
				victory_modal_title.text = "WORLD 3 COMING SOON"
			if victory_modal_label:
				victory_modal_label.text = "World 2: Bamboo Shrine is complete! World 3 (Stages 11–15) is planned for future milestones."
		elif current_stage_id == 20:
			if victory_modal_title:
				victory_modal_title.text = "WORLD 4 CONQUERED!"
			if victory_modal_label:
				victory_modal_label.text = "You have defeated KYUUBI — THE NINE-TAILED FOX and cleared all 20 stages of Ninja Nightmare!"
		else:
			if victory_modal_title:
				victory_modal_title.text = "STAGE %d IN PROGRESS" % next_stage
			if victory_modal_label:
				victory_modal_label.text = "Stage %d is planned for future milestones. Replay Stages 1–%d for now!" % [next_stage, HIGHEST_IMPLEMENTED_STAGE]
		victory_message_modal.visible = true
		return

	if next_stage >= 2 and next_stage <= HIGHEST_IMPLEMENTED_STAGE:
		var tree := get_tree()
		if tree and tree.current_scene and ("TestRunner" in tree.current_scene.name):
			return
		if AdManager:
			AdManager.cancel_current_transaction()
		hide_all_overlays()
		if tree:
			tree.paused = false
			var next_scene := LEVEL_2_SCENE
			if next_stage == 3:
				next_scene = LEVEL_3_SCENE
			elif next_stage == 4:
				next_scene = LEVEL_4_SCENE
			elif next_stage == 5:
				next_scene = LEVEL_5_SCENE
			elif next_stage == 6:
				next_scene = LEVEL_6_SCENE
			elif next_stage == 7:
				next_scene = LEVEL_7_SCENE
			elif next_stage == 8:
				next_scene = LEVEL_8_SCENE
			elif next_stage == 9:
				next_scene = LEVEL_9_SCENE
			elif next_stage == 10:
				next_scene = LEVEL_10_SCENE
			elif next_stage == 11:
				next_scene = LEVEL_11_SCENE
			elif next_stage == 12:
				next_scene = LEVEL_12_SCENE
			elif next_stage == 13:
				next_scene = LEVEL_13_SCENE
			elif next_stage == 14:
				next_scene = LEVEL_14_SCENE
			elif next_stage == 15:
				next_scene = LEVEL_15_SCENE
			elif next_stage == 16:
				next_scene = LEVEL_16_SCENE
			elif next_stage == 17:
				next_scene = LEVEL_17_SCENE
			elif next_stage == 18:
				next_scene = LEVEL_18_SCENE
			elif next_stage == 19:
				next_scene = LEVEL_19_SCENE
			elif next_stage == 20:
				next_scene = LEVEL_20_SCENE
			tree.change_scene_to_file(next_scene)


func _on_victory_modal_ok_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	if victory_message_modal:
		victory_message_modal.visible = false
