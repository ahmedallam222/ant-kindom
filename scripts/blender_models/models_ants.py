# Hero ant and colony / rival castes. Authored facing Blender +Y (Godot -Z).
from __future__ import annotations

from meshlib import (
	deform_sphere_heart,
	empty,
	export_glb,
	lathe,
	material,
	out_path,
	parent,
	reset,
	sphere,
	subsurf,
	tapered_tube,
	tube_along,
)


def _ant(
	filename: str,
	chitin: tuple,
	gaster: tuple,
	trim: tuple,
	eye: tuple,
	scale: float = 1.0,
	head_w: float = 1.0,
	mandible: float = 1.0,
	leg_len: float = 1.0,
	armor: bool = False,
	glow: float = 0.0,
) -> str:
	reset()
	body_m = material(filename + "Body", chitin, rough=0.28, spec=0.58)
	gast_m = material(filename + "Gaster", gaster, rough=0.24, spec=0.62, emit=gaster if glow > 0.0 else None, emit_str=glow)
	trim_m = material(filename + "Trim", trim, rough=0.22, metal=0.18, spec=0.62)
	eye_m = material(filename + "Eye", eye, rough=0.06, spec=0.95)
	leg_m = material(filename + "Leg", tuple(c * 0.72 for c in chitin), rough=0.38)

	root = empty("Ant")
	s = scale
	# Heart-shaped head capsule facing +Y.
	head = sphere("Head", (0.0, 0.42 * s, 0.30 * s), (0.145 * s * head_w, 0.13 * s, 0.12 * s), body_m, segs=16, rings=12)
	deform_sphere_heart(head)
	subsurf(head, 1)
	parent(head, root)
	clypeus = sphere("Clypeus", (0.0, 0.52 * s, 0.27 * s), (0.07 * s * head_w, 0.05 * s, 0.05 * s), trim_m, segs=10, rings=6)
	parent(clypeus, root)
	for sx in (-1.0, 1.0):
		eye_o = sphere(f"Eye{sx}", (sx * 0.09 * s * head_w, 0.47 * s, 0.35 * s), (0.038 * s, 0.045 * s, 0.042 * s), eye_m, segs=10, rings=8)
		parent(eye_o, root)
		md = tapered_tube(
			f"Mandible{sx}",
			[
				(sx * 0.035 * s, 0.52 * s, 0.25 * s),
				(sx * 0.08 * s * mandible, 0.60 * s, 0.23 * s),
				(sx * 0.05 * s * mandible, 0.68 * s * mandible, 0.22 * s),
				(sx * 0.015 * s, 0.72 * s * mandible, 0.22 * s),
			],
			[0.02 * s * mandible, 0.018 * s * mandible, 0.013 * s * mandible, 0.007 * s],
			trim_m,
			segs=6,
		)
		parent(md, root)
		# Elbowed antenna: scape then funiculus.
		ant = tapered_tube(
			f"Antenna{sx}",
			[
				(sx * 0.035 * s, 0.48 * s, 0.37 * s),
				(sx * 0.07 * s, 0.58 * s, 0.48 * s),
				(sx * 0.12 * s, 0.64 * s, 0.44 * s),
				(sx * 0.17 * s, 0.72 * s, 0.38 * s),
				(sx * 0.20 * s, 0.78 * s, 0.34 * s),
			],
			[0.014 * s, 0.012 * s, 0.011 * s, 0.010 * s, 0.008 * s],
			leg_m,
			segs=6,
		)
		parent(ant, root)

	# Sculpted mesosoma via lathe, rotated to face +Y.
	thor = lathe(
		"Thorax",
		[(0.0, -0.16 * s), (0.09 * s, -0.14 * s), (0.11 * s * (1.12 if armor else 1.0), -0.04 * s), (0.10 * s, 0.08 * s), (0.07 * s, 0.16 * s), (0.0, 0.18 * s)],
		body_m,
		segs=14,
	)
	thor.rotation_euler = (1.5708, 0.0, 0.0)
	thor.location = (0.0, 0.16 * s, 0.30 * s)
	parent(thor, root)
	if armor:
		for i, y in enumerate((0.24, 0.14, 0.04)):
			plate = sphere(f"Plate{i}", (0.0, y * s, 0.40 * s), (0.12 * s, 0.055 * s, 0.035 * s), trim_m, segs=10, rings=6)
			parent(plate, root)

	pet = lathe(
		"Petiole",
		[(0.0, -0.04 * s), (0.04 * s, -0.03 * s), (0.055 * s, 0.0), (0.04 * s, 0.035 * s), (0.0, 0.045 * s)],
		trim_m,
		segs=10,
	)
	pet.location = (0.0, -0.10 * s, 0.28 * s)
	parent(pet, root)

	# Tapered striped gaster as a single lathe plus stripe rings.
	gast = lathe(
		"Gaster",
		[
			(0.0, -0.28 * s),
			(0.07 * s, -0.26 * s),
			(0.12 * s, -0.18 * s),
			(0.135 * s, -0.06 * s),
			(0.12 * s, 0.06 * s),
			(0.08 * s, 0.16 * s),
			(0.0, 0.20 * s),
		],
		gast_m,
		segs=16,
	)
	gast.rotation_euler = (1.5708, 0.0, 0.0)
	gast.location = (0.0, -0.32 * s, 0.28 * s)
	parent(gast, root)
	for i, y in enumerate((-0.22, -0.32, -0.42, -0.50)):
		stripe = sphere(f"Stripe{i}", (0.0, y * s, 0.28 * s + 0.09 * s), (0.09 * s, 0.025 * s, 0.018 * s), trim_m if i % 2 == 0 else body_m, segs=8, rings=5)
		parent(stripe, root)

	hips = [(0.24, 0.07), (0.13, 0.08), (0.02, 0.07)]
	feet = [(0.46, 0.24), (0.40, -0.02), (0.36, -0.26)]
	for row, ((hy, hx), (fy, fx)) in enumerate(zip(hips, feet)):
		for sx in (-1.0, 1.0):
			pts = [
				(sx * 0.06 * s, hy * s, 0.26 * s),
				(sx * (hx + 0.08) * s * leg_len, (hy + fy) * 0.5 * s, 0.36 * s),
				(sx * fx * s * leg_len, fy * s, 0.12 * s),
				(sx * (fx + 0.05) * s * leg_len, (fy - 0.05) * s, 0.015 * s),
			]
			leg = tube_along(f"Leg{row}{sx}", pts, 0.015 * s * (1.18 if armor else 1.0), leg_m, segs=6)
			parent(leg, root)

	path = out_path("ants", filename)
	export_glb(path)
	return path


