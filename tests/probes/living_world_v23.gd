extends SceneTree
# V2.3 gate: ecosystem behaviors, four landmark adventures, campaign/bounties, surprise events.
const W = preload('res://src/World.gd')
const Eco = preload('res://src/Ecosystem.gd')
const Lm = preload('res://src/Landmarks.gd')
const Camp = preload('res://src/Campaign.gd')
const Wx = preload('res://src/WorldEvents.gd')
var fails := 0

func check(ok: bool, msg: String) -> void:
	print(('PASS' if ok else 'FAIL') + ' | ' + msg)
	if not ok:
		fails += 1

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	check(str(ProjectSettings.get_setting('application/config/version')) == Build.VERSION, 'project version matches Build.VERSION')
	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.challenge = 1
	s.hp = 100.0
	s.p = Vector2(0, 18)
	check(s.SCHEMA == 3, 'save schema stays 3')
	check(Eco.valid(s.ecosystem), 'ecosystem default is valid')
	check(Camp.valid(Camp.blob(s)), 'campaign default is valid')

	# Pill bug curls and deflects a weak bite.
	var pill := Eco.find_kind(s.ecosystem, 'pill_bug')
	check(not pill.is_empty(), 'pill bugs populate the roster')
	s.p = Eco.pos_of(pill)
	Eco.step(s, 0.2, true)
	pill = Eco.find_kind(s.ecosystem, 'pill_bug')
	check(String(pill.state) == 'curl', 'pill bug curls when the player approaches')
	var hp_before := float(pill.hp)
	check(Eco.bite(s), 'weak bite on a curled pill bug is handled')
	pill = Eco.find_kind(s.ecosystem, 'pill_bug')
	check(float(pill.hp) == hp_before, 'curled pill bug deflects a weak bite')
	s.mutations.mandibles = 1
	check(Eco.bite(s), 'crushing mandibles can strike a curled pill bug')
	pill = Eco.nearest(s, 'pill_bug')
	check(pill.is_empty() or float(pill.get('hp', 0.0)) < hp_before or not bool(pill.get('alive', true)), 'crushing mandibles damage the pill bug')

	# Snail retracts and leaves a trail while crawling.
	s.mutations.mandibles = 0
	var snail := Eco.find_kind(s.ecosystem, 'snail')
	s.p = Eco.pos_of(snail)
	Eco.step(s, 0.2, true)
	snail = Eco.find_kind(s.ecosystem, 'snail')
	check(String(snail.state) == 'shell', 'snail retracts when startled')
	s.p = Vector2(0, 18)
	for i in 20:
		Eco.step(s, 0.2, true)
	check(int(s.ecosystem.trails) > 0, 'snails leave a glistening trail while crawling')

	# Ladybug patrols aphids and flutters when disturbed.
	var lady := Eco.find_kind(s.ecosystem, 'ladybug')
	s.p = Eco.pos_of(lady)
	Eco.step(s, 0.2, true)
	lady = Eco.find_kind(s.ecosystem, 'ladybug')
	check(String(lady.state) == 'flutter', 'ladybug flutters when disturbed')
	s.p = Vector2(40, 40)
	for i in 12:
		Eco.step(s, 0.2, true)
	lady = Eco.find_kind(s.ecosystem, 'ladybug')
	check(String(lady.state) == 'patrol', 'ladybug returns to aphid patrol')

	# Caterpillar drops a reward.
	var cat := Eco.find_kind(s.ecosystem, 'caterpillar')
	s.p = Eco.pos_of(cat)
	check(Eco.bite(s), 'caterpillar can be bitten')
	cat = Eco.nearest(s, 'caterpillar')
	check(not cat.is_empty() and bool(cat.get('loot', false)), 'caterpillar drops an organic reward')
	check(Eco.action(s) == 'es_caterpillar' and Eco.act(s, 'es_caterpillar'), 'caterpillar reward can be collected')

	# Jumping spider telegraphs a leap toward prey.
	var spider := Eco.find_kind(s.ecosystem, 'jumping_spider')
	check(not spider.is_empty(), 'ambient jumping spiders are present')
	var tele := false
	for i in 90:
		Eco.step(s, 0.2, true)
		spider = Eco.find_kind(s.ecosystem, 'jumping_spider')
		if String(spider.get('state', '')) == 'crouch_telegraph':
			tele = true
			break
	check(tele, 'jumping spider telegraphs a leap while stalking prey')

	# Earthworms emerge in rain / sunshower.
	Wx.force_surprise(s, 'sunshower')
	check(bool(s.world_events.shower_on), 'sunshower event starts')
	Eco.step(s, 0.2, true)
	var worm := Eco.find_kind(s.ecosystem, 'earthworm')
	check(not worm.is_empty() and bool(worm.alive) and String(worm.state) == 'emerge', 'earthworms emerge onto wet ground')
	s.p = Eco.pos_of(worm)
	check(Eco.action(s) == 'es_worm' and Eco.act(s, 'es_worm'), 'rain worm can be harvested')

	# Landmark adventures.
	s.p = Lm.HONEY
	s.cargo = ''
	Lm.discover(s)
	check(bool(s.landmarks.seen_honey), 'honey jar discovery is tracked')
	check(Lm.action(s) == 'lm_honey_raid' and Lm.act(s, 'lm_honey_raid'), 'honey adventure starts with a wasp raid')
	for i in 3:
		Lm.bite(s)
	check(Lm.act(s, 'lm_honey') and bool(s.landmarks.nectar_bonus), 'golden honey core grants a permanent nectar bonus')

	s.seconds = 0.0
	while not Lm.watch_open(s.seconds) and s.seconds < 40.0:
		s.seconds += 0.05
	s.p = Lm.WATCH_TREASURE
	s.cargo = ''
	check(Lm.act(s, 'lm_watch') and bool(s.landmarks.haste_bonus), 'gleaming gear grants a permanent haste bonus')

	s.p = Lm.CAP
	s.cargo = ''
	check(Lm.act(s, 'lm_cap_wave'), 'bottle-cap gauntlet starts')
	for i in 80:
		Lm.step(s, 0.2, true)
		if int(s.landmarks.cap_stage) >= 2:
			break
	s.cargo = ''
	check(Lm.act(s, 'lm_cap') and bool(s.landmarks.attack_bonus), 'arena victory grants a permanent attack bonus')

	s.p = Lm.TOY
	s.cargo = ''
	check(Lm.act(s, 'lm_toy_scout') and Lm.act(s, 'lm_toy_scout'), 'toy fortress scouts can be rescued')
	check(Lm.act(s, 'lm_toy') and bool(s.landmarks.squad_bonus), 'royal jelly grants a permanent squad bonus')

	# Campaign chapters and repeating bounty.
	Camp.step(s, 0.2, true)
	check(bool(Camp.blob(s).done.get('ch_forage', false)), 'founding chapter completes from colony stores')
	check(bool(Camp.blob(s).done.get('ch_landmarks', false)), 'landmark chapter completes after all four adventures')
	check(Camp.claim_chapter(s, 'ch_landmarks'), 'campaign chapter reward is claimed explicitly')
	Camp.note(s, 'worm')
	s.seconds = 180.0
	Camp.step(s, 0.2, true)
	check(String(Camp.blob(s).bounty) != '', 'daily bounty stays assigned after founding')

	# Surprise events.
	s.p = Vector2(4, 4)
	s.hp = 100.0
	Wx.force_surprise(s, 'picnic')
	check(bool(s.world_events.picnic_on), 'picnic drop spawns a beaconed treat')
	s.p = Vector2(float(s.world_events.picnic_x), float(s.world_events.picnic_z))
	check(Wx.action(s) == 'we_picnic' and Wx.collect_picnic(s), 'picnic drop can be claimed')

	s.p = Vector2(0, 2)
	s.hp = 100.0
	Wx.force_surprise(s, 'bird')
	check(bool(s.world_events.bird_on) and String(s.world_events.warn) == 'we_bird_warn', 'bird swoop telegraphs a warning')
	s.world_events.surprise_t = 0.01
	Wx.step(s, 0.05, true)
	check(s.hp >= 1.0, 'bird strike never unfair-kills the player')

	s.p = Lm.CAP
	s.hp = 100.0
	Wx.force_surprise(s, 'bird')
	s.world_events.surprise_t = 0.01
	Wx.step(s, 0.05, true)
	check(s.hp == 100.0, 'bottle-cap cover blocks the bird strike')

	s.expedition.haul.golden_nectar = 3
	Wx.force_surprise(s, 'raid')
	check(bool(s.world_events.raid_on), 'rival raid ambushes a high-value haul')
	s.hp = 100.0
	Wx.step(s, 0.2, true)
	check(s.hp >= 1.0, 'rival raid never instant-kills')

	var snap: Dictionary = s.snapshot()
	check(snap.has('ecosystem') and snap.ecosystem is Dictionary, 'snapshot keeps ecosystem in schema 3')
	var restored := W.new()
	restored.restore({'schema': 3})
	check(restored.SCHEMA == 3 and Eco.valid(restored.ecosystem), 'legacy schema 3 restore fills ecosystem defaults')

	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	game.play(1)
	game.ui.mode = 'play'
	game.s.inside = false
	game.s.deep = false
	game.s.zone = 0
	game.update_scene(1.0 / 60.0)
	check(game.dressing.find_child('TrailAnt0', true, false) != null, 'NPC worker forage trail is visible')
	check(game.ecosystem_view.find_child('Eco_ladybug_0', true, false) != null, 'ladybug uses the studio creature view')
	check(game.ecosystem_view.find_child('Eco_snail_0', true, false) != null, 'snail uses the studio creature view')
	check(game.dressing.triangle_count > 0, 'biome dressing spawned MultiMesh props')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('TOTAL fails=', fails)
	quit(1 if fails > 0 else 0)
