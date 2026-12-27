class_name NinjaNightmareMenu
extends Control

## Dedicated stage selection UI for Ninja Nightmare inside Retro Rage Arcade.
## Follows Bullet Betrayal's exact card-grid and world-navigation layout while
## maintaining a moonlit Japanese night palette and reading strictly from
## SaveManager's isolated nn_* progression state.

const LEVEL_1_SCENE: String = "res://scenes/ninja_nightmare/nn_level_1.tscn"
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
const HIGHEST_IMPLEMENTED_STAGE: int = 20
const TOTAL_STAGES: int = 20
const ARCADE_MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"

@onready var back_button: Button = $MarginContainer/VBox/HeaderBar/BackButton
@onready var progress_label: Label = $MarginContainer/VBox/HeaderBar/ProgressBox/ProgressLabel
@onready var progress_bar: ProgressBar = $MarginContainer/VBox/HeaderBar/ProgressBox/ProgressBar
@onready var world_cards_bar: HBoxContainer = $MarginContainer/VBox/WorldCardsBar
@onready var scroll_container: ScrollContainer = $MarginContainer/VBox/ScrollContainer
@onready var worlds_container: VBoxContainer = $MarginContainer/VBox/ScrollContainer/WorldsContainer

@onready var message_modal: Control = $MessageModal
@onready var modal_title: Label = $MessageModal/Panel/VBox/TitleLabel
@onready var modal_label: Label = $MessageModal/Panel/VBox/MessageLabel
@onready var modal_ok_btn: Button = $MessageModal/Panel/VBox/OkButton

var lock_icon: Texture2D = preload("res://assets/sprites/icon_lock.png")
var completed_icon: Texture2D = preload("res://assets/sprites/icon_completed.png")

# World card styles (Moonlit Japanese dark-blue + neon accents)
var _style_w1_comp_normal: StyleBoxFlat
var _style_w1_comp_hover: StyleBoxFlat
var _style_w1_avail_normal: StyleBoxFlat
var _style_w1_avail_hover: StyleBoxFlat

var _style_w2_comp_normal: StyleBoxFlat
var _style_w2_comp_hover: StyleBoxFlat
var _style_w2_avail_normal: StyleBoxFlat
var _style_w2_avail_hover: StyleBoxFlat

var _style_w3_comp_normal: StyleBoxFlat
var _style_w3_comp_hover: StyleBoxFlat
var _style_w3_avail_normal: StyleBoxFlat
var _style_w3_avail_hover: StyleBoxFlat

var _style_w4_comp_normal: StyleBoxFlat
var _style_w4_comp_hover: StyleBoxFlat
var _style_w4_avail_normal: StyleBoxFlat
var _style_w4_avail_hover: StyleBoxFlat

var _style_lock_normal: StyleBoxFlat
var _style_lock_hover: StyleBoxFlat
var _style_planned_normal: StyleBoxFlat
var _style_planned_hover: StyleBoxFlat

var current_selected_world: int = 0
var world_card_buttons: Dictionary = {}

# Touch drag scrolling matching Bullet Betrayal & Coin Hell
var _is_touch_active: bool = false
var _drag_touch_id: int = -1
var _drag_start_pos: Vector2 = Vector2.ZERO
var _drag_last_pos: Vector2 = Vector2.ZERO
var _drag_start_scroll_v: int = 0
var _is_dragging: bool = false
var _drag_velocity: float = 0.0
var _last_drag_time: float = 0.0
var _drag_suppress_click_until: float = 0.0
const DRAG_THRESHOLD: float = 8.0
const DRAG_DECEL_FRICTION: float = 10.0

const WORLD_NAMES: Dictionary = {
	1: "MOONLIT ROOFTOPS",
	2: "BAMBOO SHRINE",
	3: "SHADOW EMPIRE",
	4: "CURSE OF THE NINE TAILS",
}

const STAGE_NAMES: Dictionary = {
	1: "Moonlit Rooftops",
	2: "Broken Rooftops",
	3: "Lantern District",
	4: "Sky Assassins",
	5: "Shadow Gauntlet",
	6: "Bamboo Crossing",
	7: "Archer's Ambush",
	8: "The Living Forest",
	9: "Rope Bridge Gauntlet",
	10: "Dragon's Wrath",
	11: "Shield Ninja",
	12: "Smoke & Shield",
	13: "Twin Stars",
	14: "The Fortress of Death",
	15: "The Last Fortress",
	16: "The Cursed Gate",
	17: "Ember Pavilions",
	18: "The Blazing Courtyard",
	19: "Inferno of Nine Tails",
	20: "The Nine-Tailed Fox",
}


