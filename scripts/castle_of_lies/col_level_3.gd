class_name ColLevel3
extends ColLevelBase

## World 1: Castle of Shadows — Stage 3: GARGOYLE BATTLEMENT.
## Open-air fortress battlements, ruined bronze war-bell spire, two-tier rampart walkways,
## concealed spikes & collapsing flagstone slabs, progressive Gargoyle Hunter aerial swoops
## alongside Castle Blade Soldiers and Shadow Assassins, and locked Sanctum Belfry Exit Gate.

@onready var trap_collapse_battlement: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_1")
@onready var trap_collapse_spire: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_2")
@onready var trap_collapse_rampart: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_3")

@onready var trap_spike_spire_west: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_1")
@onready var trap_spike_courtyard: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_2")
@onready var trap_spike_rampart: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_3")
@onready var trap_spike_sanctum: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_4")


func _ready() -> void:
	super._ready()
	if trap_collapse_spire and trap_collapse_spire.underneath_mask:
		trap_collapse_spire.underneath_mask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		trap_collapse_spire.underneath_mask.clip_contents = true
		trap_collapse_spire.underneath_mask.size.y = trap_collapse_spire.underneath_height


func _sync_enemy_and_gate_state(suppress_unlock_sfx: bool) -> void:
	super._sync_enemy_and_gate_state(suppress_unlock_sfx)
	if not suppress_unlock_sfx and is_exit_unlocked and not level_completed and exit_gate and player and player.is_alive:
		if player in exit_gate.get_overlapping_bodies():
			call_deferred("complete_stage")
