extends SceneTree
## The absence recap line, photographed on a phone-width screen and on a wide one, in both languages.
##
## The line is built from words and numbers and can run long: on a 360 px screen it may wrap, clip or
## push the row apart, and none of that is visible from the source. Each shot prints the label's rect
## and draws a box around it, so a frame proves it contains the line being judged.
const RECAP := {'seconds': 2400.0, 'sugar': -58, 'thief_taken': 9, 'thief_visits': 3, 'eaten': 49, 'empty': 4140.0}

func _shot(game, lang: String, w: int, h: int, name: String) -> void:
	game.s.lang = lang
	game.s.recap = RECAP.duplicate()
	# Open the journal the way a player opens it: the book button emits command('book'), which toggles
	# the mode (Main.gd:364). Setting ui.mode by hand tested a state the game never reaches - the first
	# version of this harness did that and photographed the nest instead of the page.
	game.command('book')
	root.size = Vector2i(w, h)
	await process_frame
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var lb: Label = game.ui.labels.get('summary')
	if lb == null:
		print('RECAP %s: no summary label' % name)
		img.save_png('/tmp/look4/NOTOPEN_recap_%s.png' % name)
		return
	var r: Rect2 = Rect2(lb.global_position, lb.size)
	print('RECAP %s frame=%dx%d label_rect=%s text=[%s]' % [name, img.get_width(), img.get_height(), str(r), lb.text])
	var red := Color(1.0, 0.1, 0.1)
	var x := int(maxf(0.0, r.position.x))
	var y := int(maxf(0.0, r.position.y))
	var ww := int(minf(float(img.get_width() - x), maxf(2.0, r.size.x)))
	var hh := int(minf(float(img.get_height() - y), maxf(2.0, r.size.y)))
	for i in 2:
		for px in range(x, x + ww):
			if px >= 0 and px < img.get_width():
				if y + i < img.get_height(): img.set_pixel(px, y + i, red)
				if y + hh - 1 - i >= 0 and y + hh - 1 - i < img.get_height(): img.set_pixel(px, y + hh - 1 - i, red)
		for py in range(y, y + hh):
			if py >= 0 and py < img.get_height():
				if x + i < img.get_width(): img.set_pixel(x + i, py, red)
				if x + ww - 1 - i >= 0 and x + ww - 1 - i < img.get_width(): img.set_pixel(x + ww - 1 - i, py, red)
	img.save_png('/tmp/look4/NOTOPEN_recap_%s.png' % name)

func _initialize() -> void:
	var main = load('res://Main.tscn').instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	await _shot(main, 'ar', 1280, 720, 'ar_wide')
	await _shot(main, 'en', 1280, 720, 'en_wide')
	# Phone sizes that exist: the project lays the HUD out in a 1280x720 design space and scales it
	# (stretch canvas_items), so a 360 px window shrinks the whole journal to 28% and nothing on it is
	# readable. A real handset is 720-1080 px wide, which scales to 0.56-0.84.
	await _shot(main, 'ar', 720, 1280, 'ar_phone')
	await _shot(main, 'en', 720, 1280, 'en_phone')
	await _shot(main, 'ar', 1080, 2400, 'ar_phone_hd')
	await _shot(main, 'en', 1080, 2400, 'en_phone_hd')
	print('RECAP done')
	quit(0)
