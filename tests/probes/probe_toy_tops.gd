extends SceneTree
# Test-only: what the toy landmark's surface scan sees, and what it dresses. Not in CI.
#   xvfb-run -a godot --rendering-driver opengl3 --resolution 320x180 --path /workspace/repo4 \
#     --script res://tests/probes/probe_toy_tops.gd
const ModelLib = preload('res://src/ModelLib.gd')
const SurfaceScatter = preload('res://src/SurfaceScatter.gd')

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var toy: Node3D = ModelLib.instantiate('toy_blocks')
	root.add_child(toy)
	await process_frame
	var ss: Node3D = SurfaceScatter.new()
	root.add_child(ss)
	ss.scan(toy, Callable())
	print('SCAN cells=%d' % ss.cell_total())
	ss.build(0x7079, 1.0)
	print('SCAN pieces=%d' % ss.instance_total())
	var ys: Array = []
	for c in ss._cells.values():
		ys.append(snappedf(float(c), 0.01))
	ys.sort()
	var uniq: Array = []
	for y in ys:
		if uniq.is_empty() or absf(float(uniq[-1]) - float(y)) > 0.02:
			uniq.append(y)
	print('SCAN top planes: %s' % str(uniq))
	quit(0)
