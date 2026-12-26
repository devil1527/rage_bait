class_name NinjaLevel16Gate
extends NinjaNightmareLevelBase

## World 4, Stage 16 controller (W4-1: THE CURSED GATE).
## Opens World 4: Curse of the Nine Tails with FOX ENEMIES ONLY:
## - Strictly 10 Small Nine-Tailed Foxes and 0 Ninja enemies.
## - Strictly 10 player Shurikens with 1-hit kill immediately whenever vulnerable.
## - All 4 Fortress trap mechanics (Rising Floor Spikes, Swinging Blades, Fire Vents,
##   Collapsing Platforms) reset cleanly on full retry.
## - Rewarded revive restores full 10 Shurikens & 3.0s invulnerability without respawning
##   defeated foxes or granting more than one revive per run.


func _ready() -> void:
	super._ready()
	if player and not player.shuriken_ammo_updated.is_connected(_on_stage16_ammo_updated):
		player.shuriken_ammo_updated.connect(_on_stage16_ammo_updated)
	_refresh_ammo_deficit_warning()


func _on_enemy_eliminated(enemy: NinjaEnemyBase) -> void:
	super._on_enemy_eliminated(enemy)
	_refresh_ammo_deficit_warning()


func _on_stage16_ammo_updated(_cur: int, _max_amt: int) -> void:
	_refresh_ammo_deficit_warning()


func is_ammo_short_for_clear() -> bool:
	if not player:
		return false
	var remaining := maxi(0, total_enemies - enemies_eliminated)
	return player.shuriken_ammo < remaining


func _refresh_ammo_deficit_warning() -> void:
	if not hud or not player or level_completed:
		return
	if not hud.out_of_ammo_banner or not hud.out_of_ammo_label:
		return
	var remaining := maxi(0, total_enemies - enemies_eliminated)
	if remaining > 0 and player.shuriken_ammo < remaining:
		hud.out_of_ammo_label.text = "AMMO SHORT (%d/%d) — OPEN PAUSE FOR RETRY" % [player.shuriken_ammo, remaining]
		hud.out_of_ammo_banner.visible = true
	elif player.shuriken_ammo > 0:
		hud.out_of_ammo_banner.visible = false


func _on_rewarded_revive_requested() -> void:
	super._on_rewarded_revive_requested()
	_refresh_ammo_deficit_warning()


func full_retry_level() -> void:
	super.full_retry_level()
	if hud and hud.out_of_ammo_banner:
		hud.out_of_ammo_banner.visible = false
