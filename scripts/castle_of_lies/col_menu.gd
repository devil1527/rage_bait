class_name CastleOfLiesMenu
extends Control

## Stage selection UI for Castle of Lies — the final section of Retro Rage Arcade.
## Registers all 4 worlds (Castle of Shadows, Castle of Inferno, Castle of Deception,
## Castle of Eternity) with 5 stages per world (20 planned stages), reading isolated
## SaveManager col_* progression state. World 1 Stages 1–5 are active.

const LEVEL_SCENES: Dictionary = {
	1: "res://scenes/castle_of_lies/col_level_1.tscn",
	2: "res://scenes/castle_of_lies/col_level_2.tscn",
	3: "res://scenes/castle_of_lies/col_level_3.tscn",
	4: "res://scenes/castle_of_lies/col_level_4.tscn",
	5: "res://scenes/castle_of_lies/col_level_5.tscn",
}
const HIGHEST_IMPLEMENTED_STAGE: int = 5
const TOTAL_STAGES: int = 20
const ARCADE_MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"

const WORLD_DEFS: Array[Dictionary] = [
	{"id": 1, "name": "CASTLE OF SHADOWS", "sub": "Stages 1–5", "col": Color(0.68, 0.56, 0.96)},
	{"id": 2, "name": "CASTLE OF INFERNO", "sub": "Stages 6–10", "col": Color(0.92, 0.44, 0.34)},
	{"id": 3, "name": "CASTLE OF DECEPTION", "sub": "Stages 11–15", "col": Color(0.46, 0.78, 0.88)},
	{"id": 4, "name": "CASTLE OF ETERNITY", "sub": "Stages 16–20", "col": Color(0.92, 0.78, 0.38)},
]

const STAGE_NAMES: Dictionary = {
	1: "Forgotten Entrance",
	2: "Shadowed Vault",
	3: "Gargoyle Battlement",
	4: "The Cursed Sentinel",
	5: "The Iron Gauntlet",
}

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

var current_selected_world: int = 0
var world_card_buttons: Dictionary = {}

var _style_avail_normal: StyleBoxFlat
var _style_avail_hover: StyleBoxFlat
var _style_comp_normal: StyleBoxFlat
var _style_comp_hover: StyleBoxFlat
var _style_planned_normal: StyleBoxFlat
var _style_planned_hover: StyleBoxFlat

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


func _init() -> void:
	_style_avail_normal = _make_style(Color(0.08, 0.075, 0.145, 0.96), Color(0.66, 0.54, 0.95, 0.95), 2, Color(0.50, 0.36, 0.85, 0.42), 8)
	_style_avail_hover = _make_style(Color(0.12, 0.11, 0.21, 0.98), Color(0.84, 0.74, 1.0, 1.0), 3, Color(0.68, 0.54, 1.0, 0.65), 12)
	_style_comp_normal = _make_style(Color(0.07, 0.11, 0.13, 0.96), Color(0.92, 0.78, 0.38, 0.95), 2, Color(0.82, 0.68, 0.28, 0.38), 8)
	_style_comp_hover = _make_style(Color(0.11, 0.16, 0.19, 0.98), Color(1.0, 0.88, 0.52, 1.0), 2, Color(0.95, 0.80, 0.40, 0.62), 12)
	_style_planned_normal = _make_style(Color(0.048, 0.050, 0.085, 0.84), Color(0.20, 0.22, 0.32, 0.70), 1)
	_style_planned_hover = _make_style(Color(0.072, 0.076, 0.12, 0.92), Color(0.32, 0.34, 0.48, 0.86), 1)


func _make_style(bg: Color, border: Color, bw: int, shadow: Color = Color.TRANSPARENT, s_size: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(bw)
	sb.border_color = border
	sb.set_corner_radius_all(8)
	if s_size > 0:
		sb.shadow_color = shadow
		sb.shadow_size = s_size
	return sb


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	modal_ok_btn.pressed.connect(_on_modal_close)
	message_modal.visible = false
	if SaveManager and not SaveManager.progress_updated.is_connected(_update_ui):
		SaveManager.progress_updated.connect(_update_ui)

	_build_world_tabs()
	_build_level_tiles()
	_update_ui()
	set_process(true)


func _build_world_tabs() -> void:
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
	_populate_tab_button(btn_all, "ALL WORLDS", "Stages 1–20", Color(0.76, 0.66, 1.0))
	world_cards_bar.add_child(btn_all)
	world_card_buttons[0] = btn_all

	for cfg in WORLD_DEFS:
		var wid: int = int(cfg["id"])
		var btn := Button.new()
		btn.name = "WorldNavCard_%d" % wid
		btn.custom_minimum_size = Vector2(165, 48)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func(): _select_world_tab(wid))
		_populate_tab_button(btn, "W%d: %s" % [wid, str(cfg["name"])], str(cfg["sub"]), Color(cfg["col"]))
		world_cards_bar.add_child(btn)
		world_card_buttons[wid] = btn


