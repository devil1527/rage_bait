"""Generate original militarized snow/artillery pixel-art sprites for Bullet Betrayal World 3 (Stage 12)."""

from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path("c:/AntiGravity/Games/rage_bait/assets/sprites")


def create_steel_deck_tile() -> None:
	# 1. Frosted Steel Artillery Deck (32x20, seamless horizontally)
	img = Image.new("RGBA", (32, 20), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Frost & compacted snow lip along top edge (y=0..3)
	for x in range(32):
		d.point((x, 0), fill=(238, 248, 255, 255) if x % 3 != 0 else (210, 232, 248, 255))
		d.point((x, 1), fill=(192, 222, 244, 255))
		if x % 5 in (0, 1, 2):
			d.point((x, 2), fill=(128, 166, 202, 255))

	# Heavy gunmetal steel plate body (y=3..14)
	d.rectangle([0, 3, 31, 14], fill=(48, 60, 78, 255))
	d.line([(0, 3), (31, 3)], fill=(86, 108, 134, 255))
	d.line([(0, 14), (31, 14)], fill=(24, 32, 46, 255))
	# Vertical panel seam every 16 px & steel rivets
	for sx in (0, 16):
		d.line([(sx, 3), (sx, 14)], fill=(26, 34, 48, 255))
		d.line([(sx + 1, 4), (sx + 1, 13)], fill=(72, 90, 114, 255))
	for rx in (4, 12, 20, 28):
		d.rectangle([rx, 6, rx + 1, 7], fill=(144, 168, 194, 255))
		d.rectangle([rx, 11, rx + 1, 12], fill=(120, 144, 172, 255))

	# Amber/dark caution chevron trim along bottom girder (y=15..18)
	d.rectangle([0, 15, 31, 18], fill=(28, 34, 48, 255))
	for x in range(32):
		if ((x // 4) % 2) == 0:
			d.line([(x, 15), (x, 17)], fill=(232, 168, 42, 255))
	d.line([(0, 18), (31, 18)], fill=(18, 24, 34, 255))
	d.line([(0, 19), (31, 19)], fill=(14, 18, 28, 255))

	img.save(SPRITES_DIR / "bb_steel_deck.png")


def create_artillery_cannon() -> None:
	# 2. Cliffside Heavy Artillery Cannon (48x30, barrel facing left, bottom flush at y=29)
	img = Image.new("RGBA", (48, 30), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Reinforced recoil barrel pointing left (x=2..28, y=7..15)
	d.rectangle([2, 8, 28, 15], fill=(56, 68, 88, 255), outline=(18, 24, 36, 255))
	d.line([(3, 9), (27, 9)], fill=(116, 138, 166, 255))
	d.line([(3, 14), (27, 14)], fill=(34, 42, 58, 255))
	# Muzzle brake collar & glowing core
	d.rectangle([0, 7, 5, 16], fill=(42, 52, 70, 255), outline=(16, 20, 30, 255))
	d.line([(1, 10), (1, 13)], fill=(255, 140, 46, 255))
	# Barrel frost cap
	d.line([(8, 7), (22, 7)], fill=(224, 242, 255, 255))

	# Sloped armored turret shield (x=22..44, y=4..24)
	d.polygon(
		[(21, 24), (24, 6), (38, 4), (45, 10), (45, 24)],
		fill=(64, 78, 98, 255),
		outline=(18, 24, 36, 255),
	)
	d.polygon([(26, 7), (38, 5), (42, 9), (26, 9)], fill=(228, 242, 252, 255))
	# Rivets & warning optic LED
	for rx, ry in [(27, 14), (27, 20), (41, 14), (41, 20)]:
		d.point((rx, ry), fill=(154, 178, 204, 255))
	d.rectangle([32, 12, 36, 15], fill=(255, 72, 48, 255), outline=(42, 16, 22, 255))
	d.point((33, 13), fill=(255, 218, 164, 255))

	# Anchored base plinth flush at y=29
	d.rectangle([16, 24, 46, 29], fill=(38, 46, 62, 255), outline=(14, 18, 28, 255))
	d.line([(17, 25), (45, 25)], fill=(86, 102, 126, 255))
	for rx in (19, 28, 37, 43):
		d.point((rx, 27), fill=(224, 168, 48, 255))

	img.save(SPRITES_DIR / "bb_artillery_cannon.png")


def create_artillery_shell() -> None:
	# 3. High-Caliber Artillery Shell (24x12, pointing right by default)
	img = Image.new("RGBA", (24, 12), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Fiery propulsion wake (left tail x=0..7)
	d.polygon([(0, 6), (6, 2), (8, 6), (6, 9)], fill=(255, 128, 32, 220))
	d.polygon([(2, 6), (7, 4), (7, 8)], fill=(255, 232, 136, 245))

	# Heavy steel-amber casing & tapered warhead cone
	d.polygon(
		[(7, 2), (17, 2), (23, 5), (23, 6), (17, 9), (7, 9)],
		fill=(206, 64, 38, 255),
		outline=(40, 16, 20, 255),
	)
	d.rectangle([10, 3, 16, 8], fill=(72, 84, 104, 255))
	d.line([(8, 3), (17, 3)], fill=(252, 198, 98, 255))
	d.polygon([(17, 3), (22, 5), (22, 6), (17, 8)], fill=(255, 218, 112, 255))

	img.save(SPRITES_DIR / "bb_artillery_shell.png")


def create_artillery_reticle() -> None:
	# 4. Deck Impact Target Plate / Bracket (64x16)
	img = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Outer steel bracket corners
	d.rectangle([2, 4, 12, 15], fill=(42, 48, 64, 220), outline=(220, 68, 44, 255))
	d.rectangle([51, 4, 61, 15], fill=(42, 48, 64, 220), outline=(220, 68, 44, 255))
	# Central target glow strip
	d.rectangle([16, 11, 47, 15], fill=(232, 68, 42, 185))
	d.line([(20, 12), (43, 12)], fill=(255, 206, 84, 240))
	# Downward warning chevron triangle
	d.polygon([(26, 2), (37, 2), (32, 9)], fill=(255, 112, 48, 240), outline=(64, 18, 18, 255))

	img.save(SPRITES_DIR / "bb_artillery_reticle.png")


def create_searchlight_tower() -> None:
	# 5. Frosted Fortress Searchlight Mast (28x48, bottom flush at y=47)
	img = Image.new("RGBA", (28, 48), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Base concrete & steel anchor pad (y=42..47)
	d.rectangle([5, 42, 22, 47], fill=(44, 54, 70, 255), outline=(18, 24, 34, 255))
	d.line([(6, 42), (21, 42)], fill=(224, 240, 252, 255))

	# Lattice steel pylon struts (y=16..42)
	d.line([(9, 16), (9, 42)], fill=(68, 84, 108, 255), width=2)
	d.line([(17, 16), (17, 42)], fill=(54, 68, 88, 255), width=2)
	for y in range(18, 40, 6):
		d.line([(9, y), (17, y + 4)], fill=(96, 116, 144, 255))
		d.line([(17, y), (9, y + 4)], fill=(42, 54, 74, 255))

	# Pivoting searchlight drum facing slightly left-up (y=4..16)
	d.polygon(
		[(4, 6), (21, 3), (23, 14), (7, 16)],
		fill=(58, 72, 94, 255),
		outline=(18, 24, 36, 255),
	)
	# Snow frost cap & glowing cyan lens
	d.polygon([(6, 6), (20, 3), (21, 6), (7, 8)], fill=(230, 244, 255, 255))
	d.polygon([(3, 7), (7, 7), (8, 14), (4, 15)], fill=(196, 246, 255, 255))
	d.line([(4, 8), (5, 13)], fill=(255, 255, 255, 255))

	img.save(SPRITES_DIR / "bb_searchlight_tower.png")


if __name__ == "__main__":
	SPRITES_DIR.mkdir(parents=True, exist_ok=True)
	create_steel_deck_tile()
	create_artillery_cannon()
	create_artillery_shell()
	create_artillery_reticle()
	create_searchlight_tower()
	print("Generated Stage 12 Cliffside Battery sprites.")
