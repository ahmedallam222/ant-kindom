extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	root.size = Vector2i(1280, 720)
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.ui.size = Vector2(1280, 720)

	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame

	game.command("slot0")

	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame

	var pos_text := OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "-9,12"
	var radius_text := OS.get_environment("RADIUS")
	if radius_text.is_empty():
		radius_text = "8"

	var pos_parts := pos_text.split(",")
	var x := float(pos_parts[0])
	var z := float(pos_parts[1])
	var radius := float(radius_text)
	var center := Vector3(x, 0, z)

	game.ui.mode = "play"
	game.s.inside = false
	game.s.deep = false
	game.s.zone = 0
	game.s.p = Vector2(x, z)

	for _i in range(20):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame

	var entries: Array = []
	for node in game.find_children("*", "MeshInstance3D", true, false):
		if node.mesh == null:
			continue
		var distance: float = node.global_position.distance_to(center)
		if distance <= radius:
			entries.append({"node": node, "distance": distance})

	entries.sort_custom(func(a, b): return a["distance"] < b["distance"])

	for entry in entries:
		var node: MeshInstance3D = entry["node"]
		var mesh: Mesh = node.mesh
		var surface_count := mesh.get_surface_count()
		var vertex_count := 0
		for surface_index in range(surface_count):
			vertex_count += mesh.surface_get_array_len(surface_index)

		var parent_names: Array[String] = []
		var parent := node.get_parent()
		while parent != null:
			parent_names.push_front(str(parent.name))
			parent = parent.get_parent()
		var parent_chain := "/".join(parent_names)

		var aabb_size := node.get_aabb().size
		var size_text := "Vector3(%.2f, %.2f, %.2f)" % [aabb_size.x, aabb_size.y, aabb_size.z]

		var material: Material = null
		if surface_count > 0:
			material = node.get_active_material(0)
		var material_class := material.get_class() if material != null else "null"
		var detail := ""

		if material is StandardMaterial3D:
			detail = "albedo=%s tex_null=%s" % [material.albedo_color, material.albedo_texture == null]
		elif material is ShaderMaterial:
			var shader_path := ""
			if material.shader != null:
				shader_path = material.shader.resource_path
			detail = "shader=%s" % shader_path

		print("%.2f | %s | %s | %s | surfaces=%d | verts=%d | size=%s | mat=%s | %s" % [
			entry["distance"],
			node.name,
			parent_chain,
			mesh.get_class(),
			surface_count,
			vertex_count,
			size_text,
			material_class,
			detail
		])

	print("PROBE done %d meshes" % entries.size())
	quit(0)