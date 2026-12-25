extends SceneTree
# V2.1.0 review-cleanup gate: AO wiring, rain-only splash rings, shader/meadow/normal/orchard fixes.
const W = preload('res://src/World.gd')
const Models = preload('res://src/ModelLib.gd')
const Rain = preload('res://src/RainFx.gd')
const Meadow = preload('res://src/Meadow.gd')
const WildView = preload('res://src/WildView.gd')
var fails := 0

func check(ok: bool, msg: String) -> void:
	print(('PASS' if ok else 'FAIL') + ' | ' + msg)
	if not ok:
		fails += 1

func _initialize() -> void:
	call_deferred('go')

func _first_material(node: Node) -> BaseMaterial3D:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var mat: Material = mi.get_active_material(i)
				if mat is BaseMaterial3D:
					return mat as BaseMaterial3D
	for child in node.get_children():
		var found := _first_material(child)
		if found != null:
			return found
	return null

func _named_material(node: Node, mesh_name: String) -> BaseMaterial3D:
	if node is MeshInstance3D and String(node.name).to_lower() == mesh_name:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var mat: Material = mi.get_active_material(0)
			if mat is BaseMaterial3D:
				return mat as BaseMaterial3D
	for child in node.get_children():
		var found := _named_material(child, mesh_name)
		if found != null:
			return found
	return null

func _breaks_six_bit_lattice(path: String) -> bool:
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return false
	for y in img.get_height():
		for x in img.get_width():
			var px := img.get_pixel(x, y)
			for channel in [px.r, px.g, px.b]:
				if int(round(channel * 255.0)) % 4 != 1:
					return true
	return false

