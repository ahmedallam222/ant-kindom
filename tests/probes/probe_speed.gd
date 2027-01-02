extends SceneTree
func _initialize() -> void:
	var W = preload('res://src/World.gd')
	var s = W.new()
	s.inside = false
	s.p = Vector2(0.0, 12.0)
	var dt := 1.0 / 60.0
	var start: Vector2 = s.p
	for i in 120:
		s.tick(dt, Vector2(0.0, 1.0), false)
	print('SPEED walk 2 s: %.2f m = %.2f m/s' % [start.distance_to(s.p), start.distance_to(s.p) / 2.0])
	var start2: Vector2 = s.p
	for i in 120:
		s.tick(dt, Vector2(0.0, 1.0), true)
	print('SPEED sprint 2 s: %.2f m = %.2f m/s' % [start2.distance_to(s.p), start2.distance_to(s.p) / 2.0])
	print('SPEED items: %d, stocks start %d' % [s.items.size(), s.stocks])
	quit(0)
