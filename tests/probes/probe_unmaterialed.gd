extends SceneTree
# Test-only: what are the geometry instances that render with no material?
# SITE=<x,z> godot --headless --path /workspace/repo4 --script res://tests/probes/probe_unmaterialed.gd
const W = preload('res://src/World.gd')

var game: Node

func _initialize() -> void:
	call_deferred('go')

func mesh_of(gi: GeometryInstance3D) -> Mesh:
	if gi is MultiMeshInstance3D:
		var mm: MultiMesh = (gi as MultiMeshInstance3D).multimesh
		return null if mm == null else mm.mesh
	if gi is MeshInstance3D:
		return (gi as MeshInstance3D).mesh
	return null

func go() -> void:
	var site: String = OS.get_environment('SITE')
	if site.is_empty():
		site = '0,12'
	var parts: PackedStringArray = site.split(',')
	var s := W.new()
	s.p = Vector2(parts[0].to_float(), parts[1].to_float())
	s.face = Vector2(0.0, -1.0)
	s.low_fx = true
	s.inside = false
	s.seconds = 32.0
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	game.set_physics_process(false)
	game.set_process(false)
	for i in 40:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)

	# The chunk streamer fills in over idle frames, so let a few pass before walking the tree;
	# without them the scene holds only the base world and the counts are a fraction of the truth.
	for i in 60:
		await process_frame
	var bare: Array = []
	for n in game.find_children('*', 'GeometryInstance3D', true, false):
		var gi := n as GeometryInstance3D
		if gi.material_override != null:
			continue
		var m: Mesh = mesh_of(gi)
		if m == null:
			continue
		var missing: int = 0
		for si in m.get_surface_count():
			if m.surface_get_material(si) == null:
				missing += 1
		if missing > 0:
			bare.append(gi)

	print('BARE | instances with at least one surface that has no material: %d' % bare.size())
	var by_mesh: Dictionary = {}
	var by_parent: Dictionary = {}
	var by_class: Dictionary = {}
	for gi in bare:
		var m: Mesh = mesh_of(gi)
		var mkey: String = String(m.resource_path) if not String(m.resource_path).is_empty() else ('inline:' + String(m.get_class()))
		if m is ArrayMesh:
			mkey += ' tris=%d' % (m as ArrayMesh).get_faces().size()
		by_mesh[mkey] = int(by_mesh.get(mkey, 0)) + 1
		var par: Node = gi.get_parent()
		var pkey: String = 'orphan'
		if par != null:
			pkey = String(par.name) + ' <' + String(par.get_class()) + '>'
			var gp: Node = par.get_parent()
			if gp != null:
				pkey = String(gp.name) + '/' + pkey
		by_parent[pkey] = int(by_parent.get(pkey, 0)) + 1
		by_class[String(gi.get_class())] = int(by_class.get(String(gi.get_class()), 0)) + 1
	print('--- by class ---')
	for k in by_class.keys():
		print('CLASS | %5d  %s' % [by_class[k], k])
	print('--- by mesh ---')
	var mk: Array = by_mesh.keys()
	mk.sort_custom(func(a, b): return by_mesh[a] > by_mesh[b])
	for i in mini(10, mk.size()):
		print('MESH | %5d  %s' % [by_mesh[mk[i]], mk[i]])
	print('--- by owner node ---')
	var pk: Array = by_parent.keys()
	pk.sort_custom(func(a, b): return by_parent[a] > by_parent[b])
	for i in mini(10, pk.size()):
		print('OWNER | %5d  %s' % [by_parent[pk[i]], pk[i]])
	var sample: GeometryInstance3D = bare[0]
	print('SAMPLE | name=%s parent=%s pos=%s scale=%s visible=%s' % [
		String(sample.name), String(sample.get_parent().name), str(sample.global_position), str(sample.scale), str(sample.visible)])
	quit(0)
