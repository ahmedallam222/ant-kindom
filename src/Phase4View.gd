extends Node3D
const CamSolve = preload('res://src/CamSolve.gd')
# View-only meshes for Phase 4 bosses, territory markers, rain, flood sheet, and the living raft.
const Bosses = preload('res://src/Bosses.gd')
const Territory = preload('res://src/Territory.gd')
const WorldEvents = preload('res://src/WorldEvents.gd')
const Look = preload('res://src/MacroLook.gd')
const Models = preload('res://src/ModelLib.gd')
var built := false
var _land: Variant = null
var _mantis: Node3D
var _frog: Node3D
var _frog_throat: Node3D
var _tele: MeshInstance3D
var _marks: MultiMeshInstance3D
var _patrols: MultiMeshInstance3D
var _rain: MultiMeshInstance3D
const Rain = preload('res://src/RainFx.gd')
var _flood: MeshInstance3D
var _raft: MeshInstance3D
var _cache: MeshInstance3D
var _shadow: MeshInstance3D

func _mat(col: Color, alpha: float = 1.0, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = 0.55
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _ground(q: Vector2) -> Vector3:
	if _land != null and _land.has_method('xyz'):
		return _land.call('xyz', q, 0.08)
	return Vector3(q.x, 0.08, q.y)

func _mantis_mesh() -> Node3D:
	var n: Node3D = Models.instantiate('boss_orchid_mantis', 2.15)
	return n

var _frog_alpha: float = 1.0

## Ease the frog's alpha towards the wanted value so it does not pop between frames.
func _fade_frog(want: float, t: float) -> void:
	if absf(want - _frog_alpha) < 0.004:
		return
	_frog_alpha = lerpf(_frog_alpha, want, clampf(maxf(t, 0.016) * 8.0, 0.0, 1.0))
	if absf(_frog_alpha - want) < 0.01:
		_frog_alpha = want
	for n in _frog.find_children('*', '', true, false):
		if not (n is MeshInstance3D) or n.mesh == null:
			continue
		for i in n.mesh.get_surface_count():
			var base: BaseMaterial3D = n.mesh.surface_get_material(i) as BaseMaterial3D
			if base == null:
				continue
			var m: StandardMaterial3D = base.duplicate() as StandardMaterial3D
			if m == null:
				continue
			var faded: bool = _frog_alpha < 0.999
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if faded else BaseMaterial3D.TRANSPARENCY_DISABLED
			m.albedo_color.a = _frog_alpha
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS if faded else BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
			n.set_surface_override_material(i, m)


func _frog_mesh() -> Node3D:
	var n: Node3D = Models.instantiate('boss_pond_frog', 2.05)
	_frog_throat = Models.find_named(n, 'Throat') as Node3D
	return n

func build(land: Variant) -> void:
	if built:
		return
	built = true
	_land = land
	_mantis = _mantis_mesh()
	add_child(_mantis)
	_frog = _frog_mesh()
	add_child(_frog)
	_tele = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.15
	ring.outer_radius = 1.38
	_tele.mesh = ring
	_tele.material_override = _mat(Color('ff6b5a'), 0.7, 0.6)
	_tele.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tele)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = Territory.SECTORS.size()
	var mark := CylinderMesh.new()
	mark.top_radius = 0.35
	mark.bottom_radius = 0.42
	mark.height = 0.18
	mm.mesh = mark
	_marks = MultiMeshInstance3D.new()
	_marks.multimesh = mm
	_marks.material_override = _mat(Color('c45a3a'))
	add_child(_marks)
	var pm := MultiMesh.new()
	pm.transform_format = MultiMesh.TRANSFORM_3D
	pm.instance_count = Territory.SECTORS.size()
	var bead := SphereMesh.new()
	bead.radius = 0.16
	bead.height = 0.22
	pm.mesh = bead
	_patrols = MultiMeshInstance3D.new()
	_patrols.multimesh = pm
	_patrols.material_override = _mat(Color('d24a32'), 1.0, 0.2)
	add_child(_patrols)
	var rm := MultiMesh.new()
	rm.transform_format = MultiMesh.TRANSFORM_3D
	rm.instance_count = WorldEvents.RAIN_CAP
	rm.mesh = Rain.streak_mesh()
	_rain = MultiMeshInstance3D.new()
	_rain.multimesh = rm
	_rain.material_override = Rain.streak_material()
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain)
	_flood = MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(9.0, 9.0)
	sheet.subdivide_width = 12
	sheet.subdivide_depth = 12
	_flood.mesh = sheet
	_flood.material_override = Look.water_material()
	_flood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flood)
	_raft = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.15
	disc.bottom_radius = 1.2
	disc.height = 0.12
	_raft.mesh = disc
	_raft.material_override = _mat(Color('c9a15a'), 0.95, 0.12)
	add_child(_raft)
	_cache = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.45, 0.28, 0.45)
	_cache.mesh = box
	_cache.material_override = _mat(Color('e0b15a'), 1.0, 0.3)
	add_child(_cache)
	_shadow = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.2
	cone.bottom_radius = 2.4
	cone.height = 0.06
	_shadow.mesh = cone
	_shadow.material_override = _mat(Color('1a2420'), 0.45)
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)

