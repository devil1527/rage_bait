"""Generate volcanic abyss, dragon foreshadowing, and Infernal Gunner sprites for Bullet Betrayal Stage 16."""

from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path("c:/AntiGravity/Games/rage_bait/assets/sprites")


def create_volcano_peaks_far() -> None:
	# Distant jagged obsidian volcanoes with smoking caldera & subtle glowing crater rim (512x192)
	img = Image.new("RGBA", (512, 192), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Back jagged mountain silhouettes (smoky crimson-charcoal mist layer)
	back_poly = [
		(0, 191), (0, 134), (48, 86), (96, 132), (148, 66), (206, 128),
		(256, 72), (294, 48), (312, 56), (334, 46), (392, 118), (446, 70), (511, 136), (511, 191)
	]
	d.polygon(back_poly, fill=(28, 10, 16, 255))

	# Mid volcanic ridge face with subtle ember-lit ridge crest
	front_poly = [
		(0, 191), (0, 148), (64, 98), (118, 146), (176, 84), (232, 142),
		(286, 62), (304, 70), (318, 70), (336, 60), (372, 124), (422, 88), (476, 144), (511, 122), (511, 191)
	]
	d.polygon(front_poly, fill=(16, 6, 11, 255))

	# Subtle warm rim highlights along mountain slopes so peaks separate cleanly from dark sky
	crests = [
		[(0, 148), (64, 98), (118, 146)],
		[(118, 146), (176, 84), (232, 142)],
		[(232, 142), (286, 62)],
		[(336, 60), (372, 124), (422, 88), (476, 144), (511, 122)],
	]
	for pts in crests:
		for i in range(len(pts) - 1):
			d.line([pts[i], pts[i + 1]], fill=(68, 22, 24, 210), width=1)

	# Recessed glowing volcanic caldera & subtle short magma cracks
	d.polygon([(288, 63), (304, 71), (318, 71), (334, 61), (324, 58), (312, 62), (298, 58)], fill=(196, 52, 18, 210))
	d.line([(298, 65), (324, 65)], fill=(255, 136, 38, 215), width=1)
	for pts in [
		[(306, 72), (301, 86), (305, 96)],
		[(319, 72), (324, 84)],
		[(176, 87), (172, 102)],
	]:
		for i in range(len(pts) - 1):
			d.line([pts[i], pts[i + 1]], fill=(142, 34, 14, 175), width=1)

	# Rising dark crater smoke plumes above volcano mouth
	for cx, cy, r, a in [(302, 38, 10, 88), (318, 27, 13, 72), (334, 16, 10, 52)]:
		d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(42, 18, 24, a))

	img.save(SPRITES_DIR / "bb_volcano_peaks_far.png")


