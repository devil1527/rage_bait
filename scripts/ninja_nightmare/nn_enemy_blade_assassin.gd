class_name NinjaEnemyBladeAssassin
extends NinjaEnemyBase

## World 3 Blade Assassin archetype for Ninja Nightmare (Stage 11: Blade Assassins).
## Armored dual-blade ninja with a crisp 7-state melee rush machine:
## PATROL -> DETECT -> PREPARE -> RUSH -> ATTACK -> RECOVER -> RETURN.
## Stays strictly contained within assigned fortress platforms (zero cliff falls,
## zero teleportation), telegraphs rushes cleanly before lunging, activates a
## tight matching dual-blade SlashHitbox strictly during ATTACK, and dies in
## 1 accurately placed player Shuriken hit.

enum AssassinState {
	PATROL = 0,
	DETECT = 1,
	PREPARE = 2,
	RUSH = 3,
	ATTACK = 4,
	RECOVER = 5,
	RETURN = 6,
}

@export var patrol_speed: float = 92.0
@export var return_speed: float = 115.0
@export var rush_speed: float = 305.0
@export var patrol_distance: float = 86.0
@export var detect_duration: float = 0.22
@export var prepare_duration: float = 0.50
@export var max_rush_duration: float = 0.72
@export var attack_reach: float = 50.0
@export var attack_duration: float = 0.24
@export var recover_duration: float = 0.62
@export var post_attack_cooldown: float = 1.05
@export var turn_pause_duration: float = 0.16
@export var attack_lunge_speed: float = 0.0
@export var attack_lunge_duration: float = 0.10
@export var chain_reengage: bool = false
@export var peace_timer_override: float = -1.0
@export var partner_path: NodePath = NodePath("")
@export var stagger_delay: float = 0.0
@export var max_partner_alert_dy: float = 135.0

var current_state: AssassinState = AssassinState.PATROL
var coordinated_alert_count: int = 0
var reengage_count: int = 0

var _state_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _turn_pause_timer: float = 0.0
var _attack_lunge_timer: float = 0.0
var _partner_notify_cooldown: float = 0.0
var _coordinated_from_partner: bool = false
var _anim_timer: float = 0.0
var _run_frame: int = 1
var _rush_dir: int = -1
var _charge_line: Line2D = null

var _tex_idle: Texture2D
var _tex_run1: Texture2D
var _tex_run2: Texture2D
var _tex_prepare: Texture2D
var _tex_rush: Texture2D
var _tex_attack: Texture2D

@onready var slash_hitbox: Area2D = get_node_or_null("SlashHitbox")
@onready var slash_col: CollisionShape2D = get_node_or_null("SlashHitbox/CollisionShape2D")


func _ready() -> void:
	throw_enabled = false
	jump_enabled = false
	allow_diagonal_aim = false
	allow_airborne_throw = false
	detection_range = 290.0 if not use_custom_combat_stats else detection_range
	vertical_aggro_tolerance = 68.0 if not use_custom_combat_stats else vertical_aggro_tolerance
	super._ready()
	if peace_timer_override >= 0.0:
		_peace_timer = peace_timer_override

	_tex_idle = load("res://assets/sprites/nn_blade_assassin_idle.png")
	_tex_run1 = load("res://assets/sprites/nn_blade_assassin_run_1.png")
	_tex_run2 = load("res://assets/sprites/nn_blade_assassin_run_2.png")
	_tex_prepare = load("res://assets/sprites/nn_blade_assassin_prepare.png")
	_tex_rush = load("res://assets/sprites/nn_blade_assassin_rush.png")
	_tex_attack = load("res://assets/sprites/nn_blade_assassin_attack.png")

	_ensure_charge_line()
	_set_slash_active(false)
	_enter_patrol()
	_update_facing()


func _ensure_charge_line() -> void:
	if _charge_line and is_instance_valid(_charge_line):
		return
	var ln := Line2D.new()
	ln.name = "ChargeTelegraph"
	ln.z_index = 4
	ln.width = 2.6
	ln.visible = false
	ln.default_color = Color(1.0, 0.24, 0.34, 0.92)
	add_child(ln)
	_charge_line = ln


