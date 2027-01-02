extends 'res://tests/probes/captures.gd'
# Controlled frames of the real scene; the uninterrupted walking proof lives in border.gd.
const C=preload('res://src/Council.gd')
const E=preload('res://src/Envoy.gd')
func go()->void:
	if OS.get_environment('SHOTS').is_empty() or DisplayServer.get_name()=='headless':
		quit(2)
		return
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.ui.mode='play'
	game.preview=3.1
	var s:=W.new()
	s.game_seed=8814
	s.ant_name='ندى'
	s.inside=false
	s.lang='ar'
	s.p=E.FOLD+Vector2(-.6,1.65)
	s.seconds=30.0
	s.skip_spider=true
	game.s=s
	game.ui.s=s
	game.yaw=0.0
	game.pitch=.39
	var c:Dictionary=s.atlas.council
	var e:Dictionary=c.envoy
	for i in 300: s.tick(.05)
	s.ttl=0.0
	var before:=s.snapshot()
	await capture('01_visit')
	if before!=s.snapshot(): failed=true
	s.interact()
	for i in 65: s.tick(.05)
	s.p=E.location(e)+Vector2(1.9,1.4)
	game.yaw=-1.12
	game.ui.bearing=game.yaw
	await capture('02_silk')
	for i in 125:
		s.tick(.05,(E.location(e)-s.p).limit_length())
		if s.action()=='ev_ratify': break
	s.p=E.STONE+Vector2(.9,1.7)
	game.yaw=0.0
	game.ui.bearing=0.0
	s.lang='en'
	s.ant_name='Dew'
	await capture('03_treaty')
	if s.action()!='ev_ratify': failed=true
	s.interact()
	s.restore(before)
	s.cargo='crumb'
	s.interact()
	await capture('04_choice')
	s.interact()
	c=s.atlas.council
	e=c.envoy
	for i in 1450:
		s.tick(.05)
		if e.full: break
	if not e.full: failed=true
	await capture('05_rain')
	for i in 2400:
		s.tick(.05)
		if c.red.route=='leaf' and c.red.leg=='draw': break
	if c.red.route!='leaf' or c.red.leg!='draw': failed=true
	s.ttl=0.0
	s.lang='en'
	s.ant_name='Dew'
	await capture('06_collect')
	for i in 142: s.tick(.05)
	s.lang='ar'
	s.ant_name='ندى'
	s.low_fx=true
	await capture('07_return_low')
	game.ui.mode='book'
	await capture('08_map')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
