extends SceneTree

const DT: float = 1.0 / 60.0


func _initialize() -> void:
	call_deferred("go")


func _pair(raw: String, fallback: Vector2) -> Vector2:
	var parts: PackedStringArray = raw.split(",")
	if parts.size() != 2:
		return fallback
	var x_text: String = parts[0].strip_edges()
	var y_text: String = parts[1].strip_edges()
	if not x_text.is_valid_float() or not y_text.is_valid_float():
		return fallback
	return Vector2(x_text.to_float(), y_text.to_float())


func _environment_int(key: String, fallback: int) -> int:
	var raw: String = OS.get_environment(key)
	if raw.is_empty() or not raw.is_valid_int():
		return fallback
	return raw.to_int()


func _advance(game: Node, count: int) -> void:
	for _iteration in range(count):
		game.set("preview", float(game.get("preview")) + DT)
		game.call("_process", DT)


func _shader_value(material: ShaderMaterial, parameter: StringName) -> String:
	if material == null:
		return "n/a"
	var value: Variant = material.get_shader_parameter(parameter)
	if value == null:
		return "n/a"
	return str(value)


func go() -> void:
	var window_size: Vector2 = _pair(OS.get_environment("SIZE"), Vector2(960.0, 540.0))
	var w: int = int(window_size.x)
	var h: int = int(window_size.y)
	root.size = Vector2i(w, h)

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("V | no_main")
		quit(0)
		return
	var game: Node = packed.instantiate()
	if game == null:
		print("V | no_main_instance")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	_advance(game, 90)
	game.call("command", "slot0")

	var target: Vector2 = _pair(OS.get_environment("POS"), Vector2(9.0, 4.0))
	var steps: int = _environment_int("STEPS", 40)
	var sim: Object = game.get("s") as Object
	for _step in range(steps):
		if sim != null:
			var position_value: Variant = sim.get("p")
			if position_value is Vector2:
				var position: Vector2 = position_value
				sim.set("p", position.lerp(target, 0.2))
			sim.call("tick", DT, Vector2.ZERO, false, 0.0)
		game.set("preview", float(game.get("preview")) + DT)
		game.call("_process", DT)

	if ui != null:
		ui.set("mode", "play")
	if sim != null:
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)
	_advance(game, 40)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("V | no_camera")
		quit(0)
		return
	print("V | cam=(%.2f, %.2f, %.2f) pos=%s" % [
		cam.global_position.x,
		cam.global_position.y,
		cam.global_position.z,
		OS.get_environment("POS")
	])

	var limit: int = _environment_int("LIMIT", 6)
	var printed: int = 0
	var children: Array[Node] = game.find_children("*", "MeshInstance3D", true, false)

	for child in children:
		if printed >= limit:
			break
		var node: MeshInstance3D = child as MeshInstance3D
		if node == null:
			continue
		if not String(node.name).contains("MeadowChunk"):
			continue
		if not node.is_visible_in_tree():
			continue
		var mesh: Mesh = node.mesh
		if mesh == null or mesh.get_surface_count() < 1:
			continue

		var arrays: Array = mesh.surface_get_arrays(0)
		if arrays.size() <= Mesh.ARRAY_VERTEX:
			continue
		if not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if verts.is_empty():
			continue
		var first_world: Vector3 = node.global_transform * verts[0]
		if not cam.is_position_in_frustum(first_world):
			continue

		var stride: int = maxi(1, int(ceil(float(verts.size()) / 4000.0)))
		var lum_min_text: String = "n/a"
		var lum_mean_text: String = "n/a"
		var lum_max_text: String = "n/a"
		var alpha_min_text: String = "n/a"
		var alpha_max_text: String = "n/a"
		var uv2_min_text: String = "n/a"
		var uv2_max_text: String = "n/a"

		if arrays.size() > Mesh.ARRAY_COLOR and arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			if colors.size() == verts.size() and not colors.is_empty():
				var lum_min: float = INF
				var lum_max: float = -INF
				var lum_sum: float = 0.0
				var alpha_min: float = INF
				var alpha_max: float = -INF
				var samples: int = 0
				var index: int = 0
				while index < verts.size():
					var color: Color = colors[index]
					var luminance: float = 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b
					lum_min = minf(lum_min, luminance)
					lum_max = maxf(lum_max, luminance)
					lum_sum += luminance
					alpha_min = minf(alpha_min, color.a)
					alpha_max = maxf(alpha_max, color.a)
					samples += 1
					index += stride
				if samples > 0:
					lum_min_text = "%.4f" % lum_min
					lum_mean_text = "%.4f" % (lum_sum / float(samples))
					lum_max_text = "%.4f" % lum_max
					alpha_min_text = "%.3f" % alpha_min
					alpha_max_text = "%.3f" % alpha_max

		if arrays.size() > Mesh.ARRAY_TEX_UV2 and arrays[Mesh.ARRAY_TEX_UV2] is PackedVector2Array:
			var uv2s: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
			if not uv2s.is_empty():
				var uv2_min: float = INF
				var uv2_max: float = -INF
				var uv_samples: int = 0
				var uv_index: int = 0
				while uv_index < verts.size() and uv_index < uv2s.size():
					var y: float = uv2s[uv_index].y
					uv2_min = minf(uv2_min, y)
					uv2_max = maxf(uv2_max, y)
					uv_samples += 1
					uv_index += stride
				if uv_samples > 0:
					uv2_min_text = "%.3f" % uv2_min
					uv2_max_text = "%.3f" % uv2_max

		var line: String = "V | %s | verts=%d | lum min=%s mean=%s max=%s | alpha min=%s max=%s | uv2y min=%s max=%s | lod_bias=%.2f | vis=%.1f..%.1f" % [
			String(node.name),
			verts.size(),
			lum_min_text,
			lum_mean_text,
			lum_max_text,
			alpha_min_text,
			alpha_max_text,
			uv2_min_text,
			uv2_max_text,
			node.lod_bias,
			node.visibility_range_begin,
			node.visibility_range_end
		]
		print(line)
		printed += 1

	var uniform_material: ShaderMaterial = null
	for child in children:
		var node: MeshInstance3D = child as MeshInstance3D
		if node == null or not String(node.name).contains("MeadowChunk"):
			continue
		var mesh: Mesh = node.mesh
		if mesh == null or mesh.get_surface_count() < 1:
			continue
		var material: Material = node.get_active_material(0)
		var shader_material: ShaderMaterial = material as ShaderMaterial
		if shader_material != null:
			uniform_material = shader_material
			break

	print("V | uniforms moisture=%s touch_at=%s trail_at=%s wind_strength=%s" % [
		_shader_value(uniform_material, "moisture"),
		_shader_value(uniform_material, "touch_at"),
		_shader_value(uniform_material, "trail_at"),
		_shader_value(uniform_material, "wind_strength")
	])
	print("DONE")
	quit(0)