def build_all() -> list:
	return [
		_ant("ant_hero.glb", (0.22, 0.09, 0.04), (0.14, 0.05, 0.03), (0.9, 0.66, 0.22), (0.03, 0.02, 0.02), scale=1.08),
		_ant(
			"ant_guard.glb",
			(0.22, 0.08, 0.07),
			(0.14, 0.05, 0.04),
			(0.62, 0.28, 0.12),
			(0.72, 0.12, 0.06),
			scale=1.18,
			head_w=1.32,
			mandible=1.28,
			armor=True,
		),
		_ant(
			"ant_scout.glb",
			(0.58, 0.34, 0.10),
			(0.44, 0.24, 0.08),
			(0.94, 0.72, 0.28),
			(0.08, 0.05, 0.03),
			scale=0.94,
			head_w=0.88,
			leg_len=1.28,
		),
		_ant(
			"ant_medic.glb",
			(0.52, 0.46, 0.26),
			(0.42, 0.88, 0.52),
			(0.95, 0.78, 0.35),
			(0.1, 0.12, 0.08),
			scale=0.96,
			mandible=0.72,
			glow=0.7,
		),
		_ant(
			"ant_red_rival.glb",
			(0.86, 0.16, 0.06),
			(0.58, 0.07, 0.04),
			(0.98, 0.38, 0.1),
			(0.16, 0.02, 0.02),
			scale=1.04,
			head_w=1.14,
			mandible=1.3,
		),
	]


if __name__ == "__main__":
	build_all()
