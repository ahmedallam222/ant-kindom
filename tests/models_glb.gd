extends SceneTree
# V2.2 gate: every studio GLB imports, has triangles, and is instantiated by ModelLib / views.
const Models = preload('res://src/ModelLib.gd')
const Critter = preload('res://src/Critter.gd')
const W = preload('res://src/World.gd')
const ForestView = preload('res://src/ForestView.gd')
const MarshView = preload('res://src/MarshView.gd')
const CliffView = preload('res://src/CliffView.gd')
const DesertView = preload('res://src/DesertView.gd')
var fails := 0

func check(ok: bool, msg: String) -> void:
	print(('PASS' if ok else 'FAIL') + ' | ' + msg)
	if not ok:
		fails += 1

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var ids: Array = Models.ids()
	check(ids.size() >= 25, 'ModelLib lists the full studio pack (' + str(ids.size()) + ')')
	var pack_bytes := 0
	var missing := 0
	for id in ids:
		var path := Models.path_of(String(id))
		check(path != '' and FileAccess.file_exists(path), String(id) + ' glb exists on disk')
		if path == '' or not FileAccess.file_exists(path):
			missing += 1
			continue
		pack_bytes += FileAccess.get_file_as_bytes(path).size()
		check(ResourceLoader.exists(path), String(id) + ' is imported by Godot')
		var packed := Models.scene_of(String(id))
		check(packed != null, String(id) + ' loads as PackedScene')
		var inst: Node3D = Models.instantiate(String(id))
		root.add_child(inst)
		var tris := Models.triangle_count(inst)
		check(tris > 0, String(id) + ' has a non-zero triangle count (' + str(tris) + ')')
		check(not bool(inst.get_meta('model_fallback', true)), String(id) + ' instantiates the real glb, not the fallback sphere')
		inst.queue_free()
	check(missing == 0, 'no required glb is missing')
	check(pack_bytes > 0 and pack_bytes < 5_000_000, 'glb pack stays under 5 MB (' + str(pack_bytes) + ' bytes)')

	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	var fresh := W.new()
	fresh.inside = false
	fresh.deep = false
	fresh.zone = 0
	game.s = fresh
	game.ui.s = fresh
	game.ui.mode = 'play'
	if fresh.bosses is Dictionary:
		fresh.bosses.mantis.phase = 'idle'
	if fresh.ecosystem is Dictionary:
		for bug in fresh.ecosystem.bugs:
			if not bug is Dictionary:
				continue
			if String(bug.kind) == 'pill_bug':
				bug.state = 'idle'
			elif String(bug.kind) == 'snail':
				bug.state = 'crawl'
	game.update_scene(1.0 / 60.0)

	var hero: Critter = game.actors.hero
	var studio := hero.find_child('StudioMesh', true, false)
	check(studio != null, 'hero ant instantiates the studio glb')
	if studio != null:
		check(Models.triangle_count(studio) > 200, 'hero studio mesh has a readable triangle count')
	check(hero.find_child('Cargo', true, false) != null, 'hero cargo node stays available on the studio ant')

	check(game.landmark_view.find_child('Model_honey_jar', true, false) != null, 'honey jar landmark uses honey_jar.glb')
	check(game.landmark_view.find_child('Model_wristwatch', true, false) != null, 'wristwatch landmark uses wristwatch.glb')
	check(game.landmark_view.find_child('Model_bottle_cap', true, false) != null, 'bottle-cap arena uses bottle_cap.glb')
	check(game.landmark_view.find_child('Model_toy_blocks', true, false) != null, 'toy fortress uses toy_blocks.glb')
	check(game.living_view.find_child('Model_jumping_spider', true, false) != null, 'jumping spider uses jumping_spider.glb')
	check(game.living_view.find_child('Model_rhino_beetle', true, false) != null, 'rhino beetle uses rhino_beetle.glb')
	check(game.phase4_view.find_child('Model_boss_orchid_mantis', true, false) != null, 'orchid mantis boss uses boss_orchid_mantis.glb')
	check(game.phase4_view.find_child('Model_boss_pond_frog', true, false) != null, 'pond frog boss uses boss_pond_frog.glb')
	check(game.ecology_view.find_child('Model_wasp', true, false) != null, 'wasp uses wasp.glb')
	check(game.landmark_view.find_child('Model_acorn', true, false) != null, 'hero props include the sculpted acorn')
	check(game.phase4_view._mantis.scale.x > 2.0, 'orchid mantis keeps its studio scale after sync')
	check(game.living_view._spider.scale.x > 1.4, 'jumping spider keeps its studio scale after sync')
	var eco_snail: Node3D = game.ecosystem_view.find_child('Eco_snail_0', true, false) as Node3D
	check(eco_snail != null and eco_snail.is_visible_in_tree() and is_equal_approx(eco_snail.scale.x, 0.9), 'ecosystem snail keeps its studio scale after sync')
	var eco_pill: Node3D = game.ecosystem_view.find_child('Eco_pill_bug_0', true, false) as Node3D
	check(eco_pill != null and eco_pill.is_visible_in_tree() and is_equal_approx(eco_pill.scale.x, 0.85), 'ecosystem pill bug keeps its studio scale after sync')
	var queen := Critter.new()
	root.add_child(queen)
	queen.setup('queen')
	var crown_visible := false
	for mi in queen._queen_keep:
		if mi.visible:
			crown_visible = true
	check(crown_visible, 'queen keeps crown and wings over the studio mesh')
	queen.free()
	var forest := ForestView.new()
	root.add_child(forest)
	forest.build(null)
	check(forest.find_child('Model_mushroom_cluster', true, false) != null, 'forest mushrooms use mushroom_cluster.glb')
	forest.free()
	var marsh := MarshView.new()
	root.add_child(marsh)
	marsh.build(null)
	check(marsh.find_child('Model_snail', true, false) != null, 'marsh snail uses snail.glb')
	marsh.free()
	var cliff := CliffView.new()
	root.add_child(cliff)
	cliff.build(null)
	check(cliff.find_child('Model_twig_arch', true, false) != null, 'cliff props use twig_arch.glb')
	cliff.free()
	var desert := DesertView.new()
	root.add_child(desert)
	desert.build(null)
	check(desert.find_child('Model_mossy_rock', true, false) != null, 'desert rocks use mossy_rock.glb')
	desert.free()

	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('TOTAL fails=', fails)
	quit(1 if fails > 0 else 0)
