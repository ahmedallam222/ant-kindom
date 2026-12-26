extends Node3D
# 07C visuals: the old stem, high branch and aerial root as one ridged bark tube built from the
# same frames the climb logic uses, so the feet touch the rendered bark. Also poses the hero on
# the surface normal and drives the camera while gripping. Never writes game state except the
# camera yaw the joystick mapping reads.
const C=preload('res://src/RootClimb.gd')
const RING:=22
var bark:MeshInstance3D
var leaves:Array[Node3D]=[]
var drops:Array[MeshInstance3D]=[]
var marks:Array[MeshInstance3D]=[]
var triangles:=0
var was_on:=false
var cam_pos:=Vector3.ZERO
var land:Variant
var probe_t:=0.0
var probe_fn:=Callable()

# Nearest point on the rendered bark to a world position, searched around the hero's own t.
# Feet use it to stay planted on the real surface while the body moves and turns.
# Two-level probe uses a common 1/30 unit lattice. Share one frame per
# sample across every foot, including the associated contact shadows.
var cached_t:float=-1.0
var frames:Dictionary={}
func probe(w:Vector3)->Dictionary:
	if cached_t!=probe_t:
		cached_t=probe_t
		frames.clear()
	var total:=C.length()
	var best_t:=probe_t
	var best:=1e9
	var span:=1.2
	for pass_i in 2:
		var step:=span/6.0
		var from:=best_t-span*.5
		for i in 7:
			var t:=clampf(from+step*i,0.0,total)
			var key:=roundi((t-probe_t)*30.0)
			if not frames.has(key): frames[key]=C.frame(t)
			var d:float=frames[key].c.distance_squared_to(w)
			if d<best:
				best=d
				best_t=t
		span=step*2.0
	var f:Dictionary=frames[roundi((best_t-probe_t)*30.0)]
	var rel:Vector3=w-f.c
	var side:=atan2(rel.dot(f.b),rel.dot(f.n))
	var dir:Vector3=f.n*cos(side)+f.b*sin(side)
	return {'pos':f.c+dir*C.ridge(f.r,best_t,side),'n':dir,'tan':f.tan}

func bark_material()->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	var diff:Texture2D=load("res://assets/materials/bark_brown_01/bark_brown_01_diff_1k.jpg")
	var nor:Texture2D=load("res://assets/materials/bark_brown_01/bark_brown_01_nor_gl_1k.jpg")
	var rough:Texture2D=load("res://assets/materials/bark_brown_01/bark_brown_01_rough_1k.jpg")
	if diff==null or nor==null or rough==null:
		if diff==null:
			push_warning("Failed to load texture: res://assets/materials/bark_brown_01/bark_brown_01_diff_1k.jpg")
		if nor==null:
			push_warning("Failed to load texture: res://assets/materials/bark_brown_01/bark_brown_01_nor_gl_1k.jpg")
		if rough==null:
			push_warning("Failed to load texture: res://assets/materials/bark_brown_01/bark_brown_01_rough_1k.jpg")
		m.vertex_color_use_as_albedo=false
		m.albedo_color=Color(0.46,0.32,0.20)
		m.roughness=0.85
		m.metallic_specular=0.25
		return m
	m.albedo_texture=diff
	m.normal_enabled=true
	m.normal_texture=nor
	m.normal_scale=1.0
	m.roughness_texture=rough
	m.roughness=1.0
	m.metallic=0.0
	m.metallic_specular=0.25
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_scale=Vector3(0.4,0.4,0.4)
	return m

func bark_color(n:Vector3,u:float,v:float,glow:float)->Color:
	var shade:=1.0+0.04*sin(v*0.21)
	var base:=Color(0.92*shade,0.90*shade,0.88*shade)
	var ao:=lerpf(0.55,1.0,smoothstep(-1.0,1.0,n.y))
	base=Color(base.r*ao,base.g*ao,base.b*ao,1.0)
	var h:=sin(floor(u*14.0)*127.1+floor(v*3.0)*311.7)*43758.5453
	h=h-floor(h)
	var patch:=1.0 if h>0.7 else 0.0
	var moss:=clampf((n.y-0.6)/0.4,0.0,1.0)*patch*0.25
	base=base.lerp(Color(0.72,0.80,0.58),moss)
	return base+Color(glow,glow,glow,0.0)

