class_name ColLevel1
extends ColLevelBase

## World 1: Castle of Shadows — Stage 1: FORGOTTEN ENTRANCE.
## Continuous 2D side-scrolling medieval stone castle chambers:
## Entrance Gatehouse -> Collapsing Flagstone -> Spike Corridor -> Cistern Chasm
## with mandatory Double Jump onto the Upper Bastion -> Upper Keep Spikes &
## Collapsing Shaft -> Grand Stairway -> Sanctum Threshold & Exit Door.
## Exposes direct deterministic trap references for testing while preserving surprise play.

@onready var trap_collapse_threshold: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_1")
@onready var trap_collapse_gallery: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_2")
@onready var trap_collapse_sanctum: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_3")

@onready var trap_spike_corridor: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_1")
@onready var trap_spike_bastion: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_2")
@onready var trap_spike_sanctum: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_3")
