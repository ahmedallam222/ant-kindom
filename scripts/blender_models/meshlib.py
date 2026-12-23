# Shared Blender helpers for Ant Kingdom glTF models (Blender 4.x, Z-up).
# Godot 4.4.1 imports glTF as Y-up; characters are authored facing Blender +Y
# so they face Godot -Z after export_yup.
from __future__ import annotations

import math
import os
import random
from typing import Iterable, Optional, Sequence, Tuple

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")

Color = Tuple[float, float, float]


def reset() -> None:
	bpy.ops.wm.read_factory_settings(use_empty=True)
	scene = bpy.context.scene
	scene.unit_settings.system = "NONE"
	try:
		scene.render.engine = "BLENDER_EEVEE_NEXT"
	except TypeError:
		scene.render.engine = "BLENDER_EEVEE"


def _bsdf(mat: bpy.types.Material):
	return mat.node_tree.nodes.get("Principled BSDF")


def material(
	name: str,
	color: Color,
	rough: float = 0.5,
	metal: float = 0.0,
	spec: float = 0.5,
	alpha: float = 1.0,
	transmission: float = 0.0,
	emit: Optional[Color] = None,
	emit_str: float = 0.0,
	ior: float = 1.45,
) -> bpy.types.Material:
	mat = bpy.data.materials.get(name)
	if mat is None:
		mat = bpy.data.materials.new(name)
	mat.use_nodes = True
	bsdf = _bsdf(mat)
	bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
	bsdf.inputs["Roughness"].default_value = rough
	bsdf.inputs["Metallic"].default_value = metal
	bsdf.inputs["Specular IOR Level"].default_value = spec
	bsdf.inputs["IOR"].default_value = ior
	bsdf.inputs["Alpha"].default_value = alpha
	bsdf.inputs["Transmission Weight"].default_value = transmission
	if emit is not None:
		bsdf.inputs["Emission Color"].default_value = (emit[0], emit[1], emit[2], 1.0)
		bsdf.inputs["Emission Strength"].default_value = emit_str
	if alpha < 0.999 or transmission > 0.01:
		mat.blend_method = "BLEND"
		if hasattr(mat, "shadow_method"):
			mat.shadow_method = "HASHED"
		elif hasattr(mat, "surface_render_method"):
			mat.surface_render_method = "BLENDED"
		if hasattr(mat, "use_backface_culling"):
			mat.use_backface_culling = False
	else:
		mat.blend_method = "OPAQUE"
	return mat


def _link(obj: bpy.types.Object) -> bpy.types.Object:
	col = bpy.context.scene.collection
	if obj.name not in col.objects:
		col.objects.link(obj)
	return obj


def _mesh_from_bm(name: str, bm: bmesh.types.BMesh) -> bpy.types.Object:
	mesh = bpy.data.meshes.new(name)
	bm.to_mesh(mesh)
	bm.free()
	obj = bpy.data.objects.new(name, mesh)
	return _link(obj)


def assign(obj: bpy.types.Object, mat: bpy.types.Material) -> None:
	if obj.data.materials:
		obj.data.materials[0] = mat
	else:
		obj.data.materials.append(mat)


def shade_smooth(obj: bpy.types.Object, angle: float = 40.0) -> None:
	mesh = obj.data
	for poly in mesh.polygons:
		poly.use_smooth = True
	if hasattr(mesh, "use_auto_smooth"):
		mesh.use_auto_smooth = True
		mesh.auto_smooth_angle = math.radians(angle)
	mod = obj.modifiers.new("SmoothByAngle", "NODES") if False else None
	_ = mod


def select_only(obj: bpy.types.Object) -> None:
	bpy.ops.object.select_all(action="DESELECT")
	obj.select_set(True)
	bpy.context.view_layer.objects.active = obj


def apply_mods(obj: bpy.types.Object) -> None:
	select_only(obj)
	for mod in list(obj.modifiers):
		try:
			bpy.ops.object.modifier_apply(modifier=mod.name)
		except Exception:
			pass


