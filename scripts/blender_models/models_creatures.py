# Bosses and signature open-world creatures.
from __future__ import annotations

import math

from meshlib import (
	cube,
	cylinder,
	empty,
	export_glb,
	icosphere,
	lathe,
	material,
	out_path,
	parent,
	reset,
	roughen,
	sphere,
	spiral_shell,
	subsurf,
	tapered_tube,
	torus,
	tube_along,
)


def _legs_insect(root, mat, n_pairs: int, scale: float, z: float = 0.18) -> None:
	for row in range(n_pairs):
		y = (0.18 - row * 0.16) * scale
		for sx in (-1.0, 1.0):
			pts = [
				(sx * 0.10 * scale, y, z * scale),
				(sx * 0.30 * scale, y + 0.05 * scale, (z + 0.14) * scale),
				(sx * 0.46 * scale, y - 0.02 * scale, 0.03 * scale),
			]
			parent(tube_along(f"Leg{row}{sx}", pts, 0.02 * scale, mat, segs=6), root)


def build_mantis() -> str:
	reset()
	petal = material("MantisPetal", (0.97, 0.78, 0.86), rough=0.32, spec=0.44)
	leaf = material("MantisLeaf", (0.62, 0.84, 0.5), rough=0.4)
	eye = material("MantisEye", (0.18, 0.42, 0.22), rough=0.08, spec=0.9)
	wing = material("MantisWing", (0.94, 0.92, 0.8), rough=0.22, alpha=0.5, spec=0.55)
	root = empty("OrchidMantis")
	head = sphere("Head", (0.0, 0.78, 0.54), (0.46, 0.12, 0.13), petal, segs=16, rings=10)
	subsurf(head, 1)
	parent(head, root)
	parent(sphere("Snout", (0.0, 0.92, 0.42), (0.05, 0.12, 0.045), petal, segs=8, rings=6), root)
	parent(cube("Chin", (0.0, 0.86, 0.36), (0.07, 0.08, 0.07), petal), root)
	for sx in (-1.0, 1.0):
		parent(sphere(f"Eye{sx}", (sx * 0.34, 0.74, 0.6), (0.13, 0.11, 0.12), eye, segs=12, rings=8), root)
		parent(
			tapered_tube(f"Ant{sx}", [(sx * 0.04, 0.82, 0.64), (sx * 0.1, 1.0, 0.78), (sx * 0.14, 1.16, 0.7)], [0.014, 0.01, 0.007], leaf, 5),
			root,
		)
	neck = lathe("Prothorax", [(0.0, -0.38), (0.08, -0.34), (0.1, 0.0), (0.08, 0.34), (0.0, 0.38)], petal, segs=12)
	neck.rotation_euler = (1.5708, 0.0, 0.0)
	neck.location = (0.0, 0.26, 0.46)
	parent(neck, root)
	parent(sphere("Thorax", (0.0, -0.08, 0.40), (0.16, 0.18, 0.13), petal, segs=12, rings=8), root)
	abd = sphere("Abdomen", (0.0, -0.5, 0.34), (0.28, 0.42, 0.12), petal, segs=16, rings=10)
	subsurf(abd, 1)
	parent(abd, root)
	for i, y in enumerate((-0.32, -0.50, -0.68)):
		for sx in (-1.0, 1.0):
			lobe = sphere(f"Lobe{i}{sx}", (sx * 0.28, y, 0.34), (0.15, 0.16, 0.04), petal, segs=10, rings=6)
			parent(lobe, root)
	# Classic praying pose: coxa up, femur forward, tibia folded back with spines.
	for sx in (-1.0, 1.0):
		parent(
			tapered_tube(
				f"Scythe{sx}",
				[
					(sx * 0.12, 0.22, 0.4),
					(sx * 0.18, 0.42, 0.62),
					(sx * 0.42, 0.7, 0.58),
					(sx * 0.28, 0.98, 0.28),
					(sx * 0.08, 0.86, 0.18),
				],
				[0.07, 0.09, 0.065, 0.04, 0.016],
				petal,
				7,
			),
			root,
		)
		for k in range(6):
			parent(cube(f"Spine{sx}{k}", (sx * (0.34 - k * 0.03), 0.78 + k * 0.03, 0.34 - k * 0.02), (0.018, 0.018, 0.12), petal), root)
		parent(sphere(f"LegLobe{sx}", (sx * 0.24, 0.52, 0.56), (0.1, 0.14, 0.028), petal, segs=8, rings=5), root)
	_legs_insect(root, leaf, 2, 1.35, z=0.24)
	for sx in (-1.0, 1.0):
		w = sphere(f"Wing{sx}", (sx * 0.1, -0.36, 0.48), (0.13, 0.44, 0.016), wing, segs=12, rings=6)
		parent(w, root)
	path = out_path("creatures", "boss_orchid_mantis.glb")
	export_glb(path)
	return path


