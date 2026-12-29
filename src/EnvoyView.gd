extends Node3D
const Motion=preload('res://src/Motion.gd')
# Render only. The shell's radial coordinate drives veins, rim coloration and rain gloss.
const E=preload('res://src/Envoy.gd')
const Critter=preload('res://src/Critter.gd')
var leaf:Node3D
var drop:Node3D
var braces:Node3D
var tracks:Node3D
var seal:Node3D
var messenger:Critter
var silk:MeshInstance3D
var blade:MeshInstance3D
var land:Variant
var last_wet:=false
const SKIN:="""
shader_type spatial;
render_mode cull_disabled;
uniform float wet=0.0;
void fragment(){
 vec2 p=UV*2.0-1.0;
 float r=length(p);
 float mid=1.0-smoothstep(0.0,.035,abs(p.y));
 float rib=abs(fract(5.5*p.x-abs(p.y)*2.3+p.y*p.y*.7)-.5);
 float side=(1.0-smoothstep(.0,.044,rib))*(1.0-r*r);
 float fibers=sin(85.0*p.x+36.0*abs(p.y))*.025;
 vec3 green=mix(vec3(.035,.155,.042),vec3(.22,.46,.075),r+fibers);
 green=mix(green,vec3(.67,.78,.23),.62*mid+.41*side+.28*smoothstep(.9,1.0,r));
 ALBEDO=green*(1.0-wet*.16);
 ROUGHNESS=.57-.36*wet-.10*mid;
 BACKLIGHT=green*.44;
 if (!FRONT_FACING) NORMAL=-NORMAL;
}
"""
func profile(a:float,r:float)->Vector3:
	var x:=cos(a)*r
	var z:=sin(a)*r
	return Vector3(x*1.65,.14+.68*z*z+.31*x*x+.23*x+.045*r*sin(a*7.0),z*(1.0+.17*x))
func cup_mesh()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 6:
		for i in 40:
			var order:=[Vector2i(0,0),Vector2i(1,0),Vector2i(1,1)]
			if j>0: order.append_array([Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)])
			for v:Vector2i in order:
				var a:=TAU*float((i+v.y)%40)/40.0
				var r:=float(j+v.x)/6.0
				st.set_uv(Vector2(.5,.5)+Vector2(cos(a),sin(a))*.5*r)
				st.add_vertex(profile(a,r))
	st.generate_normals()
	st.index()
	return st.commit()
func build(p_land:Variant)->void:
	land=p_land
	leaf=Node3D.new()
	add_child(leaf)
	leaf.position=land.xyz(E.FOLD+Vector2(.1,-1.25))
	blade=MeshInstance3D.new()
	blade.mesh=cup_mesh()
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=SKIN
	blade.material_override=mat
	leaf.add_child(blade)
	braces=Node3D.new()
	leaf.add_child(braces)
	for side:float in [-1.0,1.0]:
		land.rod(braces,Vector3(side*.8,0,-.6),Vector3(side*.8,.49,.55),.065,'845126')
		land.rod(braces,Vector3(side*.8,0,.6),Vector3(side*.8,.49,-.55),.065,'ad7643')
	land.rod(leaf,profile(0.0,.95),Vector3(2.2,.02,.28),.075,'719133')
	for i in 7:
		var a:=i*.83
		land.orb(leaf,profile(a,.86)+Vector3.UP*.047,Vector3(.092,.075,.092),'badecf',.09)
	drop=Node3D.new()
	leaf.add_child(drop)
	var bead:MeshInstance3D=land.orb(drop,Vector3.ZERO,Vector3(.96,.64,.82),'52dcd8',.09)
	var glass:StandardMaterial3D=bead.material_override.duplicate()
	glass.roughness=.08
	glass.rim_enabled=true
	glass.rim=.65
	bead.material_override=glass
	land.orb(drop,Vector3(-.18,.21,.25),Vector3(.19,.068,.09),'e1ffff',.48)
	land.orb(drop,Vector3(-.035,.247,.22),Vector3(.054,.048,.054),'ecffff',.54)
	tracks=Node3D.new()
	add_child(tracks)
	for i in 11:
		var p:=E.FOLD.lerp(E.HOME,.1+.036*i)+Vector2(0,.12 if i%2 else -.12)
		land.orb(tracks,land.xyz(p,.021),Vector3(.18,.041,.09),'aa5134')
	seal=Node3D.new()
	add_child(seal)
	seal.position=land.xyz(E.FOLD+Vector2(-1.4,-.9))
	land.rod(seal,Vector3.ZERO,Vector3(-.25,1.25,0),.044,'92663e')
	for i in 2:
		land.orb(seal,Vector3(-.2+.19*i,1.18-.18*i,0),Vector3(.52,.22,.11),'bc3c1a' if i else 'f8ecbb').rotation.z=.34
	messenger=Critter.new()
	add_child(messenger)
	messenger.setup('red')
	silk=land.orb(messenger,Vector3(0,.5,.28),Vector3(.27,.26,.38),'fff2b2',.28)
	land.rod(messenger,Vector3(0,.31,.21),Vector3(.06,.88,.44),.023,'efe2b5')
	land.orb(messenger,Vector3(.21,.86,.44),Vector3(.42,.2,.05),'f9f0ce',.14)
func sync(s:Variant,t:float,dt_in:float=1.0/60.0)->void:
	var e:Dictionary=s.atlas.council.envoy
	var q:=E.location(e)
	var reach:=18.0 if s.low_fx else 34.0
	leaf.visible=s.at(E.FOLD,reach)
	tracks.visible=leaf.visible and e.missed and e.choice==''
	seal.visible=leaf.visible and e.choice=='accord'
	if leaf.visible:
		if s.rain()!=last_wet:
			last_wet=s.rain()
			blade.material_override.set_shader_parameter('wet',1.0 if last_wet else 0.0)
		braces.visible=e.choice=='cistern'
		leaf.rotation.x=.025*sin(t*1.9) if braces.visible else .23+.055*sin(t*1.7)
		drop.visible=e.full or e.water>0.0
		if drop.visible:
			var size:=1.0 if e.full else .16+.84*float(e.water)/E.RECHARGE
			drop.scale=Vector3.ONE*size
			drop.position=Vector3(-.18,.15+.31*size+.018*sin(t*4.5),0)
	messenger.visible=e.phase not in ['done','home'] and s.at(q,reach)
	if not messenger.visible: return
	var move:bool=e.phase in ['back','out'] or (e.phase=='lead' and not E.waiting(s,e))
	var target:Vector2=E.FOLD if e.u<E.first() else E.STONE
	if e.phase=='back': target=E.HOME if e.u<=E.first() else E.FOLD
	if not move: target=s.p if s.at(q,5.0) else q+Vector2.DOWN
	var face:=q.direction_to(target)
	# Keep a free interaction point at the base of the council stone.
	var offset:=Vector2(.5,1.05)*smoothstep(E.end()-2.0,E.end(),e.u)
	messenger.position=land.xyz(q+offset)
	if face.length_squared()>.01: messenger.rotation.y=Motion.approach_angle(messenger.rotation.y,atan2(-face.x,-face.y),dt_in,0.15)
	messenger.pose(t,1.28 if move else 0.0,false,0.0)
	silk.position.y=.5+.035*sin(t*5.0)
