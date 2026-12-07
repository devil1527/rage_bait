class_name NinjaEnemyAmbusher
extends NinjaEnemyBase

## Shadow Ambusher ("Broken Rooftops" cover enemy) for Ninja Nightmare Stage 2.
## Stations safely behind its assigned parapet/cover wall without jumping between rooftops.
## Cycles cleanly through four clear states:
##   1. HIDDEN    - Crouches behind cover; face & torso completely protected from shurikens.
##   2. PEEKING   - Rises slowly above cover, exposing face hitbox and showing attack cue.
##   3. ATTACKING - Holds exposed face window while throwing a fair crimson shuriken.
##   4. DUCKING   - Drops back down behind cover, restoring full protection before repeating.

signal state_changed(new_state: int)

enum AmbusherState {
	HIDDEN = 0,
	PEEKING = 1,
	ATTACKING = 2,
	DUCKING = 3,
}

@export var initial_hidden_delay: float = 0.75
@export var hidden_duration: float = 1.45
@export var hidden_duration_jitter: float = 0.0
@export var peek_duration: float = 0.95
@export var peek_duration_jitter: float = 0.0
@export var attack_duration: float = 0.85
@export var duck_duration: float = 0.26
@export var throw_release_delay: float = 0.16
@export var rise_transition_time: float = 0.28
@export var telegraph_lead_time: float = 0.36
@export var elevated_aim_enabled: bool = false
@export var standby_aggro_when_out_of_range: bool = false

var current_state: AmbusherState = AmbusherState.HIDDEN
var peek_progress: float = 0.0
var last_hidden_wait: float = 0.0
var last_peek_duration: float = 0.95

var _state_timer: float = 0.0
var _active_peek_duration: float = 0.95
var _attack_has_fired: bool = false
var _hidden_hint_pulse: float = 0.0
var _has_engaged_once: bool = false

var _tex_hidden: Texture2D
var _tex_peek: Texture2D
var _tex_attack: Texture2D
var _tex_duck: Texture2D

@onready var face_hurtbox: Area2D = $FaceHurtbox
@onready var face_col: CollisionShape2D = $FaceHurtbox/CollisionShape2D
@onready var protected_body: Area2D = $ProtectedBody
@onready var protected_col: CollisionShape2D = $ProtectedBody/CollisionShape2D
@onready var cover_hint: Label = get_node_or_null("CoverHint")


func _ready() -> void:
	jump_enabled = false
	throw_enabled = false
	allow_airborne_throw = false
	allow_diagonal_aim = elevated_aim_enabled
	if max_diagonal_deg == 34.0:
		max_diagonal_deg = 24.0
	if shuriken_speed == 240.0:
		shuriken_speed = 228.0
	if detection_range == 360.0:
		detection_range = 340.0
	if vertical_aggro_tolerance == 145.0:
		vertical_aggro_tolerance = 128.0
	super._ready()

	_tex_hidden = load("res://assets/sprites/nn_enemy_ambusher_hidden.png")
	_tex_peek = load("res://assets/sprites/nn_enemy_ambusher_peek.png")
	_tex_attack = load("res://assets/sprites/nn_enemy_ambusher_attack.png")
	_tex_duck = load("res://assets/sprites/nn_enemy_ambusher_duck.png")

	_enter_hidden_state(initial_hidden_delay)


func _reset_shared_ai_state(peace_seconds: float) -> void:
	super._reset_shared_ai_state(peace_seconds)
	jump_enabled = false
	_has_engaged_once = false
	_attack_has_fired = false
	_hidden_hint_pulse = 0.0
	_enter_hidden_state(maxf(initial_hidden_delay, peace_seconds))


func _on_alive_respawn_reset() -> void:
	_enter_hidden_state(maxf(initial_hidden_delay, 1.05))


func _on_full_run_reset() -> void:
	if protected_body:
		protected_body.collision_layer = _base_hurt_layer
		protected_body.collision_mask = _base_hurt_mask
	if protected_col:
		protected_col.set_deferred("disabled", false)
	_enter_hidden_state(initial_hidden_delay)


func get_state_name() -> String:
	match current_state:
		AmbusherState.HIDDEN:
			return "HIDDEN"
		AmbusherState.PEEKING:
			return "PEEKING"
		AmbusherState.ATTACKING:
			return "ATTACKING"
		AmbusherState.DUCKING:
			return "DUCKING"
	return "HIDDEN"


func is_face_vulnerable() -> bool:
	if is_dead:
		return false
	if current_state == AmbusherState.ATTACKING:
		return true
	if current_state == AmbusherState.PEEKING and peek_progress >= 0.50:
		return true
	return false


func try_receive_shuriken_hit(damage: int = 1, hit_part: Node = null) -> int:
	## Only an exposed face hit during PEEKING/ATTACKING kills the Ambusher.
	## Hits while hidden or against the protected lower body are blocked (0 damage).
	if is_dead:
		return -1
	if hit_part == face_hurtbox and is_face_vulnerable():
		take_hit(damage)
		return 1
	if hit_part == protected_body or hit_part == self:
		_flash_protected_armor()
		return 0
	return -1


