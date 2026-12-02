"""Generate original Summit Fortress Citadel pixel-art sprites for Bullet Betrayal World 3 Finale (Stage 15)."""

from pathlib import Path
from PIL import Image, ImageDraw

SPRITES_DIR = Path("c:/AntiGravity/Games/rage_bait/assets/sprites")


def create_summit_core() -> None:
	# Armored Citadel Defense Pylon Core (64x72)
	img = Image.new("RGBA", (64, 72), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Upper frozen crown spire & twin antenna masts
	for mx in (14, 49):
		d.rectangle([mx - 1, 2, mx + 1, 14], fill=(82, 102, 130, 255), outline=(14, 18, 28, 255))
		d.point((mx, 1), fill=(196, 236, 255, 255))
	d.polygon([(24, 14), (39, 14), (35, 4), (28, 4)], fill=(58, 72, 96, 255), outline=(16, 22, 34, 255))
	d.line([(29, 5), (34, 5)], fill=(230, 246, 255, 255))

	# Side stabilizer wings
	d.polygon([(4, 20), (16, 16), (16, 52), (6, 46)], fill=(44, 56, 74, 255), outline=(14, 18, 28, 255))
	d.polygon([(59, 20), (47, 16), (47, 52), (57, 46)], fill=(44, 56, 74, 255), outline=(14, 18, 28, 255))
	d.line([(6, 20), (14, 18)], fill=(196, 236, 255, 255))
	d.line([(49, 18), (57, 20)], fill=(196, 236, 255, 255))

	# Main armored octagon chassis (x=15..48, y=14..58)
	d.rectangle([15, 14, 48, 58], fill=(50, 62, 82, 255), outline=(14, 20, 30, 255))
	d.line([(16, 15), (47, 15)], fill=(112, 138, 168, 255))
	d.line([(16, 16), (47, 16)], fill=(216, 240, 255, 255))

	# Central containment bay recess (x=21..42, y=22..48)
	d.rectangle([21, 22, 42, 48], fill=(18, 24, 36, 255), outline=(88, 108, 136, 255))
	for ry in (25, 45):
		for rx in (18, 45):
			d.point((rx, ry), fill=(154, 180, 208, 255))

	# Bottom hazard chevron skirt (y=58..64) & lower thruster cone (y=65..71)
	d.rectangle([15, 58, 48, 64], fill=(24, 28, 40, 255))
	for x in range(16, 48):
		if ((x // 4) % 2) == 0:
			d.line([(x, 59), (x, 63)], fill=(238, 174, 44, 255))
	d.polygon([(22, 64), (41, 64), (36, 71), (27, 71)], fill=(38, 48, 66, 255), outline=(14, 18, 28, 255))

	img.save(SPRITES_DIR / "bb_summit_core.png")


def create_citadel_banner() -> None:
	# Snow-dusted Citadel Fortress war banner (24x48)
	img = Image.new("RGBA", (24, 48), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)

	# Steel mounting rod & snow cap (y=2..6)
	d.rectangle([1, 3, 22, 6], fill=(54, 68, 90, 255), outline=(14, 18, 28, 255))
	d.line([(2, 2), (21, 2)], fill=(232, 246, 255, 255))

	# Swallowtail banner cloth (x=4..19, y=7..44)
	d.polygon([(4, 7), (19, 7), (19, 44), (12, 36), (4, 44)], fill=(138, 28, 42, 255), outline=(36, 12, 18, 255))
	d.line([(6, 8), (6, 40)], fill=(178, 46, 62, 255))
	d.line([(17, 8), (17, 40)], fill=(96, 18, 30, 255))

	# Gold mountain crest emblem (x=9..14, y=15..25)
	d.polygon([(8, 24), (11, 15), (15, 24)], fill=(244, 198, 72, 255))
	d.point((11, 16), fill=(240, 252, 255, 255))

	img.save(SPRITES_DIR / "bb_citadel_banner.png")


def main() -> None:
	create_summit_core()
	create_citadel_banner()
	print("Generated Stage 15 sprites successfully.")


if __name__ == "__main__":
	main()
