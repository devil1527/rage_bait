class_name ColLevel4
extends ColLevelBase

## World 1: Castle of Shadows — Stage 4: THE CURSED SENTINEL.
## Ancient ruined fortress interior, broken Gothic arches & cursed obelisks, multi-tier
## vertical traversal (Upper Ruined Gallery, Suspended Watch-Deck & Throne Mezzanine),
## concealed floor spikes & seamless collapsing bridges, and progressive encounters
## introducing the heavily armored Cursed Sentinel alongside Blade Soldiers,
## Shadow Assassins, and Gargoyle Hunters before the locked Inner Throne Exit Gate.

@onready var trap_collapse_bastion: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_1")
@onready var trap_collapse_gallery: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_2")
@onready var trap_collapse_spire: ColCollapsingFloor = get_node_or_null("Traps/Trap_Collapse_3")

@onready var trap_spike_first_seal: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_1")
@onready var trap_spike_gallery: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_2")
@onready var trap_spike_causeway: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_3")
@onready var trap_spike_spire: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_4")
@onready var trap_spike_throne: ColSpikeTrap = get_node_or_null("Traps/Trap_Spike_5")


func _ready() -> void:
	super._ready()
	for trap in [trap_collapse_gallery, trap_collapse_spire]:
		if trap and trap.underneath_mask:
			trap.underneath_mask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			trap.underneath_mask.clip_contents = true
			trap.underneath_mask.size.y = trap.underneath_height


func _sync_enemy_and_gate_state(suppress_unlock_sfx: bool) -> void:
	super._sync_enemy_and_gate_state(suppress_unlock_sfx)
	if not suppress_unlock_sfx and is_exit_unlocked and not level_completed and exit_gate and player and player.is_alive:
		if player in exit_gate.get_overlapping_bodies():
			call_deferred("complete_stage")
