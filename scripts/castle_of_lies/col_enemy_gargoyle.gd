class_name ColEnemyGargoyle
extends Node2D

## Stage 3 New Enemy — Castle Gargoyle Hunter.
## Agile horned stone predator that prowls castle battlements within safe stone boundaries,
## unfurls winged flight (TAKEOFF_PREP -> AIR_GLIDE), pauses at apex with a readable attack hover
## (HOVER_TELEGRAPH), performs a diagonal talon swoop to a safe hazard-free stone landing spot
## (DIVE_ATTACK), and opens a clear grounded recovery window (LAND_RECOVER).
## Cannot fly endlessly, never teleports onto the player, never lands on spikes or collapsing slabs,
## and is defeated cleanly in 2 close-range Shadow Blade strikes.

signal enemy_defeated(enemy: ColEnemyGargoyle)

enum State {
	DORMANT,
	PATROL,
	TAKEOFF_PREP,
	AIR_GLIDE,
	HOVER_TELEGRAPH,
	DIVE_ATTACK,
	LAND_RECOVER,
	HIT_STUN,
	DYING,
	DEAD,
}

const TEX_IDLE: Texture2D = preload("res://assets/sprites/col_enemy_gargoyle_idle.png")
const TEX_WALK_1: Texture2D = preload("res://assets/sprites/col_enemy_gargoyle_walk_1.png")
const TEX_WALK_2: Texture2D = preload("res://assets/sprites/col_enemy_gargoyle_walk_2.png")
const TEX_TAKEOFF: Texture2D = preload("res://assets/sprites/col_enemy_gargoyle_takeoff.png")
const TEX_FLY: Texture2D = preload("res://assets/sprites/col_enemy_gargoyle_fly.png")
const TEX_DIVE_PREP: Texture2D = preload("res://assets/sprites/col_enemy_gargoyle_dive_prep.png")
const TEX_DIVE_ATTACK: Texture2D = preload("res://assets/sprites/col_enemy_gargoyle_dive_attack.png")
const TEX_HIT: Texture2D = preload("res://assets/sprites/col_enemy_gargoyle_hit.png")
const TEX_DEATH: Texture2D = preload("res://assets/sprites/col_enemy_gargoyle_death.png")

@export var max_health: int = 2
@export var patrol_speed: float = 82.0
@export var patrol_min_x: float = 600.0
@export var patrol_max_x: float = 950.0
@export var initial_facing: int = -1
@export var detect_range: float = 310.0
@export var flight_trigger_min_x: float = 70.0
@export var flight_trigger_max_x: float = 250.0
@export var flight_apex_height: float = 76.0
@export var takeoff_duration: float = 0.30
@export var glide_duration: float = 0.46
@export var hover_telegraph_duration: float = 0.34
@export var dive_duration: float = 0.28
@export var land_recover_duration: float = 0.72
@export var flight_cooldown: float = 1.90
@export var start_dormant: bool = false
@export var wake_trigger_x: float = 0.0
@export var wake_when_player_past_x: bool = true

var current_state: int = State.PATROL
var current_health: int = 2
var facing_direction: int = -1
var _spawn_pos: Vector2 = Vector2.ZERO
var _state_timer: float = 0.0
var _flight_cooldown_timer: float = 0.0
var _walk_anim_timer: float = 0.0
var _walk_frame: int = 0
var _glide_start_pos: Vector2 = Vector2.ZERO
var _glide_target_pos: Vector2 = Vector2.ZERO
var _dive_start_pos: Vector2 = Vector2.ZERO
var _dive_target_pos: Vector2 = Vector2.ZERO
var _attack_dealt_this_dive: bool = false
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
	_flight_cooldown_timer = 0.0
	_attack_dealt_this_dive = false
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


func is_airborne() -> bool:
	return current_state in [State.AIR_GLIDE, State.HOVER_TELEGRAPH, State.DIVE_ATTACK]


func _set_contact_enabled(enabled: bool) -> void:
	if contact_area:
		contact_area.set_deferred("monitoring", enabled)
		contact_area.set_deferred("monitorable", enabled)
	if contact_shape:
		contact_shape.set_deferred("disabled", not enabled)


func _set_physics_active(active: bool) -> void:
	set_physics_process(active)


