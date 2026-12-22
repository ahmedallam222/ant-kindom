extends SceneTree
const W = preload('res://src/World.gd')
const DView = preload('res://src/DirectorView.gd')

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

	# Idle state
	s.director = {'phase': 'idle', 'event': '', 'timer': 0.0, 'pos': Vector2.ZERO, 'hit': false, 'cooldown': 0.0}
	dv.sync(s, 0.0)
	check(not dv._step_root.visible and not dv._hose_root.visible and not dv._picnic_root.visible, 'idle hides all event visuals')

	# Telegraph giant_step
	s.director = {'phase': 'telegraph', 'event': 'giant_step', 'timer': 6.0, 'pos': Vector2(5, 5), 'hit': false, 'cooldown': 0.0}
	dv.sync(s, 1.0)
	check(dv._step_root.visible and not dv._hose_root.visible, 'giant_step telegraph visible')

	# Active hose_spray
	s.director = {'phase': 'active', 'event': 'hose_spray', 'timer': 1.0, 'pos': Vector2(-4, 2), 'hit': false, 'cooldown': 0.0}
	dv.sync(s, 2.0)
	check(dv._hose_root.visible and dv._hose_cone.visible, 'hose_spray active cone visible')

	# Active picnic_drop
	s.director = {'phase': 'active', 'event': 'picnic_drop', 'timer': 1.0, 'pos': Vector2(2, -3), 'hit': false, 'cooldown': 0.0}
	dv.sync(s, 3.0)
	check(dv._picnic_root.visible and not dv._hose_root.visible, 'picnic_drop active visible')

	# Cooldown hides events
	s.director = {'phase': 'cooldown', 'event': 'picnic_drop', 'timer': 0.0, 'pos': Vector2(2, -3), 'hit': false, 'cooldown': 8.0}
	dv.sync(s, 4.0)
	check(not dv._step_root.visible and not dv._hose_root.visible and not dv._picnic_root.visible, 'cooldown hides event visuals')

	# NightCycle fireflies during night (t = 200s in 240s cycle)
	s.seconds = 200.0
	dv.sync(s, 5.0)
	check(dv._fireflies.visible, 'fireflies visible during night')

	# Council influence border cairns reflect negative/positive influence
	s.atlas.council.influence = -1.0
	dv.sync(s, 6.0)
	check(dv._cairn_mats[0].albedo_color.r > dv._cairn_mats[0].albedo_color.b, 'negative influence tints cairns warm red')
	s.atlas.council.influence = 1.0
	dv.sync(s, 7.0)
	check(dv._cairn_mats[0].albedo_color.r < 0.3, 'positive influence tints cairns dark black')

	dv.queue_free()
	print('director_view: %d passed, %d failed' % [passed, failed])
	quit(0 if failed == 0 else 1)
