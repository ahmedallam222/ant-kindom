extends SceneTree
const W = preload('res://src/World.gd')
var game: Node
func _initialize() -> void:
	call_deferred('go')
func go() -> void:
	var s := W.new()
	s.p = Vector2(0, 12); s.face = Vector2(0, -1); s.low_fx = true; s.inside = false; s.seconds = 32.0
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	for i in 6:
		await process_frame
	var hero: Node3D = game.get('actors').get('hero')
	print('HERO node=', hero.name if hero else 'null')
	if hero:
		for n in hero.find_children('*', '', true, false):
			if n is MeshInstance3D and n.mesh:
				var m = n.material_override
				if m == null and n.mesh.get_surface_count() > 0:
					m = n.mesh.surface_get_material(0)
				if m is StandardMaterial3D:
					print('MAT ', n.name, ' albedo=', m.albedo_color, ' tex=', m.albedo_texture != null, ' rough=', m.roughness, ' metal=', m.metallic, ' meta=', m.has_meta('detailed'))
				else:
					print('MAT ', n.name, ' ', m)
	quit()
