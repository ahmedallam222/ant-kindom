extends SceneTree
## What the first two minutes actually say and offer.
##
## The opening is the one place a player leaves: they quit before they know what they are. This does
## not judge the writing, it records the facts - which guidance key holds the line each second, what
## the notice says, and which prompt the world offers - so a change can be argued with numbers instead
## of taste. Prints only; never fails.
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 10: await process_frame
	var last_key := ''
	var seen := {}
	var t := 0.0
	for i in 900:
		await process_frame
		t += 1.0 / 60.0
		if i % 15 != 0: continue
		var s = main.s
		var k: String = String(main.ui.guidance_key()) if main.ui != null else ''
		var notice: String = String(main.ui.text(String(s.notice))) if main.ui != null else ''
		var act: String = String(s.action())
		var line := "t=%5.1f key=%-14s act=%-12s cargo=%-6s stocks=%-3d notice=%s" % [t, k, act, String(s.cargo), int(s.stocks), notice]
		print(line)
		if k != last_key:
			seen[k] = seen.get(k, 0) + 1
			last_key = k
	print("== distinct guidance keys seen: ", seen.keys())
	print("== worker count at end: ", (s_workers(main)))
	quit(0)

func s_workers(main) -> int:
	if main.s.workers is Array: return main.s.workers.size()
	return -1
