extends Node3D
const A=preload('res://src/Atlas.gd')
const VIEWS={2:preload('res://src/HouseView.gd'),5:preload('res://src/YardView.gd'),6:preload('res://src/StreetView.gd')}
const COLORS={1:'93de81',2:'ffbf64',3:'65ece6',4:'94a2ff',5:'ee8c49',6:'ff8bac'}
var rooms:Dictionary={}
# A cache owns presentation only. Atlas and World remain alive across eviction.
var recent:Array[int]=[]
var builds:=0
var evictions:=0
var budget:=-1
var entrances:Dictionary={}
var lamps:Array=[]
var bell_parts:Array=[]
var rings:Array=[]
var ground:Variant
var current:=0
var light:=DirectionalLight3D.new()
var skies:Dictionary={}
var film:ColorRect
var pads:Dictionary={}
var font:=preload('res://assets/font.ttf')
var sky_nodes:Dictionary={}
var map_points:Array=[]
var particle:MultiMeshInstance3D
var glimmer:ShaderMaterial
var highlight:OmniLight3D
var player_scent:MeshInstance3D
var cinema:=false
# Rooms built ahead, a few steps per frame, while the ant walks toward their gate: z -> steps.
const PREFETCH:=9.0
const BUDGET_MS:=3.0
var preparing:Dictionary={}
var prepared:Dictionary={}
var forced_steps:=0
var last_ms:=0.0
# Called with each room once it is prepared (Main warms its shaders before the ant arrives).
var ready_hook:Callable=Callable()

func build(v:Variant,deep:Variant)->void:
	ground=v
	add_child(light)
	light.visible=false
	light.directional_shadow_max_distance=24
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	light.shadow_opacity=0.72
	light.shadow_blur=1.2
	for z in [1,4]:
		var container:=Node3D.new()
		if z==1: v.field.add_child(container)
		else: deep.add_child(container)
		entrances[z]=container
		markers(z,container)
		ring_bell(container,A.BELL if z==1 else A.VALVE,z)
	var layer:=CanvasLayer.new()
	layer.layer=0
	add_child(layer)
	film=ColorRect.new()
	layer.add_child(film)
	film.mouse_filter=Control.MOUSE_FILTER_IGNORE
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat:=ShaderMaterial.new()
	var sh:=Shader.new()
	sh.code="""shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 tone=vec3(1.);
uniform float warmth=0.;
uniform float cine=0.;
uniform float close=0.;
void fragment(){
 vec2 uv=SCREEN_UV; vec3 c=texture(frame,uv).rgb;
 vec2 d=(uv-.5)*vec2(1.,.84);float r=length(d);
 if(close>.01){
  // Close-up lens: the ant stays sharp, the rim softens like a shallow focus.
  float b=smoothstep(.16,.5,r)*close;vec2 px=SCREEN_PIXEL_SIZE*(1.+b*5.);
  vec3 s=texture(frame,uv+vec2(px.x,px.y)).rgb+texture(frame,uv+vec2(-px.x,px.y)).rgb+texture(frame,uv+vec2(px.x,-px.y)).rgb+texture(frame,uv-px).rgb;
  s+=texture(frame,uv+vec2(px.x*2.,0.)).rgb+texture(frame,uv-vec2(px.x*2.,0.)).rgb+texture(frame,uv+vec2(0.,px.y*2.)).rgb+texture(frame,uv-vec2(0.,px.y*2.)).rgb;
  c=mix(c,s*.125,b);}
 if(cine>.5){vec2 o=(uv-.5)*r*.006;c.r=mix(c.r,texture(frame,uv+o).r,.8);c.b=mix(c.b,texture(frame,uv-o).b,.8);}
 vec3 dx=texture(frame,uv+vec2(SCREEN_PIXEL_SIZE.x,0.)).rgb+texture(frame,uv-vec2(SCREEN_PIXEL_SIZE.x,0.)).rgb;
 vec3 dy=texture(frame,uv+vec2(0.,SCREEN_PIXEL_SIZE.y)).rgb+texture(frame,uv-vec2(0.,SCREEN_PIXEL_SIZE.y)).rgb;
 c=clamp(c+(c-(dx+dy)*.25)*.17,0.,1.);
 float l=dot(c,vec3(.2126,.7152,.0722));
 c=mix(vec3(l),c,1.045);
 c+=vec3(.018,.028,.035)*(1.-l)*(1.-l);
 c*=tone+vec3(.04,.005,-.04)*warmth*l;
 float edge=smoothstep(.13,.68,r);
 c*=1.-(.22+.2*close)*edge*edge;
 if(cine>.5)c+=(fract(sin(dot(FRAGCOORD.xy+fract(TIME)*91.,vec2(12.99,78.23)))*43758.5)-.5)*.014;
 COLOR=vec4(clamp(c,0.,1.),1.);
}"""
	mat.shader=sh
	film.material=mat
	highlight=OmniLight3D.new()
	add_child(highlight)
	highlight.omni_range=4.1
	highlight.light_color=Color('ffd6a2')
	highlight.light_energy=.54
	highlight.visible=false

