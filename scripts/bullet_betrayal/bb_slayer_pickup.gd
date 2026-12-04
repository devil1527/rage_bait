class_name BulletBetrayalSlayerPickup
extends Area2D

## Physical Dragon-Slayer 11th Bullet Relic for Bullet Betrayal Stage 20.
## Spawns strictly once after 10/10 mini dragons are slain.
## The player must physically walk/jump into this relic to load the single Slayer shot.

signal collected(pickup_node: Node)

@export var bob_amplitude: float = 4.5
@export var bob_speed: float = 3.2
@export var pickup_lock_seconds: float = 0.22

var is_collected: bool = false
var _collector_lock: bool = false
var _anim_t: float = 0.0
var _sprite_base_y: float = 0.0
var _halo_base_pos: Vector2 = Vector2.ZERO

@onready var sprite: Sprite2D = $Sprite2D
@onready var halo_back: ColorRect = get_node_or_null("HaloBack")
@onready var beacon_pillar: ColorRect = get_node_or_null("BeaconPillar")
@onready var relic_label: Label = get_node_or_null("RelicLabel")
@onready var sparkle_particles: CPUParticles2D = get_node_or_null("SparkleParticles")
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	z_index = 5
	add_to_group("slayer_pickups")
	collision_layer = 32
	collision_mask = 1
	monitoring = true
	monitorable = true

	if sprite:
		_sprite_base_y = sprite.position.y
	if halo_back:
		_halo_base_pos = halo_back.position

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	if is_collected:
		return
	_anim_t += delta
	var bob: float = sin(_anim_t * bob_speed) * bob_amplitude
	var pulse: float = 0.5 + 0.5 * sin(_anim_t * 6.5)

	if sprite:
		sprite.position.y = _sprite_base_y + bob
	if halo_back:
		halo_back.position = _halo_base_pos + Vector2(0.0, bob)
		halo_back.color = Color(0.24, 0.92 + 0.08 * pulse, 1.0, 0.24 + 0.24 * pulse)
	if beacon_pillar:
		beacon_pillar.color = Color(0.28, 0.94, 1.0, 0.12 + 0.14 * pulse)
	if relic_label:
		relic_label.modulate = Color(0.68 + 0.32 * pulse, 1.0, 1.0, 1.0)

func _on_body_entered(body: Node2D) -> void:
	collect_for_player(body)

func _on_area_entered(area: Area2D) -> void:
	if not area:
		return
	if area.is_in_group("player_hurtbox"):
		collect_for_player(area.get_parent())

func collect_for_player(player_node: Node) -> bool:
	if is_collected or _collector_lock or not player_node:
		return false
	if not (player_node is BulletBetrayalPlayer or player_node.is_in_group("player")):
		return false
	if "is_alive" in player_node and not bool(player_node.is_alive):
		return false
	# Option A safety: never grant a second Slayer bullet if one is already chambered
	if "special_ammo" in player_node and int(player_node.special_ammo) >= 1:
		return false

	is_collected = true
	_collector_lock = true
	remove_from_group("slayer_pickups")
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)

	if player_node.has_method("grant_special_ammo"):
		player_node.grant_special_ammo(1, pickup_lock_seconds)

	if AudioManager:
		AudioManager.play_sfx("unlock")
	if sparkle_particles:
		sparkle_particles.emitting = false

	collected.emit(self)

	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.45, 1.45), 0.14)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.14)
	tw.tween_callback(queue_free)
	return true
