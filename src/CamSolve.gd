extends RefCounted
# Outdoor camera collision / framing. Pulls the lens forward or lifts it so the hero
# (and a nearby boss) stay visible, and never lets the camera sink under terrain.

const Landmarks = preload('res://src/Landmarks.gd')
const Vertical = preload('res://src/Vertical.gd')
const Bosses = preload('res://src/Bosses.gd')
const River = preload('res://src/River.gd')
static var _blockers: Array = []
static var _combat_blockers: Array = []
static var combat_clear := false

static func _cyl_hit(origin: Vector2, dir: Vector2, dist: float, center: Vector2, radius: float) -> float:
	var entry := _cyl_entry(origin, dir, dist, center, radius)
	if entry >= dist:
		return dist
	return minf(dist, maxf(0.42, entry - 0.22))

static func _cyl_entry(origin: Vector2, dir: Vector2, dist: float, center: Vector2, radius: float) -> float:
	var rel := center - origin
	var along := dir.dot(rel)
	if along <= 0.0 or along > dist + radius:
		return dist
	var gap := radius * radius - rel.length_squared() + along * along
	if gap <= 0.0:
		return dist
	return maxf(0.0, along - sqrt(gap))

static func _segment_y(focus: Vector3, dest: Vector3, along: float, dist: float) -> float:
	if dist < 0.001:
		return dest.y
	return lerpf(focus.y, dest.y, clampf(along / dist, 0.0, 1.0))

static func _aabb_hit(origin: Vector3, dest: Vector3, mn: Vector3, mx: Vector3) -> float:
	var dir := dest - origin
	var tmin := 0.0
	var tmax := 1.0
	for i in 3:
		var o := origin[i]
		var d := dir[i]
		var a := mn[i]
		var b := mx[i]
		if absf(d) < 0.00001:
			if o < a or o > b:
				return 1.0
			continue
		var t1 := (a - o) / d
		var t2 := (b - o) / d
		if t1 > t2:
			var tmp := t1
			t1 = t2
			t2 = tmp
		tmin = maxf(tmin, t1)
		tmax = minf(tmax, t2)
		if tmin > tmax:
			return 1.0
	if tmin > 0.02 and tmin < 1.0:
		return tmin
	return 1.0

