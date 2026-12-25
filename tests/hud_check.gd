extends SceneTree
const W=preload('res://src/World.gd')
const A=preload('res://src/Atlas.gd')
var ui
var s
var fails:=0
func ok(c:bool,m:String)->void:
	if c: print('PASS | ',m)
	else:
		fails+=1
		print('FAIL | ',m)
func _initialize()->void:
	call_deferred('go')
func shot(n:String)->void:
	ui.queue_redraw()
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	if OS.get_environment('SHOTS')!='':
		root.get_texture().get_image().save_png(OS.get_environment('SHOTS')+'/'+n+'.png')
func touch(key:String)->void:
	var r:Rect2=ui.centers[key]
	var e:=InputEventScreenTouch.new()
	e.index=1
	e.pressed=true
	e.position=r.get_center()
	ui._input(e)
	e=InputEventScreenTouch.new()
	e.index=1
	e.pressed=false
	ui._input(e)
func go()->void:
	s=W.new()
	var bg:=ColorRect.new()
	bg.color=Color('4f7a5c')
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var Hud:GDScript=load('res://src/Hud.gd')
	ui=Hud.new()
	root.add_child(ui)
	ui.start(s)
	var cmds:Array=[]
	ui.command.connect(func(k:String)->void:cmds.append(k))
	for lang in ['ar','en']:
		s.lang=lang
		ui.mode='title'
		ui.slot_names=['ندى','']
		await shot('title_'+lang)
	ui.mode='play'
	s.inside=false
	s.known=[]
	s.atlas.visited={1:true,2:true}
	s.p=Vector2(0,5)
	s.stocks=3
	s.life.torch=1.0
	s.bosses.engaged='mantis'
	s.director.phase='telegraph'
	s.director.event='giant_step'
	s.world_events.warn='we_bird_warn'
	DisplayServer.window_set_size(Vector2i(2400,1080))
	root.size=Vector2(2400,1080)
	ui.size=Vector2(2400,1080)
	await shot('hud_overlap_after_hudfix')
	var outpost_hit: Rect2=ui.centers['outpost']
	var torch_hit: Rect2=ui.centers['torch']
	var boss_nm: Control=ui.labels['boss_nm']
	var boss_rect:=Rect2(boss_nm.position+Vector2(-15,2),Vector2(280,46))
	var dir_rect:=Rect2(ui.labels['dir_ev'].position,ui.labels['dir_ev'].size)
	var wx_rect:=Rect2(ui.labels['wx_warn'].position,ui.labels['wx_warn'].size)
	var wx_lbl:Label=ui.labels['wx_warn']
	var wx_text_w:=preload('res://assets/font.ttf').get_string_size(wx_lbl.text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	ok(wx_lbl.autowrap_mode!=TextServer.AUTOWRAP_OFF or wx_lbl.size.x>=wx_text_w,'wide HUD weather warning text is not clipped')
	var obj_rect:=Rect2(ui.labels['obj_pill'].position,ui.labels['obj_pill'].size)
	ok(not outpost_hit.intersects(torch_hit),'wide HUD outpost and torch hit rectangles must not intersect')
	ok(not dir_rect.intersects(boss_rect),'wide HUD director warning must not overlap boss bar')
	ok(not wx_rect.intersects(boss_rect),'wide HUD weather warning must not overlap boss bar')
	ok(not obj_rect.intersects(boss_rect),'wide HUD objective must not overlap boss bar')
	ok(not obj_rect.intersects(wx_rect),'wide HUD objective must not overlap weather warning')
	DisplayServer.window_set_size(Vector2i(1600,720))
	root.size=Vector2(1600,720)
	ui.size=Vector2(1600,720)
	await shot('hud_overlap_1600')
	outpost_hit=ui.centers['outpost']
	torch_hit=ui.centers['torch']
	boss_nm=ui.labels['boss_nm']
	boss_rect=Rect2(boss_nm.position+Vector2(-15,2),Vector2(280,46))
	dir_rect=Rect2(ui.labels['dir_ev'].position,ui.labels['dir_ev'].size)
	wx_rect=Rect2(ui.labels['wx_warn'].position,ui.labels['wx_warn'].size)
	obj_rect=Rect2(ui.labels['obj_pill'].position,ui.labels['obj_pill'].size)
	ok(not outpost_hit.intersects(torch_hit),'1600x720 HUD outpost and torch hit rectangles must not intersect')
	ok(not dir_rect.intersects(boss_rect),'1600x720 HUD director warning must not overlap boss bar')
	ok(not wx_rect.intersects(boss_rect),'1600x720 HUD weather warning must not overlap boss bar')
	ok(not obj_rect.intersects(boss_rect),'1600x720 HUD objective must not overlap boss bar')
	ok(not obj_rect.intersects(wx_rect),'1600x720 HUD objective must not overlap weather warning')
	DisplayServer.window_set_size(Vector2i(1280,720))
	root.size=Vector2(1280,720)
	ui.size=Vector2(1280,720)
	s.stocks=0
	s.life.torch=0.0
	s.bosses.engaged=''
	s.director.phase='idle'
	s.director.event=''
	s.world_events.warn=''
	s.say('arrive_6')
	for lang in ['ar','en']:
		s.lang=lang
		s.say('h_white')
		await shot('notice_long_'+lang)
	s.say('st_hit')
	s.zone=2
	await shot('notice_short')
	s.ttl=0
	s.p=Vector2(-5,0)
	await shot('goal_house')
	s.p=A.GATES[2][2][1]
	await shot('gate_yard')
	ok(ui.text(s.action())!=s.action(),'gate action has text '+s.action())
	s.zone=6
	s.p=Vector2(0,0)
	s.known=['h_white','h_pass']
	s.street.ends=['shared']
	s.atlas.ack=0
	s.lang='en'
	await shot('prime')
	ui.ending_ms-=1500
	await shot('ending1')
	ok(ui.pending_ending(),'pending ending')
	touch('ending_ok')
	ok(not ui.pending_ending() and s.atlas.ack==1,'ending dismissed by touch, ack=1')
	s.lang='ar'
	s.street.ends=['shared','refuge','secret']
	s.atlas.ack=2
	await shot('prime2')
	ui.ending_ms-=1500
	await shot('ending3_ar')
	ui.ending_ms-=20000
	await shot('after_timeout')
	ok(s.atlas.ack==3,'ending timed out, ack=3')
	ok(ui.guidance_key()=='','no goal after all roads')
	ui.mode='book'
	s.known=['h_white','y_can','st_pave','st_east','a_scout','arrive_2','h_pass']
	s.atlas.visited={1:true,2:true,3:true,5:true,6:true}
	s.atlas.seen={'6to_yard':true,'6to_lake':true,'2to_garden':true,'2to_yard':true,'1to_house':true,'1to_yard':true,'1to_street':true,'4to_house':true}
	s.atlas.tracks={2:{},5:{},6:{}}
	for i in range(-8,8): s.atlas.tracks[6][Vector2i(i,floori(sin(i*0.5)*3))]=true
	for i in range(-8,8): s.atlas.tracks[2][Vector2i(i,floori(cos(i*0.4)*4))]=true
	s.zone=6
	s.p=Vector2(4,-2)
	s.pin['z6']=Vector2(-10,5)
	s.lang='en'
	await shot('book_street_en')
	ok(ui.centers.has('replay'),'replay button when 3 roads')
	touch('replay')
	ok(s.street.ends.size()==3,'first tap only arms')
	await shot('book_street_armed')
	touch('replay')
	ok(s.street.ends.size()==0 and s.atlas.ack==0 and s.notice=='replay_on','second tap replays goals')
	await shot('book_street_after')
	s.street.ends=['refuge']
	s.lang='ar'
	s.zone=2
	s.p=Vector2(2,3)
	await shot('book_house_ar')
	touch('pin')
	ok(s.pin.has('z2') and s.pin['z2']==s.p,'pin stored on z2 layer')
	ok(s.pin.has('z6'),'pin z6 isolated')
	ok(not cmds.has('pin') and not cmds.has('replay'),'local keys not forwarded')
	s.zone=5
	await shot('book_yard_en')
	s.zone=0
	s.p=Vector2(20,5)
	s.lang='en'
	await shot('book_surface')
	s.inside=true
	await shot('book_nest')
	s.inside=false
	s.deep=true
	s.p=Vector2(-16,5)
	await shot('book_deep')
	s.deep=false
	touch('older')
	ok(cmds.has('older'),'journal paging forwarded')
	var miss:=[]
	var keys:Array=[]
	for z in A.NAMES: keys.append(A.NAMES[z])
	for z in A.GATES: for g in A.GATES[z]: keys.append(g[0])
	for i in range(1,7): keys.append('arrive_'+str(i))
	for k in ['a_channel','a_sound','a_scout','a_heal','a_all','a_trails','a_valve','a_bell','obj_white','obj_pass','obj_full','obj_trade','obj_posts','obj_cross','obj_feed','obj_root','obj_resin','obj_secret','st_discard','leaf','brood','end_shared','end_refuge','end_secret','z_surface']: keys.append(k)
	for k in keys:
		if not ui.words().has(k): miss.append(k)
	ok(miss.is_empty(),'all atlas keys translated '+str(miss))
	await check_book_overlaps()
	print('TOTAL fails=',fails)
	quit(1 if fails>0 else 0)

func button_overlaps() -> Array:
	var hits:Array=[]
	var keys:Array=ui.centers.keys()
	for i in keys.size():
		for j in range(i+1,keys.size()):
			var a:Rect2=ui.centers[keys[i]]
			var b:Rect2=ui.centers[keys[j]]
			if a.intersects(b):
				hits.append(str(keys[i])+'∩'+str(keys[j]))
	return hits

func check_book_overlaps() -> void:
	ui.mode='book'
	s.inside=false
	s.deep=false
	s.zone=0
	s.fx=2
	s.fps_cap=60
	for res in [Vector2i(1280,720), Vector2i(1080,2400)]:
		DisplayServer.window_set_size(res)
		root.size=res
		ui.size=Vector2(res)
		await process_frame
		for tab in ['journal','colony','p3','p4','campaign']:
			ui.book_tab=tab
			ui.queue_redraw()
			await process_frame
			await process_frame
			var hits:=button_overlaps()
			ok(hits.is_empty(),'book '+tab+' has zero button overlap at '+str(res.x)+'x'+str(res.y)+' '+str(hits))
			ok(ui.centers.has('back'),'book '+tab+' keeps Save & resume at '+str(res.x)+'x'+str(res.y))
