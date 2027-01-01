extends SceneTree
# Test-only: one gameplay frame at a site, plus the ground's share of it and its surface statistics.
# TAG=out SITE=0,12 SHOTS=/dir xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#   --path /workspace/repo4 --script res://tests/probes/probe_ground_shot.gd
const W = preload('res://src/World.gd')
var game: Node
func _initialize() -> void:
	call_deferred('go')
func grab() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func go() -> void:
	var site: String = OS.get_environment('SITE')
	var tag: String = OS.get_environment('TAG')
	var shots: String = OS.get_environment('SHOTS')
	if site.is_empty() or tag.is_empty() or shots.is_empty() or DisplayServer.get_name() == 'headless':
		quit(2)
		return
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
	var d: String = OS.get_environment('DIST')
	if not d.is_empty():
		game.set_process(false)
	game.yaw = 0.0
	for i in 40:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	var dist_text: String = OS.get_environment('DIST')
	if not dist_text.is_empty():
		var hero: Node3D = game.get('actors').get('hero')
		var cam: Camera3D = game.get('cam')
		cam.fov = 40.0
		cam.global_position = hero.global_position + Vector3(0.0, 0.55, -float(dist_text))
		cam.look_at(hero.global_position + Vector3(0.0, 0.12, 0.0))
		for i in 6:
			game.last_focus = Vector3.ONE * 400.0
			game.update_scene(0.0)
	game.ui.queue_redraw()
	var base: Image = await grab()
	base.save_png(shots.path_join(tag + '.png'))
	var total: int = base.get_width() * base.get_height()
	# Ground pixels, by tagging the one node that draws them.
	var found: Array = []
	for n in game.find_children('*', '', true, false):
		if String(n.name).begins_with(OS.get_environment('NODE')) and n is GeometryInstance3D:
			found.append(n)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.0, 1.0)
	for n in found:
		(n as GeometryInstance3D).material_override = mat
	var tagged: Image = await grab()
	var ground_px: int = 0
	var mask: Array = []
	for y in tagged.get_height():
		var row: Array = []
		for x in tagged.get_width():
			var c: Color = tagged.get_pixel(x, y)
			var is_g: bool = (c.r - c.g) > 0.12 and (c.b - c.g) > 0.12
			row.append(is_g)
			if is_g:
				ground_px += 1
		mask.append(row)
	for n in found:
		(n as GeometryInstance3D).material_override = null
	# Statistics over the ground pixels in the untouched frame.
	var lum: Array = []
	var hues: Dictionary = {}
	for y in base.get_height():
		for x in base.get_width():
			if not mask[y][x]:
				continue
			var c: Color = base.get_pixel(x, y)
			lum.append(c.r * 0.299 + c.g * 0.587 + c.b * 0.114)
			hues[(int(c.r * 31.0) * 32 + int(c.g * 31.0)) * 32 + int(c.b * 31.0)] = true
	var n: int = lum.size()
	var mean: float = 0.0
	for v in lum:
		mean += float(v)
	mean /= maxf(1.0, float(n))
	var var_sum: float = 0.0
	for v in lum:
		var_sum += (float(v) - mean) * (float(v) - mean)
	var sd: float = sqrt(var_sum / maxf(1.0, float(n)))
	print('SHOT | %s ground=%d px (%.1f%%) lum_mean=%.3f lum_sd=%.3f colours=%d' % [
		tag, ground_px, 100.0 * float(ground_px) / float(total), mean, sd, hues.size()])
	quit(0)
