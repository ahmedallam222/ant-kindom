extends SceneTree

const DT: float = 1.0 / 60.0


func _initialize() -> void:
	call_deferred("go")


func read_vec2(key: String, fallback: Vector2) -> Vector2:
	var text: String = OS.get_environment(key)
	if text.is_empty():
		return fallback
	var parts: PackedStringArray = text.split(",", false)
	if parts.size() != 2:
		return fallback
	var x_text: String = parts[0].strip_edges()
	var y_text: String = parts[1].strip_edges()
	if not x_text.is_valid_float() or not y_text.is_valid_float():
		return fallback
	return Vector2(x_text.to_float(), y_text.to_float())


func advance(game: Node) -> void:
	var preview_value: Variant = game.get("preview")
	if preview_value != null:
		game.set("preview", float(preview_value) + DT)
	game.call("_process", DT)


func warm_up(game: Node, iterations: int) -> void:
	for _i: int in range(iterations):
		advance(game)


func count_meshes(node: Node, cam_pos: Vector3, counts: Dictionary) -> void:
	if node is MeshInstance3D:
		var mesh: MeshInstance3D = node as MeshInstance3D
		counts["total"] = int(counts["total"]) + 1
		if mesh.is_visible_in_tree():
			counts["visible"] = int(counts["visible"]) + 1
			if mesh.global_position.distance_to(cam_pos) <= 60.0:
				counts["within60"] = float(counts["within60"]) + 1.0
	for child: Node in node.get_children():
		count_meshes(child, cam_pos, counts)


func go() -> void:
	var requested_size: Vector2 = read_vec2("SIZE", Vector2(960.0, 540.0))
	var w: int = int(requested_size.x)
	var h: int = int(requested_size.y)
	root.size = Vector2i(w, h)

	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	if scene == null:
		print("K | no_scene")
		quit(0)
		return
	var game: Node = scene.instantiate()
	if game == null:
		print("K | no_instance")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(float(w), float(h))

	warm_up(game, 90)
	game.call("command", "slot0")

	var target: Vector2 = read_vec2("POS", Vector2(9.0, 4.0))
	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if steps_text.is_valid_int():
		steps = maxi(0, steps_text.to_int())
	var sim: Object = game.get("s") as Object

	for _step: int in range(steps):
		if sim != null:
			var p_value: Variant = sim.get("p")
			if p_value is Vector2:
				var p: Vector2 = p_value
				p = p.lerp(target, 0.1)
				sim.set("p", p)
			sim.call("tick", DT, Vector2.ZERO, false, 0.0)
		advance(game)

	if ui != null:
		ui.set("mode", "play")
	if sim != null:
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)
	warm_up(game, 40)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("K | no_camera")
		quit(0)
		return
	print("K | cam=(%.2f, %.2f, %.2f) pos=%s" % [cam.global_position.x, cam.global_position.y, cam.global_position.z, OS.get_environment("POS")])

	for child: Node in game.get_children():
		var visible_value: Variant = "n/a"
		if child.has_method("is_visible_in_tree"):
			visible_value = child.call("is_visible_in_tree")
		print("K | child %s | class=%s | visible=%s" % [child.name, child.get_class(), visible_value])

	var counts: Dictionary = {"total": 0, "visible": 0, "within60": 0.0}
	count_meshes(game, cam.global_position, counts)
	print("K | meshes total=%d visible=%d within60=%.0f" % [int(counts["total"]), int(counts["visible"]), float(counts["within60"])])

	var world: World3D = root.world_3d
	if world == null:
		print("K | world_env=null")
	else:
		var world_env: Environment = world.environment
		if world_env == null:
			print("K | world_env=null")
		else:
			print("K | bg=%d ambient_src=%d ambient=%.3f exposure=%.2f" % [world_env.background_mode, world_env.ambient_light_source, world_env.ambient_light_energy, world_env.tonemap_exposure])
			var sky: Sky = world_env.sky
			if sky == null:
				print("K | sky=null")
			else:
				print("K | sky process=%d" % sky.process_mode)
				var sm: Material = sky.sky_material
				if sm == null:
					print("K | sky_mat=null")
				else:
					print("K | sky_mat class=%s" % sm.get_class())
					if sm is ProceduralSkyMaterial:
						var ps: ProceduralSkyMaterial = sm as ProceduralSkyMaterial
						print("K | sky_top=%s sky_horizon=%s ground_bottom=%s energy=%.2f" % [ps.sky_top_color, ps.sky_horizon_color, ps.ground_bottom_color, ps.energy_multiplier])

	print("DONE")
	quit(0)
