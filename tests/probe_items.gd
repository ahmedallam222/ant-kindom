extends SceneTree
func _initialize() -> void:
	var W = preload('res://src/World.gd')
	var s = W.new()
	print('ITEMS count=%d' % s.items.size())
	var n := 0
	for it in s.items:
		if it is Dictionary:
			var at: Vector2 = it.get('at', Vector2.ZERO)
			var d: float = at.distance_to(s.p)
			if d < 40.0:
				print('ITEMS %s at %s zone=%d inside=%s dist=%.1f' % [str(it.get('kind','?')), str(at), int(it.get('zone',0)), str(it.get('inside',false)), d])
				n += 1
				if n > 14: break
	print('ITEMS HOME=%s EXIT=%s STORE=%s NEST=%s' % [str(s.HOME), str(s.EXIT), str(W.STORE), str(W.NEST)])
	quit(0)