func _update_facing() -> void:
	super._update_facing()
	if slash_hitbox:
		slash_hitbox.position.x = 22.0 * float(facing_direction)


func _set_slash_active(active: bool) -> void:
	if slash_hitbox:
		slash_hitbox.position.x = 22.0 * float(facing_direction)
		slash_hitbox.collision_layer = 4 if active else 0
		slash_hitbox.set_deferred("monitoring", active)
		slash_hitbox.set_deferred("monitorable", active)
	if slash_col:
		slash_col.set_deferred("disabled", not active)


func _hide_telegraph() -> void:
	if _charge_line and is_instance_valid(_charge_line):
		_charge_line.visible = false
	if alert_icon:
		alert_icon.visible = false


func _enter_patrol() -> void:
	current_state = AssassinState.PATROL
	_state_timer = 0.0
	_set_slash_active(false)
	_hide_telegraph()
	if sprite and _tex_idle:
		sprite.texture = _tex_idle


func _enter_detect(player: Node2D) -> void:
	current_state = AssassinState.DETECT
	_state_timer = detect_duration
	velocity.x = 0.0
	_set_slash_active(false)
	if player and is_instance_valid(player):
		facing_direction = 1 if player.global_position.x >= global_position.x else -1
		_update_facing()
	if alert_icon:
		alert_icon.text = "!"
		alert_icon.add_theme_color_override("font_color", Color(1.0, 0.36, 0.44, 1.0))
		alert_icon.visible = true
	if sprite and _tex_idle:
		sprite.texture = _tex_idle


func _enter_prepare(player: Node2D) -> void:
	current_state = AssassinState.PREPARE
	_state_timer = prepare_duration
	velocity.x = 0.0
	if player and is_instance_valid(player):
		facing_direction = 1 if player.global_position.x >= global_position.x else -1
		_update_facing()
	_rush_dir = facing_direction
	_ensure_charge_line()
	if _charge_line:
		var fx := float(_rush_dir)
		_charge_line.points = PackedVector2Array([
			Vector2(14.0 * fx, 3.0),
			Vector2(56.0 * fx, 3.0),
			Vector2(47.0 * fx, -4.0),
			Vector2(56.0 * fx, 3.0),
			Vector2(47.0 * fx, 10.0),
		])
		_charge_line.default_color = Color(1.0, 0.24, 0.34, 0.94)
		_charge_line.visible = true
	if alert_icon:
		alert_icon.text = "!"
		alert_icon.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32, 1.0))
		alert_icon.visible = true
	if sprite and _tex_prepare:
		sprite.texture = _tex_prepare
	if not _coordinated_from_partner:
		_notify_partner(player)
	_coordinated_from_partner = false


func _has_clear_alert_sightline(target: Node2D) -> bool:
	if not target or not is_instance_valid(target):
		return false
	var space := get_world_2d().direct_space_state if get_world_2d() else null
	if not space:
		return true
	var q := PhysicsRayQueryParameters2D.create(
		global_position + Vector2(0.0, -4.0),
		target.global_position + Vector2(0.0, -4.0),
		2
	)
	return space.intersect_ray(q).is_empty()


func _notify_partner(player: Node2D) -> void:
	if partner_path.is_empty() or _partner_notify_cooldown > 0.0 or not player or not is_instance_valid(player):
		return
	var partner := get_node_or_null(partner_path) as NinjaEnemyBladeAssassin
	if not partner or not is_instance_valid(partner) or partner == self or partner.is_dead:
		return
	if absf(partner.global_position.y - global_position.y) > max_partner_alert_dy:
		return
	if not partner._has_clear_alert_sightline(player):
		return
	_partner_notify_cooldown = 1.25
	partner.trigger_coordinated_alert(player, stagger_delay)


