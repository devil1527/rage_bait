class_name BulletBetrayalFireDrake
extends BulletBetrayalEnemySoldier

## World 4 Small Fire-Breathing Dragon ("Fire Drake") for Bullet Betrayal Stage 16.
## Inherits 1-hit bullet vulnerability, group membership ("enemies"), hurtbox layer 16,
## ledge patrol detection, and Concealed ambush hooks from BulletBetrayalEnemySoldier,
## while replacing all firearm shooting with a telegraphed directional fire-breath stream.
## - Never spawns ordinary bullets.
## - Locks facing direction during WINDUP and BREATHING so jumping over it is always fair.
## - Completes WINDUP -> BREATHING -> COOLDOWN deterministically even if player leaves range.
## - Extinguishes breath immediately on 1-bullet death or reset.

signal breath_windup_started
signal breath_started
signal breath_ended

enum BreathState {
	IDLE,
	WINDUP,
	BREATHING,
	COOLDOWN,
}

@export_group("Fire Breath Attack")
@export var windup_duration: float = 0.62
@export var breath_duration: float = 0.72
@export var cooldown_duration: float = 1.40
@export var breath_range: float = 115.0
@export var breath_angle_deg: float = 0.0
@export var initial_facing: int = -1
@export var detection_vertical_range: float = 130.0
@export var is_alpha_matriarch: bool = false

var breath_state: BreathState = BreathState.IDLE
var _breath_timer: float = 0.0
var _cooldown_timer: float = 0.85
var _pulse_time: float = 0.0
var _scroll_x: float = 0.0

var _tex_drake_idle: Texture2D = preload("res://assets/sprites/bb_drake_idle.png")
var _tex_drake_walk1: Texture2D = preload("res://assets/sprites/bb_drake_walk_1.png")
var _tex_drake_walk2: Texture2D = preload("res://assets/sprites/bb_drake_walk_2.png")
var _tex_drake_inhale: Texture2D = preload("res://assets/sprites/bb_drake_inhale.png")
var _tex_drake_breath: Texture2D = preload("res://assets/sprites/bb_drake_breath.png")

@onready var mouth_anchor: Marker2D = $MouthAnchor
@onready var breath_pivot: Node2D = $MouthAnchor/BreathPivot
@onready var warning_jet_line: ColorRect = $MouthAnchor/BreathPivot/WarningJetLine
@onready var breath_sprite: Sprite2D = $MouthAnchor/BreathPivot/BreathSprite
@onready var breath_core: ColorRect = $MouthAnchor/BreathPivot/BreathCore
@onready var breath_particles: CPUParticles2D = $MouthAnchor/BreathPivot/BreathParticles
@onready var breath_area: Area2D = $MouthAnchor/BreathPivot/BreathArea
@onready var breath_col: CollisionShape2D = $MouthAnchor/BreathPivot/BreathArea/CollisionShape2D
@onready var inhale_glow: ColorRect = $InhaleGlow

func _ready() -> void:
	super._ready()
	add_to_group("fire_drakes")
	can_shoot = false
	_tex_idle = _tex_drake_idle
	_tex_run1 = _tex_drake_walk1
	_tex_run2 = _tex_drake_walk2

	facing_direction = -1 if initial_facing <= 0 else 1
	if is_alpha_matriarch:
		scale = Vector2(1.16, 1.16)
		if sprite:
			sprite.modulate = Color(1.18, 0.86, 0.84, 1.0)
	if breath_area:
		breath_area.add_to_group("hazards")
		breath_area.collision_layer = 4
		breath_area.collision_mask = 1
		breath_area.body_entered.connect(_on_breath_body_entered)

	_apply_breath_geometry()
	_extinguish_fire_breath()
	_cooldown_timer = randf_range(0.55, 0.95)
	_update_facing()
	_apply_pose_visuals()

