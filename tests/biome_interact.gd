extends SceneTree
const I = preload('res://src/BiomeInteract.gd')
const R = preload('res://src/River.gd')
const D = preload('res://src/Desert.gd')
const F = preload('res://src/Forest.gd')
const M = preload('res://src/Marsh.gd')
const C = preload('res://src/Cliff.gd')
const L = preload('res://src/ColonyLife.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var s := {
		'zone': 0, 'inside': false, 'deep': false, 'seconds': 210.0, 'challenge': 1,
		'p': Vector2(0, 0), 'energy': 40.0, 'hp': 50.0, 'stocks': {'crumb': 0},
		'river': R.make(), 'desert': D.make(), 'forest': F.make(),
		'marsh': M.make(), 'cliff': C.make(), 'life': L.make(),
	}
	check(I.action(s) == '', 'no biome action inside core garden')

	# River board, leave, scoop
	s.p = R.RAFT_START
	check(I.action(s) == 'rv_board' and I.act(s, 'rv_board') and s.river.riding, 'board river raft')
	check(I.action(s) == 'rv_leave' and I.act(s, 'rv_leave') and not s.river.riding, 'leave river raft')
	s.p = R.WATERFALL
	check(I.action(s) == 'rv_scoop' and I.act(s, 'rv_scoop') and s.river.scoop and s.stocks.crumb == 1, 'scoop waterfall')

	# Desert oasis
	s.p = D.OASIS
	check(I.action(s) == 'ds_oasis' and I.act(s, 'ds_oasis') and s.energy == 100.0 and s.desert.oasis_visits == 1, 'desert oasis heals and refills')

	# Forest glow & resin (with 30s cooldown spam-block and post-cooldown re-harvest)
	s.p = F.FUNGI_SITES[0]
	check(I.action(s) == 'fr_glow' and I.act(s, 'fr_glow') and s.stocks.crumb == 3, 'forest glow pickup at night')
	check(I.action(s) == '' and not I.act(s, 'fr_glow'), 'fr_glow blocked during cooldown')
	s.seconds = 240.0 # still night on 240s? 240 % 240 == 0 (dawn), use 200+30 or reset glow_at
	s.forest['glow_at'] = 175.0
	s.seconds = 210.0
	check(I.action(s) == 'fr_glow' and I.act(s, 'fr_glow') and s.stocks.crumb == 5, 'fr_glow re-harvest allowed after cooldown')

	s.p = F.RESIN_SITES[0]
	check(I.action(s) == 'fr_resin' and I.act(s, 'fr_resin') and int(s.life.get('resin', 0)) == 1, 'forest resin pickup')
	check(I.action(s) == '' and not I.act(s, 'fr_resin'), 'fr_resin blocked during cooldown')
	s.seconds = 241.0
	check(I.action(s) == 'fr_resin' and I.act(s, 'fr_resin') and int(s.life.get('resin', 0)) == 2, 'fr_resin re-harvest allowed after cooldown')

	# Marsh firefly & herb (with 30s cooldown spam-block and post-cooldown re-harvest)
	s.p = M.ISLANDS[0]
	check(I.action(s) == 'ms_firefly' and I.act(s, 'ms_firefly') and int(s.marsh.get('firefly', 0)) == 1, 'marsh firefly pickup')
	check(I.action(s) == '' and not I.act(s, 'ms_firefly'), 'ms_firefly blocked during cooldown')
	s.seconds = 272.0
	check(I.action(s) == 'ms_firefly' and I.act(s, 'ms_firefly') and int(s.marsh.get('firefly', 0)) == 2, 'ms_firefly re-harvest allowed after cooldown')

	s.seconds = 5.0 # fposmod(5, 18) < 12 -> gas inactive
	s.p = M.ISLANDS[1]
	check(I.action(s) == 'ms_herb' and I.act(s, 'ms_herb'), 'marsh herb pickup when gas inactive')
	check(I.action(s) == '' and not I.act(s, 'ms_herb'), 'ms_herb blocked during cooldown')
	s.seconds = 41.0 # 41 >= 35 and fposmod(41, 18) == 5 < 12 -> gas inactive
	check(I.action(s) == 'ms_herb' and I.act(s, 'ms_herb'), 'ms_herb re-harvest allowed after cooldown')

	# Cliff vista unlocks mount & amber (with 30s cooldown spam-block and post-cooldown re-harvest)
	s.p = C.LOOKOUT
	check(I.action(s) == 'cl_vista' and I.act(s, 'cl_vista') and s.life.fly_mount and bool(s.cliff.get('vista', false)), 'cliff vista unlocks fly mount')
	s.p = C.AMBER_SITES[0]
	check(I.action(s) == 'cl_amber' and I.act(s, 'cl_amber') and int(s.life.get('resin', 0)) == 3, 'cliff amber pickup')
	check(I.action(s) == '' and not I.act(s, 'cl_amber'), 'cl_amber blocked during cooldown')
	s.seconds = 72.0
	check(I.action(s) == 'cl_amber' and I.act(s, 'cl_amber') and int(s.life.get('resin', 0)) == 4, 'cl_amber re-harvest allowed after cooldown')

	# All modified state dicts remain valid
	check(R.valid(s.river) and D.valid(s.desert) and F.valid(s.forest) and M.valid(s.marsh) and C.valid(s.cliff), 'all biome dicts valid after interactions')

	quit(1 if failures > 0 else 0)
