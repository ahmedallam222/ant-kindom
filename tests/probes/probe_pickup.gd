extends SceneTree
func _initialize() -> void:
	var W = preload('res://src/World.gd')
	var s = W.new()
	for spot in [Vector2(1.0, 0.0), Vector2(-1.0, 5.0), Vector2(0.0, 12.0)]:
		s.p = spot
		s.inside = spot.y < 3.0
		print('PICK at %s inside=%s action=%s' % [str(spot), str(s.inside), s.action()])
	quit(0)
