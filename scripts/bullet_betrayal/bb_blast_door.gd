class_name BulletBetrayalBlastDoor
extends StaticBody2D

## Timed armored obsidian-iron blast shutter for Bullet Betrayal Stage 17.
## Origin sits at the deck floor center (global_position.y = floor_y).
## Cycles: OPEN (passable, clear sightlines & shots) -> CLOSING_WARN (strobe chevron, passable & shootable)
## -> CLOSED (solid Layer 2 shutter blocking player movement, player bullets, AND dragon fireballs)
## -> OPENING (smooth upward retract).
## When closed, an ImpactSensor spawns sparks + armor shield flash on projectile hits, and performs
## hazard-aware lateral push-out if the player overlaps the threshold on seal.

enum State {
	OPEN,
	CLOSING_WARN,
	CLOSED,
	OPENING,
}

@export var clear_height: float = 100.0
@export var door_width: float = 24.0
@export var open_duration: float = 2.00
@export var warn_duration: float = 0.80
@export var closed_duration: float = 1.10
@export var opening_duration: float = 0.35
@export var phase_offset: float = 0.0
@export var auto_cycle: bool = true

var state: State = State.OPEN
var _timer: float = 0.0
var _pulse_time: float = 0.0
var _drop_height: float = 0.0
var _flash_timer: float = 0.0

var _door_shape: RectangleShape2D = null
var _sensor_shape: RectangleShape2D = null

@onready var hood_sprite: Sprite2D = $HoodSprite
@onready var status_led: ColorRect = $StatusLED
@onready var warn_beam: ColorRect = $WarnBeam
@onready var shutter_sprite: Sprite2D = $ShutterSprite
@onready var shield_flash: ColorRect = $ShieldFlash
@onready var door_collision: CollisionShape2D = $DoorCollision
@onready var impact_sensor: Area2D = $ImpactSensor
@onready var impact_collision: CollisionShape2D = $ImpactSensor/ImpactCollision
@onready var spark_particles: CPUParticles2D = $SparkParticles

func _ready() -> void:
	z_index = 2
	add_to_group("blast_doors")
	collision_layer = 2
	collision_mask = 0

	_door_shape = RectangleShape2D.new()
	if door_collision:
		door_collision.shape = _door_shape
	_sensor_shape = RectangleShape2D.new()
	if impact_collision:
		impact_collision.shape = _sensor_shape

	if impact_sensor:
		impact_sensor.collision_layer = 0
		impact_sensor.collision_mask = 384 # PlayerBullet (128) | DragonFireball (256)
		impact_sensor.area_entered.connect(_on_projectile_hit_shield)

	_configure_static_hood()
	reset_door()

func _configure_static_hood() -> void:
	if hood_sprite:
		hood_sprite.position = Vector2(0.0, -clear_height - 14.0)
	if status_led:
		status_led.offset_left = -7.0
		status_led.offset_right = 7.0
		status_led.offset_top = -clear_height - 23.0
		status_led.offset_bottom = -clear_height - 15.0
	if warn_beam:
		warn_beam.offset_left = -door_width * 0.5
		warn_beam.offset_right = door_width * 0.5
		warn_beam.offset_top = -clear_height
		warn_beam.offset_bottom = 0.0

func reset_door() -> void:
	_pulse_time = 0.0
	_flash_timer = 0.0
	var total := maxf(0.1, open_duration + warn_duration + closed_duration + opening_duration)
	var t := fposmod(phase_offset, total)
	if t < open_duration:
		_enter_open(open_duration - t)
	elif t < open_duration + warn_duration:
		_enter_closing_warn(warn_duration - (t - open_duration))
	elif t < open_duration + warn_duration + closed_duration:
		_enter_closed(closed_duration - (t - open_duration - warn_duration), false)
	else:
		_enter_opening(opening_duration - (t - open_duration - warn_duration - closed_duration))

