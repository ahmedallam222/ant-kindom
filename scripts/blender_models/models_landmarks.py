# Giant human landmarks: honey jar, wristwatch, bottle-cap arena, toy-block fortress.
from __future__ import annotations

import math

from meshlib import (
	bevel,
	cube,
	cylinder,
	empty,
	export_glb,
	lathe,
	material,
	out_path,
	parent,
	reset,
	set_origin,
	shade_smooth,
	sphere,
	tapered_tube,
	torus,
)


def build_honey_jar() -> str:
	reset()
	glass = material("HoneyGlass", (0.78, 0.92, 0.88), rough=0.05, spec=0.98, alpha=0.52, transmission=0.08, ior=1.5)
	honey = material("HoneyFill", (0.96, 0.52, 0.04), rough=0.16, spec=0.78, emit=(0.9, 0.42, 0.04), emit_str=0.18)
	metal = material("HoneyLid", (0.92, 0.74, 0.24), rough=0.26, metal=0.12, spec=0.78)
	paper = material("HoneyLabel", (0.95, 0.9, 0.74), rough=0.68, spec=0.18)
	wood = material("HoneyWood", (0.5, 0.3, 0.12), rough=0.56, spec=0.22)
	puddle_m = material("HoneyPuddle", (0.95, 0.55, 0.06), rough=0.08, spec=0.82, emit=(0.92, 0.48, 0.04), emit_str=0.3)

	root = empty("HoneyJar")
	outer = [
		(0.0, 0.0),
		(2.28, 0.0),
		(2.58, 0.18),
		(2.42, 0.55),
		(2.68, 0.95),
		(2.42, 1.35),
		(2.68, 1.75),
		(2.42, 2.15),
		(2.68, 2.55),
		(2.42, 2.95),
		(2.68, 3.35),
		(2.42, 3.75),
		(2.66, 4.15),
		(2.38, 4.6),
		(2.12, 5.15),
		(1.98, 5.6),
		(2.16, 6.05),
		(2.26, 6.38),
		(2.08, 6.58),
		(0.0, 6.58),
	]
	jar = lathe("JarGlass", outer, glass, segs=48, flutes=12, flute_amp=0.11)
	inner = [
		(0.0, 0.18),
		(2.12, 0.18),
		(2.32, 0.7),
		(2.16, 2.4),
		(2.32, 4.05),
		(1.98, 5.15),
		(1.76, 5.65),
		(1.9, 6.15),
		(0.0, 6.22),
	]
	fill = lathe("HoneyVolume", inner, honey, segs=28)
	label = lathe(
		"LabelBand",
		[(2.74, 2.28), (2.78, 2.28), (2.78, 3.92), (2.74, 3.92)],
		paper,
		segs=36,
		close_bottom=False,
		close_top=False,
	)
	drop = sphere("LabelDrop", (0.0, 2.8, 3.1), (0.32, 0.08, 0.42), honey, segs=12, rings=8)
	lid = lathe(
		"TwistLid",
		[(0.0, 0.0), (2.22, 0.0), (2.34, 0.1), (2.34, 0.62), (2.12, 0.78), (0.0, 0.78)],
		metal,
		segs=48,
		flutes=28,
		flute_amp=0.07,
	)
	lid.location = (-1.55, -0.85, 6.72)
	lid.rotation_euler = (math.radians(-22.0), math.radians(18.0), math.radians(-28.0))
	lid_rib = torus("LidRib", (-1.55, -0.85, 7.12), 2.2, 0.09, metal, major_seg=32, minor_seg=8)
	handle = tapered_tube(
		"DipperHandle",
		[(2.55, 1.35, 5.55), (3.35, 2.05, 6.55), (4.35, 2.75, 7.55), (5.25, 3.35, 8.25)],
		[0.18, 0.16, 0.13, 0.1],
		wood,
		segs=10,
	)
	head = lathe(
		"DipperHead",
		[(0.0, 0.0), (0.16, 0.05), (0.34, 0.22), (0.28, 0.4), (0.36, 0.58), (0.28, 0.76), (0.34, 0.94), (0.18, 1.12), (0.0, 1.22)],
		wood,
		segs=16,
	)
	head.location = (2.42, 1.22, 4.55)
	head.rotation_euler = (math.radians(18.0), math.radians(-22.0), math.radians(8.0))
	for i, z in enumerate((4.82, 5.04, 5.26, 5.48)):
		groove = torus(f"DipperGroove{i}", (2.5, 1.28, z), 0.33, 0.038, wood, major_seg=14, minor_seg=6)
		parent(groove, root)
	puddle = lathe(
		"HoneyPuddle",
		[(0.0, 0.0), (2.7, 0.0), (2.85, 0.04), (2.4, 0.1), (1.3, 0.14), (0.0, 0.16)],
		puddle_m,
		segs=24,
	)
	drip = sphere("HoneyDrip", (2.28, 0.22, 0.38), (0.26, 0.2, 0.5), honey, segs=10, rings=8)
	neck_ring = torus("JarMouth", (0.0, 0.0, 6.46), 2.16, 0.08, glass, major_seg=28, minor_seg=8)

	assembly = [jar, fill, label, drop, lid, lid_rib, handle, head, drip, neck_ring]
	for obj in assembly:
		parent(obj, root)
	root.rotation_euler = (math.radians(12.0), math.radians(3.0), math.radians(8.0))
	root.location = (0.0, 0.0, 0.28)
	puddle.location = (2.55, 0.55, 0.02)

	path = out_path("landmarks", "honey_jar.glb")
	export_glb(path)
	return path


