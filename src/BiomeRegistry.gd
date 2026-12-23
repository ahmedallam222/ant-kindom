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
static func height(q: Vector2) -> float:
	var b := biome_at(q)
	if b == 'marsh':
		var edge_x := clampf((q.x - 115.0) / 10.0, 0.0, 1.0)
		var edge_y := clampf((q.y - 29.5) / 10.0, 0.0, 1.0)
		var basin := -0.35 + 0.22 * sin(q.x * 0.09 + q.y * 0.07)
		var dune_y := maxf(0.0, 0.65 * sin(q.x * 0.07) * cos(q.y * 0.08) + 0.25 * sin(q.x * 0.17 + q.y * 0.11) + 0.25)
		return lerpf(lerpf(0.0, dune_y, edge_y), basin, edge_x * edge_y)
	if b == 'cliff':
		var edge_x := clampf((-115.0 - q.x) / 10.0, 0.0, 1.0)
		var edge_y := clampf((-29.5 - q.y) / 10.0, 0.0, 1.0)
		var raw_shelf := clampf(((-115.0 - q.x) * 0.05) + ((-29.5 - q.y) * 0.03), 0.0, 4.0)
		var shelf := floorf(raw_shelf) * 0.65 + smoothstep(0.3, 0.7, fposmod(raw_shelf, 1.0)) * 0.65
		var moss_y := 0.5 * sin(q.x * 0.06) + 0.35 * cos(q.y * 0.09) + 0.3
		return lerpf(lerpf(0.0, moss_y, edge_y), shelf, edge_x * edge_y)
	if b == 'river':
		var edge := clampf((q.x - 77.0) / 10.0, 0.0, 1.0)
		var valley := -0.45 + 0.35 * sin(q.y * 0.09)
		return lerpf(0.0, valley, edge)
	if b == 'desert':
		var edge := clampf((q.y - 29.5) / 10.0, 0.0, 1.0)
		var dune := 0.65 * sin(q.x * 0.07) * cos(q.y * 0.08) + 0.25 * sin(q.x * 0.17 + q.y * 0.11)
		return lerpf(0.0, maxf(0.0, dune + 0.25), edge)
	if b == 'forest':
		var edge := clampf((-29.5 - q.y) / 10.0, 0.0, 1.0)
		var moss := 0.5 * sin(q.x * 0.06) + 0.35 * cos(q.y * 0.09)
		return lerpf(0.0, moss + 0.3, edge)
	return 0.0
static func clamp_world(p: Vector2, q: Vector2) -> Vector2:
	var next := Vector2(clampf(q.x, WORLD_MIN.x, WORLD_MAX.x), clampf(q.y, WORLD_MIN.y, WORLD_MAX.y))
	if in_expanded(next) or (next.x >= -35.5 and next.x <= 77.0 and next.y >= -29.5 and next.y <= 29.5):
		return next
	return p