func _physics_process(delta: float) -> void:
	_pulse_time += delta * 28.0
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer <= 0.0 and shield_flash:
			shield_flash.visible = false

	if not auto_cycle:
		_update_visual_fx()
		return

	_timer -= delta
	if _timer <= 0.0:
		match state:
			State.OPEN:
				_enter_closing_warn(warn_duration)
			State.CLOSING_WARN:
				_enter_closed(closed_duration, true)
			State.CLOSED:
				_enter_opening(opening_duration)
			State.OPENING:
				_enter_open(open_duration)
	else:
		if state == State.OPENING and opening_duration > 0.01:
			var frac := clampf(_timer / opening_duration, 0.0, 1.0)
			_apply_shutter_geometry(clear_height * frac, frac > 0.36)
		elif state == State.CLOSING_WARN and warn_duration > 0.01:
			var warn_elapsed := 1.0 - clampf(_timer / warn_duration, 0.0, 1.0)
			# Peek shutter down only 10 px inside the top lintel during warning (stays far above shots/player)
			_apply_shutter_geometry(4.0 + 8.0 * warn_elapsed, false)

	_update_visual_fx()

func _enter_open(dur: float) -> void:
	state = State.OPEN
	_timer = dur
	_apply_shutter_geometry(0.0, false)
	if warn_beam:
		warn_beam.visible = false
	_update_visual_fx()

func _enter_closing_warn(dur: float) -> void:
	state = State.CLOSING_WARN
	_timer = dur
	_apply_shutter_geometry(8.0, false)
	if warn_beam:
		warn_beam.visible = true
	_update_visual_fx()

func _enter_closed(dur: float, push_overlapping_player: bool) -> void:
	state = State.CLOSED
	_timer = dur
	if warn_beam:
		warn_beam.visible = false
	_apply_shutter_geometry(clear_height, true)
	if push_overlapping_player:
		_push_overlapping_players_safely()
	_update_visual_fx()

func _enter_opening(dur: float) -> void:
	state = State.OPENING
	_timer = dur
	if warn_beam:
		warn_beam.visible = false
	var frac := clampf(_timer / maxf(0.01, opening_duration), 0.0, 1.0)
	_apply_shutter_geometry(clear_height * frac, frac > 0.36)
	_update_visual_fx()

func _apply_shutter_geometry(drop_h: float, solid_active: bool) -> void:
	_drop_height = clampf(drop_h, 0.0, clear_height)
	if shutter_sprite:
		shutter_sprite.visible = _drop_height > 2.0
		if shutter_sprite.visible:
			shutter_sprite.position = Vector2(0.0, -clear_height + _drop_height * 0.5)
			shutter_sprite.region_enabled = true
			shutter_sprite.region_rect = Rect2(0.0, maxf(0.0, 64.0 - _drop_height), door_width, _drop_height)

	var collision_h := maxf(4.0, _drop_height)
	if _door_shape and door_collision:
		_door_shape.size = Vector2(door_width, collision_h)
		door_collision.position = Vector2(0.0, -clear_height + collision_h * 0.5)
		door_collision.disabled = not solid_active

	if _sensor_shape and impact_collision and impact_sensor:
		_sensor_shape.size = Vector2(door_width + 6.0, collision_h)
		impact_collision.position = Vector2(0.0, -clear_height + collision_h * 0.5)
		impact_sensor.monitoring = solid_active

	if shield_flash:
		shield_flash.offset_left = -door_width * 0.5 - 2.0
		shield_flash.offset_right = door_width * 0.5 + 2.0
		shield_flash.offset_top = -clear_height
		shield_flash.offset_bottom = -clear_height + collision_h

func _update_visual_fx() -> void:
	if status_led:
		match state:
			State.OPEN:
				status_led.color = Color(0.24, 0.92, 0.42, 0.95)
			State.CLOSING_WARN:
				var pulse := 0.5 + 0.5 * sin(_pulse_time * 1.45)
				status_led.color = Color(1.0, 0.62 * pulse, 0.08, 0.98)
			State.CLOSED:
				status_led.color = Color(1.0, 0.18, 0.12, 1.0)
			State.OPENING:
				status_led.color = Color(0.96, 0.76, 0.22, 0.92)
	if warn_beam and warn_beam.visible:
		var flicker := 0.5 + 0.5 * sin(_pulse_time * 1.65)
		warn_beam.color = Color(1.0, 0.36, 0.08, 0.14 + 0.24 * flicker)

