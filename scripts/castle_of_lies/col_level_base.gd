class_name ColLevelBase
extends Node2D

## Base 2D Side-Scrolling Stage Orchestrator for Castle of Lies.
## Manages camera bounds matching Retro Rage Arcade, player death -> instant retry loop,
## deterministic trap resets across retries, exit gate clearing, and isolated SaveManager col_* state.

const MENU_SCENE: String = "res://scenes/castle_of_lies/col_menu.tscn"
const ARCADE_SCENE: String = "res://scenes/ui/main_menu.tscn"
const STAGE_SFX_PALETTE: Array[String] = [
	"click", "jump", "col_double_jump", "land",
	"col_stone_collapse", "col_spikes", "col_shield",
	"death", "complete", "warning",
]

@export var stage_id: int = 1
@export var stage_title: String = "W1-1: FORGOTTEN ENTRANCE"
@export var void_kill_y: float = 552.0
@export var camera_limit_top: float = 0.0
@export var camera_limit_right: float = 3360.0
@export var camera_limit_bottom: float = 540.0

var attempts_count: int = 1
var has_died_this_run: bool = false
var level_completed: bool = false
var _death_seq_token: int = 0

@onready var player: ColPlayer = $Player
@onready var hud: ColHUD = $HUD
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var exit_gate: Area2D = $ExitGate
@onready var traps_container: Node2D = get_node_or_null("Traps")


func _ready() -> void:
	attempts_count = 1
	has_died_this_run = false
	level_completed = false

	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.set_stage_sfx_allowlist(PackedStringArray(STAGE_SFX_PALETTE), get_instance_id())
	if GameManager:
		GameManager.is_gameplay_active = true
	if get_tree():
		get_tree().paused = false

	if player:
		player.void_kill_y = void_kill_y
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.limit_left = 0
			cam.limit_top = int(camera_limit_top)
			cam.limit_right = int(camera_limit_right)
			cam.limit_bottom = int(camera_limit_bottom)
		if not player.player_died.is_connected(_on_player_died):
			player.player_died.connect(_on_player_died)
		if spawn_point:
			player.reset_for_spawn(spawn_point.global_position)

	if hud:
		hud.current_stage_id = stage_id
		hud.set_stage_title(stage_title)
		hud.set_attempts(attempts_count)
		if player:
			hud.connect_player(player)
		hud.full_retry_requested.connect(full_retry_level)
		hud.menu_requested.connect(return_to_menu)
		hud.arcade_requested.connect(return_to_arcade)
		hud.prepare_for_run()

	if exit_gate and not exit_gate.body_entered.is_connected(_on_exit_gate_body_entered):
		exit_gate.body_entered.connect(_on_exit_gate_body_entered)


func _exit_tree() -> void:
	if GameManager:
		GameManager.is_gameplay_active = false
	if AudioManager:
		AudioManager.stop_all_sfx()
		AudioManager.clear_stage_sfx_allowlist(get_instance_id())
	if get_tree():
		get_tree().paused = false


func _on_player_died(cause: String) -> void:
	if level_completed:
		return
	has_died_this_run = true
	_death_seq_token += 1
	var token := _death_seq_token
	await get_tree().create_timer(0.36).timeout
	if not is_inside_tree() or token != _death_seq_token or level_completed:
		return
	if hud:
		hud.show_death_overlay(cause)


func full_retry_level() -> void:
	_death_seq_token += 1
	attempts_count += 1
	level_completed = false
	if get_tree():
		get_tree().paused = false

	# Relocate player away from all trap areas BEFORE resetting traps so stale overlaps never re-fire.
	if player and spawn_point:
		player.reset_for_spawn(spawn_point.global_position)
		player.force_update_transform()

	_reset_all_traps()

	if hud:
		hud.set_attempts(attempts_count)
		hud.prepare_for_run()


func _reset_all_traps() -> void:
	for node in get_tree().get_nodes_in_group("col_collapsing_floors"):
		if is_instance_valid(node) and is_ancestor_of(node) and node.has_method("reset_trap"):
			node.call("reset_trap")
	for node in get_tree().get_nodes_in_group("col_spike_traps"):
		if is_instance_valid(node) and is_ancestor_of(node) and node.has_method("reset_trap"):
			node.call("reset_trap")


func _on_exit_gate_body_entered(body: Node2D) -> void:
	if level_completed:
		return
	if body == player and player and player.is_alive:
		complete_stage()


func complete_stage() -> void:
	if level_completed:
		return
	level_completed = true
	if player:
		player.disable_input()
	if AudioManager:
		AudioManager.play_sfx("complete")

	var stars := 3
	if attempts_count == 2:
		stars = 2
	elif attempts_count >= 3:
		stars = 1
	if has_died_this_run:
		stars = mini(stars, 2)

	if SaveManager:
		SaveManager.complete_col_level(stage_id, stars)
	if hud:
		hud.show_victory_overlay(stars, attempts_count)


func return_to_menu() -> void:
	if get_tree():
		get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)


func return_to_arcade() -> void:
	if get_tree():
		get_tree().paused = false
	get_tree().change_scene_to_file(ARCADE_SCENE)