func go() -> void:
	var gills := Models.instantiate('mushroom_detailed')
	root.add_child(gills)
	var gill_mat := _named_material(gills, 'gill_cream')
	check(gill_mat != null, 'mushroom gills expose a library material')
	if gill_mat != null:
		check(gill_mat.ao_enabled, 'library AO maps enable ao_enabled')
		check(gill_mat.ao_texture != null, 'library AO maps assign ao_texture')
	gills.queue_free()

	var shader_src := FileAccess.get_file_as_string('res://src/PbrSurface.gdshader')
	check(shader_src.contains('use_maps') and shader_src.contains('uv * 5.3'), 'ground shader still has the fine detail layer')
	var fine_guarded := shader_src.contains('if (use_maps > 0.5)') and shader_src.find('texture(albedo_map, fine_uv)') > shader_src.find('if (use_maps > 0.5)')
	check(fine_guarded, 'Low FX skips the extra fine albedo/normal samples')
	check(shader_src.contains('texture(grass_albedo, fine_uv * 1.15)'), 'fine detail samples grass maps in grassy biomes')
	check(not shader_src.contains('vec3 fine = texture(albedo_map, uv * 5.3'), 'fine layer no longer samples only the soil albedo map')
	check(shader_src.contains('unrotate_tangent_normal(texture(normal_map, bark_alt_x).xyz * 2.0 - 1.0'), 'bark normals decode before the alternate UV rotation')
	check(shader_src.contains('AO = texture(ao_map, bark_uv_x)'), 'bark occlusion uses the ambient-occlusion output')
	check(not shader_src.contains('alb *= mix(0.35, 1.0, bark_ao)'), 'bark occlusion is not baked into albedo')
	check(shader_src.contains('normalize(tangent_raw) : vec3(1.0, 0.0, 0.0)'), 'bark caps keep a fallback tangent')
	var terrain_fine := shader_src.find('texture(grass_albedo, fine_uv * 1.15)')
	var terrain_mod := shader_src.find('fine_luma / base_luma', terrain_fine)
	var nonterrain := shader_src.find('vec3 close = texture(albedo_map')
	check(terrain_fine >= 0 and terrain_mod > terrain_fine and nonterrain > terrain_mod, 'fine ground detail modulates relative luminance')
	check(not shader_src.contains('clamp(fine_luma * 3.6'), 'fine ground detail is not locked to an absolute luminance clamp')
	check(shader_src.contains('alb = vec3(1.0);'), 'Low FX applies the material tint once')

	var foliage := Meadow.FOLIAGE_SHADER
	check(not foliage.contains('smoothstep(0.0, 0.85, UV.x)'), 'meadow shading no longer treats sway UV.x as blade height')
	check(foliage.contains('smoothstep(0.0, 0.85, UV2.y)') or foliage.contains('UV.x <= 0.001'), 'pebbles and dew keep natural brightness')

	var gen_src := FileAccess.get_file_as_string('res://scripts/gen_pbr_textures.py')
	check(gen_src.contains('save_normal') or gen_src.contains('normal maps'), 'texture generator keeps a separate normal-map path')
	check(not gen_src.contains('save_rgb(OUT / f"{name}_normal.png"'), 'normal maps are not written through the 6-bit albedo quantizer')
	check(_breaks_six_bit_lattice('res://assets/textures/soil_normal.png'), 'soil normal map keeps more than 6-bit channel precision')
	check(_breaks_six_bit_lattice('res://assets/textures/chitin_normal.png'), 'chitin normal map keeps more than 6-bit channel precision')

	var pack_bytes := 0
	var dir := DirAccess.open('res://assets/textures')
	if dir:
		dir.list_dir_begin()
		var name := dir.get_next()
		while name != '':
			if name.ends_with('.png'):
				pack_bytes += FileAccess.get_file_as_bytes('res://assets/textures/' + name).size()
			name = dir.get_next()
	check(pack_bytes > 0 and pack_bytes < 2_000_000, 'texture pack stays under 2 MB after restoring normal precision (' + str(pack_bytes) + ' bytes)')

	var wild := WildView.new()
	root.add_child(wild)
	wild.build(210)
	var orchard: Color = wild._gcol(-82.0, 32.0)
	var orchard_b: Color = wild._gcol(-74.0, 40.0)
	var orchard_c: Color = wild._gcol(-88.0, 26.0)
	check(orchard.r < 0.62 and orchard.g > 0.30 and orchard.g + 0.02 >= orchard.r * 0.7, 'orchard ground is layered soil and grass, not harsh orange (' + str(orchard) + ')')
	var orchard_delta := absf(orchard.r - orchard_b.r) + absf(orchard.g - orchard_b.g) + absf(orchard.b - orchard_b.b)
	orchard_delta += absf(orchard.r - orchard_c.r) + absf(orchard.g - orchard_c.g) + absf(orchard.b - orchard_c.b)
	check(orchard_delta > 0.04, 'orchard ground has layered soil/grass/leaf variation')
	wild.queue_free()

	var splash := Rain.splashes(16)
	root.add_child(splash)
	var height_calls := [0]
	var height_of := func(q: Vector2) -> float:
		height_calls[0] += 1
		return 0.0
	Rain.place_splashes(splash, Vector2(0, 12), height_of)
	var first: Transform3D = splash.multimesh.get_instance_transform(0)
	var calls_after_first: int = height_calls[0]
	Rain.place_splashes(splash, Vector2(0.05, 12.05), height_of)
	check(height_calls[0] == calls_after_first, 'splash rings skip rebuilds while the snapped rain grid is unchanged')
	check(splash.multimesh.get_instance_transform(0).origin.is_equal_approx(first.origin), 'cached splash transforms stay put inside the same cell')
	Rain.place_splashes(splash, Vector2(4.0, 12.0), height_of)
	check(height_calls[0] > calls_after_first, 'splash rings rebuild after the player crosses a rain cell')
	splash.queue_free()

	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.overcast = 0
	s.p = Vector2(0, 12)
	s.world_events.weather = 'overcast'
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.update_scene(1.0 / 60.0)
	check(game.land.splash != null and not game.land.splash.visible, 'overcast weather without rain does not show splash rings')
	s.world_events.weather = 'rainstorm_flood'
	s.overcast = 0
	game.update_scene(1.0 / 60.0)
	check(game.land.splash.visible, 'rainstorm weather shows splash rings')
	check(game.land.droplets.visible, 'rainstorm weather shows rain streaks with the splash rings')
	s.world_events.weather = 'clear'
	s.overcast = 0
	game.update_scene(1.0 / 60.0)
	check(not game.land.splash.visible, 'clear weather hides splash rings')
	check(s.SCHEMA == 3, 'save schema stays 3')

	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('TOTAL fails=', fails)
	quit(1 if fails > 0 else 0)