func _surface_y() -> float:
	return _spawn_pos.y + 18.0


func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		return

	if not is_instance_valid(_player_ref):
		var players := get_tree().get_nodes_in_group("col_player")
		if not players.is_empty():
			_player_ref = players[0] as ColPlayer

	if _flight_cooldown_timer > 0.0:
		_flight_cooldown_timer = maxf(0.0, _flight_cooldown_timer - delta)

	if sprite:
		sprite.scale = sprite.scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))

	match current_state:
		State.DORMANT:
			_process_dormant()
		State.PATROL:
			_process_patrol(delta)
		State.TAKEOFF_PREP:
			_process_takeoff_prep(delta)
		State.AIR_GLIDE:
			_process_air_glide(delta)
		State.HOVER_TELEGRAPH:
			_process_hover_telegraph(delta)
		State.DIVE_ATTACK:
			_process_dive_attack(delta)
		State.LAND_RECOVER:
			_process_land_recover(delta)
		State.HIT_STUN:
			_process_hit_stun(delta)
		State.DYING:
			_process_dying(delta)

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
		modulate = Color(0.88, 0.84, 1.0, 0.25)
		var tw := create_tween()
		tw.tween_property(self, "modulate", Color.WHITE, 0.18)
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
		_update_facing()
		_enter_takeoff_prep()


func _process_patrol(delta: float) -> void:
	var desired_x := position.x + float(facing_direction) * patrol_speed * delta
	var safe_x := ColEnemyHazardGuard.clamp_safe_move_x(
		self, position.x, desired_x, patrol_min_x, patrol_max_x, _surface_y(), 10.0
	)
	position.x = safe_x
	if position.x <= patrol_min_x or (facing_direction < 0 and absf(safe_x - desired_x) > 0.01):
		facing_direction = 1
	elif position.x >= patrol_max_x or (facing_direction > 0 and absf(safe_x - desired_x) > 0.01):
		facing_direction = -1
	_update_facing()
	_advance_walk_anim(delta, patrol_speed)

	if _should_launch_flight():
		_enter_takeoff_prep()


func _should_launch_flight() -> bool:
	if _flight_cooldown_timer > 0.0 or not is_instance_valid(_player_ref) or not _player_ref.is_alive:
		return false
	var dx := absf(_player_ref.global_position.x - global_position.x)
	var dy := absf(_player_ref.global_position.y - global_position.y)
	return dx <= detect_range and dx >= flight_trigger_min_x and dx <= flight_trigger_max_x and dy <= 110.0


func _enter_takeoff_prep() -> void:
	current_state = State.TAKEOFF_PREP
	_state_timer = takeoff_duration
	if is_instance_valid(_player_ref):
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
	modulate = Color(1.06, 0.92, 1.12, 1.0)
	_set_sprite_texture(TEX_TAKEOFF)
	_update_facing()
	if AudioManager:
		AudioManager.play_sfx("col_gargoyle_flap")


func _process_takeoff_prep(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_TAKEOFF)
	if _state_timer <= 0.0:
		modulate = Color.WHITE
		_enter_air_glide()


func _enter_air_glide() -> void:
	current_state = State.AIR_GLIDE
	_state_timer = glide_duration
	_glide_start_pos = position
	var desired_apex_x := position.x + float(facing_direction) * 48.0
	if is_instance_valid(_player_ref):
		var toward_player := _player_ref.global_position.x - float(facing_direction) * 28.0
		desired_apex_x = clampf(lerpf(position.x, toward_player, 0.45), patrol_min_x, patrol_max_x)
	desired_apex_x = ColEnemyHazardGuard.pick_safe_landing_x(
		self, desired_apex_x, patrol_min_x, patrol_max_x, _surface_y(), 10.0
	)
	_glide_target_pos = Vector2(desired_apex_x, _spawn_pos.y - flight_apex_height)
	_set_sprite_texture(TEX_FLY)
	_update_facing()


func _process_air_glide(delta: float) -> void:
	_state_timer -= delta
	var progress := clampf(1.0 - (_state_timer / maxf(0.01, glide_duration)), 0.0, 1.0)
	var eased := sin(progress * PI * 0.5)
	position = _glide_start_pos.lerp(_glide_target_pos, eased)
	position.y -= sin(progress * PI) * 10.0
	_set_sprite_texture(TEX_FLY)
	if _state_timer <= 0.0:
		position = _glide_target_pos
		_enter_hover_telegraph()