static func blockers() -> Array:
	if combat_clear:
		if not _combat_blockers.is_empty():
			return _combat_blockers
	elif not _blockers.is_empty():
		return _blockers
	var out: Array = []
	out.append({'kind': 'cyl', 'c': Landmarks.HONEY, 'r': 3.4, 'h': 7.4})
	out.append({'kind': 'cyl', 'c': Landmarks.WATCH, 'r': 4.8, 'h': 1.2})
	out.append({'kind': 'cyl', 'c': Landmarks.CAP, 'r': 6.0, 'h': 1.8})
	out.append({'kind': 'cyl', 'c': Vertical.TRUNK, 'r': 1.45, 'h': Vertical.TRUNK_TOP + 1.4})
	out.append({'kind': 'cyl', 'c': Vertical.PERCH, 'r': 2.1, 'h': Vertical.PERCH_RISE + 0.4})
	out.append({'kind': 'cyl', 'c': Vector2(-12.3, 12.42), 'r': 1.55, 'h': 4.2})
	out.append({'kind': 'cyl', 'c': Vector2(-5.8, -4.0), 'r': 1.15, 'h': 3.4})
	out.append({'kind': 'cyl', 'c': Vector2(54.0, 0.0), 'r': 8.5, 'h': 1.1})
	out.append({'kind': 'cyl', 'c': Vector2(73.0, 8.0), 'r': 4.2, 'h': 5.2})
	for i in 3:
		out.append({'kind': 'cyl', 'c': Vector2(37.1, 3.7 + float(i) * 0.46), 'r': 1.8, 'h': 2.0})
	for i in 4:
		out.append({'kind': 'cyl', 'c': Vector2(11.0 + float(i) * 7.0, 16.0 - float(i) * 3.5), 'r': 1.5, 'h': 1.4})
	if not combat_clear:
		var rng := RandomNumberGenerator.new()
		rng.seed = 6311
		for i in 36:
			var x := rng.randf_range(-108.0, 72.0)
			var z := rng.randf_range(-98.0, -34.0)
			var sc := rng.randf_range(0.75, 1.45)
			out.append({'kind': 'cyl', 'c': Vector2(x, z), 'r': 2.5 * sc, 'h': 14.0 * sc})
		for i in 12:
			out.append({'kind': 'cyl', 'c': Vector2(-33.0 + float(i) * 3.0, -62.0), 'r': 3.15, 'h': 3.8})
	var rr := RandomNumberGenerator.new()
	rr.seed = 9101
	for i in 64:
		rr.randf_range(79.0, 146.0)
		rr.randf_range(8.5, 18.0)
		rr.randf_range(0.6, 1.8)
	for i in 48:
		var rx := rr.randf_range(79.0, 144.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var rz := River.channel_z(rx) + side * rr.randf_range(7.2, 11.5)
		out.append({'kind': 'cyl', 'c': Vector2(rx, rz), 'r': 0.55, 'h': 2.8})
	var toy: Vector2 = Landmarks.TOY
	var boxes := [
		Vector3(-1.6, 1.1, -1.2), Vector3(1.5, 1.1, -1.0), Vector3(-0.2, 3.2, 0.4), Vector3(0.8, 5.2, 0.2)
	]
	for off: Vector3 in boxes:
		var c := Vector3(toy.x, 0.0, toy.y) + off
		out.append({'kind': 'box', 'mn': c - Vector3(1.25, 1.15, 1.25), 'mx': c + Vector3(1.25, 1.15, 1.25)})
	if combat_clear:
		_combat_blockers = out
	else:
		_blockers = out
	return out

static func solve(focus: Vector3, desired: Vector3, height_fn: Callable, extra: Array = [], boss: Vector3 = Vector3(INF, INF, INF)) -> Vector3:
	var result := desired
	var origin := Vector2(focus.x, focus.z)
	var ray := Vector2(result.x, result.z) - origin
	var dist := ray.length()
	if dist < 0.05:
		result.y = maxf(result.y, float(height_fn.call(origin)) + 0.55)
		return result
	var dir := ray / dist
	var limit := dist
	var vols: Array = blockers()
	vols.append_array(extra)
	for vol in vols:
		if String(vol.get('kind', '')) == 'cyl':
			var base := float(height_fn.call(vol.c))
			var top := base + float(vol.get('h', 2.0))
			var entry := _cyl_entry(origin, dir, dist, vol.c, float(vol.r))
			if entry < dist and result.y < top + 0.08 and _segment_y(focus, result, entry, dist) <= top + 0.12:
				if top <= focus.y + 2.2:
					var t := entry / dist
					if t > 0.08:
						result.y = maxf(result.y, focus.y + (top + 0.32 - focus.y) / t)
				else:
					limit = minf(limit, _cyl_hit(origin, dir, limit, vol.c, float(vol.r)))
		elif String(vol.get('kind', '')) == 'box':
			var t := _aabb_hit(focus, result, vol.mn, vol.mx)
			if t < 1.0:
				limit = minf(limit, maxf(0.42, dist * t - 0.18))
	if limit < dist:
		result = focus.lerp(desired, limit / dist)
		result.y = maxf(result.y, focus.y + 1.15)
	for i in range(1, 12):
		var a := float(i) / 11.0
		var sample := focus.lerp(result, a)
		var ground := float(height_fn.call(Vector2(sample.x, sample.z)))
		if sample.y < ground + 0.28:
			result.y += (ground + 0.28 - sample.y) / a
	var cam_g := float(height_fn.call(Vector2(result.x, result.z)))
	result.y = maxf(result.y, cam_g + 0.42)
	if is_finite(boss.x):
		var mid := (focus + boss) * 0.5
		var span := focus.distance_to(boss)
		if span < 16.0:
			var away := Vector3(result.x - mid.x, 0.0, result.z - mid.z)
			if away.length() < 0.2:
				away = Vector3(0.0, 0.0, 1.0)
			away = away.normalized()
			var want := mid + away * clampf(5.2 + span * 0.22, 5.4, 8.8)
			want.y = maxf(result.y, mid.y + 2.6)
			result = result.lerp(want, 0.55)
			result.y = maxf(result.y, float(height_fn.call(Vector2(result.x, result.z))) + 4.6)
			result.y = maxf(result.y, focus.y + 3.8)
	for vol in vols:
		if String(vol.get('kind', '')) != 'cyl':
			continue
		var c: Vector2 = vol.c
		var r: float = float(vol.r)
		var cam_q := Vector2(result.x, result.z)
		var top := float(height_fn.call(c)) + float(vol.get('h', 2.0))
		if result.y > top + 0.12:
			continue
		if cam_q.distance_to(c) < r + 0.15:
			var push := cam_q - c
			if push.length() < 0.05:
				push = Vector2(focus.x, focus.z) - c
			if push.length() < 0.05:
				push = Vector2(0, 1)
			cam_q = c + push.normalized() * (r + 0.35)
			result.x = cam_q.x
			result.z = cam_q.y
			result.y = maxf(result.y, float(vol.h) * 0.35 + float(height_fn.call(cam_q)) + 0.8)
	result.y = maxf(result.y, float(height_fn.call(Vector2(result.x, result.z))) + 0.42)
	return result

static func los_clear(focus: Vector3, cam: Vector3, height_fn: Callable, extra: Array = []) -> bool:
	if cam.y < float(height_fn.call(Vector2(cam.x, cam.z))) + 0.28:
		return false
	var origin := Vector2(focus.x, focus.z)
	var ray := Vector2(cam.x, cam.z) - origin
	var dist := ray.length()
	if dist < 0.05:
		return true
	var dir := ray / dist
	for vol in blockers() + extra:
		if String(vol.get('kind', '')) == 'cyl':
			var top := float(height_fn.call(vol.c)) + float(vol.get('h', 2.0))
			if cam.y >= top:
				continue
			var entry := _cyl_entry(origin, dir, dist, vol.c, float(vol.r))
			if entry < dist - 0.05 and _segment_y(focus, cam, entry, dist) < top + 0.2:
				return false
		elif String(vol.get('kind', '')) == 'box':
			var t := _aabb_hit(focus, cam, vol.mn, vol.mx)
			if t < 0.98:
				return false
	return true
