class_name BulletBetrayalLevel18
extends Node2D

## Bullet Betrayal — Stage 18: BLOOD TEMPLE (World 4-3)
## Ancient sacrificial temple above an abyssal blood conduit:
##   Zone 1: The Crimson Nave (Pendulum gap, Altar Spear colonnade, Crimson Baptistry tide, dual Sentinels)
##   Zone 2: The Bell Tower of Blood (3-tier vertical switchback ascension, overhead scythe rail, Concealed Belfry ambush)
##   Zone 3: Sanctuary of Pendulums & Collapsing Crypt (Alternating Spear Choke + Upper Ossuary Balcony / Lower Crumble split)
##   Zone 4: High Altar of the Blood Hierophant (Converging Choir -> Sentinel9 + Pendulum + Blood Tide + Spear + 1.24x Hierophant Finale)
## Mandatory Rules Preserved: 10 Enemies (6 Sentinels + 4 Fire Drakes, strictly 1-hit kill), 10 starting bullets,
## 0 ammo pickups, 1-hit death, 1 rewarded revive (2★ vs 3★ clean), strict SFX allowlist ["jump", "shoot", "fireball"].

const STAGE_ID: int = 18
const STAGE_SFX_PALETTE: Array[String] = ["jump", "shoot", "fireball"]
const LEVEL_WIDTH: float = 5560.0
const VOID_KILL_Y: float = 495.0
const FIREBALL_MIN_X: float = -40.0
const FIREBALL_MAX_X: float = 5640.0
const COUNTERFIRE_ALERT_RANGE: float = 800.0

var total_enemies: int = 0
var enemies_remaining: int = 0
var _enemies_eliminated: int = 0
var level_completed: bool = false

@onready var player: BulletBetrayalPlayer = $Player
@onready var hud: BulletBetrayalHUD = $HUD
@onready var extraction_beacon: BulletBetrayalExtractionBeacon = $ExtractionBeacon
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var enemies_container: Node2D = $Enemies
@onready var blood_pendulums_container: Node2D = $BloodPendulums
@onready var blood_spears_container: Node2D = $BloodSpears
@onready var crimson_tides_container: Node2D = $CrimsonTides
@onready var crumbling_ledges_container: Node2D = $CrumblingLedges
@onready var ambush_zones_container: Node2D = $AmbushZones
@onready var ambushes_container: Node2D = $AmbushZones

func _ready() -> void:
	if GameManager:
		GameManager.current_level_id = STAGE_ID
		GameManager.is_gameplay_active = true
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1
	_apply_stage_audio_policy()
	_setup_enemies()
	_setup_ambush_zones()
	_setup_player()
	_setup_hud()
	_setup_extraction_beacon()
	_reset_hazards()
	if not child_entered_tree.is_connected(_on_level_child_entered):
		child_entered_tree.connect(_on_level_child_entered)

func _exit_tree() -> void:
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())

func _apply_stage_audio_policy() -> void:
	if not AudioManager:
		return
	AudioManager.stop_all_sfx()
	AudioManager.set_stage_sfx_allowlist(PackedStringArray(STAGE_SFX_PALETTE), get_instance_id())

func _setup_enemies() -> void:
	total_enemies = 0
	_enemies_eliminated = 0
	if not enemies_container:
		return

	for child in enemies_container.get_children():
		if child.has_signal("eliminated"):
			total_enemies += 1
			if "play_ambush_sfx" in child:
				child.play_ambush_sfx = false
			if "play_hit_sfx" in child:
				child.play_hit_sfx = false
			if child is BulletBetrayalFireDrake:
				if "is_alpha_matriarch" in child and bool(child.is_alpha_matriarch):
					child.scale = Vector2(1.24, 1.24)
					if "min_refire_clearance" in child:
						child.min_refire_clearance = 110.0
				if child.has_signal("fireball_launched") and not child.fireball_launched.is_connected(_on_drake_fireball_launched):
					child.fireball_launched.connect(_on_drake_fireball_launched)
			if not child.eliminated.is_connected(_on_enemy_eliminated):
				child.eliminated.connect(_on_enemy_eliminated)

	enemies_remaining = total_enemies

func _on_drake_fireball_launched(fireball: Area2D) -> void:
	if not is_instance_valid(fireball):
		return
	if "level_min_x" in fireball:
		fireball.set("level_min_x", FIREBALL_MIN_X)
	if "level_max_x" in fireball:
		fireball.set("level_max_x", FIREBALL_MAX_X)