def create_abyss_ridges_mid() -> None:
	# Closer jagged basalt ridges & shattered asymmetric crag ruins (512x144)
	img = Image.new("RGBA", (512, 144), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Shattered jagged mountain skyline (no uniform repeating turrets or bright V sticks)
	ridge = [
		(0, 143), (0, 106), (28, 86), (52, 96), (76, 112), (108, 62), (124, 64), (152, 108),
		(196, 84), (222, 92), (244, 52), (258, 58), (284, 108), (322, 74), (358, 110),
		(398, 58), (414, 62), (446, 100), (484, 76), (511, 106), (511, 143)
	]
	d.polygon(ridge, fill=(19, 8, 13, 255))

	# Crisp obsidian ridge edge highlights
	for i in range(1, len(ridge) - 2):
		d.line([ridge[i], ridge[i + 1]], fill=(54, 18, 22, 200), width=1)

	# Broken jagged ancient monolith ruins (asymmetric/shattered silhouettes)
	d.polygon([(105, 64), (108, 42), (114, 46), (119, 39), (123, 64)], fill=(12, 5, 9, 255))
	d.polygon([(238, 56), (241, 34), (249, 40), (256, 36), (259, 58)], fill=(12, 5, 9, 255))
	d.polygon([(395, 60), (400, 42), (408, 45), (413, 59)], fill=(12, 5, 9, 255))
	# Faint distant furnace slits in broken keeps
	d.point((114, 52), fill=(190, 56, 22, 190))
	d.point((249, 46), fill=(190, 56, 22, 190))

	# Irregular subtle basalt fissures
	for pts in [
		[(88, 122), (83, 134)],
		[(210, 118), (216, 129), (213, 141)],
		[(342, 124), (338, 138)],
	]:
		for i in range(len(pts) - 1):
			d.line([pts[i], pts[i + 1]], fill=(135, 32, 14, 170), width=1)

	img.save(SPRITES_DIR / "bb_abyss_ridges_mid.png")


def create_basalt_top() -> None:
	# Scorched basalt & ash platform surface tile (64x32)
	img = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Dark basalt rock block base
	d.rectangle([0, 4, 63, 31], fill=(26, 18, 22, 255))
	# Ash-dusted craggy upper lip (y=0..6)
	d.rectangle([0, 2, 63, 7], fill=(58, 46, 52, 255))
	d.line([(0, 2), (63, 2)], fill=(96, 78, 82, 255))
	for x in range(0, 64, 8):
		d.rectangle([x + 1, 1, x + 5, 2], fill=(78, 62, 68, 255))
		d.line([(x, 8), (x + 7, 8)], fill=(12, 6, 10, 255))

	# Subtle glowing magma veins inside rock strata
	d.line([(6, 15), (14, 15), (19, 20), (26, 20)], fill=(190, 48, 18, 255))
	d.point((15, 16), fill=(255, 132, 34, 255))
	d.line([(38, 12), (44, 17), (54, 17)], fill=(175, 42, 16, 255))
	d.point((45, 17), fill=(255, 122, 32, 255))
	d.line([(10, 26), (24, 26)], fill=(120, 26, 18, 220))
	d.line([(46, 25), (58, 27)], fill=(140, 32, 18, 220))

	img.save(SPRITES_DIR / "bb_basalt_top.png")


def create_obsidian_subsurface() -> None:
	# Seamless fractured obsidian cliff wall / subsurface (64x64)
	img = Image.new("RGBA", (64, 64), (16, 10, 15, 255))
	d = ImageDraw.Draw(img)

	for row in range(0, 64, 16):
		offset = 0 if (row // 16) % 2 == 0 else 16
		for col in range(-16, 64, 32):
			x0 = col + offset
			d.rectangle([x0, row, x0 + 30, row + 14], fill=(22, 14, 20, 255), outline=(10, 5, 9, 255))
			d.line([(x0 + 2, row + 2), (x0 + 28, row + 2)], fill=(36, 24, 32, 255))

	# Faint pulsing ember hairline seams
	d.line([(8, 16), (20, 16), (24, 28)], fill=(150, 36, 14, 210))
	d.line([(40, 44), (52, 44), (56, 56)], fill=(165, 40, 16, 210))
	d.point((20, 16), fill=(245, 118, 32, 255))
	d.point((52, 44), fill=(245, 118, 32, 255))

	img.save(SPRITES_DIR / "bb_obsidian_subsurface.png")


def create_claw_scar_wall() -> None:
	# Ruined black citadel stone monolith scarred by three colossal burning dragon claws (48x64)
	img = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Crumbling obsidian pillar/wall block
	d.rectangle([4, 4, 43, 62], fill=(24, 16, 22, 255), outline=(10, 5, 9, 255))
	d.line([(6, 6), (41, 6)], fill=(52, 38, 44, 255))
	for ry in (20, 38, 52):
		d.line([(5, ry), (42, ry)], fill=(12, 7, 11, 255))

	# Three massive diagonal dragon claw gouges glowing inside torn stone
	for off in (-6, 5, 16):
		d.line([(14 + off, 12), (24 + off, 54)], fill=(8, 3, 5, 255), width=4)
		d.line([(14 + off, 14), (24 + off, 52)], fill=(205, 48, 16, 235), width=2)
		d.line([(16 + off, 18), (22 + off, 46)], fill=(255, 152, 42, 220), width=1)

	img.save(SPRITES_DIR / "bb_claw_scar_wall.png")


def create_dragon_eyes_bg() -> None:
	# Enormous obscured dragon silhouette brow & glowing slit crimson eyes in abyss smoke (96x48)
	img = Image.new("RGBA", (96, 48), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Shadowed horned brow arch (semi-transparent dark smoke shadow)
	d.polygon([(8, 22), (26, 8), (48, 14), (70, 8), (88, 22), (76, 36), (48, 30), (20, 36)], fill=(12, 4, 8, 195))
	d.polygon([(4, 12), (22, 2), (28, 14)], fill=(16, 5, 10, 210))
	d.polygon([(92, 12), (74, 2), (68, 14)], fill=(16, 5, 10, 210))

	# Twin sinister slit eyes (left & right)
	for ex, flip in [(28, 1), (68, -1)]:
		d.polygon([(ex - 10, 20), (ex, 17), (ex + 10, 22), (ex, 26)], fill=(210, 36, 18, 245))
		d.polygon([(ex - 6, 20), (ex, 18), (ex + 6, 22), (ex, 24)], fill=(255, 136, 32, 255))
		# Vertical reptilian pupil slit in blazing gold-white core
		d.line([(ex, 18), (ex, 24)], fill=(28, 4, 8, 255), width=2)
		d.point((ex + flip, 20), fill=(255, 236, 160, 255))

	img.save(SPRITES_DIR / "bb_dragon_eyes_bg.png")


def _draw_fire_drake(pose: str) -> Image.Image:
	# 40x30 sinister winged volcanic drake facing LEFT (consistent with bb_enemy_idle.png).
	# pose: "idle", "walk1", "walk2", "inhale", "breath"
	img = Image.new("RGBA", (40, 30), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	dark_outline = (10, 4, 8, 255)
	scale_dark = (42, 16, 22, 255)
	scale_mid = (72, 24, 28, 255)
	scale_rim = (128, 42, 34, 255)
	belly = (165, 58, 30, 255)
	horn = (145, 118, 96, 255)
	horn_dark = (78, 56, 48, 255)
	wing_mem = (118, 26, 24, 235)
	eye_glow = (255, 196, 48, 255)

	head_dy = -2 if pose == "inhale" else (1 if pose == "breath" else 0)
	head_dx = 2 if pose == "inhale" else (-2 if pose == "breath" else 0)
	wing_lift = -3 if pose in ("walk2", "inhale") else (2 if pose == "walk1" else 0)

	# Spiked tail sweeping right
	tail_pts = [(26, 20), (33, 18), (38, 12 + wing_lift // 2), (35, 19), (26, 23)]
	d.polygon(tail_pts, fill=scale_dark, outline=dark_outline)
	d.line([(28, 20), (35, 15 + wing_lift // 2)], fill=scale_rim, width=1)
	d.polygon([(36, 11 + wing_lift // 2), (39, 9 + wing_lift // 2), (37, 14 + wing_lift // 2)], fill=(215, 62, 28, 255))

	# Bat-like volcanic wing anchored behind spine
	wing_pts = [
		(18, 13), (24, 4 + wing_lift), (34, 3 + wing_lift),
		(31, 10 + wing_lift), (28, 14), (24, 15)
	]
	d.polygon(wing_pts, fill=wing_mem, outline=dark_outline)
	d.line([(18, 13), (24, 4 + wing_lift)], fill=scale_rim, width=1)
	d.line([(24, 4 + wing_lift), (28, 12)], fill=(158, 44, 32, 255), width=1)

	# Muscular arched torso + glowing belly scales
	d.polygon([(12, 14), (24, 13), (27, 21), (13, 22)], fill=scale_mid, outline=dark_outline)
	if pose == "inhale":
		# Throat & chest furnace blazing before breath
		d.polygon([(11, 17), (18, 17), (20, 22), (12, 22)], fill=(255, 156, 36, 255))
		d.line([(12, 19), (17, 19)], fill=(255, 240, 148, 255))
	else:
		d.line([(13, 21), (23, 21)], fill=belly, width=2)

	# Back dorsal spikes
	for sx in (15, 19, 23):
		d.polygon([(sx, 13), (sx + 1, 9), (sx + 3, 13)], fill=scale_rim, outline=dark_outline)

	# Neck + horned skull facing LEFT
	hx, hy = 8 + head_dx, 8 + head_dy
	d.polygon([(hx + 4, hy + 4), (hx + 10, hy + 7), (14, 18), (9, 16)], fill=scale_mid, outline=dark_outline)

	# Swept obsidian-bone horns
	d.polygon([(hx + 6, hy + 2), (hx + 13, hy - 5), (hx + 9, hy + 4)], fill=horn, outline=dark_outline)
	d.line([(hx + 8, hy + 1), (hx + 12, hy - 4)], fill=horn_dark)

	# Upper snout / skull crest
	d.polygon([(hx - 5, hy + 4), (hx + 1, hy + 1), (hx + 8, hy + 1), (hx + 8, hy + 6), (hx - 4, hy + 6)], fill=scale_mid, outline=dark_outline)
	d.line([(hx - 3, hy + 2), (hx + 6, hy + 2)], fill=scale_rim)

	# Eye slit
	d.rectangle([hx + 1, hy + 2, hx + 3, hy + 4], fill=(220, 42, 18, 255))
	d.point((hx + 2, hy + 3), fill=eye_glow)

	# Lower jaw: ajar for inhale, wide open roaring magma for breath
	if pose == "breath":
		d.polygon([(hx - 5, hy + 9), (hx + 6, hy + 7), (hx + 6, hy + 11), (hx - 3, hy + 11)], fill=scale_dark, outline=dark_outline)
		d.rectangle([hx - 4, hy + 6, hx + 2, hy + 9], fill=(255, 140, 32, 255))
		d.point((hx - 2, hy + 7), fill=(255, 245, 175, 255))
		# Fangs visible
		d.point((hx - 3, hy + 6), fill=horn)
		d.point((hx - 2, hy + 10), fill=horn)
	elif pose == "inhale":
		d.polygon([(hx - 4, hy + 8), (hx + 6, hy + 6), (hx + 6, hy + 9), (hx - 2, hy + 10)], fill=scale_dark, outline=dark_outline)
		d.rectangle([hx - 3, hy + 6, hx + 1, hy + 8], fill=(255, 210, 82, 255))
	else:
		d.polygon([(hx - 4, hy + 6), (hx + 6, hy + 6), (hx + 6, hy + 8), (hx - 2, hy + 8)], fill=scale_dark, outline=dark_outline)
		d.point((hx - 3, hy + 6), fill=horn)

	# Hind clawed legs
	if pose == "walk1":
		d.polygon([(13, 21), (10, 28), (14, 28), (16, 22)], fill=scale_dark, outline=dark_outline)
		d.polygon([(20, 21), (22, 27), (25, 27), (23, 21)], fill=scale_dark, outline=dark_outline)
	elif pose == "walk2":
		d.polygon([(14, 21), (16, 28), (19, 28), (17, 22)], fill=scale_dark, outline=dark_outline)
		d.polygon([(21, 21), (18, 27), (22, 28), (24, 21)], fill=scale_dark, outline=dark_outline)
	else:
		d.polygon([(13, 21), (12, 28), (15, 28), (16, 22)], fill=scale_dark, outline=dark_outline)
		d.polygon([(20, 21), (20, 28), (23, 28), (23, 21)], fill=scale_dark, outline=dark_outline)
		d.point((11, 28), fill=horn)
		d.point((19, 28), fill=horn)

	return img


def create_fire_breath_stream() -> None:
	# 64x20 tileable roaring dragonfire plume pointing RIGHT (for BreathPivot)
	img = Image.new("RGBA", (64, 20), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Outer blazing crimson tongue waves
	d.polygon([
		(0, 6), (8, 3), (18, 5), (28, 2), (40, 4), (52, 2), (63, 6),
		(63, 14), (50, 17), (38, 15), (26, 18), (14, 15), (6, 17), (0, 14)
	], fill=(215, 38, 16, 235))
	# Mid molten orange stream
	d.polygon([
		(0, 7), (12, 5), (26, 6), (42, 5), (56, 7), (63, 9),
		(63, 11), (54, 13), (38, 14), (22, 13), (10, 14), (0, 13)
	], fill=(255, 136, 28, 250))
	# Incandescent gold-white inner core
	d.rectangle([0, 8, 54, 11], fill=(255, 226, 108, 255))
	d.line([(0, 10), (42, 10)], fill=(255, 252, 215, 255), width=1)
	# Floating ash/spark flecks along fringes
	for sx, sy in [(16, 2), (34, 1), (48, 16), (59, 4), (22, 18), (60, 15)]:
		d.rectangle([sx, sy, sx + 1, sy + 1], fill=(255, 178, 56, 220))

	img.save(SPRITES_DIR / "bb_fire_breath_stream.png")


def create_dragon_teeth_assets() -> None:
	# 24x48 serrated volcanic-ivory dragon fang pointing UP
	up = Image.new("RGBA", (24, 48), (0, 0, 0, 0))
	du = ImageDraw.Draw(up)
	du.polygon([(3, 47), (8, 18), (12, 2), (16, 16), (21, 47)], fill=(186, 168, 144, 255), outline=(14, 6, 10, 255))
	# Curved shadow edge + serrated notches
	du.polygon([(12, 4), (16, 16), (20, 46), (13, 46)], fill=(116, 94, 86, 255))
	du.line([(10, 10), (8, 44)], fill=(235, 222, 198, 255), width=1)
	# Charred blood-ember root fissures
	du.line([(6, 44), (9, 36), (12, 42)], fill=(195, 48, 20, 230), width=1)
	du.line([(15, 45), (14, 34)], fill=(165, 36, 18, 210), width=1)
	up.save(SPRITES_DIR / "bb_dragon_tooth_up.png")

	# Upper jaw fang pointing DOWN
	down = up.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
	down.save(SPRITES_DIR / "bb_dragon_tooth_down.png")

	# 32x12 bone-gum socket trim
	sock = Image.new("RGBA", (32, 12), (0, 0, 0, 0))
	ds = ImageDraw.Draw(sock)
	ds.rectangle([0, 2, 31, 11], fill=(34, 18, 24, 255), outline=(10, 4, 8, 255))
	ds.rectangle([2, 3, 29, 6], fill=(64, 28, 34, 255))
	ds.line([(4, 4), (27, 4)], fill=(195, 58, 24, 235), width=1)
	sock.save(SPRITES_DIR / "bb_jaw_socket.png")


def create_dragon_claw_assets() -> None:
	# 84x72 colossal monstrous 3-talon dragon forearm & claws slashing downward
	img = Image.new("RGBA", (84, 72), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Heavy scaly obsidian forearm emerging from top-right shadow
	d.polygon([(38, 0), (82, 0), (74, 32), (56, 42), (24, 34), (28, 12)], fill=(28, 12, 18, 255), outline=(8, 3, 6, 255))
	d.polygon([(46, 2), (76, 4), (66, 28), (44, 30)], fill=(54, 18, 24, 255))
	# Glowing magma scale fissures along wrist
	d.line([(48, 10), (54, 22), (46, 30)], fill=(235, 68, 22, 235), width=2)
	d.line([(62, 8), (64, 24)], fill=(255, 138, 36, 210), width=1)

	# Three razor curved obsidian-crimson talons sweeping down
	talons = [
		[(28, 30), (14, 52), (8, 69), (24, 56), (36, 34)],
		[(42, 34), (34, 56), (30, 71), (45, 58), (52, 36)],
		[(56, 32), (55, 54), (54, 68), (65, 52), (66, 30)],
	]
	for tpts in talons:
		d.polygon(tpts, fill=(142, 122, 110, 255), outline=(10, 4, 8, 255))
		d.line([tpts[0], tpts[2]], fill=(242, 218, 194, 255), width=1)
		d.line([tpts[1], tpts[3]], fill=(210, 52, 20, 220), width=1)

	img.save(SPRITES_DIR / "bb_dragon_claw.png")

	# 96x18 ground talon shadow + 3 molten slash scars
	sh = Image.new("RGBA", (96, 18), (0, 0, 0, 0))
	d2 = ImageDraw.Draw(sh)
	d2.ellipse([4, 3, 91, 15], fill=(8, 2, 5, 190))
	for sx in (22, 48, 72):
		d2.line([(sx - 8, 6), (sx + 6, 13)], fill=(235, 58, 18, 240), width=2)
		d2.line([(sx - 6, 7), (sx + 4, 12)], fill=(255, 186, 62, 255), width=1)
	sh.save(SPRITES_DIR / "bb_claw_shadow.png")


def create_dragon_fireball() -> None:
	# 24x16 bright orange/red fiery dragon fireball projectile pointing RIGHT (+X)
	img = Image.new("RGBA", (24, 16), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Outer blazing crimson-red comet envelope & trailing flame tongues
	d.polygon([
		(1, 7), (4, 4), (7, 5), (10, 2), (16, 2), (21, 5), (23, 7), (23, 8),
		(21, 10), (16, 13), (10, 13), (7, 10), (4, 11), (1, 8)
	], fill=(224, 42, 16, 240))
	# Trailing detached hot ember flecks
	d.rectangle([0, 4, 2, 5], fill=(242, 74, 22, 195))
	d.rectangle([0, 10, 2, 11], fill=(242, 74, 22, 195))
	d.point((3, 2), fill=(255, 132, 34, 200))
	d.point((3, 13), fill=(255, 132, 34, 200))

	# Molten bright-orange inner fireball body (12x8 core)
	d.ellipse([9, 3, 22, 12], fill=(255, 128, 22, 255))
	d.polygon([(5, 7), (11, 5), (12, 10), (5, 8)], fill=(255, 152, 38, 240))

	# Incandescent gold & white-hot core highlight toward nose
	d.ellipse([13, 5, 21, 10], fill=(255, 222, 92, 255))
	d.rectangle([16, 6, 19, 9], fill=(255, 252, 218, 255))

	img.save(SPRITES_DIR / "bb_dragon_fireball.png")


def create_roar_and_lair_props() -> None:
	# 48x22 fractured vertebra/basalt Roar Slab tile
	slab = Image.new("RGBA", (48, 22), (0, 0, 0, 0))
	ds = ImageDraw.Draw(slab)
	ds.rectangle([0, 2, 47, 20], fill=(32, 22, 28, 255), outline=(10, 5, 8, 255))
	ds.rectangle([0, 1, 47, 6], fill=(74, 58, 62, 255))
	ds.line([(1, 1), (46, 1)], fill=(116, 94, 92, 255))
	# Deep jagged stress cracks along bridge slab
	for cr in [[(10, 2), (14, 10), (11, 20)], [(26, 2), (23, 12), (29, 20)], [(38, 2), (35, 14), (40, 20)]]:
		for i in range(len(cr) - 1):
			ds.line([cr[i], cr[i + 1]], fill=(10, 4, 8, 255), width=2)
			ds.line([cr[i], cr[i + 1]], fill=(165, 42, 16, 210), width=1)
	slab.save(SPRITES_DIR / "bb_roar_slab.png")

	# 72x52 weathered elongated reptilian dragon skull prop
	skull = Image.new("RGBA", (72, 52), (0, 0, 0, 0))
	dk = ImageDraw.Draw(skull)
	# Swept-back gnarled dragon horns (low horizontal swept silhouette, NOT upright ears)
	dk.polygon([(18, 22), (4, 14), (10, 10), (28, 16)], fill=(78, 62, 58, 255), outline=(10, 4, 8, 255))
	dk.polygon([(26, 18), (12, 6), (20, 4), (36, 14)], fill=(104, 86, 78, 255), outline=(10, 4, 8, 255))
	# Elongated low reptilian cranium, jagged brow crest & tapered snout pointing right
	dk.polygon([(14, 24), (24, 15), (42, 17), (52, 24), (69, 28), (67, 37), (44, 41), (22, 42), (10, 34)], fill=(122, 106, 98, 255), outline=(10, 5, 8, 255))
	dk.polygon([(38, 24), (66, 29), (64, 37), (36, 39)], fill=(90, 76, 72, 255))
	dk.line([(24, 17), (48, 24)], fill=(166, 148, 134, 255), width=1)
	# Fractured cranium crack + sinister deep eye socket + nasal slit
	dk.line([(30, 17), (33, 24), (29, 31)], fill=(22, 10, 14, 255), width=1)
	dk.polygon([(26, 23), (38, 21), (37, 29), (25, 29)], fill=(14, 5, 8, 255))
	dk.point((33, 25), fill=(245, 76, 22, 220))
	dk.polygon([(57, 29), (62, 30), (60, 33)], fill=(14, 5, 8, 255))
	# Jagged uneven dragon fangs along upper jaw edge
	for tx, ty_len in [(41, 47), (47, 45), (53, 46), (59, 44), (64, 42)]:
		dk.polygon([(tx, 37), (tx + 2, ty_len), (tx + 4, 37)], fill=(182, 164, 144, 255), outline=(12, 5, 8, 255))
	# Charred soot & ember dust at base
	dk.rectangle([12, 42, 42, 47], fill=(28, 16, 20, 220))
	skull.save(SPRITES_DIR / "bb_dragon_skull_prop.png")

	# 48x32 volcanic dragon egg clutch nest
	nest = Image.new("RGBA", (48, 32), (0, 0, 0, 0))
	dn = ImageDraw.Draw(nest)
	# Twigs / charred basalt bowl
	dn.ellipse([2, 16, 45, 31], fill=(38, 22, 20, 255), outline=(10, 4, 8, 255))
	dn.arc([4, 18, 43, 30], 0, 180, fill=(84, 46, 34, 255), width=2)
	# Three glowing dark dragon eggs
	for ex, ey, erx, ery in [(14, 16, 6, 9), (24, 13, 7, 10), (34, 17, 6, 8)]:
		dn.ellipse([ex - erx, ey - ery, ex + erx, ey + ery], fill=(56, 18, 26, 255), outline=(12, 4, 8, 255))
		dn.line([(ex - 2, ey - 4), (ex + 2, ey + 2)], fill=(240, 74, 22, 235), width=1)
		dn.point((ex + 1, ey - 1), fill=(255, 178, 52, 255))
	nest.save(SPRITES_DIR / "bb_dragon_egg_nest.png")

	# 96x88 curving fossilized giant dragon ribcage pillars
	ribs = Image.new("RGBA", (96, 88), (0, 0, 0, 0))
	dr = ImageDraw.Draw(ribs)
	for rx, curve in [(16, -6), (48, 0), (80, 6)]:
		dr.polygon([
			(rx - 4, 2), (rx + 5, 2), (rx + 12 + curve, 28),
			(rx + 10 + curve, 62), (rx + 3, 87), (rx - 5, 87),
			(rx + 1 + curve, 60), (rx + 3 + curve, 30)
		], fill=(54, 42, 46, 225), outline=(12, 5, 8, 240))
		dr.line([(rx + 1, 5), (rx + 7 + curve, 30), (rx + 5 + curve, 62), (rx, 84)], fill=(96, 78, 76, 200), width=1)
	ribs.save(SPRITES_DIR / "bb_dragon_ribs_bg.png")

	# 220x130 colossal shadowed jagged wyrm silhouette hidden in smoke
	sil = Image.new("RGBA", (220, 130), (0, 0, 0, 0))
	d4 = ImageDraw.Draw(sil)
	# Sweeping torn leathery dragon wing silhouettes (multiple ragged finger membranes)
	d4.polygon([
		(6, 98), (28, 36), (56, 18), (88, 52), (110, 44), (132, 52), (164, 18), (192, 36), (214, 98),
		(184, 84), (162, 102), (138, 90), (110, 120), (82, 90), (58, 102), (36, 84)
	], fill=(12, 4, 7, 175))
	# Jagged ancient horned skull + sinuous throat fading below
	d4.polygon([
		(82, 36), (68, 16), (58, 4), (78, 12), (96, 30), (110, 26),
		(124, 30), (142, 12), (162, 4), (152, 16), (138, 36),
		(146, 58), (134, 86), (110, 98), (86, 86), (74, 58)
	], fill=(18, 5, 9, 225))
	# Piercing narrow slit crimson-gold eyes
	for ex, dir_s in [(93, 1), (127, -1)]:
		d4.polygon([(ex - 9, 46), (ex + dir_s * 2, 43), (ex + 9, 49), (ex, 52)], fill=(230, 46, 18, 245))
		d4.point((ex, 47), fill=(255, 224, 118, 255))
	# Jagged furnace chasm inside roaring open jaws (with dark silhouette fangs)
	d4.polygon([(94, 70), (126, 70), (120, 84), (110, 88), (100, 84)], fill=(225, 56, 18, 215))
	d4.polygon([(100, 74), (120, 74), (115, 81), (105, 81)], fill=(255, 162, 40, 235))
	for fx in (97, 104, 114, 121):
		d4.polygon([(fx, 69), (fx + 2, 76), (fx + 4, 69)], fill=(14, 4, 8, 255))
		d4.polygon([(fx + 1, 86), (fx + 2, 80), (fx + 4, 86)], fill=(14, 4, 8, 255))
	sil.save(SPRITES_DIR / "bb_roar_silhouette_bg.png")


def main() -> None:
	create_volcano_peaks_far()
	create_abyss_ridges_mid()
	create_basalt_top()
	create_obsidian_subsurface()
	create_claw_scar_wall()
	create_dragon_eyes_bg()
	_draw_fire_drake("idle").save(SPRITES_DIR / "bb_drake_idle.png")
	_draw_fire_drake("walk1").save(SPRITES_DIR / "bb_drake_walk_1.png")
	_draw_fire_drake("walk2").save(SPRITES_DIR / "bb_drake_walk_2.png")
	_draw_fire_drake("inhale").save(SPRITES_DIR / "bb_drake_inhale.png")
	_draw_fire_drake("breath").save(SPRITES_DIR / "bb_drake_breath.png")
	create_fire_breath_stream()
	create_dragon_teeth_assets()
	create_dragon_claw_assets()
	create_dragon_fireball()
	create_roar_and_lair_props()
	print("Generated Stage 16 Dragon Infestation sprites successfully.")


if __name__ == "__main__":
	main()
