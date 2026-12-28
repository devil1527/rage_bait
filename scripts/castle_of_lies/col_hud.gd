class_name ColHUD
extends CanvasLayer

## Gameplay HUD & touch controls for Castle of Lies (Stages 1+).
## Features:
## - Dark medieval top bar (Stage label, Attempts, Pause button).
## - Left isometric 8-way touch D-pad for responsive mobile exploration.
## - Right action cluster with ONLY ONE Shield button (single-click tactical defense)
##   and ONE Jump button (normal + double jump). Strictly NO Shuriken or Fire button.
## - Pause, Death (instant Retry / Stage Select, no ads), and Victory overlays.

signal full_retry_requested
signal menu_requested
signal arcade_requested

const STAGE_2_MESSAGE: String = "Stage 1 cleared! Stage 2 onward will unlock after playtest approval."

@export var current_stage_id: int = 1

@onready var stage_label: Label = $TopBar/Margin/HBox/StageLabel
@onready var attempts_label: Label = $TopBar/Margin/HBox/AttemptsLabel
@onready var pause_btn: Button = $TopBar/Margin/HBox/PauseBtn

# Touch controls: Isometric D-Pad + Shield + Jump (NO fire/shuriken controls!)
@onready var touch_controls: Control = $TouchControls
@onready var dpad_control: TextureRect = $TouchControls/DPadBase
@onready var shield_btn: TouchButton = $TouchControls/ShieldBtn
@onready var jump_btn: TouchButton = $TouchControls/JumpBtn
@onready var shield_status_ring: ColorRect = $TouchControls/ShieldBtn/CooldownTint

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
var _dpad_touch_id: int = -1
var _dpad_vec: Vector2 = Vector2.ZERO
var _stage_cleared: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bind_buttons()
	hide_all_overlays()
	_update_sfx_btn_text()
	_configure_viewport_layout()
	if get_viewport() and not get_viewport().size_changed.is_connected(_configure_viewport_layout):
		get_viewport().size_changed.connect(_configure_viewport_layout)


func _bind_buttons() -> void:
	if pause_btn:
		pause_btn.pressed.connect(_on_pause_pressed)
	if pause_resume_btn:
		pause_resume_btn.pressed.connect(_on_resume_pressed)
	if pause_restart_btn:
		pause_restart_btn.pressed.connect(_on_full_retry_pressed)
	if pause_level_select_btn:
		pause_level_select_btn.pressed.connect(_on_level_select_pressed)
	if pause_sfx_btn:
		pause_sfx_btn.pressed.connect(_on_sfx_toggle_pressed)
	if death_retry_btn:
		death_retry_btn.pressed.connect(_on_full_retry_pressed)
	if death_level_select_btn:
		death_level_select_btn.pressed.connect(_on_level_select_pressed)
	if victory_next_stage_btn:
		victory_next_stage_btn.pressed.connect(_on_next_stage_pressed)
	if victory_replay_btn:
		victory_replay_btn.pressed.connect(_on_full_retry_pressed)
	if victory_level_select_btn:
		victory_level_select_btn.pressed.connect(_on_level_select_pressed)
	if victory_modal_ok_btn:
		victory_modal_ok_btn.pressed.connect(_on_victory_modal_close)

	if jump_btn:
		jump_btn.touch_down.connect(_on_jump_touch_down)
	if shield_btn:
		# Edge-triggered single click ONLY (no hold-to-block mechanic!)
		shield_btn.touch_down.connect(_on_shield_touch_down)


func _configure_viewport_layout() -> void:
	if not touch_controls or not get_viewport():
		return
	var sz := get_viewport().get_visible_rect().size
	if dpad_control:
		dpad_control.position = Vector2(24.0, sz.y - 160.0)
	if jump_btn:
		jump_btn.position = Vector2(sz.x - 102.0, sz.y - 106.0)
	if shield_btn:
		shield_btn.position = Vector2(sz.x - 186.0, sz.y - 96.0)


func connect_player(player: ColPlayer) -> void:
	_player_ref = player
	reset_touch_controls()


func set_stage_title(title_text: String) -> void:
	if stage_label:
		stage_label.text = title_text


func set_attempts_count(attempts: int) -> void:
	if attempts_label:
		attempts_label.text = "ATTEMPT #%d" % maxi(1, attempts)


func set_stage_cleared(cleared: bool) -> void:
	_stage_cleared = cleared


func hide_all_overlays() -> void:
	if pause_overlay:
		pause_overlay.visible = false
	if death_overlay:
		death_overlay.visible = false
	if victory_overlay:
		victory_overlay.visible = false
	if victory_modal:
		victory_modal.visible = false


func reset_touch_controls() -> void:
	_dpad_touch_id = -1
	_dpad_vec = Vector2.ZERO
	if _player_ref and is_instance_valid(_player_ref):
		_player_ref.touch_move_vec = Vector2.ZERO
		_player_ref.touch_jump_just_pressed = false
		_player_ref.touch_shield_just_pressed = false
	if jump_btn:
		jump_btn.reset()
	if shield_btn:
		shield_btn.reset()


