class_name ColHUD
extends CanvasLayer

## 2D Side-Scrolling Arcade HUD for Castle of Lies:
## - Top bar: ENEMIES defeated counter (gate unlock progress), Stage Title, PAUSE (no attempt/death counters)
## - Classic 4-button arcade Touch controls matching Bullet Betrayal / Coin Hell / Ninja Nightmare:
##   Left, Right (bottom-left) + Sword Attack, Jump (bottom-right). ZERO shield or deflect controls.
## - Pause, Rewarded-Ad Continue (1 per stage run) + normal Retry Death overlay, and Victory overlay.

signal rewarded_revive_requested
signal full_retry_requested
signal menu_requested
signal arcade_requested

const HIGHEST_IMPLEMENTED_STAGE: int = 5
const LEVEL_SCENES: Dictionary = {
	1: "res://scenes/castle_of_lies/col_level_1.tscn",
	2: "res://scenes/castle_of_lies/col_level_2.tscn",
	3: "res://scenes/castle_of_lies/col_level_3.tscn",
	4: "res://scenes/castle_of_lies/col_level_4.tscn",
	5: "res://scenes/castle_of_lies/col_level_5.tscn",
}
const STAGE_SEALED_MESSAGE: String = "Stage %d is sealed for now. World 2 (Stage 6 onward) will unlock in upcoming development."

@export var current_stage_id: int = 1

@onready var top_bar_panel: PanelContainer = $TopBar
@onready var enemies_label: Label = $TopBar/Margin/HBox/EnemiesBox/EnemiesLabel
@onready var stage_label: Label = $TopBar/Margin/HBox/StageBox/StageLabel
@onready var pause_btn: Button = $TopBar/Margin/HBox/PauseBtn

# Classic 4-button arcade Touch controls: Left, Right (bottom-left) + Sword, Jump (bottom-right)
@onready var touch_controls: Control = $TouchControls
@onready var left_btn: TouchButton = $TouchControls/LeftBtn
@onready var right_btn: TouchButton = $TouchControls/RightBtn
@onready var blade_btn: TouchButton = $TouchControls/BladeBtn
@onready var jump_btn: TouchButton = $TouchControls/JumpBtn

# Overlays
@onready var pause_overlay: Control = $Overlays/PauseOverlay
@onready var pause_resume_btn: Button = $Overlays/PauseOverlay/Panel/VBox/ResumeBtn
@onready var pause_restart_btn: Button = $Overlays/PauseOverlay/Panel/VBox/RestartBtn
@onready var pause_level_select_btn: Button = $Overlays/PauseOverlay/Panel/VBox/LevelSelectBtn
@onready var pause_sfx_btn: Button = $Overlays/PauseOverlay/Panel/VBox/SfxBtn

@onready var death_overlay: Control = $Overlays/DeathOverlay
@onready var death_reason_label: Label = $Overlays/DeathOverlay/Panel/VBox/ReasonLabel
@onready var death_revive_btn: Button = $Overlays/DeathOverlay/Panel/VBox/ReviveBtn
@onready var death_ad_status: Label = $Overlays/DeathOverlay/Panel/VBox/AdStatusLabel
@onready var death_retry_btn: Button = $Overlays/DeathOverlay/Panel/VBox/RetryBtn
@onready var death_level_select_btn: Button = $Overlays/DeathOverlay/Panel/VBox/LevelSelectBtn

@onready var victory_overlay: Control = $Overlays/VictoryOverlay
@onready var victory_title: Label = $Overlays/VictoryOverlay/Panel/VBox/Title
@onready var victory_stars_label: Label = $Overlays/VictoryOverlay/Panel/VBox/StarsLabel
@onready var victory_stats_label: Label = $Overlays/VictoryOverlay/Panel/VBox/StatsLabel
@onready var victory_next_stage_btn: Button = $Overlays/VictoryOverlay/Panel/VBox/NextStageBtn
@onready var victory_replay_btn: Button = $Overlays/VictoryOverlay/Panel/VBox/ReplayBtn
@onready var victory_level_select_btn: Button = $Overlays/VictoryOverlay/Panel/VBox/LevelSelectBtn

@onready var victory_modal: Control = $Overlays/VictoryOverlay/MessageModal
@onready var victory_modal_title: Label = $Overlays/VictoryOverlay/MessageModal/Panel/VBox/TitleLabel
@onready var victory_modal_label: Label = $Overlays/VictoryOverlay/MessageModal/Panel/VBox/MessageLabel
@onready var victory_modal_ok_btn: Button = $Overlays/VictoryOverlay/MessageModal/Panel/VBox/OkButton

