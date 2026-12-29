extends Node3D
const Motion=preload('res://src/Motion.gd')
# Z6 street vista. build(v) with v=Land (helpers orb/rod/cyl/piece/batch/mat/rodmesh), sync(s,t) each frame.
# Everything is a child of this node. World-space XZ matches Street.gd; floor y=0, curb drops to y=-3.6.
const Street=preload('res://src/Street.gd')
const Critter=preload('res://src/Critter.gd')
const WR:=6.5
var v:Variant
var _box:=BoxMesh.new()
var _ball:=SphereMesh.new()
var bike_root:=Node3D.new()
var wheels:Array[Node3D]=[]
var ring_gear:Node3D
var bell:Node3D
var wave:MeshInstance3D
var neon_mats:Array[StandardMaterial3D]=[]
var ground_mat:StandardMaterial3D
var bird:=Node3D.new()
var wing_l:=Node3D.new()
var wing_r:=Node3D.new()
var bird_shadow:MeshInstance3D
var ants:Dictionary={}
var prev:Dictionary={}
var leaf_cover:=Node3D.new()
var mouth_open:=Node3D.new()
var seal:=Node3D.new()
var mound:=Node3D.new()
var groove:MeshInstance3D
var lane_trail:=Node3D.new()
var leaf_trail:=Node3D.new()
var line_trail:=Node3D.new()
var beacons:Array[Node3D]=[]
var gift:MeshInstance3D
var rain_node:=Node3D.new()
var leaf_pick:MeshInstance3D
var spin:=0.0
var bike_x:=0.0
var last:=-1.0
var wet:=false

func link(a:Vector3,b:Vector3,w:float) -> Transform3D:
	return Transform3D(Basis(Quaternion(Vector3.UP,a.direction_to(b)))*Basis.from_scale(Vector3(w,a.distance_to(b)*0.5,w)),(a+b)*0.5)

func tfm(p:Vector3,s:Vector3,r:Vector3=Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(r)*Basis.from_scale(s),p)

func box(parent:Node,p:Vector3,sz:Vector3,col:String,glow:float=0.0) -> MeshInstance3D:
	return v.piece(parent,_box,p,sz,col,glow)

func many(parent:Node,mesh:Mesh,xf:Array[Transform3D],cols:Array[Color],shadow:bool=false,ec:Color=Color.BLACK,en:float=0.0) -> GeometryInstance3D:
	v.batch(parent,mesh,xf,cols,ec,en)
	var mi:GeometryInstance3D=parent.get_child(parent.get_child_count()-1)
	if shadow: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi

func hash2(x:float,y:float) -> float:
	return fposmod(sin(x*12.9898+y*78.233)*43758.5453,1.0)

const PAVE_N:=128
var _pave:Image
var _pave_rows:=0
# One quarter of the paving texture per call, so the street can be prepared in short steps.
func _pave_part() -> void:
	var n:=PAVE_N
	if _pave==null: _pave=Image.create(n,n,true,Image.FORMAT_RGB8)
	var y1:=mini(_pave_rows+n/4,n)
	for y in range(_pave_rows,y1):
		for x in n:
			var g:float=0.62+0.10*hash2(x,y)-0.05+0.09*(hash2(floorf(x/9.0),floorf(y/9.0))-0.5)
			if hash2(x*3.1,y*1.7)>0.985: g*=0.55
			if hash2(x*1.3,y*2.9)>0.99: g*=1.3
			if x<2 or y<2: g=0.34+0.05*hash2(y,x)
			if absf((x-n*0.28)+y*0.22+sin(y*0.3)*2.0)<1.1: g*=0.5
			if absf((y-n*0.7)-x*0.12+sin(x*0.25)*2.0)<0.9 and x>n*0.4: g*=0.55
			_pave.set_pixel(x,y,Color(g,g*0.96,g*0.9))
	_pave_rows=y1

func pave_tex() -> ImageTexture:
	while _pave_rows<PAVE_N: _pave_part()
	_pave.generate_mipmaps()
	return ImageTexture.create_from_image(_pave)

func build(land:Variant) -> void:
	for step in build_steps(land): step.call()

# The same build as small steps, so Frontier can prepare the street over several frames while
# the ant walks up to its gate instead of freezing on the frame she goes through.
func build_steps(land:Variant) -> Array[Callable]:
	if _steps_taken: return []
	_steps_taken=true
	v=land
	var out:Array[Callable]=[_setup,_pave_part,_pave_part,_pave_part,_pave_part,ground,curb_road,skyline,fences,restaurant,tree,bike,litter,weeds,trails,markers,make_bird,atmosphere]
	for kind:Array in [['e0','guard'],['e1','guard'],['qn','queen'],['y0','worker'],['y1','worker'],['y2','worker'],['y3','worker'],['r0','red'],['r1','red'],['r2','red']]:
		out.append(ant.bind(kind[0],kind[1]))
	return out

var _steps_taken:=false
func _setup() -> void:
	_ball.radial_segments=8
	_ball.rings=4
	for part:Node in [bike_root,leaf_cover,mouth_open,seal,mound,lane_trail,leaf_trail,line_trail,bird,rain_node]: add_child(part)

