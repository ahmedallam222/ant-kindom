extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	var dt: float = 1.0 / 60.0
	var width: int = 960
	var height: int = 540
	var size_text: String = OS.get_environment("SIZE")
	var size_parts: PackedStringArray = size_text.split(",")
	if size_parts.size() >= 2:
		width = size_parts[0].strip_edges().to_int()
		height = size_parts[1].strip_edges().to_int()
	root.size = Vector2i(width, height)

	var packed_scene: PackedScene = load("res://Main.tscn") as PackedScene
	if packed_scene == null:
		print("M | no_scene")
		quit(0)
		return
	var game: Node = packed_scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(width, height)

	for _i: int in range(90):
		game.set("preview", float(game.get("preview")) + dt)
		game.call("_process", dt)

	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_text: String = OS.get_environment("POS")
	var pos_parts: PackedStringArray = pos_text.split(",")
	if pos_parts.size() >= 2:
		target = Vector2(pos_parts[0].strip_edges().to_float(), pos_parts[1].strip_edges().to_float())

	var step_count: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		step_count = maxi(0, steps_text.to_int())

	var sim: Object = game.get("s") as Object
	for _step: int in range(step_count):
		if sim != null:
			var current_position: Vector2 = sim.get("p")
			sim.set("p", current_position.lerp(target, 0.2))
			sim.call("tick", dt, Vector2.ZERO, false, 0.0)
		game.set("preview", float(game.get("preview")) + dt)
		game.call("_process", dt)

	if ui != null:
		ui.set("mode", "play")
	if sim != null:
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)

	for _i: int in range(40):
		game.set("preview", float(game.get("preview")) + dt)
		game.call("_process", dt)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("M | no_camera")
		quit(0)
		return
	print("M | cam=(%.2f, %.2f, %.2f) pos=%s" % [cam.global_position.x, cam.global_position.y, cam.global_position.z, OS.get_environment("POS")])

	var limit: int = 8
	var limit_text: String = OS.get_environment("LIMIT")
	if not limit_text.is_empty():
		limit = maxi(0, limit_text.to_int())

	var reported: int = 0
	var nodes: Array[Node] = game.find_children("*", "MeshInstance3D", true, false)
	for node: Node in nodes:
		if reported >= limit:
			break
		var chunk: MeshInstance3D = node as MeshInstance3D
		if chunk == null:
			continue
		if not String(chunk.name).contains("MeadowChunk"):
			continue
		if not chunk.is_visible_in_tree():
			continue
		var mesh: Mesh = chunk.mesh
		if mesh == null:
			continue
		var surface_count: int = mesh.get_surface_count()
		if surface_count < 1:
			continue

		var arrays: Array = mesh.surface_get_arrays(0)
		if arrays.size() <= Mesh.ARRAY_VERTEX:
			continue
		var vertex_data: Variant = arrays[Mesh.ARRAY_VERTEX]
		if not (vertex_data is PackedVector3Array):
			continue
		var vertices: PackedVector3Array = vertex_data
		if vertices.is_empty():
			continue
		var world_vertex: Vector3 = chunk.global_transform * vertices[0]
		if not cam.is_position_in_frustum(world_vertex):
			continue

		var material: Material = chunk.get_active_material(0)
		var material_class: String = "null"
		var shader_path: String = "n/a"
		var albedo: String = "n/a"
		var has_texture: bool = false
		if material != null:
			material_class = material.get_class()
			if material is ShaderMaterial:
				var shader_material: ShaderMaterial = material as ShaderMaterial
				if shader_material.shader != null:
					shader_path = shader_material.shader.resource_path
			elif material is BaseMaterial3D:
				var base_material: BaseMaterial3D = material as BaseMaterial3D
				albedo = str(base_material.albedo_color)
				has_texture = base_material.albedo_texture != null

		print("M | %s | surfaces=%d | class=%s | shader=%s | albedo=%s | tex=%s" % [chunk.name, surface_count, material_class, shader_path, albedo, str(has_texture)])
		reported += 1

	print("DONE")
	quit(0)