func trigger_coordinated_alert(player: Node2D, delay_sec: float) -> void:
	## Staggered partner alert: faces player with clear warning before preparing its rush.
	if is_dead or not player or not is_instance_valid(player):
		return
	if current_state != AssassinState.PATROL and current_state != AssassinState.RETURN:
		return
	if _attack_cooldown_timer > 0.0:
		return
	if absf(player.global_position.y - global_position.y) > vertical_aggro_tolerance:
		return
	if not _has_clear_alert_sightline(player):
		return
	_peace_timer = 0.0
	_coordinated_from_partner = true
	coordinated_alert_count += 1
	_enter_detect(player)
	_state_timer = maxf(detect_duration, delay_sec)


func _enter_rush() -> void:
	current_state = AssassinState.RUSH
	_state_timer = max_rush_duration
	facing_direction = _rush_dir
	_update_facing()
	_hide_telegraph()
	_set_slash_active(false)
	if sprite and _tex_rush:
		sprite.texture = _tex_rush


func _enter_attack() -> void:
	current_state = AssassinState.ATTACK
	_state_timer = attack_duration
	_attack_lunge_timer = attack_lunge_duration if attack_lunge_speed > 0.0 else 0.0
	velocity.x = 0.0
	_hide_telegraph()
	_set_slash_active(true)
	if sprite and _tex_attack:
		sprite.texture = _tex_attack
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")


func _enter_recover() -> void:
	current_state = AssassinState.RECOVER
	_state_timer = recover_duration
	_attack_cooldown_timer = post_attack_cooldown
	velocity.x = 0.0
	_set_slash_active(false)
	_hide_telegraph()
	if sprite and _tex_idle:
		sprite.texture = _tex_idle


func _enter_return() -> void:
	current_state = AssassinState.RETURN
	_state_timer = 1.6
	_set_slash_active(false)
	_hide_telegraph()


func take_hit(damage: int = 1) -> void:
	if is_dead:
		return
	_set_slash_active(false)
	_hide_telegraph()
	super.take_hit(damage)


func _on_alive_respawn_reset() -> void:
	_attack_cooldown_timer = 0.85
	_turn_pause_timer = 0.0
	_attack_lunge_timer = 0.0
	_partner_notify_cooldown = 0.0
	_coordinated_from_partner = false
	velocity.x = 0.0
	_enter_patrol()
	_update_facing()


func _on_full_run_reset() -> void:
	coordinated_alert_count = 0
	reengage_count = 0
	_on_alive_respawn_reset()
	if peace_timer_override >= 0.0:
		_peace_timer = peace_timer_override


func get_patrol_bounds_x() -> Vector2:
	return Vector2(_patrol_center_x - patrol_distance, _patrol_center_x + patrol_distance)


func _player_in_detect_range(player: Node2D, ignore_cooldown: bool = false) -> bool:
	if not player or not is_instance_valid(player) or _peace_timer > 0.0:
		return false
	if not ignore_cooldown and _attack_cooldown_timer > 0.0:
		return false
	var dx := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)
	return dx <= detection_range and dy <= vertical_aggro_tolerance