func _on_projectile_hit_shield(area: Area2D) -> void:
	if state != State.CLOSED or not area:
		return
	var impact_y := clampf(area.global_position.y - global_position.y, -clear_height + 4.0, -4.0)
	var hit_from_left := area.global_position.x <= global_position.x
	if spark_particles:
		spark_particles.position = Vector2(-door_width * 0.5 if hit_from_left else door_width * 0.5, impact_y)
		spark_particles.direction = Vector2(-1.0 if hit_from_left else 1.0, -0.25)
		spark_particles.restart()
		spark_particles.emitting = true
	if shield_flash:
		shield_flash.visible = true
		_flash_timer = 0.08

func _push_overlapping_players_safely() -> void:
	var tree := get_tree()
	if not tree:
		return
	for node in tree.get_nodes_in_group("player"):
		if not is_instance_valid(node) or not (node is CharacterBody2D):
			continue
		var p := node as CharacterBody2D
		if "is_alive" in p and not p.is_alive:
			continue
		if absf(p.global_position.x - global_position.x) > door_width * 0.5 + 10.0:
			continue
		if p.global_position.y <= global_position.y - clear_height - 2.0 or p.global_position.y > global_position.y + 8.0:
			continue

		var offset_x := door_width * 0.5 + 10.0 # 22 px clear of shutter center
		var left_x := global_position.x - offset_x
		var right_x := global_position.x + offset_x
		var left_safe := _is_exit_safe(left_x, p.global_position.y)
		var right_safe := _is_exit_safe(right_x, p.global_position.y)

		var target_x: float
		if right_safe and not left_safe:
			target_x = right_x
		elif left_safe and not right_safe:
			target_x = left_x
		elif right_safe and left_safe:
			target_x = right_x if p.global_position.x >= global_position.x else left_x
		else:
			target_x = left_x if _has_solid_ground_under(left_x, p.global_position.y) else right_x

		p.global_position.x = target_x
		p.velocity.x = 0.0

func _is_exit_safe(x_pos: float, y_pos: float) -> bool:
	if not _has_solid_ground_under(x_pos, y_pos):
		return false
	var tree := get_tree()
	if not tree:
		return true
	var test_pos := Vector2(x_pos, y_pos)
	for vent in tree.get_nodes_in_group("furnace_vents"):
		if is_instance_valid(vent) and vent.has_method("is_vent_threatening_at") and bool(vent.call("is_vent_threatening_at", test_pos)):
			return false
	for fball in tree.get_nodes_in_group("dragon_fireballs"):
		if is_instance_valid(fball) and fball is Node2D and fball.global_position.distance_to(test_pos) < 38.0:
			return false
	for drake in tree.get_nodes_in_group("fire_drakes"):
		if is_instance_valid(drake) and drake is Node2D and ("is_dead" in drake and not drake.is_dead):
			if drake.global_position.distance_to(test_pos) < 28.0:
				return false
	return true

func _has_solid_ground_under(x_pos: float, y_pos: float) -> bool:
	var space := get_world_2d().direct_space_state
	if not space:
		return true
	var params := PhysicsPointQueryParameters2D.new()
	# Player center y_pos is 16 px above feet, so y_pos + 22 px probes 6 px inside solid surface
	params.position = Vector2(x_pos, y_pos + 22.0)
	params.collision_mask = 2
	var hits := space.intersect_point(params, 4)
	for h in hits:
		if h.get("collider") != self:
			return true
	return false

func is_blocking_shots() -> bool:
	return state == State.CLOSED

func is_door_threshold_at(pos: Vector2) -> bool:
	return (
		absf(pos.x - global_position.x) <= door_width * 0.5 + 16.0
		and pos.y >= global_position.y - clear_height - 16.0
		and pos.y <= global_position.y + 16.0
	)