func _setup_ambush_zones() -> void:
	if not ambush_zones_container:
		return
	for zone in ambush_zones_container.get_children():
		if zone is Area2D:
			zone.set_meta("triggered", false)
			zone.monitoring = true
			zone.set_deferred("monitorable", true)
			if not zone.body_entered.is_connected(_on_ambush_zone_entered.bind(zone)):
				zone.body_entered.connect(_on_ambush_zone_entered.bind(zone))

func _on_ambush_zone_entered(body: Node2D, zone: Area2D) -> void:
	if not is_instance_valid(zone) or not body or not body.is_in_group("player"):
		return
	if zone.get_meta("triggered", false):
		return
	zone.set_meta("triggered", true)
	var target_name: String = String(zone.get_meta("target_enemy", ""))
	var target_ambush: int = int(zone.get_meta("ambush_type", 4))
	if not enemies_container:
		return
	for child in enemies_container.get_children():
		if not is_instance_valid(child):
			continue
		if not target_name.is_empty():
			if child.name == target_name and child.has_method("trigger_ambush"):
				child.trigger_ambush(body)
		elif "ambush_type" in child and int(child.ambush_type) == target_ambush:
			if child.has_method("trigger_ambush"):
				child.trigger_ambush(body)

func _setup_player() -> void:
	if not player:
		return
	if spawn_point:
		player.global_position = spawn_point.global_position
	player.revive_min_x = 50.0
	player.revive_max_x = LEVEL_WIDTH - 50.0
	player.max_ammo = 10
	player.current_ammo = 10

	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam:
		cam.limit_left = 0
		cam.limit_right = int(LEVEL_WIDTH)
		cam.limit_top = 0
		cam.limit_bottom = 540

	if not player.player_died.is_connected(_on_player_died):
		player.player_died.connect(_on_player_died)

func _on_level_child_entered(node: Node) -> void:
	if node is BulletBetrayalBullet:
		call_deferred("alert_temple_defenders_on_shot")

## Prevent passive off-aggro sniping: exposed temple sentinels and drakes along the line of fire
## immediately turn and counter-engage when a gunshot echoes through the hall.
func alert_temple_defenders_on_shot() -> void:
	if not player or not player.is_alive or not enemies_container:
		return
	var shot_dir: int = 1 if player.facing_direction >= 0 else -1
	for child in enemies_container.get_children():
		if not is_instance_valid(child) or not (child is BulletBetrayalEnemySoldier):
			continue
		if child.is_dead or child.is_dormant or child.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var diff: Vector2 = child.global_position - player.global_position
		if absf(diff.x) > COUNTERFIRE_ALERT_RANGE or absf(diff.y) > 170.0:
			continue
		var in_front := (shot_dir > 0 and diff.x >= -60.0) or (shot_dir < 0 and diff.x <= 60.0)
		var close_flank := absf(diff.x) <= 260.0
		if not (in_front or close_flank):
			continue
		if child.has_method("_face_player"):
			child.call("_face_player", player)
		if child is BulletBetrayalFireDrake:
			var drake := child as BulletBetrayalFireDrake
			if drake.attack_state == BulletBetrayalFireDrake.AttackState.IDLE and drake.has_method("_has_close_active_fireball") and not bool(drake.call("_has_close_active_fireball")):
				drake._cooldown_timer = 0.0
				drake.call("_enter_windup", player)
		elif child is BulletBetrayalInfernalGunner:
			var gunner := child as BulletBetrayalInfernalGunner
			gunner._shoot_timer = minf(gunner._shoot_timer, 0.24)

func _setup_hud() -> void:
	if not hud:
		return
	hud.current_stage_id = STAGE_ID
	hud.stage_clear_subtitle = "BLOOD TEMPLE PURGED"
	hud.update_stage_title(STAGE_ID)
	hud.update_stage_title()
	if player:
		hud.connect_player(player)
	hud.update_targets(_enemies_eliminated, total_enemies)

	if not hud.restart_requested.is_connected(_on_retry_requested):
		hud.restart_requested.connect(_on_retry_requested)
	if not hud.menu_requested.is_connected(_on_menu_requested):
		hud.menu_requested.connect(_on_menu_requested)
	if not hud.arcade_requested.is_connected(_on_arcade_requested):
		hud.arcade_requested.connect(_on_arcade_requested)
	if not hud.revive_requested.is_connected(_on_revive_requested):
		hud.revive_requested.connect(_on_revive_requested)

