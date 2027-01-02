extends SceneTree
## The reeds carry one ring per worker, and the colony can hold more workers than it starts with.
## Ten rings covered the founders only, so the eleventh worker hatched into an out-of-bounds read
## every frame: no ring on screen and a script error in the log for the rest of the run.
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var rings: int = main.reeds.rings.size()
	var workers: int = main.s.workers.size()
	print("RINGS %d workers %d" % [rings, workers])
	var ok: bool = rings >= 14 and rings >= workers
	print("reeds_rings %s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
