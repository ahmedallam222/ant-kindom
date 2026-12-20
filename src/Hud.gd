extends Control
const W=preload('res://src/World.gd')
const Words=preload('res://content/Words.gd')
const F=preload('res://assets/font.ttf')
const CREAM:=Color('fff5d6')
const GOLD:=Color('ffcf69')
const DARK:=Color('0a211eee')
const INK:=Color('0b2421')
const JADE:=Color('9cf5ca')
signal command(id:String)
signal orbit(delta:Vector2)
var s:W
var mode:='title'
var bearing:=0.0
var page:=0
var slot_names:Array=[]
var centers:Dictionary={}
var fingers:Dictionary={}
var origin:=Vector2.ZERO
var stick:=Vector2.ZERO
var name_edit:=LineEdit.new()
var labels:Dictionary={}
var safe:=Vector2(40,24)
var zoom:=1.0
var display_touch:=true

func start(state:W) -> void:
	s=state
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction=Control.LAYOUT_DIRECTION_LTR
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(name_edit)
	name_edit.add_theme_font_override('font',F)
	name_edit.add_theme_font_size_override('font_size',25)
	name_edit.max_length=14
	name_edit.alignment=HORIZONTAL_ALIGNMENT_CENTER
	name_edit.placeholder_text='ندى  /  Dew'
	name_edit.clear_button_enabled=true
	name_edit.text_submitted.connect(func(_t:String)->void:name_edit.release_focus())
	name_edit.size=Vector2(310,51)
	name_edit.add_theme_stylebox_override('normal',panel(Color('29463d'),24))
	name_edit.add_theme_stylebox_override('focus',panel(Color('375748'),24))
	if OS.has_feature('android'):
		var r:=DisplayServer.get_display_safe_area()
		var screen:=DisplayServer.screen_get_size()
		var scale_factor:=720.0/maxf(1,screen.y)
		safe.x=maxf(42,maxf(r.position.x,screen.x-r.end.x)*scale_factor+15)
		safe.y=maxf(24,maxf(r.position.y,screen.y-r.end.y)*scale_factor+8)

func text(k:String) -> String:
	return Words.TXT.get(k,[k,k])[0 if s.lang=='ar' else 1]

func panel(c:Color,r:int) -> StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=c
	b.set_corner_radius_all(r)
	return b

func rect(pos:Vector2,wh:Vector2,c:Color,r:int=22) -> void:
	draw_style_box(panel(c,r),Rect2(pos-wh*0.5,wh))

func label(id:String,t:String,pos:Vector2,w:float,px:int=22,c:Color=CREAM) -> void:
	if not labels.has(id):
		var l:=Label.new()
		l.mouse_filter=Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_override('font',F)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		l.clip_text=true
		add_child(l)
		labels[id]=l
	var ui:Label=labels[id]
	ui.visible=true
	ui.text=t
	ui.text_direction=Control.TEXT_DIRECTION_AUTO
	ui.add_theme_font_size_override('font_size',px)
	ui.add_theme_color_override('font_color',c)
	ui.size=Vector2(w,px*2.0)
	ui.position=pos-ui.size*0.5

func hit(id:String,pt:Vector2,wh:Vector2) -> void:
	centers[id]=Rect2(pt-wh*0.5,wh)

func pill(id:String,t:String,pt:Vector2,w:float,active:bool=false) -> void:
	var wh:=Vector2(w,64)
	hit(id,pt,wh)
	rect(pt,wh,GOLD if active else Color('26483f'),30)
	label(id,t,pt,w-14,23,INK if active else CREAM)

func round_key(id:String,t:String,pt:Vector2,rad:float,active:bool=false) -> void:
	hit(id,pt,Vector2.ONE*(rad*2+4))
	var on:=active or fingers.values().has(id)
	draw_circle(pt,rad,GOLD if on else Color('092522c9'),true,-1,true)
	draw_arc(pt,rad-2,0,TAU,56,CREAM if on else Color('ffefbc99'),2,true)
	label(id,t,pt,2*rad-6,22 if rad>52 else 19,INK if on else CREAM)

func reset() -> void:
	stick=Vector2.ZERO
	fingers.clear()
	origin=Vector2.ZERO

