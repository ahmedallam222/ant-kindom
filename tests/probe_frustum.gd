extends SceneTree

const FRAME_DT: float = 1.0 / 60.0

func _initialize() -> void:
	call_deferred("go")

func _advance_preview(game: Node) -> void:
	var preview: float = float(game.get("preview"))
	game.set("preview", preview + FRAME_DT)
	game.call("_process", FRAME_DT)

func _warm_up(game: Node, iterations: int) -> void:
	for _iteration: int in range(iterations):
		_advance_preview(game)

func go() -> void:
	var width: int = 960
	var height: int = 540
	var size_parts: PackedStringArray = OS.get_environment("SIZE").split(",")
	if size_parts.size() >= 2:
		width = size_parts[0].to_int()
		height = size_parts[1].to_int()
	root.size = Vector2i(width, height)

	var main_scene: PackedScene = load("res://Main.tscn") as PackedScene
	if main_scene == null:
		print("FR | no_scene")
		quit(0)
		return

	var game: Node = main_scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(width, height)

	_warm_up(game, 90)
	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_parts: PackedStringArray = OS.get_environment("POS").split(",")
	if pos_parts.size() >= 2:
		target = Vector2(pos_parts[0].to_float(), pos_parts[1].to_float())

	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = steps_text.to_int()
	if steps < 1:
		steps = 1

	var sim: Object = game.get("s") as Object
	if sim == null:
		print("FR | no_sim")
		quit(0)
		return

	for step: int in range(steps):
		var from_pos: Vector2 = sim.get("p")
		var weight: float = float(step + 1) / float(steps)
		sim.set("p", from_pos.lerp(target, weight))
		sim.call("tick", FRAME_DT, Vector2.ZERO, false, 0.0)
		_advance_preview(game)

	if ui != null:
		ui.set("mode", "play")
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)
	_warm_up(game, 40)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("FR | no_camera")
		quit(0)
		return

	print("FR | cam=(%.2f, %.2f, %.2f) fov=%.1f far=%.1f" % [
		cam.global_position.x,
		cam.global_position.y,
		cam.global_position.z,
		cam.fov,
		cam.far
	])

	var total_in_frustum: int = 0
	var visible_nodes: int = 0
	var mesh_nodes: Array[Node] = game.find_children("*", "MeshInstance3D", true, false)

	for child: Node in mesh_nodes:
		var instance: MeshInstance3D = child as MeshInstance3D
		if instance == null or not instance.is_visible_in_tree():
			continue

		var mesh: Mesh = instance.mesh
		if mesh == null:
			continue

		visible_nodes += 1
		if mesh.get_surface_count() < 1:
			continue

		var arrays_value: Variant = mesh.surface_get_arrays(0)
		if arrays_value == null or not (arrays_value is Array):
			continue

		var arrays: Array = arrays_value
		if arrays.size() <= Mesh.ARRAY_VERTEX:
			continue

		var vertices_value: Variant = arrays[Mesh.ARRAY_VERTEX]
		if not (vertices_value is PackedVector3Array):
			continue

		var vertices: PackedVector3Array = vertices_value
		var vertex_limit: int = mini(vertices.size(), 100000)
		var instance_transform: Transform3D = instance.global_transform
		var count: int = 0

		for index: int in range(vertex_limit):
			var world_v: Vector3 = instance_transform * vertices[index]
			if cam.is_position_in_frustum(world_v):
				count += 1

		if count > 0:
			print("FR | %s | in_frustum=%d" % [instance.name, count])
		total_in_frustum += count

	print("FR | nodes=%d total_in_frustum=%d" % [visible_nodes, total_in_frustum])

	var sky_found: bool = false
	var environment_nodes: Array[Node] = game.find_children("*", "WorldEnvironment", true, false)
	if not environment_nodes.is_empty():
		var world_environment: WorldEnvironment = environment_nodes[0] as WorldEnvironment
		if world_environment != null:
			var environment: Environment = world_environment.environment
			if environment != null and environment.sky != null:
				sky_found = true

	var sky_text: String = "true" if sky_found else "false"
	print("FR | sky=%s" % [sky_text])
	print("DONE")
	quit(0)
