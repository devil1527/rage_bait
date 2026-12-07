class_name NinjaNightmareMenu
extends Control

## Mode selection & World 1 Prototype launcher for Ninja Nightmare.
## Reads/writes strictly from SaveManager's isolated nn_* progression state.

const LEVEL_1_SCENE: String = "res://scenes/ninja_nightmare/nn_level_1.tscn"
const ARCADE_MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"

@onready var back_button: Button = $MarginContainer/VBox/HeaderBar/BackButton
@onready var progress_label: Label = $MarginContainer/VBox/HeaderBar/ProgressBox/ProgressLabel
@onready var progress_bar: ProgressBar = $MarginContainer/VBox/HeaderBar/ProgressBox/ProgressBar
@onready var stages_grid: GridContainer = $MarginContainer/VBox/WorldPanel/VBox/StagesGrid
@onready var message_modal: Control = $MessageModal
@onready var modal_title: Label = $MessageModal/Panel/VBox/TitleLabel
@onready var modal_label: Label = $MessageModal/Panel/VBox/MessageLabel
@onready var modal_ok_btn: Button = $MessageModal/Panel/VBox/OkButton

var _stage_buttons: Dictionary = {}


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	modal_ok_btn.pressed.connect(_on_modal_close)
	message_modal.visible = false
	if SaveManager and not SaveManager.progress_updated.is_connected(_update_ui):
		SaveManager.progress_updated.connect(_update_ui)
	_build_stage_buttons()
	_update_ui()


func _build_stage_buttons() -> void:
	if not stages_grid:
		return
	for c in stages_grid.get_children():
		c.queue_free()
	_stage_buttons.clear()

	var stage_names := {
		1: "MOONLIT ROOFTOPS",
		2: "PAGODA EAVES",
		3: "LANTERN CROSSING",
		4: "SHADOW GAUNTLET",
		5: "CRIMSON MOON",
	}

	for stage_num in range(1, 6):
		var btn := Button.new()
		btn.name = "StageBtn_%d" % stage_num
		btn.custom_minimum_size = Vector2(168, 96)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func(): _on_stage_pressed(stage_num))

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 4)

		var num_lbl := Label.new()
		num_lbl.name = "StageNum"
		num_lbl.text = "STAGE 1-%d" % stage_num
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_lbl.add_theme_font_size_override("font_size", 14)
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(num_lbl)

		var name_lbl := Label.new()
		name_lbl.name = "StageName"
		name_lbl.text = stage_names.get(stage_num, "")
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(name_lbl)

		var status_lbl := Label.new()
		status_lbl.name = "StatusLabel"
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 11)
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(status_lbl)

		btn.add_child(vb)
		stages_grid.add_child(btn)
		_stage_buttons[stage_num] = btn


func _update_ui() -> void:
	var cleared := SaveManager.get_nn_completed_count() if SaveManager else 0
	if progress_label:
		progress_label.text = "MOONLIT ROOFTOPS: %d / 1 PROTOTYPE" % mini(cleared, 1)
	if progress_bar:
		progress_bar.max_value = 1.0
		progress_bar.value = float(mini(cleared, 1))

	for stage_num: int in _stage_buttons.keys():
		var btn: Button = _stage_buttons[stage_num]
		var status_lbl: Label = btn.get_node("VBoxContainer/StatusLabel") if btn.has_node("VBoxContainer/StatusLabel") else btn.get_child(0).get_node("StatusLabel")
		if stage_num == 1:
			var stars := SaveManager.get_nn_level_stars(1) if SaveManager else 0
			var is_comp := SaveManager.is_nn_level_completed(1) if SaveManager else false
			if is_comp:
				status_lbl.text = "★".repeat(stars) + "☆".repeat(3 - stars) + " CLEARED"
				status_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.78, 1.0))
			else:
				status_lbl.text = "▶ PLAY PROTOTYPE"
				status_lbl.add_theme_color_override("font_color", Color(0.35, 0.92, 1.0, 1.0))
		else:
			status_lbl.text = "🔒 MILESTONE 2"
			status_lbl.add_theme_color_override("font_color", Color(0.65, 0.68, 0.8, 0.85))


func _on_stage_pressed(stage_num: int) -> void:
	if stage_num == 1:
		if AudioManager:
			AudioManager.play_sfx("click")
		get_tree().change_scene_to_file(LEVEL_1_SCENE)
		return
	if AudioManager:
		AudioManager.play_sfx("warning")
	modal_title.text = "STAGE 1-%d LOCKED" % stage_num
	modal_label.text = "Milestone 1 covers Stage 1-1 (Moonlit Rooftops prototype). Stages 2–5 await balance approval."
	message_modal.visible = true


func _on_back_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	get_tree().change_scene_to_file(ARCADE_MAIN_MENU)


func _on_modal_close() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	message_modal.visible = false
