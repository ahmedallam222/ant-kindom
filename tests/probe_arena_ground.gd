extends SceneTree
# Test-only: which mesh and shader actually draws the arena floor. Not in CI.
const W = preload('res://src/World.gd')
const Bosses = preload('res://src/Bosses.gd')
var seen: int = 0
var hits: int = 0

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	await process_frame
	var q: Vector2 = Bosses.FROG_HOME
	var probe := Vector3(q.x, W.height(q) + 0.05, q.y)
	print('GROUND probe at %s' % str(probe))
	_walk(game, probe, 0)
	print('GROUND seen=%d hits=%d' % [seen, hits])
	quit(0)

func _walk(n: Node, probe: Vector3, depth: int) -> void:
	seen += 1
	if depth > 12 or seen > 40000:
		return
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null:
		var box: AABB = mi.global_transform * mi.get_aabb()
		if box.grow(0.02).has_point(probe):
			hits += 1
			var mat: Material = mi.material_override
			if mat == null and mi.mesh.get_surface_count() > 0:
				mat = mi.mesh.surface_get_material(0)
			var code := ''
			var path := ''
			if mat is ShaderMaterial:
				var sh: Shader = (mat as ShaderMaterial).shader
				path = String(sh.resource_path)
				code = sh.code.strip_edges().substr(0, 60).replace('\n', ' | ')
			print('GROUND hit #%d node=%s path=%s code=%s top=%.2f' % [
				hits, mi.name, path, code, box.end.y])
			var up: Node = mi
			for k in 5:
				up = up.get_parent()
				if up == null:
					break
				var sp := ''
				if up.get_script() != null:
					sp = String(up.get_script().resource_path)
				print('GROUND   up%d name=%s script=%s' % [k, up.name, sp])
	for c in n.get_children():
		_walk(c, probe, depth + 1)
