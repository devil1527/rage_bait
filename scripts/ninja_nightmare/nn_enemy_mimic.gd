class_name NinjaEnemyMimic
extends NinjaEnemyBase

## World 2 Bamboo Mimic enemy for Stage 8 (The Living Forest).
## Disguises itself as a lashed bamboo shrine bundle with subtle crimson-seam clues,
## remains protected behind its bamboo shell while DISGUISED / DETECTING / HIDING,
## and cycles deterministically through a clear, learnable state machine:
##   DISGUISED -> DETECTING -> REVEALING -> ATTACKING -> EXPOSED -> HIDING -> REPEAT
## Launches a readable crimson shard projectile during ATTACKING and stays vulnerable
## to a single Shuriken kill during REVEALING, ATTACKING, and EXPOSED (shorter exposed
## window than the Shadow Teleporter so observation and timing are rewarded).

signal state_changed(new_state: int)
signal shell_blocked()

enum MimicState {
	DISGUISED = 0,
	DETECTING = 1,
	REVEALING = 2,
	ATTACKING = 3,
	EXPOSED = 4,
	HIDING = 5,
}

@export var activation_range: float = 190.0
@export var detect_duration: float = 0.34
@export var reveal_duration: float = 0.26
@export var attack_duration: float = 0.22
@export var exposed_duration: float = 1.45
@export var hide_duration: float = 0.28
@export var reactivate_cooldown: float = 0.85
@export var start_delay: float = 0.0

var current_state: MimicState = MimicState.DISGUISED
var _state_timer: float = 0.0
var _reactivate_timer: float = 0.0
var _anim_timer: float = 0.0
var _shell_flash_timer: float = 0.0
var _attack_fired: bool = false

var _tex_disguised: Texture2D
var _tex_detect: Texture2D
var _tex_reveal: Texture2D
var _tex_attack: Texture2D
var _tex_exposed: Texture2D
var _tex_hide: Texture2D

@onready var attack_slash: Polygon2D = get_node_or_null("AttackSlash")


func _ready() -> void:
	gravity = 0.0
	jump_enabled = false
	throw_enabled = false
	allow_airborne_throw = false
	allow_diagonal_aim = false
	collision_mask = 0
	floor_snap_length = 0.0
	if not use_custom_combat_stats:
		shuriken_speed = 260.0
		vertical_aggro_tolerance = 125.0
	super._ready()

	_tex_disguised = load("res://assets/sprites/nn_enemy_mimic_disguised.png")
	_tex_detect = load("res://assets/sprites/nn_enemy_mimic_detect.png")
	_tex_reveal = load("res://assets/sprites/nn_enemy_mimic_reveal.png")
	_tex_attack = load("res://assets/sprites/nn_enemy_mimic_attack.png")
	_tex_exposed = load("res://assets/sprites/nn_enemy_mimic_exposed.png")
	_tex_hide = load("res://assets/sprites/nn_enemy_mimic_hide.png")

	_enter_disguised_state(false)
	_peace_timer = maxf(_peace_timer, 0.70 + maxf(0.0, start_delay))


func _on_alive_respawn_reset() -> void:
	_reactivate_timer = 0.0
	_shell_flash_timer = 0.0
	_attack_fired = false
	_enter_disguised_state(false)
	_peace_timer = maxf(_peace_timer, 1.05 + maxf(0.0, start_delay))


func _on_full_run_reset() -> void:
	_reactivate_timer = 0.0
	_shell_flash_timer = 0.0
	_attack_fired = false
	_enter_disguised_state(false)
	_peace_timer = maxf(_peace_timer, 0.70 + maxf(0.0, start_delay))


func _update_facing() -> void:
	super._update_facing()
	if attack_slash:
		attack_slash.scale.x = 1.0 if facing_direction >= 0 else -1.0
		attack_slash.position.x = 14.0 * float(facing_direction)


