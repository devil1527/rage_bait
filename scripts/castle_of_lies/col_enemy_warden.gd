class_name ColEnemyWarden
extends Node2D

## Stage 5 Giant Castle Executioner — THE IRON WARDEN.
## Towering riveted-iron executioner wielding a colossal notched greatcleaver-maul
## (regular elite enemy — NOT a boss, zero boss UI):
## - Slow, heavy deliberate patrolling & pursuit across stone floors & spikes (spike-immune via
##   ColEnemyHazardGuard; stops only at genuine walls, chasms, or collapsing pits; never snaps back
##   to an arbitrary fixed anchor during fight)
## - Explicit TURN pivot state/animation whenever reversing direction
## - Explicit DETECT confrontation telegraph -> two distinct telegraphed attacks with unique rhythms:
##   A) HEAVY EXECUTION STRIKE: sky-high overhead windup -> shattering downward slam (double-jump / backstep)
##   B) FORWARD CRUSH: crouched low battering coil -> controlled forward lunge tracking player side
## - Defined RECOVER opening window after every strike (zero continuous attack chaining)
## - Defeated cleanly in 4 close-range Shadow Blade strikes; lethal weapon cleave & 1-hit contact.

signal enemy_defeated(enemy: ColEnemyWarden)

enum State {
	DORMANT,
	PATROL,
	TURN,
	DETECT,
	APPROACH,
	WINDUP_EXEC,
	ATTACK_EXEC,
	WINDUP_CRUSH,
	ATTACK_CRUSH,
	RECOVER,
	HIT_STUN,
	DYING,
	DEAD,
	ALERT_GUARD,
}

const TEX_IDLE: Texture2D = preload("res://assets/sprites/col_enemy_warden_idle.png")
const TEX_WALK_1: Texture2D = preload("res://assets/sprites/col_enemy_warden_walk_1.png")
const TEX_WALK_2: Texture2D = preload("res://assets/sprites/col_enemy_warden_walk_2.png")
const TEX_TURN: Texture2D = preload("res://assets/sprites/col_enemy_warden_turn.png")
const TEX_DETECT: Texture2D = preload("res://assets/sprites/col_enemy_warden_detect.png")
const TEX_WINDUP_EXEC: Texture2D = preload("res://assets/sprites/col_enemy_warden_windup_exec.png")
const TEX_ATTACK_EXEC: Texture2D = preload("res://assets/sprites/col_enemy_warden_attack_exec.png")
const TEX_WINDUP_CRUSH: Texture2D = preload("res://assets/sprites/col_enemy_warden_windup_crush.png")
const TEX_ATTACK_CRUSH: Texture2D = preload("res://assets/sprites/col_enemy_warden_attack_crush.png")
const TEX_RECOVER: Texture2D = preload("res://assets/sprites/col_enemy_warden_recover.png")
const TEX_HIT: Texture2D = preload("res://assets/sprites/col_enemy_warden_hit.png")
const TEX_DEATH: Texture2D = preload("res://assets/sprites/col_enemy_warden_death.png")

const BASE_SPRITE_WIDTH: float = 68.0
const BODY_HALF_W: float = 15.0

@export var max_health: int = 4
@export var patrol_speed: float = 38.0
@export var chase_speed: float = 62.0
@export var patrol_min_x: float = 2420.0
@export var patrol_max_x: float = 3100.0
@export var initial_facing: int = -1
@export var detect_range: float = 310.0
@export var detect_duration: float = 0.28
@export var turn_duration: float = 0.16

# Attack A: Heavy Execution Strike (overhead windup -> downward slam)
@export var exec_trigger_range: float = 74.0
@export var exec_reach_x: float = 78.0
@export var exec_windup_duration: float = 0.68
@export var exec_attack_duration: float = 0.24
@export var exec_recover_duration: float = 0.82

# Attack B: Forward Crush (low coiled prep -> controlled forward battering lunge)
@export var crush_trigger_max_x: float = 128.0
@export var crush_reach_x: float = 76.0
@export var crush_lunge_speed: float = 185.0
@export var crush_windup_duration: float = 0.48
@export var crush_attack_duration: float = 0.28
@export var crush_recover_duration: float = 0.68

