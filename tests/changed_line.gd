extends SceneTree
## "What changed" takes the guidance line for a few seconds, says a result, and then gives it back.
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	var before := String(main.ui.guidance_key())
	s.changed = 'ch_worker'
	s.changed_until = float(s.seconds) + 4.0
	for i in 3: await process_frame
	var during := String(main.ui.guidance_key())
	print("CHANGED before=[%s] during=[%s] text=[%s]" % [before, during, String(main.ui.text(during))])
	s.changed_until = float(s.seconds) - 1.0
	for i in 3: await process_frame
	var after := String(main.ui.guidance_key())
	print("CHANGED after=[%s]" % after)
	var ok := during == 'ch_worker' and after != 'ch_worker' and before != 'ch_worker'
	print("CHANGED %s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
