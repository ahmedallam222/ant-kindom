extends SceneTree
const P = preload('res://src/Pheromone.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var pd := P.make()
	check(P.valid(pd), 'default Pheromone dict is valid')
	var s := {'pheromone': pd, 'p': Vector2(10, 0), 'rain_on': false, 'workers': [{'p': Vector2(2, 0), 'busy': false}]}
	check(P.drop(s, 'food', 1.0), 'drop food beacon')
	check(P.drop(s, 'danger', 0.8), 'drop danger beacon')
	check(not P.drop(s, 'unknown', 1.0), 'reject invalid beacon type')

	var best := P.strongest(pd, Vector2(0, 0), 'food', 28.0)
	check(not best.is_empty() and best.kind == 'food', 'strongest finds food beacon')

	# Worker attraction when live
	P.step(s, 1.0, true)
	check(s.workers[0].p.x > 2.0, 'worker moves toward food beacon')

	# Rain washes 3x faster
	var p_dry := float(pd.nodes[0].power)
	s.rain_on = true
	P.step(s, 2.0, false)
	check(float(pd.nodes[0].power) < p_dry - 0.1, 'rain washes scent beacons faster')

	# Cap at MAX_NODES
	for i in 60:
		P.drop(s, 'home', 0.5 + float(i) * 0.01)
	check(pd.nodes.size() == P.MAX_NODES, 'beacon count capped at MAX_NODES')
	check(P.valid(pd), 'Pheromone dict valid at cap')

	var blob := var_to_bytes(pd)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and P.valid(copy) and copy == pd, 'Pheromone var_to_bytes round-trip')
	quit(1 if failures > 0 else 0)