func ground() -> void:
	ground_mat=StandardMaterial3D.new()
	ground_mat.albedo_texture=pave_tex()
	ground_mat.uv1_scale=Vector3(11,6.5,1)
	ground_mat.roughness=0.92
	var plane:=PlaneMesh.new()
	plane.size=Vector2(90,52)
	var mi:=MeshInstance3D.new()
	mi.mesh=plane
	mi.material_override=ground_mat
	mi.position=Vector3(0,0,14)
	add_child(mi)
	box(self,Vector3(3,0.02,-4.2),Vector3(13,0.02,2.5),'1b171255')
	box(self,Vector3(-6,0.02,5),Vector3(22,0.02,5.5),'33250f18')
	var tint:=v.cyl(self,Vector3(14.5,0.03,10.2),4.7,0.02,'0e220d55') as MeshInstance3D
	tint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	groove=box(self,Vector3(-0.25,0.03,-5.2),Vector3(6.5,0.02,1.0),'544b3f99')
	var xf:Array[Transform3D]=[]
	var cl:Array[Color]=[]
	for i in 260:
		var q:=Vector3(hash2(i,1.0)*46-23,0,hash2(i,2.0)*27.5-11.5)
		var r:float=0.07+hash2(i,3.0)*0.16
		xf.append(tfm(q,Vector3(r*1.5,r*0.6,r),Vector3(0,i,0)))
		cl.append(Color('8c8478').lerp(Color('d2c8b6'),hash2(i,4.0)))
	many(self,_ball,xf,cl)
	xf=[]
	cl=[]
	for i in 26:
		var a:=Vector3(hash2(i,5.0)*40-20,0.01,hash2(i,6.0)*24-10)
		var b:=a+Vector3(hash2(i,7.0)*5-2.5,0,hash2(i,8.0)*5-2.5)
		xf.append(link(a,b,0.07+hash2(i,9.0)*0.1))
		cl.append(Color('2b2620'))
	many(self,v.rodmesh(),xf,cl)

func curb_road() -> void:
	box(self,Vector3(0,-1.8,-12.1),Vector3(90,3.6,1.0),'b9b3a6')
	box(self,Vector3(0,-3.62,-27),Vector3(120,0.1,30),'303236')
	var xf:Array[Transform3D]=[]
	var cl:Array[Color]=[]
	for i in 24:
		xf.append(tfm(Vector3(-55+i*5.0,-3.55,-26),Vector3(2.6,0.04,0.35)))
		cl.append(Color('e9e1b8'))
	for i in 7:
		xf.append(tfm(Vector3(19.6+i*0.6,-1.4,-12.6),Vector3(0.14,2.0,0.1)))
		cl.append(Color('141414'))
	many(self,_box,xf,cl)
	var crack:=v.orb(self,Vector3(Street.GAP.x,0.5,-11.75),Vector3(0.95,0.85,0.5),'090806') as MeshInstance3D
	crack.name='Crack'

func skyline() -> void:
	var xf:Array[Transform3D]=[]
	var cl:Array[Color]=[]
	var wx:Array[Transform3D]=[]
	var wc:Array[Color]=[]
	for i in 15:
		var w:float=7.0+hash2(i,11.0)*9.0
		var h:float=16.0+hash2(i,12.0)*34.0
		var x:float=-66.0+i*9.6
		var z:float=-62.0-hash2(i,13.0)*10.0
		xf.append(tfm(Vector3(x,h*0.5-3.6,z),Vector3(w,h,8.0)))
		cl.append(Color('6e82a0').lerp(Color('c8d4e2'),hash2(i,14.0)*0.6))
		for k in 10:
			wx.append(tfm(Vector3(x+(hash2(i,k)-0.5)*w*0.8,hash2(k,i+20.0)*h-3.0,z+4.05),Vector3(0.9,1.2,0.1)))
			wc.append(Color('ffd890') if hash2(k,i)>0.35 else Color('9fd0ff'))
	many(self,_box,xf,cl)
	many(self,_box,wx,wc,false,Color('ffc870'),0.9)

func fences() -> void:
	var xf:Array[Transform3D]=[]
	var cl:Array[Color]=[]
	for i in 36:
		var x:float=-30+i*1.7
		if absf(x)<3.3: continue
		var h:float=8.0+hash2(i,31.0)*2.5
		xf.append(tfm(Vector3(x,h*0.5,16.6),Vector3(1.5,h,0.5)))
		cl.append(Color('6f7a5c').lerp(Color('9a9378'),hash2(i,32.0)))
	for i in 22:
		var z:float=-12+i*1.7
		if absf(z)<3.3: continue
		var h:float=7.0+hash2(i,33.0)*3.0
		xf.append(tfm(Vector3(-23.8,h*0.5,z),Vector3(0.5,h,1.5)))
		cl.append(Color('7b6a58').lerp(Color('a89880'),hash2(i,34.0)))
	many(self,_box,xf,cl,true)
	box(self,Vector3(0,3,17.6),Vector3(6.6,6,0.4),'0a0d0b')
	box(self,Vector3(-25.2,3,0),Vector3(0.4,6,6.6),'0a0d0b')
	box(self,Vector3(-12,0.9,16.4),Vector3(26,0.25,0.2),'5a5446')

