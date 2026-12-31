extends SceneTree
## How long a food trip actually takes, from the world's own coordinates.
##
## The appetite curve is only half of the economy question: a ration every N seconds means nothing
## until you know what a ration costs the player in seconds. This prints the nearest harvest sites to
## HOME, the round trip at walking and running speed, and the seconds of travel per ration delivered.
##
## Run: godot --headless --path . --script tests/forage_trip.gd

const Forest = preload("res://src/Forest.gd")
const Cliff = preload("res://src/Cliff.gd")
const W = preload("res://src/World.gd")
const BiomeInteract = preload("res://src/BiomeInteract.gd")

func _initialize() -> void:
	var home: Vector2 = W.HOME
	# Only the sites that actually put rations in the pantry, with what each one is worth.
	var sites := []
	for s: Vector2 in Forest.FUNGI_SITES: sites.append(['fungi', s, 2])
	for s: Vector2 in Cliff.AMBER_SITES: sites.append(['amber', s, 2])
	sites.append(['near', BiomeInteract.NEAR_FOOD, 1])
	sites.sort_custom(func(a, b): return home.distance_to(a[1]) < home.distance_to(b[1]))
	print("HOME %s   WALK %.1f  RUN %.1f m/s" % [str(home), W.WALK, W.RUN])
	for i in mini(4, sites.size()):
		var d: float = home.distance_to(sites[i][1])
		var rations: int = sites[i][2]
		print("%-6s %s  %.1f m one way | round trip walk %.1f s run %.1f s | %d rations | %.1f s of running per ration"
			% [sites[i][0], str(sites[i][1]), d, d * 2.0 / W.WALK, d * 2.0 / W.RUN, rations, d * 2.0 / W.RUN / float(rations)])
	quit(0)