@export var attack_cooldown: float = 0.44
@export var hit_stun_duration: float = 0.18
@export var start_dormant: bool = false
@export var wake_trigger_x: float = 0.0
@export var wake_when_player_past_x: bool = true
@export var route_waypoints: PackedVector2Array = PackedVector2Array()

var current_state: int = State.PATROL
var current_health: int = 4
var facing_direction: int = -1
var _spawn_pos: Vector2 = Vector2.ZERO
var _state_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _turn_cooldown_timer: float = 0.0
var _walk_anim_timer: float = 0.0
var _walk_frame: int = 0
var _attack_dealt_this_swing: bool = false
var _prefer_exec_next: bool = true
var _turn_return_state: int = State.PATROL
var _pending_turn_dir: int = -1
var _guard_phase_timer: float = 0.0
var _player_ref: ColPlayer = null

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
	_attack_cooldown_timer = 0.0
	_turn_cooldown_timer = 0.0
	_attack_dealt_this_swing = false
	_prefer_exec_next = true
	_turn_return_state = State.PATROL
	_pending_turn_dir = facing_direction
	_guard_phase_timer = 0.0
	visible = true
	modulate = Color.WHITE
	if sprite:
		sprite.scale = Vector2.ONE
		sprite.offset = Vector2.ZERO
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
	_update_facing()


func set_player_ref(player: ColPlayer) -> void:
	_player_ref = player


func is_enemy_alive() -> bool:
	return current_state != State.DYING and current_state != State.DEAD


func is_targetable() -> bool:
	return is_enemy_alive() and current_state != State.DORMANT


func get_active_weapon_hitbox_rect() -> Rect2:
	if current_state == State.ATTACK_EXEC:
		var lo := -8.0 if facing_direction > 0 else -exec_reach_x
		var hi := exec_reach_x if facing_direction > 0 else 8.0
		return Rect2(global_position.x + lo, global_position.y - 44.0, hi - lo, 80.0)
	if current_state == State.ATTACK_CRUSH:
		var lo := -8.0 if facing_direction > 0 else -crush_reach_x
		var hi := crush_reach_x if facing_direction > 0 else 8.0
		return Rect2(global_position.x + lo, global_position.y - 36.0, hi - lo, 70.0)
	return Rect2()


func _set_contact_enabled(enabled: bool) -> void:
	if contact_area:
		contact_area.monitoring = enabled
		contact_area.monitorable = enabled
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

	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	if _turn_cooldown_timer > 0.0:
		_turn_cooldown_timer = maxf(0.0, _turn_cooldown_timer - delta)

	modulate = modulate.lerp(Color.WHITE, minf(1.0, delta * 12.0))
	if sprite:
		sprite.scale = sprite.scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))

	match current_state:
		State.DORMANT:
			_process_dormant()
		State.PATROL:
			_process_patrol(delta)
		State.TURN:
			_process_turn(delta)
		State.DETECT:
			_process_detect(delta)
		State.APPROACH:
			_process_approach(delta)
		State.WINDUP_EXEC:
			_process_windup_exec(delta)
		State.ATTACK_EXEC:
			_process_attack_exec(delta)
		State.WINDUP_CRUSH:
			_process_windup_crush(delta)
		State.ATTACK_CRUSH:
			_process_attack_crush(delta)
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
		modulate = Color(0.95, 0.72, 0.84, 0.25)
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
		_enter_detect()


func _begin_turn(new_dir: int, return_state: int) -> void:
	if new_dir == facing_direction or current_state == State.TURN:
		return
	_pending_turn_dir = 1 if new_dir >= 0 else -1
	_turn_return_state = return_state
	current_state = State.TURN
	_state_timer = turn_duration
	_set_sprite_texture(TEX_TURN)
	_update_facing()


func _process_turn(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_TURN)
	if _state_timer <= turn_duration * 0.48 and facing_direction != _pending_turn_dir:
		facing_direction = _pending_turn_dir
		_update_facing()
	if _state_timer <= 0.0:
		facing_direction = _pending_turn_dir
		_turn_cooldown_timer = 0.28
		_update_facing()
		current_state = _turn_return_state
		if current_state == State.PATROL and _can_engage_player():
			_enter_detect()


