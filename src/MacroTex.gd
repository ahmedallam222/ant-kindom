extends RefCounted
# Procedural PBR maps for GL Compatibility / Android. Generated once, cached.
const SIZE := 64
const KINDS := ['soil', 'bark', 'foliage', 'stone', 'chitin']
static var _cache: Dictionary = {}

static func _hash(x: int, y: int, s: int) -> float:
	var n := sin(float(x) * 127.1 + float(y) * 311.7 + float(s) * 74.7) * 43758.5453
	return n - floorf(n)

static func _noise(x: float, y: float, s: int) -> float:
	var x0 := int(floor(x))
	var y0 := int(floor(y))
	var fx := x - float(x0)
	var fy := y - float(y0)
	var a := _hash(x0, y0, s)
	var b := _hash(x0 + 1, y0, s)
	var c := _hash(x0, y0 + 1, s)
	var d := _hash(x0 + 1, y0 + 1, s)
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uy := fy * fy * (3.0 - 2.0 * fy)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uy)

static func _fbm(x: float, y: float, s: int) -> float:
	var v := 0.0
	var a := 0.5
	var f := 1.0
	for i in 4:
		v += a * _noise(x * f, y * f, s + i * 17)
		f *= 2.03
		a *= 0.5
	return v

static func _height(kind: String, x: float, y: float) -> float:
	match kind:
		'soil':
			return _fbm(x * 0.18, y * 0.18, 11) * 0.7 + _fbm(x * 0.55, y * 0.55, 19) * 0.3
		'bark':
			var grain := absf(sin(x * 0.55 + _fbm(x * 0.08, y * 0.22, 23) * 2.4))
			return grain * 0.65 + _fbm(x * 0.4, y * 0.12, 29) * 0.35
		'foliage':
			return _fbm(x * 0.22, y * 0.22, 31) * 0.55 + absf(sin(x * 0.4) * cos(y * 0.33)) * 0.45
		'stone':
			return _fbm(x * 0.14, y * 0.14, 37) * 0.8 + _noise(x * 0.9, y * 0.9, 41) * 0.2
		'chitin':
			var plates := absf(sin(x * 0.7) * sin(y * 0.7))
			return plates * 0.55 + _fbm(x * 0.35, y * 0.35, 43) * 0.45
	return _fbm(x * 0.2, y * 0.2, 3)

static func _albedo_color(kind: String, h: float, x: float, y: float) -> Color:
	match kind:
		'soil':
			var lo := Color(0.22, 0.14, 0.08)
			var hi := Color(0.48, 0.34, 0.16)
			var moss := Color(0.24, 0.32, 0.12)
			var c := lo.lerp(hi, h)
			if _fbm(x * 0.12, y * 0.12, 51) > 0.62:
				c = c.lerp(moss, 0.45)
			return c
		'bark':
			return Color(0.16, 0.09, 0.05).lerp(Color(0.42, 0.26, 0.12), h)
		'foliage':
			return Color(0.12, 0.28, 0.08).lerp(Color(0.42, 0.62, 0.18), h)
		'stone':
			return Color(0.28, 0.28, 0.27).lerp(Color(0.62, 0.60, 0.55), h)
		'chitin':
			return Color(0.18, 0.08, 0.04).lerp(Color(0.55, 0.28, 0.10), h)
	return Color(h, h, h)

static func _rough(kind: String, h: float) -> float:
	match kind:
		'soil':
			return clampf(0.92 - h * 0.12, 0.7, 0.98)
		'bark':
			return clampf(0.88 - h * 0.18, 0.55, 0.96)
		'foliage':
			return clampf(0.7 - h * 0.15, 0.4, 0.85)
		'stone':
			return clampf(0.78 - h * 0.22, 0.4, 0.9)
		'chitin':
			return clampf(0.28 + h * 0.2, 0.12, 0.55)
	return 0.85

static func maps(kind: String) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]
	var alb := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var nrm := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var rgh := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var hs: PackedFloat32Array = PackedFloat32Array()
	hs.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			hs[y * SIZE + x] = _height(kind, float(x), float(y))
	for y in SIZE:
		for x in SIZE:
			var h: float = hs[y * SIZE + x]
			var col := _albedo_color(kind, h, float(x), float(y))
			alb.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
			var xl: float = hs[y * SIZE + ((x - 1 + SIZE) % SIZE)]
			var xr: float = hs[y * SIZE + ((x + 1) % SIZE)]
			var yu: float = hs[((y - 1 + SIZE) % SIZE) * SIZE + x]
			var yd: float = hs[((y + 1) % SIZE) * SIZE + x]
			var nx := (xl - xr) * 1.8
			var ny := (yu - yd) * 1.8
			var nz := 1.0
			var inv := 1.0 / sqrt(nx * nx + ny * ny + nz * nz)
			nrm.set_pixel(x, y, Color(nx * inv * 0.5 + 0.5, ny * inv * 0.5 + 0.5, nz * inv * 0.5 + 0.5, 1.0))
			var r := _rough(kind, h)
			rgh.set_pixel(x, y, Color(r, r, r, 1.0))
	alb.generate_mipmaps()
	nrm.generate_mipmaps()
	rgh.generate_mipmaps()
	var pack := {
		'albedo': ImageTexture.create_from_image(alb),
		'normal': ImageTexture.create_from_image(nrm),
		'rough': ImageTexture.create_from_image(rgh),
		'kind': kind,
		'size': SIZE,
	}
	_cache[kind] = pack
	return pack

static func ready() -> bool:
	for k in KINDS:
		var m: Dictionary = maps(k)
		if m.albedo == null or m.normal == null or m.rough == null:
			return false
		if int(m.size) != SIZE:
			return false
	return true