func _enter_hover_telegraph() -> void:
	current_state = State.HOVER_TELEGRAPH
	_state_timer = hover_telegraph_duration
	_dive_start_pos = position
	var target_x := position.x
	if is_instance_valid(_player_ref):
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
		# Aim offset shy of player center so player always has clean time to evade or counter-slash
		var raw_x := _player_ref.global_position.x - float(facing_direction) * 38.0
		if absf(raw_x - position.x) > 135.0:
			raw_x = position.x + float(facing_direction) * 135.0
		target_x = ColEnemyHazardGuard.pick_safe_landing_x(
			self, raw_x, patrol_min_x, patrol_max_x, _surface_y(), 11.0
		)
	else:
		target_x = ColEnemyHazardGuard.pick_safe_landing_x(
			self, position.x + float(facing_direction) * 60.0, patrol_min_x, patrol_max_x, _surface_y(), 11.0
		)
	_dive_target_pos = Vector2(target_x, _spawn_pos.y)
	modulate = Color(1.14, 0.88, 0.88, 1.0)
	_set_sprite_texture(TEX_DIVE_PREP)
	_update_facing()
	if AudioManager:
		AudioManager.play_sfx("col_gargoyle_flap")


func _process_hover_telegraph(delta: float) -> void:
	_state_timer -= delta
	position.y = _glide_target_pos.y + sin(_state_timer * 24.0) * 3.0
	_set_sprite_texture(TEX_DIVE_PREP)
	if _state_timer <= 0.0:
		modulate = Color.WHITE
		current_state = State.DIVE_ATTACK
		_state_timer = dive_duration
		_dive_start_pos = position
		_attack_dealt_this_dive = false
		facing_direction = 1 if _dive_target_pos.x >= position.x else -1
		_set_sprite_texture(TEX_DIVE_ATTACK)
		_update_facing()
		if AudioManager:
			AudioManager.play_sfx("col_gargoyle_dive")


func _process_dive_attack(delta: float) -> void:
	_state_timer -= delta
	var progress := clampf(1.0 - (_state_timer / maxf(0.01, dive_duration)), 0.0, 1.0)
	position = _dive_start_pos.lerp(_dive_target_pos, progress * progress * 0.35 + progress * 0.65)
	_set_sprite_texture(TEX_DIVE_ATTACK)
	if not _attack_dealt_this_dive and progress >= 0.45:
		_try_dive_strike_player()
	if _state_timer <= 0.0:
		position = Vector2(
			ColEnemyHazardGuard.pick_safe_landing_x(
				self, _dive_target_pos.x, patrol_min_x, patrol_max_x, _surface_y(), 11.0
			),
			_spawn_pos.y
		)
		current_state = State.LAND_RECOVER
		_state_timer = land_recover_duration
		_flight_cooldown_timer = flight_cooldown
		if sprite:
			sprite.scale = Vector2(1.16, 0.84)
		_set_sprite_texture(TEX_IDLE)
		if AudioManager:
			AudioManager.play_sfx("land")


func _try_dive_strike_player() -> void:
	if _attack_dealt_this_dive or not is_instance_valid(_player_ref) or not _player_ref.is_alive or _player_ref.is_revive_protected:
		return
	var delta_vec := _player_ref.global_position - global_position
	var forward := delta_vec.x * float(facing_direction)
	if forward >= -10.0 and forward <= 40.0 and absf(delta_vec.y) <= 30.0:
		_attack_dealt_this_dive = true
		_player_ref.die("Slain by Gargoyle Hunter")


func _process_land_recover(delta: float) -> void:
	_state_timer -= delta
	position.y = _spawn_pos.y
	_set_sprite_texture(TEX_IDLE)
	if _state_timer <= 0.0:
		current_state = State.PATROL


func _process_hit_stun(delta: float) -> void:
	_state_timer -= delta
	if position.y < _spawn_pos.y:
		position.y = move_toward(position.y, _spawn_pos.y, 340.0 * delta)
	_set_sprite_texture(TEX_HIT)
	if _state_timer <= 0.0:
		position.y = _spawn_pos.y
		modulate = Color.WHITE
		current_state = State.PATROL