var _player_ref: ColPlayer = null
var _stage_cleared: bool = false
var _stage_clear_prefix: String = "FORGOTTEN ENTRANCE"
var current_session_token: int = 1
var revives_used_in_run: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	revives_used_in_run = 0
	_hide_all_overlays()
	_wire_buttons()
	_connect_ad_manager()
	_update_sfx_button_text()
	get_viewport().size_changed.connect(_update_responsive_layout)
	call_deferred("_update_responsive_layout")


func _exit_tree() -> void:
	reset_touch_controls()
	if AdManager:
		if AdManager.initialization_completed.is_connected(_on_ad_init_updated):
			AdManager.initialization_completed.disconnect(_on_ad_init_updated)
		if AdManager.rewarded_ad_loaded.is_connected(_on_ad_state_updated):
			AdManager.rewarded_ad_loaded.disconnect(_on_ad_state_updated)
		if AdManager.rewarded_ad_failed_to_load.is_connected(_on_ad_load_failed):
			AdManager.rewarded_ad_failed_to_load.disconnect(_on_ad_load_failed)
		if AdManager.network_state_changed.is_connected(_on_ad_init_updated):
			AdManager.network_state_changed.disconnect(_on_ad_init_updated)
		AdManager.cancel_current_transaction()
	if get_viewport() and get_viewport().size_changed.is_connected(_update_responsive_layout):
		get_viewport().size_changed.disconnect(_update_responsive_layout)


func _connect_ad_manager() -> void:
	if not AdManager:
		return
	if not AdManager.initialization_completed.is_connected(_on_ad_init_updated):
		AdManager.initialization_completed.connect(_on_ad_init_updated)
	if not AdManager.rewarded_ad_loaded.is_connected(_on_ad_state_updated):
		AdManager.rewarded_ad_loaded.connect(_on_ad_state_updated)
	if not AdManager.rewarded_ad_failed_to_load.is_connected(_on_ad_load_failed):
		AdManager.rewarded_ad_failed_to_load.connect(_on_ad_load_failed)
	if not AdManager.network_state_changed.is_connected(_on_ad_init_updated):
		AdManager.network_state_changed.connect(_on_ad_init_updated)


func _on_ad_state_updated() -> void:
	if death_overlay and death_overlay.visible:
		_update_death_ad_status()


func _on_ad_init_updated(_flag: bool) -> void:
	_on_ad_state_updated()


func _on_ad_load_failed(_t: int, _c: Variant, _m: String) -> void:
	_on_ad_state_updated()


func _wire_buttons() -> void:
	if pause_btn:
		pause_btn.pressed.connect(open_pause_menu)
	if pause_resume_btn:
		pause_resume_btn.pressed.connect(close_pause_menu)
	if pause_restart_btn:
		pause_restart_btn.pressed.connect(_on_retry_pressed)
	if pause_level_select_btn:
		pause_level_select_btn.pressed.connect(_on_menu_pressed)
	if pause_sfx_btn:
		pause_sfx_btn.pressed.connect(_on_sfx_pressed)

	if death_revive_btn:
		death_revive_btn.pressed.connect(_on_revive_ad_pressed)
	if death_ad_status:
		death_ad_status.mouse_filter = Control.MOUSE_FILTER_STOP
		death_ad_status.gui_input.connect(_on_ad_status_gui_input)
	if death_retry_btn:
		death_retry_btn.pressed.connect(_on_retry_pressed)
	if death_level_select_btn:
		death_level_select_btn.pressed.connect(_on_menu_pressed)

	if victory_next_stage_btn:
		victory_next_stage_btn.pressed.connect(_on_next_stage_pressed)
	if victory_replay_btn:
		victory_replay_btn.pressed.connect(_on_retry_pressed)
	if victory_level_select_btn:
		victory_level_select_btn.pressed.connect(_on_menu_pressed)
	if victory_modal_ok_btn:
		victory_modal_ok_btn.pressed.connect(func():
			if AudioManager:
				AudioManager.play_sfx("click")
			if victory_modal:
				victory_modal.visible = false
		)

	if left_btn:
		left_btn.button_down.connect(func():
			if _can_accept_touch_input():
				_player_ref.touch_left = true
		)
		left_btn.button_up.connect(func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_left = false
		)
	if right_btn:
		right_btn.button_down.connect(func():
			if _can_accept_touch_input():
				_player_ref.touch_right = true
		)
		right_btn.button_up.connect(func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_right = false
		)
	if blade_btn:
		blade_btn.button_down.connect(func():
			if _can_accept_touch_input():
				_player_ref.touch_attack_just_pressed = true
		)
	if jump_btn:
		jump_btn.button_down.connect(func():
			if _can_accept_touch_input():
				_player_ref.touch_jump = true
				_player_ref.touch_jump_just_pressed = true
		)
		jump_btn.button_up.connect(func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_jump = false
				_player_ref.touch_jump_just_released = true
		)