func get_mimic_state() -> int:
	return int(current_state)


func get_state_name() -> String:
	match current_state:
		MimicState.DISGUISED:
			return "DISGUISED"
		MimicState.DETECTING:
			return "DETECTING"
		MimicState.REVEALING:
			return "REVEALING"
		MimicState.ATTACKING:
			return "ATTACKING"
		MimicState.EXPOSED:
			return "EXPOSED"
		MimicState.HIDING:
			return "HIDING"
	return "UNKNOWN"


func is_vulnerable_now() -> bool:
	if is_dead:
		return false
	return current_state == MimicState.REVEALING or current_state == MimicState.ATTACKING or current_state == MimicState.EXPOSED


func try_receive_shuriken_hit(damage: int = 1, _hit_part: Node = null) -> int:
	if is_dead:
		return -1
	if not is_vulnerable_now():
		# Protected bamboo shell stops the Shuriken cleanly without killing the Mimic.
		_shell_flash_timer = 0.16
		if sprite:
			sprite.modulate = Color(1.0, 0.86, 0.56, 1.0)
			sprite.scale = Vector2(1.08, 0.94)
		if AudioManager:
			AudioManager.play_sfx("enemy_hit")
		shell_blocked.emit()
		return 0
	return super.try_receive_shuriken_hit(damage, _hit_part)


func take_hit(damage: int = 1) -> void:
	if is_dead or not is_vulnerable_now():
		return
	if attack_slash:
		attack_slash.visible = false
	if sprite:
		sprite.rotation = 0.0
		sprite.scale = Vector2.ONE
	super.take_hit(damage)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_peace_timer = maxf(0.0, _peace_timer - delta)
	_reactivate_timer = maxf(0.0, _reactivate_timer - delta)
	_turn_lock_timer = maxf(0.0, _turn_lock_timer - delta)
	_state_timer = maxf(0.0, _state_timer - delta)
	_anim_timer += delta

	if _shell_flash_timer > 0.0:
		_shell_flash_timer = maxf(0.0, _shell_flash_timer - delta)
		if _shell_flash_timer <= 0.0 and sprite:
			sprite.scale = Vector2.ONE
			sprite.modulate = Color.WHITE

	var player := _get_active_player()

	match current_state:
		MimicState.DISGUISED:
			_step_disguised(player)
		MimicState.DETECTING:
			if sprite:
				sprite.position.x = sin(_anim_timer * 56.0) * 1.4
				sprite.rotation = 0.0
			if _state_timer <= 0.0:
				_enter_revealing_state()
		MimicState.REVEALING:
			if sprite:
				sprite.position = Vector2.ZERO
			if _state_timer <= 0.0:
				_enter_attacking_state()
		MimicState.ATTACKING:
			if not _attack_fired:
				_attack_fired = true
				_fire_mimic_shard()
			if _state_timer <= 0.0:
				_enter_exposed_state()
		MimicState.EXPOSED:
			if sprite and _shell_flash_timer <= 0.0:
				var pulse := 0.92 + 0.08 * sin(_anim_timer * 14.0)
				sprite.modulate = Color(1.0, pulse, pulse * 0.96, 1.0)
			if _state_timer <= 0.0:
				_enter_hiding_state()
		MimicState.HIDING:
			if _state_timer <= 0.0:
				_enter_disguised_state(true)


func _step_disguised(player: Node2D) -> void:
	# Subtle sway + faint crimson shimmer reward observant players without giving it away blatantly.
	if sprite:
		sprite.position = Vector2.ZERO
		sprite.rotation = sin(_anim_timer * 2.3) * 0.032
		if _shell_flash_timer <= 0.0:
			var shimmer := 0.90 + 0.10 * sin(_anim_timer * 3.1)
			sprite.modulate = Color(1.0, shimmer, shimmer * 0.95, 1.0)

	if _peace_timer > 0.0 or _reactivate_timer > 0.0:
		return
	if not player or not is_instance_valid(player):
		return

	var diff := player.global_position - global_position
	if absf(diff.x) <= activation_range and absf(diff.y) <= vertical_aggro_tolerance:
		_face_player(player)
		_enter_detecting_state()