def bevel(obj: bpy.types.Object, width: float = 0.04, segments: int = 2) -> None:
	mod = obj.modifiers.new("Bevel", "BEVEL")
	mod.width = width
	mod.segments = segments
	mod.limit_method = "ANGLE"
	mod.angle_limit = math.radians(30.0)
	apply_mods(obj)


def subsurf(obj: bpy.types.Object, levels: int = 1) -> None:
	mod = obj.modifiers.new("Subsurf", "SUBSURF")
	mod.levels = levels
	mod.render_levels = levels
	apply_mods(obj)


def unwrap(obj: bpy.types.Object) -> None:
	select_only(obj)
	bpy.ops.object.mode_set(mode="EDIT")
	bpy.ops.mesh.select_all(action="SELECT")
	try:
		bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
	except Exception:
		bpy.ops.uv.unwrap(method="ANGLE_BASED", margin=0.02)
	bpy.ops.object.mode_set(mode="OBJECT")


def transform(obj: bpy.types.Object, loc=None, rot=None, scale=None) -> None:
	if loc is not None:
		obj.location = Vector(loc)
	if rot is not None:
		obj.rotation_euler = Euler(rot)
	if scale is not None:
		obj.scale = Vector(scale)


def apply_transform(obj: bpy.types.Object) -> None:
	select_only(obj)
	bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def sphere(
	name: str,
	loc: Sequence[float],
	scale: Sequence[float],
	mat: bpy.types.Material,
	segs: int = 16,
	rings: int = 10,
) -> bpy.types.Object:
	bm = bmesh.new()
	bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
	obj = _mesh_from_bm(name, bm)
	transform(obj, loc=loc, scale=scale)
	apply_transform(obj)
	assign(obj, mat)
	shade_smooth(obj)
	return obj