func climb_tube()->ArrayMesh:
	var smp:=C.samples()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:=0
	var steps:int=int(ceil(C.length()/.18))
	for i in steps+1:
		var t:=C.length()*float(i)/steps
		var f:=C.frame(t)
		for k in RING+1:
			var a:=-PI+TAU*float(k)/RING
			var dir:Vector3=f.n*cos(a)+f.b*sin(a)
			var pos:Vector3=f.c+dir*C.radius(t,a)
			st.set_normal(dir)
			st.set_uv(Vector2(float(k)/RING*2.0,t*.55))
			st.set_color(bark_color(dir,float(k)/RING,t,0.0))
			st.add_vertex(pos)
		rows+=1
	for i in rows-1:
		for k in RING:
			var a:=i*(RING+1)+k
			var b:=a+RING+1
			for idx in [a,b,a+1,a+1,b,b+1]: st.add_index(idx)
	triangles+=(rows-1)*RING*2
	st.generate_tangents()
	smp.clear()
	return st.commit()

# Decorative tube along free points (stem crown, flare roots, tendrils) with its own transported frame.
func tube(st:SurfaceTool,pts:Array[Vector3],radii:Array[float],ring:int=10)->void:
	var n:Vector3=Vector3.RIGHT
	var base_index:int=st.get_meta('count',0)
	for i in pts.size():
		var t:Vector3=(pts[mini(i+1,pts.size()-1)]-pts[maxi(i-1,0)]).normalized()
		n=(n-t*t.dot(n))
		if n.length()<.01: n=t.cross(Vector3.FORWARD)
		n=n.normalized()
		var b:=t.cross(n)
		for k in ring+1:
			var a:=TAU*float(k)/ring
			var dir:=n*cos(a)+b*sin(a)
			st.set_normal(dir)
			st.set_uv(Vector2(float(k)/ring,float(i)*.3))
			st.set_color(bark_color(dir,float(k)/ring,float(i)*.4,0.0))
			st.add_vertex(pts[i]+dir*radii[i]*(1.0+.05*sin(5.0*a+i)))
	for i in pts.size()-1:
		for k in ring:
			var a:=base_index+i*(ring+1)+k
			var b2:=a+ring+1
			for idx in [a,b2,a+1,a+1,b2,b2+1]: st.add_index(idx)
	triangles+=(pts.size()-1)*ring*2
	st.set_meta('count',base_index+pts.size()*(ring+1))

func leaf_mesh()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:=9
	for i in rows+1:
		var v:=float(i)/rows
		var w:=sin(v*PI)*.42*(1.0-.25*v)
		for k in 5:
			var u:=float(k)/4.0*2.0-1.0
			var x:=u*w
			var y:=-.12*u*u*w*2.0+.18*sin(v*PI)*.3
			st.set_uv(Vector2(u*.5+.5,v))
			var vein:=1.0-clampf(absf(u)*6.0,0,1)
			st.set_color(Color('4d8a2c').lerp(Color('9dc95a'),vein*.7+v*.2))
			st.set_normal(Vector3(0,1,0))
			st.add_vertex(Vector3(x,y,-v*1.6))
	for i in rows:
		for k in 4:
			var a:=i*5+k
			for idx in [a,a+5,a+1,a+1,a+5,a+6]: st.add_index(idx)
	triangles+=rows*8
	st.generate_normals()
	return st.commit()

