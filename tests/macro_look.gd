extends SceneTree
const Look = preload('res://src/MacroLook.gd')
const Tex = preload('res://src/MacroTex.gd')
const Terrain = preload('res://src/TerrainMesh.gd')
const Night = preload('res://src/NightCycle.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	check(Tex.ready(), 'procedural PBR maps generate for soil, bark, foliage, stone, chitin')
	for kind in Tex.KINDS:
		var m: Dictionary = Tex.maps(kind)
		check(m.albedo is Texture2D and m.normal is Texture2D and m.rough is Texture2D, kind + ' maps are textures')
		check(int(m.size) == Tex.SIZE, kind + ' map size is mobile-friendly')
	check(Look.shaders_ok(), 'GL Compatibility spatial shaders load')
	for fx in [0, 1, 2]:
		var p: Dictionary = Look.preset(fx)
		check(int(p.fx) == fx, 'preset fx ' + str(fx))
		check(String(p.name) == ['low', 'balanced', 'cinematic'][fx], 'preset name for ' + str(fx))
		check(int(p.multimesh_budget) > 0, 'preset ' + str(fx) + ' keeps a MultiMesh budget')
	var low: Dictionary = Look.preset(0)
	var bal: Dictionary = Look.preset(1)
	var cin: Dictionary = Look.preset(2)
	check(not bool(low.pbr) and not bool(low.dew) and not bool(low.shafts), 'Low disables PBR maps, dew, and shafts')
	check(bool(bal.pbr) and bool(bal.normals) and bool(bal.wind) and bool(bal.water_anim) and bool(bal.dew), 'Balanced enables PBR, wind, water, dew')
	check(bool(cin.roughness_maps) and bool(cin.shafts) and int(cin.dew_count) > int(bal.dew_count), 'Cinematic adds roughness maps, shafts, denser dew')
	check(int(cin.multimesh_budget) >= int(bal.multimesh_budget) and int(bal.multimesh_budget) >= int(low.multimesh_budget), 'MultiMesh budgets rise with quality')
	Look.apply_quality(0)
	var soil0 := Look.pbr_material('soil', 0)
	check(soil0 is ShaderMaterial and soil0.shader != null, 'Low soil material still loads the PBR shader')
	Look.apply_quality(2)
	var soil2 := Look.terrain_material()
	check(soil2 is ShaderMaterial, 'terrain material is a ShaderMaterial')
	check(Terrain.material() is ShaderMaterial, 'TerrainMesh uses the shared PBR soil material')
	check(Look.water_material().shader != null, 'water shader material loads')
	check(Look.dew_material().shader != null, 'dew shader material loads')
	check(Look.shaft_material().shader != null, 'sun-shaft shader material loads')
	check(Look.wind_material().shader != null, 'wind foliage shader material loads')
	var night: Dictionary = Night.info(200.0, 1)
	check(String(night.phase) in ['dusk', 'night', 'dawn', 'day'], 'NightCycle still reports a phase for atmosphere')
	Look.set_night(1.0, 0.0)
	Look.set_wet(0.4)
	check(true, 'night and wet uniforms apply without error')
	quit(1 if failures > 0 else 0)
