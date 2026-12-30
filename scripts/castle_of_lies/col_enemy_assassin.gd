class_name ColEnemyAssassin
extends Node2D

## Stage 2 New Enemy — Shadow Assassin.
## Faster dark-fantasy cloaked stalker armed with twin curved shadow daggers:
## - Brisk ledge patrol (stays safely within [patrol_min_x, patrol_max_x])
## - Controlled short-distance Shadow Step approach (DASH_PREP crouch telegraph -> DASH glide,
##   strictly clamped away from player's overlapping center so it NEVER teleports onto the player)
## - Distinct rapid twin-dagger cross-slash (WINDUP -> ATTACK -> RECOVER)
## - Instant 1-hit contact death if touched alive; defeated cleanly in 2 close-range Shadow Blade hits.
## - Preserves dead state across Rewarded Continue and resets cleanly on full Retry.

signal enemy_defeated(enemy: ColEnemyAssassin)

enum State {
	DORMANT,
	PATROL,
	APPROACH,
	DASH_PREP,
	DASH,
	WINDUP,
	ATTACK,
	RECOVER,
	HIT_STUN,
	DYING,
	DEAD,
	ALERT_GUARD,
}

const TEX_IDLE: Texture2D = preload("res://assets/sprites/col_enemy_assassin_idle.png")
const TEX_WALK_1: Texture2D = preload("res://assets/sprites/col_enemy_assassin_walk_1.png")
const TEX_WALK_2: Texture2D = preload("res://assets/sprites/col_enemy_assassin_walk_2.png")
const TEX_DASH_PREP: Texture2D = preload("res://assets/sprites/col_enemy_assassin_dash_prep.png")
const TEX_DASH: Texture2D = preload("res://assets/sprites/col_enemy_assassin_dash.png")
const TEX_WINDUP: Texture2D = preload("res://assets/sprites/col_enemy_assassin_windup.png")
const TEX_ATTACK: Texture2D = preload("res://assets/sprites/col_enemy_assassin_attack.png")
const TEX_HIT: Texture2D = preload("res://assets/sprites/col_enemy_assassin_hit.png")
const TEX_DEATH: Texture2D = preload("res://assets/sprites/col_enemy_assassin_death.png")

const BASE_SPRITE_WIDTH: float = 46.0

@export var max_health: int = 2
@export var patrol_speed: float = 96.0
@export var chase_speed: float = 148.0
@export var dash_speed: float = 360.0
@export var patrol_min_x: float = 600.0
@export var patrol_max_x: float = 900.0
@export var initial_facing: int = -1
@export var detect_range: float = 290.0
@export var dash_trigger_min_x: float = 78.0
@export var dash_trigger_max_x: float = 195.0
@export var dash_prep_duration: float = 0.28
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 1.65
@export var attack_range: float = 44.0
@export var attack_reach_x: float = 48.0
@export var windup_duration: float = 0.34
@export var attack_duration: float = 0.16
@export var recover_duration: float = 0.42
@export var start_dormant: bool = false
@export var wake_trigger_x: float = 0.0
@export var wake_when_player_past_x: bool = true

var current_state: int = State.PATROL
var current_health: int = 2
var facing_direction: int = -1
var _spawn_pos: Vector2 = Vector2.ZERO
var _state_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_dir: int = -1
var _walk_anim_timer: float = 0.0
var _walk_frame: int = 0
var _attack_dealt_this_swing: bool = false
var _guard_retreat_phase: bool = false
var _guard_phase_timer: float = 0.0
var _player_ref: ColPlayer = null
@export var route_waypoints: PackedVector2Array = PackedVector2Array()

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var contact_area: Area2D = get_node_or_null("ContactArea")
@onready var contact_shape: CollisionShape2D = get_node_or_null("ContactArea/CollisionShape2D")


func _ready() -> void:
	add_to_group("col_enemies")
	_spawn_pos = position
	if contact_area and not contact_area.body_entered.is_connected(_on_contact_body_entered):
		contact_area.body_entered.connect(_on_contact_body_entered)
	reset_enemy()


