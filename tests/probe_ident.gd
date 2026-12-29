extends SceneTree

const DT: float = 1.0 / 60.0

func _initialize() -> void:
	call_deferred("go")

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

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("ID | no_main")
		quit(0)
		return
	var game: Node = packed.instantiate()
	if game == null:
		print("ID | no_main_instance")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	var i: int = 0
	while i < 90:
		game.set("preview", float(game.get("preview")) + DT)
		game.call("_process", DT)
		i += 1

	game.call("command", "slot0")

	var pos_text: String = OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "9,4"
	var pos_parts: PackedStringArray = pos_text.split(",")
	var goal: Vector2 = Vector2(9.0, 4.0)
	if pos_parts.size() >= 2:
		goal = Vector2(float(pos_parts[0]), float(pos_parts[1]))

	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = int(steps_text)

	var sim: Object = game.get("s") as Object
	i = 0
	while i < steps:
		if sim != null:
			var current: Vector2 = sim.get("p")
			sim.set("p", current.lerp(goal, 0.2))
			sim.call("tick", DT, Vector2.ZERO, false, 0.0)
		game.set("preview", float(game.get("preview")) + DT)
		game.call("_process", DT)
		i += 1

	if ui != null:
		ui.set("mode", "play")
	if sim != null:
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)

	i = 0
	while i < 40:
		game.set("preview", float(game.get("preview")) + DT)
		game.call("_process", DT)
		i += 1

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("ID | no_camera")
		quit(0)
		return
	game.set_process(false)
	print("ID | cam=(%.2f, %.2f, %.2f)" % [cam.global_position.x, cam.global_position.y, cam.global_position.z])

	var want: String = OS.get_environment("NAME")
	var target: MeshInstance3D = null
	var found: Array[Node] = game.find_children(want, "MeshInstance3D", true, false)
	for node: Node in found:
		if target == null:
			target = node as MeshInstance3D
	if target == null:
		print("ID | not_found %s" % want)
		quit(0)
		return

	print("ID | name=%s | visible=%s" % [String(target.name), str(target.is_visible_in_tree())])
	var gt: Transform3D = target.global_transform
	var tp: Vector3 = gt.origin
	var tr: Vector3 = gt.basis.get_euler() * (180.0 / PI)
	var tsc: Vector3 = gt.basis.get_scale()
	print("ID | pos=(%.2f, %.2f, %.2f) rot=(%.1f, %.1f, %.1f) scale=(%.2f, %.2f, %.2f)" % [tp.x, tp.y, tp.z, tr.x, tr.y, tr.z, tsc.x, tsc.y, tsc.z])

	var mesh: Mesh = target.mesh
	if mesh == null:
		print("ID | mesh=none")
	else:
		var box: AABB = target.global_transform * mesh.get_aabb()
		print("ID | aabb pos=(%.2f, %.2f, %.2f) size=(%.2f, %.2f, %.2f)" % [box.position.x, box.position.y, box.position.z, box.size.x, box.size.y, box.size.z])

	var mat: Material = target.material_override
	if mat == null and mesh != null and mesh.get_surface_count() > 0:
		mat = mesh.surface_get_material(0)
	if mat == null:
		print("ID | material=none")
	else:
		print("ID | material class=%s" % mat.get_class())
		if mat is ShaderMaterial:
			var sm: ShaderMaterial = mat as ShaderMaterial
			if sm != null:
				var sh: Shader = sm.shader
				print("ID | shader=%s" % (sh.resource_path if sh != null else "in-code"))
		if mat is BaseMaterial3D:
			var bm: BaseMaterial3D = mat as BaseMaterial3D
			if bm != null:
				print("ID | albedo=%s texture=%s transparency=%d shading=%d" % [str(bm.albedo_color), str(bm.albedo_texture != null), bm.transparency, bm.shading_mode])

	var chain: String = ""
	var p: Node = target.get_parent()
	while p != null:
		var script_path: String = "none"
		var sc: Script = p.get_script() as Script
		if sc != null:
			script_path = sc.resource_path
		if chain.is_empty():
			chain = "%s(%s)" % [String(p.name), script_path.get_file()]
		else:
			chain = "%s(%s) < %s" % [String(p.name), script_path.get_file(), chain]
		p = p.get_parent()
	print("ID | chain=%s" % chain)

	if target.get_parent() != null:
		print("ID | siblings=%d" % target.get_parent().get_child_count())

	target.visible = false
	print("ID | hidden")
	if ui != null:
		ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

	var viewport_texture: ViewportTexture = root.get_texture()
	if viewport_texture == null:
		print("ID | no_texture")
		quit(0)
		return
	var img: Image = viewport_texture.get_image()
	if img == null:
		print("ID | no_image")
		quit(0)
		return

	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe_ident.png"
	var save_error: Error = img.save_png(out_path)
	if save_error != OK:
		print("ID | save_error=%d" % save_error)

	var width: int = img.get_width()
	var height: int = img.get_height()
	var total: float = 0.0
	var maximum: float = 0.0
	var top_total: float = 0.0
	var count: int = 0
	var top_count: int = 0
	var top_end: int = height / 3
	var y: int = 0
	while y < height:
		var x: int = 0
		while x < width:
			var color: Color = img.get_pixel(x, y)
			var value: float = color.get_luminance()
			total += value
			count += 1
			if value > maximum:
				maximum = value
			if y < top_end:
				top_total += value
				top_count += 1
			x += 4
		y += 4

	var mean: float = total / float(count) if count > 0 else 0.0
	var top_mean: float = top_total / float(top_count) if top_count > 0 else 0.0
	print("PIX | w=%d h=%d mean=%.4f max=%.4f top=%.4f" % [width, height, mean, maximum, top_mean])
	print("DONE")
	quit(0)