func _can_accept_touch_input() -> bool:
	if not is_instance_valid(_player_ref) or not _player_ref.is_alive or _player_ref.input_disabled:
		return false
	if touch_controls and not touch_controls.visible:
		return false
	if get_tree() and get_tree().paused:
		return false
	return true


func reset_touch_controls() -> void:
	for btn in [left_btn, right_btn, blade_btn, jump_btn]:
		if btn and is_instance_valid(btn):
			btn.reset()
	if is_instance_valid(_player_ref):
		_player_ref.clear_touch_inputs()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if death_overlay and death_overlay.visible:
			return
		if victory_overlay and victory_overlay.visible:
			return
		if pause_overlay and pause_overlay.visible:
			close_pause_menu()
		else:
			open_pause_menu()
		get_viewport().set_input_as_handled()


func connect_player(player: ColPlayer) -> void:
	if is_instance_valid(_player_ref) and _player_ref.player_died.is_connected(_on_connected_player_died):
		_player_ref.player_died.disconnect(_on_connected_player_died)
	_player_ref = player
	if is_instance_valid(_player_ref) and not _player_ref.player_died.is_connected(_on_connected_player_died):
		_player_ref.player_died.connect(_on_connected_player_died)


func _on_connected_player_died(_cause: String) -> void:
	reset_touch_controls()


func set_session_token(token: int) -> void:
	current_session_token = token


func set_stage_title(title: String) -> void:
	if stage_label:
		stage_label.text = title
	var parts := title.split(":")
	if parts.size() >= 2:
		_stage_clear_prefix = parts[1].strip_edges()
	elif not title.strip_edges().is_empty():
		_stage_clear_prefix = title.strip_edges()


func update_enemies(defeated: int, total: int) -> void:
	if not enemies_label:
		return
	var unlocked := total > 0 and defeated >= total
	enemies_label.text = "ENEMIES: %d/%d" % [defeated, total]
	enemies_label.add_theme_color_override(
		"font_color",
		Color(0.32, 0.98, 0.65) if unlocked else Color(1.0, 0.68, 0.44)
	)


func prepare_for_run() -> void:
	_stage_cleared = false
	_hide_all_overlays()
	reset_touch_controls()
	if touch_controls:
		touch_controls.visible = true


func _hide_all_overlays() -> void:
	if pause_overlay:
		pause_overlay.visible = false
	if death_overlay:
		death_overlay.visible = false
	if victory_overlay:
		victory_overlay.visible = false
	if victory_modal:
		victory_modal.visible = false


func open_pause_menu() -> void:
	if _stage_cleared:
		return
	if AudioManager:
		AudioManager.play_sfx("click")
	reset_touch_controls()
	_update_sfx_button_text()
	if pause_overlay:
		pause_overlay.visible = true
	if touch_controls:
		touch_controls.visible = false
	if get_tree():
		get_tree().paused = true


func close_pause_menu() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	reset_touch_controls()
	if pause_overlay:
		pause_overlay.visible = false
	if touch_controls:
		touch_controls.visible = true
	if get_tree():
		get_tree().paused = false


func show_death_overlay(reason: String = "Slain in the Castle") -> void:
	if _stage_cleared:
		return
	reset_touch_controls()
	if death_reason_label:
		death_reason_label.text = reason if not reason.is_empty() else "Slain in the Castle"
	if death_retry_btn:
		death_retry_btn.disabled = false
	if death_level_select_btn:
		death_level_select_btn.disabled = false
	if death_overlay:
		death_overlay.visible = true
	if touch_controls:
		touch_controls.visible = false
	if get_tree():
		get_tree().paused = true
	_update_death_ad_status()
	if _can_use_rewarded_revive():
		if AdManager and AdManager.is_ads_supported() and not AdManager.is_rewarded_ad_ready() and not AdManager.is_loading() and AdManager.is_plugin_initialized():
			AdManager.load_rewarded_ad()


