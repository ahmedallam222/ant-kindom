extends SceneTree
const W = preload('res://src/World.gd')
const DView = preload('res://src/DirectorView.gd')
const EView = preload('res://src/EcologyView.gd')
const PView = preload('res://src/PheromoneView.gd')

var passed := 0
var failed := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print('PASS: ', msg)
	else:
		failed += 1
		print('FAIL: ', msg)

func _init() -> void:
	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0

	var dv := DView.new()
	root.add_child(dv)
	dv.build(null)

	# Verify exact d.x, d.z placement bugfix
	s.director = {'phase': 'telegraph', 'event': 'giant_step', 'timer': 6.0, 'x': 18.0, 'z': -9.0, 'hit': false, 'cooldown': 0.0}
	dv.sync(s, 0.0)
	check(dv._step_root.visible and is_equal_approx(dv._step_root.position.x, 18.0) and is_equal_approx(dv._step_root.position.z, -9.0), 'DirectorView places giant_step at exact (d.x, d.z)')

	# Verify lawn_mower and spray_cloud visuals
	s.director = {'phase': 'telegraph', 'event': 'lawn_mower', 'timer': 7.5, 'x': 6.0, 'z': 4.0, 'hit': false, 'cooldown': 0.0}
	dv.sync(s, 1.0)
	check(dv._mower_root.visible and not dv._spray_root.visible, 'lawn_mower telegraph visible')

	s.director = {'phase': 'active', 'event': 'spray_cloud', 'timer': 1.5, 'x': -3.0, 'z': 5.0, 'hit': false, 'cooldown': 0.0}
	dv.sync(s, 2.0)
	check(dv._spray_root.visible and not dv._mower_root.visible, 'spray_cloud active mist visible')

	# EcologyView
	var ev := EView.new()
	root.add_child(ev)
	ev.build(null)
	s.ecology.centipede_active = false
	s.ecology.army_active = false
	ev.sync(s, 0.0)
	check(ev._wasp.visible and not ev._centipede.visible and not ev._army.visible, 'EcologyView toggles wasp/centipede/army_ants')
	s.ecology.centipede_active = true
	s.ecology.army_active = true
	ev.sync(s, 1.0)
	check(ev._centipede.visible and ev._army.visible, 'EcologyView shows active centipede and army_ants')

	# PheromoneView (safe even before World.pheromones is wired)
	var pv := PView.new()
	root.add_child(pv)
	pv.build(null)
	pv.sync(s, 0.0)
	check(pv._pips.multimesh.visible_instance_count == 0, 'PheromoneView safe with zero/missing pheromones')

	# RiverView raft_x/raft_z tracking
	var rv := preload('res://src/RiverView.gd').new()
	root.add_child(rv)
	rv.build(null)
	s.river.raft_x = 112.5
	s.river.raft_z = 4.25
	rv.sync(s, 0.0)
	check(is_equal_approx(rv._raft.position.x, 112.5) and is_equal_approx(rv._raft.position.z, 4.25), 'RiverView tracks river.raft_x/raft_z')

	rv.queue_free()
	dv.queue_free()
	ev.queue_free()
	pv.queue_free()
	print('ecology_view: %d passed, %d failed' % [passed, failed])
	quit(0 if failed == 0 else 1)