def build_frog() -> str:
	reset()
	skin = material("FrogSkin", (0.28, 0.5, 0.16), rough=0.16, spec=0.78)
	spot = material("FrogSpot", (0.08, 0.18, 0.06), rough=0.3)
	belly = material("FrogBelly", (0.82, 0.76, 0.38), rough=0.34)
	eye = material("FrogEye", (0.98, 0.84, 0.12), rough=0.06, spec=0.92)
	pupil = material("FrogPupil", (0.03, 0.03, 0.02), rough=0.16)
	root = empty("PondFrog")
	body = icosphere("Body", (0.0, -0.12, 0.26), (0.58, 0.72, 0.24), skin, subdiv=2)
	roughen(body, 0.014, 3)
	parent(body, root)
	parent(sphere("Belly", (0.0, -0.02, 0.12), (0.42, 0.5, 0.1), belly, segs=14, rings=8), root)
	head = sphere("Head", (0.0, 0.52, 0.28), (0.62, 0.4, 0.18), skin, segs=18, rings=12)
	parent(head, root)
	parent(sphere("Snout", (0.0, 0.82, 0.22), (0.42, 0.22, 0.1), skin, segs=12, rings=8), root)
	parent(sphere("Jaw", (0.0, 0.7, 0.14), (0.54, 0.3, 0.08), belly, segs=14, rings=8), root)
	parent(cube("Mouth", (0.0, 0.96, 0.18), (0.78, 0.04, 0.028), spot), root)
	throat = sphere("Throat", (0.0, 0.48, 0.1), (0.32, 0.26, 0.16), belly, segs=12, rings=8)
	parent(throat, root)
	for sx in (-1.0, 1.0):
		parent(sphere(f"EyeBump{sx}", (sx * 0.26, 0.5, 0.46), (0.18, 0.16, 0.14), skin, segs=12, rings=8), root)
		parent(sphere(f"Eye{sx}", (sx * 0.26, 0.52, 0.58), (0.15, 0.15, 0.15), eye, segs=14, rings=10), root)
		parent(sphere(f"Pupil{sx}", (sx * 0.26, 0.64, 0.6), (0.07, 0.028, 0.05), pupil, segs=8, rings=6), root)
		# Folded hind leg: thick thigh back, high knee, shin forward, webbed foot.
		parent(
			tapered_tube(
				f"Hind{sx}",
				[
					(sx * 0.28, -0.18, 0.22),
					(sx * 0.72, -0.52, 0.38),
					(sx * 0.98, -0.18, 0.2),
					(sx * 0.78, 0.18, 0.07),
					(sx * 0.96, 0.48, 0.03),
				],
				[0.18, 0.15, 0.1, 0.07, 0.048],
				skin,
				8,
			),
			root,
		)
		web = sphere(f"Web{sx}", (sx * 1.02, 0.56, 0.02), (0.28, 0.26, 0.018), skin, segs=12, rings=6)
		parent(web, root)
		for t in range(4):
			parent(
				tube_along(
					f"Toe{sx}{t}",
					[(sx * 0.96, 0.5, 0.028), (sx * (1.12 + t * 0.03), 0.74 - t * 0.1, 0.016)],
					0.018,
					skin,
					5,
				),
				root,
			)
		parent(
			tapered_tube(
				f"Fore{sx}",
				[(sx * 0.3, 0.28, 0.18), (sx * 0.46, 0.5, 0.08), (sx * 0.4, 0.7, 0.03)],
				[0.055, 0.04, 0.028],
				skin,
				6,
			),
			root,
		)
		parent(sphere(f"Hand{sx}", (sx * 0.4, 0.74, 0.025), (0.08, 0.1, 0.02), skin, segs=8, rings=5), root)
	for i, p in enumerate(((-0.22, -0.18, 0.46), (0.2, -0.02, 0.48), (0.0, -0.36, 0.44), (-0.14, 0.16, 0.42), (0.16, -0.26, 0.44), (0.08, 0.22, 0.4), (-0.08, 0.58, 0.4))):
		parent(sphere(f"Spot{i}", p, (0.1, 0.12, 0.03), spot, segs=8, rings=5), root)
	path = out_path("creatures", "boss_pond_frog.glb")
	export_glb(path)
	return path


