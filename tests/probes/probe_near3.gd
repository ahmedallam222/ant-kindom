extends SceneTree


func _initialize() -> void:
	call_deferred("go")


func advance(game: Node) -> void:
	var preview_value: float = float(game.get("preview"))
	game.set("preview", preview_value + 1.0 / 60.0)
	game.call("_process", 1.0 / 60.0)


func scene_path(game: Node, node: Node) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var current: Node = node
	while current != null:
		parts.append(String(current.name))
		if current == game:
			break
		current = current.get_parent()
	parts.reverse()
	return "/".join(parts)


func go() -> void:
	var w: int = 960
	var h: int = 540
	var size_text: String = OS.get_environment("SIZE")
	if not size_text.is_empty():
		var size_parts: PackedStringArray = size_text.split(",")
		if size_parts.size() >= 2:
			w = size_parts[0].to_int()
			h = size_parts[1].to_int()
	root.size = Vector2i(w, h)

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("N3 | no_main")
		quit(0)
		return
	var game: Node = packed.instantiate()
	if game == null:
		print("N3 | no_game")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	for i: int in range(90):
		advance(game)

	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_text: String = OS.get_environment("POS")
	if not pos_text.is_empty():
		var pos_parts: PackedStringArray = pos_text.split(",")
		if pos_parts.size() >= 2:
			target = Vector2(pos_parts[0].to_float(), pos_parts[1].to_float())

	var step_count: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		step_count = maxi(0, steps_text.to_int())

	var sim: Object = game.get("s") as Object
	if sim != null:
		for step: int in range(step_count):
			var current_p: Vector2 = sim.get("p")
			sim.set("p", current_p.lerp(target, 0.2))
			sim.call("tick", 1.0 / 60.0, Vector2.ZERO, false, 0.0)
			advance(game)

	if ui != null:
		ui.set("mode", "play")
	if sim != null:
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)

	for i: int in range(40):
		advance(game)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("N3 | no_camera")
		quit(0)
		return

	var cam_pos: Vector3 = cam.global_position
	var radius: float = 2.0
	var radius_env: String = OS.get_environment("RADIUS")
	if not radius_env.is_empty():
		radius = radius_env.to_float()
	print("N3 | cam=(%.2f, %.2f, %.2f) radius=%.2f" % [cam_pos.x, cam_pos.y, cam_pos.z, radius])

	var spatial_nodes: Array[Node] = game.find_children("*", "Node3D", true, false)
	for raw_node: Node in spatial_nodes:
		if raw_node == null:
			continue
		var node3d: Node3D = raw_node as Node3D
		if node3d == null:
			continue
		var visible: bool = node3d.is_visible_in_tree()
		if not visible:
			continue
		var d: float = node3d.global_position.distance_to(cam_pos)
		if d <= radius:
			print("N3 | %s | name=%s | path=%s | d=%.2f | visible=%s" % [node3d.get_class(), String(node3d.name), scene_path(game, node3d), d, visible])

	var sprites: int = 0
	var particles: int = 0
	var decals: int = 0
	var quads: int = 0
	var all_nodes: Array[Node] = root.find_children("*", "", true, false)
	all_nodes.append(root)
	for raw_node: Node in all_nodes:
		if raw_node == null:
			continue
		if raw_node is Sprite3D:
			sprites += 1
		if raw_node is GPUParticles3D:
			particles += 1
		if raw_node is Decal:
			decals += 1
		if raw_node is MeshInstance3D:
			var mesh_node: MeshInstance3D = raw_node as MeshInstance3D
			if mesh_node != null and mesh_node.mesh is QuadMesh:
				quads += 1

	print("N3 | sprites=%d particles=%d decals=%d" % [sprites, particles, decals])
	print("N3 | quads=%d" % quads)
	print("DONE")
	quit(0)
