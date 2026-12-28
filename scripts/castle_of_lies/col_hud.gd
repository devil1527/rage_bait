class_name ColHUD
extends CanvasLayer

## 2D Side-Scrolling Arcade HUD for Castle of Lies:
## - Top bar: DEFLECT status, ENEMIES defeated counter (gate unlock progress), ATTEMPT #, Stage Title, PAUSE
## - Touch controls: Left, Right, Blade Deflection, Shadow Blade Attack, Jump (NO guns/shurikens/physical shield)
## - Pause, instant-Retry Death (no ads), and Victory overlays.

signal full_retry_requested
signal menu_requested
signal arcade_requested

const STAGE_2_MESSAGE: String = "Stage 1 cleared! Stage 2 onward will unlock after playtest approval."

@export var current_stage_id: int = 1

@onready var top_bar_panel: PanelContainer = $TopBar
@onready var deflect_label: Label = $TopBar/Margin/HBox/DeflectBox/DeflectLabel
@onready var enemies_label: Label = $TopBar/Margin/HBox/EnemiesBox/EnemiesLabel
@onready var attempts_label: Label = $TopBar/Margin/HBox/AttemptsBox/AttemptsLabel
@onready var stage_label: Label = $TopBar/Margin/HBox/StageBox/StageLabel
@onready var pause_btn: Button = $TopBar/Margin/HBox/PauseBtn

# Touch controls: Left, Right (bottom-left) + Deflect, Blade Attack, Jump (bottom-right)
@onready var touch_controls: Control = $TouchControls
@onready var left_btn: TouchButton = $TouchControls/LeftBtn
@onready var right_btn: TouchButton = $TouchControls/RightBtn
@onready var deflect_btn: TouchButton = $TouchControls/DeflectBtn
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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hide_all_overlays()
	_wire_buttons()
	_update_sfx_button_text()
	get_viewport().size_changed.connect(_update_responsive_layout)
	call_deferred("_update_responsive_layout")


func _exit_tree() -> void:
	if get_viewport() and get_viewport().size_changed.is_connected(_update_responsive_layout):
		get_viewport().size_changed.disconnect(_update_responsive_layout)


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
			if is_instance_valid(_player_ref):
				_player_ref.touch_left = true
		)
		left_btn.button_up.connect(func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_left = false
		)
	if right_btn:
		right_btn.button_down.connect(func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_right = true
		)
		right_btn.button_up.connect(func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_right = false
		)
	if deflect_btn:
		deflect_btn.button_down.connect(func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_deflect_just_pressed = true
		)
	if blade_btn:
		blade_btn.button_down.connect(func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_attack_just_pressed = true
		)
	if jump_btn:
		jump_btn.button_down.connect(func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_jump = true
				_player_ref.touch_jump_just_pressed = true
		)
		jump_btn.button_up.connect(func():
			if is_instance_valid(_player_ref):
				_player_ref.touch_jump = false
				_player_ref.touch_jump_just_released = true
		)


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
	if _player_ref and is_instance_valid(_player_ref):
		if _player_ref.deflect_state_changed.is_connected(_on_player_deflect_state_changed):
			_player_ref.deflect_state_changed.disconnect(_on_player_deflect_state_changed)
	_player_ref = player
	if _player_ref:
		_player_ref.deflect_state_changed.connect(_on_player_deflect_state_changed)
		_on_player_deflect_state_changed(_player_ref.is_deflect_active, _player_ref.get_deflect_cooldown_remaining())


func set_stage_title(title: String) -> void:
	if stage_label:
		stage_label.text = title


func set_attempts(count: int) -> void:
	if attempts_label:
		attempts_label.text = "ATTEMPT #%d" % maxi(1, count)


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
	if touch_controls:
		touch_controls.visible = true
	if _player_ref and is_instance_valid(_player_ref):
		_on_player_deflect_state_changed(_player_ref.is_deflect_active, _player_ref.get_deflect_cooldown_remaining())