func _init() -> void:
	_init_styles()


func _create_card_style(bg: Color, border: Color, b_width: int, shadow: Color = Color.TRANSPARENT, s_size: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(b_width)
	sb.border_color = border
	sb.set_corner_radius_all(8)
	if s_size > 0:
		sb.shadow_color = shadow
		sb.shadow_size = s_size
	return sb


func _init_styles() -> void:
	# World 1: Moonlit Rooftops (Moon-cyan / Lantern-gold)
	_style_w1_comp_normal = _create_card_style(Color(0.04, 0.12, 0.20, 0.96), Color(0.24, 0.95, 0.78, 1.0), 2, Color(0.16, 0.92, 0.74, 0.4), 8)
	_style_w1_comp_hover = _create_card_style(Color(0.06, 0.17, 0.27, 0.98), Color(0.45, 1.0, 0.88, 1.0), 2, Color(0.25, 1.0, 0.82, 0.65), 12)
	_style_w1_avail_normal = _create_card_style(Color(0.055, 0.09, 0.19, 0.96), Color(0.32, 0.92, 1.0, 1.0), 2, Color(0.25, 0.84, 1.0, 0.45), 8)
	_style_w1_avail_hover = _create_card_style(Color(0.08, 0.14, 0.27, 0.98), Color(0.62, 0.97, 1.0, 1.0), 3, Color(0.35, 0.92, 1.0, 0.7), 12)

	# World 2: Bamboo Shrine (Jade / Emerald Mist)
	_style_w2_comp_normal = _create_card_style(Color(0.05, 0.14, 0.13, 0.96), Color(0.28, 0.92, 0.56, 1.0), 2, Color(0.2, 0.85, 0.5, 0.4), 8)
	_style_w2_comp_hover = _create_card_style(Color(0.08, 0.20, 0.18, 0.98), Color(0.45, 1.0, 0.7, 1.0), 2, Color(0.3, 0.95, 0.6, 0.65), 12)
	_style_w2_avail_normal = _create_card_style(Color(0.04, 0.12, 0.11, 0.96), Color(0.32, 0.94, 0.58, 1.0), 2, Color(0.24, 0.88, 0.50, 0.45), 8)
	_style_w2_avail_hover = _create_card_style(Color(0.07, 0.18, 0.16, 0.98), Color(0.56, 1.0, 0.74, 1.0), 3, Color(0.36, 0.96, 0.62, 0.72), 12)

	# World 3: Shadow Empire (Obsidian black / Deep crimson)
	_style_w3_comp_normal = _create_card_style(Color(0.10, 0.03, 0.05, 0.97), Color(0.95, 0.24, 0.34, 1.0), 2, Color(0.88, 0.16, 0.26, 0.45), 8)
	_style_w3_comp_hover = _create_card_style(Color(0.16, 0.045, 0.07, 0.99), Color(1.0, 0.42, 0.48, 1.0), 2, Color(0.98, 0.24, 0.34, 0.68), 12)
	_style_w3_avail_normal = _create_card_style(Color(0.08, 0.025, 0.045, 0.97), Color(0.98, 0.28, 0.38, 1.0), 2, Color(0.92, 0.18, 0.28, 0.48), 8)
	_style_w3_avail_hover = _create_card_style(Color(0.14, 0.04, 0.065, 0.99), Color(1.0, 0.48, 0.54, 1.0), 3, Color(1.0, 0.28, 0.38, 0.72), 12)

	# World 4: Crimson Citadel (Crimson / Dragon Ember)
	_style_w4_comp_normal = _create_card_style(Color(0.16, 0.05, 0.10, 0.96), Color(0.98, 0.42, 0.52, 1.0), 2, Color(0.92, 0.32, 0.42, 0.4), 8)
	_style_w4_comp_hover = _create_card_style(Color(0.22, 0.07, 0.13, 0.98), Color(1.0, 0.58, 0.66, 1.0), 2, Color(1.0, 0.42, 0.52, 0.65), 12)
	_style_w4_avail_normal = _create_card_style(Color(0.14, 0.05, 0.09, 0.96), Color(1.0, 0.84, 0.28, 1.0), 2, Color(1.0, 0.8, 0.2, 0.45), 8)
	_style_w4_avail_hover = _create_card_style(Color(0.19, 0.08, 0.12, 0.98), Color(1.0, 0.94, 0.45, 1.0), 3, Color(1.0, 0.86, 0.3, 0.7), 12)

	# Locked and Planned Styles
	_style_lock_normal = _create_card_style(Color(0.055, 0.062, 0.12, 0.90), Color(0.24, 0.28, 0.42, 0.85), 1, Color.TRANSPARENT, 0)
	_style_lock_hover = _create_card_style(Color(0.085, 0.095, 0.17, 0.95), Color(0.36, 0.42, 0.58, 0.95), 2, Color.TRANSPARENT, 0)
	_style_planned_normal = _create_card_style(Color(0.045, 0.05, 0.095, 0.84), Color(0.18, 0.22, 0.32, 0.72), 1, Color.TRANSPARENT, 0)
	_style_planned_hover = _create_card_style(Color(0.075, 0.082, 0.14, 0.92), Color(0.28, 0.34, 0.48, 0.88), 1, Color.TRANSPARENT, 0)


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	modal_ok_btn.pressed.connect(_on_modal_close)
	message_modal.visible = false
	if SaveManager and not SaveManager.progress_updated.is_connected(_update_ui):
		SaveManager.progress_updated.connect(_update_ui)

	_build_world_navigation_cards()
	_build_level_tiles()
	_update_ui()
	set_process(true)


func _build_world_navigation_cards() -> void:
	if not world_cards_bar:
		return
	for c in world_cards_bar.get_children():
		c.queue_free()
	world_card_buttons.clear()

	var btn_all := Button.new()
	btn_all.name = "TabAllWorlds"
	btn_all.custom_minimum_size = Vector2(100, 48)
	btn_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_all.pressed.connect(func(): _select_world_tab(0))
	_style_nav_card(btn_all, "ALL WORLDS", "Stages 1–20", Color(0.32, 0.92, 1.0))
	world_cards_bar.add_child(btn_all)
	world_card_buttons[0] = btn_all

	var world_configs: Array[Dictionary] = [
		{"id": 1, "title": "W1: MOONLIT ROOFTOPS", "sub": "Stages 1–5", "col": Color(0.24, 0.95, 0.78)},
		{"id": 2, "title": "W2: BAMBOO SHRINE", "sub": "Stages 6–10", "col": Color(0.32, 0.90, 0.56)},
		{"id": 3, "title": "W3: SHADOW EMPIRE", "sub": "Stages 11–15", "col": Color(0.95, 0.24, 0.34)},
		{"id": 4, "title": "W4: CURSE OF THE NINE TAILS", "sub": "Stages 16–20", "col": Color(0.96, 0.20, 0.36)},
	]

	for cfg in world_configs:
		var wid: int = int(cfg["id"])
		var btn := Button.new()
		btn.name = "WorldNavCard_%d" % wid
		btn.custom_minimum_size = Vector2(170, 48)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func(): _select_world_tab(wid))
		_style_nav_card(btn, str(cfg["title"]), str(cfg["sub"]), Color(cfg["col"]))
		world_cards_bar.add_child(btn)
		world_card_buttons[wid] = btn


