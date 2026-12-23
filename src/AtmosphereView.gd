extends Node3D
# Dew MultiMesh, sun/moon shafts, quality-tier atmosphere juice.
const Look = preload('res://src/MacroLook.gd')
const Night = preload('res://src/NightCycle.gd')
var built := false
var _dew: MultiMeshInstance3D
var _shafts: MultiMeshInstance3D
var shaken := 0.0
var dew_alive: PackedByteArray = PackedByteArray()

func build(_land: Variant) -> void:
	if built:
		return
	built = true
	var dmm := MultiMesh.new()
	dmm.transform_format = MultiMesh.TRANSFORM_3D
	dmm.instance_count = 36
	var drop := SphereMesh.new()
	drop.radius = 0.07
	drop.height = 0.11
	dmm.mesh = drop
	_dew = MultiMeshInstance3D.new()
	_dew.multimesh = dmm
	_dew.material_override = Look.dew_material()
	_dew.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dew)
	dew_alive.resize(36)
	dew_alive.fill(1)

	var smm := MultiMesh.new()
	smm.transform_format = MultiMesh.TRANSFORM_3D
	smm.instance_count = 6
	var quad := QuadMesh.new()
	quad.size = Vector2(2.4, 14.0)
	smm.mesh = quad
	_shafts = MultiMeshInstance3D.new()
	_shafts.multimesh = smm
	_shafts.material_override = Look.shaft_material()
	_shafts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shafts)

func shake(amount: float = 1.0) -> int:
	shaken = clampf(shaken + amount, 0.0, 1.0)
	var n := 0
	for i in dew_alive.size():
		if dew_alive[i] == 1 and (i % 3 == 0 or amount > 0.6):
			dew_alive[i] = 0
			n += 1
	Look.dew_material().set_shader_parameter('shaken', shaken)
	return n

func dew_count() -> int:
	var n := 0
	for i in dew_alive.size():
		n += int(dew_alive[i])
	return n

func sync(s: Variant, preview: float) -> void:
	if not built or s == null:
		return
	var fx := int(s.fx) if s.get('fx') != null else 1
	if fx < 0:
		fx = 0 if bool(s.low_fx) else 1
	Look.apply_quality(fx)
	var pset := Look.preset(fx)
	var secs := float(s.seconds) if s.get('seconds') != null else preview
	var ni := Night.info(secs, int(s.challenge) if s.get('challenge') != null else 1)
	var night := 1.0 if bool(ni.get('nocturnal', false)) else 0.0
	Look.set_night(night, 1.0 if s.has_method('rain') and s.rain() else 0.0)
	Look.shaft_material().set_shader_parameter('strength', 1.0 if bool(pset.shafts) else 0.0)
	visible = int(s.zone) == 0 and not bool(s.deep) and not bool(s.inside)
	var origin: Vector2 = s.p if s.get('p') is Vector2 else Vector2.ZERO
	var dew_n: int = int(pset.dew_count)
	_dew.visible = dew_n > 0
	if _dew.multimesh != null:
		_dew.multimesh.visible_instance_count = dew_n
		for i in dew_n:
			if i >= dew_alive.size() or dew_alive[i] == 0:
				_dew.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
				continue
			var a := float(i) * 2.399 + preview * 0.05
			var r := 1.4 + float(i % 7) * 0.55
			var pos := Vector3(origin.x + cos(a) * r, 0.22 + 0.04 * sin(preview * 2.0 + float(i)), origin.y + sin(a) * r)
			_dew.multimesh.set_instance_transform(i, Transform3D(Basis(), pos))
	var shaft_n: int = int(pset.shaft_count)
	_shafts.visible = shaft_n > 0
	if _shafts.multimesh != null:
		_shafts.multimesh.visible_instance_count = shaft_n
		for i in shaft_n:
			var ox := origin.x + float(i - 2) * 3.4
			var oz := origin.y - 4.0 - float(i) * 0.6
			var basis := Basis().rotated(Vector3.RIGHT, -0.55).rotated(Vector3.UP, 0.2 * float(i))
			_shafts.multimesh.set_instance_transform(i, Transform3D(basis, Vector3(ox, 7.2, oz)))
	if shaken > 0.0:
		shaken = maxf(0.0, shaken - 0.02)
		Look.dew_material().set_shader_parameter('shaken', shaken)
	if s.get('roll') != null and float(s.roll) > 0.12 and dew_n > 0:
		shake(0.7)
