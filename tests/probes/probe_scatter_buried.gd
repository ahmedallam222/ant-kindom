extends SceneTree
# Test-only: are the arena's dressing pieces actually above the ground it stands on? Compares each
# instance's height with the walk height at its own position. Not in CI.
const W = preload('res://src/World.gd')
const Bosses = preload('res://src/Bosses.gd')

var game: Node
var sc: Node

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	await process_frame
	sc = _find_scatter(game)
	game.set_physics_process(false)
	game.s.p = Bosses.FROG_HOME + Vector2(0.0, -4.0)
	for i in 25:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	for i in 6:
		await process_frame
	var c: Vector2 = Bosses.FROG_HOME
	var above: int = 0
	var buried: int = 0
	var near: int = 0
	for node in sc.get_children():
		var mmi := node as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null:
			continue
		for i in mmi.multimesh.instance_count:
			var p: Vector3 = mmi.multimesh.get_instance_transform(i).origin
			if Vector2(p.x - c.x, p.z - c.y).length() > 24.0:
				continue
			near += 1
			var g: float = W.height(Vector2(p.x, p.z))
			if p.y >= g - 0.35:
				above += 1
			else:
				buried += 1
	print('BURIED arena_near24=%d above=%d buried=%d' % [near, above, buried])
	quit(0)

func _find_scatter(n: Node) -> Node:
	if n.get_script() != null and String(n.get_script().resource_path).ends_with('GroundScatter.gd'):
		return n
	for c in n.get_children():
		var r: Node = _find_scatter(c)
		if r != null:
			return r
	return null