func _setup_extraction_beacon() -> void:
	if not extraction_beacon:
		return
	extraction_beacon.required_enemies = total_enemies
	extraction_beacon.update_target_progress(_enemies_eliminated, total_enemies)
	if not extraction_beacon.extraction_reached.is_connected(_on_extraction_reached):
		extraction_beacon.extraction_reached.connect(_on_extraction_reached)

func _physics_process(_delta: float) -> void:
	if level_completed or not player or not player.is_alive:
		return

	player.global_position.x = clampf(player.global_position.x, 10.0, LEVEL_WIDTH - 10.0)
	if player.global_position.y > VOID_KILL_Y:
		player.take_damage(1)

func _on_enemy_eliminated() -> void:
	_enemies_eliminated += 1
	enemies_remaining = maxi(0, total_enemies - _enemies_eliminated)
	if hud:
		hud.update_targets(_enemies_eliminated, total_enemies)
	if extraction_beacon:
		extraction_beacon.update_target_progress(_enemies_eliminated, total_enemies)

func _on_player_died() -> void:
	_clear_active_projectiles()
	if AudioManager:
		AudioManager.stop_all_sfx()

func _on_revive_requested() -> void:
	_clear_active_projectiles()
	_reset_hazards()
	_reset_living_enemies()
	_apply_stage_audio_policy()
	if hud:
		hud.reset_touch_controls()
		hud.update_targets(_enemies_eliminated, total_enemies)
		if player:
			hud.update_ammo(player.current_ammo, player.max_ammo)
			hud.update_health(player.current_health, player.max_health)

func _reset_hazards() -> void:
	for container in [blood_pendulums_container, blood_spears_container, crimson_tides_container, crumbling_ledges_container]:
		if not container:
			continue
		for node in container.get_children():
			if is_instance_valid(node) and node.has_method("reset"):
				node.call("reset")

func _reset_living_enemies() -> void:
	if not enemies_container:
		return
	for child in enemies_container.get_children():
		if not is_instance_valid(child) or ("is_dead" in child and child.is_dead):
			continue
		if child is BulletBetrayalFireDrake:
			if "attack_state" in child:
				child.attack_state = 0
			if "_cooldown_timer" in child:
				child._cooldown_timer = 0.75
			if child.has_method("_clear_attack_fx"):
				child._clear_attack_fx()
			if child.has_method("_apply_pose_visuals"):
				child._apply_pose_visuals()
		elif child is BulletBetrayalInfernalGunner:
			child._pending_second_shot = false
			child._burst_timer = 0.0
			child._shoot_timer = maxf(child._shoot_timer, 0.85)
			if child.sprite:
				child.sprite.modulate = Color.WHITE

func _clear_active_projectiles() -> void:
	var tree := get_tree()
	if tree:
		for proj in tree.get_nodes_in_group("dragon_fireballs"):
			if is_instance_valid(proj):
				if proj.has_method("cleanup_immediately"):
					proj.cleanup_immediately()
				else:
					proj.queue_free()
	if enemies_container:
		for node in enemies_container.get_children():
			if is_instance_valid(node) and node is BulletBetrayalEnemyBullet:
				node.queue_free()
	for node in get_children():
		if is_instance_valid(node) and (node is BulletBetrayalBullet or node is BulletBetrayalEnemyBullet):
			node.queue_free()

func _on_extraction_reached() -> void:
	if level_completed or _enemies_eliminated < total_enemies:
		return
	level_completed = true
	if GameManager:
		GameManager.is_gameplay_active = false
	if player:
		player.set_physics_process(false)
	_clear_active_projectiles()
	if AudioManager:
		AudioManager.stop_all_sfx()
	if hud:
		hud.complete_and_record_stage(STAGE_ID, "BLOOD TEMPLE PURGED", player.current_ammo if player else 0)

func _on_retry_requested() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1
	_clear_active_projectiles()
	if AudioManager:
		AudioManager.stop_all_sfx()
	get_tree().paused = false
	if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
		return
	get_tree().reload_current_scene()

func _on_menu_requested() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1
	_clear_active_projectiles()
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())
	get_tree().paused = false
	if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
		return
	get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn")

func _on_arcade_requested() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
		GameManager.revives_used_this_run = 0
		GameManager.current_run_id += 1
	_clear_active_projectiles()
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())
	get_tree().paused = false
	if get_tree().current_scene and (get_tree().current_scene.name == "BulletBetrayalTestRunner" or get_tree().current_scene.name == "TestRunner"):
		return
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