func _style_nav_card(btn: Button, title: String, sub: String, theme_col: Color) -> void:
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 1)

	var title_lbl := Label.new()
	title_lbl.name = "Title"
	title_lbl.text = title
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.add_theme_color_override("font_color", theme_col)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.name = "Sub"
	sub_lbl.text = sub
	sub_lbl.add_theme_font_size_override("font_size", 10)
	sub_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.90, 0.82))
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(sub_lbl)

	btn.add_child(vbox)

	var sb_normal := _create_card_style(Color(0.06, 0.08, 0.16, 0.92), theme_col * 0.6, 2, Color.TRANSPARENT, 0)
	var sb_hover := _create_card_style(Color(0.09, 0.13, 0.24, 0.98), theme_col, 2, theme_col * 0.35, 6)
	btn.add_theme_stylebox_override("normal", sb_normal)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("focus", sb_hover)


func _select_world_tab(wid: int) -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	_drag_velocity = 0.0
	current_selected_world = wid
	_update_world_filter()
	_update_back_button_text()


func _update_world_filter() -> void:
	for wid in world_card_buttons.keys():
		var btn: Button = world_card_buttons[wid]
		if not btn:
			continue
		var is_selected: bool = (int(wid) == current_selected_world)
		var theme_col: Color = Color(0.32, 0.92, 1.0)
		match int(wid):
			1: theme_col = Color(0.24, 0.95, 0.78)
			2: theme_col = Color(0.32, 0.90, 0.56)
			3: theme_col = Color(0.95, 0.24, 0.34)
			4: theme_col = Color(0.98, 0.42, 0.52)
		if is_selected:
			var sb_active := _create_card_style(Color(0.10, 0.14, 0.27, 0.98), theme_col, 3, theme_col * 0.5, 8)
			btn.add_theme_stylebox_override("normal", sb_active)
		else:
			var sb_normal := _create_card_style(Color(0.06, 0.08, 0.16, 0.92), theme_col * 0.6, 2, Color.TRANSPARENT, 0)
			btn.add_theme_stylebox_override("normal", sb_normal)

	for wid in range(1, 5):
		var sec := worlds_container.get_node_or_null("WorldSection_%d" % wid)
		if sec:
			sec.visible = (current_selected_world == 0 or current_selected_world == wid)

	if scroll_container:
		scroll_container.scroll_vertical = 0


