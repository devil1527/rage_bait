class_name ColIsoUtils
extends RefCounted

## Shared 2:1 isometric projection and depth-sorting utilities for Castle of Lies.
## World ground coordinates (wx, wy) use tile units; elevation wz uses vertical pixels.

const TILE_W: float = 64.0
const TILE_H: float = 32.0
const ISO_HALF_W: float = 32.0
const ISO_HALF_H: float = 16.0

const VOID_ELEVATION: float = -999.0
const FLOOR_Z: float = 0.0
const RAMPART_Z: float = 24.0
const BASTION_Z: float = 66.0
const MAX_STEP_CLIMB: float = 8.0


static func iso_to_screen(wx: float, wy: float, wz: float = 0.0) -> Vector2:
	return Vector2((wx - wy) * ISO_HALF_W, (wx + wy) * ISO_HALF_H - wz)


static func screen_dir_to_iso_ground(screen_dir: Vector2) -> Vector2:
	if screen_dir.length_squared() < 0.0001:
		return Vector2.ZERO
	# Maps screen cardinals (U/D/L/R) to pure screen directions AND 45-deg diagonals (W+D/S+D/W+A/S+A) cleanly to isometric tile axes
	var v := Vector2(screen_dir.x + screen_dir.y, screen_dir.y - screen_dir.x)
	return v.normalized() if v.length_squared() > 0.0001 else Vector2.ZERO


static func depth_sort_key(wx: float, wy: float, bias: float = 0.0) -> int:
	return int(round((wx + wy) * 10.0 + bias))
