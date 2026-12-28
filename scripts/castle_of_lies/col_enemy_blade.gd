class_name ColEnemyBlade
extends Node2D

## Stage 1 Basic Castle Enemy — Sword-wielding medieval Castle Guard.
## Close-range melee combat only: patrols assigned stone chamber safely without falling into pits,
## can emerge from recessed castle doorways from left or right (configurable trigger/direction),
## telegraphs melee strikes (WINDUP), strikes close-range (ATTACK), takes hit stagger (HIT_STUN),
## can be parried by Player's Blade Deflection (STAGGERED), and plays death slump before clearing.
## Deterministically resets via reset_enemy() on full Retry.

signal enemy_defeated(enemy: ColEnemyBlade)

enum State {
	DORMANT,
	PATROL,
	APPROACH,
	WINDUP,
	ATTACK,
	RECOVER,
	HIT_STUN,
	STAGGERED,
	DYING,
	DEAD,
}

const TEX_IDLE: Texture2D = preload("res://assets/sprites/col_enemy_blade_idle.png")
const TEX_WALK_1: Texture2D = preload("res://assets/sprites/col_enemy_blade_walk_1.png")
const TEX_WALK_2: Texture2D = preload("res://assets/sprites/col_enemy_blade_walk_2.png")
const TEX_WINDUP: Texture2D = preload("res://assets/sprites/col_enemy_blade_windup.png")
const TEX_ATTACK: Texture2D = preload("res://assets/sprites/col_enemy_blade_attack.png")
const TEX_HIT: Texture2D = preload("res://assets/sprites/col_enemy_blade_hit.png")
const TEX_DEATH: Texture2D = preload("res://assets/sprites/col_enemy_blade_death.png")

const BASE_SPRITE_WIDTH: float = 38.0

@export var max_health: int = 2
@export var patrol_speed: float = 68.0
@export var chase_speed: float = 104.0
@export var patrol_min_x: float = 600.0
@export var patrol_max_x: float = 900.0
@export var initial_facing: int = -1
@export var detect_range: float = 250.0
@export var attack_range: float = 36.0
@export var attack_reach_x: float = 42.0
@export var windup_duration: float = 0.42
@export var attack_duration: float = 0.14
@export var recover_duration: float = 0.44
@export var start_dormant: bool = false
@export var wake_trigger_x: float = 0.0
@export var wake_when_player_past_x: bool = true

var current_state: int = State.PATROL
var current_health: int = 2
var facing_direction: int = -1
var _spawn_pos: Vector2 = Vector2.ZERO
var _state_timer: float = 0.0
var _walk_anim_timer: float = 0.0
var _walk_frame: int = 0
var _attack_dealt_this_swing: bool = false
var _player_ref: ColPlayer = null

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")


func _ready() -> void:
	add_to_group("col_enemies")
	_spawn_pos = position
	reset_enemy()


func reset_enemy() -> void:
	position = _spawn_pos
	current_health = max_health
	facing_direction = -1 if initial_facing < 0 else 1
	_walk_anim_timer = 0.0
	_walk_frame = 0
	_attack_dealt_this_swing = false
	visible = true
	modulate = Color.WHITE
	_set_physics_active(true)
	if start_dormant:
		current_state = State.DORMANT
		visible = false
		_set_sprite_texture(TEX_IDLE)
	else:
		current_state = State.PATROL
		_set_sprite_texture(TEX_WALK_1)


func set_player_ref(player: ColPlayer) -> void:
	_player_ref = player


func is_enemy_alive() -> bool:
	return current_state != State.DYING and current_state != State.DEAD


func is_targetable() -> bool:
	return is_enemy_alive() and current_state != State.DORMANT


func _set_physics_active(active: bool) -> void:
	set_physics_process(active)


func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		return

	if not is_instance_valid(_player_ref):
		var players := get_tree().get_nodes_in_group("col_player")
		if not players.is_empty():
			_player_ref = players[0] as ColPlayer

	match current_state:
		State.DORMANT:
			_process_dormant()
		State.PATROL:
			_process_patrol(delta)
		State.APPROACH:
			_process_approach(delta)
		State.WINDUP:
			_process_windup(delta)
		State.ATTACK:
			_process_attack(delta)
		State.RECOVER:
			_process_recover(delta)
		State.HIT_STUN:
			_process_hit_stun(delta)
		State.STAGGERED:
			_process_staggered(delta)
		State.DYING:
			_process_dying(delta)