def build_spider() -> str:
	reset()
	body = material("SpiderBody", (0.14, 0.1, 0.08), rough=0.5)
	abd = material("SpiderAbd", (0.36, 0.18, 0.11), rough=0.46)
	eye = material("SpiderEye", (0.03, 0.03, 0.04), rough=0.05, spec=0.98)
	mark = material("SpiderMark", (0.8, 0.56, 0.18), rough=0.38)
	root = empty("JumpingSpider")
	ceph = sphere("Cephalothorax", (0.0, 0.16, 0.28), (0.3, 0.32, 0.22), body, segs=14, rings=10)
	subsurf(ceph, 1)
	parent(ceph, root)
	parent(sphere("Abdomen", (0.0, -0.38, 0.28), (0.32, 0.4, 0.24), abd, segs=14, rings=10), root)
	parent(sphere("Pattern", (0.0, -0.38, 0.48), (0.13, 0.22, 0.04), mark, segs=10, rings=6), root)
	for sx, r, y, z in (
		(-0.1, 0.1, 0.46, 0.38),
		(0.1, 0.1, 0.46, 0.38),
		(-0.22, 0.045, 0.38, 0.36),
		(0.22, 0.045, 0.38, 0.36),
		(-0.14, 0.034, 0.34, 0.48),
		(0.14, 0.034, 0.34, 0.48),
	):
		parent(sphere(f"Eye{sx}{y}", (sx, y, z), (r, r, r), eye, segs=8, rings=6), root)
	for sx in (-1.0, 1.0):
		parent(sphere(f"Palp{sx}", (sx * 0.1, 0.46, 0.18), (0.07, 0.11, 0.055), body, segs=8, rings=6), root)
	for row in range(4):
		y = 0.24 - row * 0.16
		for sx in (-1.0, 1.0):
			parent(
				tapered_tube(
					f"Leg{row}{sx}",
					[
						(sx * 0.2, y, 0.24),
						(sx * 0.4, y + 0.08, 0.5),
						(sx * 0.64, y + 0.02, 0.34),
						(sx * 0.84, y - 0.06, 0.03),
					],
					[0.032, 0.026, 0.018, 0.011],
					body,
					6,
				),
				root,
			)
	path = out_path("creatures", "jumping_spider.glb")
	export_glb(path)
	return path


def build_rhino() -> str:
	reset()
	shell = material("RhinoShell", (0.28, 0.11, 0.04), rough=0.16, spec=0.82, metal=0.06)
	pron = material("RhinoPronotum", (0.38, 0.16, 0.07), rough=0.22, spec=0.72)
	horn = material("RhinoHorn", (0.14, 0.06, 0.03), rough=0.26)
	suture = material("RhinoSuture", (0.12, 0.05, 0.02), rough=0.3)
	root = empty("RhinoBeetle")
	ely = sphere("Elytra", (0.0, -0.12, 0.3), (0.48, 0.6, 0.26), shell, segs=18, rings=12)
	subsurf(ely, 1)
	parent(ely, root)
	parent(cube("Suture", (0.0, -0.12, 0.54), (0.03, 1.05, 0.03), suture), root)
	parent(sphere("Pronotum", (0.0, 0.36, 0.34), (0.4, 0.28, 0.2), pron, segs=14, rings=10), root)
	parent(sphere("Head", (0.0, 0.58, 0.26), (0.18, 0.14, 0.13), pron, segs=10, rings=8), root)
	parent(
		tapered_tube(
			"CephalicHorn",
			[(0.0, 0.62, 0.34), (0.0, 0.78, 0.58), (0.0, 0.7, 0.88), (0.0, 0.5, 1.08)],
			[0.12, 0.095, 0.06, 0.022],
			horn,
			10,
		),
		root,
	)
	parent(
		tapered_tube("ThoracicHorn", [(0.0, 0.34, 0.52), (0.0, 0.54, 0.78), (0.0, 0.68, 0.96)], [0.11, 0.07, 0.024], horn, 10),
		root,
	)
	_legs_insect(root, horn, 3, 1.45, z=0.16)
	path = out_path("creatures", "rhino_beetle.glb")
	export_glb(path)
	return path