func _enter_detect() -> void:
	current_state = State.DETECT
	_state_timer = detect_duration
	if is_instance_valid(_player_ref):
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
	modulate = Color(1.14, 0.88, 0.96, 1.0)
	_set_sprite_texture(TEX_DETECT)
	_update_facing()


func _process_detect(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_DETECT)
	if is_instance_valid(_player_ref) and _player_ref.is_alive:
		var target_dir := 1 if _player_ref.global_position.x >= global_position.x else -1
		if target_dir != facing_direction:
			facing_direction = target_dir
			_update_facing()
	if _state_timer <= 0.0:
		if not is_instance_valid(_player_ref) or not _player_ref.is_alive:
			current_state = State.PATROL
			return
		current_state = State.APPROACH


func _process_patrol(delta: float) -> void:
	var surface_y := global_position.y + 18.0
	var desired_x := position.x + float(facing_direction) * patrol_speed * delta
	var safe_x := ColEnemyHazardGuard.clamp_safe_move_x(
		self, position.x, desired_x, patrol_min_x, patrol_max_x, surface_y, BODY_HALF_W
	)
	position.x = safe_x
	if _can_engage_player():
		var target_dir := 1 if _player_ref.global_position.x >= global_position.x else -1
		if target_dir != facing_direction and _turn_cooldown_timer <= 0.0:
			_begin_turn(target_dir, State.DETECT)
		else:
			_enter_detect()
		return

	if position.x <= patrol_min_x + 0.5 or (facing_direction < 0 and absf(safe_x - desired_x) > 0.01):
		_begin_turn(1, State.PATROL)
		return
	elif position.x >= patrol_max_x - 0.5 or (facing_direction > 0 and absf(safe_x - desired_x) > 0.01):
		_begin_turn(-1, State.PATROL)
		return
	_update_facing()
	_advance_walk_anim(delta, patrol_speed)


func _process_approach(delta: float) -> void:
	if not is_instance_valid(_player_ref) or not _player_ref.is_alive:
		current_state = State.PATROL
		return

	var dx := _player_ref.global_position.x - global_position.x
	var dy := absf(_player_ref.global_position.y - global_position.y)
	if absf(dx) > detect_range * 1.48 or dy > 172.0:
		current_state = State.PATROL
		return

	if absf(dx) > 16.0:
		var target_dir := 1 if dx >= 0.0 else -1
		if target_dir != facing_direction and _turn_cooldown_timer <= 0.0:
			_begin_turn(target_dir, State.APPROACH)
			return
		facing_direction = target_dir
	_update_facing()

	var surface_y := global_position.y + 18.0
	if _attack_cooldown_timer <= 0.0 and dy <= 52.0:
		var dist_x := absf(dx)
		if dist_x <= exec_trigger_range and ColEnemyHazardGuard.has_clear_melee_path(
			self, _player_ref.global_position, surface_y, exec_reach_x, 42.0, BODY_HALF_W
		):
			if _prefer_exec_next or dist_x <= 48.0:
				_prefer_exec_next = false
				_enter_windup_exec()
			else:
				_prefer_exec_next = true
				_enter_windup_crush()
			return
		elif dist_x > exec_trigger_range and dist_x <= crush_trigger_max_x and ColEnemyHazardGuard.has_clear_melee_path(
			self, _player_ref.global_position, surface_y, crush_trigger_max_x, 42.0, BODY_HALF_W
		):
			_prefer_exec_next = true
			_enter_windup_crush()
			return

	var nav := ColEnemyHazardGuard.resolve_ground_navigation(
		self, patrol_min_x, patrol_max_x, surface_y, _player_ref.global_position, route_waypoints, BODY_HALF_W
	)
	var target_x := float(nav["target_x"])
	var blocked := bool(nav["blocked_by_barrier"])
	var dir_to_target := 1 if target_x >= position.x else -1

	if absf(target_x - position.x) > 4.0:
		var step := float(dir_to_target) * chase_speed * delta
		var next_x := target_x if absf(step) >= absf(target_x - position.x) else position.x + step
		position.x = ColEnemyHazardGuard.clamp_safe_move_x(
			self, position.x, next_x, patrol_min_x, patrol_max_x, surface_y, BODY_HALF_W
		)
		_advance_walk_anim(delta, chase_speed)
	elif blocked:
		_enter_alert_guard()
	else:
		_set_sprite_texture(TEX_IDLE)