func _can_move_dir_safely(dir: int) -> bool:
	if dir == 0:
		return false
	if ledge_check and is_instance_valid(ledge_check):
		var old_x := ledge_check.position.x
		ledge_check.position.x = 14.0 * float(dir)
		ledge_check.force_raycast_update()
		var ok := ledge_check.is_colliding()
		ledge_check.position.x = old_x
		if not ok:
			return false
	return _can_step_in_direction(dir)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var on_floor_now := _tick_shared_timers(delta)
	_state_timer = maxf(0.0, _state_timer - delta)
	_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	_turn_pause_timer = maxf(0.0, _turn_pause_timer - delta)
	_partner_notify_cooldown = maxf(0.0, _partner_notify_cooldown - delta)

	var player := _get_active_player()

	match current_state:
		AssassinState.PATROL:
			if on_floor_now and _player_in_detect_range(player):
				_enter_detect(player)
			elif _turn_pause_timer > 0.0:
				velocity.x = 0.0
			else:
				_step_patrol(on_floor_now, patrol_speed)
			_update_move_anim(delta)

		AssassinState.DETECT:
			velocity.x = 0.0
			if not player or not is_instance_valid(player):
				_enter_patrol()
			else:
				facing_direction = 1 if player.global_position.x >= global_position.x else -1
				_update_facing()
				if _state_timer <= 0.0:
					_enter_prepare(player)

		AssassinState.PREPARE:
			velocity.x = 0.0
			if _charge_line and _charge_line.visible:
				_charge_line.default_color.a = 0.55 + 0.42 * absf(sin(_state_timer * 24.0))
			if _state_timer <= 0.0:
				_enter_rush()

		AssassinState.RUSH:
			if on_floor_now:
				var hit_edge := (not _can_move_dir_safely(_rush_dir)) or is_on_wall()
				var dist_to_player := INF
				var dy_player := INF
				if player and is_instance_valid(player):
					dist_to_player = absf(player.global_position.x - global_position.x)
					dy_player = absf(player.global_position.y - global_position.y)
				if dist_to_player <= attack_reach and dy_player <= 46.0:
					_enter_attack()
				elif hit_edge or _state_timer <= 0.0:
					velocity.x = 0.0
					if dist_to_player <= attack_reach + 16.0 and dy_player <= 52.0:
						_enter_attack()
					else:
						_enter_recover()
				else:
					velocity.x = float(_rush_dir) * rush_speed
			else:
				velocity.x = 0.0
			if sprite and _tex_rush:
				sprite.texture = _tex_rush

		AssassinState.ATTACK:
			if _attack_lunge_timer > 0.0 and on_floor_now and _can_move_dir_safely(_rush_dir) and not is_on_wall():
				_attack_lunge_timer = maxf(0.0, _attack_lunge_timer - delta)
				var lunge_frac := _attack_lunge_timer / maxf(0.01, attack_lunge_duration)
				velocity.x = float(_rush_dir) * attack_lunge_speed * lunge_frac
			else:
				_attack_lunge_timer = 0.0
				velocity.x = 0.0
			if _state_timer <= 0.0:
				_enter_recover()

		AssassinState.RECOVER:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				if chain_reengage and on_floor_now and _player_in_detect_range(player, true) and _has_clear_alert_sightline(player):
					_attack_cooldown_timer = 0.0
					reengage_count += 1
					_enter_prepare(player)
				elif absf(global_position.x - _patrol_center_x) > 18.0:
					_enter_return()
				else:
					_enter_patrol()

		AssassinState.RETURN:
			var dx := _patrol_center_x - global_position.x
			if absf(dx) <= 14.0 or _state_timer <= 0.0:
				velocity.x = 0.0
				_enter_patrol()
			else:
				var dir := 1 if dx > 0.0 else -1
				if on_floor_now and (not _can_move_dir_safely(dir) or is_on_wall()):
					velocity.x = 0.0
					_enter_patrol()
				else:
					facing_direction = dir
					_update_facing()
					velocity.x = float(dir) * return_speed
					_update_move_anim(delta)
			if on_floor_now and _player_in_detect_range(player) and _attack_cooldown_timer <= 0.0:
				_enter_detect(player)

	_finalize_enemy_movement(delta)


func _step_patrol(on_floor_now: bool, spd: float) -> void:
	if patrol_distance <= 0.0:
		velocity.x = 0.0
		return
	if on_floor_now:
		if not _can_move_dir_safely(facing_direction) or is_on_wall():
			_turn_around(true)
			_turn_pause_timer = turn_pause_duration
			velocity.x = 0.0
			return
		var offset := global_position.x - _patrol_center_x
		if facing_direction > 0 and offset >= patrol_distance:
			_turn_around()
			_turn_pause_timer = turn_pause_duration
			velocity.x = 0.0
			return
		elif facing_direction < 0 and offset <= -patrol_distance:
			_turn_around()
			_turn_pause_timer = turn_pause_duration
			velocity.x = 0.0
			return
	velocity.x = float(facing_direction) * spd


func _update_move_anim(delta: float) -> void:
	if not sprite:
		return
	if absf(velocity.x) > 10.0:
		_anim_timer += delta
		if _anim_timer >= 0.12:
			_anim_timer = 0.0
			_run_frame = 2 if _run_frame == 1 else 1
		var tex := _tex_run2 if _run_frame == 2 else _tex_run1
		if tex:
			sprite.texture = tex
	elif _tex_idle:
		sprite.texture = _tex_idle
