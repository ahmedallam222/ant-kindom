extends SceneTree
## Renders the near food patch so it can be looked at instead of assumed.
## Writes /tmp/look4/near_food.png, which the CI already uploads with the opening frame.
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	main.command('slot0')
	for i in 12: await process_frame
	# Stand a short walk from the patch and face it.
	main.s.p = Vector2(22.0, 11.0)
	main.s.inside = false
	main.s.zone = 0
	main.s.face = Vector2(0.0, -1.0)
	for i in 30: await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png('/tmp/look4/near_food.png')
	print("NEARSHOT saved")
	quit(0)
