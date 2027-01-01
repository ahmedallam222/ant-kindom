extends SceneTree
# Test-only: tag one node by name and count its pixels. Independent of the material grouping.
# NODE=MeadowGround SITE=0,12 SHOTS=/dir xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#   --path /workspace/repo4 --script res://tests/probes/probe_tag_node.gd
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
func go() -> void:
	var site: String = OS.get_environment('SITE')
	var want: String = OS.get_environment('NODE')
	var shots: String = OS.get_environment('SHOTS')
	if site.is_empty() or want.is_empty() or shots.is_empty() or DisplayServer.get_name() == 'headless':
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
	game.yaw = 0.0
	for i in 40:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	game.ui.queue_redraw()
	var base: Image = await grab()
	var total: int = base.get_width() * base.get_height()
	var found: Array = []
	for n in game.find_children('*', '', true, false):
		if String(n.name).begins_with(want) and n is GeometryInstance3D:
			found.append(n)
	if found.is_empty():
		print('TAG | no node named %s' % want)
		quit(3)
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.0, 1.0)
	for n in found:
		(n as GeometryInstance3D).material_override = mat
	var tagged: Image = await grab()
	var px: int = count_tag(tagged)
	for n in found:
		(n as GeometryInstance3D).material_override = null
	print('TAG | %s nodes=%d px=%d share=%.1f%% of %d' % [want, found.size(), px, 100.0 * float(px) / float(total), total])
	quit(0)
