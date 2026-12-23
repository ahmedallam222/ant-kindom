extends SceneTree
# V2.1 studio visual gate: textures, cargo scale, flood water, foliage budget, schema 3.
const W = preload('res://src/World.gd')
const Tex = preload('res://src/MacroTex.gd')
const Look = preload('res://src/MacroLook.gd')
const Critter = preload('res://src/Critter.gd')
var fails := 0

func check(ok: bool, msg: String) -> void:
	print(('PASS' if ok else 'FAIL') + ' | ' + msg)
	if not ok:
		fails += 1

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	check(Tex.files_present(), 'tiling PBR PNG pack is present')
	check(Tex.ready(), 'MacroTex loads every PBR kind')
	var pack_bytes := 0
	var dir := DirAccess.open('res://assets/textures')
	if dir:
		dir.list_dir_begin()
		var name := dir.get_next()
		while name != '':
			if name.ends_with('.png'):
				pack_bytes += FileAccess.get_file_as_bytes('res://assets/textures/' + name).size()
			name = dir.get_next()
	check(pack_bytes > 0 and pack_bytes < 2_000_000, 'texture pack stays under 2 MB (' + str(pack_bytes) + ' bytes)')
	check(Look.water_material().shader != null, 'water shader still loads')
	check(String(Look.water_material().shader.code).contains('foam'), 'water shader exposes shoreline foam')

	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.cargo = 'crumb'
	s.p = Vector2(1, 2)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.update_scene(1.0 / 60.0)
	var hero: Critter = game.actors.hero
	var cargo: Node3D = hero.get_node_or_null('Head/Cargo')
	if cargo == null:
		cargo = hero.find_child('Cargo', true, false)
	check(cargo != null, 'hero cargo node exists')
	if cargo != null:
		check(cargo.position.z <= -0.30, 'carried crumb sits forward of the mandibles')
		for i in 12:
			hero.pose(float(i) / 60.0, 0.0, true, 0.0)
		var widest := 0.0
		for child in cargo.get_children():
			if child is MeshInstance3D:
				var sc: Vector3 = (child as MeshInstance3D).global_transform.basis.get_scale()
				widest = maxf(widest, maxf(sc.x, maxf(sc.y, sc.z)))
		check(widest >= 0.03 and widest <= 0.16, 'carried crumb stays mandible-sized (' + str(snappedf(widest, 0.001)) + ')')
	check(game.land.meadow.triangle_count <= 35000, 'garden foliage stays within the Balanced triangle budget (' + str(game.land.meadow.triangle_count) + ')')
	check(game.land.meadow.triangle_count >= 8000, 'garden foliage stays lush enough to read as a lawn')
	check(game.land.sun.directional_shadow_fade_start >= 0.55 and game.land.sun.directional_shadow_fade_start < 0.85, 'directional shadow fade is gradual across the far shadow range')
	check(game.land.sun.directional_shadow_max_distance >= 30.0, 'outdoor shadow distance covers the near desert without a hard cut')
	check(game.land.basin != null and game.land.basin.mesh is CylinderMesh, 'garden pond uses a circular water surface')
	s.world_events.weather = 'rainstorm_flood'
	s.world_events.flood = 0.7
	game.phase4_view.sync(s, 1.0)
	check(game.phase4_view._flood.material_override == Look.water_material(), 'flood sheet uses the animated water material')
	check(game.phase4_view._flood.visible, 'flood sheet rises during rainstorm_flood')
	check(s.SCHEMA == 3, 'save schema stays 3')

	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('TOTAL fails=', fails)
	quit(1 if fails > 0 else 0)
