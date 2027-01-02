extends SceneTree
# Test-only: look at the toy landmark's block tops from a free camera, dressing on and off. This is
# a diagnostic view, not a gameplay frame: it answers "did the unit put pieces on the tops".
#   SHOTS=/dir xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#     --path /workspace/repo4 --script res://tests/probes/probe_toy_freecam.gd
const ModelLib = preload('res://src/ModelLib.gd')
const SurfaceScatter = preload('res://src/SurfaceScatter.gd')
const TOY := Vector3(-132.0, 1.95, -82.0)

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var shots: String = OS.get_environment('SHOTS')
	if shots.is_empty() or DisplayServer.get_name() == 'headless':
		quit(2)
		return
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.05, 0.07)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.95, 0.85)
	env.environment.ambient_light_energy = 1.0
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -40, 0)
	root.add_child(sun)
	var toy: Node3D = ModelLib.instantiate('toy_blocks')
	root.add_child(toy)
	toy.position = TOY
	var ss: Node3D = SurfaceScatter.new()
	root.add_child(ss)
	ss.scan(toy, Callable())
	ss.build(0x7079, 1.0)
	print('FREECAM cells=%d pieces=%d' % [ss.cell_total(), ss.instance_total()])
	var cam := Camera3D.new()
	cam.fov = 60.0
	root.add_child(cam)
	cam.global_position = TOY + Vector3(-3.0, 9.0, 9.0)
	cam.look_at(TOY + Vector3(0.0, 3.2, 0.0))
	cam.current = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join('free_on.png'))
	ss.visible = false
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join('free_off.png'))
	quit(0)
