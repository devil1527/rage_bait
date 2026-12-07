class_name NinjaEnemyPatrol
extends NinjaEnemyBase

## Ordinary Patrol Shinobi archetype for Ninja Nightmare.
## Patrols bounded rooftop spans with ledge-check turnaround so it stays on rooftops.

@export var patrol_speed: float = 72.0
@export var patrol_distance: float = 96.0

var _anim_timer: float = 0.0
var _run_frame: int = 1
var _tex_idle: Texture2D
var _tex_run1: Texture2D
var _tex_run2: Texture2D

@onready var ledge_check: RayCast2D = get_node_or_null("LedgeCheck")


func _ready() -> void:
	super._ready()
	_tex_idle = load("res://assets/sprites/nn_enemy_patrol_idle.png")
	_tex_run1 = load("res://assets/sprites/nn_enemy_patrol_run_1.png")
	_tex_run2 = load("res://assets/sprites/nn_enemy_patrol_run_2.png")


func _update_facing() -> void:
	super._update_facing()
	if ledge_check:
		ledge_check.position.x = 12.0 * facing_direction


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0

	if patrol_distance <= 0.0:
		velocity.x = 0.0
	else:
		if is_on_floor() and ledge_check and is_instance_valid(ledge_check):
			ledge_check.force_raycast_update()
			if not ledge_check.is_colliding():
				facing_direction = -facing_direction
				_update_facing()

		var offset: float = global_position.x - _origin_x
		if facing_direction > 0 and offset >= patrol_distance:
			facing_direction = -1
			_update_facing()
		elif facing_direction < 0 and offset <= -patrol_distance:
			facing_direction = 1
			_update_facing()

		if is_on_wall():
			facing_direction = -facing_direction
			_update_facing()

		velocity.x = facing_direction * patrol_speed

	move_and_slide()
	_update_anim(delta)


func _update_anim(delta: float) -> void:
	if not sprite:
		return
	if absf(velocity.x) > 10.0:
		_anim_timer += delta
		if _anim_timer >= 0.16:
			_anim_timer = 0.0
			_run_frame = 2 if _run_frame == 1 else 1
		var tex := _tex_run2 if _run_frame == 2 else _tex_run1
		if tex:
			sprite.texture = tex
	elif _tex_idle:
		sprite.texture = _tex_idle