func take_hit(damage: int = 1) -> void:
	super.take_hit(damage)
	if is_dead:
		_set_face_vulnerable(false, true)
		if protected_body:
			protected_body.collision_layer = 0
			protected_body.collision_mask = 0
		if protected_col:
			protected_col.set_deferred("disabled", true)
		if cover_hint:
			cover_hint.visible = false


func _flash_protected_armor() -> void:
	if AudioManager:
		AudioManager.play_sfx("dry_fire")
	if sprite:
		sprite.modulate = Color(0.68, 0.85, 1.0, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.12)


func _get_throw_origin() -> Vector2:
	# Fires from exposed head/hand level cleanly above the 24px cover parapet
	return global_position + Vector2(0.0, -15.5)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_tick_shared_timers(delta)
	velocity.x = 0.0
	move_and_slide()

	var player := _get_active_player()
	var player_in_zone := false
	if player:
		var diff := player.global_position - global_position
		player_in_zone = absf(diff.x) <= detection_range and absf(diff.y) <= vertical_aggro_tolerance
		if player_in_zone and current_state == AmbusherState.HIDDEN:
			var desired := 1 if diff.x >= 0.0 else -1
			if desired != facing_direction:
				facing_direction = desired
				_update_facing()

	_step_state_machine(delta, player, player_in_zone)


func _step_state_machine(delta: float, player: Node2D, player_in_zone: bool) -> void:
	match current_state:
		AmbusherState.HIDDEN:
			_hidden_hint_pulse += delta * 3.6
			if cover_hint:
				cover_hint.visible = true
				cover_hint.modulate.a = 0.45 + 0.42 * sin(_hidden_hint_pulse)
			if not player_in_zone and not standby_aggro_when_out_of_range:
				return
			_has_engaged_once = true
			if _peace_timer > 0.0:
				return
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_peeking_state()

		AmbusherState.PEEKING:
			_state_timer += delta
			var rise_t := maxf(0.05, rise_transition_time)
			peek_progress = clampf(_state_timer / rise_t, 0.0, 1.0)
			if sprite:
				sprite.position.y = lerpf(8.0, -3.0, peek_progress)
			_sync_face_hurtbox_position()
			_set_face_vulnerable(peek_progress >= 0.50)

			var time_left := _active_peek_duration - _state_timer
			if alert_icon:
				alert_icon.visible = (time_left <= telegraph_lead_time)
				alert_icon.position.y = sprite.position.y - 26.0 if sprite else -29.0

			if _state_timer >= _active_peek_duration:
				_enter_attacking_state(player)

		AmbusherState.ATTACKING:
			_state_timer += delta
			peek_progress = 1.0
			if sprite:
				sprite.position.y = -3.0
			_sync_face_hurtbox_position()
			_set_face_vulnerable(true)

			if not _attack_has_fired and _state_timer >= throw_release_delay:
				_attack_has_fired = true
				if alert_icon:
					alert_icon.visible = false
				if player and is_instance_valid(player) and player.get("is_alive") == true:
					var aim_dir := _compute_ambusher_aim_direction(player)
					_fire_enemy_shuriken(aim_dir)
				else:
					_fire_enemy_shuriken(Vector2(float(facing_direction), 0.0))

			if _state_timer >= attack_duration:
				_enter_ducking_state()

		AmbusherState.DUCKING:
			_state_timer += delta
			var duck_t := maxf(0.05, duck_duration)
			var frac := clampf(_state_timer / duck_t, 0.0, 1.0)
			peek_progress = 1.0 - frac
			if sprite:
				sprite.position.y = lerpf(-3.0, 7.0, frac)
			_sync_face_hurtbox_position()
			# Protect face as soon as head drops back down behind cover rim
			_set_face_vulnerable(peek_progress >= 0.55)
			if frac >= 1.0:
				var next_wait := hidden_duration
				if hidden_duration_jitter > 0.0:
					next_wait = maxf(0.45, hidden_duration + randf_range(-hidden_duration_jitter, hidden_duration_jitter))
				_enter_hidden_state(next_wait)


func _compute_ambusher_aim_direction(player: Node2D) -> Vector2:
	var origin := _get_throw_origin()
	var diff := player.global_position - origin
	var horiz_dir := 1.0 if diff.x >= 0.0 else -1.0
	if not elevated_aim_enabled or absf(diff.x) < 36.0:
		return Vector2(horiz_dir, 0.0)
	# Aim fairly across cover parapet without dipping steeply into the parapet coping
	var max_down := deg_to_rad(max_diagonal_deg)
	var raw_ang := clampf(atan2(diff.y, absf(diff.x)), -0.10, max_down)
	var candidate := Vector2(cos(raw_ang) * horiz_dir, sin(raw_ang)).normalized()
	if _has_clear_throw_corridor(candidate):
		return candidate
	return Vector2(horiz_dir, 0.0)


