extends RefCounted
# Tiling PBR maps for GL Compatibility / Android. Prefers committed PNGs, with a procedural fallback.
const SIZE := 360
const KINDS := ['soil', 'bark', 'foliage', 'stone', 'chitin', 'grass', 'sand', 'mud', 'wood']
const TEX_DIR := 'res://assets/textures/'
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

static func _noise_wrap(x: float, y: float, s: int, period: int) -> float:
	var x0 := int(floor(x))
	var y0 := int(floor(y))
	var fx := x - float(x0)
	var fy := y - float(y0)
	var x0m := posmod(x0, period)
	var y0m := posmod(y0, period)
	var x1m := posmod(x0 + 1, period)
	var y1m := posmod(y0 + 1, period)
	var a := _hash(x0m, y0m, s)
	var b := _hash(x1m, y0m, s)
	var c := _hash(x0m, y1m, s)
	var d := _hash(x1m, y1m, s)
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uy := fy * fy * (3.0 - 2.0 * fy)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uy)

static func _fbm_wrap(x: float, y: float, s: int, period: int) -> float:
	var v := 0.0
	var a := 0.5
	var f := 1.0
	var p := period
	for i in 4:
		v += a * _noise_wrap(x * f, y * f, s + i * 17, p)
		f *= 2.0
		p *= 2
		a *= 0.5
	return v

static func _height(kind: String, x: float, y: float) -> float:
	match kind:
		'soil':
			return _fbm(x * 0.18, y * 0.18, 11) * 0.7 + _fbm(x * 0.55, y * 0.55, 19) * 0.3
		'bark', 'wood':
			var grain := absf(sin(x * 0.55 + _fbm(x * 0.08, y * 0.22, 23) * 2.4))
			return grain * 0.65 + _fbm(x * 0.4, y * 0.12, 29) * 0.35
		'foliage', 'grass':
			return _fbm(x * 0.22, y * 0.22, 31) * 0.55 + absf(sin(x * 0.4) * cos(y * 0.33)) * 0.45
		'stone':
			return _fbm(x * 0.14, y * 0.14, 37) * 0.8 + _noise(x * 0.9, y * 0.9, 41) * 0.2
		'sand':
			return absf(sin(y * 0.42 + _fbm(x * 0.1, y * 0.1, 47) * 1.4)) * 0.7 + _fbm(x * 0.3, y * 0.3, 48) * 0.3
		'mud':
			return _fbm(x * 0.16, y * 0.16, 53) * 0.75 + _fbm(x * 0.4, y * 0.4, 54) * 0.25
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
		'wood':
			return Color(0.42, 0.26, 0.12).lerp(Color(0.72, 0.50, 0.26), h)
		'foliage', 'grass':
			return Color(0.12, 0.28, 0.08).lerp(Color(0.42, 0.62, 0.18), h)
		'stone':
			return Color(0.28, 0.28, 0.27).lerp(Color(0.62, 0.60, 0.55), h)
		'sand':
			return Color(0.62, 0.46, 0.24).lerp(Color(0.86, 0.72, 0.42), h)
		'mud':
			return Color(0.16, 0.13, 0.09).lerp(Color(0.34, 0.28, 0.16), h)
		'chitin':
			return Color(0.18, 0.08, 0.04).lerp(Color(0.55, 0.28, 0.10), h)
	return Color(h, h, h)

static func _rough(kind: String, h: float) -> float:
	match kind:
		'soil', 'mud':
			return clampf(0.92 - h * 0.12, 0.7, 0.98)
		'bark', 'wood':
			return clampf(0.88 - h * 0.18, 0.55, 0.96)
		'foliage', 'grass':
			return clampf(0.7 - h * 0.15, 0.4, 0.85)
		'stone', 'sand':
			return clampf(0.78 - h * 0.22, 0.4, 0.9)
		'chitin':
			return clampf(0.28 + h * 0.2, 0.12, 0.55)
	return 0.85

static func _file_kind(kind: String) -> String:
	if kind == 'foliage':
		return 'grass'
	return kind

static func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
		return null
	var res: Resource = load(path)
	if res is Texture2D:
		return res
	var img := Image.new()
	if img.load(path) != OK:
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _from_files(kind: String) -> Dictionary:
	var file_kind := _file_kind(kind)
	var alb := _load_tex(TEX_DIR + file_kind + '_albedo.png')
	var nrm := _load_tex(TEX_DIR + file_kind + '_normal.png')
	if kind == 'chitin':
		nrm = _load_tex(TEX_DIR + 'chitin_normal.png')
		if nrm == null:
			return {}
		alb = _chitin_albedo()
	if alb == null or nrm == null:
		return {}
	var rgh := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	rgh.fill(Color(0.86, 0.86, 0.86, 1.0))
	rgh.generate_mipmaps()
	return {
		'albedo': alb,
		'normal': nrm,
		'rough': ImageTexture.create_from_image(rgh),
		'kind': kind,
		'size': SIZE,
		'from_file': true,
	}

static func _chitin_albedo() -> Texture2D:
	var alb := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var u := float(x) / float(SIZE)
			var v := float(y) / float(SIZE)
			var plates := absf(sin(u * 18.0 * PI) * sin(v * 18.0 * PI))
			var h := plates * 0.55 + _fbm_wrap(u * 20.0, v * 20.0, 71, 20) * 0.45
			var col := Color(0.18, 0.08, 0.04).lerp(Color(0.55, 0.28, 0.10), h)
			alb.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
	alb.generate_mipmaps()
	return ImageTexture.create_from_image(alb)

static func _procedural(kind: String) -> Dictionary:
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
	return {
		'albedo': ImageTexture.create_from_image(alb),
		'normal': ImageTexture.create_from_image(nrm),
		'rough': ImageTexture.create_from_image(rgh),
		'kind': kind,
		'size': SIZE,
		'from_file': false,
	}

static func maps(kind: String) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]
	var pack: Dictionary = _from_files(kind)
	if pack.is_empty():
		pack = _procedural(kind)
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

static func files_present() -> bool:
	for name in ['soil_albedo', 'soil_normal', 'grass_albedo', 'grass_normal', 'sand_albedo', 'sand_normal', 'mud_albedo', 'mud_normal', 'bark_albedo', 'bark_normal', 'wood_albedo', 'wood_normal', 'stone_albedo', 'stone_normal', 'chitin_normal']:
		if not FileAccess.file_exists(TEX_DIR + name + '.png'):
			return false
	return true