func _face_player(player: Node2D) -> void:
	if not player or not is_instance_valid(player):
		return
	var desired := 1 if (player.global_position.x - global_position.x) >= 0.0 else -1
	if desired != facing_direction:
		facing_direction = desired
		_update_facing()


func _fire_mimic_shard() -> Area2D:
	var aim_dir := Vector2(float(facing_direction), 0.0)
	var proj := _fire_enemy_shuriken(aim_dir)
	if proj and is_instance_valid(proj):
		proj.modulate = Color(1.0, 0.36, 0.48, 1.0)
		proj.scale = Vector2(1.12, 1.12)
	return proj


func _enter_disguised_state(apply_cooldown: bool) -> void:
	current_state = MimicState.DISGUISED
	_state_timer = 0.0
	_attack_fired = false
	if apply_cooldown:
		_reactivate_timer = reactivate_cooldown
	if sprite:
		sprite.position = Vector2.ZERO
		sprite.rotation = 0.0
		sprite.scale = Vector2.ONE
		if _shell_flash_timer <= 0.0:
			sprite.modulate = Color.WHITE
		if _tex_disguised:
			sprite.texture = _tex_disguised
	if attack_slash:
		attack_slash.visible = false
	if alert_icon:
		alert_icon.visible = false
	state_changed.emit(int(current_state))


func _enter_detecting_state() -> void:
	current_state = MimicState.DETECTING
	_state_timer = detect_duration
	_attack_fired = false
	if sprite:
		sprite.rotation = 0.0
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
		if _tex_detect:
			sprite.texture = _tex_detect
	if attack_slash:
		attack_slash.visible = false
	if alert_icon:
		alert_icon.visible = true
	state_changed.emit(int(current_state))


func _enter_revealing_state() -> void:
	current_state = MimicState.REVEALING
	_state_timer = reveal_duration
	if sprite:
		sprite.position = Vector2.ZERO
		sprite.rotation = 0.0
		sprite.scale = Vector2(1.06, 1.04)
		sprite.modulate = Color.WHITE
		if _tex_reveal:
			sprite.texture = _tex_reveal
	if attack_slash:
		attack_slash.visible = false
	if alert_icon:
		alert_icon.visible = true
	state_changed.emit(int(current_state))


func _enter_attacking_state() -> void:
	current_state = MimicState.ATTACKING
	_state_timer = attack_duration
	_attack_fired = false
	if sprite:
		sprite.position = Vector2.ZERO
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
		if _tex_attack:
			sprite.texture = _tex_attack
	if attack_slash:
		attack_slash.visible = true
		attack_slash.scale.x = 1.0 if facing_direction >= 0 else -1.0
		attack_slash.position.x = 14.0 * float(facing_direction)
	if alert_icon:
		alert_icon.visible = true
	state_changed.emit(int(current_state))


func _enter_exposed_state() -> void:
	current_state = MimicState.EXPOSED
	_state_timer = exposed_duration
	if sprite:
		sprite.position = Vector2.ZERO
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
		if _tex_exposed:
			sprite.texture = _tex_exposed
	if attack_slash:
		attack_slash.visible = false
	if alert_icon:
		alert_icon.visible = false
	state_changed.emit(int(current_state))


func _enter_hiding_state() -> void:
	current_state = MimicState.HIDING
	_state_timer = hide_duration
	if sprite:
		sprite.position = Vector2.ZERO
		sprite.rotation = 0.0
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
		if _tex_hide:
			sprite.texture = _tex_hide
	if attack_slash:
		attack_slash.visible = false
	if alert_icon:
		alert_icon.visible = false
	state_changed.emit(int(current_state))
