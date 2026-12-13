class_name NinjaEnemyTeleporter
extends NinjaEnemyBase

## Supernatural Shadow Teleporter enemy for World 2 Stage 6 (Bamboo Crossing).
## Cycles deterministically through clear, readable states:
##   APPEAR -> EXPOSED -> PREPARE -> DISAPPEAR -> REAPPEAR -> EXPOSED -> REPEAT
## Communicates the exact destination via a glowing shadow-ripple DestinationClue marker
## before vanishing, stays strictly invulnerable while invisible (DISAPPEAR), and holds
## a generous vulnerable window (EXPOSED) after reappearing so players can anticipate
## the pattern and defeat it with 1 accurate Shuriken.

enum TeleporterState {
	APPEAR = 0,
	PREPARE = 1,
	DISAPPEAR = 2,
	REAPPEAR = 3,
	EXPOSED = 4,
}

@export var waypoint_offsets: Array[Vector2] = [Vector2.ZERO, Vector2(140.0, 0.0)]
@export var appear_duration: float = 0.40
@export var prepare_duration: float = 0.62
@export var disappear_duration: float = 0.50
@export var reappear_duration: float = 0.24
@export var exposed_duration: float = 1.32
@export var start_delay: float = 0.0
@export var require_solid_ground: bool = true

var current_state: TeleporterState = TeleporterState.APPEAR
var _state_timer: float = 0.40
var _waypoints: Array[Vector2] = []
var _waypoint_idx: int = 0
var _next_waypoint_idx: int = 0
var _vfx_timer: float = 0.0

var _tex_appear: Texture2D
var _tex_exposed: Texture2D
var _tex_windup: Texture2D
var _tex_prepare: Texture2D
var _tex_smoke: Texture2D
var _tex_clue: Texture2D

@onready var smoke_sprite: Sprite2D = get_node_or_null("SmokeSprite")
@onready var destination_clue: Sprite2D = get_node_or_null("DestinationClue")


func _ready() -> void:
	gravity = 0.0
	jump_enabled = false
	throw_enabled = true
	allow_airborne_throw = true
	allow_diagonal_aim = false
	collision_mask = 0
	floor_snap_length = 0.0
	if not use_custom_combat_stats:
		throw_cooldown = 1.45
		throw_windup_duration = 0.38
		shuriken_speed = 244.0
	if detection_range == 360.0:
		detection_range = 390.0
	if vertical_aggro_tolerance == 145.0:
		vertical_aggro_tolerance = 190.0

	super._ready()

	_tex_appear = load("res://assets/sprites/nn_enemy_teleporter_appear.png")
	_tex_exposed = load("res://assets/sprites/nn_enemy_teleporter_exposed.png")
	_tex_windup = load("res://assets/sprites/nn_enemy_teleporter_windup.png")
	_tex_prepare = load("res://assets/sprites/nn_enemy_teleporter_prepare.png")
	_tex_smoke = load("res://assets/sprites/nn_enemy_teleporter_smoke.png")
	_tex_clue = load("res://assets/sprites/nn_teleporter_clue.png")

	_build_validated_waypoints()
	_reset_teleporter_cycle()


func _build_validated_waypoints() -> void:
	_waypoints.clear()
	_waypoints.append(_spawn_pos)

	var cam_left := 44.0
	var cam_right := 4916.0
	var cam_top := -130.0
	var cam_bottom := 480.0
	var parent_lvl := get_parent().get_parent() if get_parent() else null
	if parent_lvl:
		if "camera_limit_right" in parent_lvl:
			cam_right = float(parent_lvl.camera_limit_right) - 44.0
		if "camera_limit_top" in parent_lvl:
			cam_top = float(parent_lvl.camera_limit_top) + 38.0
		if "camera_limit_bottom" in parent_lvl:
			cam_bottom = float(parent_lvl.camera_limit_bottom) - 52.0

	var space := get_world_2d().direct_space_state if get_world_2d() else null
	for off in waypoint_offsets:
		if off.length_squared() < 4.0:
			continue
		var wp := Vector2(clampf(_spawn_pos.x + off.x, cam_left, cam_right), clampf(_spawn_pos.y + off.y, cam_top, cam_bottom))
		if space:
			wp = _validate_waypoint_physics(space, wp)
			if wp == Vector2.INF:
				continue
		var duplicate := false
		for existing in _waypoints:
			if existing.distance_squared_to(wp) < 100.0:
				duplicate = true
				break
		if not duplicate:
			_waypoints.append(wp)


