class_name BulletBetrayalFurnaceVent
extends Area2D

## Volcanic high-pressure furnace flame jet hazard for Bullet Betrayal Stage 17.
## Cycles: COOLDOWN (safe) -> PRESSURIZING (visual amber gauge + nozzle rumble + pilot line, non-lethal)
## -> BLASTING (lethal flame plume killing player in 1 hit). Never emits warning/loop SFX and never
## blocks player bullets or enemy fireballs.

enum State {
	COOLDOWN,
	PRESSURIZING,
	BLASTING,
}

@export_enum("UP", "DOWN") var jet_direction: int = 0
@export var jet_length: float = 68.0
@export var jet_width: float = 20.0
@export var cooldown_duration: float = 1.25
@export var warn_duration: float = 0.85
@export var active_duration: float = 0.95
@export var phase_offset: float = 0.0
@export var auto_cycle: bool = true
@export var silent_mode: bool = true

var state: State = State.COOLDOWN
var _timer: float = 0.0
var _pulse_time: float = 0.0
var _nozzle_base_pos: Vector2 = Vector2(0.0, -10.0)

@onready var emitter_rig: Node2D = $EmitterRig
@onready var warning_line: ColorRect = $EmitterRig/WarningLine
@onready var plume_sprite: Sprite2D = $EmitterRig/PlumeSprite
@onready var flame_particles: CPUParticles2D = $EmitterRig/FlameParticles
@onready var nozzle_sprite: Sprite2D = $EmitterRig/NozzleSprite
@onready var sight_gauge: ColorRect = $EmitterRig/SightGauge
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	z_index = 2
	add_to_group("furnace_vents")
	add_to_group("hazards")
	collision_layer = 4
	collision_mask = 1
	monitoring = true
	monitorable = true

	if nozzle_sprite:
		_nozzle_base_pos = nozzle_sprite.position

	_configure_geometry()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	reset_vent()

func _configure_geometry() -> void:
	var dir_sign := -1.0 if jet_direction == 0 else 1.0
	if emitter_rig:
		emitter_rig.rotation = 0.0 if jet_direction == 0 else PI

	var nozzle_offset := 14.0
	var plume_center_local_y := -(nozzle_offset + jet_length * 0.5)
	if plume_sprite:
		plume_sprite.position = Vector2(0.0, plume_center_local_y)
		plume_sprite.region_enabled = true
		plume_sprite.region_rect = Rect2(0.0, 0.0, maxf(24.0, jet_width + 6.0), jet_length)
	if warning_line:
		warning_line.offset_left = -2.5
		warning_line.offset_right = 2.5
		warning_line.offset_top = -(nozzle_offset + jet_length)
		warning_line.offset_bottom = -nozzle_offset
	if flame_particles:
		flame_particles.position = Vector2(0.0, -nozzle_offset)
		flame_particles.lifetime = clampf(jet_length / 115.0, 0.42, 0.95)
	if collision_shape:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(jet_width, jet_length)
		collision_shape.shape = shape
		collision_shape.position = Vector2(0.0, dir_sign * (nozzle_offset + jet_length * 0.5))

func reset_vent() -> void:
	_pulse_time = 0.0
	var total := maxf(0.1, cooldown_duration + warn_duration + active_duration)
	var t := fposmod(phase_offset, total)
	if t < cooldown_duration:
		_enter_cooldown(cooldown_duration - t)
	elif t < cooldown_duration + warn_duration:
		_enter_pressurizing(warn_duration - (t - cooldown_duration))
	else:
		_enter_blasting(active_duration - (t - cooldown_duration - warn_duration))

func _physics_process(delta: float) -> void:
	_pulse_time += delta * 26.0
	if not auto_cycle:
		_update_visual_fx()
		return

	_timer -= delta
	if _timer <= 0.0:
		match state:
			State.COOLDOWN:
				_enter_pressurizing(warn_duration)
			State.PRESSURIZING:
				_enter_blasting(active_duration)
			State.BLASTING:
				_enter_cooldown(cooldown_duration)
	else:
		_update_visual_fx()

	if state == State.BLASTING:
		for body in get_overlapping_bodies():
			_check_kill_player(body)