func restaurant() -> void:
	box(self,Vector3(27,9,-3),Vector3(14,18,26),'d9c7a0')
	var wx:Array[Transform3D]=[]
	var wc:Array[Color]=[]
	for r in 4:
		for c in 4:
			var z:float=-12.0+c*3.5
			if r==0 and absf(z-0.2)<2.5: continue
			wx.append(tfm(Vector3(19.95,4.2+r*3.4,z),Vector3(0.1,1.9,2.4)))
			wc.append(Color('ffd48a') if (r+c)%3 else Color('ffb35c'))
	many(self,_box,wx,wc,false,Color('ffc070'),0.8)
	box(self,Vector3(20.0,1.8,0.2),Vector3(0.3,3.6,2.6),'2a1b12')
	v.orb(self,Vector3(19.75,1.8,0.2),Vector3(0.2,1.6,1.1),'ffd9a0',0.9)
	box(self,Vector3(19.3,0.12,0.2),Vector3(1.6,0.24,3.0),'8c8274')
	var ax:Array[Transform3D]=[]
	var ac:Array[Color]=[]
	for i in 14:
		ax.append(tfm(Vector3(18.4,4.9-0.03*i,-9.6+i*1.28),Vector3(2.6,0.14,1.2),Vector3(0,0,0.34)))
		ac.append(Color('c8342f') if i%2 else Color('f2ebdc'))
	many(self,_box,ax,ac,true)
	var pink:Array[Transform3D]=[]
	var cyan:Array[Transform3D]=[]
	var flick:Array[Transform3D]=[]
	var z0:float=-10.4
	var y0:float=8.0
	var glyphs:Array=[[[0,0,1,0],[1,0,1,1],[1,1,0,1],[0,1,0,0]],[[0,0,0,1],[0,1,1,1],[1,1,1,0.5],[1,0.5,0,0.5]],[[0,0,0,1],[0,1,1,1],[0,0.5,0.8,0.5],[0,0,1,0]],[[0,0,0,1],[0,1,1,0],[1,0,1,1]]]
	for gi in 4:
		var target:Array[Transform3D]=flick if gi==3 else pink
		for sg:Array in glyphs[gi]:
			var a:=Vector3(19.65,y0+float(sg[1])*2.4,z0+1.4+gi*2.2+float(sg[0])*1.4)
			var b:=Vector3(19.65,y0+float(sg[3])*2.4,z0+1.4+gi*2.2+float(sg[2])*1.4)
			target.append(link(a,b,0.16))
	var frame:=[[0,-0.6,10.6,-0.6],[10.6,-0.6,10.6,3.4],[10.6,3.4,0,3.4],[0,3.4,0,-0.6]]
	for sg:Array in frame: cyan.append(link(Vector3(19.65,y0+float(sg[1]),z0+float(sg[0])),Vector3(19.65,y0+float(sg[3]),z0+float(sg[2])),0.13))
	for i in 12:
		var a:=TAU*i/12.0
		var b:=TAU*(i+1)/12.0
		cyan.append(link(Vector3(19.65,5.4+cos(a)*1.0,z0+13.0+sin(a)*1.3),Vector3(19.65,5.4+cos(b)*1.0,z0+13.0+sin(b)*1.3),0.12))
	var cols:Dictionary={'pink':[pink,Color('ff3fa4'),2.2],'cyan':[cyan,Color('3fe8ff'),1.8],'flick':[flick,Color('ff6bd0'),2.4]}
	for k:String in cols:
		var info:Array=cols[k]
		var xs:Array[Transform3D]=info[0]
		var cs:Array[Color]=[]
		for i in xs.size(): cs.append(info[1])
		var mi:=many(self,v.rodmesh(),xs,cs,false,info[1],info[2])
		neon_mats.append(mi.material_override as StandardMaterial3D)
	for spec:Array in [[Vector3(18.0,9.5,-6.5),Color('ff3fa4'),1.7,16.0],[Vector3(18.0,5.0,3.0),Color('3fe8ff'),1.1,13.0]]:
		var l:=OmniLight3D.new()
		l.position=spec[0]
		l.light_color=spec[1]
		l.light_energy=spec[2]
		l.omni_range=spec[3]
		add_child(l)
	box(self,Vector3(16.5,0.04,-6.0),Vector3(5,0.01,9),'ff3fa428',0.35)
	var board:=box(self,Vector3(18.6,1.4,-4.2),Vector3(0.15,2.6,1.8),'1d1f1c')
	board.rotation.y=0.2