func _validate_waypoint_physics(space: PhysicsDirectSpaceState2D, candidate: Vector2) -> Vector2:
	var wp := candidate
	if require_solid_ground:
		var ground_ray := PhysicsRayQueryParameters2D.create(wp - Vector2(0.0, 12.0), wp + Vector2(0.0, 42.0), 2)
		var g_hit := space.intersect_ray(ground_ray)
		if g_hit.is_empty():
			return Vector2.INF
		var n: Vector2 = g_hit.get("normal", Vector2.ZERO)
		if n.y > -0.55:
			return Vector2.INF
		wp.y = float(g_hit.get("position", wp).y) - 17.0

	var body_q := PhysicsShapeQueryParameters2D.new()
	var body_rect := RectangleShape2D.new()
	body_rect.size = Vector2(20.0, 28.0)
	body_q.shape = body_rect
	body_q.transform = Transform2D(0.0, wp)
	body_q.collision_mask = 2
	body_q.collide_with_bodies = true
	body_q.collide_with_areas = false
	if not space.intersect_shape(body_q, 1).is_empty():
		return Vector2.INF

	var haz_q := PhysicsShapeQueryParameters2D.new()
	var haz_rect := RectangleShape2D.new()
	haz_rect.size = Vector2(24.0, 30.0)
	haz_q.shape = haz_rect
	haz_q.transform = Transform2D(0.0, wp)
	haz_q.collision_mask = 4
	haz_q.collide_with_areas = true
	haz_q.collide_with_bodies = true
	if not space.intersect_shape(haz_q, 1).is_empty():
		return Vector2.INF

	return wp


func _reset_teleporter_cycle() -> void:
	_waypoint_idx = 0
	_next_waypoint_idx = 1 % maxi(1, _waypoints.size())
	if _waypoints.size() > 0:
		global_position = _waypoints[0]
	velocity = Vector2.ZERO
	_vfx_timer = 0.0
	_cancel_throw_windup()
	_enter_appear_state(true)
	if start_delay > 0.0:
		_state_timer += start_delay


func _on_alive_respawn_reset() -> void:
	_reset_teleporter_cycle()


func _on_full_run_reset() -> void:
	_reset_teleporter_cycle()


func _set_hitbox_enabled(enabled: bool) -> void:
	if enabled and not is_dead:
		collision_layer = _base_body_layer
		if collision_shape:
			collision_shape.disabled = false
		if hurtbox:
			hurtbox.collision_layer = _base_hurt_layer
			hurtbox.collision_mask = _base_hurt_mask
			hurtbox.monitoring = true
			hurtbox.monitorable = true
		if hurtbox_col:
			hurtbox_col.disabled = false
	else:
		collision_layer = 0
		if collision_shape:
			collision_shape.disabled = true
		if hurtbox:
			hurtbox.collision_layer = 0
			hurtbox.collision_mask = 0
			hurtbox.monitoring = false
			hurtbox.monitorable = false
		if hurtbox_col:
			hurtbox_col.disabled = true


func try_receive_shuriken_hit(damage: int = 1, _hit_part: Node = null) -> int:
	if is_dead or current_state == TeleporterState.DISAPPEAR:
		return -1
	return super.try_receive_shuriken_hit(damage, _hit_part)


