class_name NinjaEnemySmokeNinja
extends NinjaEnemyBase

## World 3 Smoke Ninja (Kemuri-Shinobi) for Ninja Nightmare (Stage 12+).
## Original ash-smoke & conical-kasa shinobi with twin kemuridama canisters.
## State machine:
##   Cycle 1 (opening): PATROL -> DETECT -> ATTACK (prep + fires 1st throw) -> RECOVER (dodge window)
##                      -> SMOKE_WARN -> VANISH -> REPOSITION -> REAPPEAR -> EXPOSED (vulnerable!)
##                      -> ATTACK -> RECOVER -> PATROL
##   Cycle 2+:          PATROL -> DETECT -> SMOKE_WARN -> VANISH -> REPOSITION -> REAPPEAR -> EXPOSED
##                      -> ATTACK -> RECOVER -> PATROL
## Fairness & vulnerability guarantees:
## - Zero predicted destination arrows or destination smoke markers.
## - Protected until it completes its opening sequence (1st attack -> vanish -> reposition -> reappear),
##   entering EXPOSED as a clearly visible 1-hit vulnerable target immediately upon fully reappearing.
## - Strictly invulnerable while disappearing (VANISH), repositioning (REPOSITION), and
##   reappearing (REAPPEAR) until the reappear animation finishes — collision/hurtbox/damage synced.
## - Delays starting VANISH from SMOKE_WARN while a player Shuriken is approaching so visible
##   shots are not wasted mid-flight.
## - Re-validates player clearance right inside _enter_reappear() so it never materializes on the player.

signal state_changed(new_state: int)
signal smoke_repositioned(enemy: NinjaEnemySmokeNinja, new_pos: Vector2)
signal first_attack_completed(enemy: NinjaEnemySmokeNinja)

enum SmokeState {
	PATROL = 0,
	DETECT = 1,
	SMOKE_WARN = 2,
	VANISH = 3,
	REPOSITION = 4,
	REAPPEAR = 5,
	ATTACK = 6,
	RECOVER = 7,
	EXPOSED = 8,
}

@export var patrol_speed: float = 112.0
@export var patrol_distance: float = 96.0
@export var patrol_cycle_duration: float = 0.70
@export var detect_duration: float = 0.22
@export var warn_duration: float = 0.40
@export var vanish_duration: float = 0.22
@export var reposition_duration: float = 0.34
@export var reappear_duration: float = 0.36
@export var exposed_duration: float = 0.68
@export var attack_duration: float = 0.46
@export var attack_release_delay: float = 0.22
@export var recover_duration: float = 0.56
@export var start_delay: float = 0.0
@export var min_player_clearance: float = 118.0
@export var elevated_aim_enabled: bool = false
@export var tactical_anchor_offsets: Array[Vector2] = [Vector2.ZERO, Vector2(-150.0, 0.0), Vector2(140.0, 0.0)]

const MAX_WARN_HOLD_DURATION: float = 1.60

var current_state: SmokeState = SmokeState.PATROL
var has_completed_first_attack: bool = false
var has_completed_first_reappear: bool = false
var _pending_first_vanish: bool = false
var _state_timer: float = 0.0
var _warn_elapsed: float = 0.0
var _patrol_dir: int = -1
var _walk_timer: float = 0.0
var _walk_frame: int = 1
var _attack_has_fired: bool = false
var _vanish_delayed_by_shuriken: bool = false

var _anchors: Array[Vector2] = []
var _anchor_idx: int = 0
var _pending_anchor_idx: int = 0
var _puff_age: float = 0.0
var _puff_life: float = 0.35

var _tex_idle: Texture2D
var _tex_walk1: Texture2D
var _tex_walk2: Texture2D
var _tex_warn: Texture2D
var _tex_reappear: Texture2D
var _tex_attack: Texture2D
var _tex_puff: Texture2D

@onready var smoke_puff: Sprite2D = get_node_or_null("SmokePuff")