func _populate_tab_button(btn: Button, title: String, sub: String, col: Color) -> void:
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 1)

	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.add_theme_font_size_override("font_size", 11)
	t_lbl.add_theme_color_override("font_color", col)
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = sub
	s_lbl.add_theme_font_size_override("font_size", 10)
	s_lbl.add_theme_color_override("font_color", Color(0.72, 0.74, 0.84, 0.82))
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(s_lbl)
	btn.add_child(vb)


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
		var col := Color(0.76, 0.66, 1.0)
		for cfg in WORLD_DEFS:
			if int(cfg["id"]) == int(wid):
				col = Color(cfg["col"])
		if int(wid) == current_selected_world:
			btn.add_theme_stylebox_override("normal", _make_style(Color(0.11, 0.10, 0.20, 0.98), col, 3, col * 0.45, 8))
		else:
			btn.add_theme_stylebox_override("normal", _make_style(Color(0.06, 0.06, 0.12, 0.92), col * 0.55, 2))
		btn.add_theme_stylebox_override("hover", _make_style(Color(0.10, 0.095, 0.18, 0.98), col, 2, col * 0.35, 6))

	for wid in range(1, 5):
		var sec := worlds_container.get_node_or_null("WorldSection_%d" % wid)
		if sec:
			sec.visible = (current_selected_world == 0 or current_selected_world == wid)

	if scroll_container:
		scroll_container.scroll_vertical = 0


func _update_back_button_text() -> void:
	back_button.text = "◀ WORLDS" if current_selected_world != 0 else "◀ MENU"


func _update_ui() -> void:
	var cleared: int = SaveManager.get_col_completed_count() if SaveManager else 0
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
	for c in worlds_container.get_children():
		c.queue_free()

	for cfg in WORLD_DEFS:
		var wid: int = int(cfg["id"])
		var s_start: int = (wid - 1) * 5 + 1
		var s_end: int = wid * 5

		var section := VBoxContainer.new()
		section.name = "WorldSection_%d" % wid
		section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		section.add_theme_constant_override("separation", 8)

		var header := HBoxContainer.new()
		header.name = "WorldHeader_%d" % wid
		var t_lbl := Label.new()
		t_lbl.name = "TitleLabel"
		t_lbl.text = "WORLD %d — %s" % [wid, str(cfg["name"])]
		t_lbl.add_theme_font_size_override("font_size", 14)
		t_lbl.add_theme_color_override("font_color", Color(cfg["col"]))
		header.add_child(t_lbl)

		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(sp)

		var r_lbl := Label.new()
		r_lbl.text = "STAGES %d–%d" % [s_start, s_end]
		r_lbl.add_theme_font_size_override("font_size", 11)
		r_lbl.add_theme_color_override("font_color", Color(0.56, 0.58, 0.68))
		header.add_child(r_lbl)
		section.add_child(header)

		var grid := GridContainer.new()
		grid.name = "WorldGrid_%d" % wid
		grid.columns = 5
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)

		for lvl_id in range(s_start, s_end + 1):
			var btn := _create_stage_button(lvl_id)
			grid.add_child(btn)

		section.add_child(grid)
		worlds_container.add_child(section)


func _create_stage_button(lvl_id: int) -> Button:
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

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 6)

	var num_lbl := Label.new()
	num_lbl.text = "STAGE %d" % lvl_id
	num_lbl.add_theme_font_size_override("font_size", 14)
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(num_lbl)

	var icon := TextureRect.new()
	icon.name = "StatusIcon"
	icon.custom_minimum_size = Vector2(16, 16)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(icon)
	vbox.add_child(hbox)

	var name_lbl := Label.new()
	name_lbl.name = "NameLabel"
	name_lbl.text = str(STAGE_NAMES.get(lvl_id, "Stage %d" % lvl_id))
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(name_lbl)

	var state_lbl := Label.new()
	state_lbl.name = "StateLabel"
	state_lbl.add_theme_font_size_override("font_size", 11)
	state_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(state_lbl)

	var stars_lbl := Label.new()
	stars_lbl.name = "StarsLabel"
	stars_lbl.add_theme_font_size_override("font_size", 12)
	stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(stars_lbl)

	btn.add_child(vbox)
	btn.pressed.connect(func(): _on_level_pressed(lvl_id))
	return btn


