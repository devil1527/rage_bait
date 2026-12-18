class_name NinjaLevel11Shield
extends NinjaNightmareLevelBase

## World 3 Stage 11 controller (W3-1: SHIELD NINJA).
## Enforces unforgiving ammunition economy strictly on Stage 11:
## - Exactly 10 Shield Ninjas, 10 Shurikens, 1-hit kill on exposed/flanked hits.
## - Blocked Shurikens are permanently consumed (zero refund, zero pickups).
## - Rewarded revive preserves player's remaining Shuriken count at death — it NEVER
##   refunds blocked or wasted Shurikens!
## Stages 1-10 remain untouched and keep their established revive rules.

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
	## Stage 11 unforgiving rule: revive grants 3.0s shield & rescues near death,
	## but strictly preserves remaining Shuriken count — NEVER refunds blocked/spent ammo!
	if not player or player.is_alive:
		return
	var preserved_ammo: int = clampi(player.shuriken_ammo, 0, player.max_shuriken_ammo)
	_clear_active_projectiles()
	_reset_hazards()
	_reset_living_enemies()
	var rescue_pos: Vector2 = player.get_safe_rescue_position_near(player.last_death_position)
	player.revive_near_death(rescue_pos, NinjaNightmarePlayer.REVIVE_INVULN_DURATION)
	player.shuriken_ammo = preserved_ammo
	player.shuriken_ammo_updated.emit(player.shuriken_ammo, player.max_shuriken_ammo)
	if hud:
		hud.update_health(player.current_health, player.max_health)
		hud.update_shurikens(player.shuriken_ammo, player.max_shuriken_ammo)
		hud.update_targets(enemies_eliminated, total_enemies)
	_refresh_ammo_deficit_warning()


func full_retry_level() -> void:
	blocked_shurikens_count = 0
	super.full_retry_level()
	if hud and hud.out_of_ammo_banner:
		hud.out_of_ammo_banner.visible = false