func _on_player_deflect_state_changed(is_active: bool, cooldown_remaining: float) -> void:
	if deflect_btn:
		if is_active:
			deflect_btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
		elif cooldown_remaining > 0.0:
			deflect_btn.modulate = Color(0.45, 0.50, 0.62, 0.72)
		else:
			deflect_btn.modulate = Color.WHITE
	if deflect_label:
		if is_active:
			deflect_label.text = "DEFLECT: PARRY!"
			deflect_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.56))
		elif cooldown_remaining > 0.05:
			deflect_label.text = "DEFLECT: %.1fs" % cooldown_remaining
			deflect_label.add_theme_color_override("font_color", Color(0.68, 0.70, 0.80))
		else:
			deflect_label.text = "DEFLECT: READY"
			deflect_label.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))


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
	if _player_ref and is_instance_valid(_player_ref):
		_player_ref.clear_touch_inputs()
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
	if pause_overlay:
		pause_overlay.visible = false
	if touch_controls:
		touch_controls.visible = true
	if get_tree():
		get_tree().paused = false


func show_death_overlay(reason: String = "Slain in the Castle") -> void:
	if _stage_cleared:
		return
	if _player_ref and is_instance_valid(_player_ref):
		_player_ref.clear_touch_inputs()
	if death_reason_label:
		death_reason_label.text = reason if not reason.is_empty() else "Slain in the Castle"
	if death_overlay:
		death_overlay.visible = true
	if touch_controls:
		touch_controls.visible = false
	if get_tree():
		get_tree().paused = true


func show_victory_overlay(earned_stars: int, attempts: int, enemies_defeated: int = 0) -> void:
	_stage_cleared = true
	_hide_all_overlays()
	if touch_controls:
		touch_controls.visible = false
	if _player_ref and is_instance_valid(_player_ref):
		_player_ref.clear_touch_inputs()
	if victory_title:
		victory_title.text = "STAGE %d CLEARED!" % current_stage_id
	if victory_stars_label:
		var filled := clampi(earned_stars, 1, 3)
		var star_parts: Array[String] = []
		for idx in range(3):
			star_parts.append("★" if idx < filled else "☆")
		victory_stars_label.text = " ".join(star_parts)
	if victory_stats_label:
		victory_stats_label.text = "FORGOTTEN ENTRANCE CLEARED (%d FOES SLAIN)\nATTEMPTS THIS SESSION: %d" % [enemies_defeated, maxi(1, attempts)]
	if victory_overlay:
		victory_overlay.visible = true
	if get_tree():
		get_tree().paused = true


func _on_retry_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	_hide_all_overlays()
	if get_tree():
		get_tree().paused = false
	full_retry_requested.emit()


func _on_menu_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	if get_tree():
		get_tree().paused = false
	menu_requested.emit()


func _on_next_stage_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("warning")
	if victory_modal_title:
		victory_modal_title.text = "STAGE 2 SEALED"
	if victory_modal_label:
		victory_modal_label.text = STAGE_2_MESSAGE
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
	var btn_sz := 68.0 if compact else 82.0
	var pad := 12.0 if compact else 16.0
	var gap := 12.0 if compact else 14.0

	if left_btn:
		left_btn.offset_left = pad
		left_btn.offset_right = pad + btn_sz
		left_btn.offset_top = -pad - btn_sz
		left_btn.offset_bottom = -pad
	if right_btn:
		right_btn.offset_left = pad + btn_sz + gap
		right_btn.offset_right = pad + btn_sz * 2.0 + gap
		right_btn.offset_top = -pad - btn_sz
		right_btn.offset_bottom = -pad
	if jump_btn:
		jump_btn.offset_right = -pad
		jump_btn.offset_left = -pad - btn_sz
		jump_btn.offset_top = -pad - btn_sz
		jump_btn.offset_bottom = -pad
	if blade_btn:
		blade_btn.offset_right = -pad - btn_sz - gap
		blade_btn.offset_left = -pad - btn_sz * 2.0 - gap
		blade_btn.offset_top = -pad - btn_sz
		blade_btn.offset_bottom = -pad
	if deflect_btn:
		deflect_btn.offset_right = -pad - btn_sz * 2.0 - gap * 2.0
		deflect_btn.offset_left = -pad - btn_sz * 3.0 - gap * 2.0
		deflect_btn.offset_top = -pad - btn_sz
		deflect_btn.offset_bottom = -pad