func _ready() -> void:
	throw_enabled = false
	jump_enabled = false
	allow_airborne_throw = false
	allow_diagonal_aim = elevated_aim_enabled
	if not use_custom_combat_stats:
		detection_range = 395.0
		vertical_aggro_tolerance = 145.0
		shuriken_speed = 266.0
	super._ready()
	_patrol_dir = facing_direction if facing_direction != 0 else -1

	_tex_idle = load("res://assets/sprites/nn_smoke_ninja_idle.png")
	_tex_walk1 = load("res://assets/sprites/nn_smoke_ninja_walk_1.png")
	_tex_walk2 = load("res://assets/sprites/nn_smoke_ninja_walk_2.png")
	_tex_warn = load("res://assets/sprites/nn_smoke_ninja_warn.png")
	_tex_reappear = load("res://assets/sprites/nn_smoke_ninja_reappear.png")
	_tex_attack = load("res://assets/sprites/nn_smoke_ninja_attack.png")
	_tex_puff = load("res://assets/sprites/nn_smoke_ninja_puff.png")

	if smoke_puff:
		if _tex_puff:
			smoke_puff.texture = _tex_puff
		smoke_puff.visible = false

	_build_validated_anchors()
	_enter_patrol(patrol_cycle_duration + maxf(0.0, start_delay))
	_update_facing()


func get_state_name() -> String:
	match current_state:
		SmokeState.PATROL: return "PATROL"
		SmokeState.DETECT: return "DETECT"
		SmokeState.SMOKE_WARN: return "SMOKE_WARN"
		SmokeState.VANISH: return "VANISH"
		SmokeState.REPOSITION: return "REPOSITION"
		SmokeState.REAPPEAR: return "REAPPEAR"
		SmokeState.ATTACK: return "ATTACK"
		SmokeState.RECOVER: return "RECOVER"
		SmokeState.EXPOSED: return "EXPOSED"
	return "PATROL"


func is_vulnerable_now() -> bool:
	if is_dead or not has_completed_first_reappear:
		return false
	return current_state != SmokeState.VANISH and current_state != SmokeState.REPOSITION and current_state != SmokeState.REAPPEAR


func is_destination_indicator_visible() -> bool:
	return false


func was_vanish_delayed_by_shuriken() -> bool:
	return _vanish_delayed_by_shuriken


func get_anchors_world() -> Array[Vector2]:
	return _anchors.duplicate()


func _build_validated_anchors() -> void:
	_anchors.clear()
	_anchors.append(_spawn_pos)

	var cam_left := 44.0
	var cam_right := 6040.0
	var cam_top := -140.0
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
	for off in tactical_anchor_offsets:
		if off.length_squared() < 4.0:
			continue
		var cand := Vector2(
			clampf(_spawn_pos.x + off.x, cam_left, cam_right),
			clampf(_spawn_pos.y + off.y, cam_top, cam_bottom)
		)
		if space:
			cand = _validate_anchor_physics(space, cand)
			if cand == Vector2.INF:
				continue
		var dup := false
		for existing in _anchors:
			if existing.distance_squared_to(cand) < 400.0:
				dup = true
				break
		if not dup:
			_anchors.append(cand)


func _validate_anchor_physics(space: PhysicsDirectSpaceState2D, candidate: Vector2) -> Vector2:
	# Find solid Layer 2 platform directly under candidate
	var ray := PhysicsRayQueryParameters2D.create(candidate - Vector2(0.0, 14.0), candidate + Vector2(0.0, 44.0), 2)
	var hit := space.intersect_ray(ray)
	if hit.is_empty():
		return Vector2.INF
	var n: Vector2 = hit.get("normal", Vector2.ZERO)
	if n.y > -0.75:
		return Vector2.INF
	var floor_y := float(hit.get("position", candidate).y)
	var pos := Vector2(candidate.x, floor_y - 18.0)

	# Confirm standing width on both sides so it never reappears half over a ledge
	for dx in [-12.0, 12.0]:
		var s_hit := space.intersect_ray(
			PhysicsRayQueryParameters2D.create(Vector2(pos.x + dx, floor_y - 10.0), Vector2(pos.x + dx, floor_y + 14.0), 2)
		)
		if s_hit.is_empty():
			return Vector2.INF
		var sn: Vector2 = s_hit.get("normal", Vector2.ZERO)
		if sn.y > -0.75 or absf(float(s_hit.get("position", Vector2.ZERO).y) - floor_y) > 6.0:
			return Vector2.INF

	# Confirm body headroom clear of walls (Layer 2)
	var bq := PhysicsShapeQueryParameters2D.new()
	var brect := RectangleShape2D.new()
	brect.size = Vector2(20.0, 28.0)
	bq.shape = brect
	bq.transform = Transform2D(0.0, pos)
	bq.collision_mask = 2
	bq.collide_with_bodies = true
	bq.collide_with_areas = false
	if not space.intersect_shape(bq, 1).is_empty():
		return Vector2.INF

	# Confirm no blade trap / hazard overlap (Layer 4)
	var hq := PhysicsShapeQueryParameters2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(28.0, 30.0)
	hq.shape = hrect
	hq.transform = Transform2D(0.0, pos)
	hq.collision_mask = 4
	hq.collide_with_areas = true
	hq.collide_with_bodies = true
	if not space.intersect_shape(hq, 1).is_empty():
		return Vector2.INF

	return pos


