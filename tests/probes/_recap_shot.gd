extends SceneTree
## The absence recap line, photographed on a phone-width screen and on a wide one, in both languages.
##
## The line is built from words and numbers and can run long: on a 360 px screen it may wrap, clip or
## push the row apart, and none of that is visible from the source. Each shot prints the label's rect
## and draws a box around it, so a frame proves it contains the line being judged.
const RECAP := {'seconds': 2400.0, 'sugar': -58, 'born': 1, 'thief_taken': 9, 'thief_visits': 3, 'eaten': 49, 'empty': 4140.0}

## Sizes this harness is allowed to photograph. The game is landscape - neither project.godot nor the
## Android preset sets a handheld orientation, so it is Godot's default - and it lays the HUD out in a
## 1280x720 design space scaled with canvas_items. Three runs in a row photographed portrait windows
## the game never draws, and each verdict built on them was about a device that does not exist. A size
## outside this list is refused out loud rather than photographed.
const ALLOWED := [
	Vector2i(1280, 720),    # the design space itself
	Vector2i(1920, 1080),   # 16:9 phone in landscape
	Vector2i(2340, 1080),   # 19.5:9 phone in landscape
	Vector2i(2400, 1080),   # 20:9 phone in landscape
	Vector2i(2700, 1224),   # Honor 200 in landscape
]

func _allowed(w: int, h: int) -> bool:
	if w <= h:
		push_error('RECAP refused %dx%d: the game is landscape (no handheld orientation is set, design 1280x720), so a portrait window is not a device it runs on' % [w, h])
		return false
	for size in ALLOWED:
		if size.x == w and size.y == h: return true
	push_error('RECAP refused %dx%d: not a real device size in the allowlist %s' % [w, h, str(ALLOWED)])
	return false

func _shot(game, lang: String, w: int, h: int, name: String) -> void:
	if not _allowed(w, h):
		return
	game.s.lang = lang
	game.s.recap = RECAP.duplicate()
	# Open the journal the way a player opens it: the book button emits command('book'), which toggles
	# the mode (Main.gd:364). Setting ui.mode by hand tested a state the game never reaches - the first
	# version of this harness did that and photographed the nest instead of the page.
	# Open only when the book is closed. command('book') toggles (Main.gd:364), so calling it on every
	# shot closed the book again and half the frames photographed the game world instead of the line.
	if game.ui.mode != 'book': game.command('book')
	root.size = Vector2i(w, h)
	# Ask for a redraw after changing the language and the size. Nothing marks the HUD dirty on its own,
	# so every "English" shot came out in Arabic: the label kept the text it was drawn with, and the pair
	# of frames was the same picture twice.
	game.ui.queue_redraw()
	await process_frame
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var lb: Label = game.ui.labels.get('summary')
	var lb2: Label = game.ui.labels.get('summary2')
	if lb == null or not lb.is_visible_in_tree() or lb.text.strip_edges() == '':
		push_error('RECAP %s: the summary label is not on screen - the frame would not show the line it claims to judge' % name)
		img.save_png('/tmp/look4/NOTOPEN_recap_%s.png' % name)
		return
	var r: Rect2 = lb.get_global_rect()
	if lb2 != null and lb2.is_visible_in_tree() and lb2.text.strip_edges() != '':
		r = r.merge(lb2.get_global_rect())
	# The label rect is in design space; the image is in device pixels. Both are the same only when the
	# viewport is at its design size, so map the rect through the viewport's final transform first - the
	# first version drew the box in design space and it landed on the page-turn pill instead of the line.
	r = root.get_final_transform() * r
	print('RECAP %s frame=%dx%d viewport=%s label_rect=%s text=[%s] sub=[%s]' % [name, img.get_width(), img.get_height(), str(root.size), str(r), lb.text, lb2.text if lb2 != null else ''])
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
	# The game is landscape: project.godot has no display/window/handheld/orientation entry and the
	# Android preset sets no screen/orientation, so both are Godot's default - landscape - and the
	# design space is 1280x720. A portrait window therefore is not a device this game runs on, and the
	# earlier portrait shots were measuring a shape the game never draws. These are the real ones:
	# Honor 200 in landscape (2700x1224), the same panel in portrait to show what that would look like,
	# and the 720p baseline the HUD is designed against.
	await _shot(main, 'ar', 2700, 1224, 'ar_honor200')
	await _shot(main, 'en', 2700, 1224, 'en_honor200')
	await _shot(main, 'ar', 2340, 1080, 'ar_19x9')
	await _shot(main, 'en', 1920, 1080, 'en_16x9')
	print('RECAP done')
	quit(0)
