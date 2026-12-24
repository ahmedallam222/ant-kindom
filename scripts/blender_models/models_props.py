# Natural hero props that replace primitive biome cylinders/spheres.
from __future__ import annotations

import math

from meshlib import (
	bevel,
	cube,
	cylinder,
	empty,
	export_glb,
	icosphere,
	lathe,
	leaf_blade,
	material,
	out_path,
	parent,
	reset,
	roughen,
	sphere,
	tapered_tube,
	torus,
	tube_along,
)


def build_acorn() -> str:
	reset()
	nut = material("AcornNut", (0.56, 0.34, 0.13), rough=0.46)
	cap = material("AcornCap", (0.36, 0.22, 0.09), rough=0.64)
	root = empty("Acorn")
	parent(lathe("Nut", [(0.0, 0.0), (0.14, 0.02), (0.20, 0.12), (0.19, 0.26), (0.12, 0.38), (0.0, 0.42)], nut, segs=16), root)
	parent(
		lathe("Cap", [(0.0, 0.34), (0.18, 0.34), (0.23, 0.4), (0.2, 0.48), (0.12, 0.54), (0.0, 0.56)], cap, segs=16, flutes=10, flute_amp=0.012),
		root,
	)
	parent(cylinder("Stem", (0.0, 0.0, 0.6), 0.022, 0.12, cap, verts=8), root)
	path = out_path("props", "acorn.glb")
	export_glb(path)
	return path


def build_mushroom_cluster() -> str:
	reset()
	stem = material("MushStem", (0.88, 0.82, 0.64), rough=0.52)
	cap_r = material("MushCapR", (0.74, 0.16, 0.12), rough=0.4)
	cap_b = material("MushCapB", (0.52, 0.3, 0.14), rough=0.46)
	spot = material("MushSpot", (0.94, 0.91, 0.82), rough=0.38)
	gill = material("MushGill", (0.82, 0.74, 0.55), rough=0.5)
	root = empty("MushroomCluster")
	specs = [(0.0, 0.0, 0.62, 0.30, cap_r), (0.24, 0.1, 0.42, 0.2, cap_b), (-0.2, 0.14, 0.36, 0.17, cap_r), (0.1, -0.22, 0.3, 0.15, cap_b)]
	for i, (x, y, h, r, mat) in enumerate(specs):
		st = lathe(f"Stem{i}", [(0.0, 0.0), (r * 0.32, 0.0), (r * 0.26, h * 0.55), (r * 0.3, h * 0.85), (0.0, h * 0.88)], stem, segs=10)
		st.location = (x, y, 0.0)
		parent(st, root)
		cap = lathe(
			f"Cap{i}",
			[(0.0, h * 0.76), (r * 0.55, h * 0.78), (r * 0.95, h * 0.86), (r, h * 0.96), (r * 0.72, h * 1.1), (r * 0.28, h * 1.18), (0.0, h * 1.2)],
			mat,
			segs=16,
		)
		cap.location = (x, y, 0.0)
		parent(cap, root)
		parent(cylinder(f"Gill{i}", (x, y, h * 0.8), r * 0.7, 0.03, gill, verts=12), root)
		if i == 0:
			for k in range(6):
				a = k * math.tau / 6.0
				parent(sphere(f"Spot{k}", (x + math.cos(a) * r * 0.42, y + math.sin(a) * r * 0.42, h * 1.16), (0.045, 0.045, 0.02), spot, segs=6, rings=4), root)
	path = out_path("props", "mushroom_cluster.glb")
	export_glb(path)
	return path