func _has_incoming_player_shuriken() -> bool:
	## Prevents wasting a player Shuriken if thrown while the Smoke Ninja is still visible.
	var tree := get_tree()
	if not tree:
		return false
	for proj in tree.get_nodes_in_group("nn_player_projectiles"):
		if not is_instance_valid(proj) or not (proj is Node2D):
			continue
		var pnode := proj as Node2D
		var rel := global_position - pnode.global_position
		var dist := rel.length()
		if dist <= 76.0:
			return true
		if "direction" in proj:
			var pdir: Vector2 = proj.direction
			if pdir.length_squared() < 0.01:
				continue
			pdir = pdir.normalized()
			if rel.dot(pdir) > 0.0 and absf(rel.x) <= 520.0 and absf(rel.y) <= 78.0:
				return true
	return false


func _choose_safe_reposition_anchor(player: Node2D) -> int:
	if _anchors.size() <= 1:
		return 0
	var ppos := player.global_position if (player and is_instance_valid(player)) else Vector2(-9999.0, -9999.0)
	var best_idx := _anchor_idx
	var best_score := -INF
	var fallback_idx := _anchor_idx
	var fallback_dist := -1.0

	for i in range(_anchors.size()):
		if i == _anchor_idx:
			continue
		var anc := _anchors[i]
		var euclid := anc.distance_to(ppos)
		var dx := absf(anc.x - ppos.x)
		var dy := absf(anc.y - ppos.y)
		if euclid > fallback_dist:
			fallback_dist = euclid
			fallback_idx = i
		# Strict fairness check: never reappear directly on top of the player
		if player and is_instance_valid(player):
			if euclid < min_player_clearance or (dx < 92.0 and dy < 76.0):
				continue
		# Prefer tactical engagement range ~155–270px away
		var range_score := -absf(dx - 210.0) * 0.45
		var shift_bonus := 20.0 if (dx >= 120.0 and dx <= 310.0) else 0.0
		var elev_bonus := 14.0 if dy >= 65.0 else 0.0
		var sc := range_score + shift_bonus + elev_bonus
		if sc > best_score:
			best_score = sc
			best_idx = i

	if best_idx == _anchor_idx:
		return fallback_idx
	return best_idx


func _set_hitbox_active(active: bool, deferred: bool = false) -> void:
	var allow := active and not is_dead
	# Keep CharacterBody2D collision_shape ENABLED against Layer 2 floors while grounded so
	# invulnerable states never sink through platforms; disable only damage layers & Hurtbox!
	collision_layer = _base_body_layer if allow else 0
	var keep_floor_collider := (not is_dead) and (current_state != SmokeState.REPOSITION)
	if collision_shape:
		if deferred:
			collision_shape.set_deferred("disabled", not keep_floor_collider)
		else:
			collision_shape.disabled = not keep_floor_collider
	if hurtbox:
		hurtbox.collision_layer = _base_hurt_layer if allow else 0
		hurtbox.collision_mask = _base_hurt_mask if allow else 0
		if deferred:
			hurtbox.set_deferred("monitoring", allow)
			hurtbox.set_deferred("monitorable", allow)
		else:
			hurtbox.monitoring = allow
			hurtbox.monitorable = allow
	if hurtbox_col:
		if deferred:
			hurtbox_col.set_deferred("disabled", not allow)
		else:
			hurtbox_col.disabled = not allow


func try_receive_shuriken_hit(damage: int = 1, hit_part: Node = null) -> int:
	## Synchronized strictly with is_vulnerable_now(): returns -1 (pass-through, zero damage)
	## before the first attack completes and while disappearing / repositioning / reappearing.
	if not is_vulnerable_now():
		return -1
	return super.try_receive_shuriken_hit(damage, hit_part)


func take_hit(damage: int = 1) -> void:
	if not is_vulnerable_now():
		return
	if smoke_puff:
		smoke_puff.visible = false
	super.take_hit(damage)


