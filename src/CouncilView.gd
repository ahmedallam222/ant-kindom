extends Node3D
const Motion=preload('res://src/Motion.gd')
# 08 view only: reads atlas.council, never writes it. Spring, council stone, scent routes, ridge twig, signpost,
# clash scars, both colonies' honeydew piles and two three-ant caravans that walk their real route positions.
const C=preload('res://src/Council.gd')
const Critter=preload('res://src/Critter.gd')
const FONT=preload('res://assets/font.ttf')
var envoy:=preload('res://src/EnvoyView.gd').new()
var land:Variant
var drops:Array[MeshInstance3D]=[]
var scars:Array[Node3D]=[]
var piles:Dictionary={'black':[],'red':[]}
var ants:Dictionary={'black':[],'red':[]}
var beads:Dictionary={}
var ridge_dots:Array[MeshInstance3D]=[]
var open_dots:Array[MeshInstance3D]=[]
var twig:Node3D
var banner:MeshInstance3D
var banner_mats:Dictionary={}
var arrows:Dictionary={}
var ring:MeshInstance3D
var sign_label:Label3D
var aphids:Array[MeshInstance3D]=[]
var spring_root:Node3D
var red_flags:Array[MeshInstance3D]=[]

func build(p_land:Variant)->void:
	land=p_land
	add_child(envoy)
	envoy.build(land)
	spring_root=Node3D.new()
	add_child(spring_root)
	spring_root.position=land.xyz(C.SPRING)
	# Thistle with tended aphids and a bark cup of honeydew; one bead per drop of stock.
	land.cyl(spring_root,Vector3(0,.12,0),1.55,.24,'5b4127')
	land.cyl(spring_root,Vector3(0,.2,0),1.25,.06,'c98a2c',.18)
	var prev:=Vector3(0,.2,0)
	for j in 8:
		var f:=float(j+1)/8.0
		var end:=Vector3(.35*sin(f*2.3),.2+4.6*f,.25*cos(f*1.7)-.25)
		land.rod(spring_root,prev,end,.16-.1*f,'6d8a35')
		if j%2==1:
			for k in 3:
				var a:=TAU*k/3.0+j
				var spine:MeshInstance3D=land.orb(spring_root,end+Vector3(cos(a)*.34,0,sin(a)*.34),Vector3(.62,.07,.18),'8fae4b')
				spine.rotation=Vector3(0,-a,.5)
		prev=end
	land.orb(spring_root,prev+Vector3(0,.35,0),Vector3(.95,.8,.95),'a14fb0')
	for j in 14:
		var h:=.7+3.4*float(j)/14.0
		var a:=j*2.3
		var aphid:MeshInstance3D=land.orb(spring_root,Vector3(.33*sin(h*.5)+cos(a)*.19,h,sin(a)*.19-.2),Vector3(.2,.15,.26),'9ccf52' if j%3 else 'c4e46f',.05)
		aphids.append(aphid)
	for i in C.SAP_MAX:
		var a:=TAU*i/float(C.SAP_MAX)
		drops.append(land.orb(spring_root,Vector3(cos(a)*.7,.38,sin(a)*.7),Vector3(.42,.34,.42),'f2a531',.42))
	# Mouths: the trampled south yard both colonies use, the quiet north lip at the end of the ridge.
	var south:MeshInstance3D=land.orb(self,land.xyz(C.SOUTH,.01),Vector3(3.6,.03,3.0),'4a3826')
	south.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.orb(self,land.xyz(C.NORTH,.01),Vector3(1.8,.03,1.5),'51633a')
	for i in 8:
		var bit:=Node3D.new()
		add_child(bit)
		var a:=i*2.4
		bit.position=land.xyz(C.SOUTH+Vector2(cos(a),sin(a))*(.8+.17*i))
		land.orb(bit,Vector3(0,.02,0),Vector3(.55,.025,.4),'e09a2a',.25)
		var jaw:MeshInstance3D=land.orb(bit,Vector3(.18,.05,.06),Vector3(.32,.06,.08),'2a1a12')
		jaw.rotation.y=a
		scars.append(bit)
	# Council stone with colony marks, a banner showing the terms, and a bilingual ledger sign.
	var stone:=Node3D.new()
	add_child(stone)
	stone.position=land.xyz(C.STONE)
	land.orb(stone,Vector3(0,.45,0),Vector3(2.3,1.0,1.7),'8c867a')
	land.orb(stone,Vector3(-.45,.82,.55),Vector3(.5,.12,.3),'1f1a17')
	land.orb(stone,Vector3(.45,.82,.55),Vector3(.5,.12,.3),'b8372a')
	land.rod(stone,Vector3(.9,.2,0),Vector3(.9,2.6,0),.05,'6a5232')
	banner=land.orb(stone,Vector3(1.25,2.25,0),Vector3(.82,.62,.08),'efe7cf')
	for k:String in ['none','split','mended','feud']:
		var m:StandardMaterial3D=(banner.material_override as StandardMaterial3D).duplicate()
		m.albedo_color=Color({'none':'efe7cf','split':'f2c862','mended':'86e0b0','feud':'d23b2d'}[k])
		banner_mats[k]=m
	sign_label=Label3D.new()
	sign_label.font=FONT
	sign_label.font_size=42
	sign_label.pixel_size=.0062
	sign_label.outline_size=10
	sign_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign_label.position=Vector3(0,1.75,0)
	sign_label.modulate=Color('fff5d6')
	sign_label.outline_modulate=Color('1a120c')
	stone.add_child(sign_label)
	# Scent dots: amber for the direct route, jade for the ridge once opened, red for the rival trail.
	open_dots=dots(C.OPEN,'d8a144')
	ridge_dots=dots(C.RIDGE,'7fd6a4')
	dots(C.RED_WAY,'c0493a')
	# Fallen twig on the ridge gap; pushed aside in two steps.
	twig=Node3D.new()
	add_child(twig)
	twig.position=land.xyz(C.GAP)
	land.rod(twig,Vector3(-2.1,.25,-.4),Vector3(2.2,.32,.5),.19,'6b4a2c')
	land.rod(twig,Vector3(.6,.3,.1),Vector3(1.2,.9,-.7),.07,'6b4a2c')
	land.orb(twig,Vector3(1.25,.95,-.75),Vector3(.5,.06,.3),'89a23f')
	# Signpost by the nest: two boards, the lit one is the route the next caravan takes.
	var post:=Node3D.new()
	add_child(post)
	post.position=land.xyz(C.POST)
	land.rod(post,Vector3.ZERO,Vector3(0,1.7,0),.06,'735637')
	for k:String in ['open','ridge']:
		var dir:Vector2=C.POST.direction_to(C.OPEN[2] if k=='open' else C.RIDGE[3])
		var board:MeshInstance3D=land.orb(post,Vector3(dir.x*.45,1.45 if k=='open' else 1.1,dir.y*.45),Vector3(.95,.2,.08),'d8a144' if k=='open' else '7fd6a4',.0)
		board.rotation.y=atan2(-dir.y,dir.x)
		board.material_override=(board.material_override as StandardMaterial3D).duplicate()
		arrows[k]=board
	# Honeydew piles kept by each colony: the visible half of each ledger.
	for side:String in C.SIDES:
		var at:Vector2=(C.BLACK_HOME+Vector2(1.3,1.1)) if side=='black' else (C.RED_HOME+Vector2(1.2,-1.1))
		var base:Vector3=land.xyz(at)
		for i in C.STORE_MAX:
			var a:=i*2.1
			piles[side].append(land.orb(self,base+Vector3(cos(a)*.32*sqrt(i),.18+.2*floorf(i/4.0),sin(a)*.32*sqrt(i)),Vector3(.38,.33,.38),'f0a836',.32))
	for k in 3:
		red_flags.append(land.orb(self,land.xyz(C.SOUTH+Vector2(-1.2+1.2*k,1.4)),Vector3(.12,.9,.12),'b8372a'))
	# Caravans: a leader and two carriers each.
	for side:String in C.SIDES:
		for i in 3:
			var c:=Critter.new()
			add_child(c)
			c.setup('worker' if side=='black' else 'red')
			ants[side].append(c)
		beads[side]=land.orb(ants[side][0],Vector3(0,.42,-.7),Vector3(.42,.36,.42),'f2a531',.45)
	var torus:=TorusMesh.new()
	torus.inner_radius=.94
	torus.outer_radius=1.0
	torus.rings=32
	torus.ring_segments=6
	ring=land.piece(self,torus,Vector3.ZERO,Vector3.ONE,'81ca9b',.25)
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func dots(path:Array[Vector2],color:String)->Array[MeshInstance3D]:
	var out:Array[MeshInstance3D]=[]
	var total:=C.length(path)
	var u:=.8
	while u<total-.4:
		var d:MeshInstance3D=land.orb(self,land.xyz(C.point(path,u),.012),Vector3(.19,.032,.13),color,.04)
		d.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.append(d)
		u+=1.6
	return out

