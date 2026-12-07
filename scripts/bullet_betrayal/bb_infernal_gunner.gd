extends BulletBetrayalEnemySoldier
class_name BulletBetrayalInfernalGunner

## World 4 Obsidian Sentinel ("Infernal Gunner") for Bullet Betrayal (Stage 16).
## Fires a telegraphed 2-round staggered volley per cycle while strictly
## preserving the 1-hit / 1-bullet enemy kill rule.

@export var burst_delay: float = 0.26

var _pending_second_shot: bool = false
var _burst_timer: float = 0.0

func _ready() -> void:
	super._ready()
	_tex_idle = load("res://assets/sprites/bb_infernal_gunner_idle.png")
	_tex_run1 = load("res://assets/sprites/bb_infernal_gunner_run_1.png")
	_tex_run2 = load("res://assets/sprites/bb_infernal_gunner_run_2.png")
	if sprite and _tex_idle:
		sprite.texture = _tex_idle

func _aim_and_fire(player: Node2D, delta: float) -> void:
	if _pending_second_shot:
		_burst_timer -= delta
		if _burst_timer <= 0.0:
			_pending_second_shot = false
			if is_dead or is_dormant:
				return
			if player and "is_alive" in player and not player.is_alive:
				return
			if player:
				_face_player(player)
			_spawn_bullet()
			if sprite:
				sprite.modulate = Color.WHITE
		return

	_shoot_timer -= delta
	if _shoot_timer <= 0.0:
		_shoot_timer = shoot_interval
		_spawn_bullet()
		_pending_second_shot = true
		_burst_timer = maxf(0.12, burst_delay)
		if sprite:
			sprite.modulate = Color(1.45, 0.72, 0.55, 1.0)

func take_hit(damage: int = 1) -> void:
	_pending_second_shot = false
	super.take_hit(damage)

func reset() -> void:
	_pending_second_shot = false
	_burst_timer = 0.0
	super.reset()
	if sprite:
		sprite.modulate = Color.WHITE
