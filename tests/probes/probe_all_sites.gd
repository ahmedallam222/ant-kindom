extends SceneTree
# Test-only: capture every camera site from ONE world build.
#
# The per-site probes rebuilt the whole world for every frame, which costs more than a hundred
# seconds at the far sites and made honey_behind and trunk_behind impossible to capture inside a
# single command. Building once and moving the hero between shots makes the cost one build, however
# many sites there are.
#
#   SHOTS=/dir FX=1 xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#     --path <repo> --script res://tests/probes/probe_all_sites.gd
# Every frame is written as <site>.png and the run prints one line per site.
const W = preload('res://src/World.gd')
const Landmarks = preload('res://src/Landmarks.gd')
const Vertical = preload('res://src/Vertical.gd')
const Bosses = preload('res://src/Bosses.gd')

var game: Node

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var shots: String = OS.get_environment('SHOTS')
	if shots.is_empty() or DisplayServer.get_name() == 'headless':
		quit(2)
		return
	var only: String = OS.get_environment('SITES')
	var s := W.new()
	s.p = Vector2(0.0, 12.0)
	s.face = Vector2(0.0, -1.0)
	s.fx = int(OS.get_environment('FX')) if not OS.get_environment('FX').is_empty() else 1
	s.low_fx = OS.get_environment('LOWQ') == '1'
	s.lang = 'ar'
	s.inside = false
	s.seconds = 32.0
	var t0: int = Time.get_ticks_msec()
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	game.set_physics_process(false)
	game.set_process(false)
	print('SITES world built in %d ms, fx=%d' % [Time.get_ticks_msec() - t0, s.fx])
	var sites := [
		{'name': 'open_garden', 'p': Vector2(0.0, 12.0), 'yaw': 0.0, 'pitch': 0.32},
		{'name': 'toy_behind', 'p': Landmarks.TOY + Vector2(0.0, -7.0), 'yaw': PI, 'pitch': 0.46},
		{'name': 'honey_behind', 'p': Landmarks.HONEY + Vector2(0.0, -4.0), 'yaw': 0.0, 'pitch': 0.32},
		{'name': 'trunk_behind', 'p': Vertical.TRUNK + Vector2(0.0, -4.0), 'yaw': 0.0, 'pitch': 0.32},
		{'name': 'boss_frog', 'p': Bosses.FROG_HOME, 'yaw': 0.0, 'pitch': 0.32},
	]
	for site in sites:
		if not only.is_empty() and String(site['name']) != only:
			continue
		s.p = site['p']
		s.face = Vector2(0.0, -1.0)
		if String(site['name']) == 'boss_frog':
			s.bosses.engaged = 'frog'
			s.bosses.frog.x = s.p.x
			s.bosses.frog.z = s.p.y + 2.0
		game.pitch = float(OS.get_environment('PITCH')) if not OS.get_environment('PITCH').is_empty() else float(site['pitch'])
		game.yaw = float(site['yaw'])
		var t1: int = Time.get_ticks_msec()
		for i in 40:
			game.last_focus = Vector3.ONE * 400.0
			game.update_scene(0.05)
			if i % 10 == 9:
				print('SITES %s settle step %d at %d ms' % [site['name'], i + 1, Time.get_ticks_msec() - t1])
		game.ui.queue_redraw()
		print('SITES %s settled in %d ms' % [site['name'], Time.get_ticks_msec() - t1])
		# Not every site finishes a frame_post_draw in software GL: the far landmarks can leave the
		# draw pending for minutes. force_draw() submits the frame and returns, so the capture is
		# bounded by the draw itself instead of by a signal that may never arrive.
		print('SITES %s prims=%d objects=%d draws=%d' % [site['name'],
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
		# GroundScatter rebuilds in _process from the live camera, and a capture run renders no frame
		# before the shot, so its dressing would still be the one built at the spawn point and the
		# far ground would look bare. Rebuild it at the site so the frame shows what a player sees.
		var stg: Array = [game]
		while not stg.is_empty():
			var ng: Node = stg.pop_back()
			for gg in ng.get_children():
				stg.append(gg)
			if ng.get_script() != null and String(ng.get_script().resource_path).get_file() == 'GroundScatter.gd':
				ng.call('_rebuild', Vector3(s.p.x, 0.0, s.p.y))
				print('SITES %s scatter rebuilt: %d instances' % [site['name'], int(ng.call('instance_total'))])
		# llvmpipe chokes on long near-edge-on ground strips at the far sites: a frame that never
		# completes (measured: two 776-triangle ForestView bands alone cost >100 s at trunk_behind).
		# Hiding them is a capture-time adjustment only - the game is untouched - and the run labels
		# the frame so nobody mistakes it for the shipping look.
		var hide_mode: String = OS.get_environment('HIDELONG')
		if hide_mode == '2':
			# Narrowest capture-time fix found at trunk_behind: only the two 192 m ForestView ground
			# bands whose triangles project edge-on and stall llvmpipe. Everything else stays.
			var stn: Array = [game]
			var hid_n := 0
			while not stn.is_empty():
				var nn: Node = stn.pop_back()
				for gn in nn.get_children():
					stn.append(gn)
				if nn is MeshInstance3D and nn.mesh != null and nn.is_visible_in_tree():
					var in_forest := false
					var cu: Node = nn
					while cu != null and cu != game:
						if cu.get_script() != null and String(cu.get_script().resource_path).get_file() == 'ForestView.gd':
							in_forest = true
						cu = cu.get_parent()
					var abn: AABB = nn.global_transform * nn.mesh.get_aabb()
					if in_forest and max(abn.size.x, max(abn.size.y, abn.size.z)) > 100.0:
						nn.visible = false
						hid_n += 1
			print('SITES %s hid %d ForestView long bands (llvmpipe only)' % [site['name'], hid_n])
		if hide_mode == '1':
			var hid_long := 0
			var stl: Array = [game]
			while not stl.is_empty():
				var nl: Node = stl.pop_back()
				for gl in nl.get_children():
					stl.append(gl)
				if nl is MeshInstance3D and nl.mesh != null and nl.is_visible_in_tree():
					var abl: AABB = nl.global_transform * nl.mesh.get_aabb()
					if max(abl.size.x, max(abl.size.y, abl.size.z)) > 50.0:
						nl.visible = false
						hid_long += 1
			print('SITES %s hid %d long ground strips (llvmpipe only)' % [site['name'], hid_long])
		print('SITES %s drawing' % site['name'])
		await process_frame
		game.ui.queue_redraw()
		RenderingServer.force_draw()
		print('SITES %s drawn at %d ms' % [site['name'], Time.get_ticks_msec() - t1])
		var img: Image = root.get_texture().get_image()
		img.save_png(shots.path_join(String(site['name']) + '.png'))
		var cam: Camera3D = game.get('cam')
		var hero: Node3D = game.get('actors').get('hero')
		print('SITES %s fx=%d settle=%dms hero=(%.2f,%.2f,%.2f) cam=(%.2f,%.2f,%.2f)' % [
			site['name'], s.fx, Time.get_ticks_msec() - t1,
			hero.global_position.x, hero.global_position.y, hero.global_position.z,
			cam.global_position.x, cam.global_position.y, cam.global_position.z])
	quit(0)