func _process(_delta: float) -> void:
	if not _player_ref or not is_instance_valid(_player_ref):
		return
	if shield_btn:
		var ready := _player_ref.is_shield_ready()
		if _player_ref.is_shield_active:
			shield_btn.modulate = Color(0.84, 0.78, 1.0, 1.0)
		elif ready:
			shield_btn.modulate = Color.WHITE
		else:
			shield_btn.modulate = Color(0.55, 0.56, 0.68, 0.72)
		if shield_status_ring:
			shield_status_ring.visible = (not ready and not _player_ref.is_shield_active)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if death_overlay.visible or victory_overlay.visible:
			return
		if pause_overlay.visible:
			_on_resume_pressed()
		elif not _stage_cleared:
			_on_pause_pressed()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if get_tree().paused or not touch_controls or not touch_controls.is_visible_in_tree():
		return
	if not dpad_control or not _player_ref or not is_instance_valid(_player_ref):
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			if _dpad_touch_id == -1 and _is_inside_dpad(event.position):
				_dpad_touch_id = event.index
				_update_dpad_from_pos(event.position)
				get_viewport().set_input_as_handled()
		elif event.index == _dpad_touch_id:
			_clear_dpad()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _dpad_touch_id:
		_update_dpad_from_pos(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _dpad_touch_id == -1 and _is_inside_dpad(event.position):
				_dpad_touch_id = -99
				_update_dpad_from_pos(event.position)
				get_viewport().set_input_as_handled()
		elif _dpad_touch_id == -99:
			_clear_dpad()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dpad_touch_id == -99:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_update_dpad_from_pos(event.position)
		else:
			_clear_dpad()


func _is_inside_dpad(pos: Vector2) -> bool:
	var rect := dpad_control.get_global_rect().grow(18.0)
	return rect.has_point(pos)


func _update_dpad_from_pos(pos: Vector2) -> void:
	var rect := dpad_control.get_global_rect()
	var center := rect.position + rect.size * 0.5
	var delta_v := pos - center
	if delta_v.length() < 10.0:
		_dpad_vec = Vector2.ZERO
	else:
		_dpad_vec = delta_v.normalized()
	if _player_ref and is_instance_valid(_player_ref):
		_player_ref.touch_move_vec = _dpad_vec


func _clear_dpad() -> void:
	_dpad_touch_id = -1
	_dpad_vec = Vector2.ZERO
	if _player_ref and is_instance_valid(_player_ref):
		_player_ref.touch_move_vec = Vector2.ZERO


func _on_jump_touch_down() -> void:
	if _player_ref and is_instance_valid(_player_ref):
		_player_ref.touch_jump_just_pressed = true


func _on_shield_touch_down() -> void:
	if _player_ref and is_instance_valid(_player_ref):
		_player_ref.touch_shield_just_pressed = true


func _on_pause_pressed() -> void:
	if _stage_cleared or death_overlay.visible:
		return
	if AudioManager:
		AudioManager.play_sfx("click")
	reset_touch_controls()
	pause_overlay.visible = true
	get_tree().paused = true


func _on_resume_pressed() -> void:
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
	if pause_sfx_btn and SaveManager:
		pause_sfx_btn.text = "SFX: ON" if SaveManager.sfx_enabled else "SFX: OFF"


func show_death_overlay(cause: String = "trap") -> void:
	reset_touch_controls()
	pause_overlay.visible = false
	victory_overlay.visible = false
	if death_reason_label:
		if cause == "spikes":
			death_reason_label.text = "IMPALED BY CONCEALED FLOOR SPIKES"
		elif cause == "abyss":
			death_reason_label.text = "THE STONE GAVE WAY UNDERFOOT"
		else:
			death_reason_label.text = "SWALLOWED BY THE CASTLE OF SHADOWS"
	death_overlay.visible = true


func show_victory_overlay(stars: int, attempts: int) -> void:
	set_stage_cleared(true)
	reset_touch_controls()
	pause_overlay.visible = false
	death_overlay.visible = false
	if victory_modal:
		victory_modal.visible = false
	if victory_title:
		victory_title.text = "STAGE %d CLEARED!" % current_stage_id
	if victory_stars_label:
		var clamped := clampi(stars, 1, 3)
		victory_stars_label.text = "★ ★ ★" if clamped == 3 else ("★ ★ ☆" if clamped == 2 else "★ ☆ ☆")
	if victory_stats_label:
		var rating := "UNBROKEN SURVIVOR (1ST ATTEMPT)" if attempts <= 1 else ("SURVIVED ON ATTEMPT #%d" % attempts)
		victory_stats_label.text = "FORGOTTEN ENTRANCE CONQUERED\n%s" % rating
	victory_overlay.visible = true


func _on_full_retry_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	hide_all_overlays()
	get_tree().paused = false
	reset_touch_controls()
	full_retry_requested.emit()


func _on_level_select_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	hide_all_overlays()
	get_tree().paused = false
	reset_touch_controls()
	menu_requested.emit()


func _on_next_stage_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	if victory_modal:
		if victory_modal_title:
			victory_modal_title.text = "STAGE 2 IN DEVELOPMENT"
		if victory_modal_label:
			victory_modal_label.text = STAGE_2_MESSAGE
		victory_modal.visible = true


func _on_victory_modal_close() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	if victory_modal:
		victory_modal.visible = false
