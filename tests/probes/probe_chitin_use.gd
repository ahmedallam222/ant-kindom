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
	var detailed := 0
	var textured := 0
	var total := 0
	var owners := {}
	for n in game.find_children('*', '', true, false):
		if not (n is MeshInstance3D) or n.mesh == null:
			continue
		for i in n.mesh.get_surface_count():
			var m = n.material_override
			if m == null:
				m = n.mesh.surface_get_material(i)
			total += 1
			if m is BaseMaterial3D:
				if m.has_meta('detailed'):
					detailed += 1
					var owner_node := String(n.get_parent().name) if n.get_parent() else '?'
					owners[owner_node] = int(owners.get(owner_node, 0)) + 1
				if (m as BaseMaterial3D).albedo_texture != null:
					textured += 1
	print('SURFACES total=', total, ' detailed=', detailed, ' with_albedo_tex=', textured)
	var keys: Array = owners.keys()
	keys.sort()
	for k in keys.slice(0, 20):
		print('  DETAILED under ', k, ' x', owners[k])
	quit()
