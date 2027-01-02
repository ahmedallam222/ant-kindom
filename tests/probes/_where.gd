extends SceneTree
var game: Node
func _initialize() -> void:
	call_deferred('go')
func go() -> void:
	var W = preload('res://src/World.gd')
	var s = W.new()
	s.fx = 1
	s.lang = 'ar'
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	game.set_physics_process(false)
	game.set_process(false)
	for i in 90:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	var cam: Camera3D = game.cam
	var out: Array = []
	var stack: Array = [root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var p := mi.global_position
			if p.y > 6.0 or Vector2(p.x, p.z).length() > 10.0: continue
			var col := ''
			var m = mi.material_override
			if m is StandardMaterial3D: col = (m as StandardMaterial3D).albedo_color.to_html(false)
			var sp := cam.unproject_position(p)
			if col != 'ff00ff': continue
			var path:=mi.get_path()
			out.append({'path':str(path),'p':[snappedf(p.x,0.01),snappedf(p.y,0.01),snappedf(p.z,0.01)],'sp':[roundi(sp.x),roundi(sp.y)],'c':col,'s':[snappedf(mi.scale.x,0.01),snappedf(mi.scale.y,0.01),snappedf(mi.scale.z,0.01)],'n':mi.name,'parent':mi.get_parent().name})
	var f: FileAccess = FileAccess.open('/tmp/look4/teal.json', FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print('DUMPED %d' % out.size())
	quit(0)
