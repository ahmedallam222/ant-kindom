extends SceneTree
## Renders the near food patch so it can be looked at instead of assumed.
## Writes /tmp/look4/NOTOPEN_near_food.png. The player is teleported to the patch, so this is not an
## opening frame and the name says so: a frame from here was once read as the opening.
##
## A frame saved under this name is not evidence by itself: the first two versions of this shot did
## not contain the node at all, and two people read pale pebbles in it as the crumbs. So the shot now
## proves what it shows: the node's screen position is printed, the run fails when that point is off
## screen, and a red box is drawn around the node in the saved image. Say the crumbs are visible only
## when you can point at them inside the box.
const NODE := Vector2(22.0, 4.0)
const BOX := Vector2i(90, 70)

func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	main.command('slot0')
	for i in 12: await process_frame
	# Stand a short walk from the patch and face it.
	main.s.p = NODE + Vector2(0.0, 7.0)
	main.s.inside = false
	main.s.zone = 0
	main.s.face = Vector2(0.0, -1.0)
	for i in 40: await process_frame
	# The gameplay camera on the surface keeps its own yaw and does not follow the player's facing, so
	# standing "in front" of the patch is not enough: the first attempt with the new proof failed with
	# the node at x=-304, off the left edge. Take the camera off the game loop and put it on the patch
	# instead, so the frame is composed around the thing being judged.
	main.set_process(false)
	# near_food_node is a plain Node3D at the origin whose children carry the world positions, so its
	# own global_position is (0,0,0): aiming at it framed the nest, not the patch. Aim at where the
	# crumbs actually are.
	var np := Vector3(NODE.x, main.ground_y(NODE) + 0.15, NODE.y)
	main.cam.global_position = np + Vector3(0.0, 2.1, 3.6)
	main.cam.look_at(np, Vector3.UP)
	main.cam.current = true
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var cam: Camera3D = main.cam
	if cam == null or main.land.near_food_node == null:
		push_error('NEARSHOT: no camera or no near food node')
		quit(1)
		return
	# The pile, not the node's origin: the crumbs sit a few centimetres above the ground point.
	var at: Vector2 = cam.unproject_position(np)
	var frame := Vector2i(img.get_width(), img.get_height())
	print('NEARSHOT node=%s screen=%s frame=%s' % [str(NODE), str(at.round()), str(frame)])
	if at.x < 0.0 or at.y < 0.0 or at.x >= float(frame.x) or at.y >= float(frame.y):
		push_error('NEARSHOT: the node is off screen at %s, this frame proves nothing' % str(at.round()))
		img.save_png('/tmp/look4/NOTOPEN_near_food.png')
		quit(1)
		return
	var r := Rect2i(int(at.x) - BOX.x / 2, int(at.y) - BOX.y / 2, BOX.x, BOX.y)
	var red := Color(1.0, 0.1, 0.1)
	img.fill_rect(Rect2i(r.position.x, r.position.y, r.size.x, 2), red)
	img.fill_rect(Rect2i(r.position.x, r.end.y - 2, r.size.x, 2), red)
	img.fill_rect(Rect2i(r.position.x, r.position.y, 2, r.size.y), red)
	img.fill_rect(Rect2i(r.end.x - 2, r.position.y, 2, r.size.y), red)
	img.save_png('/tmp/look4/NOTOPEN_near_food.png')
	print('NEARSHOT saved, box=%s (NOTOPEN: the player is teleported to the patch, this is not an opening frame)' % str(r))
	quit(0)