def cylinder(
	name: str,
	loc: Sequence[float],
	radius: float,
	depth: float,
	mat: bpy.types.Material,
	verts: int = 16,
	radius2: Optional[float] = None,
	rot: Sequence[float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
	bm = bmesh.new()
	bmesh.ops.create_cone(
		bm,
		cap_ends=True,
		cap_tris=False,
		segments=verts,
		radius1=radius,
		radius2=radius if radius2 is None else radius2,
		depth=depth,
	)
	obj = _mesh_from_bm(name, bm)
	transform(obj, loc=loc, rot=rot)
	apply_transform(obj)
	assign(obj, mat)
	shade_smooth(obj)
	return obj


def cube(
	name: str,
	loc: Sequence[float],
	size: Sequence[float],
	mat: bpy.types.Material,
	rot: Sequence[float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
	bm = bmesh.new()
	bmesh.ops.create_cube(bm, size=1.0)
	obj = _mesh_from_bm(name, bm)
	transform(obj, loc=loc, rot=rot, scale=size)
	apply_transform(obj)
	assign(obj, mat)
	return obj


def torus(
	name: str,
	loc: Sequence[float],
	major: float,
	minor: float,
	mat: bpy.types.Material,
	major_seg: int = 20,
	minor_seg: int = 8,
	rot: Sequence[float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
	bm = bmesh.new()
	# Manual torus so we stay independent of operator context.
	rings = []
	for i in range(major_seg):
		a = (i / major_seg) * math.tau
		cx, cy = math.cos(a) * major, math.sin(a) * major
		ring = []
		for j in range(minor_seg):
			b = (j / minor_seg) * math.tau
			nx, ny = math.cos(a), math.sin(a)
			x = cx + nx * math.cos(b) * minor
			y = cy + ny * math.cos(b) * minor
			z = math.sin(b) * minor
			ring.append(bm.verts.new((x, y, z)))
		rings.append(ring)
	bm.verts.ensure_lookup_table()
	for i in range(major_seg):
		r0 = rings[i]
		r1 = rings[(i + 1) % major_seg]
		for j in range(minor_seg):
			j2 = (j + 1) % minor_seg
			bm.faces.new((r0[j], r1[j], r1[j2], r0[j2]))
	obj = _mesh_from_bm(name, bm)
	transform(obj, loc=loc, rot=rot)
	apply_transform(obj)
	assign(obj, mat)
	shade_smooth(obj)
	return obj


def cone(
	name: str,
	loc: Sequence[float],
	r1: float,
	r2: float,
	depth: float,
	mat: bpy.types.Material,
	verts: int = 12,
	rot: Sequence[float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
	return cylinder(name, loc, r1, depth, mat, verts=verts, radius2=r2, rot=rot)


def join(name: str, objects: Iterable[bpy.types.Object]) -> bpy.types.Object:
	objs = [o for o in objects if o is not None]
	if not objs:
		raise RuntimeError("join() needs objects")
	bpy.ops.object.select_all(action="DESELECT")
	for o in objs:
		o.select_set(True)
	bpy.context.view_layer.objects.active = objs[0]
	if len(objs) > 1:
		bpy.ops.object.join()
	obj = bpy.context.view_layer.objects.active
	obj.name = name
	if obj.data:
		obj.data.name = name
	return obj


def parent(child: bpy.types.Object, root: bpy.types.Object) -> None:
	child.parent = root


def empty(name: str, loc: Sequence[float] = (0.0, 0.0, 0.0)) -> bpy.types.Object:
	obj = bpy.data.objects.new(name, None)
	_link(obj)
	obj.location = Vector(loc)
	return obj


def finish(obj: bpy.types.Object, smooth: bool = True) -> bpy.types.Object:
	if smooth:
		shade_smooth(obj)
	unwrap(obj)
	# Recalc normals outward.
	select_only(obj)
	bpy.ops.object.mode_set(mode="EDIT")
	bpy.ops.mesh.select_all(action="SELECT")
	bpy.ops.mesh.normals_make_consistent(inside=False)
	bpy.ops.object.mode_set(mode="OBJECT")
	return obj


def tube_along(
	name: str,
	points: Sequence[Sequence[float]],
	radius: float,
	mat: bpy.types.Material,
	segs: int = 8,
) -> bpy.types.Object:
	"""Skin a polyline with circular cross-sections (legs, antennae, horns)."""
	bm = bmesh.new()
	pts = [Vector(p) for p in points]
	if len(pts) < 2:
		raise RuntimeError("tube_along needs 2+ points")
	rings = []
	for i, p in enumerate(pts):
		if i == 0:
			tangent = (pts[1] - pts[0]).normalized()
		elif i == len(pts) - 1:
			tangent = (pts[-1] - pts[-2]).normalized()
		else:
			tangent = (pts[i + 1] - pts[i - 1]).normalized()
		up = Vector((0.0, 0.0, 1.0))
		if abs(tangent.dot(up)) > 0.92:
			up = Vector((1.0, 0.0, 0.0))
		x = tangent.cross(up).normalized()
		y = tangent.cross(x).normalized()
		ring = []
		taper = 1.0 - 0.18 * (i / max(1, len(pts) - 1))
		for s in range(segs):
			a = (s / segs) * math.tau
			ring.append(bm.verts.new(p + (x * math.cos(a) + y * math.sin(a)) * radius * taper))
		rings.append(ring)
	for i in range(len(rings) - 1):
		for s in range(segs):
			s2 = (s + 1) % segs
			bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
	# Caps
	bm.faces.new(list(reversed(rings[0])))
	bm.faces.new(rings[-1])
	obj = _mesh_from_bm(name, bm)
	assign(obj, mat)
	shade_smooth(obj)
	return obj


def lathe(
	name: str,
	profile: Sequence[Tuple[float, float]],
	mat: bpy.types.Material,
	segs: int = 24,
	loc: Sequence[float] = (0.0, 0.0, 0.0),
	flutes: int = 0,
	flute_amp: float = 0.0,
	close_bottom: bool = True,
	close_top: bool = True,
) -> bpy.types.Object:
	"""Revolve a (radius, z) profile around Z. Optional radial flutes for caps/jars."""
	bm = bmesh.new()
	rings = []
	for r, z in profile:
		ring = []
		base = max(r, 0.0008)
		for i in range(segs):
			a = (i / segs) * math.tau
			rr = base
			if flutes > 0 and flute_amp != 0.0 and r > 0.001:
				rr = max(0.0008, r + flute_amp * math.cos(flutes * a))
			ring.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, z)))
		rings.append(ring)
	for i in range(len(rings) - 1):
		for s in range(segs):
			s2 = (s + 1) % segs
			bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
	if close_bottom and profile[0][0] > 0.001:
		bm.faces.new(list(reversed(rings[0])))
	if close_top and profile[-1][0] > 0.001:
		bm.faces.new(rings[-1])
	obj = _mesh_from_bm(name, bm)
	transform(obj, loc=loc)
	apply_transform(obj)
	assign(obj, mat)
	shade_smooth(obj)
	return obj


def tapered_tube(
	name: str,
	points: Sequence[Sequence[float]],
	radii: Sequence[float],
	mat: bpy.types.Material,
	segs: int = 8,
) -> bpy.types.Object:
	"""Skin a polyline with a radius per point (horns, mandibles, limbs)."""
	bm = bmesh.new()
	pts = [Vector(p) for p in points]
	if len(pts) < 2:
		raise RuntimeError("tapered_tube needs 2+ points")
	if len(radii) != len(pts):
		raise RuntimeError("tapered_tube radii must match points")
	rings = []
	for i, p in enumerate(pts):
		if i == 0:
			tangent = (pts[1] - pts[0]).normalized()
		elif i == len(pts) - 1:
			tangent = (pts[-1] - pts[-2]).normalized()
		else:
			tangent = (pts[i + 1] - pts[i - 1]).normalized()
		up = Vector((0.0, 0.0, 1.0))
		if abs(tangent.dot(up)) > 0.92:
			up = Vector((1.0, 0.0, 0.0))
		x = tangent.cross(up).normalized()
		y = tangent.cross(x).normalized()
		ring = []
		rad = max(float(radii[i]), 0.0008)
		for s in range(segs):
			a = (s / segs) * math.tau
			ring.append(bm.verts.new(p + (x * math.cos(a) + y * math.sin(a)) * rad))
		rings.append(ring)
	for i in range(len(rings) - 1):
		for s in range(segs):
			s2 = (s + 1) % segs
			bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
	bm.faces.new(list(reversed(rings[0])))
	bm.faces.new(rings[-1])
	obj = _mesh_from_bm(name, bm)
	assign(obj, mat)
	shade_smooth(obj)
	return obj


def icosphere(
	name: str,
	loc: Sequence[float],
	scale: Sequence[float],
	mat: bpy.types.Material,
	subdiv: int = 2,
) -> bpy.types.Object:
	bm = bmesh.new()
	bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
	obj = _mesh_from_bm(name, bm)
	transform(obj, loc=loc, scale=scale)
	apply_transform(obj)
	assign(obj, mat)
	shade_smooth(obj)
	return obj


def solidify(obj: bpy.types.Object, thickness: float = 0.08) -> None:
	mod = obj.modifiers.new("Solidify", "SOLIDIFY")
	mod.thickness = thickness
	mod.offset = 0.0
	apply_mods(obj)


def roughen(obj: bpy.types.Object, amp: float = 0.04, seed: int = 1) -> None:
	rng = random.Random(seed)
	mesh = obj.data
	mesh.update()
	for v in mesh.vertices:
		n = v.normal.normalized() if v.normal.length > 0.0 else Vector((0.0, 0.0, 1.0))
		v.co += n * amp * (rng.random() * 2.0 - 1.0)
	mesh.update()


def set_origin(obj: bpy.types.Object, world: Sequence[float]) -> None:
	"""Move the object origin to a world point without shifting the mesh in world space."""
	select_only(obj)
	bpy.context.scene.cursor.location = Vector(world)
	bpy.ops.object.origin_set(type="ORIGIN_CURSOR")


def shift_mesh(obj: bpy.types.Object, delta: Sequence[float]) -> None:
	d = Vector(delta)
	for v in obj.data.vertices:
		v.co += d
	obj.data.update()


def leaf_blade(
	name: str,
	mat: bpy.types.Material,
	length: float = 1.1,
	width: float = 0.62,
	curl: float = 0.08,
) -> bpy.types.Object:
	"""Sculpted fallen leaf with a pointed tip, serrated margin, and midrib lift."""
	bm = bmesh.new()
	rows = 14
	cols = 9
	grid = []
	for i in range(rows):
		t = i / (rows - 1)
		# Width envelope: narrow petiole, wide middle, pointed tip.
		env = math.sin(t * math.pi) ** 0.85
		if t < 0.12:
			env *= t / 0.12
		half = width * 0.5 * env
		y = (t - 0.5) * length
		row = []
		for j in range(cols):
			u = j / (cols - 1) * 2.0 - 1.0
			serr = 0.035 * math.sin(t * 18.0 + j) * abs(u)
			x = u * (half + serr)
			z = curl * (1.0 - u * u) * math.sin(t * math.pi) + 0.012
			z += 0.018 * (1.0 - abs(u))
			row.append(bm.verts.new((x, y, z)))
		grid.append(row)
	for i in range(rows - 1):
		for j in range(cols - 1):
			bm.faces.new((grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]))
	obj = _mesh_from_bm(name, bm)
	assign(obj, mat)
	shade_smooth(obj)
	solidify(obj, 0.018)
	return obj


def spiral_shell(
	name: str,
	mat: bpy.types.Material,
	turns: float = 3.4,
	steps: int = 42,
	start_r: float = 0.035,
	growth: float = 0.22,
) -> bpy.types.Object:
	"""Logarithmic spiral tube for a garden-snail shell."""
	pts = []
	rads = []
	for i in range(steps):
		t = i / (steps - 1)
		ang = t * turns * math.tau
		# Classic log spiral: radius grows with angle so the outer whorl dominates.
		rad = start_r * math.exp(growth * ang)
		cx = math.cos(ang) * rad
		cy = math.sin(ang) * rad
		cz = 0.08 + 0.06 * t + 0.02 * math.sin(ang)
		pts.append((cx, cy, cz))
		# Tube stays thinner than the local whorl so the inner spiral stays readable.
		rads.append(max(0.018, rad * 0.38))
	return tapered_tube(name, pts, rads, mat, segs=10)


def deform_sphere_heart(obj: bpy.types.Object) -> None:
	mesh = obj.data
	for v in mesh.vertices:
		x, y, z = v.co
		# Heart-ish ant head: wider at the back, pinched toward mandibles (+Y).
		pinch = 1.0 - 0.22 * max(0.0, y)
		v.co.x *= pinch
		v.co.z *= 0.92 + 0.08 * (1.0 - abs(x))
		if y > 0.15:
			v.co.y *= 1.08
	mesh.update()


def tri_count() -> int:
	total = 0
	for obj in bpy.context.scene.objects:
		if obj.type != "MESH" or obj.data is None:
			continue
		mesh = obj.data
		mesh.calc_loop_triangles()
		total += len(mesh.loop_triangles)
	return total


def export_glb(path: str) -> None:
	os.makedirs(os.path.dirname(path), exist_ok=True)
	# Finish every mesh.
	for obj in list(bpy.context.scene.objects):
		if obj.type == "MESH":
			finish(obj)
	bpy.ops.export_scene.gltf(
		filepath=path,
		export_format="GLB",
		export_apply=True,
		export_normals=True,
		export_materials="EXPORT",
		export_texcoords=True,
		export_yup=True,
		export_cameras=False,
		export_lights=False,
		export_animations=False,
		use_selection=False,
	)
	tris = tri_count()
	size = os.path.getsize(path) if os.path.exists(path) else 0
	print(f"EXPORTED {path} tris={tris} bytes={size}")


def out_path(*parts: str) -> str:
	return os.path.join(MODELS, *parts)