func tree() -> void:
	var t:Vector2=Street.TREE
	v.cyl(self,Vector3(t.x,10,t.y),1.0,20.0,'5a4129')
	var xf:Array[Transform3D]=[]
	var cl:Array[Color]=[]
	for i in 26:
		var a:float=i*2.4
		var r:float=1.0+hash2(i,41.0)*7.0
		xf.append(tfm(Vector3(t.x+cos(a)*r,15.5+hash2(i,42.0)*7.0,t.y+sin(a)*r),Vector3(5.5,2.4,4.6),Vector3(0,a,0.2)))
		cl.append(Color('3d7a34').lerp(Color('9bc04a'),hash2(i,43.0)))
	many(self,_ball,xf,cl,true)
	v.cyl(self,Vector3(t.x,0.1,t.y),3.0,0.2,'3a2a1c')
	for i in 14:
		var a:=TAU*i/14.0
		var s2:=Vector3(t.x+cos(a)*3.2,0.45,t.y+sin(a)*3.2)
		box(self,s2,Vector3(1.4,0.9,0.4),'2a2e30').rotation.y=-a
	var d:Vector2=Street.REF
	v.orb(self,Vector3(d.x,0.28,d.y),Vector3(2.6,0.9,2.2),'3b2a1d')
	v.orb(self,Vector3(d.x-0.3,0.52,d.y),Vector3(1.0,0.5,0.9),'5de0b8',0.5)
	leaf_pick=v.orb(self,Vector3(Street.LEAF.x,0.28,Street.LEAF.y),Vector3(2.6,0.14,1.5),'5da23a',0.2)
	v.rod(self,Vector3(Street.LEAF.x-1.2,0.38,Street.LEAF.y),Vector3(Street.LEAF.x+1.2,0.38,Street.LEAF.y),0.04,'d7e8a0')
	var lc:=v.orb(leaf_cover,Vector3(Street.SHADE_AT.x,1.1,Street.SHADE_AT.y),Vector3(5.4,0.14,3.4),'4f9a34') as MeshInstance3D
	lc.rotation.z=0.06
	v.cyl(leaf_cover,Vector3(Street.SHADE_AT.x,0.03,Street.SHADE_AT.y),2.8,0.02,'0a14084c')
	for i in 4: v.rod(leaf_cover,Vector3(Street.SHADE_AT.x+(i-1.5)*1.3,0,Street.SHADE_AT.y),Vector3(Street.SHADE_AT.x+(i-1.5)*1.3,1.1,Street.SHADE_AT.y),0.07,'8f7a4a')

func wheel_at(local:Vector3) -> Node3D:
	var piv:=Node3D.new()
	piv.position=local
	bike_root.add_child(piv)
	var tire:=TorusMesh.new()
	tire.inner_radius=WR-0.9
	tire.outer_radius=WR
	tire.rings=36
	tire.ring_segments=10
	var tm:=MeshInstance3D.new()
	tm.mesh=tire
	tm.material_override=v.mat('15171a')
	tm.rotation.x=PI*0.5
	piv.add_child(tm)
	var rim:=TorusMesh.new()
	rim.inner_radius=WR-1.2
	rim.outer_radius=WR-0.85
	rim.rings=36
	rim.ring_segments=6
	var rm:=MeshInstance3D.new()
	rm.mesh=rim
	rm.material_override=v.mat('c5ccd2')
	rm.rotation.x=PI*0.5
	piv.add_child(rm)
	var xf:Array[Transform3D]=[]
	var cl:Array[Color]=[]
	for i in 36:
		var a:float=TAU*i/36.0
		var b:float=a+(0.42 if i%2 else -0.42)
		var z:float=0.3 if i%2 else -0.3
		xf.append(link(Vector3(cos(b)*0.55,sin(b)*0.55,z),Vector3(cos(a)*(WR-1.15),sin(a)*(WR-1.15),0),0.07))
		cl.append(Color('d6dde3'))
	many(piv,v.rodmesh(),xf,cl,true)
	var hub:=v.cyl(piv,Vector3.ZERO,0.6,1.1,'9aa3aa') as MeshInstance3D
	hub.rotation.x=PI*0.5
	v.orb(piv,Vector3(WR-0.9,0,0.2),Vector3(0.35,0.35,0.2),'ffb02e',1.0)
	for k in 3: v.orb(piv,Vector3(cos(k*2.09)*3.2,sin(k*2.09)*3.2,0.35),Vector3(0.36,0.2,0.1),'ff7a1a',0.8)
	wheels.append(piv)
	return piv

