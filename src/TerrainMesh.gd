extends RefCounted
# Ground heightfield for one expanded biome (river, desert, forest), sampled from the same
# BiomeRegistry.height the ant walks on. Built as a list of small steps (one band of rows each)
# so ChunkStreamer can spread a biome's ground over several frames instead of one long hitch.
# surface_at() returns exactly what the triangles draw (same diagonal split), so Main can keep
# the ant on top of the drawn ground even where a cell's straight edges cut above the formula.
# Every ground MeshInstance3D joins the 'terrain' group; tests/terrain_seams.gd raycasts them.
const B = preload('res://src/BiomeRegistry.gd')
# Drawn a centimetre under the walk height: where a biome meets the meadow plane at y=0 the
# plane wins the depth test instead of flickering.
const SINK := 0.01
const GROUP := 'terrain'
const Look = preload('res://src/MacroLook.gd')
static var _shared_mat: Material

var rect: Rect2
var xs: PackedFloat32Array
var zs: PackedFloat32Array
var hs: PackedFloat32Array # walk height at every grid vertex, row-major (z rows), NAN until built
var skip: Callable
var low: Color
var high: Color

# One shared PBR soil material for every biome ground: a single shader variant to compile
# (and to warm up), whatever biome is streamed in first. Vertex colour still tints albedo.
static func material() -> Material:
	_shared_mat = Look.terrain_material()
	return _shared_mat

# Grid lines from a to b, never coarser than cell, passing exactly through every break
# (seams and neighbouring rectangle edges) so adjacent meshes share their edge vertices.
static func lines(a: float, b: float, cell: float, breaks: Array) -> PackedFloat32Array:
	var cuts: Array[float] = [a, b]
	for v in breaks:
		var f := float(v)
		if f > a and f < b and not cuts.has(f): cuts.append(f)
	cuts.sort()
	var out := PackedFloat32Array()
	for i in cuts.size() - 1:
		var n := maxi(1, ceili((cuts[i + 1] - cuts[i]) / cell - 0.0001))
		for k in n: out.append(lerpf(cuts[i], cuts[i + 1], float(k) / float(n)))
	out.append(b)
	return out

static func ground_at(r: Rect2, x: float, z: float) -> float:
	var q := Vector2(clampf(x, r.position.x, r.end.x - 0.001), clampf(z, r.position.y, r.end.y - 0.001))
	return B.height(q)

func _init(r: Rect2 = Rect2(), cell: float = 2.0, xb: Array = [], zb: Array = [], lo: Color = Color.GRAY, hi: Color = Color.WHITE, skip_cell: Callable = Callable()) -> void:
	rect = r
	xs = lines(r.position.x, r.end.x, cell, xb)
	zs = lines(r.position.y, r.end.y, cell, zb)
	hs = PackedFloat32Array()
	hs.resize(xs.size() * zs.size())
	hs.fill(NAN)
	skip = skip_cell
	low = lo
	high = hi

# Steps that each add one band of rows to parent.
func steps(parent: Node3D, rows_per_step: int) -> Array[Callable]:
	var out: Array[Callable] = []
	var j := 0
	while j < zs.size() - 1:
		var j1 := mini(j + rows_per_step, zs.size() - 1)
		out.append(_band.bind(parent, j, j1))
		j = j1
	return out

func _row(r: int) -> void:
	var nx := xs.size()
	if not is_nan(hs[r * nx]): return
	for i in nx: hs[r * nx + i] = ground_at(rect, xs[i], zs[r])

func _h(i: int, r: int) -> float:
	return hs[r * xs.size() + i]

func _band(parent: Node3D, j0: int, j1: int) -> void:
	var nx := xs.size()
	var last := zs.size() - 1
	for r in range(maxi(j0 - 1, 0), mini(j1 + 1, last) + 1): _row(r)
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for r in range(j0, j1 + 1):
		var rd := maxi(r - 1, 0)
		var ru := mini(r + 1, last)
		for i in nx:
			var il := maxi(i - 1, 0)
			var ir := mini(i + 1, nx - 1)
			var h := _h(i, r)
			var n := Vector3(-(_h(ir, r) - _h(il, r)) / maxf(xs[ir] - xs[il], 0.001), 1.0, -(_h(i, ru) - _h(i, rd)) / maxf(zs[ru] - zs[rd], 0.001)).normalized()
			vs.append(Vector3(xs[i], h - SINK, zs[r]))
			ns.append(n)
			var k := clampf(h / 1.2, 0.0, 1.0) * 0.7 + 0.3 * (0.5 + 0.5 * sin(xs[i] * 0.035 + zs[r] * 0.025))
			cs.append(low.lerp(high, k))
			uvs.append(Vector2(xs[i], zs[r]) * 0.18)
	for r in range(j1 - j0):
		for i in nx - 1:
			if skip.is_valid() and skip.call(Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j0 + r] + zs[j0 + r + 1]) * 0.5)):
				continue
			var a := r * nx + i
			var c := a + nx
			# Front faces wind clockwise seen from above: a(x0,z0) b(x1,z0) c(x0,z1) d(x1,z1).
			idx.append_array([a, a + 1, c, a + 1, c + 1, c])
	if idx.is_empty(): return
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group(GROUP)
	parent.add_child(mi)

# Height of the drawn triangle at (x, z), or NAN outside the grid, in a skipped cell, or where
# the band is not built yet.
func surface_at(x: float, z: float) -> float:
	if x < xs[0] or x > xs[xs.size() - 1] or z < zs[0] or z > zs[zs.size() - 1]: return NAN
	var i := clampi(xs.bsearch(x, false) - 1, 0, xs.size() - 2)
	var j := clampi(zs.bsearch(z, false) - 1, 0, zs.size() - 2)
	if skip.is_valid() and skip.call(Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)): return NAN
	var a := _h(i, j)
	var b := _h(i + 1, j)
	var c := _h(i, j + 1)
	var d := _h(i + 1, j + 1)
	if is_nan(a) or is_nan(b) or is_nan(c) or is_nan(d): return NAN
	var u := (x - xs[i]) / (xs[i + 1] - xs[i])
	var v := (z - zs[j]) / (zs[j + 1] - zs[j])
	var h := a + u * (b - a) + v * (c - a) if u + v <= 1.0 else d + (1.0 - u) * (c - d) + (1.0 - v) * (b - d)
	return h - SINK
