extends SceneTree

const LARGE_AABB_EXTENT: float = 200.0

func _initialize() -> void:
	call_deferred("go")

func _parent_chain(node: Node) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var current: Node = node
	while current != null:
		parts.insert(0, String(current.name))
		current = current.get_parent()
	return "/".join(parts)

func _count_descending(a: Dictionary, b: Dictionary) -> bool:
	return int(a["count"]) > int(b["count"])

func _extent_descending(a: Dictionary, b: Dictionary) -> bool:
	return float(a["extent"]) > float(b["extent"])

func go() -> void:
	root.size = Vector2i(640, 360)
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.ui.size = Vector2(640, 360)
	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	game.command("slot0")
	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	game.ui.mode = "play"
	game.s.inside = false
	game.s.deep = false
	game.s.zone = 0
	var pos_text: String = OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "-9,12"
	var pos_parts: PackedStringArray = pos_text.split(",")
	game.s.p = Vector2(pos_parts[0].to_float(), pos_parts[1].to_float())
	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame

	var multimeshes: Array[Dictionary] = []
	var multimesh_instances: int = 0
	for entry in game.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMeshInstance3D = entry as MultiMeshInstance3D
		if mm == null or not mm.is_visible_in_tree() or mm.multimesh == null:
			continue
		var count: int = mm.multimesh.instance_count
		multimesh_instances += count
		multimeshes.append({
			"node": mm,
			"count": count,
			"visible": mm.is_visible_in_tree(),
			"name": String(mm.name),
			"chain": _parent_chain(mm)
		})

	var gpu_particles: Array[Dictionary] = []
	var cpu_particles: Array[Dictionary] = []
	var particle_amount: int = 0
	for entry in game.find_children("*", "GPUParticles3D", true, false):
		var gpu: GPUParticles3D = entry as GPUParticles3D
		if gpu == null or not gpu.is_visible_in_tree():
			continue
		particle_amount += gpu.amount
		gpu_particles.append({
			"node": gpu,
			"count": gpu.amount,
			"emitting": gpu.emitting,
			"name": String(gpu.name),
			"chain": _parent_chain(gpu)
		})
	for entry in game.find_children("*", "CPUParticles3D", true, false):
		var cpu: CPUParticles3D = entry as CPUParticles3D
		if cpu == null or not cpu.is_visible_in_tree():
			continue
		particle_amount += cpu.amount
		cpu_particles.append({
			"node": cpu,
			"count": cpu.amount,
			"emitting": cpu.emitting,
			"name": String(cpu.name),
			"chain": _parent_chain(cpu)
		})

	var large_aabbs: Array[Dictionary] = []
	for entry in game.find_children("*", "GeometryInstance3D", true, false):
		var geometry: GeometryInstance3D = entry as GeometryInstance3D
		if geometry == null:
			continue
		var mesh_instance: MeshInstance3D = geometry as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var mesh: Mesh = mesh_instance.mesh
		var bounds: AABB = mesh.get_aabb()
		var dimensions: Vector3 = bounds.size
		var extent: float = maxf(dimensions.x, maxf(dimensions.y, dimensions.z))
		if extent < LARGE_AABB_EXTENT:
			continue
		large_aabbs.append({
			"node": mesh_instance,
			"extent": extent,
			"size": dimensions,
			"visible": mesh_instance.is_visible_in_tree(),
			"name": String(mesh_instance.name),
			"chain": _parent_chain(mesh_instance)
		})

	multimeshes.sort_custom(_count_descending)
	gpu_particles.sort_custom(_count_descending)
	cpu_particles.sort_custom(_count_descending)
	large_aabbs.sort_custom(_extent_descending)

	print("HEAVY | pos=%s multimesh_nodes=%d multimesh_instances=%d particles=%d particle_amount=%d" % [
		pos_text,
		multimeshes.size(),
		multimesh_instances,
		gpu_particles.size() + cpu_particles.size(),
		particle_amount
	])
	for item in multimeshes:
		print("HEAVY | mm count=%d visible=%s %s | %s" % [
			int(item["count"]),
			item["visible"],
			item["name"],
			item["chain"]
		])
	for item in gpu_particles:
		print("HEAVY | gpu count=%d emitting=%s %s | %s" % [
			int(item["count"]),
			item["emitting"],
			item["name"],
			item["chain"]
		])
	for item in cpu_particles:
		print("HEAVY | cpu count=%d emitting=%s %s | %s" % [
			int(item["count"]),
			item["emitting"],
			item["name"],
			item["chain"]
		])
	for item in large_aabbs:
		print("HEAVY | aabb extent=%.1f size=%s visible=%s %s | %s" % [
			float(item["extent"]),
			item["size"],
			item["visible"],
			item["name"],
			item["chain"]
		])
	quit(0)