func _trigger_smoke_puff(start_scale: float, start_alpha: float, life: float, in_front: bool = false) -> void:
	if not smoke_puff:
		return
	_puff_age = 0.0
	_puff_life = maxf(0.12, life)
	smoke_puff.z_index = 1 if in_front else -1
	smoke_puff.visible = true
	smoke_puff.position = Vector2(0.0, 2.0)
	smoke_puff.scale = Vector2(start_scale, start_scale)
	smoke_puff.modulate = Color(0.92, 0.94, 0.98, start_alpha)


func _step_smoke_puff(delta: float) -> void:
	if not smoke_puff or not smoke_puff.visible:
		return
	_puff_age += delta
	var t := clampf(_puff_age / maxf(0.05, _puff_life), 0.0, 1.0)
	smoke_puff.scale = Vector2.ONE * lerpf(0.82, 1.55, t)
	smoke_puff.position.y = lerpf(4.0, -10.0, t)
	smoke_puff.modulate.a = lerpf(0.92, 0.0, t * t)
	if t >= 1.0:
		smoke_puff.visible = false


func _on_alive_respawn_reset() -> void:
	_anchor_idx = 0
	_pending_anchor_idx = 0
	has_completed_first_attack = false
	has_completed_first_reappear = false
	_pending_first_vanish = false
	_vanish_delayed_by_shuriken = false
	_attack_has_fired = false
	_patrol_dir = facing_direction if facing_direction != 0 else -1
	if smoke_puff:
		smoke_puff.visible = false
	_set_hitbox_active(false, true)
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color(0.84, 0.90, 0.98, 0.92)
	_enter_patrol(patrol_cycle_duration + maxf(0.0, start_delay))
	_update_facing()


func _on_full_run_reset() -> void:
	_on_alive_respawn_reset()


func _player_in_range(player: Node2D) -> bool:
	if not player or not is_instance_valid(player) or _peace_timer > 0.0:
		return false
	var dx := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)
	return dx <= detection_range and dy <= vertical_aggro_tolerance


func _can_move_dir_safely(dir: int) -> bool:
	if dir == 0:
		return false
	if ledge_check and is_instance_valid(ledge_check):
		var old_x := ledge_check.position.x
		ledge_check.position.x = 15.0 * float(dir)
		ledge_check.force_raycast_update()
		var ok := ledge_check.is_colliding()
		ledge_check.position.x = old_x
		if not ok:
			return false
	return _can_step_in_direction(dir)