func _refresh_tile_states() -> void:
	for lvl_id in range(1, TOTAL_STAGES + 1):
		var btn := get_level_button(lvl_id)
		if not btn:
			continue
		var vbox := btn.get_node("VBox")
		var num_lbl := vbox.get_child(0).get_child(0) as Label
		var status_icon := vbox.get_child(0).get_child(1) as TextureRect
		var name_lbl := vbox.get_child(1) as Label
		var state_lbl := vbox.get_child(2) as Label
		var stars_lbl := vbox.get_child(3) as Label

		if lvl_id > HIGHEST_IMPLEMENTED_STAGE:
			_apply_btn_style(btn, _style_planned_normal, _style_planned_hover)
			status_icon.texture = lock_icon
			status_icon.visible = true
			num_lbl.add_theme_color_override("font_color", Color(0.50, 0.52, 0.62))
			name_lbl.add_theme_color_override("font_color", Color(0.45, 0.48, 0.58))
			state_lbl.text = "IN DEVELOPMENT"
			state_lbl.add_theme_color_override("font_color", Color(0.46, 0.48, 0.60))
			stars_lbl.text = ""
		elif SaveManager and not SaveManager.is_col_level_unlocked(lvl_id):
			_apply_btn_style(btn, _style_planned_normal, _style_planned_hover)
			status_icon.texture = lock_icon
			status_icon.visible = true
			num_lbl.add_theme_color_override("font_color", Color(0.62, 0.60, 0.72))
			name_lbl.add_theme_color_override("font_color", Color(0.56, 0.56, 0.68))
			state_lbl.text = "LOCKED"
			state_lbl.add_theme_color_override("font_color", Color(0.64, 0.52, 0.62))
			stars_lbl.text = "☆ ☆ ☆"
			stars_lbl.add_theme_color_override("font_color", Color(0.40, 0.40, 0.52))
		elif SaveManager and SaveManager.is_col_level_completed(lvl_id):
			_apply_btn_style(btn, _style_comp_normal, _style_comp_hover)
			status_icon.texture = completed_icon
			status_icon.visible = true
			num_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
			name_lbl.add_theme_color_override("font_color", Color(0.95, 0.94, 0.88))
			state_lbl.text = "COMPLETED"
			state_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.40))
			var s := SaveManager.get_col_level_stars(lvl_id)
			stars_lbl.text = "★ ★ ★" if s >= 3 else ("★ ★ ☆" if s == 2 else "★ ☆ ☆")
			stars_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25))
		else:
			_apply_btn_style(btn, _style_avail_normal, _style_avail_hover)
			status_icon.visible = false
			num_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 1.0))
			name_lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 1.0))
			state_lbl.text = "ENTER CASTLE"
			state_lbl.add_theme_color_override("font_color", Color(0.74, 0.64, 0.98))
			stars_lbl.text = "☆ ☆ ☆"
			stars_lbl.add_theme_color_override("font_color", Color(0.55, 0.52, 0.72))


func _apply_btn_style(btn: Button, n: StyleBoxFlat, h: StyleBoxFlat) -> void:
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("pressed", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("focus", h)


func _on_level_pressed(level_id: int) -> void:
	if (Time.get_ticks_msec() / 1000.0) < _drag_suppress_click_until:
		return
	if level_id > HIGHEST_IMPLEMENTED_STAGE:
		if AudioManager:
			AudioManager.play_sfx("warning")
		modal_title.text = "CHAMBER LOCKED"
		modal_label.text = "This chamber is not open yet. Only World 1 Stages 1–%d are live for survival testing." % HIGHEST_IMPLEMENTED_STAGE
		message_modal.visible = true
		return
	if SaveManager and not SaveManager.is_col_level_unlocked(level_id):
		if AudioManager:
			AudioManager.play_sfx("warning")
		var sname: String = str(STAGE_NAMES.get(level_id, "Stage %d" % level_id))
		modal_title.text = "STAGE %d LOCKED" % level_id
		modal_label.text = "Complete earlier chambers first to unlock Stage %d: %s." % [level_id, sname]
		message_modal.visible = true
		return
	if AudioManager:
		AudioManager.play_sfx("click")
	var tree := get_tree()
	if tree and tree.current_scene and ("TestRunner" in tree.current_scene.name):
		return
	var target_scene: String = str(LEVEL_SCENES.get(level_id, ""))
	if not target_scene.is_empty():
		tree.change_scene_to_file(target_scene)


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
	elif event is InputEventScreenDrag and _is_touch_active and event.index == _drag_touch_id:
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
		_drag_velocity = move_toward(_drag_velocity, 0.0, 1000.0 * delta)