func _can_use_rewarded_revive() -> bool:
	if revives_used_in_run >= 1:
		return false
	if GameManager and not GameManager.can_revive_this_run():
		return false
	return true


func _update_death_ad_status() -> void:
	if not death_overlay or not death_overlay.visible or not death_revive_btn or not death_ad_status:
		return

	if not AdManager or (not AdManager.is_ads_supported() and not AdManager.is_mock_mode()):
		death_revive_btn.disabled = true
		death_ad_status.text = AdManager.get_status_text() if AdManager else "Ad unavailable — tap Retry to restart"
		death_ad_status.add_theme_color_override("font_color", Color(0.82, 0.85, 0.92, 0.85))
		return

	if not _can_use_rewarded_revive():
		death_revive_btn.disabled = true
		death_ad_status.text = "Revive already used this run (1/1)"
		death_ad_status.add_theme_color_override("font_color", Color(0.82, 0.82, 0.88, 0.78))
		return

	if AdManager.is_rewarded_ad_ready():
		death_revive_btn.disabled = false
		death_ad_status.text = "Watch a short ad to continue here!"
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
		if death_ad_status:
			death_ad_status.text = "Loading ad..."
			death_ad_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 0.9))
		AdManager.retry_load_ad()


func _on_revive_ad_pressed() -> void:
	if not AdManager or (not AdManager.is_ads_supported() and not AdManager.is_mock_mode()):
		_update_death_ad_status()
		return
	if not _can_use_rewarded_revive():
		_update_death_ad_status()
		return
	if not _player_ref or not is_instance_valid(_player_ref) or _player_ref.is_alive:
		_update_death_ad_status()
		return

	if AudioManager:
		AudioManager.play_sfx("click")
	if death_revive_btn:
		death_revive_btn.disabled = true
	if death_retry_btn:
		death_retry_btn.disabled = true
	if death_ad_status:
		death_ad_status.text = "Preparing ad..."
		death_ad_status.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4, 1.0))
	if get_tree():
		get_tree().paused = true

	var target_run_id: int = GameManager.current_run_id if GameManager else -1
	var target_token: int = current_session_token
	var started := AdManager.show_rewarded_ad_for_revive(
		func(): _on_revive_reward_granted(target_run_id, target_token),
		func(reason: String): _on_revive_ad_failed(reason, target_run_id, target_token)
	)
	if not started:
		if death_retry_btn:
			death_retry_btn.disabled = false
		_update_death_ad_status()


func _on_revive_reward_granted(expected_run_id: int, expected_session_token: int) -> void:
	if not is_inside_tree():
		return
	if expected_run_id != -1 and (not GameManager or GameManager.current_run_id != expected_run_id):
		return
	if expected_session_token != current_session_token:
		return
	if not _can_use_rewarded_revive():
		_update_death_ad_status()
		return
	if not _player_ref or not is_instance_valid(_player_ref) or _player_ref.is_alive:
		if get_tree():
			get_tree().paused = false
		if death_overlay:
			death_overlay.visible = false
		return

	revives_used_in_run += 1
	if GameManager:
		GameManager.revives_used_this_run += 1

	if death_overlay:
		death_overlay.visible = false
	reset_touch_controls()
	if touch_controls:
		touch_controls.visible = true
	if death_revive_btn:
		death_revive_btn.disabled = false
	if death_retry_btn:
		death_retry_btn.disabled = false
	if get_tree():
		get_tree().paused = false
	rewarded_revive_requested.emit()


func _on_revive_ad_failed(reason: String, expected_run_id: int = -1, expected_session_token: int = -1) -> void:
	if expected_run_id != -1 and (not GameManager or GameManager.current_run_id != expected_run_id):
		return
	if expected_session_token != -1 and expected_session_token != current_session_token:
		return
	if death_retry_btn:
		death_retry_btn.disabled = false
	_update_death_ad_status()
	if death_ad_status:
		death_ad_status.text = reason
		death_ad_status.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45, 1.0))