def _hand(name: str, length: float, width: float, z: float, mat) -> object:
	obj = cube(name, (0.0, length * 0.42, z), (width, length, 0.055), mat)
	set_origin(obj, (0.0, 0.0, z))
	return obj


def _strap_curve(prefix: str, y0: float, y1: float, z0: float, droop: float, leather, stitch, root) -> None:
	steps = 9
	for i in range(steps):
		t = i / (steps - 1)
		y = y0 + (y1 - y0) * t
		z = z0 - droop * (t * t)
		rot = math.radians(-28.0 * t if y1 > y0 else 28.0 * t)
		seg = cube(f"{prefix}{i}", (0.0, y, z), (2.28, abs(y1 - y0) / steps + 0.18, 0.13), leather, rot=(rot, 0.0, 0.0))
		bevel(seg, 0.04, 2)
		shade_smooth(seg)
		parent(seg, root)
		for side in (-1.0, 1.0):
			st = cube(f"{prefix}St{side}{i}", (side * 1.02, y, z + 0.08), (0.05, 0.14, 0.03), stitch)
			parent(st, root)


def build_wristwatch() -> str:
	reset()
	steel = material("WatchSteel", (0.82, 0.84, 0.88), rough=0.16, metal=0.12, spec=0.92)
	gold = material("WatchGold", (0.9, 0.74, 0.28), rough=0.2, metal=0.14, spec=0.88)
	ivory = material("WatchFace", (0.95, 0.92, 0.82), rough=0.38, spec=0.32)
	leather = material("WatchLeather", (0.24, 0.12, 0.06), rough=0.66, spec=0.18)
	stitch = material("WatchStitch", (0.76, 0.6, 0.32), rough=0.5)
	glass = material("WatchCrystal", (0.78, 0.88, 0.92), rough=0.03, spec=0.98, alpha=0.22, transmission=0.85, ior=1.52)
	hand_m = material("WatchHands", (0.12, 0.12, 0.14), rough=0.26, metal=0.1)

	root = empty("Wristwatch")
	case = lathe(
		"WatchCase",
		[(0.0, 0.12), (4.35, 0.12), (4.58, 0.22), (4.62, 0.55), (4.4, 0.68), (0.0, 0.68)],
		steel,
		segs=40,
	)
	bevel(case, 0.04, 2)
	bezel = torus("WatchBezel", (0.0, 0.0, 0.7), 4.28, 0.2, steel, major_seg=40, minor_seg=10)
	face = cylinder("WatchDial", (0.0, 0.0, 0.7), 3.82, 0.05, ivory, verts=40)
	crystal = lathe(
		"WatchCrystal",
		[(0.0, 0.74), (3.9, 0.74), (3.98, 0.8), (3.7, 0.86), (0.0, 0.88)],
		glass,
		segs=36,
	)
	for i in range(12):
		a = i * math.tau / 12.0
		tick = cube(
			f"Tick{i}",
			(math.sin(a) * 3.28, math.cos(a) * 3.28, 0.76),
			(0.12 if i % 3 else 0.18, 0.4 if i % 3 else 0.56, 0.08),
			gold,
			rot=(0.0, 0.0, -a),
		)
		parent(tick, root)
	for sx in (-1.0, 1.0):
		for sy in (-1.0, 1.0):
			lug = cube(f"Lug{sx}{sy}", (sx * 1.2, sy * 4.62, 0.4), (0.62, 0.95, 0.26), steel)
			bevel(lug, 0.05, 2)
			parent(lug, root)
	crown = cylinder("Crown", (4.95, 0.0, 0.42), 0.26, 0.58, steel, verts=14, rot=(0.0, math.radians(90.0), 0.0))
	for i in range(10):
		a = i * math.tau / 10.0
		ridge = cube("CrownRidge", (4.95, math.cos(a) * 0.27, 0.42 + math.sin(a) * 0.27), (0.52, 0.045, 0.045), gold)
		parent(ridge, root)

	_strap_curve("StrapN", 5.15, 8.55, 0.28, 0.62, leather, stitch, root)
	_strap_curve("StrapS", -5.15, -8.75, 0.28, 0.7, leather, stitch, root)
	keeper = cube("Keeper", (0.0, 7.55, 0.22), (2.48, 0.28, 0.18), leather)
	for i, y in enumerate((-5.7, -6.45, -7.2, -7.95)):
		hole = cylinder(f"StrapHole{i}", (0.0, y, 0.18), 0.11, 0.16, leather, verts=8)
		parent(hole, root)
	buckle = torus("Buckle", (0.0, -9.15, 0.12), 0.62, 0.08, steel, major_seg=16, minor_seg=6, rot=(math.radians(90.0), 0.0, 0.0))
	pin = cube("BucklePin", (0.0, -9.15, 0.12), (0.07, 0.78, 0.07), steel)

	hour = _hand("HourHand", 2.25, 0.26, 0.82, hand_m)
	minute = _hand("MinuteHand", 3.2, 0.15, 0.88, hand_m)
	second = _hand("SecondHand", 3.5, 0.07, 0.94, gold)
	pinion = cylinder("CenterPin", (0.0, 0.0, 0.92), 0.16, 0.12, gold, verts=12)

	for obj in (case, bezel, face, crystal, crown, keeper, buckle, pin, hour, minute, second, pinion):
		parent(obj, root)

	path = out_path("landmarks", "wristwatch.glb")
	export_glb(path)
	return path


