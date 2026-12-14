class_name NinjaRopeBridge
extends Node2D

## Functional suspended rope bridge for World 2 Stage 9 (Rope Bridge Gauntlet).
## Local origin (0, 0) sits flush with the left deck edge top surface; spans +X to
## plank_count * plank_pitch.
## Features:
## - Dynamic catenary rope sway & gentle downward sag while the player walks across
## - Optional missing plank gaps (overhead/support ropes remain visible)
## - Optional collapsing planks with readable shaking/crimson crack telegraph before drop
## - Automatic timed plank respawn so players can never get permanently soft-locked
## - Every plank StaticBody2D joins group "unstable_platforms" so rewarded revive never
##   spawns the player on a collapsing plank.

enum PlankState {
	SOLID = 0,
	SHAKING = 1,
	FALLING = 2,
	GONE = 3,
}

const PLANK_TEX: Texture2D = preload("res://assets/sprites/nn_rope_plank.png")
const PLANK_WARN_TEX: Texture2D = preload("res://assets/sprites/nn_rope_plank_warn.png")
const POST_TEX: Texture2D = preload("res://assets/sprites/nn_rope_post.png")

@export var plank_count: int = 6
@export var plank_pitch: float = 50.0
@export var plank_width: float = 44.0
@export var plank_height: float = 12.0
@export var gap_indices: Array[int] = []
@export var collapsing_indices: Array[int] = []
@export var collapse_all: bool = false
@export var warn_duration: float = 0.60
@export var respawn_delay: float = 3.2
@export var sway_amplitude: float = 5.5
@export var rope_sag_idle: float = 7.0

var _planks: Array[Dictionary] = []
var _left_post: Sprite2D
var _right_post: Sprite2D
var _top_rope: Line2D
var _under_rope: Line2D
var _current_sag: float = 0.0
var _sway_phase: float = 0.0
var _player_on_bridge: bool = false
var _player_norm_x: float = 0.5
var _warn_sfx_cooldown: float = 0.0
var _is_built: bool = false


func _ready() -> void:
	_rebuild_bridge()


func _get_total_span() -> float:
	return maxf(plank_pitch, float(plank_count) * plank_pitch)


func _is_gap_slot(idx: int) -> bool:
	return gap_indices.has(idx)


func is_plank_collapsing_type(idx: int) -> bool:
	if _is_gap_slot(idx):
		return false
	return collapse_all or collapsing_indices.has(idx)