func _process_dying(delta: float) -> void:
	_state_timer -= delta
	if position.y < _spawn_pos.y:
		position.y = move_toward(position.y, _spawn_pos.y, 380.0 * delta)
	_set_sprite_texture(TEX_DEATH)
	modulate.a = maxf(0.0, _state_timer / 0.36)
	if _state_timer <= 0.0:
		current_state = State.DEAD
		visible = false
		_set_contact_enabled(false)
		_set_physics_active(false)


func _check_player_contact() -> void:
	if not is_targetable() or not is_instance_valid(_player_ref) or not _player_ref.is_alive or _player_ref.is_revive_protected:
		return
	var delta_vec := _player_ref.global_position - global_position
	if absf(delta_vec.x) <= 18.0 and absf(delta_vec.y) <= 28.0:
		_player_ref.die("Touched Gargoyle Hunter")


func _on_contact_body_entered(body: Node2D) -> void:
	if not is_targetable() or not body or not body.is_in_group("col_player"):
		return
	if body is ColPlayer and (body as ColPlayer).is_alive and not (body as ColPlayer).is_revive_protected:
		(body as ColPlayer).die("Touched Gargoyle Hunter")


func reset_alive_after_revive(rescue_pos: Vector2 = Vector2.ZERO) -> void:
	if not is_enemy_alive() or current_state == State.DORMANT:
		return
	_attack_dealt_this_dive = false
	_flight_cooldown_timer = 1.05
	modulate = Color.WHITE
	if sprite:
		sprite.scale = Vector2.ONE
	current_state = State.PATROL
	_set_contact_enabled(true)
	if rescue_pos == Vector2.ZERO or global_position.distance_to(rescue_pos) < 116.0:
		var target_pos := _spawn_pos
		if rescue_pos != Vector2.ZERO and target_pos.distance_to(rescue_pos) < 100.0:
			var alt_x := patrol_max_x if absf(patrol_max_x - rescue_pos.x) >= absf(patrol_min_x - rescue_pos.x) else patrol_min_x
			target_pos.x = ColEnemyHazardGuard.pick_safe_landing_x(
				self, alt_x, patrol_min_x, patrol_max_x, _surface_y(), 10.0
			)
		position = target_pos
	else:
		position.y = _spawn_pos.y
	facing_direction = -1 if initial_facing < 0 else 1
	_update_facing()
	_set_sprite_texture(TEX_WALK_1)


func take_blade_hit(knock_dir: int = 1) -> void:
	if not is_enemy_alive():
		return
	current_health -= 1
	position.x = ColEnemyHazardGuard.clamp_safe_move_x(
		self, position.x, position.x + float(knock_dir) * 14.0, patrol_min_x, patrol_max_x, _surface_y(), 10.0
	)
	if AudioManager and current_health <= 0:
		AudioManager.play_sfx("enemy_kill")
	if current_health <= 0:
		current_state = State.DYING
		_state_timer = 0.36
		modulate = Color(1.0, 0.85, 0.82, 1.0)
		_set_contact_enabled(false)
		if sprite:
			sprite.scale = Vector2(1.18, 0.82)
		_set_sprite_texture(TEX_DEATH)
		enemy_defeated.emit(self)
	else:
		current_state = State.HIT_STUN
		_state_timer = 0.28
		_flight_cooldown_timer = 0.95
		modulate = Color(1.0, 0.72, 0.70, 1.0)
		if sprite:
			sprite.scale = Vector2(0.86, 1.14)
		_set_sprite_texture(TEX_HIT)


func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction < 0)
		if sprite.texture:
			_set_sprite_texture(sprite.texture)


func _advance_walk_anim(delta: float, speed: float) -> void:
	_walk_anim_timer += delta * (speed / 72.0) * 6.0
	if _walk_anim_timer >= 1.0:
		_walk_anim_timer = 0.0
		_walk_frame = (_walk_frame + 1) % 2
	_set_sprite_texture(TEX_WALK_1 if _walk_frame == 0 else TEX_WALK_2)


func _set_sprite_texture(tex: Texture2D) -> void:
	if not sprite or not tex:
		return
	sprite.texture = tex
	sprite.offset.x = 0.0
