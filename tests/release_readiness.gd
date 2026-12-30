extends SceneTree
# Phase 5 release gate: 1.0.0 metadata, quality/FPS toggles, pause/resume, schema 3,
# and a headless walk across Phase 1–4 systems.
const W = preload('res://src/World.gd')
const Look = preload('res://src/MacroLook.gd')
const Squad = preload('res://src/Squad.gd')
const Exp = preload('res://src/Expedition.gd')
const Mut = preload('res://src/Mutations.gd')
const Rooms = preload('res://src/ColonyRooms.gd')
const Bosses = preload('res://src/Bosses.gd')
const Territory = preload('res://src/Territory.gd')
const Wx = preload('res://src/WorldEvents.gd')
var failures := 0

func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)

func _initialize() -> void:
	call_deferred('go')

func _cfg_value(path: String, key: String) -> String:
	var txt := FileAccess.get_file_as_string(path)
	for line in txt.split('\n'):
		if line.begins_with(key + '='):
			return line.substr(key.length() + 1).strip_edges().trim_prefix('"').trim_suffix('"')
	return ''

func go() -> void:
	check(str(ProjectSettings.get_setting('application/config/version')) == Build.VERSION, 'project.godot version matches Build.VERSION')
	check(_cfg_value('res://export_presets.cfg', 'version/name') == Build.VERSION, 'export version/name matches Build.VERSION')
	check(_cfg_value('res://export_presets.cfg', 'version/code') == str(Build.CODE), 'export version/code matches Build.CODE')
	check(_cfg_value('res://export_presets.cfg', 'package/unique_name') == 'org.antkingdom.living.previews5', 'package id stays org.antkingdom.living.previews5')
	check(_cfg_value('res://export_presets.cfg', 'architectures/arm64-v8a') == 'true', 'ARM64 architecture enabled')
	check(_cfg_value('res://export_presets.cfg', 'architectures/armeabi-v7a') == 'false', '32-bit ARM stays off')
	check(_cfg_value('res://export_presets.cfg', 'screen/immersive_mode') == 'true', 'immersive landscape mode stays on')
	check(_cfg_value('res://export_presets.cfg', 'screen/edge_to_edge') == 'true', 'edge-to-edge stays on')
	# Godot only accepts the SDK overrides on a gradle build, and this project exports with the
	# prebuilt template: with gradle on, the export needs an android/build template the repo does not
	# carry and CI failed on it. So the export carries Godot's own defaults (minSdk 24, targetSdk 34
	# for 4.4.1), and the overrides have to stay empty or the export refuses to run at all.
	check(_cfg_value('res://export_presets.cfg', 'gradle_build/min_sdk') == '', 'min SDK override is off with the prebuilt template')
	check(_cfg_value('res://export_presets.cfg', 'gradle_build/target_sdk') == '', 'target SDK override is off with the prebuilt template')
	check(_cfg_value('res://export_presets.cfg', 'permissions/vibrate') == 'true', 'VIBRATE permission is declared for haptics')
	check(_cfg_value('res://export_presets.cfg', 'permissions/internet') == 'false', 'INTERNET permission stays off')
	check(int(ProjectSettings.get_setting('display/window/handheld/orientation')) == 0, 'handheld orientation is landscape')

	var low: Dictionary = Look.preset(0)
	var bal: Dictionary = Look.preset(1)
	var cin: Dictionary = Look.preset(2)
	check(int(low.rain_cap) < int(bal.rain_cap) and int(bal.rain_cap) < int(cin.rain_cap), 'quality presets step rain caps')
	check(not bool(low.shadows) and bool(bal.shadows) and bool(cin.shadows), 'shadows follow Low/Balanced/Cinematic')
	check(Look.shaders_ok(), 'GL Compatibility shaders still load for warmup')

	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	check(game.ui.mode == 'title', 'release build opens on the title screen')
	game.play(1)
	check(game.ui.mode in ['play', 'book'], 'slot 1 starts a playable session')
	game.ui.mode = 'play'
	game.s.inside = false
	game.s.deep = false
	game.s.zone = 0
	game.s.fx = 2
	game.s.low_fx = false
	game.quality()
	check(game.s.fx == 2 and game.land.sun.shadow_enabled, 'Cinematic keeps shadows')
	game.command('book')
	game.command('quality')
	check(game.s.fx == 1 and not game.s.low_fx, 'quality toggle reaches Balanced')
	game.command('quality')
	check(game.s.fx == 0 and game.s.low_fx and not game.land.sun.shadow_enabled, 'quality toggle reaches Low and drops shadows')
	game.command('quality')
	check(game.s.fx == 2, 'quality toggle returns to Cinematic')
	game.command('fps')
	check(int(game.s.fps_cap) == 30 and Engine.max_fps == 30, 'FPS toggle can cap at 30')
	game.command('fps')
	check(int(game.s.fps_cap) == 60 and Engine.max_fps == 60, 'FPS toggle restores 60')
	game.command('dynq')
	check(bool(game.s.dyn_quality), 'dynamic quality toggle turns on')
	game.command('dynq')
	check(not bool(game.s.dyn_quality), 'dynamic quality toggle turns off')

	game.ui.mode = 'play'
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(game.suspended, 'pause notification suspends the session')
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(not game.suspended and game.ui.mode == 'book', 'resume returns through the journal without leftover input')
	game.ui.mode = 'play'
	game.ui.book_tab = 'p4'
	game.ui.mode = 'book'
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.ui.book_tab == 'journal' and game.ui.mode == 'book', 'Android back leaves a nested journal tab first')
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.ui.mode == 'play', 'Android back from the journal returns to play')

	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.challenge = 1
	s.hp = 100.0
	s.p = Vector2(0, 2)
	check(s.SCHEMA == 3, 'save schema stays 3')
	Squad.order_attack(s)
	Squad.step(s, 0.2, true)
	check(String(s.squad.order) in ['attack', 'follow'], 'Phase 1 squad orders still step')
	s.ecology = W.EcoLifeMod.make()
	W.EcoLifeMod.step(s, s.ecology, 0.2, true)
	check(s.ecology is Dictionary, 'Phase 1 ecology still steps')
	check(Look.preset(1).pbr, 'Phase 2 balanced preset still enables PBR')
	s.expedition.banked.rare_chitin = 8
	s.expedition.banked.golden_nectar = 8
	s.expedition.banked.spider_silk = 8
	check(Mut.unlock(s, 'mandibles') and int(s.mutations.mandibles) == 1, 'Phase 3 mutation unlock spends banked loot')
	s.stocks = 20
	s.p = Vector2(20, 20)
	check(Exp.deploy_outpost(s) and s.expedition.outposts.size() == 1, 'Phase 3 outpost deploy succeeds away from the nest')
	check(Rooms.upgrade(s, 'fungus') and int(s.colony_rooms.fungus) == 1, 'Phase 3 fungus room upgrades')
	Rooms.step(s, 0.4, false)
	check(Rooms.valid(s.colony_rooms), 'Phase 3 colony rooms stay valid after a pulse')

	s.p = Bosses.MANTIS_HOME
	Bosses.step(s, 0.2, true)
	check(String(s.bosses.engaged) == 'mantis', 'Phase 4 mantis arena starts an encounter')
	Bosses.reset_encounter(s, 'retreat')
	check(String(s.bosses.engaged) == '', 'boss retreat reset clears engagement')
	s.p = Territory.home_of('forest_watch')
	s.squad.order = 'attack'
	for i in 8:
		Territory.on_squad_order(s)
	Territory.step(s, 0.2, true)
	check(Territory.valid(s.territory), 'Phase 4 territory stays valid after capture pressure')
	check(String(s.territory.sectors.forest_watch.owner) == 'player', 'forest_watch capture succeeds before the counter-raid check')
	s.territory.sectors.forest_watch.raid_t = 0.05
	s.p = Vector2(0, 18)
	Territory.step(s, 0.1, true)
	check(int(s.territory.raids) >= 1, 'counter-raid still resolves after leaving the sector')
	Wx.force_weather(s, 'rainstorm_flood')
	s.p = Wx.POOL
	Wx.step(s, 0.2, true)
	check(bool(s.world_events.raft), 'flood still forms the living ant raft')
	s.p = Vector2(0, 18)
	Wx.step(s, 0.2, true)
	check(not bool(s.world_events.raft), 'raft clears on dry ground')

	var snap: Dictionary = s.snapshot()
	check(snap.has('fps_cap') and snap.has('dyn_quality') and snap.has('bosses'), 'snapshot keeps schema 3 plus Phase 5 settings')
	var restored := W.new()
	restored.restore({'schema': 3})
	check(restored.SCHEMA == 3 and restored.fps_cap == 60 and restored.bosses is Dictionary, 'legacy schema 3 restore fills Phase 5 defaults')

	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('TOTAL fails=', failures)
	quit(1 if failures > 0 else 0)
