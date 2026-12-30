extends SceneTree
const Q = preload('res://src/Quests.gd')
const L = preload('res://src/ColonyLife.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var qd := Q.make()
	check(Q.valid(qd), 'default Quests dict is valid')
	check(Q.catalog().size() >= 10, 'catalog still holds at least the ten quests')
	check(Q.WAYPOINTS.size() >= 7, 'the fast-travel waypoints are all still defined')

	var s := {
		'quests': qd, 'zone': 0, 'inside': false, 'deep': false,
		'p': Vector2(84, 0), 'velocity': Vector2(1, 0), 'dirty': false,
		'seconds': 210.0, 'challenge': 1, 'stocks': {'crumb': 0},
		'life': L.make(), 'river': {'scoop': true}, 'desert': {'oasis_visits': 0},
		'forest': {}, 'marsh': {}, 'cliff': {}, 'director': {'phase': 'active'},
	}
	check(Q.track(s, 'q_desert_oasis') and qd.active == 'q_desert_oasis', 'track switches active quest')
	check(Q.target_pos(s) == Vector2(38, 72), 'target_pos matches active quest')

	Q.step(s, 1.0, true)
	check(bool(qd.wps.get('river', false)), 'proximity unlocks river waypoint')
	check(bool(qd.done.get('q_river_falls', false)), 'q_river_falls completes when scoop true')
	check(bool(qd.done.get('q_human_survivor', false)), 'q_human_survivor completes when director active')
	check(s.stocks.crumb == 0, 'step() does not silently grant rewards')
	check(Q.claim(s, 'q_river_falls'), 'explicit claim() grants reward')
	var stocks_after: int = s.stocks.crumb
	check(stocks_after > 0, 'rewards granted on quest claim')
	check(not Q.claim(s, 'q_river_falls') and s.stocks.crumb == stocks_after, 'rewards granted only once')

	# Fast travel
	check(not Q.travel(s, 'cliff'), 'cannot travel to locked waypoint')
	check(Q.travel(s, 'home') and s.p == Q.WAYPOINTS['home'] and s.velocity == Vector2.ZERO and s.dirty, 'travel moves to unlocked home waypoint')
	s.inside = true
	check(not Q.travel(s, 'home'), 'cannot travel while indoors')

	check(Q.valid(qd), 'Quests dict valid after step and travel')
	var blob := var_to_bytes(qd)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and Q.valid(copy) and copy == qd, 'Quests var_to_bytes round-trip')
	quit(1 if failures > 0 else 0)