def build_wasp() -> str:
	reset()
	yellow = material("WaspYellow", (0.94, 0.76, 0.12), rough=0.36)
	black = material("WaspBlack", (0.07, 0.06, 0.05), rough=0.38)
	wing = material("WaspWing", (0.86, 0.91, 0.96), rough=0.1, alpha=0.38, spec=0.75)
	root = empty("Wasp")
	parent(sphere("Head", (0.0, 0.36, 0.24), (0.11, 0.1, 0.1), black, segs=10, rings=8), root)
	parent(sphere("Thorax", (0.0, 0.14, 0.24), (0.13, 0.15, 0.12), yellow, segs=12, rings=8), root)
	parent(cylinder("Waist", (0.0, -0.04, 0.24), 0.032, 0.14, black, verts=8, rot=(math.radians(90), 0, 0)), root)
	for i, y in enumerate((-0.18, -0.28, -0.38, -0.48)):
		parent(sphere(f"Abd{i}", (0.0, y, 0.24), (0.12 - i * 0.014, 0.075, 0.11 - i * 0.012), yellow if i % 2 == 0 else black, segs=10, rings=6), root)
	parent(sphere("Stinger", (0.0, -0.56, 0.22), (0.03, 0.06, 0.03), black, segs=6, rings=4), root)
	for sx in (-1.0, 1.0):
		parent(sphere(f"Wing{sx}", (sx * 0.18, 0.02, 0.36), (0.2, 0.32, 0.012), wing, segs=10, rings=6), root)
		parent(tapered_tube(f"Ant{sx}", [(sx * 0.03, 0.42, 0.28), (sx * 0.07, 0.54, 0.36), (sx * 0.08, 0.6, 0.32)], [0.012, 0.01, 0.007], black, 5), root)
		parent(tube_along(f"Mand{sx}", [(sx * 0.03, 0.42, 0.18), (sx * 0.06, 0.5, 0.16)], 0.012, black, 5), root)
	_legs_insect(root, black, 3, 0.9, z=0.14)
	path = out_path("creatures", "wasp.glb")
	export_glb(path)
	return path


def build_ladybug() -> str:
	reset()
	red = material("LadyRed", (0.84, 0.12, 0.1), rough=0.18, spec=0.8)
	black = material("LadyBlack", (0.05, 0.04, 0.04), rough=0.32)
	root = empty("Ladybug")
	shell = sphere("Shell", (0.0, 0.0, 0.18), (0.32, 0.36, 0.2), red, segs=16, rings=12)
	subsurf(shell, 1)
	parent(shell, root)
	parent(sphere("Pronotum", (0.0, 0.26, 0.17), (0.2, 0.13, 0.11), black, segs=12, rings=8), root)
	parent(sphere("Head", (0.0, 0.38, 0.13), (0.09, 0.08, 0.07), black, segs=8, rings=6), root)
	spots = [(-0.12, 0.06), (0.12, 0.06), (-0.14, -0.1), (0.14, -0.1), (0.0, -0.2), (-0.07, -0.02), (0.07, -0.02)]
	for i, (x, y) in enumerate(spots):
		parent(sphere(f"Spot{i}", (x, y, 0.34), (0.05, 0.05, 0.022), black, segs=8, rings=5), root)
	_legs_insect(root, black, 3, 0.75, z=0.08)
	path = out_path("creatures", "ladybug.glb")
	export_glb(path)
	return path


def build_aphid() -> str:
	reset()
	body = material("AphidBody", (0.6, 0.84, 0.3), rough=0.26, alpha=0.86, spec=0.55, transmission=0.18)
	leg = material("AphidLeg", (0.38, 0.54, 0.18), rough=0.42)
	root = empty("Aphid")
	pear = lathe(
		"Body",
		[(0.0, -0.16), (0.08, -0.14), (0.12, -0.04), (0.11, 0.06), (0.07, 0.14), (0.0, 0.16)],
		body,
		segs=12,
	)
	pear.rotation_euler = (1.5708, 0.0, 0.0)
	pear.location = (0.0, 0.0, 0.11)
	parent(pear, root)
	parent(sphere("Head", (0.0, 0.16, 0.11), (0.06, 0.05, 0.05), body, segs=8, rings=6), root)
	for sx in (-1.0, 1.0):
		parent(tapered_tube(f"Cornicle{sx}", [(sx * 0.05, -0.12, 0.16), (sx * 0.08, -0.2, 0.24)], [0.014, 0.008], leg, 5), root)
		parent(tube_along(f"Ant{sx}", [(sx * 0.02, 0.18, 0.13), (sx * 0.06, 0.28, 0.18)], 0.008, leg, 5), root)
	_legs_insect(root, leg, 3, 0.48, z=0.06)
	path = out_path("creatures", "aphid.glb")
	export_glb(path)
	return path


