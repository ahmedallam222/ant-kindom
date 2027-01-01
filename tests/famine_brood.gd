extends SceneTree
## Famine takes the brood, and the line says what was lost.
##
## Before this, an empty pantry only stopped the queen from laying: a clutch already in the nest
## hatched for free, so the pantry running out cost nothing the player had already earned. The loss
## is now real, recoverable, and said on the guidance line.
var fails := 0
func _ok(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else: fails += 1; print("FAIL: ", msg)

func _fresh() -> Node:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	return main

func _initialize() -> void:
	var main = await _fresh()
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	Engine.time_scale = 20.0
	s.inside = true; s.deep = false; s.zone = 0
	s.p = main.W.A.Nursery.QUEEN
	s.stocks = 6
	for i in 3: await process_frame
	_ok(String(s.action()) == 'n_lay', "the queen offers to lay with food in the pantry (got [%s])" % String(s.action()))
	s.interact()
	for i in 3: await process_frame
	_ok(String(s.atlas.nursery.stage) == 'egg', "a clutch is in the nest (stage=%s)" % String(s.atlas.nursery.stage))

	# 1. An empty pantry takes the clutch, and the line says which one.
	s.stocks = 0
	var t0 := float(s.seconds)
	var seen_key := ''
	var seen_text := ''
	while float(s.seconds) - t0 < 25.0:
		await process_frame
		if seen_key == '' and String(s.changed) != '':
			seen_key = String(main.ui.guidance_key())
			seen_text = String(main.ui.text(seen_key))
	_ok(String(s.atlas.nursery.stage) == 'idle', "the clutch died in the famine (stage=%s)" % String(s.atlas.nursery.stage))
	_ok(String(s.changed) == 'ch_lost_egg', "the change names what was lost (changed=[%s])" % String(s.changed))
	_ok(seen_key == 'ch_lost_egg', "the line said it when it happened (key=[%s])" % seen_key)
	print("LINE lost: [%s]" % seen_text)

	# 1b. The pantry emptying mid-cycle takes the clutch where it stands: the larva the player was
	# growing for is lost, and the line says larva, not egg.
	var main1b = await _fresh()
	for i in 8: await process_frame
	main1b.command('slot0')
	for i in 20: await process_frame
	var sb = main1b.s
	sb.inside = true; sb.deep = false; sb.zone = 0
	sb.p = main1b.W.A.Nursery.QUEEN
	sb.stocks = 6
	for i in 3: await process_frame
	sb.interact()
	sb.atlas.nursery.stage = 'larva'
	sb.atlas.nursery.left = 40.0
	sb.stocks = 0
	var seen_larva := ''
	var t1b := float(sb.seconds)
	while float(sb.seconds) - t1b < 25.0:
		await process_frame
		if seen_larva == '' and String(sb.changed) != '':
			seen_larva = String(main1b.ui.text(String(main1b.ui.guidance_key())))
	_ok(String(sb.atlas.nursery.stage) == 'idle', "a pantry emptied mid-cycle takes the larva (stage=%s)" % String(sb.atlas.nursery.stage))
	_ok(seen_larva != '' and seen_larva.contains("يرقة") or seen_larva.contains("larva"), "and the line names the larva ([%s])" % seen_larva)

	# 2. A fed pantry keeps the same clutch: the loss is the empty pantry, not the clock.
	var main2 = await _fresh()
	for i in 8: await process_frame
	main2.command('slot0')
	for i in 20: await process_frame
	var s2 = main2.s
	s2.inside = true; s2.deep = false; s2.zone = 0
	s2.p = main2.W.A.Nursery.QUEEN
	s2.stocks = 6
	for i in 3: await process_frame
	s2.interact()
	for i in 3: await process_frame
	s2.stocks = 6
	var t1 := float(s2.seconds)
	while float(s2.seconds) - t1 < 25.0:
		await process_frame
	_ok(String(s2.atlas.nursery.stage) != 'idle', "a fed pantry keeps the clutch (stage=%s)" % String(s2.atlas.nursery.stage))
	_ok(String(s2.changed) != 'ch_lost_egg', "and nothing is reported lost (changed=[%s])" % String(s2.changed))

	# 3. A worker hatching is news and takes the line.
	s2.atlas.nursery.stage = 'cocoon'
	s2.atlas.nursery.left = 0.2
	s2.stocks = 6
	var before := int(s2.atlas.nursery.born)
	for i in 6: await process_frame
	_ok(int(s2.atlas.nursery.born) == before + 1, "the cocoon hatched (%d -> %d)" % [before, int(s2.atlas.nursery.born)])
	_ok(String(s2.changed) == 'ch_worker', "a hatch takes the line (changed=[%s])" % String(s2.changed))
	print("LINE hatch: [%s]" % String(main2.ui.text(String(main2.ui.guidance_key()))))

	print("famine_brood: %d failed" % fails)
	quit(0 if fails == 0 else 1)
