extends SceneTree


func _initialize() -> void:
	call_deferred("go")


func _compare_names(a: Node, b: Node) -> bool:
	return String(a.name) < String(b.name)


func _compare_distances(a: Dictionary, b: Dictionary) -> bool:
	return float(a["dist"]) < float(b["dist"])


func _parent_path(game: Node, node: Node) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var current: Node = node.get_parent()
	while current != null:
		parts.insert(0, String(current.name))
		if current == game:
			break
		current = current.get_parent()
	return "/".join(parts)


func _advance_preview(game: Node) -> void:
	game.set("preview", float(game.get("preview")) + 1.0 / 60.0)
	game.call("_process", 1.0 / 60.0)


func go() -> void:
	var size_text: String = OS.get_environment("SIZE")
	if size_text.is_empty():
		size_text = "960,540"
	var size_parts: PackedStringArray = size_text.split(",")
	var w: int = 960
	var h: int = 540
	if size_parts.size() >= 2:
		w = int(size_parts[0])
		h = int(size_parts[1])
	root.size = Vector2i(w, h)

	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	if scene == null:
		print("N | no_main_scene")
		quit(0)
		return
	var game: Node = scene.instantiate()
	if game == null:
		print("N | no_game")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	for i: int in range(90):
		_advance_preview(game)

	game.call("command", "slot0")

	var pos_text: String = OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "9,4"
	var pos_parts: PackedStringArray = pos_text.split(",")
	var target: Vector2 = Vector2(9.0, 4.0)
	if pos_parts.size() >= 2:
		target = Vector2(float(pos_parts[0]), float(pos_parts[1]))
	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = int(steps_text)
	var sim: Object = game.get("s") as Object

	for i: int in range(steps):
		if sim != null:
			var p: Vector2 = sim.get("p")
			p = p.lerp(target, 0.2)
			sim.set("p", p)
			sim.call("tick", 1.0 / 60.0, Vector2.ZERO, false, 0.0)
		_advance_preview(game)

	if ui != null:
		ui.set("mode", "play")
		if sim != null:
			sim.set("inside", false)
			sim.set("deep", false)
			sim.set("zone", 0)
			sim.set("hp", 100.0)
		for i: int in range(40):
			_advance_preview(game)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("N | no_camera")
		quit(0)
		return
	game.set_process(false)
	cam.set_process(false)
	var cam_pos: Vector3 = cam.global_position
	print("N | cam=(%.2f, %.2f, %.2f)" % [cam_pos.x, cam_pos.y, cam_pos.z])

	var found: Array[Node] = game.find_children("*", "MeshInstance3D", true, false)
	var visible_nodes: Array[Node] = []
	for child: Node in found:
		var mesh_node: MeshInstance3D = child as MeshInstance3D
		if mesh_node == null:
			continue
		if not mesh_node.is_visible_in_tree():
			continue
		if mesh_node.mesh == null:
			continue
		visible_nodes.append(mesh_node)
	visible_nodes.sort_custom(_compare_names)
	print("N | visible=%d" % visible_nodes.size())

	var start_text: String = OS.get_environment("START")
	var end_text: String = OS.get_environment("END")
	var start_value: int = 0
	var end_value: int = 0
	if not start_text.is_empty():
		start_value = int(start_text)
	if not end_text.is_empty():
		end_value = int(end_text)
	var count: int = visible_nodes.size()
	var first: int = 0
	var last: int = count
	if end_value != 0:
		first = clampi(start_value, 0, count)
		last = clampi(end_value, 0, count)

	var ranked: Array[Dictionary] = []
	for index: int in range(first, last):
		var node: MeshInstance3D = visible_nodes[index] as MeshInstance3D
		if node == null:
			continue
		var mesh: Mesh = node.mesh
		if mesh == null:
			continue
		var box: AABB = node.global_transform * mesh.get_aabb()
		box = box.abs()
		if not box.position.is_finite() or not box.size.is_finite():
			continue
		var nearest_point: Vector3 = Vector3(
			clampf(cam_pos.x, box.position.x, box.end.x),
			clampf(cam_pos.y, box.position.y, box.end.y),
			clampf(cam_pos.z, box.position.z, box.end.z)
		)
		var dist: float = cam_pos.distance_to(nearest_point)
		ranked.append({"node": node, "dist": dist, "box": box})
	ranked.sort_custom(_compare_distances)

	for rank: int in range(mini(10, ranked.size())):
		var entry: Dictionary = ranked[rank]
		var node: MeshInstance3D = entry["node"] as MeshInstance3D
		if node == null:
			continue
		var box: AABB = entry["box"]
		var box_size: Vector3 = box.size
		print("N | %2d d=%.3f | %s | %s | size=(%.2f, %.2f, %.2f) | contains=%s" % [
			rank,
			float(entry["dist"]),
			String(node.name),
			_parent_path(game, node),
			box_size.x,
			box_size.y,
			box_size.z,
			str(box.has_point(cam_pos))
		])

	if OS.get_environment("HIDE_NEAREST") == "1" and not ranked.is_empty():
		var first_entry: Dictionary = ranked[0]
		var nearest_node: MeshInstance3D = first_entry["node"] as MeshInstance3D
		if nearest_node != null:
			nearest_node.visible = false
			print("N | hid %s" % String(nearest_node.name))

	if ui != null:
		ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null or img.is_empty():
		print("N | no_image")
		print("DONE")
		quit(0)
		return

	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe_nearbox.png"
	img.save_png(out_path)

	var image_w: int = img.get_width()
	var image_h: int = img.get_height()
	var pixel_count: int = image_w * image_h
	var values: Array[float] = []
	values.resize(pixel_count)
	var total: float = 0.0
	var max_value: float = 0.0
	var black_count: int = 0
	var pixel_index: int = 0
	for y: int in range(image_h):
		for x: int in range(image_w):
			var color: Color = img.get_pixel(x, y)
			var value: float = color.get_luminance()
			values[pixel_index] = value
			pixel_index += 1
			total += value
			max_value = maxf(max_value, value)
			if value < 0.02:
				black_count += 1

	var mean_value: float = 0.0
	var black_frac: float = 0.0
	var top_value: float = 0.0
	if pixel_count > 0:
		mean_value = total / float(pixel_count)
		black_frac = float(black_count) / float(pixel_count)
		values.sort()
		var top_first: int = int(float(pixel_count) * 2.0 / 3.0)
		var top_total: float = 0.0
		for index: int in range(top_first, pixel_count):
			top_total += values[index]
		if top_first < pixel_count:
			top_value = top_total / float(pixel_count - top_first)

	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f top=%.4f" % [
		image_w,
		image_h,
		black_frac,
		mean_value,
		max_value,
		top_value
	])
	print("DONE")
	quit(0)