func _rebuild_bridge() -> void:
	for c in get_children():
		c.queue_free()
	_planks.clear()
	_current_sag = 0.0
	_sway_phase = 0.0
	_player_on_bridge = false
	_warn_sfx_cooldown = 0.0

	var total_span := _get_total_span()

	# Support catenary rope runs continuously beneath the span (even across missing planks)
	_under_rope = Line2D.new()
	_under_rope.name = "UnderRope"
	_under_rope.width = 2.5
	_under_rope.default_color = Color(0.56, 0.42, 0.25, 0.92)
	_under_rope.z_index = -1
	add_child(_under_rope)

	# Upper handrail rope spans post-to-post behind the player so the ninja stays crisp
	_top_rope = Line2D.new()
	_top_rope.name = "HandrailRope"
	_top_rope.width = 2.5
	_top_rope.default_color = Color(0.84, 0.66, 0.40, 0.96)
	_top_rope.z_index = 0
	add_child(_top_rope)

	# Left & right timber anchor posts grounded at bridge endpoints
	_left_post = Sprite2D.new()
	_left_post.name = "LeftPost"
	_left_post.texture = POST_TEX
	_left_post.position = Vector2(-4.0, -16.0)
	_left_post.z_index = 1
	add_child(_left_post)

	_right_post = Sprite2D.new()
	_right_post.name = "RightPost"
	_right_post.texture = POST_TEX
	_right_post.position = Vector2(total_span + 4.0, -16.0)
	_right_post.z_index = 1
	add_child(_right_post)

	# Build discrete plank segments (missing gap slots omit collision & plank visuals)
	for i in range(plank_count):
		var cx := (float(i) + 0.5) * plank_pitch
		var u := (float(i) + 0.5) / maxf(1.0, float(plank_count))
		# Anchor end planks strictly flush (weight 0.0) so walking onto/off solid shrine decks never snags a lip
		var arch_weight := 0.0 if (i == 0 or i == plank_count - 1) else pow(sin(u * PI), 1.35)
		if _is_gap_slot(i):
			_planks.append({
				"idx": i,
				"is_gap": true,
				"center_x": cx,
				"weight": arch_weight,
				"state": PlankState.GONE,
				"timer": 0.0,
				"fall_vel": 0.0,
				"fall_y": 0.0,
				"spin": 0.0,
				"body": null,
				"col": null,
				"sprite": null,
				"cords": [],
			})
			continue

		var body := StaticBody2D.new()
		body.name = "PlankBody_%d" % i
		body.collision_layer = 2
		body.collision_mask = 0
		body.position = Vector2(cx, plank_height * 0.5)
		body.add_to_group("unstable_platforms")

		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(plank_width, plank_height)
		col.shape = rect
		body.add_child(col)

		var spr := Sprite2D.new()
		spr.name = "PlankSprite"
		spr.texture = PLANK_TEX
		spr.z_index = 1
		body.add_child(spr)

		# Give collapsing planks a subtle crimson edge glint so observant players anticipate them
		if is_plank_collapsing_type(i):
			spr.modulate = Color(1.0, 0.90, 0.86, 1.0)

		add_child(body)

		var left_cord := Line2D.new()
		left_cord.width = 1.4
		left_cord.default_color = Color(0.76, 0.58, 0.34, 0.88)
		left_cord.z_index = 0
		add_child(left_cord)

		var right_cord := Line2D.new()
		right_cord.width = 1.4
		right_cord.default_color = Color(0.76, 0.58, 0.34, 0.88)
		right_cord.z_index = 0
		add_child(right_cord)

		_planks.append({
			"idx": i,
			"is_gap": false,
			"center_x": cx,
			"weight": arch_weight,
			"state": PlankState.SOLID,
			"timer": 0.0,
			"fall_vel": 0.0,
			"fall_y": 0.0,
			"spin": (1.8 if (i % 2 == 0) else -1.8),
			"body": body,
			"col": col,
			"sprite": spr,
			"cords": [left_cord, right_cord],
		})

	_is_built = true
	_update_rope_lines()


func reset_hazard() -> void:
	if not _is_built:
		return
	_current_sag = 0.0
	_sway_phase = 0.0
	_player_on_bridge = false
	_warn_sfx_cooldown = 0.0

	for pdata in _planks:
		if pdata["is_gap"]:
			continue
		pdata["state"] = PlankState.SOLID
		pdata["timer"] = 0.0
		pdata["fall_vel"] = 0.0
		pdata["fall_y"] = 0.0
		var body: StaticBody2D = pdata["body"]
		var col: CollisionShape2D = pdata["col"]
		var spr: Sprite2D = pdata["sprite"]
		if is_instance_valid(body):
			body.collision_layer = 2
			body.position = Vector2(float(pdata["center_x"]), plank_height * 0.5)
		if is_instance_valid(col):
			col.disabled = false
		if is_instance_valid(spr):
			spr.texture = PLANK_TEX
			spr.position = Vector2.ZERO
			spr.rotation = 0.0
			spr.visible = true
			spr.modulate = Color(1.0, 0.90, 0.86, 1.0) if is_plank_collapsing_type(int(pdata["idx"])) else Color.WHITE
		for cord in pdata["cords"]:
			if is_instance_valid(cord):
				(cord as Line2D).visible = true

	_update_rope_lines()


func _get_active_player() -> CharacterBody2D:
	var tree := get_tree()
	if not tree:
		return null
	for node in tree.get_nodes_in_group("player"):
		if is_instance_valid(node) and node is CharacterBody2D and node.is_inside_tree():
			if "is_alive" in node and node.is_alive:
				return node
	return null


