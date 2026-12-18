class_name NinjaLevel11Shield
extends NinjaNightmareLevelBase

## World 3 Stage 11/12 controller (W3-1: SHIELD NINJA, W3-2: SMOKE & SHIELD).
## Enforces strict ammunition economy during normal play:
## - Exactly 10 enemies, 10 Shurikens, 1-hit kill on valid hits.
## - Blocked Shield Ninja Shurikens are permanently consumed (zero refund, zero pickups).
## - Successful rewarded revive restores full initial Shurikens (10) & 3.0s invulnerability
##   using the base NinjaNightmareLevelBase revive flow, refreshing HUD immediately.
## Stages 1-10 remain untouched.

var blocked_shurikens_count: int = 0


func _ready() -> void:
	super._ready()
	if player and not player.shuriken_ammo_updated.is_connected(_on_stage11_ammo_updated):
		player.shuriken_ammo_updated.connect(_on_stage11_ammo_updated)
	_connect_shield_signals()


func _connect_shield_signals() -> void:
	if not enemies_container:
		return
	for ch in enemies_container.get_children():
		if ch is NinjaEnemyShieldNinja:
			if not ch.shuriken_blocked.is_connected(_on_shuriken_blocked):
				ch.shuriken_blocked.connect(_on_shuriken_blocked)


func _on_shuriken_blocked(_enemy: NinjaEnemyShieldNinja) -> void:
	blocked_shurikens_count += 1
	_refresh_ammo_deficit_warning()


func _on_enemy_eliminated(enemy: NinjaEnemyBase) -> void:
	super._on_enemy_eliminated(enemy)
	_refresh_ammo_deficit_warning()


func _on_stage11_ammo_updated(_cur: int, _max_amt: int) -> void:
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
		if blocked_shurikens_count > 0:
			hud.out_of_ammo_label.text = "SHURIKEN BLOCKED (%d/%d) — RESTART REQUIRED" % [player.shuriken_ammo, remaining]
		else:
			hud.out_of_ammo_label.text = "AMMO SHORT (%d/%d) — RESTART REQUIRED" % [player.shuriken_ammo, remaining]
		hud.out_of_ammo_banner.visible = true
	elif player.shuriken_ammo > 0:
		hud.out_of_ammo_banner.visible = false


func _on_rewarded_revive_requested() -> void:
	## Rewarded revive restores 10 Shurikens, safe rescue position, and 3.0s shield
	## via the established NinjaNightmareLevelBase revive transaction.
	super._on_rewarded_revive_requested()
	_refresh_ammo_deficit_warning()


func full_retry_level() -> void:
	blocked_shurikens_count = 0
	super.full_retry_level()
	if hud and hud.out_of_ammo_banner:
		hud.out_of_ammo_banner.visible = false