func _face_player(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		return
	var desired := 1 if player.global_position.x >= global_position.x else -1
	if desired != facing_direction:
		facing_direction = desired
		_update_facing()


func _compute_smoke_aim(player: Node2D) -> Vector2:
	var dir_x := float(facing_direction)
	if not elevated_aim_enabled or not player or not is_instance_valid(player):
		return Vector2(dir_x, 0.0)
	var diff := player.global_position - _get_throw_origin()
	if absf(diff.x) < 36.0:
		return Vector2(dir_x, 0.0)
	var max_rad := deg_to_rad(30.0)
	var ang := clampf(atan2(diff.y, absf(diff.x)), -max_rad, max_rad)
	return Vector2(cos(ang) * dir_x, sin(ang)).normalized()


func _enter_patrol(dur: float) -> void:
	current_state = SmokeState.PATROL
	_state_timer = maxf(0.20, dur)
	_attack_has_fired = false
	_set_hitbox_active(is_vulnerable_now())
	if alert_icon:
		alert_icon.visible = false
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color.WHITE if has_completed_first_reappear else Color(0.84, 0.90, 0.98, 0.92)
		if _tex_idle:
			sprite.texture = _tex_idle
	state_changed.emit(current_state)


func _enter_detect(player: Node2D) -> void:
	current_state = SmokeState.DETECT
	_state_timer = detect_duration
	velocity.x = 0.0
	_face_player(player)
	_set_hitbox_active(is_vulnerable_now())
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color(1.0, 0.90, 0.84, 1.0) if has_completed_first_reappear else Color(0.88, 0.92, 1.0, 0.94)
		if _tex_idle:
			sprite.texture = _tex_idle
	state_changed.emit(current_state)


func _enter_smoke_warn(player: Node2D) -> void:
	current_state = SmokeState.SMOKE_WARN
	_state_timer = warn_duration
	_warn_elapsed = 0.0
	_vanish_delayed_by_shuriken = false
	velocity.x = 0.0
	_face_player(player)
	_set_hitbox_active(is_vulnerable_now())
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color.WHITE if has_completed_first_reappear else Color(0.86, 0.90, 0.98, 0.92)
		if _tex_warn:
			sprite.texture = _tex_warn
	_trigger_smoke_puff(0.86, 0.74, warn_duration + 0.14, false)
	state_changed.emit(current_state)


func _enter_vanish() -> void:
	current_state = SmokeState.VANISH
	_state_timer = vanish_duration
	velocity.x = 0.0
	# Strictly invulnerable while disappearing — collision, hurtbox & damage synced OFF
	_set_hitbox_active(false)
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color(0.86, 0.88, 0.94, 0.72)
		if _tex_warn:
			sprite.texture = _tex_warn
	_trigger_smoke_puff(0.98, 0.96, vanish_duration + 0.24, true)
	state_changed.emit(current_state)


func _enter_reposition(player: Node2D) -> void:
	current_state = SmokeState.REPOSITION
	_state_timer = reposition_duration
	_pending_anchor_idx = _choose_safe_reposition_anchor(player)
	velocity = Vector2.ZERO
	_set_hitbox_active(false)
	if sprite:
		sprite.visible = false
	state_changed.emit(current_state)


func _enter_reappear(player: Node2D) -> void:
	current_state = SmokeState.REAPPEAR
	_state_timer = reappear_duration
	# Re-verify clearance right before materializing in case the player ran onto the anchor while hidden
	if player and is_instance_valid(player) and _pending_anchor_idx >= 0 and _pending_anchor_idx < _anchors.size():
		var cand := _anchors[_pending_anchor_idx]
		var euclid := cand.distance_to(player.global_position)
		var dx := absf(cand.x - player.global_position.x)
		var dy := absf(cand.y - player.global_position.y)
		if euclid < min_player_clearance or (dx < 92.0 and dy < 76.0):
			_pending_anchor_idx = _choose_safe_reposition_anchor(player)
	if _pending_anchor_idx >= 0 and _pending_anchor_idx < _anchors.size():
		_anchor_idx = _pending_anchor_idx
		global_position = _anchors[_anchor_idx]
		_patrol_center_x = global_position.x
		_last_safe_rooftop_pos = global_position
	velocity = Vector2.ZERO
	_face_player(player)
	# Strictly invulnerable until the reappearing animation finishes!
	_set_hitbox_active(false)
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color(0.90, 0.92, 0.98, 0.78)
		if _tex_reappear:
			sprite.texture = _tex_reappear
	# Smoke column appears ONLY when reappearing here (zero advance destination preview!)
	_trigger_smoke_puff(1.12, 0.82, reappear_duration + 0.18, false)
	smoke_repositioned.emit(self, global_position)
	state_changed.emit(current_state)


func _enter_exposed(player: Node2D) -> void:
	current_state = SmokeState.EXPOSED
	_state_timer = exposed_duration
	has_completed_first_reappear = true
	velocity.x = 0.0
	_face_player(player)
	# Fully reappeared -> enters clear vulnerable state (1-hit kill!)
	_set_hitbox_active(is_vulnerable_now())
	if smoke_puff:
		smoke_puff.visible = false
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color.WHITE
		if _tex_idle:
			sprite.texture = _tex_idle
	state_changed.emit(current_state)


func _enter_attack(player: Node2D) -> void:
	current_state = SmokeState.ATTACK
	_state_timer = attack_duration
	_attack_has_fired = false
	velocity.x = 0.0
	_face_player(player)
	_set_hitbox_active(is_vulnerable_now())
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color.WHITE if has_completed_first_reappear else Color(0.96, 0.88, 0.88, 0.95)
		if _tex_attack:
			sprite.texture = _tex_attack
	state_changed.emit(current_state)


func _enter_recover() -> void:
	current_state = SmokeState.RECOVER
	_state_timer = recover_duration
	velocity.x = 0.0
	_set_hitbox_active(is_vulnerable_now())
	if sprite:
		sprite.visible = true
		sprite.position = Vector2.ZERO
		sprite.modulate = Color(0.96, 0.94, 0.92, 1.0) if has_completed_first_reappear else Color(0.86, 0.90, 0.98, 0.92)
		if _tex_idle:
			sprite.texture = _tex_idle
	state_changed.emit(current_state)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_step_smoke_puff(delta)
	_state_timer = maxf(0.0, _state_timer - delta)

	if current_state == SmokeState.REPOSITION:
		_peace_timer = maxf(0.0, _peace_timer - delta)
		if _state_timer <= 0.0:
			_enter_reappear(_get_active_player())
		return

	var on_floor_now := _tick_shared_timers(delta)
	var player := _get_active_player()
	var in_range := _player_in_range(player)

	match current_state:
		SmokeState.PATROL:
			var off := global_position.x - _patrol_center_x
			if off >= patrol_distance or not _can_move_dir_safely(1):
				_patrol_dir = -1
			elif off <= -patrol_distance or not _can_move_dir_safely(-1):
				_patrol_dir = 1
			if _patrol_dir != 0 and on_floor_now and _can_move_dir_safely(_patrol_dir) and not is_on_wall():
				velocity.x = float(_patrol_dir) * patrol_speed
				facing_direction = _patrol_dir
				_update_facing()
				_walk_timer += delta
				if _walk_timer >= 0.11:
					_walk_timer = 0.0
					_walk_frame = 2 if _walk_frame == 1 else 1
				if sprite:
					sprite.texture = _tex_walk2 if _walk_frame == 2 else _tex_walk1
			else:
				velocity.x = 0.0
				if sprite and _tex_idle:
					sprite.texture = _tex_idle
			if _state_timer <= 0.0:
				if in_range:
					_enter_detect(player)
				else:
					_enter_patrol(patrol_cycle_duration)

		SmokeState.DETECT:
			velocity.x = 0.0
			_face_player(player)
			if _state_timer <= 0.0:
				if in_range:
					if not has_completed_first_attack:
						_enter_attack(player)
					else:
						_enter_smoke_warn(player)
				else:
					_enter_patrol(patrol_cycle_duration)

		SmokeState.SMOKE_WARN:
			velocity.x = 0.0
			_warn_elapsed += delta
			if sprite:
				sprite.position.x = sin(_warn_elapsed * 42.0) * 1.1
			if _state_timer <= 0.0:
				if has_completed_first_reappear and _has_incoming_player_shuriken() and _warn_elapsed < MAX_WARN_HOLD_DURATION:
					# Hold position & remain killable so mid-flight player Shurikens are NEVER wasted
					_vanish_delayed_by_shuriken = true
					_state_timer = 0.05
				else:
					if sprite:
						sprite.position.x = 0.0
					_enter_vanish()

		SmokeState.VANISH:
			velocity.x = 0.0
			if sprite:
				var frac := clampf(_state_timer / maxf(0.05, vanish_duration), 0.0, 1.0)
				sprite.modulate.a = lerpf(0.0, 0.78, frac)
			if _state_timer <= 0.0:
				_enter_reposition(player)

		SmokeState.REAPPEAR:
			velocity.x = 0.0
			_face_player(player)
			if sprite:
				var rfrac := 1.0 - clampf(_state_timer / maxf(0.05, reappear_duration), 0.0, 1.0)
				sprite.modulate.a = lerpf(0.32, 1.0, rfrac)
			if _state_timer <= 0.0:
				_enter_exposed(player)

		SmokeState.EXPOSED:
			velocity.x = 0.0
			_face_player(player)
			if _state_timer <= 0.0:
				_enter_attack(player)

		SmokeState.ATTACK:
			velocity.x = 0.0
			if not _attack_has_fired and (attack_duration - _state_timer) >= attack_release_delay:
				_attack_has_fired = true
				var aim := _compute_smoke_aim(player)
				if _has_clear_throw_corridor(aim):
					_fire_enemy_shuriken(aim)
			if _state_timer <= 0.0:
				if not has_completed_first_attack:
					has_completed_first_attack = true
					_pending_first_vanish = true
					first_attack_completed.emit(self)
				_enter_recover()

		SmokeState.RECOVER:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				if _pending_first_vanish:
					_pending_first_vanish = false
					_enter_smoke_warn(player)
				else:
					_enter_patrol(patrol_cycle_duration)

	_finalize_enemy_movement(delta)


# Synchronous helper for focused unit tests alongside real physics stepping
func advance_state_for_test(target_state: SmokeState, player: Node2D = null) -> void:
	match target_state:
		SmokeState.PATROL:
			_enter_patrol(patrol_cycle_duration)
		SmokeState.DETECT:
			_enter_detect(player)
		SmokeState.SMOKE_WARN:
			_enter_smoke_warn(player)
		SmokeState.VANISH:
			_enter_vanish()
		SmokeState.REPOSITION:
			_enter_reposition(player)
		SmokeState.REAPPEAR:
			_enter_reappear(player)
		SmokeState.EXPOSED:
			_enter_exposed(player)
		SmokeState.ATTACK:
			_enter_attack(player)
		SmokeState.RECOVER:
			_enter_recover()
