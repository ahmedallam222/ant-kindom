extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	root.size = Vector2i(640, 360)
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.ui.size = Vector2(640, 360)
	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	game.command("slot0")
	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	game.ui.mode = "play"
	game.s.inside = false
	game.s.deep = false
	game.s.zone = 0
	var pos_text: String = OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "-9,12"
	var pos_parts: PackedStringArray = pos_text.split(",")
	game.s.p = Vector2(pos_parts[0].to_float(), pos_parts[1].to_float())
	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame

	var entries: Array = []
	var total_verts: int = 0
	var visible_count: int = 0
	var found: Array = game.find_children("*", "MeshInstance3D", true, false)
	for entry in found:
		var mi: MeshInstance3D = entry as MeshInstance3D
		if mi == null:
			continue
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var mesh: Mesh = mi.mesh
		var verts: int = 0
		if mesh is ArrayMesh:
			var am: ArrayMesh = mesh
			for i in range(am.get_surface_count()):
				verts += am.surface_get_array_len(i)
		else:
			var faces: PackedVector3Array = mesh.get_faces()
			verts = faces.size()
		var names: PackedStringArray = PackedStringArray()
		var parent: Node = mi.get_parent()
		while parent != null:
			names.insert(0, str(parent.name))
			parent = parent.get_parent()
		var chain: String = "/".join(names)
		entries.append({'node': mi, 'verts': verts, 'chain': chain})
		visible_count += 1
		total_verts += verts

	entries.sort_custom(func(a, b): return int(a['verts']) > int(b['verts']))
	print("VERTS | pos=%s visible=%d total_verts=%d" % [pos_text, visible_count, total_verts])
	for i in range(mini(12, entries.size())):
		var e: Dictionary = entries[i]
		var top_mi: MeshInstance3D = e['node']
		print("VERTS | top %2d verts=%7d %s | %s" % [i, int(e['verts']), top_mi.name, e['chain']])
	quit(0)