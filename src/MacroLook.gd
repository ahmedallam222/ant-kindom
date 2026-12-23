extends RefCounted
# Quality-aware GL Compatibility materials for Phase 2 macro-world graphics.
const Tex = preload('res://src/MacroTex.gd')
const PBR_SHADER = preload('res://src/PbrSurface.gdshader')
const WATER_SHADER = preload('res://src/WaterSurface.gdshader')
const DEW_SHADER = preload('res://src/DewDrop.gdshader')
const SHAFT_SHADER = preload('res://src/SunShaft.gdshader')
const WIND_SHADER = preload('res://src/WindFoliage.gdshader')
static var _pbr: Dictionary = {}
static var _terrain: ShaderMaterial
static var _water: ShaderMaterial
static var _dew: ShaderMaterial
static var _shaft: ShaderMaterial
static var _wind: ShaderMaterial
static var _fx := 1

static func preset(fx: int) -> Dictionary:
	var q := clampi(fx, 0, 2)
	return {
		'fx': q,
		'name': ['low', 'balanced', 'cinematic'][q],
		'pbr': q >= 1,
		'normals': q >= 1,
		'roughness_maps': q >= 2,
		'wind': q >= 1,
		'water_anim': q >= 1,
		'dew': q >= 1,
		'shafts': q >= 2,
		'moon_contrast': true,
		'multimesh_budget': 24 if q == 0 else (64 if q == 1 else 96),
		'dew_count': 0 if q == 0 else (18 if q == 1 else 36),
		'shaft_count': 0 if q < 2 else 6,
		'rain_cap': 12 if q == 0 else (28 if q == 1 else 48),
		'firefly_count': 6 if q == 0 else (12 if q == 1 else 18),
		'hauler_count': 3 if q == 0 else (6 if q == 1 else 8),
		'shadow_distance': 18.0 if q == 0 else (34.0 if q == 1 else 42.0),
		'foliage_distance': 9.0 if q == 0 else (18.0 if q == 1 else 25.0),
		'actor_cull': 14.0 if q == 0 else (20.0 if q == 1 else 25.0),
		'streamer_cap': 1 if q == 0 else 3,
		'shadows': q >= 1,
		'scaling_3d': 0.73 if q == 0 else 1.0,
	}

static func hauler_count(fx: int) -> int:
	var q := clampi(fx, 0, 2)
	return 3 if q == 0 else (6 if q == 1 else 8)

static func streamer_cap(fx: int) -> int:
	return 1 if clampi(fx, 0, 2) <= 0 else 3

static func apply_quality(fx: int) -> void:
	_fx = clampi(fx, 0, 2)
	var p := preset(_fx)
	for kind in Tex.KINDS:
		var m := pbr_material(kind, _fx)
		m.set_shader_parameter('use_maps', 1.0 if p.pbr else 0.0)
		m.set_shader_parameter('use_normal', 1.0 if p.normals else 0.0)
		m.set_shader_parameter('use_rough', 1.0 if p.roughness_maps else 0.0)
	if _water != null:
		_water.set_shader_parameter('cheap', 0.0 if p.water_anim else 1.0)
		_water.set_shader_parameter('foam', 0.2 if _fx == 0 else 0.45)
	if _wind != null:
		_wind.set_shader_parameter('cheap', 0.0 if p.wind else 1.0)
		_wind.set_shader_parameter('wind_strength', 1.0 if p.wind else 0.0)
	if _dew != null:
		_dew.set_shader_parameter('glistening', 1.0 if p.dew else 0.35)
	if _terrain != null:
		_sync_terrain()

static func pbr_material(kind: String, fx: int = -1) -> ShaderMaterial:
	var q := _fx if fx < 0 else clampi(fx, 0, 2)
	var key := kind + str(q)
	if _pbr.has(key):
		return _pbr[key]
	var maps: Dictionary = Tex.maps(kind)
	var m := ShaderMaterial.new()
	m.shader = PBR_SHADER
	m.set_shader_parameter('albedo_map', maps.albedo)
	m.set_shader_parameter('normal_map', maps.normal)
	m.set_shader_parameter('rough_map', maps.rough)
	var p := preset(q)
	m.set_shader_parameter('use_maps', 1.0 if p.pbr else 0.0)
	m.set_shader_parameter('use_normal', 1.0 if p.normals else 0.0)
	m.set_shader_parameter('use_rough', 1.0 if p.roughness_maps else 0.0)
	m.set_shader_parameter('vertex_tint', 1.0 if kind == 'soil' else 0.0)
	m.set_shader_parameter('uv_scale', 0.22 if kind == 'soil' else 0.35)
	m.set_shader_parameter('biome_blend', 0.0)
	if kind == 'soil':
		var grass: Dictionary = Tex.maps('grass')
		var sand: Dictionary = Tex.maps('sand')
		var mud: Dictionary = Tex.maps('mud')
		m.set_shader_parameter('grass_albedo', grass.albedo)
		m.set_shader_parameter('sand_albedo', sand.albedo)
		m.set_shader_parameter('mud_albedo', mud.albedo)
		m.set_shader_parameter('grass_normal', grass.normal)
		m.set_shader_parameter('sand_normal', sand.normal)
		m.set_shader_parameter('mud_normal', mud.normal)
	_pbr[key] = m
	return m

