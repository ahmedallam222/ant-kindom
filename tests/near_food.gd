extends SceneTree
## The near food node: reachable from HOME, worth one ration, and on its own cooldown.
##
## Before this node existed every harvest site was 68 m or more from HOME, which is 24 s of running
## for two rations. This checks the short trip stays short, and that it cannot be farmed faster than
## its cooldown allows.
const B = preload("res://src/BiomeInteract.gd")
const Biomes = preload("res://src/BiomeRegistry.gd")
const W = preload("res://src/World.gd")

var fails := 0
func ok(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else:
		fails += 1
		print("FAIL: ", msg)

func _state(secs: float) -> Dictionary:
	return {"p": B.NEAR_FOOD, "seconds": secs, "challenge": 1, "inside": false, "deep": false, "zone": 0, "stocks": 5}

func _initialize() -> void:
	var d: float = W.HOME.distance_to(B.NEAR_FOOD)
	ok(d >= 25.0 and d <= 35.0, "the near node is %.1f m from HOME, inside the 25-35 m band" % d)
	ok(Biomes.biome_at(B.NEAR_FOOD) == 'garden', "it sits in the garden biome (%s)" % Biomes.biome_at(B.NEAR_FOOD))
	var st := _state(100.0)
	ok(B.action(st) == 'md_crumb', "standing on it offers the harvest (%s)" % B.action(st))
	var before := int(st.stocks)
	ok(B.act(st, 'md_crumb'), "the harvest runs")
	ok(int(st.stocks) == before + 1, "it is worth one ration (%d -> %d)" % [before, int(st.stocks)])
	ok(B.action(st) == '', "it is on cooldown straight after")
	st['seconds'] = 100.0 + B.NEAR_COOLDOWN + 1.0
	ok(B.action(st) == 'md_crumb', "and back after the cooldown")
	# Off the node, nothing is offered: the gate this opened for the garden must not offer a harvest
	# from anywhere in it.
	var far := _state(100.0)
	far['p'] = Vector2(-20.0, 10.0)
	ok(B.action(far) == '', "the rest of the garden offers nothing (%s)" % B.action(far))
	print("near_food: %d passed, %d failed" % [9 - fails, fails])
	quit(0)
