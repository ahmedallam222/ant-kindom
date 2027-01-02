extends SceneTree
# Test-only: does the ground dressing actually rebuild when the camera moves, and how much does each
# place get? Counts GroundScatter instances within 24 m of the garden and of the frog arena, before
# and after the camera travels there. Not in CI.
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
	print('DENS scatter=%s' % ('found' if sc != null else 'MISSING'))
	if sc == null:
		quit(1)
		return
	game.set_physics_process(false)
	# settle at the garden
	for i in 20:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	await process_frame
	await process_frame
	_report('garden')
	# travel to the arena and let the dressing's own _process see the new camera
	game.s.p = Bosses.FROG_HOME
	for i in 20:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	for i in 6:
		await process_frame
	_report('arena')
	quit(0)

func _report(tag: String) -> void:
	var cam: Camera3D = game.get('cam')
	var centre: Vector3 = sc.get('_centre')
	var places := {'garden': Vector2(0.0, 12.0), 'arena': Bosses.FROG_HOME}
	var c: Vector2 = places[tag]
	var n: int = 0
	for node in sc.get_children():
		var mmi := node as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null:
			continue
		for i in mmi.multimesh.instance_count:
			var p: Vector3 = mmi.multimesh.get_instance_transform(i).origin
			if Vector2(p.x - c.x, p.z - c.y).length() <= 24.0:
				n += 1
	print('DENS %s near24=%d total=%d cam=(%.1f,%.1f) centre=(%.1f,%.1f)' % [
		tag, n, sc.instance_total(), cam.global_position.x, cam.global_position.z,
		centre.x, centre.z])

func _find_scatter(n: Node) -> Node:
	if n.get_script() != null and String(n.get_script().resource_path).ends_with('GroundScatter.gd'):
		return n
	for c in n.get_children():
		var r: Node = _find_scatter(c)
		if r != null:
			return r
	return null
