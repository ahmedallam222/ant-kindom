extends SceneTree
const H = preload('res://src/AphidHerd.gd')
const E = preload('res://src/Ecology.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var herds := H.make()
	check(H.valid(herds), 'default herds are valid')
	var eco := E.make()
	var site: Vector2 = H.SITES[0]
	var s := {'p': site, 'seconds': 90.0, 'challenge': 1, 'life': {'honeydew': 0}, 'workers': [], 'rain_on': false}
	check(H.action(s, herds) == 'ah_tend', 'standing on a herd offers tend')
	check(H.tend(s, herds), 'tend succeeds on the herd')
	check(float(herds[0].tended) > 0.0, 'tend raises tended timer')

	H.step(s, herds, 6.0, true, eco)
	check(float(herds[0].honeydew) > 0.0, 'tended herd produces honeydew')
	check(H.action(s, herds) == 'ah_harvest', 'ripe herd offers harvest')
	var got := H.harvest(s, herds)
	check(got > 0 and int(s.life.honeydew) == got, 'harvest moves honeydew into colony life')

	# Raid unless defended
	herds = H.make()
	var before := int(herds[0].count)
	eco['wasp_x'] = site.x
	eco['wasp_z'] = site.y
	s.p = Vector2(40, 40)
	s.workers = []
	for i in 8:
		H.step(s, herds, 0.6, true, eco)
	check(int(herds[0].count) < before, 'undefended herd loses aphids to a wasp raid')

	herds = H.make()
	before = int(herds[0].count)
	s.p = site
	for i in 8:
		H.step(s, herds, 0.6, true, eco)
	check(int(herds[0].count) == before, 'player presence defends the herd from raids')
	check(H.defend(herds, site) >= 0, 'defend() accepts a guard position')

	check(H.valid(herds), 'herds valid after tend/harvest/raid')
	quit(1 if failures > 0 else 0)
