class_name NinjaEnemyThrower
extends NinjaEnemyBase

## Ordinary Ranged Thrower archetype for Ninja Nightmare.
## Watches rooftop lanes, raises a clear windup telegraph before throwing an enemy shuriken,
## and respects fair cooldowns without firing on the first frame.

const ENEMY_SHURIKEN_SCENE: PackedScene = preload("res://scenes/ninja_nightmare/nn_enemy_shuriken.tscn")

@export var throw_cooldown: float = 2.0
@export var windup_duration: float = 0.42
@export var vertical_aggro_tolerance: float = 95.0

var _cooldown_timer: float = 1.1
var _windup_timer: float = 0.0
var _is_winding_up: bool = false

var _tex_idle: Texture2D
var _tex_windup: Texture2D

@onready var muzzle_pos: Marker2D = get_node_or_null("MuzzlePos")


func _ready() -> void:
	super._ready()
	_tex_idle = load("res://assets/sprites/nn_enemy_thrower_idle.png")
	_tex_windup = load("res://assets/sprites/nn_enemy_thrower_windup.png")


func _update_facing() -> void:
	super._update_facing()
	if muzzle_pos:
		muzzle_pos.position.x = 18.0 * facing_direction


func _on_alive_respawn_reset() -> void:
	_is_winding_up = false
	_windup_timer = 0.0
	_cooldown_timer = 1.1
	if sprite and _tex_idle:
		sprite.texture = _tex_idle


func _on_full_run_reset() -> void:
	_on_alive_respawn_reset()


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0
	velocity.x = 0.0
	move_and_slide()

	var player := _get_active_player()
	if not player:
		_cancel_windup()
		return

	var diff: Vector2 = player.global_position - global_position
	var in_range: bool = absf(diff.x) <= detection_range and absf(diff.y) <= vertical_aggro_tolerance
	if not in_range and not _is_winding_up:
		_cooldown_timer = maxf(0.55, _cooldown_timer - delta)
		return

	var target_dir := 1 if diff.x >= 0.0 else -1
	if target_dir != facing_direction:
		facing_direction = target_dir
		_update_facing()

	if _is_winding_up:
		_windup_timer -= delta
		if _windup_timer <= 0.0:
			_fire_shuriken()
	else:
		_cooldown_timer -= delta
		if _cooldown_timer <= 0.0:
			_begin_windup()


func _begin_windup() -> void:
	_is_winding_up = true
	_windup_timer = windup_duration
	if alert_icon:
		alert_icon.visible = true
	if sprite and _tex_windup:
		sprite.texture = _tex_windup


func _cancel_windup() -> void:
	_is_winding_up = false
	_windup_timer = 0.0
	if alert_icon:
		alert_icon.visible = false
	if sprite and _tex_idle:
		sprite.texture = _tex_idle


func _fire_shuriken() -> void:
	_cancel_windup()
	_cooldown_timer = throw_cooldown
	if is_dead or not ENEMY_SHURIKEN_SCENE or not get_parent():
		return
	var proj := ENEMY_SHURIKEN_SCENE.instantiate() as Area2D
	if not proj:
		return
	var spawn_pos: Vector2 = muzzle_pos.global_position if muzzle_pos else global_position + Vector2(18.0 * facing_direction, 0.0)
	get_parent().add_child(proj)
	if proj.has_method("setup"):
		proj.setup(Vector2(facing_direction, 0.0), spawn_pos)
	if AudioManager:
		AudioManager.play_sfx("nn_enemy_shuriken")
