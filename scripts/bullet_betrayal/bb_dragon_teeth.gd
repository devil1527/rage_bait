class_name BulletBetrayalDragonTeeth
extends Area2D

## Giant Fossilized Dragon Teeth Fang Trap for Bullet Betrayal World 4 (Stage 16).
## Cycles deterministically through RETRACTED -> RUMBLE_WARNING -> EXTENDED -> RETRACTING.
## Supports FLOOR_UP (emerging upward) and CEILING_DOWN (biting down as full jaw gate).
## Fangs clip cleanly inside bone gum sockets when retracted and enable hitbox only when biting.

signal rumble_started
signal teeth_snapped
signal teeth_retracted

enum JawOrientation {
	FLOOR_UP = 0,
	CEILING_DOWN = 1,
}

enum State {
	RETRACTED,
	RUMBLE_WARNING,
	EXTENDED,
	RETRACTING,
}

@export var orientation: JawOrientation = JawOrientation.FLOOR_UP
@export var tooth_length: float = 44.0
@export var fang_width: float = 24.0
@export var retracted_duration: float = 1.25
@export var warning_duration: float = 0.68
@export var extended_duration: float = 0.85
@export var retract_duration: float = 0.32
@export var phase_offset: float = 0.0
@export var active: bool = true

var state: State = State.RETRACTED
var _elapsed: float = 0.0
var _extension: float = 0.0
var _pulse_time: float = 0.0

var _tex_up: Texture2D = preload("res://assets/sprites/bb_dragon_tooth_up.png")
var _tex_down: Texture2D = preload("res://assets/sprites/bb_dragon_tooth_down.png")

@onready var socket_sprite: Sprite2D = $SocketSprite
@onready var warning_glow: ColorRect = $WarningGlow
@onready var fang_clip: Control = $FangClip
@onready var fang_sprite: Sprite2D = $FangClip/FangSprite
@onready var grit_particles: CPUParticles2D = $GritParticles
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	z_index = 1
	add_to_group("dragon_teeth")
	add_to_group("hazards")
	collision_layer = 4
	collision_mask = 1
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	_apply_geometry()
	reset()

func _apply_geometry() -> void:
	var length := maxf(28.0, tooth_length)
	var width := maxf(18.0, fang_width)
	var sign_dir := -1.0 if orientation == JawOrientation.FLOOR_UP else 1.0

	if fang_sprite:
		fang_sprite.texture = _tex_up if orientation == JawOrientation.FLOOR_UP else _tex_down
		fang_sprite.scale = Vector2(width / 24.0, length / 48.0)

	if fang_clip:
		fang_clip.offset_left = -width * 0.6
		fang_clip.offset_right = width * 0.6
		if orientation == JawOrientation.FLOOR_UP:
			fang_clip.offset_top = -length - 4.0
			fang_clip.offset_bottom = 0.0
		else:
			fang_clip.offset_top = 0.0
			fang_clip.offset_bottom = length + 4.0

	if socket_sprite:
		socket_sprite.scale = Vector2(maxf(0.85, width / 26.0), 1.0)
		socket_sprite.flip_v = (orientation == JawOrientation.CEILING_DOWN)
		socket_sprite.position = Vector2(0.0, -3.0 * sign_dir)

	if warning_glow:
		warning_glow.offset_left = -width * 0.55
		warning_glow.offset_right = width * 0.55
		warning_glow.offset_top = -5.0 if orientation == JawOrientation.FLOOR_UP else -1.0
		warning_glow.offset_bottom = 1.0 if orientation == JawOrientation.FLOOR_UP else 5.0

	if grit_particles:
		grit_particles.direction = Vector2(0.0, sign_dir)
		grit_particles.gravity = Vector2(0.0, 260.0)

func _total_cycle() -> float:
	return maxf(0.9, retracted_duration + warning_duration + extended_duration + retract_duration)

func reset() -> void:
	_elapsed = fmod(maxf(0.0, phase_offset), _total_cycle())
	_pulse_time = 0.0
	_sync_state(0.0)

func _physics_process(delta: float) -> void:
	if not active:
		return
	_pulse_time += delta * 36.0
	_elapsed = fmod(_elapsed + delta, _total_cycle())
	_sync_state(delta)

	if state == State.EXTENDED or (state == State.RETRACTING and _extension > 12.0):
		for body in get_overlapping_bodies():
			_check_hit_player(body)
		var tree := get_tree()
		if tree and collision_shape and collision_shape.shape is RectangleShape2D:
			var rsize := (collision_shape.shape as RectangleShape2D).size
			var cpos := global_position + collision_shape.position
			for p in tree.get_nodes_in_group("player"):
				if is_instance_valid(p) and ("is_alive" in p and p.is_alive):
					var px: float = p.global_position.x
					var phead: float = p.global_position.y - 12.0
					var pfeet: float = p.global_position.y + 16.0
					if (px + 8.0) > (cpos.x - rsize.x * 0.5) and (px - 8.0) < (cpos.x + rsize.x * 0.5):
						if pfeet > (cpos.y - rsize.y * 0.5) and phead < (cpos.y + rsize.y * 0.5):
							_check_hit_player(p)