func _update_back_button_text() -> void:
	if current_selected_world != 0:
		back_button.text = "◀ WORLDS"
	else:
		back_button.text = "◀ MENU"


func _update_ui() -> void:
	var cleared: int = SaveManager.get_nn_completed_count() if SaveManager else 0
	if progress_label:
		progress_label.text = "STAGES CLEARED: %d / %d" % [cleared, TOTAL_STAGES]
	if progress_bar:
		progress_bar.max_value = 100.0
		progress_bar.value = (float(cleared) / float(TOTAL_STAGES)) * 100.0

	_update_world_filter()
	_update_back_button_text()
	_refresh_tile_states()


func get_level_button(lvl_id: int) -> Button:
	return find_child("LevelBtn_%d" % lvl_id, true, false) as Button


func _build_level_tiles() -> void:
	if not worlds_container:
		return
	for child in worlds_container.get_children():
		child.queue_free()

	for wid in range(1, 5):
		var w_name: String = WORLD_NAMES.get(wid, "WORLD %d" % wid)
		var s_start: int = (wid - 1) * 5 + 1
		var s_end: int = wid * 5

		var section := VBoxContainer.new()
		section.name = "WorldSection_%d" % wid
		section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		section.add_theme_constant_override("separation", 8)

		var header_bar := HBoxContainer.new()
		header_bar.name = "WorldHeader_%d" % wid
		header_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var title_label := Label.new()
		title_label.name = "TitleLabel"
		title_label.text = "WORLD %d — %s" % [wid, w_name]
		title_label.add_theme_font_size_override("font_size", 14)

		var header_color: Color = Color(0.24, 0.95, 0.78)
		match wid:
			1: header_color = Color(0.24, 0.95, 0.78)
			2: header_color = Color(0.32, 0.90, 0.56)
			3: header_color = Color(0.95, 0.24, 0.34)
			4: header_color = Color(0.98, 0.42, 0.52)
		title_label.add_theme_color_override("font_color", header_color)
		header_bar.add_child(title_label)

		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header_bar.add_child(spacer)

		var stage_range_label := Label.new()
		stage_range_label.text = "STAGES %d–%d" % [s_start, s_end]
		stage_range_label.add_theme_font_size_override("font_size", 11)
		stage_range_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.74))
		header_bar.add_child(stage_range_label)

		section.add_child(header_bar)

		var grid := GridContainer.new()
		grid.name = "WorldGrid_%d" % wid
		grid.columns = 5
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)

		for lvl_id in range(s_start, s_end + 1):
			var lvl_name: String = STAGE_NAMES.get(lvl_id, "Stage %d" % lvl_id)

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(170, 94)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
			btn.name = "LevelBtn_%d" % lvl_id

			var vbox := VBoxContainer.new()
			vbox.name = "VBox"
			vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
			vbox.alignment = BoxContainer.ALIGNMENT_CENTER
			vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vbox.add_theme_constant_override("separation", 3)

			var header_box := HBoxContainer.new()
			header_box.alignment = BoxContainer.ALIGNMENT_CENTER
			header_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			header_box.add_theme_constant_override("separation", 6)

			var num_label := Label.new()
			num_label.text = "STAGE %d" % lvl_id
			num_label.add_theme_font_size_override("font_size", 14)
			num_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			header_box.add_child(num_label)

			var status_icon := TextureRect.new()
			status_icon.name = "StatusIcon"
			status_icon.custom_minimum_size = Vector2(16, 16)
			status_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			status_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			header_box.add_child(status_icon)

			vbox.add_child(header_box)

			var name_label := Label.new()
			name_label.text = lvl_name
			name_label.add_theme_font_size_override("font_size", 11)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vbox.add_child(name_label)

			var state_label := Label.new()
			state_label.name = "StateLabel"
			state_label.add_theme_font_size_override("font_size", 10)
			state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			state_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vbox.add_child(state_label)

			var stars_label := Label.new()
			stars_label.name = "StarsLabel"
			stars_label.add_theme_font_size_override("font_size", 11)
			stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stars_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vbox.add_child(stars_label)

			btn.add_child(vbox)
			btn.pressed.connect(func(): _on_level_tile_pressed(lvl_id))
			grid.add_child(btn)

		section.add_child(grid)
		worlds_container.add_child(section)