func trim(max_rooms:int)->void:
	while recent.size()>max_rooms:
		var z:int=recent[0]
		if z==current: break
		recent.pop_front()
		var room:Node3D=rooms[z]
		room.visible=false
		# Drop all references first; a second transition can occur before frame end.
		for i in range(map_points.size()-1,-1,-1):
			if map_points[i][2]==z: map_points.remove_at(i)
		pads.erase(z)
		entrances.erase(z)
		skies.erase(z)
		rooms.erase(z)
		room.queue_free()
		evictions+=1

func discard_hidden()->void:
	discard_prepared()
	trim(0 if current==0 else 1)

func get_room(z:int)->Node3D:
	recent.erase(z)
	recent.append(z)
	if not rooms.has(z):
		builds+=1
		var view:Node3D
		if preparing.has(z) or prepared.has(z):
			# Prepared on the way to the gate: only what is left (usually nothing) runs now.
			view=(preparing[z] if preparing.has(z) else prepared[z]).view
			if preparing.has(z):
				var job:Dictionary=preparing[z]
				while job.i<job.steps.size():
					(job.steps[job.i] as Callable).call()
					job.i+=1
					forced_steps+=1
				preparing.erase(z)
			prepared.erase(z)
		else:
			view=VIEWS[z].new()
			add_child(view)
			view.build(ground)
		rooms[z]=view
		var c:=Node3D.new()
		view.add_child(c)
		entrances[z]=c
		markers(z,c)
		var env:=Environment.new()
		env.background_mode=Environment.BG_COLOR
		env.background_color=Color({2:'829eaf',5:'607c8a',6:'3e4468'}[z])
		env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color=Color({2:'bccddc',5:'bdd6e5',6:'b7b9eb'}[z])
		env.ambient_light_energy=.66
		env.fog_enabled=true
		env.fog_density=.0028
		env.fog_light_energy=.54
		env.fog_light_color=Color({2:'ffd3a8',5:'fac98d',6:'aab2ff'}[z])
		ground.grade(env,cinema)
		skies[z]=env
	return rooms[z]

# Start (or continue) building the room behind the nearest gate within PREFETCH metres,
# spending at most BUDGET_MS per frame. A room the ant walks away from is dropped again.
func prepare(s:Variant)->void:
	var t0:=Time.get_ticks_usec()
	var want:=-1
	if not s.inside and not s.lake.riding:
		for g:Array in A.GATES.get(A.gate_zone(s),[]):
			if g[2] in VIEWS and not rooms.has(g[2]) and s.at(g[1],PREFETCH):
				want=g[2]
				break
	for z:int in preparing.keys()+prepared.keys():
		if z!=want and not s.at(_gate_to(s,z),PREFETCH*1.6):
			var job:Dictionary=preparing[z] if preparing.has(z) else prepared[z]
			job.view.queue_free()
			preparing.erase(z)
			prepared.erase(z)
	if want>=0 and not prepared.has(want):
		if not preparing.has(want):
			var view:Node3D=VIEWS[want].new()
			view.visible=false
			add_child(view)
			preparing[want]={'view':view,'steps':view.build_steps(ground),'i':0}
		var job:Dictionary=preparing[want]
		var deadline:=t0+int(BUDGET_MS*1000.0)
		while job.i<job.steps.size():
			(job.steps[job.i] as Callable).call()
			job.i+=1
			if Time.get_ticks_usec()>=deadline: break
		if job.i>=job.steps.size():
			preparing.erase(want)
			prepared[want]=job
			if ready_hook.is_valid(): ready_hook.call(job.view)
	last_ms=(Time.get_ticks_usec()-t0)*.001

func _gate_to(s:Variant,z:int)->Vector2:
	for g:Array in A.GATES.get(A.gate_zone(s),[]):
		if g[2]==z: return g[1]
	return Vector2.INF

func discard_prepared()->void:
	for job:Dictionary in preparing.values()+prepared.values(): job.view.queue_free()
	preparing.clear()
	prepared.clear()

func cinematic(on:bool)->void:
	cinema=on
	for env:Environment in skies.values(): ground.grade(env,on)
	light.shadow_blur=0.9 if on else 1.2
	if film!=null: film.material.set_shader_parameter('cine',1.0 if on else 0.0)

func ring_bell(parent:Node3D,q:Vector2,z:int)->void:
	var root:=Node3D.new()
	parent.add_child(root)
	root.position=Vector3(q.x,0,q.y)
	ground.cyl(root,Vector3(0,.03,0),1.4,.07,'335261')
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color('d68b37')
	mat.metallic=.64
	mat.roughness=.27
	mat.emission_enabled=true
	mat.emission=Color('c8842b')
	mat.emission_energy_multiplier=.38
	var loop:=TorusMesh.new()
	loop.inner_radius=.67
	loop.outer_radius=.87
	var handle:MeshInstance3D=ground.piece(root,loop,Vector3(0,.6,0),Vector3.ONE,'ffda84')
	handle.material_override=mat
	handle.rotation.x=PI*.5
	bell_parts.append(handle)
	var stone:MeshInstance3D=ground.orb(root,Vector3(.62,.25,.24),Vector3(1.14,.81,.84),'65433c')
	lamps.append(stone)
	var ring:=TorusMesh.new()
	ring.inner_radius=.93
	ring.outer_radius=.97
	rings.append(ground.piece(root,ring,Vector3(0,.09,0),Vector3.ONE,'69e5ef',.6))
	for i in 6:
		var a:=i*TAU/6
		ground.orb(root,Vector3(cos(a),.17,sin(a)),Vector3(.26,.5,.27),'80dcd2' if z==1 else 'e5ce85',.2)