def build_snail() -> str:
	reset()
	shell_m = material("SnailShell", (0.66, 0.42, 0.18), rough=0.36)
	band = material("SnailBand", (0.38, 0.22, 0.09), rough=0.44)
	foot = material("SnailFoot", (0.76, 0.66, 0.44), rough=0.52)
	root = empty("Snail")
	shell = spiral_shell("Shell", shell_m, turns=3.2, steps=64, start_r=0.048, growth=0.09)
	shell.location = (0.0, -0.1, 0.26)
	shell.rotation_euler = (math.radians(78.0), math.radians(18.0), 0.0)
	parent(shell, root)
	band_shell = spiral_shell("ShellBand", band, turns=3.2, steps=48, start_r=0.045, growth=0.09)
	band_shell.scale = (0.86, 0.86, 0.86)
	band_shell.location = (0.0, -0.1, 0.26)
	band_shell.rotation_euler = (math.radians(78.0), math.radians(18.0), 0.0)
	parent(band_shell, root)
	foot_m = lathe("Foot", [(0.0, 0.0), (0.12, 0.0), (0.16, 0.04), (0.12, 0.08), (0.0, 0.09)], foot, segs=14)
	foot_m.scale = (1.35, 3.6, 1.05)
	foot_m.location = (0.0, 0.18, 0.0)
	parent(foot_m, root)
	parent(sphere("Head", (0.0, 0.62, 0.1), (0.1, 0.1, 0.07), foot, segs=10, rings=7), root)
	for sx in (-1.0, 1.0):
		parent(tapered_tube(f"Stalk{sx}", [(sx * 0.035, 0.64, 0.13), (sx * 0.08, 0.7, 0.38)], [0.016, 0.012], foot, 6), root)
		parent(sphere(f"Eye{sx}", (sx * 0.08, 0.7, 0.4), (0.028, 0.028, 0.028), material("SnailEye", (0.08, 0.06, 0.05), rough=0.18), segs=8, rings=6), root)
		parent(tapered_tube(f"Tentacle{sx}", [(sx * 0.03, 0.66, 0.08), (sx * 0.07, 0.78, 0.06)], [0.012, 0.008], foot, 5), root)
	path = out_path("creatures", "snail.glb")
	export_glb(path)
	return path


def build_pill_bug() -> str:
	reset()
	plate = material("PillPlate", (0.3, 0.32, 0.34), rough=0.38, metal=0.18)
	dark = material("PillDark", (0.15, 0.16, 0.17), rough=0.44)
	root = empty("PillBug")
	for i in range(9):
		y = 0.28 - i * 0.07
		w = 0.18 - abs(i - 4) * 0.012
		seg = lathe(
			f"Plate{i}",
			[(0.0, -0.03), (w, -0.02), (w * 1.02, 0.02), (w * 0.7, 0.08), (0.0, 0.1)],
			plate if i % 2 == 0 else dark,
			segs=12,
		)
		seg.rotation_euler = (1.5708, 0.0, 0.0)
		seg.location = (0.0, y, 0.1)
		parent(seg, root)
	parent(sphere("Head", (0.0, 0.34, 0.08), (0.11, 0.07, 0.06), dark, segs=8, rings=6), root)
	path = out_path("creatures", "pill_bug.glb")
	export_glb(path)
	return path


def build_caterpillar() -> str:
	reset()
	green = material("CatGreen", (0.4, 0.7, 0.2), rough=0.48)
	stripe = material("CatStripe", (0.88, 0.8, 0.22), rough=0.42)
	head_m = material("CatHead", (0.3, 0.48, 0.14), rough=0.38)
	root = empty("Caterpillar")
	for i in range(9):
		y = 0.32 - i * 0.09
		r = 0.1 if i not in (0, 8) else 0.08
		seg = sphere(f"Seg{i}", (0.0, y, 0.11), (r, 0.065, r), green, segs=10, rings=7)
		parent(seg, root)
		parent(torus(f"Ridge{i}", (0.0, y, 0.11), r * 0.96, 0.014, stripe, major_seg=10, minor_seg=5, rot=(math.radians(90), 0, 0)), root)
	parent(sphere("Head", (0.0, 0.44, 0.12), (0.09, 0.08, 0.09), head_m, segs=10, rings=7), root)
	for sx in (-1.0, 1.0):
		parent(sphere(f"Eye{sx}", (sx * 0.045, 0.5, 0.15), (0.016, 0.016, 0.016), material("CatEye", (0.05, 0.05, 0.04)), segs=6, rings=4), root)
	path = out_path("creatures", "caterpillar.glb")
	export_glb(path)
	return path


def build_all() -> list:
	return [
		build_mantis(),
		build_frog(),
		build_spider(),
		build_rhino(),
		build_wasp(),
		build_ladybug(),
		build_aphid(),
		build_snail(),
		build_pill_bug(),
		build_caterpillar(),
	]


if __name__ == "__main__":
	build_all()