func _apply_breath_geometry() -> void:
	var length := maxf(48.0, breath_range)
	var active_len := maxf(24.0, length - 6.0)
	if warning_jet_line:
		warning_jet_line.offset_left = 2.0
		warning_jet_line.offset_right = length
		warning_jet_line.offset_top = -1.0
		warning_jet_line.offset_bottom = 1.0
	if breath_sprite:
		breath_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		breath_sprite.region_enabled = true
		breath_sprite.region_rect = Rect2(0.0, 0.0, active_len, 20.0)
		breath_sprite.position = Vector2(6.0 + active_len * 0.5, 0.0)
	if breath_core:
		breath_core.offset_left = 6.0
		breath_core.offset_right = length - 6.0
		breath_core.offset_top = -3.0
		breath_core.offset_bottom = 3.0
	if breath_particles:
		breath_particles.position = Vector2(8.0, 0.0)
		breath_particles.initial_velocity_min = length * 0.72
		breath_particles.initial_velocity_max = length * 1.10
	if breath_col:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(active_len, 14.0)
		breath_col.shape = rect
		breath_col.position = Vector2(6.0 + active_len * 0.5, 0.0)

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if is_dormant:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0

	if global_position.y > 520.0:
		take_hit(current_health)
		return

	_pulse_time += delta * 24.0
	var player := _get_active_player()
	var player_alive: bool = (player != null and player.get("is_alive") == true)

	match breath_state:
		BreathState.IDLE:
			_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
			if is_ambush and has_ambushed:
				if _ambush_step_timer > 0.0:
					_ambush_step_timer = maxf(0.0, _ambush_step_timer - delta)
					velocity.x = facing_direction * 75.0
				else:
					velocity.x = 0.0
					if player_alive:
						_face_player(player)
				if player_alive and _ambush_step_timer <= 0.0 and _cooldown_timer <= 0.0 and _check_player_detection(player):
					_enter_windup(player)
			else:
				var sees_player: bool = player_alive and _check_player_detection(player)
				if sees_player:
					_face_player(player)
					velocity.x = 0.0
					if _cooldown_timer <= 0.0:
						_enter_windup(player)
				else:
					_patrol(delta)
		BreathState.WINDUP:
			# Facing stays locked from WINDUP start so jumping over drake stays fair.
			velocity.x = 0.0
			_breath_timer -= delta
			if inhale_glow:
				var pulse := 0.5 + 0.5 * sin(_pulse_time * 1.4)
				inhale_glow.visible = true
				inhale_glow.color = Color(1.0, 0.58 + 0.28 * pulse, 0.14, 0.36 + 0.30 * pulse)
			if _breath_timer <= 0.0:
				_enter_breathing()
		BreathState.BREATHING:
			# Facing & angle stay locked; state completes even if player leaves detection_range.
			velocity.x = 0.0
			_breath_timer -= delta
			_scroll_x = fmod(_scroll_x + delta * 180.0, 64.0)
			if breath_sprite:
				var active_len := maxf(24.0, breath_range - 6.0)
				breath_sprite.region_rect = Rect2(_scroll_x, 0.0, active_len, 20.0)
			if breath_area:
				for body in breath_area.get_overlapping_bodies():
					_check_breath_hit(body)
			if _breath_timer <= 0.0:
				_enter_cooldown()
		BreathState.COOLDOWN:
			velocity.x = 0.0
			_breath_timer -= delta
			if _breath_timer <= 0.0:
				breath_state = BreathState.IDLE
				_cooldown_timer = 0.15
				_apply_pose_visuals()

	move_and_slide()
	if breath_state == BreathState.IDLE:
		_update_animation(delta)

func _check_player_detection(player: Node2D) -> bool:
	var diff: Vector2 = player.global_position - global_position
	return absf(diff.x) <= detection_range and absf(diff.y) <= detection_vertical_range

func _update_facing() -> void:
	if sprite:
		sprite.flip_h = (facing_direction > 0)
	if mouth_anchor:
		mouth_anchor.position.x = 15.0 * facing_direction
	if muzzle_pos:
		muzzle_pos.position.x = 18.0 * facing_direction
	if inhale_glow:
		inhale_glow.position.x = -20.0 if facing_direction < 0 else 14.0
	if ledge_check:
		ledge_check.position.x = 14.0 * facing_direction
	_sync_breath_pivot_transform()

func _sync_breath_pivot_transform() -> void:
	if not breath_pivot:
		return
	var angle_rad := deg_to_rad(absf(breath_angle_deg))
	breath_pivot.rotation = angle_rad if facing_direction > 0 else (PI - angle_rad)
	if breath_sprite:
		breath_sprite.flip_v = (facing_direction < 0)

func _enter_windup(player: Node2D) -> void:
	if player:
		_face_player(player)
	breath_state = BreathState.WINDUP
	_breath_timer = maxf(0.20, windup_duration)
	_sync_breath_pivot_transform()
	if breath_pivot:
		breath_pivot.visible = true
	if warning_jet_line:
		warning_jet_line.visible = true
	if breath_sprite:
		breath_sprite.visible = false
	if breath_core:
		breath_core.visible = false
	if breath_col:
		breath_col.set_deferred("disabled", true)
	if AudioManager:
		AudioManager.play_sfx("warning")
	_apply_pose_visuals()
	breath_windup_started.emit()

