class_name NinjaNightmareLevelBase
extends Node2D

## Stage orchestrator for Ninja Nightmare.
## Coordinates enemy objectives, persistent eliminations across checkpoints/revives,
## checkpoint respawn, 1-per-run rewarded-ad rescue with 3.0s invulnerability,
## full stage retry reset, projectile/hazard cleanup, and isolated SaveManager progression.

const MENU_SCENE: String = "res://scenes/ninja_nightmare/nn_menu.tscn"
const ARCADE_SCENE: String = "res://scenes/ui/main_menu.tscn"
const STAGE_SFX_PALETTE: Array[String] = [
	"click", "jump", "nn_double_jump", "land",
	"nn_shuriken", "nn_shadow_burst", "nn_enemy_shuriken",
	"enemy_hit", "enemy_kill", "player_hit", "death",
	"dry_fire", "nn_checkpoint", "complete", "warning",
]

@export var stage_id: int = 1
@export var stage_title: String = "W1-1: MOONLIT ROOFTOPS"
@export var void_kill_y: float = 540.0

var total_enemies: int = 0
var enemies_eliminated: int = 0
var checkpoint_deaths: int = 0
var has_died_this_run: bool = false
var level_completed: bool = false

var _run_session_token: int = 1
var _death_seq_token: int = 0
var _active_checkpoint: NinjaCheckpoint = null
var _checkpoint_spawn_pos: Vector2 = Vector2.ZERO

@onready var player: NinjaNightmarePlayer = $Player
@onready var hud: NinjaNightmareHUD = $HUD
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var extraction_gate: NinjaExtractionGate = $ExtractionGate
@onready var enemies_container: Node2D = $Enemies
@onready var checkpoints_container: Node2D = get_node_or_null("Checkpoints")
@onready var hazards_container: Node2D = get_node_or_null("Hazards")


func _ready() -> void:
	_checkpoint_spawn_pos = spawn_point.global_position if spawn_point else Vector2(80.0, 380.0)
	_begin_fresh_run_state()

	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.set_stage_sfx_allowlist(PackedStringArray(STAGE_SFX_PALETTE), get_instance_id())

	_setup_enemies()
	_setup_checkpoints()

	if player and not player.player_died.is_connected(_on_player_died):
		player.player_died.connect(_on_player_died)

	if hud:
		hud.set_stage_title(stage_title)
		hud.set_session_token(_run_session_token)
		if player:
			hud.connect_player(player)
		hud.checkpoint_respawn_requested.connect(_on_checkpoint_respawn_requested)
		hud.rewarded_revive_requested.connect(_on_rewarded_revive_requested)
		hud.full_retry_requested.connect(full_retry_level)
		hud.menu_requested.connect(return_to_menu)
		hud.arcade_requested.connect(return_to_arcade)
		hud.update_targets(enemies_eliminated, total_enemies)
		hud.update_checkpoint(false)

	if extraction_gate:
		extraction_gate.required_enemies = maxi(1, total_enemies)
		extraction_gate.update_progress(enemies_eliminated, total_enemies)
		if not extraction_gate.extraction_reached.is_connected(_on_extraction_reached):
			extraction_gate.extraction_reached.connect(_on_extraction_reached)


func _exit_tree() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	if AdManager:
		AdManager.cancel_current_transaction()
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())
	if get_tree():
		get_tree().paused = false


func _begin_fresh_run_state() -> void:
	_run_session_token += 1
	_death_seq_token += 1
	checkpoint_deaths = 0
	has_died_this_run = false
	level_completed = false
	_active_checkpoint = null
	_checkpoint_spawn_pos = spawn_point.global_position if spawn_point else Vector2(80.0, 380.0)
	if AdManager:
		AdManager.cancel_current_transaction()
	if GameManager:
		GameManager.start_new_run()
		GameManager.is_gameplay_active = true
	if hud:
		hud.revives_used_in_run = 0
		hud.set_stage_cleared(false)
		hud.set_session_token(_run_session_token)


func _setup_enemies() -> void:
	total_enemies = 0
	enemies_eliminated = 0
	if not enemies_container:
		return
	for child in enemies_container.get_children():
		if child is NinjaEnemyBase:
			total_enemies += 1
			if not child.eliminated.is_connected(_on_enemy_eliminated):
				child.eliminated.connect(_on_enemy_eliminated)


func _setup_checkpoints() -> void:
	if not checkpoints_container:
		return
	for child in checkpoints_container.get_children():
		if child is NinjaCheckpoint:
			if not child.activated.is_connected(_on_checkpoint_activated):
				child.activated.connect(_on_checkpoint_activated)


func _physics_process(_delta: float) -> void:
	if level_completed:
		return
	if player and player.is_alive and player.global_position.y > void_kill_y:
		player.take_damage(1)


func has_active_checkpoint() -> bool:
	return _active_checkpoint != null and is_instance_valid(_active_checkpoint)


func _on_checkpoint_activated(checkpoint: NinjaCheckpoint) -> void:
	_active_checkpoint = checkpoint
	_checkpoint_spawn_pos = checkpoint.get_respawn_position()
	if hud:
		hud.update_checkpoint(true)