func reset_enemy() -> void:
	position = _spawn_pos
	current_health = max_health
	facing_direction = -1 if initial_facing < 0 else 1
	_walk_anim_timer = 0.0
	_walk_frame = 0
	_dash_cooldown_timer = 0.0
	_dash_dir = facing_direction
	_attack_dealt_this_swing = false
	visible = true
	modulate = Color.WHITE
	if sprite:
		sprite.scale = Vector2.ONE
	_set_physics_active(true)
	if start_dormant:
		current_state = State.DORMANT
		visible = false
		_set_contact_enabled(false)
		_set_sprite_texture(TEX_IDLE)
	else:
		current_state = State.PATROL
		_set_contact_enabled(true)
		_set_sprite_texture(TEX_WALK_1)


func set_player_ref(player: ColPlayer) -> void:
	_player_ref = player


func is_enemy_alive() -> bool:
	return current_state != State.DYING and current_state != State.DEAD


func is_targetable() -> bool:
	return is_enemy_alive() and current_state != State.DORMANT


func _set_contact_enabled(enabled: bool) -> void:
	if contact_area:
		contact_area.set_deferred("monitoring", enabled)
		contact_area.set_deferred("monitorable", enabled)
	if contact_shape:
		contact_shape.set_deferred("disabled", not enabled)


func _set_physics_active(active: bool) -> void:
	set_physics_process(active)


func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		return

	if not is_instance_valid(_player_ref):
		var players := get_tree().get_nodes_in_group("col_player")
		if not players.is_empty():
			_player_ref = players[0] as ColPlayer

	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)

	if sprite:
		sprite.scale = sprite.scale.lerp(Vector2.ONE, minf(1.0, delta * 15.0))

	match current_state:
		State.DORMANT:
			_process_dormant()
		State.PATROL:
			_process_patrol(delta)
		State.APPROACH:
			_process_approach(delta)
		State.DASH_PREP:
			_process_dash_prep(delta)
		State.DASH:
			_process_dash(delta)
		State.WINDUP:
			_process_windup(delta)
		State.ATTACK:
			_process_attack(delta)
		State.RECOVER:
			_process_recover(delta)
		State.HIT_STUN:
			_process_hit_stun(delta)
		State.DYING:
			_process_dying(delta)
		State.ALERT_GUARD:
			_process_alert_guard(delta)

	if is_targetable():
		_check_player_contact()


func _process_dormant() -> void:
	if not is_instance_valid(_player_ref) or not _player_ref.is_alive:
		return
	var px := _player_ref.global_position.x
	var should_wake := px >= wake_trigger_x if wake_when_player_past_x else px <= wake_trigger_x
	if should_wake:
		visible = true
		_set_contact_enabled(true)
		modulate = Color(0.85, 0.72, 1.0, 0.25)
		var tw := create_tween()
		tw.tween_property(self, "modulate", Color.WHITE, 0.16)
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
		current_state = State.APPROACH
		_update_facing()


func _process_patrol(delta: float) -> void:
	var desired_x := position.x + float(facing_direction) * patrol_speed * delta
	var safe_x := ColEnemyHazardGuard.clamp_safe_move_x(
		self, position.x, desired_x, patrol_min_x, patrol_max_x, global_position.y + 18.0, 9.0
	)
	position.x = safe_x
	if position.x <= patrol_min_x or (facing_direction < 0 and absf(safe_x - desired_x) > 0.01):
		facing_direction = 1
	elif position.x >= patrol_max_x or (facing_direction > 0 and absf(safe_x - desired_x) > 0.01):
		facing_direction = -1
	_update_facing()
	_advance_walk_anim(delta, patrol_speed)

	if _can_engage_player():
		current_state = State.APPROACH