func _update_visual_fx() -> void:
	match state:
		State.COOLDOWN:
			if nozzle_sprite:
				nozzle_sprite.position = _nozzle_base_pos
				nozzle_sprite.modulate = Color(0.88, 0.85, 0.86, 1.0)
			if sight_gauge:
				sight_gauge.color = Color(0.38, 0.14, 0.10, 0.85)
		State.PRESSURIZING:
			var strobe := 0.5 + 0.5 * sin(_pulse_time * 1.35)
			if nozzle_sprite:
				nozzle_sprite.position = _nozzle_base_pos + Vector2(sin(_pulse_time * 2.2) * 0.9, 0.0)
				nozzle_sprite.modulate = Color(1.18, 0.92 + 0.12 * strobe, 0.78, 1.0)
			if sight_gauge:
				sight_gauge.color = Color(1.0, 0.62 + 0.34 * strobe, 0.14, 0.98)
			if warning_line:
				warning_line.color = Color(1.0, 0.52 + 0.36 * strobe, 0.12, 0.42 + 0.38 * strobe)
		State.BLASTING:
			var flicker := 0.5 + 0.5 * sin(_pulse_time * 1.9)
			if nozzle_sprite:
				nozzle_sprite.position = _nozzle_base_pos
				nozzle_sprite.modulate = Color(1.25, 0.94, 0.80, 1.0)
			if sight_gauge:
				sight_gauge.color = Color(1.0, 0.92, 0.48, 1.0)
			if plume_sprite:
				plume_sprite.region_rect.position.y = fmod(_pulse_time * 7.5, 64.0)
				plume_sprite.modulate = Color(1.0, 0.88 + 0.12 * flicker, 0.72 + 0.18 * flicker, 0.96)

func _enter_cooldown(dur: float) -> void:
	state = State.COOLDOWN
	_timer = dur
	if warning_line:
		warning_line.visible = false
	if plume_sprite:
		plume_sprite.visible = false
	if flame_particles:
		flame_particles.emitting = false
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	_update_visual_fx()

func _enter_pressurizing(dur: float) -> void:
	state = State.PRESSURIZING
	_timer = dur
	if warning_line:
		warning_line.visible = true
	if plume_sprite:
		plume_sprite.visible = false
	if flame_particles:
		flame_particles.emitting = false
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	_update_visual_fx()

func _enter_blasting(dur: float) -> void:
	state = State.BLASTING
	_timer = dur
	if warning_line:
		warning_line.visible = false
	if plume_sprite:
		plume_sprite.visible = true
	if flame_particles:
		flame_particles.emitting = true
	if collision_shape:
		collision_shape.disabled = false
	_update_visual_fx()
	for body in get_overlapping_bodies():
		_check_kill_player(body)

func _on_body_entered(body: Node2D) -> void:
	if state == State.BLASTING:
		_check_kill_player(body)

func _on_area_entered(area: Area2D) -> void:
	if state != State.BLASTING or not area:
		return
	if area.is_in_group("player_hurtbox"):
		var owner_node := area.owner if area.owner else area
		_check_kill_player(owner_node)

func _check_kill_player(node: Node) -> void:
	if node and node.is_in_group("player"):
		if "is_alive" in node and not node.is_alive:
			return
		if node.has_method("take_damage"):
			node.take_damage(1)

func is_vent_threatening_at(pos: Vector2) -> bool:
	if state == State.COOLDOWN:
		return false
	var half_x := jet_width * 0.5 + 22.0
	if absf(pos.x - global_position.x) > half_x:
		return false
	var dir_sign := -1.0 if jet_direction == 0 else 1.0
	var start_y := global_position.y + dir_sign * 14.0
	var end_y := global_position.y + dir_sign * (14.0 + jet_length)
	var min_y := minf(start_y, end_y) - 22.0
	var max_y := maxf(start_y, end_y) + 22.0
	return pos.y >= min_y and pos.y <= max_y