def build_bottle_cap() -> str:
	reset()
	metal = material("CapMetal", (0.78, 0.2, 0.12), rough=0.28, metal=0.12, spec=0.74)
	rim = material("CapRim", (0.84, 0.8, 0.72), rough=0.24, metal=0.14, spec=0.8)
	cream = material("CapEmblem", (0.95, 0.9, 0.74), rough=0.4, spec=0.28)
	paint = material("CapPaint", (0.76, 0.12, 0.08), rough=0.36, metal=0.08)
	wear = material("CapWear", (0.54, 0.48, 0.4), rough=0.55, metal=0.08)
	ink = material("CapInk", (0.55, 0.1, 0.08), rough=0.4)

	root = empty("BottleCap")
	wall = lathe(
		"CapSkirt",
		[
			(5.55, 0.0),
			(5.78, 0.08),
			(5.58, 0.32),
			(5.82, 0.62),
			(5.56, 0.92),
			(5.8, 1.22),
			(5.52, 1.48),
			(5.18, 1.62),
		],
		metal,
		segs=84,
		flutes=21,
		flute_amp=0.18,
		close_bottom=False,
		close_top=False,
	)
	lip = lathe(
		"CapLip",
		[(5.32, 0.0), (5.9, 0.0), (5.94, 0.12), (5.36, 0.16)],
		rim,
		segs=84,
		flutes=21,
		flute_amp=0.16,
		close_bottom=False,
		close_top=False,
	)
	rim_top = lathe(
		"CapTopRim",
		[(4.85, 1.52), (5.58, 1.52), (5.66, 1.66), (4.88, 1.7), (4.85, 1.52)],
		paint,
		segs=64,
		close_bottom=False,
		close_top=False,
	)
	floor = cylinder("CapPit", (0.0, 0.0, 0.08), 5.05, 0.1, wear, verts=42)
	inner = cylinder("CapInner", (0.0, 0.0, 0.16), 4.7, 0.04, cream, verts=36)
	emblem = cylinder("CapBadge", (0.0, 0.0, 0.2), 1.85, 0.05, paint, verts=28)
	badge = cylinder("CapBadgeCore", (0.0, 0.0, 0.24), 1.15, 0.04, cream, verts=24)
	star = sphere("CapStar", (0.0, 0.0, 0.28), (0.42, 0.42, 0.06), ink, segs=10, rings=6)
	gate_l = cube("GateL", (-1.15, 5.35, 0.7), (0.18, 0.7, 1.2), rim)
	gate_r = cube("GateR", (1.15, 5.35, 0.7), (0.18, 0.7, 1.2), rim)
	for obj in (wall, lip, rim_top, floor, inner, emblem, badge, star, gate_l, gate_r):
		parent(obj, root)

	path = out_path("landmarks", "bottle_cap.glb")
	export_glb(path)
	return path