func show_victory_overlay(earned_stars: int, enemies_defeated: int = 0) -> void:
	_stage_cleared = true
	_hide_all_overlays()
	if touch_controls:
		touch_controls.visible = false
	reset_touch_controls()
	if victory_title:
		victory_title.text = "STAGE %d CLEARED!" % current_stage_id
	if victory_stars_label:
		var filled := clampi(earned_stars, 1, 3)
		var star_parts: Array[String] = []
		for idx in range(3):
			star_parts.append("★" if idx < filled else "☆")
		victory_stars_label.text = " ".join(star_parts)
	if victory_stats_label:
		victory_stats_label.text = "%s CLEARED (%d FOES SLAIN)" % [_stage_clear_prefix, enemies_defeated]
	if victory_overlay:
		victory_overlay.visible = true
	if get_tree():
		get_tree().paused = true


func _on_retry_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	if AdManager:
		AdManager.cancel_current_transaction()
	reset_touch_controls()
	_hide_all_overlays()
	if get_tree():
		get_tree().paused = false
	full_retry_requested.emit()


func _on_menu_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	if AdManager:
		AdManager.cancel_current_transaction()
	reset_touch_controls()
	if get_tree():
		get_tree().paused = false
	menu_requested.emit()


func _on_next_stage_pressed() -> void:
	var next_stage := current_stage_id + 1
	if next_stage <= HIGHEST_IMPLEMENTED_STAGE and LEVEL_SCENES.has(next_stage):
		if AudioManager:
			AudioManager.play_sfx("click")
		var tree := get_tree()
		if tree and tree.current_scene and ("TestRunner" in tree.current_scene.name):
			return
		if AdManager:
			AdManager.cancel_current_transaction()
		reset_touch_controls()
		_hide_all_overlays()
		if tree:
			tree.paused = false
			tree.change_scene_to_file(str(LEVEL_SCENES[next_stage]))
		return
	if AudioManager:
		AudioManager.play_sfx("warning")
	if victory_modal_title:
		victory_modal_title.text = "STAGE %d SEALED" % next_stage
	if victory_modal_label:
		victory_modal_label.text = STAGE_SEALED_MESSAGE % next_stage
	if victory_modal:
		victory_modal.visible = true


func _on_sfx_pressed() -> void:
	if SaveManager:
		SaveManager.sfx_enabled = not SaveManager.sfx_enabled
		SaveManager.save_data()
	_update_sfx_button_text()
	if AudioManager and SaveManager and SaveManager.sfx_enabled:
		AudioManager.play_sfx("click")


func _update_sfx_button_text() -> void:
	if pause_sfx_btn and SaveManager:
		pause_sfx_btn.text = "SFX: ON" if SaveManager.sfx_enabled else "SFX: OFF"


func _update_responsive_layout() -> void:
	if not touch_controls:
		return
	var vp := get_viewport()
	if not vp:
		return
	var vp_size := vp.get_visible_rect().size
	var compact := vp_size.x < 700.0
	var btn_sz := 92.0 if compact else 104.0
	var pad_left := 16.0 if compact else 20.0
	var pad_right := 24.0 if compact else 32.0
	var pad_bot := 16.0 if compact else 20.0
	var gap := 16.0 if compact else 20.0

	if left_btn:
		left_btn.offset_left = pad_left
		left_btn.offset_right = pad_left + btn_sz
		left_btn.offset_top = -pad_bot - btn_sz
		left_btn.offset_bottom = -pad_bot
	if right_btn:
		right_btn.offset_left = pad_left + btn_sz + gap
		right_btn.offset_right = pad_left + btn_sz * 2.0 + gap
		right_btn.offset_top = -pad_bot - btn_sz
		right_btn.offset_bottom = -pad_bot
	if jump_btn:
		jump_btn.offset_right = -pad_right
		jump_btn.offset_left = -pad_right - btn_sz
		jump_btn.offset_top = -pad_bot - btn_sz
		jump_btn.offset_bottom = -pad_bot
	if blade_btn:
		blade_btn.offset_right = -pad_right - btn_sz - gap
		blade_btn.offset_left = -pad_right - btn_sz * 2.0 - gap
		blade_btn.offset_top = -pad_bot - btn_sz
		blade_btn.offset_bottom = -pad_bot


func get_touch_layout_metrics() -> Dictionary:
	var buttons := 0
	if touch_controls:
		for c in touch_controls.get_children():
			if c is BaseButton:
				buttons += 1
	return {
		"button_count": buttons,
		"left_size": left_btn.size if left_btn else Vector2.ZERO,
		"right_size": right_btn.size if right_btn else Vector2.ZERO,
		"blade_size": blade_btn.size if blade_btn else Vector2.ZERO,
		"jump_size": jump_btn.size if jump_btn else Vector2.ZERO,
	}
