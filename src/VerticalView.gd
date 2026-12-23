extends Node3D
# Climbable trunk, leaf bridge, perch, and forest tunnel mouth.
const Vertical = preload('res://src/Vertical.gd')
const Look = preload('res://src/MacroLook.gd')
const Biomes = preload('res://src/BiomeRegistry.gd')
var built := false
var _leaf: MeshInstance3D

func _ground(q: Vector2) -> float:
	return Biomes.height(q) if Biomes.in_expanded(q) else 0.0

func build(_land: Variant) -> void:
	if built:
		return
	built = true
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.85
	trunk.bottom_radius = 1.25
	trunk.height = Vertical.TRUNK_TOP + 1.2
	trunk.radial_segments = 10
	var tmi := MeshInstance3D.new()
	tmi.mesh = trunk
	tmi.material_override = Look.pbr_material('bark')
	tmi.position = Vector3(Vertical.TRUNK.x, _ground(Vertical.TRUNK) + trunk.height * 0.5, Vertical.TRUNK.y)
	add_child(tmi)

	var canopy := SphereMesh.new()
	canopy.radius = 2.4
	canopy.height = 2.2
	var cmi := MeshInstance3D.new()
	cmi.mesh = canopy
	cmi.material_override = Look.wind_material()
	cmi.position = Vector3(Vertical.TRUNK.x, _ground(Vertical.TRUNK) + Vertical.TRUNK_TOP + 0.8, Vertical.TRUNK.y)
	add_child(cmi)

	var leaf := BoxMesh.new()
	var span := Vertical.BRIDGE_A.distance_to(Vertical.BRIDGE_B)
	leaf.size = Vector3(Vertical.BRIDGE_HALF * 2.0, 0.12, span)
	_leaf = MeshInstance3D.new()
	_leaf.mesh = leaf
	_leaf.material_override = Look.pbr_material('foliage')
	var mid := (Vertical.BRIDGE_A + Vertical.BRIDGE_B) * 0.5
	_leaf.position = Vector3(mid.x, _ground(mid) + Vertical.BRIDGE_RISE * 0.72, mid.y)
	add_child(_leaf)

	var perch := CylinderMesh.new()
	perch.top_radius = 1.6
	perch.bottom_radius = 1.9
	perch.height = Vertical.PERCH_RISE
	var pmi := MeshInstance3D.new()
	pmi.mesh = perch
	pmi.material_override = Look.pbr_material('stone')
	pmi.position = Vector3(Vertical.PERCH.x, _ground(Vertical.PERCH) + Vertical.PERCH_RISE * 0.5, Vertical.PERCH.y)
	add_child(pmi)

	var mouth := CylinderMesh.new()
	mouth.top_radius = 1.15
	mouth.bottom_radius = 1.45
	mouth.height = 0.7
	var mmi := MeshInstance3D.new()
	mmi.mesh = mouth
	mmi.material_override = Look.pbr_material('soil')
	mmi.position = Vector3(Vertical.TUNNEL.x, _ground(Vertical.TUNNEL) + 0.2, Vertical.TUNNEL.y)
	add_child(mmi)

func surface_at(x: float, z: float) -> float:
	return Vertical.surface_at(Vector2(x, z))

func sync(s: Variant, _preview: float) -> void:
	if s == null:
		return
	visible = int(s.zone) == 0 and not bool(s.deep) and not bool(s.inside)
	if _leaf != null:
		_leaf.rotation.z = sin(_preview * 0.6) * 0.02