func sync(s:Variant,t:float,dt_in:float=1.0/60.0)->void:
	envoy.sync(s,t,dt_in)
	var c:Dictionary=s.atlas.council
	var reach:=24.0 if s.low_fx else 40.0
	spring_root.visible=s.at(C.SPRING,reach)
	for i in drops.size():
		drops[i].visible=spring_root.visible and i<int(c.sap)
		drops[i].position.y=.38+.03*sin(t*2.0+i)
	for i in aphids.size():
		aphids[i].visible=spring_root.visible
		aphids[i].rotation.y=.4*sin(t*.7+i)
	for i in scars.size(): scars[i].visible=i<int(c.scars) and s.at(C.SOUTH,reach)
	banner.material_override=banner_mats.get(c.terms,banner_mats.none)
	banner.rotation.y=.26*sin(t*1.3)
	sign_label.visible=s.at(C.STONE,3.8)
	if sign_label.visible: sign_label.text=C.ledger_line(c,s.lang=='ar')
	for d in ridge_dots: d.visible=int(c.ridge)>=2 and (s.sense or c.route=='ridge')
	for d in open_dots: d.visible=s.sense or c.route=='open'
	twig.rotation.y=[0.0,.45,1.25][int(c.ridge)]
	twig.position=land.xyz(C.GAP+[Vector2.ZERO,Vector2(.6,.2),Vector2(2.4,.9)][int(c.ridge)])
	for k:String in arrows:
		var m:StandardMaterial3D=arrows[k].material_override
		m.emission_enabled=true
		m.emission=m.albedo_color
		m.emission_energy_multiplier=.9 if c.route==k else 0.0
	for side:String in C.SIDES:
		var pile:Array=piles[side]
		var store:int=int(c.ledger[side].store)
		for i in pile.size(): (pile[i] as MeshInstance3D).visible=i<store
	var guarding:bool=c.red.route=='open' and c.terms=='feud' and c.red.leg in ['guard','draw','wait']
	for f in red_flags: f.visible=guarding and s.at(C.SOUTH,reach)
	ring.visible=false
	for side:String in C.SIDES:
		var v:Dictionary=c[side]
		var path:=C.way(side,v.route)
		var off:bool=v.leg=='off'
		var moving:bool=v.leg in ['out','back'] and not (v.escort and s.p.distance_to(C.pos(c,side))>C.ESCORT_R)
		var dir:=1.0 if v.leg=='out' else -1.0
		for i in 3:
			var a:Critter=ants[side][i]
			var u:float=float(v.u)-dir*i*.95
			var q:=C.point(path,clampf(u,0.0,C.length(path)))
			if v.leg in ['draw','wait','guard']:
				var ang:=i*2.1+(0.6 if side=='red' else 2.6)
				q=C.SOUTH.lerp(C.SPRING,.35)+Vector2(cos(ang),sin(ang))*(1.25 if v.leg=='guard' else .9) if not (side=='black' and v.route=='ridge') else C.NORTH+Vector2(cos(ang),sin(ang))*.8
				if v.route=='leaf': q=C.Envoy.FOLD+Vector2(cos(ang),sin(ang)*.55)*.95
			elif v.leg=='rest':
				q=path[0]+Vector2(cos(i*2.1),sin(i*2.1))*(.6*i)
			a.visible=not off and s.at(q,reach)
			if not a.visible: continue
			a.position=land.xyz(q)
			var face:Vector2=C.heading(path,u)*dir
			if v.leg in ['draw','wait','guard']: face=q.direction_to(C.SPRING if v.leg!='guard' else C.SOUTH+Vector2(-3,2))
			if v.route=='leaf' and v.leg=='draw': face=q.direction_to(C.Envoy.FOLD+Vector2(0,-1.25))
			if face.length_squared()>.0001: a.rotation.y=Motion.approach_angle(a.rotation.y,atan2(-face.x,-face.y),dt_in,0.15)
			a.pose(t+i*.37,1.4 if moving else (.5 if v.leg=='draw' else 0.0),false,.6 if v.leg=='guard' else 0.0)
		var bead:MeshInstance3D=beads[side]
		bead.visible=int(v.load)>0
		if bead.visible: bead.material_override=land.mat('52dcd8',.09) if v.route=='leaf' else land.mat('f2a531',.45)
		if side=='black' and v.escort and not off:
			ring.visible=true
			ring.position=land.xyz(C.pos(c,'black'),.03)
			var w:=1.1+.07*sin(t*4.0)
			ring.scale=Vector3(w,.45,w)
