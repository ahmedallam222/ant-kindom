extends Node3D

const MAX_NODES := 48
var built := false
var _land: Variant = null
var _pips: MultiMeshInstance3D

func _ground_y(q: Vector2, h: float) -> float:
	if _land != null and _land.has_method('xyz'):
		return float(_land.call('xyz', q, h).y)
	return h

func _kind_color(kind: String) -> Color:
	match kind:
		'food': return Color('ffd24a')
		'danger': return Color('ff4a38')
		'rally': return Color('ff8e38')
		'home': return Color('52e8a4')
		_: return Color('d8f0ff')

func build(land: Variant) -> void:
	if built: return
	built = true
	_land = land

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = MAX_NODES
	mm.visible_instance_count = 0
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.14
	mesh.radial_segments = 8
	mesh.rings = 4
	mm.mesh = mesh

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color('fff2cc')
	mat.emission_energy_multiplier = 0.75
	mat.roughness = 0.4

	_pips = MultiMeshInstance3D.new()
	_pips.multimesh = mm
	_pips.material_override = mat
	_pips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pips)

func sync(s: Variant, t: float) -> void:
	if not built or s == null: return
	var outdoors := not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	var sensing := bool(s.get('sense')) if not (s is Dictionary) else bool(s.get('sense', false))
	var pd_var: Variant = s.get('pheromones')
	# Player-facing scent drawing is retired; pips appear only while the ant is sensing.
	if not outdoors or not sensing or not (pd_var is Dictionary):
		_pips.multimesh.visible_instance_count = 0
		return
	var nodes_var: Variant = pd_var.get('nodes', [])
	if not (nodes_var is Array):
		_pips.multimesh.visible_instance_count = 0
		return
	var nodes: Array = nodes_var
	var count := mini(nodes.size(), MAX_NODES)
	var mm := _pips.multimesh
	mm.visible_instance_count = count
	var pulse := 0.9 + 0.1 * sin(t * 4.0)
	for i in count:
		var n: Dictionary = nodes[i]
		var q := Vector2(float(n.get('x', 0.0)), float(n.get('z', 0.0)))
		var pwr := clampf(float(n.get('power', 0.5)), 0.1, 1.5)
		var sc := pwr * pulse
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sc, sc * 0.6, sc)), Vector3(q.x, _ground_y(q, 0.14), q.y)))
		var c := _kind_color(String(n.get('kind', '')))
		c.a = clampf(pwr * 0.85, 0.18, 0.92)
		mm.set_instance_color(i, c)
