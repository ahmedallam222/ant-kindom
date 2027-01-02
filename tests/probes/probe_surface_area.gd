extends SceneTree
# Test-only: how much of a gameplay frame each surface material covers.
# Tags every geometry instance that uses a given material with unshaded magenta and counts the
# pixels, so the answer is per material (per surface), not per colour and not per view node.
# SITE=<x,z> SHOTS=/dir xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#   --path /workspace/repo4 --script res://tests/probes/probe_surface_area.gd
const W = preload('res://src/World.gd')

var game: Node

func _initialize() -> void:
	call_deferred('go')

func grab() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func count_tag(img: Image) -> int:
	var n: int = 0
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if (c.r - c.g) > 0.12 and (c.b - c.g) > 0.12:
				n += 1
	return n

func mesh_of(gi: GeometryInstance3D) -> Mesh:
	if gi is MultiMeshInstance3D:
		var mm: MultiMesh = (gi as MultiMeshInstance3D).multimesh
		return null if mm == null else mm.mesh
	if gi is MeshInstance3D:
		return (gi as MeshInstance3D).mesh
	return null

func go() -> void:
	var site: String = OS.get_environment('SITE')
	var shots: String = OS.get_environment('SHOTS')
	if site.is_empty() or shots.is_empty() or DisplayServer.get_name() == 'headless':
		quit(2)
		return
	var parts: PackedStringArray = site.split(',')
	var p := Vector2(parts[0].to_float(), parts[1].to_float())
	var s := W.new()
	s.p = p
	s.face = Vector2(0.0, -1.0)
	s.low_fx = true
	s.inside = false
	s.seconds = 32.0
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	game.set_physics_process(false)
	game.set_process(false)
	game.pitch = 0.32
	game.yaw = 0.0
	for i in 40:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	game.ui.queue_redraw()
	var base: Image = await grab()
	var total: int = base.get_width() * base.get_height()
	base.save_png(shots.path_join('base_' + site.replace(',', '_') + '.png'))
	print('SITE | %s p=(%.1f, %.1f) pixels=%d' % [site, p.x, p.y, total])

	# Group geometry instances by the material resources their mesh surfaces use.
	var by_mat: Dictionary = {}
	for n in game.find_children('*', 'GeometryInstance3D', true, false):
		var gi := n as GeometryInstance3D
		var m: Mesh = mesh_of(gi)
		if m == null:
			continue
		for si in m.get_surface_count():
			var mat: Material = m.surface_get_material(si)
			var key: String = 'none'
			if mat != null:
				if not String(mat.resource_path).is_empty():
					key = String(mat.resource_path)
				else:
					# Materials built in code have no path, so group them by what they actually are:
					# shader plus albedo, which separates the ground from the water and the foliage.
					var sh: String = 'std'
					if mat is ShaderMaterial:
						var sm := mat as ShaderMaterial
						if sm.shader != null:
							var f: String = String(sm.shader.resource_path).get_file()
							# Shaders created in code have no path, so identify them by their source.
							sh = f if not f.is_empty() else ('inline-' + sm.shader.code.md5_text().substr(0, 6))
						else:
							sh = 'shader?'
						var tint: Variant = sm.get_shader_parameter('tint')
						if tint is Color:
							sh += ':' + (tint as Color).to_html(false)
					elif mat is StandardMaterial3D:
						sh = 'std:' + (mat as StandardMaterial3D).albedo_color.to_html(false)
					key = 'code/' + sh
			if not by_mat.has(key):
				by_mat[key] = []
			if not by_mat[key].has(gi):
				by_mat[key].append(gi)

	var tag_mat := StandardMaterial3D.new()
	tag_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tag_mat.albedo_color = Color(1.0, 0.0, 1.0)
	var results: Array = []
	for key in by_mat.keys():
		var group: Array = by_mat[key]
		for gi in group:
			gi.material_override = tag_mat
		var tagged: Image = await grab()
		var n2: int = count_tag(tagged)
		for gi in group:
			gi.material_override = null
		var who: String = String((group[0] as Node).name)
		var par: Node = (group[0] as Node).get_parent()
		if par != null:
			who = String(par.name) + '/' + who
		results.append([n2, key + '  [' + who + ']', group.size()])
	results.sort_custom(func(a, b): return a[0] > b[0])
	print('materials grouped: %d' % results.size())
	for i in mini(14, results.size()):
		var r: Array = results[i]
		print('AREA | %6d px %5.1f%%  instances=%3d  %s' % [r[0], 100.0 * float(r[0]) / float(total), r[2], String(r[1])])
	quit(0)
