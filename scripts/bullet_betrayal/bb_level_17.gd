class_name BulletBetrayalLevel17
extends Node2D

## Bullet Betrayal — Stage 17: THE OBSIDIAN FURNACE (World 4-2)
## Enormous volcanic fortress built around an infernal industrial furnace:
##   Zone 1: Slag Intake (Furnace Vents + armored Blast Door + Fire Drakes)
##   Zone 2: Crucible Hoistway (Vertical Chain Hoist Lift + Overhead Vent Horizontal Hoist + Gallery Ambush)
##   Zone 3: The Bellows Conduit (Dual Vent Rail Crossing + Shoot-While-Hanging Drake + Conduit Blast Door)
##   Zone 4: The Master Kiln (High Gantry / Low Bridge Dual Route -> Cliff-Edge Anvil Pier -> Kiln Matriarch)
## Rules: 10 Fire Drakes (1-hit kill, fireball projectiles), 10 starting player bullets, 0 ammo pickups,
## 1-hit death, 1 rewarded revive (2 stars), strict SFX palette ["shoot", "fireball"] only.

const STAGE_ID: int = 17
const STAGE_SFX_PALETTE: Array[String] = ["shoot", "fireball"]
const LEVEL_WIDTH: float = 5385.0
const VOID_KILL_Y: float = 495.0
const FIREBALL_MIN_X: float = -40.0
const FIREBALL_MAX_X: float = 5465.0

var total_enemies: int = 0
var enemies_remaining: int = 0
var _enemies_eliminated: int = 0
var level_completed: bool = false

@onready var player: BulletBetrayalPlayer = $Player
@onready var hud: BulletBetrayalHUD = $HUD
@onready var extraction_beacon: BulletBetrayalExtractionBeacon = $ExtractionBeacon
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var enemies_container: Node2D = $Enemies
@onready var chain_hoists_container: Node2D = $ChainHoists
@onready var furnace_vents_container: Node2D = $FurnaceVents
@onready var blast_doors_container: Node2D = $BlastDoors
@onready var ambush_zones_container: Node2D = $AmbushZones
@onready var ambushes_container: Node2D = $AmbushZones

func _ready() -> void:
	if GameManager:
		GameManager.current_level_id = STAGE_ID
		GameManager.is_gameplay_active = true
	_apply_stage_audio_policy()
	_setup_enemies()
	_setup_ambush_zones()
	_setup_player()
	_setup_hud()
	_setup_extraction_beacon()
	_reset_hazards()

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
			if not child.eliminated.is_connected(_on_enemy_eliminated):
				child.eliminated.connect(_on_enemy_eliminated)
		if child.has_signal("fireball_launched"):
			if not child.fireball_launched.is_connected(_on_drake_fireball_launched):
				child.fireball_launched.connect(_on_drake_fireball_launched)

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
	var target_ambush: int = int(zone.get_meta("ambush_type", 4))
	if not enemies_container:
		return
	for child in enemies_container.get_children():
		if is_instance_valid(child) and "ambush_type" in child and int(child.ambush_type) == target_ambush:
			if child.has_method("trigger_ambush"):
				child.trigger_ambush(body)

func _setup_player() -> void:
	if not player:
		return
	if spawn_point:
		player.global_position = spawn_point.global_position
	player.revive_min_x = 50.0
	player.revive_max_x = LEVEL_WIDTH - 30.0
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

func _setup_hud() -> void:
	if not hud:
		return
	hud.current_stage_id = STAGE_ID
	hud.stage_clear_subtitle = "THE OBSIDIAN FURNACE CLEARED"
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
	_reset_living_drakes()
	_apply_stage_audio_policy()
	if hud:
		hud.reset_touch_controls()
		hud.update_targets(_enemies_eliminated, total_enemies)
		if player:
			hud.update_ammo(player.current_ammo, player.max_ammo)
			hud.update_health(player.current_health, player.max_health)

func _reset_hazards() -> void:
	if chain_hoists_container:
		for hoist in chain_hoists_container.get_children():
			if is_instance_valid(hoist) and hoist.has_method("reset_platform"):
				hoist.reset_platform()
	if furnace_vents_container:
		for vent in furnace_vents_container.get_children():
			if is_instance_valid(vent) and vent.has_method("reset_vent"):
				vent.reset_vent()
	if blast_doors_container:
		for door in blast_doors_container.get_children():
			if is_instance_valid(door) and door.has_method("reset_door"):
				door.reset_door()

func _reset_living_drakes() -> void:
	if not enemies_container:
		return
	for child in enemies_container.get_children():
		if is_instance_valid(child) and ("is_dead" in child and not child.is_dead):
			if "attack_state" in child:
				child.attack_state = 0
			if "_cooldown_timer" in child:
				child._cooldown_timer = 0.75
			if child.has_method("_clear_attack_fx"):
				child._clear_attack_fx()
			if child.has_method("_apply_pose_visuals"):
				child._apply_pose_visuals()

func _clear_active_projectiles() -> void:
	var tree := get_tree()
	if not tree:
		return
	for proj in tree.get_nodes_in_group("dragon_fireballs"):
		if is_instance_valid(proj):
			if proj.has_method("cleanup_immediately"):
				proj.cleanup_immediately()
			else:
				proj.queue_free()
	for node in get_children():
		if node is Area2D and (node.collision_layer & 128) != 0:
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
		hud.complete_and_record_stage(STAGE_ID, "THE OBSIDIAN FURNACE CLEARED", player.current_ammo if player else 0)

func _on_retry_requested() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	_clear_active_projectiles()
	if AudioManager:
		AudioManager.stop_all_sfx()
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_menu_requested() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	_clear_active_projectiles()
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/bullet_betrayal/bullet_betrayal_menu.tscn")

func _on_arcade_requested() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	_clear_active_projectiles()
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
