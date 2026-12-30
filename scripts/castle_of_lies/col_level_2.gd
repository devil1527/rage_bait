class_name ColLevel2
extends ColLevelBase

## World 1: Castle of Shadows — Stage 2: SHADOWED VAULT.
## Deeper vaulted dungeon & elevated watchtowers wing introducing the agile Shadow Assassin
## alongside Castle Blade Soldiers, two-tier crypt platforms, new chained watchtower climbs,
## concealed spikes & collapsing stone slabs (zero advance warnings), and Sanctum Exit Gate.

@onready var trap_collapse_causeway: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_1")
@onready var trap_collapse_mezzanine: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_2")
@onready var trap_collapse_watchtower: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_3")

@onready var trap_spike_causeway: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_1")
@onready var trap_spike_crypt: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_2")
@onready var trap_spike_watchtower: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_3")
@onready var trap_spike_sanctum: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_4")


func _ready() -> void:
	super._ready()
	if trap_collapse_mezzanine and trap_collapse_mezzanine.underneath_mask:
		trap_collapse_mezzanine.underneath_mask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		trap_collapse_mezzanine.underneath_mask.clip_contents = true
		trap_collapse_mezzanine.underneath_mask.size.y = trap_collapse_mezzanine.underneath_height


func _sync_enemy_and_gate_state(suppress_unlock_sfx: bool) -> void:
	super._sync_enemy_and_gate_state(suppress_unlock_sfx)
	if not suppress_unlock_sfx and is_exit_unlocked and not level_completed and exit_gate and player and player.is_alive:
		if player in exit_gate.get_overlapping_bodies():
			call_deferred("complete_stage")