func _sync_state(_delta: float) -> void:
	var total := _total_cycle()
	var t_in := fmod(_elapsed, total)
	var t_ret := maxf(0.25, retracted_duration)
	var t_warn := t_ret + maxf(0.25, warning_duration)
	var t_ext := t_warn + maxf(0.25, extended_duration)
	var length := maxf(28.0, tooth_length)

	var prev := state
	if t_in < t_ret:
		state = State.RETRACTED
		_extension = 0.0
	elif t_in < t_warn:
		state = State.RUMBLE_WARNING
		var p := clampf((t_in - t_ret) / maxf(0.01, warning_duration), 0.0, 1.0)
		_extension = lerpf(4.0, 9.0, p)
	elif t_in < t_ext:
		state = State.EXTENDED
		var p := clampf((t_in - t_warn) / 0.10, 0.0, 1.0)
		_extension = lerpf(9.0, length, p)
	else:
		state = State.RETRACTING
		var p := clampf((t_in - t_ext) / maxf(0.01, retract_duration), 0.0, 1.0)
		_extension = lerpf(length, 0.0, p)

	if state != prev:
		if state == State.RUMBLE_WARNING:
			if AudioManager:
				AudioManager.play_sfx("warning")
			rumble_started.emit()
		elif state == State.EXTENDED:
			if AudioManager:
				AudioManager.play_sfx("claw_slash")
			teeth_snapped.emit()
		elif state == State.RETRACTED:
			teeth_retracted.emit()

	_sync_visuals_and_hitbox()

func _sync_visuals_and_hitbox() -> void:
	var length := maxf(28.0, tooth_length)
	var width := maxf(18.0, fang_width)
	var sign_dir := -1.0 if orientation == JawOrientation.FLOOR_UP else 1.0
	var is_dangerous := (state == State.EXTENDED or (state == State.RETRACTING and _extension > 12.0))

	if collision_shape:
		collision_shape.disabled = not is_dangerous
		if is_dangerous:
			var rect := RectangleShape2D.new()
			var active_h := maxf(10.0, _extension - 4.0)
			rect.size = Vector2(maxf(12.0, width - 8.0), active_h)
			collision_shape.shape = rect
			collision_shape.position = Vector2(0.0, sign_dir * active_h * 0.5)

	if fang_sprite and fang_clip:
		fang_sprite.visible = (_extension > 0.5)
		var jitter_x := sin(_pulse_time) * 2.0 if state == State.RUMBLE_WARNING else 0.0
		var center_local_x := width * 0.6 + jitter_x
		if orientation == JawOrientation.FLOOR_UP:
			var hidden_offset := length - _extension
			fang_sprite.position = Vector2(center_local_x, (length * 0.5 + 4.0) + hidden_offset)
		else:
			var hidden_offset := length - _extension
			fang_sprite.position = Vector2(center_local_x, (length * 0.5) - hidden_offset)
		fang_sprite.modulate = Color(1.3, 0.72, 0.45, 1.0) if state == State.RUMBLE_WARNING else Color.WHITE

	if warning_glow:
		warning_glow.visible = (state == State.RUMBLE_WARNING or state == State.EXTENDED)
		var pulse := 0.5 + 0.5 * sin(_pulse_time * 0.7)
		warning_glow.color = Color(1.0, 0.34, 0.12, 0.45 + 0.45 * pulse)

	if grit_particles:
		grit_particles.emitting = (state == State.RUMBLE_WARNING)

func _on_body_entered(body: Node2D) -> void:
	if state == State.EXTENDED or (state == State.RETRACTING and _extension > 12.0):
		_check_hit_player(body)

func _check_hit_player(body: Node) -> void:
	if not active:
		return
	if body is BulletBetrayalPlayer or (body and body.is_in_group("player")):
		if "is_alive" in body and not body.is_alive:
			return
		if body.has_method("take_damage"):
			body.take_damage(1)

func is_teeth_threatening_at(pos: Vector2) -> bool:
	if not active or state == State.RETRACTED:
		return false
	if absf(pos.x - global_position.x) > (fang_width * 0.5 + 18.0):
		return false
	if orientation == JawOrientation.FLOOR_UP:
		return pos.y >= (global_position.y - tooth_length - 20.0) and pos.y <= (global_position.y + 22.0)
	return pos.y >= (global_position.y - 22.0) and pos.y <= (global_position.y + tooth_length + 20.0)