func _physics_process(delta: float) -> void:
	if not _is_built:
		return
	_warn_sfx_cooldown = maxf(0.0, _warn_sfx_cooldown - delta)

	var total_span := _get_total_span()
	var player := _get_active_player()
	var on_bridge_now := false

	if player:
		var local_p := to_local(player.global_position)
		var foot_y := local_p.y + 17.0
		if local_p.x >= -8.0 and local_p.x <= total_span + 8.0 and foot_y >= -10.0 and foot_y <= 18.0 and player.velocity.y >= -10.0:
			var stepped_idx := int(clampf(floorf(local_p.x / plank_pitch), 0.0, float(plank_count - 1)))
			var pdata: Dictionary = _planks[stepped_idx]
			if not pdata["is_gap"] and int(pdata["state"]) in [PlankState.SOLID, PlankState.SHAKING]:
				var half_w := plank_width * 0.5 + 8.0
				if absf(local_p.x - float(pdata["center_x"])) <= half_w and absf(foot_y) <= 11.0:
					on_bridge_now = true
					_player_norm_x = clampf(local_p.x / total_span, 0.0, 1.0)
					if is_plank_collapsing_type(stepped_idx) and int(pdata["state"]) == PlankState.SOLID:
						_trigger_plank_shake(pdata)

	_player_on_bridge = on_bridge_now
	_sway_phase += delta * (7.2 if on_bridge_now else 2.2)
	var target_sag := 0.0
	if on_bridge_now:
		var pos_bias := 0.65 + 0.35 * sin(_player_norm_x * PI)
		target_sag = clampf(sway_amplitude * pos_bias + sin(_sway_phase) * 0.9, 0.0, sway_amplitude)
	else:
		target_sag = maxf(0.0, sin(_sway_phase) * 0.35)
	_current_sag = move_toward(_current_sag, target_sag, delta * (22.0 if on_bridge_now else 12.0))

	# Step individual plank positions and collapse/respawn state machines
	for pdata in _planks:
		if pdata["is_gap"]:
			continue
		var st := int(pdata["state"])
		var sag_y := float(pdata["weight"]) * _current_sag
		var body: StaticBody2D = pdata["body"]
		var col: CollisionShape2D = pdata["col"]
		var spr: Sprite2D = pdata["sprite"]

		match st:
			PlankState.SOLID:
				# Keep collision flush at y=plank_height*0.5 so walking across planks/deck seams never snags a lip;
				# visual sway/sag drives plank sprites, suspender cords, and catenary ropes cleanly.
				if is_instance_valid(body):
					body.position = Vector2(float(pdata["center_x"]), plank_height * 0.5)
				if is_instance_valid(spr):
					spr.position = Vector2(0.0, sag_y)
					spr.rotation = sin(_sway_phase * 0.8 + float(pdata["idx"]) * 0.9) * (0.045 if on_bridge_now else 0.012) * float(pdata["weight"])
			PlankState.SHAKING:
				pdata["timer"] = float(pdata["timer"]) - delta
				if is_instance_valid(body):
					body.position = Vector2(float(pdata["center_x"]), plank_height * 0.5)
				if is_instance_valid(spr):
					spr.position.x = sin(_sway_phase * 8.5 + float(pdata["idx"]) * 1.7) * 2.2
					spr.position.y = sag_y + absf(sin(_sway_phase * 6.0)) * 0.8
				if float(pdata["timer"]) <= 0.0:
					pdata["state"] = PlankState.FALLING
					pdata["timer"] = 0.48
					pdata["fall_vel"] = 28.0
					pdata["fall_y"] = sag_y
					if is_instance_valid(col):
						col.disabled = true
					if is_instance_valid(body):
						body.collision_layer = 0
					for cord in pdata["cords"]:
						if is_instance_valid(cord):
							(cord as Line2D).visible = false
			PlankState.FALLING:
				pdata["timer"] = float(pdata["timer"]) - delta
				pdata["fall_vel"] = float(pdata["fall_vel"]) + 760.0 * delta
				pdata["fall_y"] = float(pdata["fall_y"]) + float(pdata["fall_vel"]) * delta
				if is_instance_valid(spr):
					spr.position.y = float(pdata["fall_y"])
					spr.rotation += float(pdata["spin"]) * delta
					spr.modulate.a = clampf(float(pdata["timer"]) / 0.48, 0.0, 1.0)
				if float(pdata["timer"]) <= 0.0:
					pdata["state"] = PlankState.GONE
					pdata["timer"] = respawn_delay
					if is_instance_valid(spr):
						spr.visible = false
			PlankState.GONE:
				pdata["timer"] = float(pdata["timer"]) - delta
				if float(pdata["timer"]) <= 0.0:
					pdata["state"] = PlankState.SOLID
					pdata["fall_vel"] = 0.0
					pdata["fall_y"] = 0.0
					if is_instance_valid(body):
						body.collision_layer = 2
						body.position = Vector2(float(pdata["center_x"]), plank_height * 0.5)
					if is_instance_valid(col):
						col.disabled = false
					if is_instance_valid(spr):
						spr.visible = true
						spr.texture = PLANK_TEX
						spr.position = Vector2(0.0, sag_y)
						spr.rotation = 0.0
						spr.modulate = Color(1.0, 0.90, 0.86, 1.0) if is_plank_collapsing_type(int(pdata["idx"])) else Color.WHITE
					for cord in pdata["cords"]:
						if is_instance_valid(cord):
							(cord as Line2D).visible = true

	_update_rope_lines()


