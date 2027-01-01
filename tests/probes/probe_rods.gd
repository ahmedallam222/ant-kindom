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
	var rods: Array = []
	var whites: Array = []
	var found_nodes: Array[Node] = game.find_children("*", "MeshInstance3D", true, false)

	for found_node in found_nodes:
		var node: MeshInstance3D = found_node as MeshInstance3D
		if node == null:
			continue
		var mesh: Mesh = node.mesh
		if mesh == null:
			continue
		if not node.is_visible_in_tree():
			continue

		var distance: float = node.global_position.distance_to(center)
		if distance > radius:
			continue

		var chain := ""
		var parent: Node = node.get_parent()
		while parent != null:
			if chain.is_empty():
				chain = str(parent.name)
			else:
				chain = str(parent.name) + "/" + chain
			parent = parent.get_parent()

		var world_scale: Vector3 = node.global_transform.basis.get_scale()
		var aabb_size: Vector3 = node.get_aabb().size
		var world_size: Vector3 = Vector3(aabb_size.x * absf(world_scale.x), aabb_size.y * absf(world_scale.y), aabb_size.z * absf(world_scale.z))

		var material: Material = null
		if mesh.get_surface_count() > 0:
			material = node.get_active_material(0)
		else:
			material = node.material_override

		var color := Color(0.0, 0.0, 0.0, 0.0)
		var has_texture := true
		var lum := 0.0
		var mat_detail := ""
		var is_white := false

		if material is StandardMaterial3D:
			var standard_material: StandardMaterial3D = material
			color = standard_material.albedo_color
			has_texture = standard_material.albedo_texture == null
			lum = 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b
			mat_detail = "StandardMaterial3D albedo=" + color.to_html()
			var max_channel: float = maxf(color.r, maxf(color.g, color.b))
			var min_channel: float = minf(color.r, minf(color.g, color.b))
			is_white = lum >= 0.80 and max_channel - min_channel <= 0.10
		elif material is ShaderMaterial:
			var shader_material: ShaderMaterial = material
			if shader_material.shader != null:
				mat_detail = shader_material.shader.resource_path
		elif material != null:
			mat_detail = material.get_class()
		else:
			mat_detail = "null"

		var is_rod := false
		var rod_radius := 0.0
		var rod_height := 0.0
		if mesh is CylinderMesh:
			var cylinder: CylinderMesh = mesh
			if cylinder.radial_segments == 6:
				is_rod = true
				rod_radius = cylinder.top_radius * maxf(absf(world_scale.x), absf(world_scale.z))
				rod_height = cylinder.height * absf(world_scale.y)

		var data: Dictionary = {
			"node": node,
			"distance": distance,
			"chain": chain,
			"mesh_class": mesh.get_class(),
			"world_size": world_size,
			"color": color,
			"has_texture": has_texture,
			"lum": lum,
			"mat_detail": mat_detail,
			"is_rod": is_rod,
			"rod_radius": rod_radius,
			"rod_height": rod_height
		}
		entries.append(data)
		if is_rod and rod_radius <= 0.14:
			rods.append(data)
		if is_white:
			whites.append(data)

	entries.sort_custom(func(a, b): return float(a["distance"]) < float(b["distance"]))
	rods.sort_custom(func(a, b): return float(a["distance"]) < float(b["distance"]))
	whites.sort_custom(func(a, b): return float(a["distance"]) < float(b["distance"]))

	print("PROBE_RODS center=(%.1f, %.1f) radius=%.1f" % [x, z, radius])
	print("--- RODS (thin sticks, radius <= 0.14) ---")
	for item in rods:
		var e: Dictionary = item
		var n: MeshInstance3D = e["node"]
		print("%.2f | %s | %s | r=%.3f h=%.2f | y=%.2f | %s | lum=%.2f tex_null=%s" % [
			float(e["distance"]),
			str(n.name),
			str(e["chain"]),
			float(e["rod_radius"]),
			float(e["rod_height"]),
			n.global_position.y,
			str(e["mat_detail"]),
			float(e["lum"]),
			str(bool(e["has_texture"]))
		])

	print("--- WHITE (lum >= 0.80, low saturation) ---")
	for item in whites:
		var e: Dictionary = item
		var n: MeshInstance3D = e["node"]
		var entry_world_size: Vector3 = e["world_size"]
		print("%.2f | %s | %s | size=%.2f,%.2f,%.2f | %s | lum=%.2f tex_null=%s" % [
			float(e["distance"]),
			str(n.name),
			str(e["chain"]),
			entry_world_size.x,
			entry_world_size.y,
			entry_world_size.z,
			str(e["mat_detail"]),
			float(e["lum"]),
			str(bool(e["has_texture"]))
		])

	print("RODS=%d WHITE=%d TOTAL=%d" % [rods.size(), whites.size(), entries.size()])
	quit(0)