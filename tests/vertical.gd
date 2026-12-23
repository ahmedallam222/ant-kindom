extends SceneTree
const W = preload('res://src/World.gd')
const V = preload('res://src/Vertical.gd')
const B = preload('res://src/BiomeRegistry.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := V.make()
	check(V.valid(d), 'default vertical state is valid')

	var mid := (V.BRIDGE_A + V.BRIDGE_B) * 0.5
	check(V.on_bridge(mid), 'leaf bridge covers the river gap midpoint')
	var ground := B.height(mid)
	var deck := V.bridge_height(mid)
	check(not is_nan(deck) and deck > ground + 0.6, 'leaf bridge deck sits above the river ground')
	check(W.height(mid) >= deck - 0.001, 'World.height walks the leaf bridge')
	check(is_nan(V.bridge_height(mid + Vector2(8, 0))), 'away from the span the leaf bridge height is absent')

	var perch_h := V.perch_height(V.PERCH)
	check(not is_nan(perch_h) and perch_h > B.height(V.PERCH) + 1.0, 'cliff perch is an elevated collectible pad')
	check(W.height(V.PERCH) >= perch_h - 0.001, 'World.height includes the perch')

	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.cargo = ''
	s.p = V.TRUNK
	check(V.action(s) == 'vt_climb', 'trunk offers climb')
	check(V.act(s, 'vt_climb') and V.climb_on(s), 'climb engages on the trunk')
	V.climb_move(s, 1.2, Vector2(0, -1))
	check(float(s.vertical.t) > 0.3, 'stick up raises climb progress')
	check(V.climb_y(s) > B.height(V.TRUNK) + 1.0, 'climb height lifts the ant up the trunk')
	s.vertical.t = 0.96
	check(V.action(s) == 'vt_cache', 'trunk crown offers a hidden cache')
	check(V.act(s, 'vt_cache') and s.cargo == 'pearl', 'crown cache grants a pearl')
	check(V.act(s, 'vt_leave') and not V.climb_on(s), 'letting go ends the climb')

	s.cargo = ''
	s.p = V.PERCH
	s.vertical.perch_taken = false
	check(V.action(s) == 'vt_perch' and V.act(s, 'vt_perch'), 'perch collectible can be taken')
	check(s.known.has('vt_perch_seen'), 'perch discovery is recorded')

	s.p = V.TUNNEL
	s.deep = false
	check(V.action(s) == 'vt_down', 'forest tunnel mouth offers descent')
	check(V.act(s, 'vt_down') and s.deep and s.p.distance_to(V.CAVE_MOUTH) < 0.01, 'tunnel mouth enters the cave')
	check(V.action(s) == 'vt_up', 'cave mouth offers a return to the surface')
	check(V.act(s, 'vt_up') and not s.deep and s.p.distance_to(V.TUNNEL) < 2.0, 'surface return lands by the forest mouth')

	s.p = mid
	s.deep = false
	V.step(s, 0.2, true)
	check(s.known.has('vt_bridge'), 'crossing the leaf bridge records a fact')
	check(V.valid(s.vertical), 'vertical state stays valid')
	var old := {'climb': true}
	V.ensure(old)
	check(old.has('t') and old.climb == true, 'ensure fills missing vertical keys')
	quit(1 if failures > 0 else 0)