func _refresh_tile_states() -> void:
	for lvl_id in range(1, TOTAL_STAGES + 1):
		var btn: Button = get_level_button(lvl_id)
		if not btn:
			continue

		var vbox: VBoxContainer = btn.get_child(0)
		var header_box: HBoxContainer = vbox.get_child(0)
		var num_label: Label = header_box.get_child(0)
		var status_icon: TextureRect = header_box.get_child(1)
		var name_label: Label = vbox.get_child(1)
		var state_label: Label = vbox.get_child(2)
		var stars_label: Label = vbox.get_node_or_null("StarsLabel")

		var is_unlocked: bool = SaveManager.is_nn_level_unlocked(lvl_id) if SaveManager else (lvl_id == 1)
		var is_completed: bool = SaveManager.is_nn_level_completed(lvl_id) if SaveManager else false
		var star_rating: int = SaveManager.get_nn_level_stars(lvl_id) if SaveManager else 0
		var is_implemented: bool = (lvl_id <= HIGHEST_IMPLEMENTED_STAGE)
		var world_id: int = int((lvl_id - 1) / 5) + 1

		if not is_implemented:
			btn.add_theme_stylebox_override("normal", _style_planned_normal)
			btn.add_theme_stylebox_override("hover", _style_planned_hover)
			btn.add_theme_stylebox_override("focus", _style_planned_hover)
			num_label.add_theme_color_override("font_color", Color(0.42, 0.46, 0.56))
			name_label.add_theme_color_override("font_color", Color(0.36, 0.40, 0.50))
			state_label.text = "PLANNED"
			state_label.add_theme_color_override("font_color", Color(0.62, 0.48, 0.52))
			status_icon.texture = lock_icon
			status_icon.visible = true
			if stars_label:
				stars_label.text = ""
		elif is_completed:
			var sb_norm: StyleBoxFlat = _style_w1_comp_normal
			var sb_hov: StyleBoxFlat = _style_w1_comp_hover
			var num_col: Color = Color(0.24, 0.95, 0.78)
			match world_id:
				1:
					sb_norm = _style_w1_comp_normal
					sb_hov = _style_w1_comp_hover
					num_col = Color(0.24, 0.95, 0.78)
				2:
					sb_norm = _style_w2_comp_normal
					sb_hov = _style_w2_comp_hover
					num_col = Color(0.32, 0.90, 0.56)
				3:
					sb_norm = _style_w3_comp_normal
					sb_hov = _style_w3_comp_hover
					num_col = Color(0.98, 0.34, 0.42)
				4:
					sb_norm = _style_w4_comp_normal
					sb_hov = _style_w4_comp_hover
					num_col = Color(0.98, 0.42, 0.52)

			btn.add_theme_stylebox_override("normal", sb_norm)
			btn.add_theme_stylebox_override("hover", sb_hov)
			btn.add_theme_stylebox_override("focus", sb_hov)
			num_label.add_theme_color_override("font_color", num_col)
			name_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
			state_label.text = "COMPLETED"
			state_label.add_theme_color_override("font_color", Color(0.24, 0.98, 0.78))
			status_icon.texture = completed_icon
			status_icon.visible = true
			if stars_label:
				if star_rating == 3:
					stars_label.text = "★ ★ ★"
					stars_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15))
				elif star_rating == 2:
					stars_label.text = "★ ★ ☆"
					stars_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.25))
				elif star_rating == 1:
					stars_label.text = "★ ☆ ☆"
					stars_label.add_theme_color_override("font_color", Color(0.7, 0.72, 0.78))
				else:
					stars_label.text = "☆ ☆ ☆"
					stars_label.add_theme_color_override("font_color", Color(0.55, 0.58, 0.7, 0.5))
		elif is_unlocked:
			var sb_norm: StyleBoxFlat = _style_w1_avail_normal
			var sb_hov: StyleBoxFlat = _style_w1_avail_hover
			var avail_num_col: Color = Color(0.32, 0.94, 1.0)
			match world_id:
				2:
					sb_norm = _style_w2_avail_normal
					sb_hov = _style_w2_avail_hover
					avail_num_col = Color(0.38, 0.96, 0.64)
				3:
					sb_norm = _style_w3_avail_normal
					sb_hov = _style_w3_avail_hover
					avail_num_col = Color(1.0, 0.38, 0.46)
				4:
					sb_norm = _style_w4_avail_normal
					sb_hov = _style_w4_avail_hover
					avail_num_col = Color(1.0, 0.56, 0.64)

			btn.add_theme_stylebox_override("normal", sb_norm)
			btn.add_theme_stylebox_override("hover", sb_hov)
			btn.add_theme_stylebox_override("focus", sb_hov)
			num_label.add_theme_color_override("font_color", avail_num_col)
			name_label.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
			state_label.text = "AVAILABLE"
			state_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
			status_icon.visible = false
			if stars_label:
				stars_label.text = "☆ ☆ ☆"
				stars_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.75, 0.55))
		else:
			btn.add_theme_stylebox_override("normal", _style_lock_normal)
			btn.add_theme_stylebox_override("hover", _style_lock_hover)
			btn.add_theme_stylebox_override("focus", _style_lock_hover)
			num_label.add_theme_color_override("font_color", Color(0.5, 0.55, 0.65))
			name_label.add_theme_color_override("font_color", Color(0.4, 0.45, 0.55))
			state_label.text = "LOCKED"
			state_label.add_theme_color_override("font_color", Color(0.85, 0.35, 0.4))
			status_icon.texture = lock_icon
			status_icon.visible = true
			if stars_label:
				stars_label.text = ""


