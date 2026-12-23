extends RefCounted
# Macro-chunk registry and seamless open-world geography connecting core surface
# (garden, wilds, lagoon) with five seamless biomes (river, desert, forest, marsh, cliff).
const CHUNK_SIZE := 32.0
const RIVER_RECT := Rect2(77.0, -55.0, 78.0, 110.0)    # x:[77,155], y:[-55,55]
const DESERT_RECT := Rect2(-35.5, 29.5, 150.5, 80.5) # x:[-35.5,115], y:[29.5,110]
const FOREST_RECT := Rect2(-115.0, -105.0, 192.0, 75.5) # x:[-115,77], y:[-105,-29.5]
const MARSH_RECT := Rect2(115.0, 29.5, 50.0, 65.5)   # x:[115,165], y:[29.5,95]
const CLIFF_RECT := Rect2(-165.0, -95.0, 50.0, 65.5) # x:[-165,-115], y:[-95,-29.5]
const WORLD_MIN := Vector2(-165.0, -105.0)
const WORLD_MAX := Vector2(165.0, 110.0)
const BIOMES := ['garden', 'wilds', 'lagoon', 'river', 'desert', 'forest', 'marsh', 'cliff']
static func biome_at(q: Vector2) -> String:
	if MARSH_RECT.has_point(q):
		return 'marsh'
	if CLIFF_RECT.has_point(q):
		return 'cliff'
	if RIVER_RECT.has_point(q):
		return 'river'
	if DESERT_RECT.has_point(q):
		return 'desert'
	if FOREST_RECT.has_point(q):
		return 'forest'
	if q.x > 36.0:
		return 'lagoon'
	if q.x < -30.0:
		return 'wilds'
	return 'garden'
static func in_expanded(q: Vector2) -> bool:
	return RIVER_RECT.has_point(q) or DESERT_RECT.has_point(q) or FOREST_RECT.has_point(q) or MARSH_RECT.has_point(q) or CLIFF_RECT.has_point(q)
static func chunk_id(q: Vector2) -> Vector2i:
	return Vector2i(floori(q.x / CHUNK_SIZE), floori(q.y / CHUNK_SIZE))
static func active_chunks(q: Vector2, radius_chunks: int = 1) -> Array[Vector2i]:
	var c := chunk_id(q)
	var r := clampi(radius_chunks, 0, 4)
	var out: Array[Vector2i] = []
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			out.append(Vector2i(c.x + dx, c.y + dz))
	return out
# One shared ground height for the expanded biomes. The walk (World.height), the biome ground
# meshes (TerrainMesh) and the western wilds mesh all read this function, so the ant's feet and
# the visible ground can never disagree at a seam. Every seam with a walkable neighbour blends over
# BLEND metres from the neighbour's own height (core_base) to the biome's interior relief, so both
# sides meet at exactly the same value. Interiors never dip below 0, because the meadow ground plane
# (y = 0, x -105..105, z -67..67) would otherwise hide the ant.
const BLEND := 10.0
const Wilds = preload('res://src/Wilds.gd')
static func core_base(q: Vector2) -> float:
	# Same values as World.height for the core near every seam (bridge, cap and lagoon features are
	# at least 8 m inside the core, beyond any seam).
	if q.x < -35.5:
		return Wilds.height(q)
	if q.x < -34.5:
		return 0.03 * (-34.5 - q.x)
	return 0.0
static func interior(b: String, q: Vector2) -> float:
	if b == 'river':
		# Low wet banks, never under the meadow plane; the channel water sits a little above.
		return 0.05 + 0.1 * (0.5 + 0.5 * sin(q.y * 0.09))
	if b == 'desert':
		var dune := 0.65 * sin(q.x * 0.07) * cos(q.y * 0.08) + 0.25 * sin(q.x * 0.17 + q.y * 0.11)
		return maxf(0.0, dune + 0.25)
	if b == 'forest':
		var moss := 0.5 * sin(q.x * 0.06) + 0.35 * cos(q.y * 0.09)
		return 0.62 + 0.6 * moss
	if b == 'marsh':
		# Low wet mud basin, never below 0 so the y=0 meadow plane never swallows the ant.
		return 0.04 + 0.08 * (0.5 + 0.5 * sin(q.x * 0.09 + q.y * 0.07))
	if b == 'cliff':
		var raw_shelf := clampf(((-115.0 - q.x) * 0.05) + ((-29.5 - q.y) * 0.03), 0.0, 4.0)
		return floorf(raw_shelf) * 0.65 + smoothstep(0.3, 0.7, fposmod(raw_shelf, 1.0)) * 0.65
	return 0.0