func take_hit(damage: int = 1) -> void:
	if is_dead or current_state == TeleporterState.DISAPPEAR:
		return
	if destination_clue:
		destination_clue.visible = false
	if smoke_sprite:
		smoke_sprite.visible = false
	super.take_hit(damage)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_peace_timer = maxf(0.0, _peace_timer - delta)
	_throw_cooldown_timer = maxf(0.0, _throw_cooldown_timer - delta)
	_turn_lock_timer = maxf(0.0, _turn_lock_timer - delta)
	_vfx_timer += delta
	_state_timer = maxf(0.0, _state_timer - delta)

	var player := _get_active_player()

	match current_state:
		TeleporterState.APPEAR:
			_face_player(player)
			_update_smoke_burst_fade(delta)
			if _state_timer <= 0.0:
				_enter_exposed_state()
		TeleporterState.EXPOSED:
			_face_player(player)
			_step_exposed_combat(delta, player)
			if _state_timer <= 0.0 and not _is_throw_winding_up:
				_enter_prepare_state()
		TeleporterState.PREPARE:
			_cancel_throw_windup()
			_face_player(player)
			if sprite:
				sprite.position.x = sin(_vfx_timer * 48.0) * 1.6
			_update_destination_clue_visual()
			if _state_timer <= 0.0:
				_enter_disappear_state()
		TeleporterState.DISAPPEAR:
			_cancel_throw_windup()
			_update_smoke_burst_fade(delta)
			_update_destination_clue_visual()
			if _state_timer <= 0.0:
				_enter_reappear_state(player)
		TeleporterState.REAPPEAR:
			_face_player(player)
			_update_smoke_burst_fade(delta)
			if _state_timer <= 0.0:
				_enter_exposed_state()