func _enter_breathing() -> void:
	breath_state = BreathState.BREATHING
	_breath_timer = maxf(0.20, breath_duration)
	_scroll_x = 0.0
	_sync_breath_pivot_transform()
	if inhale_glow:
		inhale_glow.visible = false
	if breath_pivot:
		breath_pivot.visible = true
	if warning_jet_line:
		warning_jet_line.visible = false
	if breath_sprite:
		breath_sprite.visible = true
	if breath_core:
		breath_core.visible = true
	if breath_particles:
		breath_particles.restart()
		breath_particles.emitting = true
	if breath_col:
		breath_col.disabled = false
	if breath_area:
		breath_area.monitoring = true
		breath_area.monitorable = true
	if AudioManager:
		AudioManager.play_sfx("fire_breath")
	_apply_pose_visuals()
	breath_started.emit()
	if breath_area:
		for body in breath_area.get_overlapping_bodies():
			_check_breath_hit(body)

func _enter_cooldown() -> void:
	_extinguish_fire_breath()
	breath_state = BreathState.COOLDOWN
	_breath_timer = maxf(0.45, cooldown_duration)
	_apply_pose_visuals()
	breath_ended.emit()

func _extinguish_fire_breath() -> void:
	if inhale_glow:
		inhale_glow.visible = false
	if warning_jet_line:
		warning_jet_line.visible = false
	if breath_sprite:
		breath_sprite.visible = false
	if breath_core:
		breath_core.visible = false
	if breath_particles:
		breath_particles.emitting = false
	if breath_pivot:
		breath_pivot.visible = false
	if breath_col:
		breath_col.set_deferred("disabled", true)
	if breath_area:
		breath_area.set_deferred("monitoring", false)
		breath_area.set_deferred("monitorable", false)

func _apply_pose_visuals() -> void:
	if not sprite:
		return
	match breath_state:
		BreathState.IDLE, BreathState.COOLDOWN:
			sprite.texture = _tex_drake_idle
			sprite.modulate = Color(1.18, 0.86, 0.84, 1.0) if is_alpha_matriarch else Color.WHITE
		BreathState.WINDUP:
			sprite.texture = _tex_drake_inhale
			sprite.modulate = Color(1.32, 0.92, 0.72, 1.0)
		BreathState.BREATHING:
			sprite.texture = _tex_drake_breath
			sprite.modulate = Color(1.18, 0.96, 0.88, 1.0)

func _update_animation(delta: float) -> void:
	if not sprite or breath_state != BreathState.IDLE:
		return
	if absf(velocity.x) > 10.0:
		_anim_timer += delta
		if _anim_timer >= 0.16:
			_anim_timer = 0.0
			_run_frame = 2 if _run_frame == 1 else 1
			sprite.texture = _tex_drake_walk2 if _run_frame == 2 else _tex_drake_walk1
	else:
		sprite.texture = _tex_drake_idle

func _aim_and_fire(_player: Node2D, _delta: float) -> void:
	pass

func _spawn_bullet() -> void:
	pass

func _on_breath_body_entered(body: Node2D) -> void:
	if breath_state == BreathState.BREATHING:
		_check_breath_hit(body)

func _check_breath_hit(body: Node) -> void:
	if is_dead or is_dormant or breath_state != BreathState.BREATHING:
		return
	if body is BulletBetrayalPlayer or (body and body.is_in_group("player")):
		if "is_alive" in body and not body.is_alive:
			return
		if body.has_method("take_damage"):
			body.take_damage(1)

func trigger_ambush(active_player: Node2D = null) -> void:
	if not is_dormant or is_dead or has_ambushed:
		return
	breath_state = BreathState.IDLE
	_breath_timer = 0.0
	_extinguish_fire_breath()
	super.trigger_ambush(active_player)
	_cooldown_timer = 0.85
	_apply_pose_visuals()

func take_hit(damage: int = 1) -> void:
	_extinguish_fire_breath()
	breath_state = BreathState.IDLE
	super.take_hit(damage)

func extinguish_and_cool_down() -> void:
	_extinguish_fire_breath()
	breath_state = BreathState.IDLE
	_breath_timer = 0.0
	_cooldown_timer = 0.85
	_apply_pose_visuals()

func reset() -> void:
	_extinguish_fire_breath()
	breath_state = BreathState.IDLE
	_breath_timer = 0.0
	_cooldown_timer = randf_range(0.55, 0.95)
	super.reset()
	facing_direction = -1 if initial_facing <= 0 else 1
	_update_facing()
	_apply_pose_visuals()

func is_breath_threatening_at(pos: Vector2) -> bool:
	if is_dead or is_dormant:
		return false
	if breath_state != BreathState.WINDUP and breath_state != BreathState.BREATHING:
		return false
	if not breath_pivot:
		return false
	var local := breath_pivot.to_local(pos)
	return local.x >= -8.0 and local.x <= (breath_range + 22.0) and absf(local.y) <= 24.0