func _on_enemy_eliminated(_enemy: NinjaEnemyBase) -> void:
	enemies_eliminated = _count_dead_enemies()
	if hud:
		hud.update_targets(enemies_eliminated, total_enemies)
	if extraction_gate:
		extraction_gate.update_progress(enemies_eliminated, total_enemies)


func _count_dead_enemies() -> int:
	if not enemies_container:
		return 0
	var count := 0
	for child in enemies_container.get_children():
		if child is NinjaEnemyBase and child.is_dead:
			count += 1
	return count


func _on_player_died() -> void:
	has_died_this_run = true
	_death_seq_token += 1
	var expected_death_token := _death_seq_token
	var expected_session_token := _run_session_token
	if hud:
		hud.reset_touch_controls()
	var tree := get_tree()
	if tree:
		await tree.create_timer(0.35).timeout
	if not is_inside_tree():
		return
	if expected_death_token != _death_seq_token or expected_session_token != _run_session_token:
		return
	if level_completed or not player or player.is_alive:
		return
	if hud:
		hud.show_death_overlay(has_active_checkpoint())


func _on_checkpoint_respawn_requested() -> void:
	if not has_active_checkpoint() or not player:
		return
	checkpoint_deaths += 1
	_clear_active_projectiles()
	_reset_hazards()
	_reset_living_enemies()
	player.respawn_at_checkpoint(_checkpoint_spawn_pos)
	if hud:
		hud.update_targets(enemies_eliminated, total_enemies)
		hud.update_checkpoint(true)


func _on_rewarded_revive_requested() -> void:
	if not player:
		return
	_clear_active_projectiles()
	_reset_hazards()
	_reset_living_enemies()
	var rescue_pos: Vector2 = player.get_safe_rescue_position_near(player.last_death_position)
	player.revive_near_death(rescue_pos, NinjaNightmarePlayer.REVIVE_INVULN_DURATION)
	if hud:
		hud.update_targets(enemies_eliminated, total_enemies)
		hud.update_checkpoint(has_active_checkpoint())


func full_retry_level() -> void:
	## Resets enemies, objectives, checkpoints, ammunition, and run-scoped revive allowance cleanly.
	_begin_fresh_run_state()
	_clear_active_projectiles()
	_reset_hazards()

	if checkpoints_container:
		for child in checkpoints_container.get_children():
			if child is NinjaCheckpoint:
				child.reset_checkpoint()

	enemies_eliminated = 0
	if enemies_container:
		for child in enemies_container.get_children():
			if child is NinjaEnemyBase:
				child.reset_full_run()

	if extraction_gate:
		extraction_gate.reset_gate()

	if player:
		var start_pos: Vector2 = spawn_point.global_position if spawn_point else Vector2(80.0, 380.0)
		player.reset_full_run(start_pos)

	if hud:
		hud.hide_all_overlays()
		hud.reset_touch_controls()
		hud.update_targets(0, total_enemies)
		hud.update_checkpoint(false)


func _clear_active_projectiles() -> void:
	var tree := get_tree()
	if not tree:
		return
	for grp in ["nn_enemy_projectiles", "nn_player_projectiles"]:
		for proj in tree.get_nodes_in_group(grp):
			if is_instance_valid(proj):
				proj.queue_free()


func _reset_hazards() -> void:
	if not hazards_container:
		return
	for hazard in hazards_container.get_children():
		if is_instance_valid(hazard) and hazard.has_method("reset_hazard"):
			hazard.reset_hazard()


func _reset_living_enemies() -> void:
	if not enemies_container:
		return
	for child in enemies_container.get_children():
		if child is NinjaEnemyBase and not child.is_dead:
			child.reset_alive_after_player_respawn()


func calculate_earned_stars() -> int:
	var used_revive := (GameManager != null and GameManager.revives_used_this_run > 0) or (hud != null and hud.revives_used_in_run > 0)
	if has_died_this_run or checkpoint_deaths > 0 or used_revive:
		return 2
	return 3


func _on_extraction_reached() -> void:
	if level_completed or enemies_eliminated < total_enemies:
		return
	level_completed = true
	if GameManager:
		GameManager.is_gameplay_active = false
	if player:
		player.input_disabled = true
		player.velocity = Vector2.ZERO
	_clear_active_projectiles()

	var earned_stars: int = calculate_earned_stars()
	if SaveManager:
		SaveManager.complete_nn_level(stage_id, earned_stars)
	if AudioManager:
		AudioManager.play_sfx("complete")
	if hud and player:
		hud.show_victory_overlay(earned_stars, player.shuriken_ammo, player.shadow_burst_ammo, enemies_eliminated, total_enemies)


func return_to_menu() -> void:
	_begin_fresh_run_state()
	if GameManager:
		GameManager.is_gameplay_active = false
	get_tree().paused = false
	if get_tree().current_scene and ("TestRunner" in get_tree().current_scene.name):
		return
	get_tree().change_scene_to_file(MENU_SCENE)


func return_to_arcade() -> void:
	_begin_fresh_run_state()
	if GameManager:
		GameManager.is_gameplay_active = false
	get_tree().paused = false
	if get_tree().current_scene and ("TestRunner" in get_tree().current_scene.name):
		return
	get_tree().change_scene_to_file(ARCADE_SCENE)