func _enter_hidden_state(wait_seconds: float) -> void:
	current_state = AmbusherState.HIDDEN
	peek_progress = 0.0
	last_hidden_wait = maxf(0.1, wait_seconds)
	_state_timer = last_hidden_wait
	_attack_has_fired = false
	_set_face_vulnerable(false)
	if sprite:
		if _tex_hidden:
			sprite.texture = _tex_hidden
		sprite.position.y = -3.0
	if alert_icon:
		alert_icon.visible = false
	if cover_hint:
		cover_hint.visible = not is_dead
	state_changed.emit(current_state)


func _enter_peeking_state() -> void:
	current_state = AmbusherState.PEEKING
	peek_progress = 0.0
	_state_timer = 0.0
	var p_dur := peek_duration
	if peek_duration_jitter > 0.0:
		p_dur = maxf(0.40, peek_duration + randf_range(-peek_duration_jitter, peek_duration_jitter))
	_active_peek_duration = p_dur
	last_peek_duration = p_dur
	_attack_has_fired = false
	_set_face_vulnerable(false)
	if sprite:
		if _tex_peek:
			sprite.texture = _tex_peek
		sprite.position.y = 8.0
	if cover_hint:
		cover_hint.visible = false
	if alert_icon:
		alert_icon.visible = false
	state_changed.emit(current_state)


func _enter_attacking_state(player: Node2D) -> void:
	current_state = AmbusherState.ATTACKING
	peek_progress = 1.0
	_state_timer = 0.0
	_attack_has_fired = false
	if player and is_instance_valid(player):
		var desired := 1 if player.global_position.x >= global_position.x else -1
		if desired != facing_direction:
			facing_direction = desired
			_update_facing()
	if sprite:
		if _tex_attack:
			sprite.texture = _tex_attack
		sprite.position.y = -3.0
	_sync_face_hurtbox_position()
	_set_face_vulnerable(true)
	if alert_icon:
		alert_icon.visible = true
		alert_icon.position.y = -29.0
	state_changed.emit(current_state)


func _enter_ducking_state() -> void:
	current_state = AmbusherState.DUCKING
	_state_timer = 0.0
	if sprite and _tex_duck:
		sprite.texture = _tex_duck
	if alert_icon:
		alert_icon.visible = false
	state_changed.emit(current_state)


func _set_face_vulnerable(active: bool, deferred: bool = false) -> void:
	var allow := active and not is_dead
	if face_hurtbox:
		face_hurtbox.collision_layer = _base_hurt_layer if allow else 0
		if deferred:
			face_hurtbox.set_deferred("monitoring", allow)
			face_hurtbox.set_deferred("monitorable", allow)
		else:
			face_hurtbox.monitoring = allow
			face_hurtbox.monitorable = allow
	if face_col:
		if deferred:
			face_col.set_deferred("disabled", not allow)
		else:
			face_col.disabled = not allow


func _sync_face_hurtbox_position() -> void:
	if not face_hurtbox:
		return
	var sprite_y := sprite.position.y if sprite else -3.0
	face_hurtbox.position = Vector2(0.0, sprite_y - 12.5)


func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction < 0)
	if muzzle_pos:
		muzzle_pos.position = Vector2(18.0 * facing_direction, -15.5)
	if ledge_check:
		ledge_check.position.x = 14.0 * facing_direction


# Expose instant synchronous step helper for unit tests alongside real physics stepping
func advance_state_for_test(target_state: AmbusherState, player: Node2D = null) -> void:
	match target_state:
		AmbusherState.HIDDEN:
			_enter_hidden_state(hidden_duration)
		AmbusherState.PEEKING:
			_enter_peeking_state()
			peek_progress = 1.0
			_state_timer = rise_transition_time + 0.08
			if sprite:
				sprite.position.y = -3.0
			_sync_face_hurtbox_position()
			_set_face_vulnerable(true)
			if face_hurtbox:
				face_hurtbox.monitoring = true
				face_hurtbox.monitorable = true
				face_hurtbox.collision_layer = _base_hurt_layer
			if face_col:
				face_col.disabled = false
		AmbusherState.ATTACKING:
			_enter_attacking_state(player)
			if face_hurtbox:
				face_hurtbox.monitoring = true
				face_hurtbox.monitorable = true
				face_hurtbox.collision_layer = _base_hurt_layer
			if face_col:
				face_col.disabled = false
		AmbusherState.DUCKING:
			_enter_ducking_state()
			_state_timer = duck_duration * 0.65
			peek_progress = 0.25
			_set_face_vulnerable(false)
			if face_hurtbox:
				face_hurtbox.monitoring = false
				face_hurtbox.monitorable = false
				face_hurtbox.collision_layer = 0
			if face_col:
				face_col.disabled = true