func _process_dormant() -> void:
	if not is_instance_valid(_player_ref) or not _player_ref.is_alive:
		return
	var px := _player_ref.global_position.x
	var should_wake := px >= wake_trigger_x if wake_when_player_past_x else px <= wake_trigger_x
	if should_wake:
		visible = true
		modulate = Color(1, 1, 1, 0.2)
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 1.0, 0.16)
		facing_direction = 1 if _player_ref.global_position.x >= global_position.x else -1
		current_state = State.APPROACH
		_update_facing()


func _process_patrol(delta: float) -> void:
	position.x += float(facing_direction) * patrol_speed * delta
	if position.x <= patrol_min_x:
		position.x = patrol_min_x
		facing_direction = 1
	elif position.x >= patrol_max_x:
		position.x = patrol_max_x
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
	var dy := absf(_player_ref.global_position.y - global_position.y)
	if absf(dx) > detect_range * 1.45 or dy > 84.0:
		current_state = State.PATROL
		return

	facing_direction = 1 if dx >= 0.0 else -1
	_update_facing()

	if absf(dx) <= attack_range and dy <= 34.0:
		_enter_windup()
		return

	var next_x := position.x + float(facing_direction) * chase_speed * delta
	position.x = clampf(next_x, patrol_min_x, patrol_max_x)
	if absf(next_x - position.x) > 0.01:
		# Reached chamber edge — stand ready on guard instead of stepping off ledges
		_set_sprite_texture(TEX_IDLE)
	else:
		_advance_walk_anim(delta, chase_speed)


func _enter_windup() -> void:
	current_state = State.WINDUP
	_state_timer = windup_duration
	_attack_dealt_this_swing = false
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
	if _attack_dealt_this_swing or not is_instance_valid(_player_ref) or not _player_ref.is_alive:
		return
	var delta_vec := _player_ref.global_position - global_position
	var forward := delta_vec.x * float(facing_direction)
	if forward >= -8.0 and forward <= attack_reach_x and absf(delta_vec.y) <= 34.0:
		_attack_dealt_this_swing = true
		if _player_ref.try_deflect_incoming_attack(self):
			return
		_player_ref.die("Slain by Castle Blade Soldier")


func _process_recover(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_IDLE)
	if _state_timer <= 0.0:
		if _can_engage_player():
			current_state = State.APPROACH
		else:
			current_state = State.PATROL


func _process_hit_stun(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_HIT)
	if _state_timer <= 0.0:
		modulate = Color.WHITE
		current_state = State.APPROACH if _can_engage_player() else State.PATROL


func _process_staggered(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_HIT)
	modulate = Color(0.85, 0.92, 1.0, 1.0)
	if _state_timer <= 0.0:
		modulate = Color.WHITE
		current_state = State.APPROACH if _can_engage_player() else State.PATROL


func _process_dying(delta: float) -> void:
	_state_timer -= delta
	_set_sprite_texture(TEX_DEATH)
	modulate.a = maxf(0.0, _state_timer / 0.36)
	if _state_timer <= 0.0:
		current_state = State.DEAD
		visible = false
		_set_physics_active(false)


func take_blade_hit(knock_dir: int = 1) -> void:
	if not is_enemy_alive():
		return
	current_health -= 1
	position.x = clampf(position.x + float(knock_dir) * 14.0, patrol_min_x, patrol_max_x)
	if AudioManager:
		AudioManager.play_sfx("enemy_hit" if current_health > 0 else "enemy_kill")
	if current_health <= 0:
		current_state = State.DYING
		_state_timer = 0.36
		modulate = Color.WHITE
		_set_sprite_texture(TEX_DEATH)
		enemy_defeated.emit(self)
	else:
		current_state = State.HIT_STUN
		_state_timer = 0.24
		modulate = Color(1.0, 0.85, 0.85, 1.0)
		_set_sprite_texture(TEX_HIT)


func on_parried(deflect_dir: int = 1) -> void:
	if not is_enemy_alive():
		return
	_attack_dealt_this_swing = true
	position.x = clampf(position.x + float(deflect_dir) * 20.0, patrol_min_x, patrol_max_x)
	current_state = State.STAGGERED
	_state_timer = 0.85
	_set_sprite_texture(TEX_HIT)


func _can_engage_player() -> bool:
	if not is_instance_valid(_player_ref) or not _player_ref.is_alive:
		return false
	var dx := absf(_player_ref.global_position.x - global_position.x)
	var dy := absf(_player_ref.global_position.y - global_position.y)
	return dx <= detect_range and dy <= 64.0


func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction < 0)
		if sprite.texture:
			_set_sprite_texture(sprite.texture)


func _advance_walk_anim(delta: float, speed: float) -> void:
	_walk_anim_timer += delta * (speed / 70.0) * 6.0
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