static func _seg(q: Vector2, a: Vector2, b: Vector2) -> float:
	return q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b))
# Seam segments of each biome: edges shared with a walkable neighbour of another biome. Edges
# facing outside the world are not seams: nothing walkable lies beyond them.
# Note: MARSH_RECT overlaps RIVER_RECT in x:[115,155], y:[29.5,55] and wins in biome_at().
# Note: CLIFF_RECT sits west of FOREST_RECT at x=-115, y:[-95,-29.5] and north of wilds at y=-29.5.
const SEAMS := {
	'river': [
		[Vector2(77.0, -55.0), Vector2(77.0, 55.0)],
		[Vector2(77.0, 55.0), Vector2(115.0, 55.0)],
		[Vector2(115.0, 29.5), Vector2(115.0, 55.0)],
		[Vector2(115.0, 29.5), Vector2(155.0, 29.5)],
	],
	'desert': [
		[Vector2(-35.5, 29.5), Vector2(77.0, 29.5)],
		[Vector2(-35.5, 29.5), Vector2(-35.5, 65.0)],
		[Vector2(77.0, 29.5), Vector2(77.0, 55.0)],
		[Vector2(77.0, 55.0), Vector2(115.0, 55.0)],
		[Vector2(115.0, 55.0), Vector2(115.0, 95.0)],
	],
	'forest': [
		[Vector2(-115.0, -29.5), Vector2(77.0, -29.5)],
		[Vector2(-115.0, -105.0), Vector2(-115.0, -29.5)],
		[Vector2(77.0, -55.0), Vector2(77.0, -29.5)],
	],
	'marsh': [
		[Vector2(115.0, 29.5), Vector2(115.0, 95.0)],
		[Vector2(115.0, 29.5), Vector2(155.0, 29.5)],
	],
	'cliff': [
		[Vector2(-115.0, -95.0), Vector2(-115.0, -29.5)],
		[Vector2(-155.0, -29.5), Vector2(-115.0, -29.5)],
	],
}
static func seam_distance(b: String, q: Vector2) -> float:
	var d := INF
	for s: Array in SEAMS.get(b, []):
		d = minf(d, _seg(q, s[0], s[1]))
	return d
# 0 on every seam, 1 BLEND metres away from all of them. A product of per-seam smoothsteps rather
# than one smoothstep of the nearest distance: no crease along the corner diagonals, so a mesh
# cell never straddles a kink and bulges above the walk height.
static func interior_weight(b: String, q: Vector2) -> float:
	var w := 1.0
	for s: Array in SEAMS.get(b, []):
		var span := 28.0 if (b == 'forest' and is_equal_approx((s[0] as Vector2).x, -115.0) and is_equal_approx((s[1] as Vector2).x, -115.0)) else BLEND
		w *= smoothstep(0.0, span, _seg(q, s[0], s[1]))
	return w
static func height(q: Vector2) -> float:
	var b := biome_at(q)
	var base := core_base(q)
	if b != 'river' and b != 'desert' and b != 'forest' and b != 'marsh' and b != 'cliff':
		return base
	return lerpf(base, interior(b, q), interior_weight(b, q))
# The ground a mesh should draw at q for an expanded biome, clamped into that biome's rectangle so
# vertices just outside the world (mesh skirts) continue the edge instead of rising into a hill.
static func rect_of(b: String) -> Rect2:
	match b:
		'river': return RIVER_RECT
		'desert': return DESERT_RECT
		'forest': return FOREST_RECT
		'marsh': return MARSH_RECT
		'cliff': return CLIFF_RECT
	return Rect2()
static func clamp_world(p: Vector2, q: Vector2) -> Vector2:
	var next := Vector2(clampf(q.x, WORLD_MIN.x, WORLD_MAX.x), clampf(q.y, WORLD_MIN.y, WORLD_MAX.y))
	if in_expanded(next) or (next.x >= -35.5 and next.x <= 77.0 and next.y >= -29.5 and next.y <= 29.5):
		return next
	return p