func _face_player(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		return
	var desired := 1 if (player.global_position.x - global_position.x) >= 0.0 else -1
	if desired != facing_direction:
		facing_direction = desired
		_update_facing()


func _step_exposed_combat(delta: float, player: Node2D) -> void:
	if _is_throw_winding_up:
		_throw_windup_timer -= delta
		if sprite and _tex_windup:
			sprite.texture = _tex_windup
		if _throw_windup_timer <= 0.0:
			var aim_to_fire := _compute_aim_direction(player) if (player and is_instance_valid(player)) else _queued_aim_dir
			_fire_enemy_shuriken(aim_to_fire)
			if sprite and _tex_exposed:
				sprite.texture = _tex_exposed
	elif throw_enabled and _peace_timer <= 0.0 and _throw_cooldown_timer <= 0.0 and player and is_instance_valid(player):
		var diff := player.global_position - global_position
		if absf(diff.x) <= detection_range and absf(diff.y) <= vertical_aggro_tolerance and _state_timer >= throw_windup_duration + 0.14:
			var aim_dir := _compute_aim_direction(player)
			if aim_dir != Vector2.ZERO and _has_clear_throw_corridor(aim_dir):
				_queued_aim_dir = aim_dir
				_is_throw_winding_up = true
				_throw_windup_timer = throw_windup_duration
				if alert_icon:
					alert_icon.visible = true
				if sprite and _tex_windup:
					sprite.texture = _tex_windup


func _enter_appear_state(initial: bool = false) -> void:
	current_state = TeleporterState.APPEAR
	_state_timer = appear_duration
	_set_hitbox_enabled(true)
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color(0.92, 0.84, 1.0, 0.88)
		if _tex_appear:
			sprite.texture = _tex_appear
	if smoke_sprite:
		smoke_sprite.visible = not initial
		smoke_sprite.position = Vector2.ZERO
		smoke_sprite.scale = Vector2(1.0, 1.0)
		smoke_sprite.modulate = Color(0.88, 0.62, 1.0, 0.85)
	if destination_clue:
		destination_clue.visible = false


func _enter_exposed_state() -> void:
	current_state = TeleporterState.EXPOSED
	_state_timer = exposed_duration
	_throw_cooldown_timer = minf(_throw_cooldown_timer, 0.34)
	_set_hitbox_enabled(true)
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color.WHITE
		if _tex_exposed:
			sprite.texture = _tex_exposed
	if smoke_sprite:
		smoke_sprite.visible = false
	if destination_clue:
		destination_clue.visible = false


func _enter_prepare_state() -> void:
	current_state = TeleporterState.PREPARE
	_state_timer = prepare_duration
	_next_waypoint_idx = (_waypoint_idx + 1) % maxi(1, _waypoints.size())
	_cancel_throw_windup()
	_set_hitbox_enabled(true)
	if sprite:
		sprite.visible = true
		sprite.modulate = Color(1.0, 0.82, 1.0, 1.0)
		if _tex_prepare:
			sprite.texture = _tex_prepare
	_update_destination_clue_visual()


func _enter_disappear_state() -> void:
	current_state = TeleporterState.DISAPPEAR
	_state_timer = disappear_duration
	_cancel_throw_windup()
	_set_hitbox_enabled(false)
	if sprite:
		sprite.visible = false
		sprite.position = Vector2.ZERO
	if smoke_sprite:
		smoke_sprite.visible = true
		smoke_sprite.position = Vector2.ZERO
		smoke_sprite.scale = Vector2(0.85, 0.85)
		smoke_sprite.modulate = Color(0.92, 0.56, 1.0, 0.92)
		if _tex_smoke:
			smoke_sprite.texture = _tex_smoke
	_update_destination_clue_visual()


func _enter_reappear_state(player: Node2D) -> void:
	current_state = TeleporterState.REAPPEAR
	_state_timer = reappear_duration
	_waypoint_idx = _next_waypoint_idx
	if _waypoint_idx >= 0 and _waypoint_idx < _waypoints.size():
		global_position = _waypoints[_waypoint_idx]
	_face_player(player)
	_set_hitbox_enabled(true)
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color(0.95, 0.86, 1.0, 0.94)
		if _tex_appear:
			sprite.texture = _tex_appear
	if smoke_sprite:
		smoke_sprite.visible = true
		smoke_sprite.position = Vector2.ZERO
		smoke_sprite.scale = Vector2(1.1, 1.1)
		smoke_sprite.modulate = Color(1.0, 0.68, 0.92, 0.90)
	if destination_clue:
		destination_clue.visible = false


func _update_smoke_burst_fade(delta: float) -> void:
	if smoke_sprite and smoke_sprite.visible:
		smoke_sprite.scale += Vector2(0.8, 0.8) * delta
		smoke_sprite.modulate.a = maxf(0.0, smoke_sprite.modulate.a - delta * 2.8)
		if smoke_sprite.modulate.a <= 0.02:
			smoke_sprite.visible = false


func _update_destination_clue_visual() -> void:
	if not destination_clue:
		return
	var target_world := get_destination_waypoint_world()
	destination_clue.global_position = target_world + Vector2(0.0, 2.0)
	destination_clue.visible = true
	var pulse := 0.88 + 0.16 * sin(_vfx_timer * 14.0)
	destination_clue.scale = Vector2(pulse, pulse)
	var base_a := 0.68 if current_state == TeleporterState.PREPARE else 0.98
	destination_clue.modulate = Color(1.0, 0.86, 1.0, base_a)


func get_teleporter_state() -> int:
	return int(current_state)


func get_state_name() -> String:
	match current_state:
		TeleporterState.APPEAR: return "APPEAR"
		TeleporterState.PREPARE: return "PREPARE"
		TeleporterState.DISAPPEAR: return "DISAPPEAR"
		TeleporterState.REAPPEAR: return "REAPPEAR"
		TeleporterState.EXPOSED: return "EXPOSED"
	return "UNKNOWN"


func is_vulnerable_now() -> bool:
	return not is_dead and current_state != TeleporterState.DISAPPEAR and hurtbox != null and hurtbox.monitorable


func get_waypoints_world() -> Array[Vector2]:
	return _waypoints.duplicate()


func get_current_waypoint_world() -> Vector2:
	if _waypoint_idx >= 0 and _waypoint_idx < _waypoints.size():
		return _waypoints[_waypoint_idx]
	return global_position


func get_destination_waypoint_world() -> Vector2:
	if _next_waypoint_idx >= 0 and _next_waypoint_idx < _waypoints.size():
		return _waypoints[_next_waypoint_idx]
	return global_position


func is_destination_clue_visible() -> bool:
	return destination_clue != null and destination_clue.visible