_GLYPHS = {
	"A": [
		"01110",
		"10001",
		"10001",
		"11111",
		"10001",
		"10001",
		"10001",
	],
	"B": [
		"11110",
		"10001",
		"10001",
		"11110",
		"10001",
		"10001",
		"11110",
	],
	"C": [
		"01110",
		"10001",
		"10000",
		"10000",
		"10000",
		"10001",
		"01110",
	],
}


def _letter(name: str, kind: str, loc, color) -> None:
	mat = material(name + "Ink", color, rough=0.38, spec=0.28)
	x, y, z = loc
	# Front faces look toward +Y; from that camera +X is viewer's left, so mirror.
	flip = 1.0 if y < 0.0 else -1.0
	rows = _GLYPHS[kind]
	cell = 0.13
	origin_x = x - 2.0 * cell * flip
	origin_z = z + 3.0 * cell
	n = 0
	for r, row in enumerate(rows):
		for c, bit in enumerate(row):
			if bit != "1":
				continue
			px = origin_x + c * cell * flip
			pz = origin_z - r * cell
			cube(f"{name}{n}", (px, y, pz), (cell * 0.92, 0.1, cell * 0.92), mat)
			n += 1


def build_toy_blocks() -> str:
	reset()
	wood = material("BlockWood", (0.76, 0.56, 0.3), rough=0.54, spec=0.24)
	frame = material("BlockFrame", (0.5, 0.32, 0.13), rough=0.6)
	cols = [
		(0.86, 0.28, 0.24),
		(0.92, 0.74, 0.22),
		(0.24, 0.48, 0.82),
		(0.28, 0.66, 0.38),
	]
	letters = ["A", "B", "C"]
	# Climbable fortress: A and B form a tunnel, C sits on the bridge without blocking the camera.
	offsets = [(-1.85, 0.0, 1.15), (1.85, 0.0, 1.15), (0.0, 0.0, 3.35)]
	root = empty("ToyBlocks")
	for i, off in enumerate(offsets):
		body = cube(f"Block{i}", off, (2.3, 2.3, 2.1), wood)
		bevel(body, 0.18, 3)
		shade_smooth(body, 50.0)
		parent(body, root)
		for face, fy in (("F", 1.14), ("B", -1.14)):
			fr = cube(f"Frame{i}{face}", (off[0], off[1] + fy, off[2]), (1.78, 0.07, 1.58), frame)
			parent(fr, root)
			tile = cube(
				f"Tile{i}{face}",
				(off[0], off[1] + fy + (0.05 if fy > 0 else -0.05), off[2]),
				(1.44, 0.05, 1.24),
				material(f"Tile{i}{face}", cols[i], rough=0.4),
			)
			parent(tile, root)
		_letter(f"Letter{i}F", letters[i], (off[0], off[1] + 1.32, off[2] + 0.04), (0.1, 0.07, 0.04))
		_letter(f"Letter{i}B", letters[i], (off[0], off[1] - 1.32, off[2] + 0.04), (0.1, 0.07, 0.04))
	plank = cube("Bridge", (0.0, 0.0, 2.28), (5.4, 1.7, 0.22), wood)
	bevel(plank, 0.05, 2)
	parent(plank, root)
	rail = cube("Rail", (0.0, 0.92, 2.52), (5.1, 0.16, 0.16), frame)
	parent(rail, root)
	step = cube("Step", (0.0, -1.55, 0.28), (1.5, 0.7, 0.42), wood)
	bevel(step, 0.06, 2)
	parent(step, root)

	path = out_path("landmarks", "toy_blocks.glb")
	export_glb(path)
	return path


def build_all() -> list:
	return [build_honey_jar(), build_wristwatch(), build_bottle_cap(), build_toy_blocks()]


if __name__ == "__main__":
	build_all()
