class_name BulletBetrayalBloodPendulum
extends Node2D

## Ancient swinging crimson scythe / sacrificial censer for Stage 18 (Blood Temple).
## Origin sits at the overhead vault pivot (0, 0).
## Swings deterministically along a dotted crimson arc guide, killing on contact via Layer 4 BladeArea.
## Includes a non-lethal Layer 4 ReviveGuardArea across its lower nadir sweep so safe-revive checks
## automatically avoid dropping revived players into an inbound scythe without modifying shared player code.

@export var chain_length: float = 128.0
@export var swing_amplitude_deg: float = 50.0
@export var cycle_period: float = 2.10
@export var phase_offset: float = 0.0
@export var blade_radius: float = 15.0
@export var revive_guard_half_width: float = 46.0
@export var active: bool = true:
	set(val):
		active = val
		if is_node_ready():
			_sync_active_colliders()

var current_angle_rad: float = 0.0
var _elapsed: float = 0.0

@onready var arm_pivot: Node2D = $ArmPivot
@onready var chain_rect: TextureRect = $ArmPivot/ChainRect
@onready var blade_sprite: Sprite2D = $ArmPivot/BladeSprite
@onready var blade_area: Area2D = $ArmPivot/BladeArea
@onready var blade_col: CollisionShape2D = $ArmPivot/BladeArea/BladeCol
@onready var arc_guide: Line2D = $SwingArcGuide
@onready var revive_guard_area: Area2D = $ReviveGuardArea
@onready var revive_guard_col: CollisionShape2D = $ReviveGuardArea/GuardCol

func _ready() -> void:
	z_index = 2
	add_to_group("blood_pendulums")
	add_to_group("hazards")

	if blade_area:
		blade_area.add_to_group("hazards")
		blade_area.collision_layer = 4
		blade_area.collision_mask = 1
		blade_area.monitoring = true
		blade_area.monitorable = true
		blade_area.body_entered.connect(_on_blade_body_entered)

	if revive_guard_area:
		# Non-lethal in gameplay (collision_mask = 0, no body_entered); queried on Layer 4 by revive checks.
		revive_guard_area.collision_layer = 4
		revive_guard_area.collision_mask = 0
		revive_guard_area.monitoring = false
		revive_guard_area.monitorable = true

	_configure_geometry()
	reset()

func _configure_geometry() -> void:
	var arm_len := maxf(56.0, chain_length)
	if chain_rect:
		chain_rect.offset_left = -4.0
		chain_rect.offset_right = 4.0
		chain_rect.offset_top = 0.0
		chain_rect.offset_bottom = arm_len + 4.0
	if blade_sprite:
		blade_sprite.position = Vector2(0.0, arm_len + 12.0)
	if blade_area:
		blade_area.position = Vector2(0.0, arm_len + 16.0)
	if blade_col:
		var circle := CircleShape2D.new()
		circle.radius = maxf(10.0, blade_radius)
		blade_col.shape = circle
	if arc_guide:
		arc_guide.clear_points()
		var amp_rad := deg_to_rad(clampf(swing_amplitude_deg, 10.0, 82.0))
		var tip_r := arm_len + 16.0
		for idx in range(17):
			var frac := -1.0 + (2.0 * float(idx) / 16.0)
			var theta := frac * amp_rad
			arc_guide.add_point(Vector2(-sin(theta) * tip_r, cos(theta) * tip_r))
	if revive_guard_area and revive_guard_col:
		var grect := RectangleShape2D.new()
		grect.size = Vector2(maxf(32.0, revive_guard_half_width * 2.0), blade_radius * 2.4 + 24.0)
		revive_guard_col.shape = grect
		revive_guard_area.position = Vector2(0.0, arm_len + 16.0)

func reset() -> void:
	_elapsed = phase_offset
	_apply_swing_transform()

func set_phase_immediate(phase_sec: float) -> void:
	_elapsed = phase_sec
	_apply_swing_transform()

func _physics_process(delta: float) -> void:
	if not active:
		return
	_elapsed += delta
	_apply_swing_transform()
	_check_overlapping_players()

func _apply_swing_transform() -> void:
	var period := maxf(0.4, cycle_period)
	var amp_rad := deg_to_rad(clampf(swing_amplitude_deg, 10.0, 82.0))
	current_angle_rad = amp_rad * sin(_elapsed * TAU / period)
	if arm_pivot:
		arm_pivot.rotation = current_angle_rad
	_sync_active_colliders()

func _sync_active_colliders() -> void:
	if blade_area and blade_col:
		blade_col.set_deferred("disabled", not active)
	if revive_guard_col:
		revive_guard_col.set_deferred("disabled", not active)

func _check_overlapping_players() -> void:
	if not active or not blade_area:
		return
	for body in blade_area.get_overlapping_bodies():
		_on_blade_body_entered(body)

func _on_blade_body_entered(body: Node2D) -> void:
	if not active:
		return
	if body and (body is BulletBetrayalPlayer or body.is_in_group("player")):
		if "is_alive" in body and body.is_alive and body.has_method("take_damage"):
			body.take_damage(1)

func is_pendulum_threatening_at(pos: Vector2) -> bool:
	if not active:
		return false
	var arm_len := maxf(56.0, chain_length) + 16.0
	var arc_center := global_position + Vector2(0.0, arm_len)
	return absf(pos.x - arc_center.x) <= revive_guard_half_width and absf(pos.y - arc_center.y) <= (blade_radius + 26.0)