func build(v:Variant)->void:
	land=v
	name='RootView'
	bark=MeshInstance3D.new()
	bark.mesh=climb_tube()
	bark.material_override=bark_material()
	add_child(bark)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Stem continues above the fork into a crown; the fork is wrapped by a collar.
	var top:Array[Vector3]=[Vector3(-12.3,2.6,12.5),Vector3(-12.3,5.0,12.45),Vector3(-12.4,7.4,12.7),Vector3(-12.55,9.4,13.0),Vector3(-12.6,10.9,13.1)]
	tube(st,top,[.84,.8,.6,.38,.12] as Array[float],16)
	# Buttress roots spreading from the stem foot into the soil.
	for i in 6:
		var a:=TAU*i/6.0+.4
		var d:=Vector3(cos(a),0,sin(a))
		var foot:=Vector3(-12.3,0,12.55)
		tube(st,[foot+Vector3(0,1.3,0),foot+d*.8+Vector3(0,.45,0),foot+d*1.7+Vector3(0,.05,0),foot+d*2.5+Vector3(0,-.18,0)] as Array[Vector3],[.62,.36,.2,.06] as Array[float],8)
	tube(st,[Vector3(-12.3,-.3,12.55),Vector3(-12.3,.6,12.55),Vector3(-12.3,1.6,12.5),Vector3(-12.3,2.8,12.48)] as Array[Vector3],[1.25,1.02,.9,.86] as Array[float],18)
	# Fine hanging tendrils beside the aerial root and a short twig over the branch.
	for j in 3:
		var o:=Vector3(-5.4-.35*j,5.6-.2*j,-3.2+.25*j)
		var hang:Array[Vector3]=[]
		var rr:Array[float]=[]
		for k in 6:
			hang.append(o+Vector3(.06*sin(k*1.3+j),-k*(.75+.15*j),.05*cos(k+j)))
			rr.append(.08*(1.0-k/6.0)+.015)
		tube(st,hang,rr,6)
	tube(st,[Vector3(-9.8,6.9,5.0),Vector3(-9.0,7.9,5.6),Vector3(-8.6,8.7,5.4)] as Array[Vector3],[.22,.12,.04] as Array[float],8)
	st.generate_tangents()
	var extra:=MeshInstance3D.new()
	extra.mesh=st.commit()
	var em:=bark.material_override.duplicate() as StandardMaterial3D
	em.normal_enabled=false
	extra.material_override=em
	add_child(extra)
	var leaf_mat:=StandardMaterial3D.new()
	leaf_mat.vertex_color_use_as_albedo=true
	leaf_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	leaf_mat.roughness=.55
	leaf_mat.backlight_enabled=true
	leaf_mat.backlight=Color('9fd45a')
	leaf_mat.rim_enabled=true
	leaf_mat.rim=.25
	var shape:=leaf_mesh()
	var spots:=[[Vector3(-12.6,10.8,13.1),0.0,1.9],[Vector3(-12.6,10.6,13.1),2.1,1.7],[Vector3(-12.6,10.5,13.1),4.2,1.8],[Vector3(-8.6,8.7,5.4),.9,2.6],[Vector3(-10.3,7.3,6.5),2.6,1.1],[Vector3(-8.0,7.0,.8),4.1,1.0],[Vector3(-7.0,6.7,-1.6),1.3,.9],[Vector3(-12.4,7.6,12.7),5.0,1.2],[Vector3(-11.4,7.1,9.2),3.4,1.0]]
	for row in spots:
		var pivot:=Node3D.new()
		add_child(pivot)
		pivot.position=row[0]
		pivot.rotation=Vector3(-.35,row[1],.12)
		pivot.scale=Vector3.ONE*float(row[2])
		var m:=MeshInstance3D.new()
		m.mesh=shape
		m.material_override=leaf_mat
		pivot.add_child(m)
		pivot.set_meta('rest',pivot.rotation)
		leaves.append(pivot)
	# Dew beads on the upper bark and amber scent dots marking both ends of the upper road.
	var water:=StandardMaterial3D.new()
	water.albedo_color=Color(.85,.95,1.0,.45)
	water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness=.04
	water.metallic_specular=1.0
	water.rim_enabled=true
	var bead:=SphereMesh.new()
	bead.radial_segments=10
	bead.rings=6
	for i in 9:
		var t:=8.0+i*1.6
		var q:=C.surface(t,.35*sin(i*2.3))
		var d:=MeshInstance3D.new()
		d.mesh=bead
		d.material_override=water
		d.scale=Vector3(.11,.08,.11)*(1.0+.5*sin(i*1.7))
		d.position=q.pos+q.n*.05
		d.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(d)
		drops.append(d)
	for end in [C.START,C.FINISH]:
		for i in 7:
			var a:=TAU*i/7.0
			var m:=MeshInstance3D.new()
			m.mesh=bead
			m.material_override=land.mat('ffc568',.8)
			m.scale=Vector3(.12,.05,.12)
			m.position=Vector3(end.x+cos(a)*1.15,.06,end.y+sin(a)*1.15)
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			marks.append(m)