func _trigger_plank_shake(pdata: Dictionary) -> void:
	pdata["state"] = PlankState.SHAKING
	pdata["timer"] = warn_duration
	var spr: Sprite2D = pdata["sprite"]
	if is_instance_valid(spr):
		spr.texture = PLANK_WARN_TEX
		spr.modulate = Color.WHITE
	if AudioManager and _warn_sfx_cooldown <= 0.0:
		AudioManager.play_sfx("warning")
		_warn_sfx_cooldown = 0.35


func step_plank_trigger_for_test(idx: int) -> bool:
	if idx < 0 or idx >= _planks.size():
		return false
	var pdata: Dictionary = _planks[idx]
	if pdata["is_gap"] or not is_plank_collapsing_type(idx):
		return false
	if int(pdata["state"]) == PlankState.SOLID:
		_trigger_plank_shake(pdata)
		return true
	return false


func _update_rope_lines() -> void:
	if not _top_rope or not _under_rope:
		return
	var total_span := _get_total_span()
	var segs := maxi(8, plank_count * 2)
	var top_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	for s in range(segs + 1):
		var u := float(s) / float(segs)
		var rx := lerpf(-4.0, total_span + 4.0, u)
		var w := sin(u * PI)
		var sag_total := (rope_sag_idle + _current_sag) * w
		top_pts.append(Vector2(rx, -33.0 + sag_total))
		bot_pts.append(Vector2(rx, 9.0 + _current_sag * w))
	_top_rope.points = top_pts
	_under_rope.points = bot_pts

	for pdata in _planks:
		if pdata["is_gap"]:
			continue
		var cords: Array = pdata["cords"]
		if cords.size() != 2:
			continue
		var cx := float(pdata["center_x"])
		var half_span := plank_width * 0.40
		var y_bot := plank_height * 0.25 + float(pdata["weight"]) * _current_sag
		for k in range(2):
			var cord := cords[k] as Line2D
			if not is_instance_valid(cord):
				continue
			var x_pt := cx + (-half_span if k == 0 else half_span)
			var u := clampf((x_pt + 4.0) / (total_span + 8.0), 0.0, 1.0)
			var y_top := -33.0 + (rope_sag_idle + _current_sag) * sin(u * PI)
			cord.points = PackedVector2Array([Vector2(x_pt, y_top), Vector2(x_pt, y_bot)])


func get_bridge_span() -> float:
	return _get_total_span()


func get_plank_count() -> int:
	return plank_count


func get_gap_count() -> int:
	var c := 0
	for pdata in _planks:
		if pdata["is_gap"]:
			c += 1
	return c


func get_intact_plank_count() -> int:
	var c := 0
	for pdata in _planks:
		if not pdata["is_gap"] and int(pdata["state"]) in [PlankState.SOLID, PlankState.SHAKING]:
			c += 1
	return c


func get_plank_state(idx: int) -> int:
	if idx < 0 or idx >= _planks.size():
		return -1
	return int(_planks[idx]["state"])


func is_player_on_bridge() -> bool:
	return _player_on_bridge


func get_current_sway_offset() -> float:
	return _current_sag