static func _sync_terrain() -> void:
	var src := pbr_material('soil', _fx)
	var p := preset(_fx)
	_terrain.set_shader_parameter('albedo_map', src.get_shader_parameter('albedo_map'))
	_terrain.set_shader_parameter('normal_map', src.get_shader_parameter('normal_map'))
	_terrain.set_shader_parameter('rough_map', src.get_shader_parameter('rough_map'))
	_terrain.set_shader_parameter('grass_albedo', src.get_shader_parameter('grass_albedo'))
	_terrain.set_shader_parameter('sand_albedo', src.get_shader_parameter('sand_albedo'))
	_terrain.set_shader_parameter('mud_albedo', src.get_shader_parameter('mud_albedo'))
	_terrain.set_shader_parameter('grass_normal', src.get_shader_parameter('grass_normal'))
	_terrain.set_shader_parameter('sand_normal', src.get_shader_parameter('sand_normal'))
	_terrain.set_shader_parameter('mud_normal', src.get_shader_parameter('mud_normal'))
	_terrain.set_shader_parameter('use_maps', 1.0 if p.pbr else 0.0)
	_terrain.set_shader_parameter('use_normal', 1.0 if p.normals else 0.0)
	_terrain.set_shader_parameter('use_rough', 1.0 if p.roughness_maps else 0.0)
	_terrain.set_shader_parameter('biome_blend', 1.0 if _fx > 0 else 0.0)
	var wet: Variant = src.get_shader_parameter('wet')
	_terrain.set_shader_parameter('wet', 0.0 if wet == null else float(wet))

static func terrain_material() -> ShaderMaterial:
	if _terrain != null:
		return _terrain
	var src := pbr_material('soil', _fx)
	_terrain = src.duplicate() as ShaderMaterial
	_sync_terrain()
	return _terrain

static func water_material() -> ShaderMaterial:
	if _water == null:
		_water = ShaderMaterial.new()
		_water.shader = WATER_SHADER
		_water.set_shader_parameter('cheap', 0.0 if preset(_fx).water_anim else 1.0)
		_water.set_shader_parameter('foam', 0.2 if _fx == 0 else 0.45)
		_water.set_shader_parameter('deep_col', Color(0.03, 0.28, 0.38, 0.82))
		_water.set_shader_parameter('shallow_col', Color(0.08, 0.48, 0.54, 0.70))
	return _water

static func dew_material() -> ShaderMaterial:
	if _dew == null:
		_dew = ShaderMaterial.new()
		_dew.shader = DEW_SHADER
	return _dew

static func shaft_material() -> ShaderMaterial:
	if _shaft == null:
		_shaft = ShaderMaterial.new()
		_shaft.shader = SHAFT_SHADER
	return _shaft

static func wind_material() -> ShaderMaterial:
	if _wind == null:
		_wind = ShaderMaterial.new()
		_wind.shader = WIND_SHADER
	return _wind

static func shaders_ok() -> bool:
	for sh in [PBR_SHADER, WATER_SHADER, DEW_SHADER, SHAFT_SHADER, WIND_SHADER]:
		if sh == null:
			return false
		var code := String(sh.code)
		if not code.contains('shader_type spatial'):
			return false
	return Tex.ready()

static func set_wet(v: float) -> void:
	var wet := clampf(v, 0.0, 1.0)
	for kind in Tex.KINDS:
		pbr_material(kind).set_shader_parameter('wet', wet)
	if _terrain != null:
		_terrain.set_shader_parameter('wet', wet)

static func set_night(night: float, rain: float) -> void:
	water_material().set_shader_parameter('night', clampf(night, 0.0, 1.0))
	water_material().set_shader_parameter('rain', clampf(rain, 0.0, 1.0))
	water_material().set_shader_parameter('flood', clampf(rain, 0.0, 1.0))
	dew_material().set_shader_parameter('night', clampf(night, 0.0, 1.0))
	shaft_material().set_shader_parameter('night', clampf(night, 0.0, 1.0))
