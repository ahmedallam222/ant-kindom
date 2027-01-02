extends SceneTree
# Test-only: which surfaces are actually flat? Tags each material group, then measures the luminance
# spread of that group's pixels. A flat single-colour surface has a spread near zero.
# SITE=0,12 SHOTS=/dir xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#   --path /workspace/repo4 --script res://tests/probes/probe_flatness.gd
const W = preload('res://src/World.gd')
var game: Node
func _initialize() -> void:
	call_deferred('go')
func grab() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func mesh_of(gi: GeometryInstance3D) -> Mesh:
	if gi is MultiMeshInstance3D:
		var mm: MultiMesh = (gi as MultiMeshInstance3D).multimesh
		return null if mm == null else mm.mesh
	if gi is MeshInstance3D:
		return (gi as MeshInstance3D).mesh
	return null
func go() -> void:
	var site: String = OS.get_environment('SITE')
	if site.is_empty():
		site = '0,12'
	var parts: PackedStringArray = site.split(',')
	var s := W.new()
	s.p = Vector2(parts[0].to_float(), parts[1].to_float())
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
	var by_mat: Dictionary = {}
	for n in game.find_children('*', 'GeometryInstance3D', true, false):
		var gi := n as GeometryInstance3D
		var m: Mesh = mesh_of(gi)
		if m == null:
			continue
		for si in m.get_surface_count():
			var mat: Material = m.surface_get_material(si)
			var key: String = 'NO MATERIAL'
			if mat != null:
				key = String(mat.resource_path)
				if key.is_empty():
					key = 'code/' + (mat.get_class())
			if not by_mat.has(key):
				by_mat[key] = []
			if not by_mat[key].has(gi):
				by_mat[key].append(gi)
	var tag_mat := StandardMaterial3D.new()
	tag_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tag_mat.albedo_color = Color(1.0, 0.0, 1.0)
	var rows: Array = []
	for key in by_mat.keys():
		var group: Array = by_mat[key]
		for gi in group:
			gi.material_override = tag_mat
		var tagged: Image = await grab()
		for gi in group:
			gi.material_override = null
		var px: int = 0
		var lum: Array = []
		var hues: Dictionary = {}
		for y in tagged.get_height():
			for x in tagged.get_width():
				var c: Color = tagged.get_pixel(x, y)
				if (c.r - c.g) > 0.12 and (c.b - c.g) > 0.12:
					px += 1
					var b: Color = base.get_pixel(x, y)
					lum.append(b.r * 0.299 + b.g * 0.587 + b.b * 0.114)
					hues[(int(b.r * 31.0) * 32 + int(b.g * 31.0)) * 32 + int(b.b * 31.0)] = true
		if px < 400:
			continue
		var nn: int = lum.size()
		var mean: float = 0.0
		for v in lum:
			mean += float(v)
		mean /= maxf(1.0, float(nn))
		var vsum: float = 0.0
		for v in lum:
			vsum += (float(v) - mean) * (float(v) - mean)
		var sd: float = sqrt(vsum / maxf(1.0, float(nn)))
		rows.append([px, sd, hues.size(), key])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	print('rows=%d' % rows.size())
	for i in mini(14, rows.size()):
		var r: Array = rows[i]
		print('FLAT | %6d px %5.1f%%  lum_sd=%.4f  colours=%4d  %s' % [r[0], 100.0 * float(r[0]) / float(total), r[1], r[2], String(r[3]).substr(0, 70)])
	quit(0)
