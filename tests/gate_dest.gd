extends SceneTree
# A gate whose destination is not a real place used to drop the player in the garden with no message
# (zone = dest if dest in ROOMS else 0). Zone 1 is the garden under another name, and zones 3/4 are the
# lake and the cave: sub-areas of the garden's world reached by a flag, not rooms. Anything else is a
# gate to nowhere and must fail here, by name, before a player ever walks through it.
const Atlas = preload('res://src/Atlas.gd')
const W = preload('res://src/World.gd')

const KNOWN := [0, 1, 2, 3, 4, 5, 6]

func _initialize() -> void:
	var fails: Array = []
	var checked := 0
	var reached: Array = []
	for zone in Atlas.GATES:
		for g in Atlas.GATES[zone]:
			var k: String = g[0]
			var dest: int = g[2]
			checked += 1
			if not (dest in Atlas.ROOMS) and not (dest in KNOWN):
				fails.append('gate %s in zone %d leads to zone %d, which is not a place' % [k, zone, dest])
			if dest in Atlas.ROOMS and not (dest in reached):
				reached.append(dest)
	for room in Atlas.ROOMS:
		if not (room in reached):
			fails.append('room %d (%s) has no gate leading into it' % [room, str(Atlas.ROOMS[room])])
	print('gates checked: %d, rooms reached: %s' % [checked, str(reached)])
	if fails.size() > 0:
		for f in fails:
			print('FAIL: ', f)
		print('GATE_DEST FAIL (%d)' % fails.size())
		quit(1)
		return
	print('GATE_DEST OK')
	quit(0)