func _process_approach(delta: float) -> void:
	if not is_instance_valid(_player_ref) or not _player_ref.is_alive:
		current_state = State.PATROL
		return

	var dx := _player_ref.global_position.x - global_position.x
	var abs_dx := absf(dx)
	var dy := absf(_player_ref.global_position.y - global_position.y)
	if abs_dx > detect_range * 1.45 or dy > 168.0:
		current_state = State.PATROL
		return

	facing_direction = 1 if dx >= 0.0 else -1
	_update_facing()

	var surface_y := global_position.y + 18.0
	if abs_dx <= attack_range and ColEnemyHazardGuard.has_clear_melee_path(
		self, _player_ref.global_position, surface_y, attack_reach_x, 34.0, 9.0
	):
		_enter_windup()
		return

	var nav := ColEnemyHazardGuard.resolve_ground_navigation(
		self, patrol_min_x, patrol_max_x, surface_y, _player_ref.global_position, route_waypoints, 9.0
	)
	var target_x := float(nav["target_x"])
	var blocked := bool(nav["blocked_by_hazard"])
	var dir_to_target := 1 if target_x >= position.x else -1

	# Controlled short-distance dash advance (only along an unobstructed, hazard-free lane!)
	if not blocked and _dash_cooldown_timer <= 0.0 and abs_dx >= dash_trigger_min_x and abs_dx <= dash_trigger_max_x and dy <= 42.0:
		var seg_max := float(nav["seg_max"])
		var seg_min := float(nav["seg_min"])
		var edge_headroom := (seg_max - position.x) if facing_direction > 0 else (position.x - seg_min)
		var dash_probe_x := ColEnemyHazardGuard.clamp_safe_move_x(
			self, position.x, position.x + float(facing_direction) * 32.0, patrol_min_x, patrol_max_x, surface_y, 9.0
		)
		if edge_headroom >= 32.0 and absf(dash_probe_x - position.x) >= 24.0:
			_enter_dash_prep()
			return

	if absf(target_x - position.x) > 3.5:
		var step := float(dir_to_target) * chase_speed * delta
		var next_x := target_x if absf(step) >= absf(target_x - position.x) else position.x + step
		position.x = ColEnemyHazardGuard.clamp_safe_move_x(
			self, position.x, next_x, patrol_min_x, patrol_max_x, surface_y, 9.0
		)
		_advance_walk_anim(delta, chase_speed)
	elif blocked:
		_enter_alert_guard()
	else:
		_advance_walk_anim(delta, patrol_speed * 0.65)


func _enter_alert_guard() -> void:
	current_state = State.ALERT_GUARD
	_guard_retreat_phase = true
	_guard_phase_timer = 0.0


func _process_alert_guard(delta: float) -> void:
	if not is_instance_valid(_player_ref) or not _player_ref.is_alive:
		current_state = State.PATROL
		return

	var dx := _player_ref.global_position.x - global_position.x
	var dy := absf(_player_ref.global_position.y - global_position.y)
	if absf(dx) > detect_range * 1.45 or dy > 168.0:
		current_state = State.PATROL
		return

	facing_direction = 1 if dx >= 0.0 else -1
	_update_facing()

	var surface_y := global_position.y + 18.0
	if absf(dx) <= attack_range and ColEnemyHazardGuard.has_clear_melee_path(
		self, _player_ref.global_position, surface_y, attack_reach_x, 34.0, 9.0
	):
		_enter_windup()
		return

	var nav := ColEnemyHazardGuard.resolve_ground_navigation(
		self, patrol_min_x, patrol_max_x, surface_y, _player_ref.global_position, route_waypoints, 9.0
	)
	if not bool(nav["blocked_by_hazard"]):
		current_state = State.APPROACH
		return

	var seg_min := float(nav["seg_min"])
	var seg_max := float(nav["seg_max"])
	var edge_x := float(nav["target_x"])
	if absf(edge_x - position.x) > 36.0:
		current_state = State.APPROACH
		return

	# Active agile assassin stalking poise along [edge_x - 28 .. edge_x] facing target — never frozen!
	var inset_x := clampf(edge_x - float(facing_direction) * 28.0, seg_min, seg_max)
	if absf(inset_x - edge_x) < 4.0:
		_guard_phase_timer += delta
		_set_sprite_texture(TEX_DASH_PREP if int(_guard_phase_timer * 2.8) % 2 == 0 else TEX_WALK_1)
		return

	var goal_x := inset_x if _guard_retreat_phase else edge_x
	var step := signf(goal_x - position.x) * (patrol_speed * 0.68) * delta
	if absf(goal_x - position.x) <= absf(step) + 0.5:
		position.x = ColEnemyHazardGuard.clamp_safe_move_x(
			self, position.x, goal_x, patrol_min_x, patrol_max_x, surface_y, 9.0
		)
		_guard_retreat_phase = not _guard_retreat_phase
	else:
		position.x = ColEnemyHazardGuard.clamp_safe_move_x(
			self, position.x, position.x + step, patrol_min_x, patrol_max_x, surface_y, 9.0
		)
	_advance_walk_anim(delta, patrol_speed * 0.78)


