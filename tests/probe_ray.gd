extends SceneTree

const FRAME_DT: float = 1.0 / 60.0

func _initialize() -> void:
	call_deferred("go")

func _parse_pair(text: String, fallback: Vector2) -> Vector2:
	var parts: PackedStringArray = text.split(",")
	if parts.size() < 2:
		return fallback
	return Vector2(parts[0].strip_edges().to_float(), parts[1].strip_edges().to_float())

func _advance_frame(game: Node) -> void:
	game.set("preview", float(game.get("preview")) + FRAME_DT)
	game.call("_process", FRAME_DT)

func _lineage(node: Node, game: Node) -> String:
	var names: Array[String] = []
	var current: Node = node.get_parent()
	while current != null:
		names.push_front(String(current.name))
		if current == game:
			break
		current = current.get_parent()
	return "/".join(names)

func _sort_drawables(a: Dictionary, b: Dictionary) -> bool:
	var distance_a: float = float(a.get("dist", INF))
	var distance_b: float = float(b.get("dist", INF))
	return distance_a < distance_b

func _collect_drawables(nodes: Array[Node], game: Node, cam_pos: Vector3, drawables: Array[Dictionary]) -> void:
	for node: Node in nodes:
		if node == null or not is_instance_valid(node):
			continue
		var node_3d: Node3D = node as Node3D
		if node_3d == null or not node_3d.is_visible_in_tree():
			continue
		var local_aabb: AABB = AABB()
		var has_aabb: bool = false
		if node is MeshInstance3D:
			var mesh_instance: MeshInstance3D = node as MeshInstance3D
			if mesh_instance == null:
				continue
			var mesh: Mesh = mesh_instance.mesh
			if mesh == null:
				continue
			local_aabb = mesh.get_aabb()
			has_aabb = true
		elif node is MultiMeshInstance3D:
			var multimesh_instance: MultiMeshInstance3D = node as MultiMeshInstance3D
			if multimesh_instance == null:
				continue
			var multimesh: MultiMesh = multimesh_instance.multimesh
			if multimesh == null:
				continue
			local_aabb = multimesh.get_aabb()
			has_aabb = true
		if not has_aabb:
			continue
		var world_aabb: AABB = node_3d.global_transform * local_aabb
		var centre: Vector3 = world_aabb.position + world_aabb.size * 0.5
		var entry: Dictionary = {
			"node": node,
			"dist": cam_pos.distance_to(centre),
			"size": world_aabb.size,
			"path": _lineage(node, game)
		}
		drawables.append(entry)

func go() -> void:
	var size_value: Vector2 = _parse_pair(OS.get_environment("SIZE"), Vector2(960.0, 540.0))
	var w: int = int(size_value.x)
	var h: int = int(size_value.y)
	root.size = Vector2i(w, h)

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("RAY | no_scene")
		quit(0)
		return
	var game: Node = packed.instantiate()
	if game == null:
		print("RAY | no_game")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	for _warmup in range(90):
		_advance_frame(game)

	game.call("command", "slot0")

	var target: Vector2 = _parse_pair(OS.get_environment("POS"), Vector2(9.0, 4.0))
	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = maxi(1, steps_text.to_int())

	var sim: Object = game.get("s") as Object
	if sim == null:
		print("RAY | no_sim")
		quit(0)
		return

	for step in range(steps):
		var from_pos: Vector2 = sim.get("p")
		sim.set("p", from_pos.lerp(target, float(step + 1) / float(steps)))
		sim.call("tick", FRAME_DT, Vector2.ZERO, false, 0.0)
		_advance_frame(game)

	if ui != null:
		ui.set("mode", "play")
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)

	for _warmup in range(40):
		_advance_frame(game)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("RAY | no_camera")
		quit(0)
		return

	var cam_pos: Vector3 = cam.global_position
	var fwd: Vector3 = (-cam.global_transform.basis.z).normalized()
	print("RAY | cam=(%.2f, %.2f, %.2f) fwd=(%.2f, %.2f, %.2f)" % [cam_pos.x, cam_pos.y, cam_pos.z, fwd.x, fwd.y, fwd.z])

	var world: World3D = root.world_3d
	var space: PhysicsDirectSpaceState3D = null
	if world != null:
		space = world.direct_space_state
	if space == null:
		print("RAY | no_space")
	else:
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(cam_pos, cam_pos + fwd * 3.0)
		q.collide_with_areas = false
		q.collide_with_bodies = true
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			print("RAY | no_hit")
		else:
			var collider: Object = hit.get("collider") as Object
			var position_value: Variant = hit.get("position")
			if position_value == null or typeof(position_value) != TYPE_VECTOR3:
				print("RAY | bad_hit")
			else:
				var hit_position: Vector3 = position_value
				var distance: float = cam_pos.distance_to(hit_position)
				var cname: String = "null"
				if collider != null and collider is Node:
					cname = String((collider as Node).name)
				print("RAY | hit=%s | pos=(%.2f, %.2f, %.2f) | distance=%.2f" % [cname, hit_position.x, hit_position.y, hit_position.z, distance])

	var drawables: Array[Dictionary] = []
	var mesh_nodes: Array[Node] = game.find_children("*", "MeshInstance3D", true, false)
	var multimesh_nodes: Array[Node] = game.find_children("*", "MultiMeshInstance3D", true, false)
	_collect_drawables(mesh_nodes, game, cam_pos, drawables)
	_collect_drawables(multimesh_nodes, game, cam_pos, drawables)
	drawables.sort_custom(Callable(self, "_sort_drawables"))

	var count: int = mini(12, drawables.size())
	for index in range(count):
		var entry: Dictionary = drawables[index]
		var node: Node = entry.get("node") as Node
		if node == null or not is_instance_valid(node):
			continue
		var size_data: Variant = entry.get("size")
		if size_data == null or typeof(size_data) != TYPE_VECTOR3:
			continue
		var world_size: Vector3 = size_data
		var distance: float = float(entry.get("dist", 0.0))
		var path: String = String(entry.get("path", ""))
		print("NEAR | %2d d=%.2f %s | %s | size=(%.2f, %.2f, %.2f)" % [index + 1, distance, String(node.name), path, world_size.x, world_size.y, world_size.z])

	print("DONE")
	quit(0)