func bike() -> void:
	bike_root.position=Vector3(Street.WHEEL.x,0,Street.WHEEL.y)
	wheel_at(Vector3(0,WR,0))
	wheel_at(Vector3(-14,WR,0))
	var hubf:=Vector3(0,WR,0)
	var hubr:=Vector3(-14,WR,0)
	var bb:=Vector3(-7,3.3,0)
	var ht:=Vector3(-1.0,12.8,0)
	var st:=Vector3(-10.5,13.0,0)
	var tubes:Array=[[bb,ht,0.5],[bb,st,0.42],[ht,st,0.42],[bb,hubr,0.3],[st,hubr,0.3],[hubf+Vector3(0,0,0.55),ht+Vector3(0,0,0.3),0.3],[hubf+Vector3(0,0,-0.55),ht+Vector3(0,0,-0.3),0.3],[ht,ht+Vector3(-0.3,1.5,0),0.3],[ht+Vector3(-0.3,1.5,-2.0),ht+Vector3(-0.3,1.5,2.0),0.22]]
	for tb:Array in tubes: v.rod(bike_root,tb[0],tb[1],float(tb[2])*0.5,'b3222a' if float(tb[2])>0.35 else 'b0b6bb')
	box(bike_root,st+Vector3(0.2,0.45,0),Vector3(2.2,0.4,0.9),'1c1c1e')
	ring_gear=Node3D.new()
	ring_gear.position=bb+Vector3(0,0,0.6)
	bike_root.add_child(ring_gear)
	var gear:=TorusMesh.new()
	gear.inner_radius=1.2
	gear.outer_radius=1.7
	gear.rings=20
	gear.ring_segments=5
	var gm:=MeshInstance3D.new()
	gm.mesh=gear
	gm.material_override=v.mat('7d858b')
	gm.rotation.x=PI*0.5
	ring_gear.add_child(gm)
	v.rod(ring_gear,Vector3(0,-2.1,0.5),Vector3(0,2.1,0.5),0.14,'9aa0a5')
	box(ring_gear,Vector3(0,-2.1,0.7),Vector3(0.9,0.2,0.5),'222222')
	v.rod(bike_root,bb+Vector3(0,1.7,0.6),hubr+Vector3(0,0.5,0.6),0.06,'2a2a2a')
	v.rod(bike_root,bb+Vector3(0,-1.7,0.6),hubr+Vector3(0,-0.5,0.6),0.06,'2a2a2a')
	bell=Node3D.new()
	bell.position=ht+Vector3(-0.3,1.9,1.6)
	bike_root.add_child(bell)
	v.orb(bell,Vector3.ZERO,Vector3(1.3,0.95,1.3),'cfd6da',0.25)
	v.orb(bell,Vector3(0,-0.45,0),Vector3(0.25,0.25,0.25),'ffd87a',0.8)
	var base:=Vector3(Street.BELL0.x-Street.WHEEL.x,0.15,Street.BELL0.y-Street.WHEEL.y)
	var p0:=bell.position+Vector3(0,-0.4,0)
	var prev_p:=p0
	for i in 9:
		var f:float=float(i+1)/9.0
		var pt:=p0.lerp(base,f)+Vector3(0,-sin(f*PI)*1.2*(1.0-f),0)
		v.rod(bike_root,prev_p,pt,0.045,'101010')
		prev_p=pt
	v.orb(bike_root,base,Vector3(0.7,0.2,0.7),'ffd87a',0.7)
	wave=v.orb(bike_root,bell.position,Vector3(1,0.05,1),'ffe9a066',0.6)
	wave.visible=false

func litter() -> void:
	var cap:=v.cyl(self,Vector3(-9,0.16,8.4),1.5,0.32,'c0392b') as MeshInstance3D
	cap.name='Cap'
	for i in 20:
		var a:=TAU*i/20.0
		box(self,Vector3(-9+cos(a)*1.5,0.2,8.4+sin(a)*1.5),Vector3(0.16,0.4,0.3),'e8e0d0').rotation.y=-a
	v.cyl(self,Vector3(-11,0.45,11.2),0.5,0.9,'b8c2c8')
	for pos:Vector3 in [Vector3(-3,0.1,13),Vector3(8,0.1,13.6),Vector3(15,0.1,-8.8)]: v.orb(self,pos,Vector3(1.0,0.2,0.7),'e0d070')
	v.cyl(self,Vector3(Street.LAMP.x,5.2,Street.LAMP.y),0.3,10.4,'3a3d40')
	v.orb(self,Vector3(Street.LAMP.x,10.3,Street.LAMP.y),Vector3(1.4,0.6,1.4),'ffe8b0',0.6)
	v.cyl(self,Vector3(Street.POST2.x,4.7,Street.POST2.y),0.3,9.4,'474b4e')
	box(self,Vector3(Street.POST2.x,9.5,Street.POST2.y),Vector3(1.6,0.3,0.5),'3a5aa0')
	v.cyl(self,Vector3(-13,0.5,9.5),0.9,1.0,'7d5a3a')
	for i in 6: v.rod(self,Vector3(-13+(i-2.5)*0.25,1.0,9.5),Vector3(-13+(i-2.5)*0.4,1.8+hash2(i,50.0),9.5+(i%2)*0.3),0.04,'5d9a3a')

func weeds() -> void:
	var xf:Array[Transform3D]=[]
	var cl:Array[Color]=[]
	var fx:Array[Transform3D]=[]
	var fc:Array[Color]=[]
	for i in 78:
		var base:=Vector3(hash2(i,61.0)*44-22,0,hash2(i,62.0)*26-10.5)
		if i%3==0: base=Vector3(hash2(i,63.0)*44-22,0,-11.3)
		if i%7==0: base=Vector3(hash2(i,64.0)*40-20,0,15.6)
		if base.distance_to(Vector3(0,0,14))<3.0 or base.distance_to(Vector3(-21,0,0))<3.2: continue
		for k in 5:
			var a:float=TAU*k/5.0+i
			var h:float=0.9+hash2(i,k)*1.7
			var tip:=base+Vector3(cos(a)*0.55,h,sin(a)*0.55)
			xf.append(link(base,tip,0.05))
			cl.append(Color('5e8f3a').lerp(Color('b2c45a'),hash2(k,i)))
		if i%6==0:
			fx.append(tfm(base+Vector3(0.1,2.1,0),Vector3(0.55,0.55,0.55)))
			fc.append(Color('f2f4e6') if i%12 else Color('ffd23f'))
	many(self,v.rodmesh(),xf,cl)
	many(self,_ball,fx,fc,false,Color('fff5c0'),0.25)

