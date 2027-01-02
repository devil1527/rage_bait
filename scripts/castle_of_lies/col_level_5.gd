class_name ColLevel5
extends ColLevelBase

## World 1: Castle of Shadows — Stage 5: THE IRON GAUNTLET (Final Regular Stage of World 1).
## Heavily fortified castle execution chambers, giant iron fortress gates, heavy chains,
## broken pillars, multi-tier precision double-jump piers, 3 seamless collapsing stone bridges,
## 8 concealed deterministic floor spikes, and 14 coordinated enemies combining ALL 5 enemy types
## (Blade Enemy, Shadow Assassin, Gargoyle Hunter, Cursed Sentinel & THE IRON WARDEN)
## before the locked Inner Iron Sanctum Exit Gate.

@onready var trap_collapse_gatehouse: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_1")
@onready var trap_collapse_gallows: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_2")
@onready var trap_collapse_forge: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_3")

@onready var trap_spike_gatehouse: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_1")
@onready var trap_spike_bastion: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_2")
@onready var trap_spike_gallows: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_3")
@onready var trap_spike_execution: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_4")
@onready var trap_spike_forge: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_5")
@onready var trap_spike_bridge: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_6")
@onready var trap_spike_courtyard: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_7")
@onready var trap_spike_sanctum: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_8")


func _ready() -> void:
	super._ready()
	if trap_collapse_gallows and trap_collapse_gallows.underneath_mask:
		trap_collapse_gallows.underneath_mask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		trap_collapse_gallows.underneath_mask.clip_contents = true
		trap_collapse_gallows.underneath_mask.size.y = trap_collapse_gallows.underneath_height


func _sync_enemy_and_gate_state(suppress_unlock_sfx: bool) -> void:
	super._sync_enemy_and_gate_state(suppress_unlock_sfx)
	if not suppress_unlock_sfx and is_exit_unlocked and not level_completed and exit_gate and player and player.is_alive:
		if player in exit_gate.get_overlapping_bodies():
			call_deferred("complete_stage")