func _enter_alert_guard() -> void:
	current_state = State.ALERT_GUARD
	_guard_phase_timer = 0.0


func _process_alert_guard(delta: float) -> void:
	if not is_instance_valid(_player_ref) or not _player_ref.is_alive:
		current_state = State.PATROL
		return

	var dx := _player_ref.global_position.x - global_position.x
	var dy := absf(_player_ref.global_position.y - global_position.y)
	if absf(dx) > detect_range * 1.48 or dy > 172.0:
		current_state = State.PATROL
		return

	var target_dir := 1 if dx >= 0.0 else -1
	if target_dir != facing_direction and _turn_cooldown_timer <= 0.0:
		_begin_turn(target_dir, State.ALERT_GUARD)
		return
	facing_direction = target_dir
	_update_facing()

	var surface_y := global_position.y + 18.0
	if _attack_cooldown_timer <= 0.0 and dy <= 52.0 and absf(dx) <= exec_trigger_range and ColEnemyHazardGuard.has_clear_melee_path(
		self, _player_ref.global_position, surface_y, exec_reach_x, 42.0, BODY_HALF_W
	):
		_enter_windup_exec()
		return

	var nav := ColEnemyHazardGuard.resolve_ground_navigation(
		self, patrol_min_x, patrol_max_x, surface_y, _player_ref.global_position, route_waypoints, BODY_HALF_W
	)
	if not bool(nav["blocked_by_barrier"]):
		current_state = State.APPROACH
		return

	var edge_x := float(nav["target_x"])
	if absf(edge_x - position.x) > 12.0:
		current_state = State.APPROACH
		return
	if absf(edge_x - position.x) > 3.0:
		var step := signf(edge_x - position.x) * (patrol_speed * 0.78) * delta
		var next_x := edge_x if absf(step) >= absf(edge_x - position.x) else position.x + step
		position.x = ColEnemyHazardGuard.clamp_safe_move_x(
			self, position.x, next_x, patrol_min_x, patrol_max_x, surface_y, BODY_HALF_W
		)
		_advance_walk_anim(delta, patrol_speed * 0.78)
		return

	_guard_phase_timer += delta
	_set_sprite_texture(TEX_DETECT if int(_guard_phase_timer * 2.0) % 2 == 0 else TEX_IDLE)


func _enter_windup_exec() -> void:
	current_state = State.WINDUP_EXEC
	_state_timer = exec_windup_duration
	_attack_dealt_this_swing = false
	if is_instance_valid(_player_ref):
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
	modulate = Color(1.18, 0.84, 0.92, 1.0)
	_set_sprite_texture(TEX_WINDUP_EXEC)
	_update_facing()


func _process_windup_exec(delta: float) -> void:
	_state_timer -= delta
	if _state_timer > exec_windup_duration - 0.18 and is_instance_valid(_player_ref):
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
		_update_facing()
	_set_sprite_texture(TEX_WINDUP_EXEC)
	if _state_timer <= 0.0:
		modulate = Color.WHITE
		current_state = State.ATTACK_EXEC
		_state_timer = exec_attack_duration
		_attack_dealt_this_swing = false
		if AudioManager:
			AudioManager.play_sfx("col_blade_slash")
		_set_sprite_texture(TEX_ATTACK_EXEC)
		_update_facing()


func _process_attack_exec(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_ATTACK_EXEC)
	var progress := clampf(1.0 - (_state_timer / maxf(0.01, exec_attack_duration)), 0.0, 1.0)
	if not _attack_dealt_this_swing and progress >= 0.28 and progress <= 0.82:
		_try_strike_player_exec()
	if _state_timer <= 0.0:
		current_state = State.RECOVER
		_state_timer = exec_recover_duration
		_set_sprite_texture(TEX_RECOVER)