func trails() -> void:
	var sets:Array=[[self,[Street.YARD+Vector2(0.5,0),Vector2(-18,-2.2),Street.ST_W,Street.ST_E,Street.DOOR]],[lane_trail,[Vector2(-4.2,-2.2),Vector2(-3.4,-4.2),Vector2(9.4,-4.2),Vector2(10.2,-2.2)]],[leaf_trail,Street.PATH_LEAF],[line_trail,Street.PATH_LINE]]
	for pair:Array in sets:
		var pts:Array=pair[1]
		var xf:Array[Transform3D]=[]
		var cl:Array[Color]=[]
		for i in pts.size()-1:
			var a:Vector2=pts[i]
			var b:Vector2=pts[i+1]
			var n:int=maxi(2,int(a.distance_to(b)/0.7))
			for j in n:
				var q:Vector2=a.lerp(b,float(j)/n)
				xf.append(tfm(Vector3(q.x,0.05,q.y+sin(j*1.7)*0.14),Vector3(0.22,0.06,0.13),Vector3(0,j,0)))
				cl.append(Color('4a3a2a') if pair[0]==self else Color('e9c46a'))
		many(pair[0],_ball,xf,cl)
	var ln:Array[Transform3D]=[]
	var lc:Array[Color]=[]
	for i in 40:
		var q:Vector2=Street.REF.lerp(Street.TREE+Vector2(3.4,0),float(i)/40.0)
		ln.append(tfm(Vector3(q.x,0.05,q.y),Vector3(0.2,0.05,0.12)))
		lc.append(Color('4a3a2a'))
	many(self,_ball,ln,lc)

func markers() -> void:
	for q:Vector2 in [Street.ST_W,Street.ST_E,Street.REF]:
		var b:=Node3D.new()
		b.position=Vector3(q.x,0,q.y)
		add_child(b)
		v.rod(b,Vector3.ZERO,Vector3(0,1.4,0),0.08,'6b5a46')
		v.orb(b,Vector3(0,1.5,0),Vector3(0.45,0.55,0.45),'ffb347',1.4)
		var o:=OmniLight3D.new()
		o.position=Vector3(0,1.5,0)
		o.light_color=Color('ffb347')
		o.light_energy=0.7
		o.omni_range=4.0
		b.add_child(o)
		beacons.append(b)
	v.orb(mouth_open,Vector3(Street.GAP.x,0.55,-11.7),Vector3(1.9,1.35,0.9),'050403')
	for i in 7: v.orb(mouth_open,Vector3(Street.GAP.x+(i-3)*0.5,0.12,-10.7+hash2(i,70.0)*0.5),Vector3(0.6,0.3,0.5),'85705a')
	v.orb(seal,Vector3(Street.GAP.x,0.65,-11.55),Vector3(2.1,1.5,0.8),'e0a030',0.55)
	v.orb(seal,Vector3(Street.GAP.x+0.5,1.25,-11.3),Vector3(0.5,0.35,0.3),'fff0a8',1.0)
	v.orb(mound,Vector3.ZERO,Vector3(2.9,0.9,2.6),'6b4a32')
	v.orb(mound,Vector3(0,0.4,-0.9),Vector3(1.0,0.7,0.5),'090604')
	for i in 6: v.orb(mound,Vector3(cos(i)*1.7,0.1,sin(i)*1.5),Vector3(0.4,0.22,0.35),'9a7a5a')
	gift=v.orb(mound,Vector3(1.3,0.35,0.9),Vector3(0.5,0.4,0.6),'ffd277',0.7)