func mesh_triangles()->int:
	return triangles

func sync(s:Variant,t:float,dt:float,cam:Camera3D,hero:Variant,main:Variant)->void:
	visible=s.zone==0 and not s.deep and not s.inside and not s.atlas.sea.active
	if not visible: return
	for i in leaves.size():
		var r:Vector3=leaves[i].get_meta('rest')
		leaves[i].rotation=r+Vector3(.06*sin(t*1.3+i),.04*sin(t*.7+i*2.0),.05*sin(t*1.1+i*.5))
	var near:bool=s.p.distance_to(C.START)<6.0 or s.p.distance_to(C.FINISH)<6.0
	for m in marks:
		m.visible=near and not C.on(s)
	if hero==null: return
	var c:Dictionary=s.atlas.climb
	if not C.on(s):
		if was_on:
			hero.rotation=Vector3(0,atan2(-s.face.x,-s.face.y),0)
			main.last_focus=Vector3.ONE*400
		was_on=false
		hero.branch=false
		hero.bark_probe=Callable()
		hero.surface_curl=0.0
		# Short visual drop after a safe let go.
		var since:float=s.seconds-float(c.drop_at)
		if since>=0.0 and since<.55 and float(c.drop_h)>hero.position.y:
			var e:=since/.55
			hero.position.y=lerpf(float(c.drop_h),hero.position.y,e*e)
		return
	var x:=C.pose(s)
	hero.branch=true
	hero.global_transform=Transform3D(x.basis,x.origin)
	hero.surface_curl=.5/maxf(.25,C.frame(c.t).r)
	if not probe_fn.is_valid(): probe_fn=Callable(self,'probe')
	hero.bark_probe=probe_fn
	probe_t=float(c.t)
	hero.refit(dt)
	if hero._shadow!=null: hero._shadow.visible=false
	main.yaw=float(c.yaw)
	var up:Vector3=x.basis.y
	var h:=C.heading(s)
	var zoom:float=main.ui.zoom
	var want:Vector3=x.origin+(up*2.2-h*3.3+Vector3.UP*.9)*zoom
	want.y=maxf(want.y,.4)
	if not was_on or cam_pos.distance_to(want)>12.0: cam_pos=want
	cam_pos=cam_pos.lerp(want,1.0-exp(-dt*6.0))
	cam.position=cam_pos
	var focus:=x.origin+up*.35-x.basis.z*.4
	var look:=(focus-cam_pos).normalized()
	cam.look_at(focus,Vector3.UP if absf(look.y)<.96 else h)
	was_on=true

# Pull in on the near side of a stem. Keep the ground player's azimuth intact.
static func ground_camera(focus:Vector3,desired:Vector3)->Vector3:
	if focus.x< -24.0 or focus.x>6.0 or absf(focus.z)>24.0: return desired
	var origin:=Vector2(focus.x,focus.z)
	var ray:=Vector2(desired.x,desired.z)-origin
	var distance:=ray.length()
	if distance<.01: return desired
	var dir:=ray/distance
	var limit:=distance
	for trunk:Vector3 in [Vector3(-12.3,1.55,12.42),Vector3(-5.8,1.07,-4.0)]:
		var center:=Vector2(trunk.x,trunk.z)-origin
		var along:=dir.dot(center)
		if along<=0.0 or along>distance+trunk.y: continue
		var gap:=trunk.y*trunk.y-center.length_squared()+along*along
		if gap<=0.0: continue
		limit=minf(limit,maxf(.42,along-sqrt(gap)-.18))
	if limit>=distance: return desired
	var result:=focus.lerp(desired,limit/distance)
	result.y=maxf(result.y,focus.y+1.58)
	return result