func _try_strike_player_exec() -> void:
	if _attack_dealt_this_swing or not is_instance_valid(_player_ref) or not _player_ref.is_alive or _player_ref.is_revive_protected:
		return
	var delta_vec := _player_ref.global_position - global_position
	var forward := delta_vec.x * float(facing_direction)
	# Overhead smash hits ground & mid jump (dy >= -44), clearable by jumping high / double jump!
	if forward >= -8.0 and forward <= exec_reach_x and delta_vec.y >= -44.0 and delta_vec.y <= 36.0 and ColEnemyHazardGuard.has_clear_melee_path(
		self, _player_ref.global_position, global_position.y + 18.0, exec_reach_x, 42.0, BODY_HALF_W
	):
		_attack_dealt_this_swing = true
		_player_ref.die("Executed by Iron Warden")


func _enter_windup_crush() -> void:
	current_state = State.WINDUP_CRUSH
	_state_timer = crush_windup_duration
	_attack_dealt_this_swing = false
	if is_instance_valid(_player_ref):
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
	modulate = Color(1.18, 0.86, 0.84, 1.0)
	_set_sprite_texture(TEX_WINDUP_CRUSH)
	_update_facing()


func _process_windup_crush(delta: float) -> void:
	_state_timer -= delta
	# Track player side during early preparation before committing crush line
	if _state_timer > crush_windup_duration - 0.24 and is_instance_valid(_player_ref):
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
		_update_facing()
	_set_sprite_texture(TEX_WINDUP_CRUSH)
	if _state_timer <= 0.0:
		modulate = Color.WHITE
		current_state = State.ATTACK_CRUSH
		_state_timer = crush_attack_duration
		_attack_dealt_this_swing = false
		if AudioManager:
			AudioManager.play_sfx("col_blade_slash")
		_set_sprite_texture(TEX_ATTACK_CRUSH)
		_update_facing()


func _process_attack_crush(delta: float) -> void:
	_state_timer -= delta
	var step := float(facing_direction) * crush_lunge_speed * delta
	var next_x := ColEnemyHazardGuard.clamp_safe_move_x(
		self, position.x, position.x + step, patrol_min_x, patrol_max_x, global_position.y + 18.0, BODY_HALF_W
	)
	if is_instance_valid(_player_ref) and _player_ref.is_alive and absf(_player_ref.global_position.y - global_position.y) <= 44.0:
		var safe_stop_x := _player_ref.global_position.x - float(facing_direction) * 28.0
		if facing_direction > 0 and position.x < safe_stop_x and next_x > safe_stop_x:
			next_x = maxf(position.x, safe_stop_x)
		elif facing_direction < 0 and position.x > safe_stop_x and next_x < safe_stop_x:
			next_x = minf(position.x, safe_stop_x)
	position.x = next_x
	_set_sprite_texture(TEX_ATTACK_CRUSH)

	var progress := clampf(1.0 - (_state_timer / maxf(0.01, crush_attack_duration)), 0.0, 1.0)
	if not _attack_dealt_this_swing and progress >= 0.18 and progress <= 0.88:
		_try_strike_player_crush()
	if _state_timer <= 0.0:
		current_state = State.RECOVER
		_state_timer = crush_recover_duration
		_set_sprite_texture(TEX_RECOVER)


func _try_strike_player_crush() -> void:
	if _attack_dealt_this_swing or not is_instance_valid(_player_ref) or not _player_ref.is_alive or _player_ref.is_revive_protected:
		return
	var delta_vec := _player_ref.global_position - global_position
	var forward := delta_vec.x * float(facing_direction)
	if forward >= -8.0 and forward <= crush_reach_x and absf(delta_vec.y) <= 36.0 and ColEnemyHazardGuard.has_clear_melee_path(
		self, _player_ref.global_position, global_position.y + 18.0, crush_reach_x, 42.0, BODY_HALF_W
	):
		_attack_dealt_this_swing = true
		_player_ref.die("Crushed by Iron Warden")


func _process_recover(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_RECOVER)
	if _state_timer <= 0.0:
		_attack_cooldown_timer = attack_cooldown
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
	modulate.a = maxf(0.0, _state_timer / 0.46)
	if _state_timer <= 0.0:
		current_state = State.DEAD
		visible = false
		_set_contact_enabled(false)
		_set_physics_active(false)