func make_bird() -> void:
	bird.scale=Vector3.ONE*2.2
	v.orb(bird,Vector3.ZERO,Vector3(0.95,0.8,1.7),'7d5a3a')
	v.orb(bird,Vector3(0,-0.12,-0.45),Vector3(0.7,0.55,0.9),'cdb590')
	v.orb(bird,Vector3(0,0.42,-0.95),Vector3(0.62,0.58,0.62),'5d452e')
	v.orb(bird,Vector3(0,0.38,-1.4),Vector3(0.14,0.12,0.3),'f0b040')
	for sx in [-1.0,1.0]: v.orb(bird,Vector3(sx*0.24,0.55,-1.22),Vector3(0.1,0.1,0.1),'0a0a0a',0.1)
	v.rod(bird,Vector3(0,0,0.7),Vector3(0,-0.15,2.0),0.18,'5d452e')
	for w:Array in [[wing_l,-1.0],[wing_r,1.0]]:
		var node:Node3D=w[0]
		node.position=Vector3(float(w[1])*0.5,0.2,-0.1)
		bird.add_child(node)
		var wing:=v.orb(node,Vector3(float(w[1])*1.0,0,0),Vector3(2.0,0.1,1.0),'5d452e') as MeshInstance3D
		wing.rotation.y=float(w[1])*0.2
	bird_shadow=v.orb(self,Vector3(0,0.05,0),Vector3(2.6,0.02,1.6),'00000066') as MeshInstance3D
	bird_shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func atmosphere() -> void:
	var sh:=Shader.new()
	sh.code="""shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,fog_disabled;
uniform vec4 tint:source_color=vec4(1.0,0.86,0.5,1.0);
uniform float shaft=0.0;
varying float fade;
void vertex(){
 if(shaft<0.5){
  vec3 b=MODEL_MATRIX[3].xyz;
  float ph=INSTANCE_CUSTOM.r*40.0;
  b+=vec3(sin(TIME*0.31+ph)*0.8,TIME*0.1,cos(TIME*0.27+ph*1.3)*0.8);
  vec3 cam=INV_VIEW_MATRIX[3].xyz;
  vec3 box=vec3(30.0,12.0,30.0);
  vec3 rel=mod(b-cam+box*0.5,box)-box*0.5;
  fade=(0.55+0.45*sin(TIME*(0.8+INSTANCE_CUSTOM.g)+ph))*(1.0-smoothstep(0.5,1.0,length(rel/(box*0.5))));
  MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(cam+rel,1.0));
  VERTEX*=0.04+INSTANCE_CUSTOM.g*0.07;
 }
}
void fragment(){
 ALBEDO=tint.rgb;
 if(shaft<0.5) ALPHA=fade*smoothstep(1.0,0.0,length(UV-vec2(0.5))*2.0)*0.8;
 else ALPHA=0.1*(1.0-UV.y)*smoothstep(0.0,0.25,UV.x)*smoothstep(1.0,0.75,UV.x)*(0.7+0.3*sin(TIME*0.6+UV.y*6.0));
}
"""
	var dust:=ShaderMaterial.new()
	dust.shader=sh
	var q:=QuadMesh.new()
	q.size=Vector2.ONE
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=q
	mm.instance_count=70
	for i in 70:
		mm.set_instance_transform(i,Transform3D(Basis(),Vector3(hash2(i,80.0)*40-20,hash2(i,81.0)*9,hash2(i,82.0)*30-12)))
		mm.set_instance_custom_data(i,Color(hash2(i,83.0),hash2(i,84.0),0,0))
	var mi:=MultiMeshInstance3D.new()
	mi.multimesh=mm
	mi.material_override=dust
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb=AABB(Vector3(-200,-200,-200),Vector3(400,400,400))
	add_child(mi)
	var ray:=ShaderMaterial.new()
	ray.shader=sh
	ray.set_shader_parameter('shaft',1.0)
	ray.set_shader_parameter('tint',Color('ffe2a0'))
	var dir:Vector3=Basis.from_euler(Vector3(deg_to_rad(-39),deg_to_rad(-41),0))*Vector3(0,0,-1)
	if v.get('sun')!=null: dir=(v.sun.global_transform.basis*Vector3(0,0,-1)) if v.sun.is_inside_tree() else dir
	for i in 4:
		var m:=MeshInstance3D.new()
		var qd:=QuadMesh.new()
		qd.size=Vector2(2.4+i*0.6,17)
		m.mesh=qd
		m.material_override=ray
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var up:=-dir.normalized()
		var xa:=up.cross(Vector3.UP).normalized()
		m.transform=Transform3D(Basis(xa,up,xa.cross(up)),Vector3(Street.WHEEL.x-4+i*3.2,8.5,Street.WHEEL.y-0.5+i*0.8)+up*0.0)
		m.custom_aabb=AABB(Vector3(-50,-50,-50),Vector3(100,100,100))
		add_child(m)
	var drops:Array[Transform3D]=[]
	var dc:Array[Color]=[]
	for i in 90:
		drops.append(link(Vector3(hash2(i,90.0)*20-10,hash2(i,91.0)*10,hash2(i,92.0)*20-10),Vector3(hash2(i,90.0)*20-10.06,hash2(i,91.0)*10+0.5,hash2(i,92.0)*20-10),0.02))
		dc.append(Color('c8ecff'))
	many(rain_node,v.rodmesh(),drops,dc,false,Color('b4e9ff'),0.3)

func ant(id:String,kind:String) -> Critter:
	if not ants.has(id):
		var a:=Critter.new()
		add_child(a)
		a.setup(kind)
		ants[id]=a
		prev[id]=Vector2(1e5,1e5)
	return ants[id]

func place(s:Variant,id:String,kind:String,q:Vector2,t:float,moving:bool,carry:bool=false,face:Vector2=Vector2.ZERO,dt:float=1.0/60.0) -> void:
	var a:Critter=ant(id,kind)
	a.visible=q.distance_squared_to(s.p)<900.0
	if not a.visible: return
	var old:Vector2=prev[id]
	var dir:Vector2=q-old if old.x<1e4 else Vector2.ZERO
	if face!=Vector2.ZERO: dir=face
	if dir.length_squared()>0.00001 and (old.distance_to(q)<3.0 or face!=Vector2.ZERO): a.rotation.y=Motion.approach_angle(a.rotation.y,atan2(-dir.x,-dir.y),dt,0.087)
	prev[id]=q
	a.position=Vector3(q.x,0,q.y)
	a.pose(t,1.8 if moving else 0.0,carry,0.0)