func _enter_dash_prep() -> void:
	current_state = State.DASH_PREP
	_state_timer = dash_prep_duration
	_dash_dir = facing_direction
	modulate = Color(1.06, 0.86, 1.18, 1.0)
	_set_sprite_texture(TEX_DASH_PREP)
	_update_facing()


func _process_dash_prep(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_DASH_PREP)
	if _state_timer <= 0.0:
		modulate = Color.WHITE
		current_state = State.DASH
		_state_timer = dash_duration
		_dash_cooldown_timer = dash_cooldown
		if AudioManager:
			AudioManager.play_sfx("col_blade_slash")
		_set_sprite_texture(TEX_DASH)
		_update_facing()


func _process_dash(delta: float) -> void:
	_state_timer -= delta
	facing_direction = _dash_dir
	_set_sprite_texture(TEX_DASH)
	_update_facing()

	var step_x := float(_dash_dir) * dash_speed * delta
	var target_x := ColEnemyHazardGuard.clamp_safe_move_x(
		self, position.x, position.x + step_x, patrol_min_x, patrol_max_x, global_position.y + 18.0, 9.0
	)
	if absf(target_x - (position.x + step_x)) > 0.05 and absf(target_x - position.x) <= 0.5:
		_state_timer = 0.0

	# Keep fair melee spacing: brake controlled dash outside overlapping center (never teleports onto player)
	if is_instance_valid(_player_ref) and _player_ref.is_alive and absf(_player_ref.global_position.y - global_position.y) <= 44.0:
		var safe_stop_x := _player_ref.global_position.x - float(_dash_dir) * 34.0
		if _dash_dir > 0 and position.x < safe_stop_x and target_x >= safe_stop_x:
			target_x = maxf(position.x, safe_stop_x)
			_state_timer = 0.0
		elif _dash_dir < 0 and position.x > safe_stop_x and target_x <= safe_stop_x:
			target_x = minf(position.x, safe_stop_x)
			_state_timer = 0.0

	position.x = target_x

	if _state_timer <= 0.0:
		if is_instance_valid(_player_ref) and _player_ref.is_alive:
			var dx := _player_ref.global_position.x - global_position.x
			var dy := absf(_player_ref.global_position.y - global_position.y)
			facing_direction = 1 if dx >= 0.0 else -1
			_update_facing()
			if absf(dx) <= attack_range + 8.0 and dy <= 34.0:
				_enter_windup()
				return
		current_state = State.APPROACH if _can_engage_player() else State.PATROL


func _enter_windup() -> void:
	current_state = State.WINDUP
	_state_timer = windup_duration
	_attack_dealt_this_swing = false
	modulate = Color.WHITE
	_set_sprite_texture(TEX_WINDUP)


func _process_windup(delta: float) -> void:
	_state_timer -= delta
	if is_instance_valid(_player_ref):
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
		_update_facing()
	if _state_timer <= 0.0:
		current_state = State.ATTACK
		_state_timer = attack_duration
		_attack_dealt_this_swing = false
		if AudioManager:
			AudioManager.play_sfx("col_blade_slash")
		_set_sprite_texture(TEX_ATTACK)


func _process_attack(delta: float) -> void:
	_state_timer -= delta
	if not _attack_dealt_this_swing and _state_timer <= attack_duration * 0.72:
		_try_strike_player()
	if _state_timer <= 0.0:
		current_state = State.RECOVER
		_state_timer = recover_duration
		_set_sprite_texture(TEX_IDLE)


func _try_strike_player() -> void:
	if _attack_dealt_this_swing or not is_instance_valid(_player_ref) or not _player_ref.is_alive or _player_ref.is_revive_protected:
		return
	var delta_vec := _player_ref.global_position - global_position
	var forward := delta_vec.x * float(facing_direction)
	if forward >= -8.0 and forward <= attack_reach_x and ColEnemyHazardGuard.has_clear_melee_path(
		self, _player_ref.global_position, global_position.y + 18.0, attack_reach_x, 34.0, 9.0
	):
		_attack_dealt_this_swing = true
		_player_ref.die("Slain by Shadow Assassin")


func _check_player_contact() -> void:
	if not is_targetable() or not is_instance_valid(_player_ref) or not _player_ref.is_alive or _player_ref.is_revive_protected:
		return
	var delta_vec := _player_ref.global_position - global_position
	if absf(delta_vec.x) <= 17.0 and absf(delta_vec.y) <= 30.0:
		_player_ref.die("Touched Shadow Assassin")


