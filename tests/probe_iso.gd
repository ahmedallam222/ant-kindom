extends SceneTree

const DT: float = 1.0 / 60.0
const DEFAULT_OUT: String = "/downloads/probe_iso.png"

func _initialize() -> void:
	call_deferred("go")

func _env_text(key: String, fallback: String) -> String:
	var value: String = OS.get_environment(key)
	if value.is_empty():
		return fallback
	return value

func _env_vec2(key: String, fallback: Vector2) -> Vector2:
	var raw: String = OS.get_environment(key)
	if raw.is_empty():
		return fallback
	var parts: PackedStringArray = raw.split(",")
	if parts.size() != 2:
		return fallback
	return Vector2(parts[0].strip_edges().to_float(), parts[1].strip_edges().to_float())

func _collect_lights(node: Node, lights: Array[DirectionalLight3D]) -> void:
	if node is DirectionalLight3D:
		var light: DirectionalLight3D = node as DirectionalLight3D
		if light != null:
			lights.append(light)
	for child in node.get_children():
		var child_node: Node = child as Node
		if child_node != null:
			_collect_lights(child_node, lights)

func _first_world_environment(node: Node) -> WorldEnvironment:
	if node is WorldEnvironment:
		return node as WorldEnvironment
	for child in node.get_children():
		var child_node: Node = child as Node
		if child_node != null:
			var found: WorldEnvironment = _first_world_environment(child_node)
			if found != null:
				return found
	return null

func _hide_meadow_chunks(node: Node) -> int:
	var count: int = 0
	if node is MeshInstance3D:
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh != null and String(mesh.name).contains("MeadowChunk"):
			mesh.visible = false
			count += 1
	for child in node.get_children():
		var child_node: Node = child as Node
		if child_node != null:
			count += _hide_meadow_chunks(child_node)
	return count

func _advance_game(game: Node) -> void:
	var preview_value: float = float(game.get("preview"))
	game.set("preview", preview_value + DT)
	game.call("_process", DT)

func go() -> void:
	var requested_size: Vector2 = _env_vec2("SIZE", Vector2(960.0, 540.0))
	var w: int = maxi(1, int(requested_size.x))
	var h: int = maxi(1, int(requested_size.y))
	root.size = Vector2i(w, h)

	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	if scene == null:
		print("I | no_scene")
		quit(0)
		return
	var game: Node = scene.instantiate()
	if game == null:
		print("I | no_game")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	for i in range(90):
		_advance_game(game)

	game.call("command", "slot0")

	var target: Vector2 = _env_vec2("POS", Vector2(9.0, 4.0))
	var steps: int = 40
	var steps_raw: String = OS.get_environment("STEPS")
	if not steps_raw.is_empty():
		steps = maxi(0, steps_raw.to_int())

	var sim: Object = game.get("s") as Object
	if sim == null:
		print("I | no_sim")
		quit(0)
		return

	for step in range(steps):
		var p_value: Variant = sim.get("p")
		var p: Vector2 = target
		if p_value is Vector2:
			p = p_value
		p = p.lerp(target, 0.15)
		sim.set("p", p)
		sim.call("tick", DT, Vector2.ZERO, false, 0.0)
		_advance_game(game)

	if ui != null:
		ui.set("mode", "play")
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)

	for i in range(40):
		_advance_game(game)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("I | no_camera")
		quit(0)
		return
	print("I | cam=(%.2f, %.2f, %.2f) far=%.1f pos=%s" % [cam.global_position.x, cam.global_position.y, cam.global_position.z, cam.far, OS.get_environment("POS")])

	var lights: Array[DirectionalLight3D] = []
	_collect_lights(root, lights)
	for light in lights:
		if light != null:
			print("I | light %s energy=%.2f shadow=%s" % [light.name, light.light_energy, str(light.shadow_enabled)])

	var world_environment: WorldEnvironment = _first_world_environment(game)
	if world_environment != null:
		var environment: Environment = world_environment.environment
		if environment != null:
			print("I | ambient source=%d energy=%.3f bg=%d exposure=%.2f" % [environment.ambient_light_source, environment.ambient_light_energy, environment.background_mode, environment.tonemap_exposure])

	game.set_process(false)
	cam.set_process(false)
	cam.set_physics_process(false)
	print("I | game_stopped")

	var hide_all: String = _env_text("HIDEALL", "0")
	if hide_all != "0":
		var hidden_count: int = _hide_meadow_chunks(root)
		print("I | chunks_hidden=%d" % hidden_count)

	var far_text: String = _env_text("FAR", "0")
	if far_text != "0":
		var far_value: float = far_text.to_float()
		cam.far = far_value
		print("I | far_set=%.2f" % far_value)

	var boost_text: String = _env_text("BOOST", "0")
	if boost_text != "0":
		var boost_value: float = boost_text.to_float()
		for light in lights:
			if light != null:
				light.light_energy = boost_value
				light.shadow_enabled = false
		print("I | boost=%.2f" % boost_value)

	if ui != null:
		ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

	var viewport_texture: ViewportTexture = root.get_texture()
	if viewport_texture == null:
		print("I | no_texture")
		print("DONE")
		quit(0)
		return
	var img: Image = viewport_texture.get_image()
	if img == null:
		print("I | no_image")
		print("DONE")
		quit(0)
		return

	var out_path: String = _env_text("OUT", DEFAULT_OUT)
	var save_result: Error = img.save_png(out_path)
	if save_result != OK:
		print("I | save_error=%d" % int(save_result))

	var width: int = img.get_width()
	var height: int = img.get_height()
	var sum: float = 0.0
	var maximum: float = 0.0
	var black_count: int = 0
	var sample_count: int = 0

	for y in range(height):
		for x in range(width):
			var pixel_index: int = y * width + x
			if pixel_index % 4 != 0:
				continue
			var color: Color = img.get_pixel(x, y)
			var luminance: float = color.get_luminance()
			sum += luminance
			maximum = maxf(maximum, luminance)
			if luminance < 0.02:
				black_count += 1
			sample_count += 1

	var black_fraction: float = 0.0
	var mean: float = 0.0
	if sample_count > 0:
		black_fraction = float(black_count) / float(sample_count)
		mean = sum / float(sample_count)
	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f" % [width, height, black_fraction, mean, maximum])
	print("DONE")
	quit(0)