func markers(z:int,c:Node3D)->void:
	var all:=Node3D.new()
	c.add_child(all)
	pads[z]=all
	for g:Array in A.GATES[z]:
		var q:Vector2=g[1]
		var col:String=COLORS[g[2]]
		var frame:=Node3D.new()
		c.add_child(frame)
		frame.position=Vector3(q.x,0,q.y)
		var dir:Vector2=q.normalized()
		if z in [1,4]: dir=Vector2.DOWN if g[0]=='to_house' else Vector2.UP
		frame.rotation.y=atan2(dir.x,dir.y)
		for i in [-1,1]:
			var x:=float(i)*1.73
			ground.rod(frame,Vector3(x,0,0),Vector3(.91*x,2.25,0),.15,'483928')
			ground.rod(frame,Vector3(.91*x,2.25,0),Vector3(0,2.92,0),.15,'ac793f')
			ground.orb(frame,Vector3(x,.52,0),Vector3(.43,.9,.45),col,.6)
			ground.orb(frame,Vector3(.91*x,2.24,0),Vector3.ONE*.37,col,.7)
		for j in 2:
			var ring:=TorusMesh.new()
			ring.inner_radius=1.25-j*.36
			ring.outer_radius=1.31-j*.36
			ground.piece(frame,ring,Vector3(0,.065,0),Vector3.ONE,col,.44)
		var badge:=Label3D.new()
		frame.add_child(badge)
		badge.font=font
		badge.font_size=53
		badge.outline_size=13
		badge.pixel_size=.0085
		badge.modulate=Color(col)
		badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		badge.position=Vector3(0,3.45,0)
		badge.double_sided=true
		map_points.append([badge,g[0],z,q])
		var via:Vector2={1:Vector2(0,18),4:Vector2(-16,5),2:Vector2(0,4),5:Vector2(0,2),6:Vector2(-2,4)}[z]
		if z==1 and g[2]==6: via=Vector2(68,-19)
		for j in 18:
			var pos:=via.lerp(q,(j+.5)/18)
			ground.orb(all,Vector3(pos.x,.16,pos.y),Vector3(.18,.14,.18),col,.56)

func sync(s:Variant,t:float,cam:Camera3D,ui:Variant,dt:float=1.0/60.0)->void:
	var z:int=s.zone
	var cap:=(0 if z==0 else 1)+(0 if s.low_fx or s.inside or s.deep or s.atlas.sea.active else 1)
	if current!=z or budget!=cap:
		budget=cap
		if rooms.has(current): rooms[current].visible=false
		current=z
		if z!=0: get_room(z).visible=true
		trim(cap)
	prepare(s)
	film.visible=not s.low_fx
	if film.visible:
		film.material.set_shader_parameter('tone',Vector3(.96,1.01,1.04) if s.deep else Vector3(1.015,1.0,.99))
		film.material.set_shader_parameter('warmth',.75 if z in [2,5] else 0.0)
	light.visible=z!=0
	highlight.visible=z!=0 and not s.low_fx
	highlight.position=Vector3(s.p.x,1.85,s.p.y)
	for k:int in pads: pads[k].visible=s.sense
	for row:Array in map_points:
		if row[2]!=A.gate_zone(s): continue
		var caption:String=ui.text(row[1])
		if row[0].text!=caption: row[0].text=caption
		row[0].visible=s.at(row[3],15.0 if s.sense else 8.5)
	for i in bell_parts.size():
		bell_parts[i].position.y=.48 if s.atlas.bell=='' else .94
		lamps[i].position.x=.62 if s.atlas.bell=='' else 1.67
		rings[i].scale=Vector3.ONE*(.48+fmod(t*1.6,1.15))
		rings[i].visible=s.sense or s.atlas.pulse>0.0 or s.atlas.bell==''
	if z==0: return
	ground.field.visible=false
	ground.nest.visible=false
	ground.sun.visible=false
	ground.mote_mat.set_shader_parameter('amount',0.0)
	cam.environment=skies[z]
	light.shadow_enabled=not s.low_fx
	light.rotation_degrees=Vector3(-39,-26 if z==2 else 32,0)
	light.light_color=Color({2:'fff1d2',5:'ffd299',6:'ffbf94'}[z])
	light.light_energy={2:0.81,5:1.08-.8*A.Yard.dark(s.seconds),6:.68}[z]
	rooms[z].sync(s,t,dt)
