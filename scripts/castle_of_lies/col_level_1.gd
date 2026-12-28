class_name ColLevel1
extends ColLevelBase

## World 1: Castle of Shadows — Stage 1: FORGOTTEN ENTRANCE.
## Survival castle action platformer combining Shadow Blade close-range melee + Blade Deflection,
## multi-directional Blade Enemies emerging from varied castle doorways/parapets,
## seamless collapsing stone floors (zero visible gaps underneath), sudden hidden spikes,
## two Double-Jump ascents, and the Sanctum Exit Gate locked until every enemy is defeated.

@onready var trap_collapse_threshold: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_1")
@onready var trap_collapse_gallery: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_2")
@onready var trap_collapse_sanctum: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_3")

@onready var trap_spike_corridor: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_1")
@onready var trap_spike_bastion: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_2")
@onready var trap_spike_stair: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_3")
@onready var trap_spike_sanctum: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_4")
