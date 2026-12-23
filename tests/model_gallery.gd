extends SceneTree
# Isolated Godot stills of every studio GLB on a neutral stage.
const Models = preload('res://src/ModelLib.gd')

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var shots := OS.get_environment('SHOTS')
	if shots == '':
		shots = '/tmp/model_gallery'
	DirAccess.make_dir_recursive_absolute(shots)
	var env := WorldEnvironment.new()
	var we := Environment.new()
	we.background_mode = Environment.BG_COLOR
	we.background_color = Color(0.42, 0.5, 0.4)
	we.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.ambient_light_color = Color(0.72, 0.74, 0.7)
	we.ambient_light_energy = 0.85
	env.environment = we
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.15
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 42.0
	cam.current = true
	root.add_child(cam)
	var stage := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(24, 24)
	stage.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.42, 0.32)
	stage.material_override = mat
	root.add_child(stage)

	for id in Models.ids():
		var node: Node3D = Models.instantiate(String(id))
		if bool(node.get_meta('model_fallback', true)):
			push_error('gallery fallback for ' + String(id))
			quit(1)
			return
		root.add_child(node)
		await process_frame
		var aabb := _aabb(node)
		var center := aabb.get_center()
		var size := maxf(aabb.size.length(), 0.4)
		cam.position = center + Vector3(size * 0.72, size * 0.42, size * 0.88)
		cam.look_at(center)
		await process_frame
		await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_png(shots.path_join(String(id) + '.png'))
		print('GALLERY ', id, ' size=', aabb.size)
		node.free()
		await process_frame
	quit(0)

func _aabb(node: Node) -> AABB:
	var box := AABB()
	var started := false
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				var local := mi.mesh.get_aabb()
				var xf := mi.global_transform
				var world := xf * local
				if not started:
					box = world
					started = true
				else:
					box = box.merge(world)
		for ch in n.get_children():
			stack.append(ch)
	if not started:
		return AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	return box
