extends SceneTree
var game: Node
func _initialize() -> void:
	call_deferred('go')
func _vis() -> String:
	var parts:Array=[]
	for k in game.ui.labels.keys():
		var l:Label=game.ui.labels[k]
		if l.visible and l.text.strip_edges()!='':
			parts.append('%s=%s' % [k, l.text.replace('\n',' | ')])
	return ' ; '.join(parts)
func go() -> void:
	var W = preload('res://src/World.gd')
	var s = W.new()
	s.fx = 1
	s.lang = 'ar'
	# Real new-game opening (Main.gd 208-214): notice 'open', 6 s, spawn by the door.
	s.p = W.NEST_SPAWN
	if OS.get_environment('LOWFX') != '':
		s.low_fx = true
		s.fx = 0
	if OS.get_environment('CARGO') != '': s.cargo = OS.get_environment('CARGO')
	if OS.get_environment('SURF') != '': s.inside=false
	if OS.get_environment('POSX') != '': s.p = Vector2(float(OS.get_environment('POSX')),float(OS.get_environment('POSZ')))
	for _k in OS.get_environment('KNOWN').split(','):
		if _k != '': s.known.append(_k)
	if OS.get_environment('SAYOPEN') != '':
		s.say('open')
		s.ttl = 6.0
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	# Main.gd:190 sets yaw=1.38 for a new game; the probe has to match or the camera is wrong.
	game.yaw = float(OS.get_environment('YAW')) if OS.get_environment('YAW') != '' else 1.38
	if OS.get_environment('REPARENT') != '':
		var w0:Node3D = game.land.web
		w0.reparent(game.land, true)
		print('REPARENTED to ', w0.get_parent().name)
	var drive := OS.get_environment('DRIVE') != ''
	var tgt := Vector2(float(OS.get_environment('TX')), float(OS.get_environment('TZ'))) if OS.get_environment('TX') != '' else Vector2.ZERO
	var marks := [0.5,2.0,4.0,6.0,8.0,10.0]
	if OS.get_environment('MARKS') != '':
		marks = []
		for s3 in OS.get_environment('MARKS').split(','): marks.append(float(s3))
	if OS.get_environment('POSLIST') != '':
		for pair in OS.get_environment('POSLIST').split(';'):
			var xy:Array=pair.split(',')
			game.s.p = Vector2(float(xy[0]),float(xy[1]))
			game.s.inside=false
			game.last_focus = Vector3.ONE*400.0
			for _i in 12:
				await process_frame
			RenderingServer.force_draw()
			var im2:Image = root.get_texture().get_image()
			im2.save_png('/tmp/look4/walk_%s_%s.png' % [xy[0],xy[1]])
			print('WALK p=%s vis=[%s]' % [pair, _vis()])
		print('DONE')
		quit(0)
		return
	var shots := 0
	for tgt_t in marks:
		var guard := 0
		while game.s.seconds < float(tgt_t) - 0.001 and guard < 4000:
			if drive:
				var d:Vector2 = tgt - game.s.p
				if d.length() > 0.05:
					game.ui.stick = d.normalized().rotated(game.yaw)
				else:
					game.ui.stick = Vector2.ZERO
			await process_frame
			guard += 1
		if drive: game.ui.stick = Vector2.ZERO
		await process_frame
		if OS.get_environment('NOTSHOT') != '':
			print('SHOT t=%.2f p=%s inside=%s notice=%s ttl=%.1f vis=[%s]' % [game.s.seconds, str(game.s.p), str(game.s.inside), str(game.s.notice), game.s.ttl, _vis()])
			continue
		if OS.get_environment('TGTMARK') != '':
			var t2:Vector2 = game.ui.objective_pos()
			var sp2:Vector2 = game.cam.unproject_position(Vector3(t2.x,0.2,t2.y))
			var lb:=Label.new()
			lb.text='T'
			lb.add_theme_font_size_override('font_size',40)
			lb.add_theme_color_override('font_color',Color('ff00ff'))
			lb.position=sp2-Vector2(14,26)
			game.ui.add_child(lb)
			print('TGTMARK obj=',str(t2),' screen=',str(sp2),' p=',str(game.s.p))
		RenderingServer.force_draw()
		var img:Image = root.get_texture().get_image()
		# A frame is only an opening frame if the player is where a new game puts them. The name says
		# so, because a picture of the garden was once read as the opening and cost two rounds.
		var opening:bool = game.s.inside and game.s.p.distance_to(W.NEST_SPAWN) < 0.01
		var tag:String = 'OPEN' if opening else 'NOTOPEN'
		img.save_png('/tmp/look4/f10_%s_%04.1f%s.png' % [tag, game.s.seconds, '_d' if drive else ''])
		print('FRAME %s p=%s inside=%s (opening spawn is %s)' % [tag, str(game.s.p), str(game.s.inside), str(W.NEST_SPAWN)])
		var _f:=FileAccess.open('/tmp/look4/f10.prog', FileAccess.READ_WRITE if FileAccess.file_exists('/tmp/look4/f10.prog') else FileAccess.WRITE)
		if _f: _f.seek_end(); _f.store_line('shot %.2f' % game.s.seconds); _f.flush(); _f.close()
		var wv:Node3D=game.land.web
		var ws:String='-'
		var nv:String='-'
		if wv: ws='%s visTree=%s parent=%s' % [str(game.cam.unproject_position(wv.global_position)), str(wv.is_visible_in_tree()), wv.get_parent().name]
		if game.actors.has('nova'): nv='%s visTree=%s' % [str(game.cam.unproject_position((game.actors['nova'] as Node3D).global_position)), str((game.actors['nova'] as Node3D).is_visible_in_tree())]
		print('SHOT t=%.2f p=%s inside=%s nova=%s notice=%s ttl=%.1f size=%dx%d vis=[%s]' % [game.s.seconds, str(game.s.p), str(game.s.inside), game.s.nova, str(game.s.notice), game.s.ttl, img.get_width(), img.get_height(), _vis()])
		print('WEBSCR ', ws, ' NOVASCR ', nv, ' scout=', str(game.s.scout), ' p=', str(game.s.p))
	if OS.get_environment('DUMP3D') != '':
		var st:Array=[game]
		while not st.is_empty():
			var n:Node=st.pop_back()
			if n is Label and not n.is_queued_for_deletion():
				print('L2D text=[',(n as Label).text,'] vis=',(n as Label).is_visible_in_tree(),' pos=',(n as Label).global_position)
			if n is Label3D:
				var l3:Label3D=n
				print('L3D text=[',l3.text,'] vis=',l3.is_visible_in_tree(),' pos=',l3.global_position)
			for c in n.get_children(): st.append(c)
	if OS.get_environment('QINFO') != '':
		var op:Vector2 = game.ui.objective_pos() if game.ui.has_method('objective_pos') else W.QuestMod.target_pos(game.s)
		print('QTARGET obj=', str(op), ' quest=', str(W.QuestMod.target_pos(game.s)), ' p=', str(game.s.p), ' dist=', op.distance_to(game.s.p), ' cargo=', str(game.s.cargo), ' od_done=', game.s.known.has('od_done'))
	if OS.get_environment('LOOSE') != '':
		for i in game.loose.size():
			var m:MeshInstance3D=game.loose[i]
			var it:Dictionary=game.s.items[i] if i<game.s.items.size() else {}
			print('LOOSE ',i,' kind=',str(it.get('kind','')),' at=',str(it.get('at','')),' inside=',str(it.get('inside','')),' vis=',m.visible,' gpos=',str(m.global_position))
	var boxes:Array=[]
	for k in game.ui.labels.keys():
		var l:Label=game.ui.labels[k]
		if l.visible and l.text.strip_edges()!='': boxes.append([k,Rect2(l.position,l.size)])
	for i in boxes.size():
		for j in range(i+1,boxes.size()):
			var it:Rect2=(boxes[i][1] as Rect2).intersection(boxes[j][1])
			if it.size.x>2 and it.size.y>2 and it.size.x*it.size.y>200:
				print('OVL ',boxes[i][0],' x ',boxes[j][0],' ',int(it.size.x),'x',int(it.size.y))
	print('OVL done ',boxes.size())
	print('DONE')
	quit(0)