func _on_level_tile_pressed(level_id: int) -> void:
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	if _is_dragging or now < _drag_suppress_click_until:
		return

	if level_id > HIGHEST_IMPLEMENTED_STAGE:
		if AudioManager:
			AudioManager.play_sfx("warning")
		var stage_name: String = STAGE_NAMES.get(level_id, "Stage %d" % level_id)
		modal_title.text = "STAGE %d PLANNED" % level_id
		modal_label.text = "Stage %d (%s) is planned for future milestones. Replay Stages 1–%d for now!" % [level_id, stage_name, HIGHEST_IMPLEMENTED_STAGE]
		message_modal.visible = true
		return

	var is_unlocked: bool = SaveManager.is_nn_level_unlocked(level_id) if SaveManager else (level_id == 1)
	if not is_unlocked:
		if AudioManager:
			AudioManager.play_sfx("warning")
		var stage_name: String = STAGE_NAMES.get(level_id, "Stage %d" % level_id)
		modal_title.text = "STAGE %d IS LOCKED" % level_id
		modal_label.text = "Locked! Complete earlier stages before attempting %s." % stage_name
		message_modal.visible = true
		return

	if AudioManager:
		AudioManager.play_sfx("click")
	var tree := get_tree()
	if tree and tree.current_scene and ("TestRunner" in tree.current_scene.name):
		return
	if level_id == 1:
		tree.change_scene_to_file(LEVEL_1_SCENE)
	elif level_id == 2:
		tree.change_scene_to_file(LEVEL_2_SCENE)
	elif level_id == 3:
		tree.change_scene_to_file(LEVEL_3_SCENE)
	elif level_id == 4:
		tree.change_scene_to_file(LEVEL_4_SCENE)
	elif level_id == 5:
		tree.change_scene_to_file(LEVEL_5_SCENE)
	elif level_id == 6:
		tree.change_scene_to_file(LEVEL_6_SCENE)
	elif level_id == 7:
		tree.change_scene_to_file(LEVEL_7_SCENE)
	elif level_id == 8:
		tree.change_scene_to_file(LEVEL_8_SCENE)
	elif level_id == 9:
		tree.change_scene_to_file(LEVEL_9_SCENE)
	elif level_id == 10:
		tree.change_scene_to_file(LEVEL_10_SCENE)
	elif level_id == 11:
		tree.change_scene_to_file(LEVEL_11_SCENE)
	elif level_id == 12:
		tree.change_scene_to_file(LEVEL_12_SCENE)
	elif level_id == 13:
		tree.change_scene_to_file(LEVEL_13_SCENE)
	elif level_id == 14:
		tree.change_scene_to_file(LEVEL_14_SCENE)
	elif level_id == 15:
		tree.change_scene_to_file(LEVEL_15_SCENE)
	elif level_id == 16:
		tree.change_scene_to_file(LEVEL_16_SCENE)
	elif level_id == 17:
		tree.change_scene_to_file(LEVEL_17_SCENE)
	elif level_id == 18:
		tree.change_scene_to_file(LEVEL_18_SCENE)
	elif level_id == 19:
		tree.change_scene_to_file(LEVEL_19_SCENE)
	elif level_id == 20:
		tree.change_scene_to_file(LEVEL_20_SCENE)