func _input(e:InputEvent) -> void:
	if e is InputEventScreenTouch:
		if not e.pressed or e.canceled:
			if fingers.get(e.index)=='stick': stick=Vector2.ZERO
			fingers.erase(e.index)
			return
		for key:String in centers:
			if centers[key].has_point(e.position):
				fingers[e.index]=key
				command.emit(key)
				return
		if mode!='play': return
		if ((s.lefty and e.position.x>size.x*0.54) or (not s.lefty and e.position.x<size.x*0.46)) and not fingers.values().has('stick'):
			fingers[e.index]='stick'
			origin=e.position
		else: fingers[e.index]='orbit'
	elif e is InputEventScreenDrag:
		match fingers.get(e.index,''):
			'stick': stick=((e.position-origin)/76.0).limit_length()
			'orbit': orbit.emit(e.relative)
	elif e is InputEventKey and e.pressed and not e.echo and not name_edit.has_focus():
		match e.physical_keycode:
			KEY_E: command.emit('use')
			KEY_SPACE: command.emit('bite')
			KEY_Q: command.emit('sense')
			KEY_Z: command.emit('zoom')
			KEY_C: command.emit('sneak')
			KEY_F: command.emit('buddy')
			KEY_ESCAPE,KEY_M: command.emit('book')
			KEY_ENTER: command.emit('slot0' if mode=='title' else 'back')
			KEY_F6: command.emit('weather')
			KEY_F7: command.emit('advance')