func sync(s:Variant,t:float,dt_in:float=1.0/60.0) -> void:
	visible=s.zone==6
	if not visible: return
	var st:Dictionary=Street.fix(s)
	var dt:float=clampf(t-last,0.0,0.1) if last>=0.0 else 0.0
	last=t
	var target:float=Street.ROLL if st.rolled else 0.0
	bike_x=target if dt==0.0 else lerpf(bike_x,target,1.0-exp(-1.4*dt))
	bike_root.position.x=Street.WHEEL.x+bike_x
	spin+=dt*0.9
	for w in wheels: w.rotation.z=-spin+bike_x/WR*(-1.0)
	ring_gear.rotation.z=-spin*0.6
	groove.visible=st.rolled
	var since:float=float(st.age)-float(st.ring_t)
	bell.rotation.z=sin(since*26.0)*exp(-since*2.4)*0.5
	wave.visible=since<1.1
	wave.scale=Vector3(1+since*9.0,0.05,1+since*9.0)
	var flick:float=1.0 if fmod(t,6.3)<5.6 else (0.25 if fmod(t*13.0,1.0)<0.5 else 1.0)
	neon_mats[0].emission_energy_multiplier=2.0+0.4*sin(t*7.0)
	neon_mats[1].emission_energy_multiplier=1.6+0.3*sin(t*2.0)
	neon_mats[2].emission_energy_multiplier=2.4*flick
	leaf_cover.visible=st.shade=='leaf'
	mouth_open.visible=st.line
	seal.visible=st.sealed
	lane_trail.visible=st.mode=='chain'
	leaf_trail.visible=st.shade=='leaf'
	line_trail.visible=st.shade in ['line','scout']
	var lk:Dictionary=st.link
	beacons[0].visible=lk.w
	beacons[1].visible=lk.e
	beacons[2].visible=lk.r
	leaf_pick.visible=s.cargo!='leaf'
	leaf_pick.scale.y=0.14*(1.0+0.35*sin(t*3.0))
	var car:Dictionary=st.car
	mound.visible=st.chamber!=''
	var pp:Vector2=Street.post(st)
	mound.position=Vector3(pp.x,0.2,pp.y)
	gift.visible=st.kin=='gift'
	var rainy:bool=s.rain()
	if rainy!=wet:
		wet=rainy
		ground_mat.roughness=0.32 if wet else 0.92
		ground_mat.albedo_color=Color(0.62,0.66,0.72) if wet else Color.WHITE
	rain_node.visible=rainy
	if rainy:
		rain_node.position=Vector3(s.p.x,0,s.p.y)
		rain_node.get_child(0).position.y=-fposmod(t*12.0,8.0)
	var b:Dictionary=st.bird
	var bp:Vector2=b.p
	var h:float=10.0
	var flap:float=0.2
	match b.ph:
		'perch': h=10.0 if b.perch==0 else 9.7
		'scan': h=10.0+sin(t*3.0)*0.25
		'warn': h=lerpf(10.0,8.2,clampf(b.age/1.3,0.0,1.0))
		'dive':
			h=lerpf(8.2,0.9,clampf(b.age/0.45,0.0,1.0))
			flap=0.6
		'rest':
			h=10.5+sin(t*4.0)
			flap=1.0
		'away':
			h=14.0
			flap=1.0
	bird.position=Vector3(bp.x,h,bp.y)
	var look:Vector2=(b.aim-bp) if b.ph in ['warn','dive'] else (Vector2(0,1) if b.ph=='perch' else (Vector2(-4,-28)-bp))
	if look.length_squared()>0.01: bird.rotation.y=Motion.approach_angle(bird.rotation.y,atan2(-look.x,-look.y),dt_in,0.16)
	var wa:float=0.1+(sin(t*24.0)*0.9 if b.ph in ['rest','away','dive','warn'] else sin(t*1.2)*0.04)
	wing_l.rotation.z=wa*(0.5+flap)
	wing_r.rotation.z=-wa*(0.5+flap)
	bird_shadow.position=Vector3(bp.x,0.05,bp.y)
	bird_shadow.scale=Vector3.ONE*(1.0+h*0.08)*Vector3(2.6,0.02,1.6)
	var qpos:Vector2=car.p if car.st!='arrived' else pp+Vector2(0.8,0.5)
	var moving:bool=car.st=='march'
	var qd:Vector2=Vector2.ZERO
	if car.st=='march':
		var pts:Array=Street.PATH_LEAF if st.shade=='leaf' else Street.PATH_LINE
		var nx:Vector2=pts[mini(int(car.wp),pts.size()-1)]
		qd=nx-car.p
	place(s,'qn','queen',qpos,t,moving,false,qd,dt_in)
	for i in 2:
		var eq:Vector2
		if car.st=='arrived': eq=Street.patrol(st,i)
		else: eq=car.p+Vector2(-1.2-0.6*i,0.9-1.8*i)
		place(s,'e'+str(i),'guard',eq,t,car.st=='march' or car.st=='arrived',false,(s.p-eq) if (car.st=='arrived' and s.at(eq,5.0)) else Vector2.ZERO,dt_in)
	for g:Array in [['cy','y','worker',4],['cr','r','red',3]]:
		var c:Dictionary=st[g[0]]
		for i in int(g[3]):
			var x:float=clampf(float(c.x)-float(c.dir)*i*0.9,Street.ST_W.x,Street.ST_E.x)
			var q:=Vector2(x,Street.lane_z(st,x))
			var go:bool=float(c.hold)<=0.0 and not st.cut
			place(s,str(g[1])+str(i),str(g[2]),q,t,go,(c.dir<0)==(g[0]=='cy'),Vector2(float(c.dir),0)*1.0,dt_in)
			ants[str(g[1])+str(i)].visible=ants[str(g[1])+str(i)].visible and i<int(c.n)