func _check_player_contact() -> void:
	if not is_targetable() or not is_instance_valid(_player_ref) or not _player_ref.is_alive or _player_ref.is_revive_protected:
		return
	var delta_vec := _player_ref.global_position - global_position
	if absf(delta_vec.x) <= 23.0 and delta_vec.y >= -40.0 and delta_vec.y <= 34.0:
		_player_ref.die("Touched Iron Warden")


func _on_contact_body_entered(body: Node2D) -> void:
	if not is_targetable() or not body or not body.is_in_group("col_player"):
		return
	if body is ColPlayer and (body as ColPlayer).is_alive and not (body as ColPlayer).is_revive_protected:
		(body as ColPlayer).die("Touched Iron Warden")


func reset_alive_after_revive(rescue_pos: Vector2 = Vector2.ZERO) -> void:
	if not is_enemy_alive() or current_state == State.DORMANT:
		return
	_attack_dealt_this_swing = false
	_attack_cooldown_timer = 0.55
	modulate = Color.WHITE
	if sprite:
		sprite.scale = Vector2.ONE
	current_state = State.PATROL
	_set_contact_enabled(true)
	if rescue_pos == Vector2.ZERO or global_position.distance_to(rescue_pos) < 130.0:
		var alt_x := patrol_max_x if (rescue_pos != Vector2.ZERO and absf(patrol_max_x - rescue_pos.x) >= absf(patrol_min_x - rescue_pos.x)) else patrol_min_x
		if rescue_pos == Vector2.ZERO:
			alt_x = _spawn_pos.x
		position.x = ColEnemyHazardGuard.pick_safe_landing_x(
			self, alt_x, patrol_min_x, patrol_max_x, global_position.y + 18.0, BODY_HALF_W
		)
	facing_direction = -1 if initial_facing < 0 else 1
	_update_facing()
	_set_sprite_texture(TEX_WALK_1)


func take_blade_hit(knock_dir: int = 1) -> void:
	if not is_enemy_alive():
		return
	current_health -= 1
	position.x = ColEnemyHazardGuard.clamp_safe_move_x(
		self, position.x, position.x + float(knock_dir) * 8.0, patrol_min_x, patrol_max_x, global_position.y + 18.0, BODY_HALF_W
	)
	if AudioManager and current_health <= 0:
		AudioManager.play_sfx("enemy_kill")
	if current_health <= 0:
		current_state = State.DYING
		_state_timer = 0.46
		modulate = Color(1.0, 0.85, 0.85, 1.0)
		_set_contact_enabled(false)
		if sprite:
			sprite.scale = Vector2(1.16, 0.84)
		_set_sprite_texture(TEX_DEATH)
		enemy_defeated.emit(self)
	else:
		current_state = State.HIT_STUN
		_state_timer = hit_stun_duration
		modulate = Color(1.0, 0.72, 0.74, 1.0)
		if sprite:
			sprite.scale = Vector2(0.88, 1.12)
		_set_sprite_texture(TEX_HIT)


func _can_engage_player() -> bool:
	if not is_instance_valid(_player_ref) or not _player_ref.is_alive:
		return false
	var dx := absf(_player_ref.global_position.x - global_position.x)
	var dy := absf(_player_ref.global_position.y - global_position.y)
	return dx <= detect_range and dy <= 168.0


func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction < 0)
		if sprite.texture:
			_set_sprite_texture(sprite.texture)


func _advance_walk_anim(delta: float, speed: float) -> void:
	_walk_anim_timer += delta * (speed / 42.0) * 4.5
	if _walk_anim_timer >= 1.0:
		_walk_anim_timer = 0.0
		_walk_frame = (_walk_frame + 1) % 2
	_set_sprite_texture(TEX_WALK_1 if _walk_frame == 0 else TEX_WALK_2)


func _set_sprite_texture(tex: Texture2D) -> void:
	if not sprite or not tex:
		return
	sprite.texture = tex
	var extra_w := float(tex.get_width()) - BASE_SPRITE_WIDTH
	sprite.offset.x = (extra_w * 0.5) * float(facing_direction) if extra_w > 0.5 else 0.0