def build_fallen_leaf() -> str:
	reset()
	leaf = material("Leaf", (0.58, 0.36, 0.1), rough=0.52)
	vein = material("LeafVein", (0.38, 0.24, 0.07), rough=0.48)
	root = empty("FallenLeaf")
	parent(leaf_blade("Blade", leaf, length=1.15, width=0.68, curl=0.1), root)
	parent(tube_along("Midrib", [(0.0, -0.5, 0.05), (0.0, 0.0, 0.14), (0.0, 0.52, 0.05)], 0.014, vein, 5), root)
	for i, y in enumerate((-0.22, -0.05, 0.12, 0.28)):
		parent(tube_along(f"VeinL{i}", [(0.0, y, 0.06), (-0.22, y + 0.08, 0.05)], 0.007, vein, 4), root)
		parent(tube_along(f"VeinR{i}", [(0.0, y, 0.06), (0.22, y + 0.08, 0.05)], 0.007, vein, 4), root)
	parent(tapered_tube("Petiole", [(0.0, -0.5, 0.04), (0.0, -0.68, 0.03)], [0.016, 0.012], vein, 5), root)
	path = out_path("props", "fallen_leaf.glb")
	export_glb(path)
	return path


def build_pinecone() -> str:
	reset()
	scale_m = material("ConeScale", (0.4, 0.24, 0.11), rough=0.58)
	tip = material("ConeTip", (0.32, 0.18, 0.08), rough=0.55)
	root = empty("Pinecone")
	parent(lathe("Core", [(0.0, 0.0), (0.08, 0.04), (0.1, 0.28), (0.07, 0.52), (0.0, 0.62)], tip, segs=10), root)
	for i in range(8):
		z = 0.08 + i * 0.07
		r = 0.17 - abs(i - 3.5) * 0.016
		n = 7
		for k in range(n):
			a = k * math.tau / n + i * 0.45
			sc = lathe(
				f"Scale{i}_{k}",
				[(0.0, 0.0), (0.05, 0.01), (0.07, 0.04), (0.04, 0.08), (0.0, 0.09)],
				scale_m,
				segs=6,
			)
			sc.location = (math.cos(a) * r, math.sin(a) * r, z)
			sc.rotation_euler = (math.radians(55.0), 0.0, a)
			parent(sc, root)
	path = out_path("props", "pinecone.glb")
	export_glb(path)
	return path


def build_mossy_rock() -> str:
	reset()
	rock = material("Rock", (0.4, 0.4, 0.38), rough=0.8)
	moss = material("Moss", (0.26, 0.48, 0.16), rough=0.72)
	root = empty("MossyRock")
	body = icosphere("Rock", (0.0, 0.0, 0.24), (0.46, 0.36, 0.26), rock, subdiv=2)
	roughen(body, 0.035, 7)
	parent(body, root)
	lobe = icosphere("Lobe", (0.2, 0.1, 0.18), (0.24, 0.22, 0.16), rock, subdiv=2)
	roughen(lobe, 0.028, 11)
	parent(lobe, root)
	cap = icosphere("Moss", (0.0, -0.02, 0.4), (0.3, 0.24, 0.08), moss, subdiv=2)
	roughen(cap, 0.02, 5)
	parent(cap, root)
	path = out_path("props", "mossy_rock.glb")
	export_glb(path)
	return path


def build_twig_arch() -> str:
	reset()
	bark = material("Twig", (0.36, 0.22, 0.1), rough=0.72)
	root = empty("TwigArch")
	parent(
		tapered_tube(
			"Arch",
			[(-0.75, 0.0, 0.04), (-0.5, 0.02, 0.42), (-0.15, 0.0, 0.72), (0.2, -0.02, 0.7), (0.52, 0.0, 0.4), (0.78, 0.0, 0.04)],
			[0.055, 0.05, 0.045, 0.045, 0.05, 0.055],
			bark,
			7,
		),
		root,
	)
	parent(tapered_tube("Brace", [(-0.22, 0.1, 0.04), (-0.12, 0.1, 0.42)], [0.032, 0.024], bark, 6), root)
	parent(cube("Knot", (0.05, 0.0, 0.68), (0.08, 0.08, 0.06), bark), root)
	path = out_path("props", "twig_arch.glb")
	export_glb(path)
	return path


def build_all() -> list:
	return [
		build_acorn(),
		build_mushroom_cluster(),
		build_fallen_leaf(),
		build_pinecone(),
		build_mossy_rock(),
		build_twig_arch(),
	]


if __name__ == "__main__":
	build_all()
