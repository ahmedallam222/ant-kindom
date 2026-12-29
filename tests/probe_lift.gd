extends SceneTree

const FRAME_DT: float = 1.0 / 60.0

func _initialize() -> void:
	call_deferred("go")

func advance_frames(game: Node, iterations: int) -> void:
	for _iteration: int in range(iterations):
		var preview: float = float(game.get("preview"))
		game.set("preview", preview + FRAME_DT)
		game.call("_process", FRAME_DT)

func go() -> void:
	var width: int = 960
	var height: int = 540
	var size_text: String = OS.get_environment("SIZE")
	if not size_text.is_empty():
		var size_parts: PackedStringArray = size_text.split(",")
		if size_parts.size() >= 2:
			width = size_parts[0].strip_edges().to_int()
			height = size_parts[1].strip_edges().to_int()
	root.size = Vector2i(width, height)

	var packed_scene: PackedScene = load("res://Main.tscn") as PackedScene
	if packed_scene == null:
		print("LIFT | no_main")
		quit(0)
		return
	var game: Node = packed_scene.instantiate()
	if game == null:
		print("LIFT | no_main")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(width, height)

	advance_frames(game, 90)
	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_text: String = OS.get_environment("POS")
	if not pos_text.is_empty():
		var pos_parts: PackedStringArray = pos_text.split(",")
		if pos_parts.size() >= 2:
			target = Vector2(
				pos_parts[0].strip_edges().to_float(),
				pos_parts[1].strip_edges().to_float()
			)

	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = maxi(1, steps_text.to_int())

	var sim: Object = game.get("s") as Object
	if sim != null:
		for step: int in range(steps):
			var from_pos: Vector2 = sim.get("p")
			var weight: float = float(step + 1) / float(steps)
			sim.set("p", from_pos.lerp(target, weight))
			sim.call("tick", FRAME_DT, Vector2.ZERO, false, 0.0)
			advance_frames(game, 1)

	if ui != null:
		ui.set("mode", "play")
	if sim != null:
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)
	advance_frames(game, 40)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("LIFT | no_camera")
		quit(0)
		return
	var cam_pos: Vector3 = cam.global_position

	var chunks: Array[Node] = game.find_children("*", "MeshInstance3D", true, false)
	for node: Node in chunks:
		var chunk: MeshInstance3D = node as MeshInstance3D
		if chunk == null:
			continue
		if not String(chunk.name).contains("MeadowChunk"):
			continue
		if not chunk.is_visible_in_tree():
			continue
		var mesh: Mesh = chunk.mesh
		if mesh == null or mesh.get_surface_count() < 1:
			continue
		var arrays: Array = mesh.surface_get_arrays(0)
		if arrays.is_empty() or arrays.size() <= Mesh.ARRAY_VERTEX:
			continue
		if not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var near_count: int = 0
		var max_y: float = -999.0
		for vertex: Vector3 in vertices:
			var world_position: Vector3 = chunk.global_transform * vertex
			if absf(world_position.x - cam_pos.x) <= 2.0 and absf(world_position.z - cam_pos.z) <= 2.0:
				near_count += 1
				if near_count == 1 or world_position.y > max_y:
					max_y = world_position.y
		print("SURF | %s | near=%d | max_y=%.2f" % [String(chunk.name), near_count, max_y])

	print("LIFT | cam=(%.2f, %.2f, %.2f)" % [cam_pos.x, cam_pos.y, cam_pos.z])

	var lift: float = 0.0
	var lift_text: String = OS.get_environment("LIFT")
	if not lift_text.is_empty():
		lift = lift_text.to_float()
	if lift > 0.0:
		game.set_process(false)
		cam.set_process(false)
		cam.set_physics_process(false)
		if cam.get_parent() is Node3D: (cam.get_parent() as Node3D).set_process(false)
		cam.global_position = cam.global_position + Vector3(0.0, lift, 0.0)
		print("LIFT | raised=%.2f new_y=%.2f" % [lift, cam.global_position.y])

	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		print("PIX | no_image")
		print("DONE")
		quit(0)
		return

	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe_lift.png"
	img.save_png(out_path)

	var image_width: int = img.get_width()
	var image_height: int = img.get_height()
	var samples: int = 0
	var black_samples: int = 0
	var luminance_sum: float = 0.0
	var maximum_luminance: float = 0.0
	for y: int in range(image_height):
		for x: int in range(image_width):
			if (y * image_width + x) % 4 != 0:
				continue
			var colour: Color = img.get_pixel(x, y)
			var luminance: float = colour.r * 0.2126 + colour.g * 0.7152 + colour.b * 0.0722
			samples += 1
			if luminance < 0.02:
				black_samples += 1
			luminance_sum += luminance
			maximum_luminance = maxf(maximum_luminance, luminance)

	var black_fraction: float = 0.0
	var mean_luminance: float = 0.0
	if samples > 0:
		black_fraction = float(black_samples) / float(samples)
		mean_luminance = luminance_sum / float(samples)
	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f" % [
		image_width,
		image_height,
		black_fraction,
		mean_luminance,
		maximum_luminance
	])
	print("DONE")
	quit(0)
