extends SceneTree
## Does the loss actually read on screen? The line is drawn by the HUD, so the only proof is a frame.
## Writes /tmp/look4/loss_line.png and prints the word the HUD resolves, so the frame can be checked
## against the string the game meant to show instead of against a guess.
const N=preload('res://src/Nursery.gd')

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	main.command('slot0')
	for i in 12: await process_frame
	# Out on a trip, so the loss is the expedition's and not a room's.
	main.s.inside=false
	main.s.deep=false
	main.s.zone=0
	main.s.p=Vector2(0,-40)
	for i in 10: await process_frame
	main.s.expedition['active']=true
	var before:int=main.s.workers.size()
	N.death(main.s)
	main.ui.queue_redraw()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img:Image = root.get_viewport().get_texture().get_image()
	var line:String = main.ui.text('ch_lost_worker')
	print('LOSS shot workers_before=%d after=%d lost=%d changed=%s line="%s" frame=%dx%d' % [before, main.s.workers.size(), int(main.s.atlas.nursery.lost), str(main.s.changed), line, img.get_width(), img.get_height()])
	img.save_png('/tmp/look4/loss_line.png')
	quit(0)