func _draw() -> void:
	if not s: return
	centers.clear()
	for l:Label in labels.values(): l.visible=false
	name_edit.visible=mode=='title'
	var mid:=size*0.5
	var right:=size.x-safe.x
	var bottom:=size.y-safe.y
	if mode=='title':
		draw_rect(Rect2(Vector2.ZERO,size),Color('09221c33'))
		var center:=Vector2(safe.x+244,mid.y)
		rect(center,Vector2(482,596),Color('092320ec'),46)
		for i in 2: draw_line(center+Vector2(-143+i*183,-238),center+Vector2(-40+i*183,-238),Color('9abc83'),2,true)
		for j in 3: draw_circle(center+Vector2(0,-248+10*j),4.8 if j!=1 else 3.4,GOLD)
		label('title',text('title'),center+Vector2(0,-172),460,52,GOLD)
		label('sub',text('sub'),center+Vector2(0,-112),430,21,JADE)
		pill('ar','العربية',center+Vector2(-82,-41),150,s.lang=='ar')
		pill('en','English',center+Vector2(82,-41),150,s.lang=='en')
		name_edit.position=center+Vector2(-155,17)
		for i in slot_names.size():
			var slot:String=slot_names[i]
			var t:String=text('slot')+' '+str(i+1)+'   ·   '+(text('broken') if slot=='!' else (text('new') if slot=='' else text('resume')+'  '+slot))
			pill('slot'+str(i),t,center+Vector2(0,128+81*i),392,i==0)
		return
	if mode=='book':
		draw_rect(Rect2(Vector2.ZERO,size),Color('031414aa'))
		rect(mid,Vector2(1030,622),DARK,42)
		label('journal',text('journal')+'   /   '+s.ant_name,mid+Vector2(63,-255),424,27,GOLD)
		pill('mute',text('muted' if s.muted else 'sound'),mid+Vector2(397,-253),180)
		var map_center:=mid+Vector2(-264,-12)
		rect(map_center,Vector2(416,354),Color('21453c'))
		for i in range(-3,4):
			draw_line(map_center+Vector2(-207,i*50),map_center+Vector2(207,i*50),Color('ffffff13'))
			draw_line(map_center+Vector2(i*50,-176),map_center+Vector2(i*50,176),Color('ffffff13'))
		var color:=Color('67c5bd45')
		var anchor:=map_center if s.deep else map_center-Vector2(70,0)
		var unit:=7.25 if s.deep else 3.36
		var cells:Dictionary=s.den.mask if s.deep else s.surface_trail
		var cell_size:=2.0 if s.deep else 3.0
		for cell:Vector2i in cells:
			var q:Vector2=(Vector2(cell)+Vector2.ONE*0.5)*cell_size
			draw_circle(anchor+q*unit,unit*cell_size*0.81,color,true,-1,true)
		var landmarks:Dictionary={'home':W.HOME,'threads':W.WEB,'stem':W.STEM,'vista':W.RAMP_END,'found':W.CAP,'pond':W.POOL,'biscuit':W.COOKIE,'echo':W.CRYSTAL,'rivals':W.RED,'shore':W.L.DOCK,'island':W.L.CENTER,'north':W.L.ROOT,'sanctuary':W.L.REFUGE,'east':W.L.BANK,'lake_cave':W.D.LAKE}
		if s.deep:
			landmarks=W.D.SPOTS
			for r:Rect2 in W.D.SOLID:
				var near:=false
				for cell:Vector2i in cells:
					if r.grow(3.0).has_point(Vector2(cell)*2.0):
						near=true
						break
				if near: draw_rect(Rect2(anchor+r.position*unit,r.size*unit),Color('112d30'))
			if s.known.has('d_gate') and not s.den.opened: draw_line(anchor+Vector2(-13,-58),anchor+Vector2(13,-58),GOLD,5)
		elif s.known.has('lake'):
			var loc:=anchor+W.L.CENTER*unit
			draw_circle(loc,47,Color('26777d'))
			if s.known.has('island'): draw_circle(loc,15,Color('7b9d66'))
			if s.known.has('branch') or s.known.has('red_help'): draw_line(loc,loc+Vector2(49,0),GOLD,4)
			if s.known.has('north'): draw_line(loc,loc-Vector2(0,50),JADE,4)
		for k:String in landmarks:
			if k=='home' or s.known.has(k):
				var at:Vector2=anchor+landmarks[k]*unit
				if k in ['home','d_shaft','d_west','d_east','lake_cave','echo']:
					draw_circle(at,8,JADE)
					draw_circle(at,4,INK)
				else: draw_circle(at,5,GOLD)
		var player:=anchor+(W.HOME if s.inside else s.p)*unit
		draw_arc(player,11,0,TAU,36,Color.WHITE,3,true)
		draw_line(player,player+Vector2.UP.rotated(-bearing)*19,Color.WHITE,3,true)
		var layer:='cave' if s.deep else 'field'
		if s.pin.has(layer):
			var pos:Vector2=anchor+s.pin[layer]*unit
			draw_line(pos,pos+Vector2(0,-22),Color('ff928b'),4)
			draw_circle(pos+Vector2(0,-22),6,Color('ff928b'))
		if not s.inside: pill('pin',text('unpin' if s.pin.has(layer) else 'pin'),mid+Vector2(-395,-250),164)
		pill('hand',text('lefty' if s.lefty else 'righty'),mid+Vector2(-233,-250),137)
		label('mapkey',text('mask'),mid+Vector2(-264,187),440,19,JADE)
		var n:int=s.known.size()
		page=clampi(page,0,maxi(0,ceili(n/5.0)-1))
		var notes:Array=s.known.slice(maxi(0,n-5*(page+1)),n-5*page)
		notes.reverse()
		if notes.is_empty(): notes.append('empty')
		for i in notes.size():
			var t:=text(notes[i])
			var px:=mini(21,floori(20*520/maxf(1,F.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x)))
			label('log'+str(i),t,mid+Vector2(215,-109+48*i),543,maxi(14,px))
		if n>5:
			if page>0: pill('newer',text('next'),mid+Vector2(380,154),144)
			if n>5*(page+1): pill('older',text('prev'),mid+Vector2(80,154),144)
			label('pages',str(page+1)+' / '+str(ceili(n/5.0)),mid+Vector2(230,154),118,19,JADE)
		var info:=text('records')+'  ·  '+str(n)
		if not s.recap.is_empty(): info=str(snappedf(s.recap.seconds/60.0,.1))+' '+text('recap')+'    /    '+text('stock')+'  +'+str(s.recap.sugar)
		label('summary',info,mid+Vector2(216,-172),520,22,JADE)
		pill('menu',text('menu'),mid+Vector2(-385,246),175)
		pill('switch','English' if s.lang=='ar' else 'العربية',mid+Vector2(-189,246),178)
		pill('quality',text('light' if s.low_fx else 'detail'),mid+Vector2(19,246),205)
		pill('back',text('wait'),mid+Vector2(304,246),318,true)
		return
	var status:=safe+Vector2(142,36)
	rect(status,Vector2(283,74),Color('09221ecc'),28)
	label('hud',s.ant_name+'   /   '+text('deep' if s.deep else 'burrow' if s.inside else ('waters' if s.p.x>33 else ('rain' if s.rain() else 'garden'))),status+Vector2(0,-12),270,21)
	for i in 2:
		var start:=status+Vector2(-111+i*117,17)
		draw_line(start,start+Vector2(105,0),Color('ffffff43'),6,true)
		draw_line(start,start+Vector2(1.05*(s.energy if i else s.hp),0),JADE if i else GOLD,6,true)
	round_key('book',text('book'),Vector2(right-43,safe.y+44),42)
	if not s.inside:
		round_key('zoom','× '+str(snappedf(1.0/zoom,0.1)),Vector2(right-43,safe.y+142),38,zoom!=1)
		if s.deep:
			round_key('sneak',text('silent'),Vector2(safe.x+315 if s.lefty else right-315,bottom-125),45,s.den.sneak)
			var reason:=''
			if s.den.fixed and s.den.delivered>0 and s.at(s.den.runner,4.5):
				reason='ai_hold' if s.den.trip=='hold' else ('ai_supplier' if s.den.trip=='out' else ('ai_return' if s.den.parcel else 'ai_empty'))
			if s.at(s.den.nurse,4.2) and W.D.segment(s.p,s.den.nurse,s.den): reason='n_'+str(s.den.nurse_goal)
			if s.at(s.den.hunter,9) and W.D.acoustic(s.p):
				if s.den.phase in ['listen','chase']: reason='watch'
				if s.den.phase in ['warn','strike']: reason='attack'
				if s.den.phase=='recover': reason='resting'
			if reason!='':
				rect(Vector2(mid.x,bottom-60),Vector2(350,50),DARK)
				label('thinking',text(reason),Vector2(mid.x,bottom-60),336,20,Color('ff8c78') if reason=='attack' else JADE)
		var layer:='cave' if s.deep else 'field'
		if s.pin.has(layer):
			var origin_pin:=Vector2(mid.x,safe.y+114)
			var vec:Vector2=(s.pin[layer]-s.p).rotated(bearing)
			var forward:=vec.normalized()
			draw_circle(origin_pin,33,DARK)
			draw_line(origin_pin-forward*14,origin_pin+forward*15,Color('ff928b'),4,true)
			for a in [-0.6,0.6]: draw_line(origin_pin+forward*15,origin_pin+forward*15-forward.rotated(a)*13,Color('ff928b'),4,true)
		var word:=W.Buddy.prompt(s)
		if word!='': pill('buddy',text(word),Vector2(mid.x,bottom-153),262,true)
		var wi:=s.nearest_worker()
		if wi>=0:
			var wkr:Dictionary=s.workers[wi]
			var pos:=Vector2(mid.x,bottom-61)
			rect(pos,Vector2(418,79),Color('09221edb'),26)
			label('brain',text('worker')+' '+str(wi+1)+'    ·    '+text('ai_'+W.Brains.reason(wkr)),pos-Vector2(0,15),399,21,JADE)
			label('nature',text('bold' if wkr.get('c',1.0)<1.0 else 'careful'),pos+Vector2(0,16),397,17,CREAM)
	if s.ttl>0:
		var w:=minf(645,size.x-2*safe.x-590)
		var x:=mid.x+48
		rect(Vector2(x,safe.y+36),Vector2(w,61),Color('09221ed9'),27)
		label('notice',text(s.notice),Vector2(x,safe.y+36),w-12,20)
	if s.cargo!='' or s.inside:
		rect(status+Vector2(-42,69),Vector2(188,42),Color('09221eca'))
		label('cargo',text(s.cargo) if s.cargo!='' else text('stock')+'   '+str(s.stocks),status+Vector2(-42,69),183,20,GOLD)
	var base:=origin if fingers.values().has('stick') else Vector2(right-129 if s.lefty else safe.x+129,bottom-119)
	draw_circle(base,85,Color('0a231e66'),true,-1,true)
	draw_arc(base,84,0,TAU,64,Color('fffbee77'),2,true)
	draw_circle(base+stick*61,34,Color('ffefbbc4'),true,-1,true)
	var a:=s.action()
	round_key('use',text('look') if a=='look' else text(a),Vector2(safe.x+105 if s.lefty else right-105,bottom-112),64,a!='look' or s.sense)
	round_key('bite',text('bite'),Vector2(safe.x+229 if s.lefty else right-229,bottom-65),47)
	round_key('run',text('run'),Vector2(safe.x+217 if s.lefty else right-217,bottom-183),49)
	if a!='look': round_key('sense',text('look'),Vector2(safe.x+85 if s.lefty else right-85,bottom-244),49,s.sense)