func _on_contact_body_entered(body: Node2D) -> void:
	if not is_targetable() or not body or not body.is_in_group("col_player"):
		return
	if body is ColPlayer and (body as ColPlayer).is_alive and not (body as ColPlayer).is_revive_protected:
		(body as ColPlayer).die("Touched Shadow Assassin")


func reset_alive_after_revive(rescue_pos: Vector2 = Vector2.ZERO) -> void:
	if not is_enemy_alive() or current_state == State.DORMANT:
		return
	_attack_dealt_this_swing = false
	_dash_cooldown_timer = 0.85
	modulate = Color.WHITE
	if sprite:
		sprite.scale = Vector2.ONE
	current_state = State.PATROL
	_set_contact_enabled(true)
	if rescue_pos == Vector2.ZERO or global_position.distance_to(rescue_pos) < 110.0:
		var target_pos := _spawn_pos
		if rescue_pos != Vector2.ZERO and target_pos.distance_to(rescue_pos) < 96.0:
			target_pos.x = patrol_max_x if absf(patrol_max_x - rescue_pos.x) >= absf(patrol_min_x - rescue_pos.x) else patrol_min_x
		position = target_pos
	facing_direction = -1 if initial_facing < 0 else 1
	_update_facing()
	_set_sprite_texture(TEX_WALK_1)


func _process_recover(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_IDLE)
	if _state_timer <= 0.0:
		current_state = State.APPROACH if _can_engage_player() else State.PATROL


func _process_hit_stun(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_HIT)
	if _state_timer <= 0.0:
		modulate = Color.WHITE
		current_state = State.APPROACH if _can_engage_player() else State.PATROL


func _process_dying(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_DEATH)
	modulate.a = maxf(0.0, _state_timer / 0.34)
	if _state_timer <= 0.0:
		current_state = State.DEAD
		visible = false
		_set_contact_enabled(false)
		_set_physics_active(false)


func take_blade_hit(knock_dir: int = 1) -> void:
	if not is_enemy_alive():
		return
	current_health -= 1
	position.x = ColEnemyHazardGuard.clamp_safe_move_x(
		self, position.x, position.x + float(knock_dir) * 16.0, patrol_min_x, patrol_max_x, global_position.y + 18.0, 9.0
	)
	if AudioManager and current_health <= 0:
		AudioManager.play_sfx("enemy_kill")
	if current_health <= 0:
		current_state = State.DYING
		_state_timer = 0.34
		modulate = Color(0.95, 0.80, 1.0, 1.0)
		_set_contact_enabled(false)
		if sprite:
			sprite.scale = Vector2(1.18, 0.82)
		_set_sprite_texture(TEX_DEATH)
		enemy_defeated.emit(self)
	else:
		current_state = State.HIT_STUN
		_state_timer = 0.22
		modulate = Color(1.0, 0.72, 0.85, 1.0)
		if sprite:
			sprite.scale = Vector2(0.86, 1.14)
		_set_sprite_texture(TEX_HIT)


func _can_engage_player() -> bool:
	if not is_instance_valid(_player_ref) or not _player_ref.is_alive:
		return false
	var dx := absf(_player_ref.global_position.x - global_position.x)
	var dy := absf(_player_ref.global_position.y - global_position.y)
	return dx <= detect_range and dy <= 160.0


func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction < 0)
		if sprite.texture:
			_set_sprite_texture(sprite.texture)


func _advance_walk_anim(delta: float, speed: float) -> void:
	_walk_anim_timer += delta * (speed / 72.0) * 6.5
	if _walk_anim_timer >= 1.0:
		_walk_anim_timer = 0.0
		_walk_frame = (_walk_frame + 1) % 2
	_set_sprite_texture(TEX_WALK_1 if _walk_frame == 0 else TEX_WALK_2)


func _set_sprite_texture(tex: Texture2D) -> void:
	if not sprite or not tex:
		return
	sprite.texture = tex
	if tex == TEX_DASH:
		sprite.offset.x = 0.0
		return
	var extra_w := float(tex.get_width()) - BASE_SPRITE_WIDTH
	sprite.offset.x = (extra_w * 0.5) * float(facing_direction) if extra_w > 0.5 else 0.0