func sync(s: Variant, t: float) -> void:
	if not built or s == null:
		return
	var bosses: Dictionary = s.bosses if s.get('bosses') is Dictionary else Bosses.make()
	Bosses.ensure(bosses)
	var mantis: Dictionary = bosses.mantis
	var frog: Dictionary = bosses.frog
	var origin: Vector2 = s.p if s.get('p') is Vector2 else Vector2.ZERO
	var fx := int(s.fx) if s.get('fx') != null else 1
	if fx < 0:
		fx = 0 if bool(s.get('low_fx')) else 1
	var pset := Look.preset(fx)
	var cull := float(pset.actor_cull) + 12.0
	var cull2 := cull * cull
	_mantis.visible = (not bool(mantis.defeated) or bool(mantis.loot)) and origin.distance_squared_to(Bosses.pos_of(mantis)) <= cull2
	_frog.visible = (not bool(frog.defeated) or bool(frog.loot)) and origin.distance_squared_to(Bosses.pos_of(frog)) <= cull2
	if _mantis.visible:
		_mantis.position = _ground(Bosses.pos_of(mantis))
	if _frog.visible:
		_frog.position = _ground(Bosses.pos_of(frog))
	var camo := String(mantis.phase) == 'camouflage_ambush'
	_mantis.scale = Vector3.ONE * 2.15 * (0.82 if camo else 1.0)
	if camo and origin.distance_to(Bosses.pos_of(mantis)) <= 16.0:
		var pulse := 0.92 + 0.08 * sin(t * 6.0)
		_mantis.scale *= pulse
	if _frog_throat != null:
		var swell := 1.55 if String(frog.phase) == 'throat_swell_telegraph' else 1.0
		_frog_throat.scale = Vector3.ONE * swell
	# The player must always be able to see itself. When the frog stands between the lens and the
	# hero, the frog fades instead of hiding the player behind a green wall. The alternative, swinging
	# the camera around the hero until the line clears, was built and compared: it works, but it moves
	# the whole view forty degrees in the middle of a fight. Fading keeps the framing the player is
	# steering by and still shows the boss as a shape.
	var cam_node: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam_node != null:
		var hero_at := Vector3(origin.x, _frog.global_position.y + 0.35, origin.y)
		var blocked: bool = _frog.visible and CamSolve.blocks(cam_node.global_position, hero_at, _frog.global_position, 1.7)
		_fade_frog(0.12 if blocked else 1.0, t)
	var engaged := String(bosses.get('engaged', ''))
	_tele.visible = engaged != ''
	if engaged == 'mantis':
		_tele.position = _ground(Vector2(float(mantis.aim_x), float(mantis.aim_z))) + Vector3(0, 0.05, 0)
		_tele.visible = String(mantis.phase) in ['dual_scythe_telegraph', 'leap_strike']
		if _tele.visible:
			_tele.scale = Vector3.ONE * (1.15 + 0.2 * sin(t * 10.0))
	elif engaged == 'frog':
		_tele.position = _ground(Vector2(float(frog.aim_x), float(frog.aim_z))) + Vector3(0, 0.05, 0)
		_tele.visible = String(frog.phase) in ['throat_swell_telegraph', 'sticky_tongue_lash', 'splash_jump_shockwave']
		if _tele.visible:
			_tele.scale = Vector3.ONE * (1.15 + 0.2 * sin(t * 10.0))
	var terr: Dictionary = s.territory if s.get('territory') is Dictionary else Territory.make()
	Territory.ensure(terr)
	for i in Territory.SECTORS.size():
		var id: String = Territory.SECTORS[i]
		var sec: Dictionary = terr.sectors[id]
		var home := Territory.home_of(id)
		var xf := Transform3D(Basis.IDENTITY, _ground(home))
		_marks.multimesh.set_instance_transform(i, xf)
		var pq := Vector2(float(sec.patrol_x), float(sec.patrol_z))
		_patrols.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _ground(pq) + Vector3(0, 0.2, 0)))
	var wx: Dictionary = s.world_events if s.get('world_events') is Dictionary else WorldEvents.make()
	WorldEvents.ensure(wx)
	var raining := String(wx.weather) in ['overcast', 'rainstorm_flood']
	var rain_n := int(pset.rain_cap)
	_rain.visible = raining and rain_n > 0
	if _rain.multimesh != null:
		_rain.multimesh.visible_instance_count = rain_n if raining else 0
	if raining:
		for i in rain_n:
			var ox := fmod(float(i) * 1.7 + t * 3.0, 16.0) - 8.0
			var oz := fmod(float(i) * 2.3 + t * 1.4, 16.0) - 8.0
			var oy := 4.4 - fmod(t * 7.4 + float(i) * 0.37, 4.4)
			_rain.multimesh.set_instance_transform(i, Transform3D(Rain.tilt(), Vector3(origin.x + ox, oy, origin.y + oz)))
	_flood.visible = float(wx.flood) >= 0.18
	_flood.position = _ground(WorldEvents.POOL) + Vector3(0, 0.02 + float(wx.flood) * 0.28, 0)
	_flood.scale = Vector3.ONE * (0.90 + float(wx.flood) * 0.50)
	Look.water_material().set_shader_parameter('flood', float(wx.flood))
	Look.water_material().set_shader_parameter('rain', 1.0 if raining else 0.0)
	_raft.visible = bool(wx.raft)
	if bool(wx.raft):
		_raft.position = _ground(Vector2(float(wx.raft_x), float(wx.raft_z))) + Vector3(0, 0.12, 0)
	_cache.visible = bool(wx.cache)
	if bool(wx.cache):
		_cache.position = _ground(Vector2(float(wx.cache_x), float(wx.cache_z))) + Vector3(0, 0.16, 0)
	var warn := String(wx.get('warn', ''))
	_shadow.visible = warn != ''
	if warn != '':
		var dir := Vector2(float(wx.hose_x), float(wx.hose_z)) if warn == 'wx_hose' else Vector2(float(wx.mower_x), float(wx.mower_z))
		_shadow.position = _ground(s.p + dir * 2.4) + Vector3(0, 0.04, 0)
