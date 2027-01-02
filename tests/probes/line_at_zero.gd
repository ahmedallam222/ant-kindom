extends SceneTree
## What does the goal line say once the surface larder is empty?
## The supply is a decision, not a bug: 24 rations, gone in about five minutes, and the farm takes over. What
## must not happen is the line still asking for food that is not there. This prints the line at the moment
## the larder empties and at minutes 6, 8 and 12, with the text the HUD would draw.

func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	main.command('slot0')
	for i in 12: await process_frame
	var s = main.s
	s.inside=false
	s.deep=false
	s.zone=0
	# The larder is empty and the map is empty: nothing left to gather anywhere on the surface.
	for it in s.items:
		if it is Dictionary and not bool(it.get('inside',false)) and not bool(it.get('deep',false)): it['inside']=true
	s.remaining=0
	s.stocks=0
	s.known.append('od_done')
	s.known.append('od_queen_done')
	s.trips=3
	var zero_at:=-1.0
	var printed:={}
	var t:=0.0
	while t<720.0:
		s.tick(1.0/60.0)
		t+=1.0/60.0
		if zero_at<0.0 and int(s.remaining)==0:
			zero_at=t
			print('ZERO at %.1f s remaining=%d stocks=%d items=%d key=%s text="%s"' % [t, int(s.remaining), int(s.stocks), s.items.size(), main.ui.guidance_key(), main.ui.text(main.ui.guidance_key())])
		for m in [6.0,8.0,12.0]:
			if not printed.has(m) and t>=m*60.0:
				printed[m]=true
				print('M%.0f remaining=%d stocks=%d items=%d key=%s text="%s"' % [m, int(s.remaining), int(s.stocks), s.items.size(), main.ui.guidance_key(), main.ui.text(main.ui.guidance_key())])
	quit(0)