func _on_back_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	if current_selected_world != 0:
		current_selected_world = 0
		_update_world_filter()
		_update_back_button_text()
	else:
		get_tree().change_scene_to_file(ARCADE_MAIN_MENU)


func _on_modal_close() -> void:
	if AudioManager:
		AudioManager.play_sfx("click")
	message_modal.visible = false


func _input(event: InputEvent) -> void:
	if message_modal and message_modal.visible:
		return
	if not scroll_container or not scroll_container.is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			_is_touch_active = true
			_drag_touch_id = event.index
			_drag_start_pos = event.position
			_drag_last_pos = event.position
			_drag_start_scroll_v = scroll_container.scroll_vertical
			_is_dragging = false
			_drag_velocity = 0.0
			_last_drag_time = Time.get_ticks_msec() / 1000.0
		elif event.index == _drag_touch_id:
			_is_touch_active = false
			_drag_touch_id = -1
			if _is_dragging:
				_drag_suppress_click_until = (Time.get_ticks_msec() / 1000.0) + 0.15
				_is_dragging = false

	elif event is InputEventScreenDrag:
		if _is_touch_active and event.index == _drag_touch_id:
			var now: float = Time.get_ticks_msec() / 1000.0
			var dt: float = maxf(now - _last_drag_time, 0.001)
			var total_dy: float = event.position.y - _drag_start_pos.y

			if not _is_dragging and absf(total_dy) > DRAG_THRESHOLD:
				_is_dragging = true

			if _is_dragging:
				var dy: float = event.position.y - _drag_last_pos.y
				_drag_velocity = -dy / dt
				scroll_container.scroll_vertical = clampi(
					int(_drag_start_scroll_v - total_dy),
					0,
					maxi(0, int(worlds_container.size.y - scroll_container.size.y))
				)

			_drag_last_pos = event.position
			_last_drag_time = now


func _process(delta: float) -> void:
	if not _is_touch_active and absf(_drag_velocity) > 10.0 and scroll_container and worlds_container:
		scroll_container.scroll_vertical = clampi(
			int(scroll_container.scroll_vertical + _drag_velocity * delta),
			0,
			maxi(0, int(worlds_container.size.y - scroll_container.size.y))
		)
		_drag_velocity = move_toward(_drag_velocity, 0.0, DRAG_DECEL_FRICTION * 100.0 * delta)
