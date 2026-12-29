extends SceneTree


func _initialize() -> void:
	call_deferred("go")


func full_node_path(node: Node) -> String:
	var parts: Array[String] = []
	var current_node: Node = node
	while current_node != null:
		parts.push_front(str(current_node.name))
		current_node = current_node.get_parent()
	return "/".join(parts)


func camera_priority(cam: Camera3D) -> int:
	for info in cam.get_property_list():
		var property_name: String = str(info.get("name", ""))
		if property_name == "priority":
			return int(cam.get("priority"))
	return 0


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
		quit(0)
		return
	var game: Variant = scene.instantiate()
	if game == null:
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)
	game.ui.size = Vector2(w, h)

	for i in range(90):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)

	game.command("slot0")

	var pos_text: String = OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "-9,12"
	var pos_parts: PackedStringArray = pos_text.split(",")
	var target_pos: Vector2 = Vector2(-9.0, 12.0)
	if pos_parts.size() >= 2:
		target_pos = Vector2(float(pos_parts[0]), float(pos_parts[1]))
	var from_pos: Vector2 = game.s.p

	var steps_text: String = OS.get_environment("STEPS")
	var steps: int = 40
	if not steps_text.is_empty():
		steps = int(steps_text)
	steps = maxi(1, steps)
	for step in range(steps):
		game.s.p = from_pos.lerp(target_pos, float(step + 1) / float(steps))
		game.s.tick(1.0 / 60.0, Vector2.ZERO, false, 0.0)
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)

	game.ui.mode = "play"
	game.s.inside = false
	game.s.deep = false
	game.s.zone = 0
	game.s.hp = 100.0
	for i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)

	var vp_cam: Camera3D = root.get_camera_3d()
	var vp_name: String = "null"
	var vp_pos: Vector3 = Vector3.ZERO
	var vp_current: bool = false
	var vp_fov: float = 0.0
	var vp_near: float = 0.0
	var vp_far: float = 0.0
	if vp_cam != null:
		vp_name = str(vp_cam.name)
		vp_pos = vp_cam.global_position
		vp_current = vp_cam.current
		vp_fov = vp_cam.fov
		vp_near = vp_cam.near
		vp_far = vp_cam.far
	print("CAM | viewport name=%s pos=(%.2f, %.2f, %.2f) current=%s fov=%.1f near=%.2f far=%.2f" % [vp_name, vp_pos.x, vp_pos.y, vp_pos.z, vp_current, vp_fov, vp_near, vp_far])

	var game_cam: Camera3D = game.cam as Camera3D
	var game_cam_name: String = "null"
	var game_cam_pos: Vector3 = Vector3.ZERO
	var game_cam_current: bool = false
	if game_cam != null:
		game_cam_name = str(game_cam.name)
		game_cam_pos = game_cam.global_position
		game_cam_current = game_cam.current
	print("CAM | game name=%s pos=(%.2f, %.2f, %.2f) current=%s" % [game_cam_name, game_cam_pos.x, game_cam_pos.y, game_cam_pos.z, game_cam_current])
	print("CAM | same=%s" % [vp_cam == game.cam])

	var cameras: Array[Camera3D] = []
	var found_cameras: Array = game.find_children("*", "Camera3D", true, false)
	for node in found_cameras:
		if node is Camera3D:
			var cam: Camera3D = node as Camera3D
			if not cameras.has(cam):
				cameras.append(cam)
	if game_cam != null and not cameras.has(game_cam):
		cameras.append(game_cam)
	for cam in cameras:
		var cam_pos: Vector3 = cam.global_position
		print("CAMLIST | %s | path=%s | pos=(%.2f, %.2f, %.2f) | current=%s | priority=%d" % [cam.name, full_node_path(cam), cam_pos.x, cam_pos.y, cam_pos.z, cam.current, camera_priority(cam)])

	var world: World3D = root.world_3d
	var world_env: Environment = null
	if world != null:
		world_env = world.environment
	var world_bg: int = 0
	var world_ambient_src: int = 0
	var world_ambient: float = 0.0
	var world_tonemap: int = 0
	var world_glow: bool = false
	var world_fog: bool = false
	if world_env != null:
		world_bg = int(world_env.background_mode)
		world_ambient_src = int(world_env.ambient_light_source)
		world_ambient = world_env.ambient_light_energy
		world_tonemap = int(world_env.tonemap_mode)
		world_glow = world_env.glow_enabled
		world_fog = world_env.fog_enabled
	print("WENV | world bg=%d ambient_src=%d ambient=%.3f tonemap=%d glow=%s fog=%s" % [world_bg, world_ambient_src, world_ambient, world_tonemap, world_glow, world_fog])
	var has_world_attributes: bool = world != null and world.camera_attributes != null
	print("WENV | world_camera_attributes=%s" % [has_world_attributes])

	var environment_nodes: Array = game.find_children("*", "WorldEnvironment", true, false)
	var environment_count: int = 0
	for node in environment_nodes:
		if not node is WorldEnvironment:
			continue
		var world_environment: WorldEnvironment = node as WorldEnvironment
		environment_count += 1
		var env: Environment = world_environment.environment
		var bg: int = 0
		var color: Color = Color(0.0, 0.0, 0.0)
		var ambient_src: int = 0
		var ambient: float = 0.0
		var tonemap: int = 0
		var fog: bool = false
		var density: float = 0.0
		var glow: bool = false
		if env != null:
			bg = int(env.background_mode)
			color = env.background_color
			ambient_src = int(env.ambient_light_source)
			ambient = env.ambient_light_energy
			tonemap = int(env.tonemap_mode)
			fog = env.fog_enabled
			density = env.fog_density
			glow = env.glow_enabled
		print("ENVLIST | %s | path=%s | bg=%d color=(%.2f, %.2f, %.2f) | ambient_src=%d ambient=%.3f | tonemap=%d | fog=%s density=%.4f | glow=%s" % [world_environment.name, full_node_path(world_environment), bg, color.r, color.g, color.b, ambient_src, ambient, tonemap, fog, density, glow])
	print("ENVLIST | count=%d" % [environment_count])

	if game_cam != null:
		var camera_env: Environment = game_cam.environment
		print("CENV | camera_env=%s matches_world=%s" % [camera_env != null, camera_env == world_env])

	var lights: Array = root.find_children("*", "DirectionalLight3D", true, false)
	for node in lights:
		if node is DirectionalLight3D:
			var light: DirectionalLight3D = node as DirectionalLight3D
			var rotation: Vector3 = light.rotation_degrees
			print("LIGHT | %s | path=%s | energy=%.2f | shadow=%s | rot=(%.1f, %.1f, %.1f)" % [light.name, full_node_path(light), light.light_energy, light.shadow_enabled, rotation.x, rotation.y, rotation.z])

	if game_cam != null:
		print("VIS | camera_visible_layers=%d" % [game_cam.cull_mask])

	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe.png"
	var viewport_texture: ViewportTexture = root.get_texture()
	var img: Image = null
	if viewport_texture != null:
		img = viewport_texture.get_image()
	if img == null or img.is_empty():
		print("PIX | w=0 h=0 black_frac=0.0000 mean=0.0000 max=0.0000")
		print("PROBE | %s size=0x0 pos=%s" % [out_path, pos_text])
		quit(0)
		return

	w = img.get_width()
	h = img.get_height()
	var stride_x: int = maxi(1, int(ceil(float(w) / 200.0)))
	var stride_y: int = maxi(1, int(ceil(float(h) / 200.0)))
	var sample_count: int = 0
	var black_count: int = 0
	var luminance_sum: float = 0.0
	var max_luminance: float = 0.0
	for y in range(0, h, stride_y):
		for x in range(0, w, stride_x):
			var pixel: Color = img.get_pixel(x, y)
			var luminance: float = 0.2126 * pixel.r + 0.7152 * pixel.g + 0.0722 * pixel.b
			sample_count += 1
			if luminance < 0.02:
				black_count += 1
			luminance_sum += luminance
			max_luminance = maxf(max_luminance, luminance)

	var black_fraction: float = 0.0
	var mean_luminance: float = 0.0
	if sample_count > 0:
		black_fraction = float(black_count) / float(sample_count)
		mean_luminance = luminance_sum / float(sample_count)
	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f" % [w, h, black_fraction, mean_luminance, max_luminance])

	img.save_png(out_path)
	print("PROBE | %s size=%dx%d pos=%s" % [out_path, w, h, pos_text])
	quit(0)
