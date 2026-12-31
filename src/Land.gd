extends Node3D
const W=preload('res://src/World.gd')
const Meadow=preload('res://src/Meadow.gd')
const GroundScatter=preload('res://src/GroundScatter.gd')
const Look=preload('res://src/MacroLook.gd')
const Tex=preload('res://src/MacroTex.gd')
var field:=Node3D.new()
var nest:=Node3D.new()
var clutch:=Node3D.new()
var larva:=Node3D.new()
var egg:MeshInstance3D
var cocoon:MeshInstance3D
var web:=Node3D.new()
var basin:MeshInstance3D
var brood:Node3D
var disk:MeshInstance3D
var rune:=Node3D.new()
var seedling:MeshInstance3D
var dew:=Node3D.new()
var plug:=Node3D.new()
var water_line:=Node3D.new()
var rng:=RandomNumberGenerator.new()
var mats:Dictionary={}
var paths:=Node3D.new()
var traces:=Node3D.new()
var crumbs:=Node3D.new()
var pact_marks:Node3D
const TrailView=preload('res://src/NovaTrail.gd')
var care_view:TrailView
var pact_scent:Node3D
var pact_band:Node3D

func build_pact()->void:
	pact_marks=Node3D.new()
	pact_scent=Node3D.new()
	pact_band=Node3D.new()
	for part in [pact_marks,pact_scent,pact_band]: field.add_child(part)
	var scatter:=RandomNumberGenerator.new()
	scatter.seed=7401
	var tan:=W.COOKIE.direction_to(W.RED)
	var normal:=tan.orthogonal()
	# Solid food flecks at the former biscuit; paired marks narrow toward the red gate.
	for j in 32:
		var t:=float(j)/32.0
		var center:=W.COOKIE.lerp(W.RED,t)
		var breadth:=1.05 if j<4 else .24
		var q:=center+normal*scatter.randf_range(-breadth,breadth)
		var r:=scatter.randf_range(.056,.17)*(1.8 if j<4 else 1.0)
		var chip:=orb(pact_marks,xyz(q,r*.24),Vector3(r*1.5,r*.76,r),['bf8546','e8bc77','955023'][j%3])
		chip.rotation.y=scatter.randf_range(0,TAU)
		if j%2==0:
			var spot:=orb(pact_scent,xyz(center,.13),Vector3(.12,.07,.34),'ffc568',.82)
			spot.rotation.y=atan2(tan.x,tan.y)
	for side in [-1,1]:
		var leaf:=orb(pact_band,Vector3(0,.64,.1*side),Vector3(.12,.06,.29),'ffbc5c',.22)
		leaf.rotation.x=side*.58

func sync_pact(s:W)->void:
	pact_marks.visible=W.A.Pact.pending(s) and s.at(W.COOKIE,34)
	pact_band.visible=pact_marks.visible and s.atlas.pact.stage!='none'
	pact_scent.visible=pact_marks.visible and s.sense and s.known.has('rp_tracks')
	if pact_band.visible: pact_band.position=xyz(W.A.Pact.pos(s.atlas.pact),.06+.035*sin(tick*3))
	if pact_scent.visible:
		for j in pact_scent.get_child_count():
			var mark:Node3D=pact_scent.get_child(j)
			mark.position.y=.12+.075*sin(tick*4-j)
			mark.visible=not s.low_fx or j%2==0
var channel:=Node3D.new()
var crystals:=Node3D.new()
var droplets:=Node3D.new()
const Rain=preload('res://src/RainFx.gd')
var splash:MultiMeshInstance3D
var sky:Environment
var sun:=DirectionalLight3D.new()
var meadow:=Meadow.new()
var tick:=0.0
var _skym:ProceduralSkyMaterial
var mote_mat:ShaderMaterial
var _orb_mesh:SphereMesh
var _rod_mesh:CylinderMesh
var _cyl_mesh:CylinderMesh

func mat(hex:String, glow:float=0.0) -> StandardMaterial3D:
	var id:=hex+str(glow)
	if not mats.has(id):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(hex)
		m.roughness=0.76
		if glow>0:
			if glow>0.3 and Color(hex).get_luminance()>0.9:
				push_warning("Land.mat bright prop: hex="+hex+" glow="+str(glow))
			m.emission_enabled=true
			m.emission=Color(hex).darkened(0.16)
			m.emission_energy_multiplier=minf(glow,0.5)
			m.roughness=0.46
			m.metallic_specular=0.28
		if hex.length()==8: m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mats[id]=m
	return mats[id]

func piece(parent:Node, shape:Mesh, loc:Vector3, size:Vector3, color:String, glow:float=0) -> MeshInstance3D:
	var v:=MeshInstance3D.new()
	v.mesh=shape
	v.material_override=mat(color,glow)
	parent.add_child(v)
	v.position=loc
	v.scale=size
	if glow>0: v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return v

func orb(parent:Node,loc:Vector3,size:Vector3,color:String,glow:float=0) -> MeshInstance3D:
	if _orb_mesh==null:
		_orb_mesh=SphereMesh.new()
		_orb_mesh.radial_segments=14
		_orb_mesh.rings=7
	return piece(parent,_orb_mesh,loc,size,color,glow)

func cyl(parent:Node,loc:Vector3,r:float,h:float,color:String,glow:float=0) -> MeshInstance3D:
	if _cyl_mesh==null:
		_cyl_mesh=CylinderMesh.new()
		_cyl_mesh.radial_segments=32
		_cyl_mesh.rings=1
	return piece(parent,_cyl_mesh,loc,Vector3(r*2,h/2,r*2),color,glow)

func rod(parent:Node,a:Vector3,b:Vector3,r:float,color:String,glow:float=0) -> MeshInstance3D:
	var v:=piece(parent,rodmesh(),(a+b)*0.5,Vector3.ONE,color,glow)
	v.quaternion=Quaternion(Vector3.UP,a.direction_to(b))
	v.scale=Vector3(2*r,a.distance_to(b)/2,2*r)
	return v

func xyz(q:Vector2,h:float=0) -> Vector3: return Vector3(q.x,W.height(q)+h,q.y)

func build(seed_number:int) -> void:
	rng.seed=seed_number
	add_child(field)
	add_child(nest)
	field.add_child(meadow)
	var locations:Array[Vector2]=[W.HOME,W.WEB,W.COOKIE,W.CAP,W.CRYSTAL,W.RED,W.POOL,W.STEM,W.RAMP_END,Vector2(-9,0),Vector2(-9,-5),Vector2(-9,5),Vector2(1,12),Vector2(-5,15),Vector2(8,16),Vector2(13,15),Vector2(18,12),Vector2(23,9),Vector2(28,7),Vector2(33,5),Vector2(36,-4),Vector2(33,-6),Vector2(36,0),Vector2(39,-5),Vector2(-5,23),Vector2(20,13),Vector2(69,-12),Vector2(-35,13),Vector2(-30,13),Vector2(-25,13),Vector2(-20,14),Vector2(-15,15),Vector2(-10,16)]
	locations.append_array([W.A.Eco.SITE,W.A.Climb.START,W.A.Climb.FINISH,W.Tunnel.SURF])
	locations.append_array(W.A.Storm.SITES)
	locations.append_array([W.A.Council.SPRING,W.A.Council.STONE,W.A.Council.GAP,W.A.Council.BLACK_HOME,W.A.Council.NORTH])
	# Reserve the wet crossing and the fork for the carriers, including the camera approach.
	locations.append_array([W.A.Council.POST,Vector2(6,10),Vector2(6,5),Vector2(7,-1),Vector2(9,-8),Vector2(9,-13),Vector2(19,-11),Vector2(16,-13)])
	meadow.build(seed_number,locations)
	print('Garden triangles (foliage): ',meadow.triangle_count)
	for part in [paths,traces,rune,crumbs,channel,crystals,droplets,dew,plug,water_line]: field.add_child(part)
	# The web hangs over World.WEB (1,0), which is inside the nest bowl. It was parented to the field,
	# and the field is hidden while the player is inside, so the web the spider beat stands on was
	# never drawn where the player meets it: nova crossed to it and was caught in an empty nest.
	# Land itself is never hidden, so the web keeps its position and stays drawable indoors.
	add_child(web)
	var scatter:=GroundScatter.new()
	field.add_child(scatter)
	scatter.build(seed_number, 1.0, func(q: Vector2) -> float: return W.height(q))
	print('Ground scatter instances: ',scatter.instance_total())
	sky=Environment.new()
	var world:=WorldEnvironment.new()
	world.environment=sky
	add_child(world)
	sky.background_mode=Environment.BG_SKY
	sky.sky=Sky.new()
	var sky_mat:=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color('2f86b2')
	sky_mat.sky_horizon_color=Color('bbdee2')
	sky_mat.ground_horizon_color=Color('e9c987')
	sky.sky.sky_material=sky_mat
	_skym=sky_mat
	sky_mat.sun_angle_max=28.0
	sky_mat.sun_curve=0.12
	sky_mat.sky_curve=0.2
	sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color=Color('fff1d7')
	sky.fog_enabled=true
	sky.fog_light_color=Color('ffe1a6')
	sky.fog_sun_scatter=0.14
	sky.fog_aerial_perspective=0.18
	grade(sky,false)
	sky.adjustment_saturation=1.14
	sky.glow_enabled=false
	sky.glow_intensity=0.5
	sky.glow_hdr_threshold=1.0
	sky.glow_blend_mode=Environment.GLOW_BLEND_MODE_SOFTLIGHT
	add_child(sun)
	sun.rotation_degrees=Vector3(-39,-41,0)
	sun.light_color=Color('ffdca8')
	sun.shadow_enabled=true
	sun.shadow_blur=1.2
	sun.shadow_opacity=0.86
	sun.light_specular=1.25
	sun.shadow_normal_bias=1.15
	sun.shadow_bias=0.04
	sun.directional_shadow_max_distance=24.0
	sun.directional_shadow_fade_start=0.62
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	night_fill=OmniLight3D.new()
	night_fill.light_color=Color('9eb6ff')
	night_fill.light_energy=0.0
	night_fill.omni_range=9.5
	night_fill.shadow_enabled=false
	add_child(night_fill)
	fire_glow=OmniLight3D.new()
	fire_glow.light_color=Color('ffd27a')
	fire_glow.light_energy=0.0
	fire_glow.omni_range=6.5
	fire_glow.shadow_enabled=false
	add_child(fire_glow)
	make_nest()
	nest_detail()
	make_bridge()
	make_motes()
	make_web()
	make_cap()
	make_trails()
	make_sites()
	make_near_food()

func arch(parent:Node,pos:Vector3,stone:String) -> void:
	# The doorway is the biggest thing the camera sees in the nest and it was thirteen copies of one
	# sphere in one colour, which is what made it read as two smooth columns rather than as stacked
	# stone. The stones now differ in tone, in size and in how far forward they sit, so the joints
	# between them are visible from the play distance.
	var tones:=[stone,'7d4a2d','a4693f','6b3f28']
	# Its own stream: drawing from the world's rng here would shift every draw after it and move the
	# whole nest, which is not a change this is allowed to make.
	var local:=RandomNumberGenerator.new()
	local.seed=3389
	for i in 13:
		var a:=PI*i/12.0
		var rock:=orb(parent,pos+Vector3(1.9*cos(a),2.4*sin(a),local.randf_range(-0.16,0.16)),Vector3(1.5,1.3,1.5)*rng.randf_range(0.80,1.26),tones[i%4])
		rock.rotation.z=a+local.randf_range(-0.12,0.12)
	for i in [-1,1]:
		for k in 3: orb(parent,pos+Vector3(i*(1.75+0.24*k),0.55+0.23*k,0.66),Vector3(0.26,0.46,0.24),'c8e07a',0.35)

# The nest floor is a perfectly flat plane with one texture on it, and from the play distance the
# middle of the nest reads as an empty orange field between the player and the walls. Tone alone did
# not fix it, and neither did smooth spheres: a dome of one colour and one clean outline is a
# primitive with a material, not soil. What reads as dry earth is a shape that is wider than it is
# tall, with a rim that is not a circle, a surface that is not smooth, and colour that moves across
# it. So the mesh is built here: a dome whose radius and height are both pushed around by noise, its
# rim left ragged and sunk into the floor, and a vertex colour that runs from damp dark at the base
# to dry pale on top, with patches of both.
func _mound_mesh(local:RandomNumberGenerator, w:float, h:float) -> ArrayMesh:
	var seg:=20
	var rings:=5
	var n:=FastNoiseLite.new()
	n.seed=local.randi()
	n.frequency=0.9
	var lo:=Color('5e3a26')
	var hi:=Color('8f6242')
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts:=[]
	var cols:=[]
	for i in range(rings+1):
		var t:=float(i)/float(rings)
		var rr:=w*sin(t*PI*0.5)
		var yy:=h*cos(t*PI*0.5)
		for j in range(seg):
			var a:=TAU*float(j)/float(seg)
			var k:=1.0+n.get_noise_2d(cos(a)*4.0,sin(a)*4.0+t*6.0)*0.26
			var r2:=rr*k
			var y2:=yy*(1.0+n.get_noise_2d(cos(a)*6.0+11.0,sin(a)*6.0+t*3.0)*0.30)
			if i==rings:
				# The rim is not a circle and does not stop at the floor: a clean arc where the
				# mound meets the ground is the thing that reads as a placed object.
				r2=rr*(0.86+0.28*absf(n.get_noise_2d(cos(a)*3.0+31.0,sin(a)*3.0)))
				y2=-h*0.18
			var c:=lo.lerp(hi,clampf(y2/maxf(h,0.001),0.0,1.0))
			c=c.lerp(hi,n.get_noise_2d(cos(a)*9.0+57.0,sin(a)*9.0+t*8.0)*0.45+0.45)
			pts.append(Vector3(cos(a)*r2,y2,sin(a)*r2))
			cols.append(c)
	for i in range(rings):
		for j in range(seg):
			var j2:=(j+1)%seg
			var a0:=i*seg+j
			var a1:=i*seg+j2
			var b0:=(i+1)*seg+j
			var b1:=(i+1)*seg+j2
			for v in [a0,b1,a1,a0,b0,b1]:
				st.set_color(cols[v])
				st.add_vertex(pts[v])
	st.generate_normals()
	return st.commit()

# A block of the wall is a sphere, so its own UVs run top to bottom: a striped texture on it comes
# out as level beds wrapping the block, which is how excavated earth actually breaks. This replaces
# trying to model the beds as rings of geometry: rings have to stand proud to be seen at all, and
# anything standing proud that far out reads as a shelf hung on the wall, not as a layer in it.
func strata_texture() -> ImageTexture:
	const W:=48
	const H:=256
	var img:=Image.create(W,H,false,Image.FORMAT_RGBA8)
	var r:=RandomNumberGenerator.new()
	r.seed=5521
	var starts:=[]
	var values:=[]
	var y:=0
	while y<H:
		var th:=r.randi_range(22,58)
		starts.append(y)
		values.append(r.randf_range(0.34,1.0))
		y+=th
	var n:=FastNoiseLite.new()
	n.seed=9137
	n.frequency=0.05
	for yy in H:
		var band:=0
		for k in starts.size():
			if yy>=int(starts[k]): band=k
		var v:float=values[band]
		for xx in W:
			# The seam between two beds wanders: a perfectly level line is a drawn line.
			var wob:=n.get_noise_2d(xx*2.0,yy*0.30)*0.07
			var c:=clampf(v+wob,0.0,1.0)
			# The block is a sphere lying on its side of the floor: the floor cuts it at the
			# equator, so the rows just above the middle of this map are the foot of the wall. That
			# foot is where the corner of a burrow holds its shadow, and darkening it is what stops
			# the wall and the floor meeting on a clean line.
			var t:=float(yy)/float(H)
			if t>0.36 and t<0.52:
				c*=lerpf(1.0,0.34,(t-0.36)/0.16)
			img.set_pixel(xx,yy,Color(c,c,c))
	return ImageTexture.create_from_image(img)

# One material per wall tone, sharing the one strata texture. The colour is pushed above the plain
# tone because the texture only ever multiplies downward: the bed that shows at full brightness has
# to land on the colour the wall used to be.
func wall_materials(tones:Array) -> Array:
	var tex:=strata_texture()
	var out:=[]
	for hex in tones:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(hex)*1.5
		m.albedo_texture=tex
		m.roughness=0.9
		m.uv1_scale=Vector3(1.0,1.0,1.0)
		out.append(m)
	return out

# The wall meets the floor on a clean line all the way round, and that line is what gives the room
# away as geometry: earth does not stop at an edge, it spills. This lays a talus of broken rock and
# soil at the foot of the wall, biggest pieces nearest the wall, so the base is buried in debris
# instead of cut off by the floor. Its own stream, so the rest of the nest keeps its layout.
func make_wall_talus() -> void:
	var local:=RandomNumberGenerator.new()
	local.seed=8842
	var tones:=['6b4232','7d4c37','5a3527','8a6a4e','4a2b20']
	for i in 52:
		var a:=TAU*i/52.0
		var dir:=Vector3(cos(a),0,sin(a)*0.965).normalized()
		for j in local.randi_range(4,6):
			var off:=local.randf_range(-0.17,0.17)
			var d:=local.randf_range(6.0,7.3)
			var p:=dir.rotated(Vector3.UP,off)*d
			var sz:=local.randf_range(0.13,0.34)
			# One bigger piece per stretch of wall, so the debris has weight instead of reading as
			# gravel scattered by the same hand.
			if j==0: sz*=local.randf_range(1.6,2.3)
			var rock:=orb(nest,Vector3(p.x,sz*0.26,p.z),Vector3(sz,sz*local.randf_range(0.55,0.85),sz*local.randf_range(0.8,1.35)),tones[(i+j)%5])
			rock.rotation.y=local.randf_range(0,TAU)
			rock.rotation.z=local.randf_range(-0.25,0.25)

# The roof of a burrow is not a smooth lid: roots come down through it and hang, and they are the
# only thing that reads as a ceiling from a camera that looks down. They hang from the upper wall
# just inside its face, at different lengths and slightly off vertical, with a few short fibres off
# each one, so the top of the frame stops being flat brown.
func make_ceiling_roots() -> void:
	var local:=RandomNumberGenerator.new()
	local.seed=1974
	var tones:=['6f5233','5c4429','7d6039']
	for i in 16:
		var a:=TAU*(float(i)+local.randf_range(-0.30,0.30))/16.0
		var d:=local.randf_range(5.4,7.0)
		var base:=Vector3(cos(a)*d,0.0,sin(a)*d*0.92)
		for j in local.randi_range(1,3):
			var top:=base+Vector3(local.randf_range(-0.5,0.5),local.randf_range(5.2,7.4),local.randf_range(-0.5,0.5))
			var ln:=local.randf_range(1.6,3.6)
			var tip:=top+Vector3(local.randf_range(-0.35,0.35),-ln,local.randf_range(-0.35,0.35))
			var mid:=top.lerp(tip,0.5)+Vector3(local.randf_range(-0.18,0.18),0,local.randf_range(-0.18,0.18))
			var col:String=tones[(i+j)%3]
			rod(nest,top,mid,0.030,col)
			rod(nest,mid,tip,0.016,tones[(i+j+1)%3])
			for k in local.randi_range(1,2):
				var off:=mid.lerp(tip,local.randf_range(0.15,0.6))
				var tw:=off+Vector3(local.randf_range(-0.3,0.3),-local.randf_range(0.15,0.5),local.randf_range(-0.3,0.3))
				rod(nest,off,tw,0.009,col)

func make_soil_mounds() -> void:
	var local:=RandomNumberGenerator.new()
	local.seed=5150
	# Four sizes rather than one: a field of identical domes is a pattern, and a pattern reads as
	# something placed by the game rather than as ground.
	var sizes:=[0.26,0.36,0.48,0.66]
	var straw:=['c9a45c','b08f4e','d8bb7d']
	for i in 18:
		var w:float=sizes[i%4]*local.randf_range(0.88,1.12)
		var h:=w*local.randf_range(0.34,0.48)
		# Kept inside the shot: the camera looks down -Z from around the middle of the nest, so the
		# ground it can actually see is a band ahead of the player, not a ring around the middle.
		var p:=Vector3(local.randf_range(-6.2,6.2),0.0,local.randf_range(-5.6,1.6))
		if p.length()<1.7: p*=1.9
		var m:=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		m.roughness=0.97
		var mound:=MeshInstance3D.new()
		mound.mesh=_mound_mesh(local,w,h)
		mound.material_override=m
		nest.add_child(mound)
		mound.position=p
		mound.rotation.y=local.randf_range(0,TAU)
		# Small things around the base: gravel and a few dry stalks. This is what says "soil" more
		# than the mound itself does.
		for j in local.randi_range(4,6):
			var sa:=local.randf_range(0,TAU)
			var sr:=w*local.randf_range(0.95,1.35)
			var sz:=local.randf_range(0.06,0.15)
			orb(nest,p+Vector3(cos(sa)*sr,sz*0.35,sin(sa)*sr),Vector3(sz,sz*0.65,sz*local.randf_range(0.8,1.4)),['8a6a4e','9b7a58','75543c'][j%3])
		for j in local.randi_range(1,3):
			var sa:=local.randf_range(0,TAU)
			var sr:=w*local.randf_range(0.8,1.2)
			var base:=p+Vector3(cos(sa)*sr,0.02,sin(sa)*sr)
			rod(nest,base,base+Vector3(local.randf_range(-0.25,0.25),local.randf_range(0.12,0.26),local.randf_range(-0.25,0.25)),0.012,straw[j%3])

func make_nest() -> void:
	var floor_mi := cyl(nest,Vector3(0,-0.2,0),12,0.4,'7d4735')
	# The nest floor is most of what the player sees in the first frame, and it used to be one flat
	# brown colour with no grain at all: at gameplay distance the ground read as paint rather than
	# soil. A triplanar detail map, at a scale that survives the mip chain at that distance, puts the
	# texture back without touching a single source asset.
	var soil: Dictionary = Tex.maps('soil')
	var fm := StandardMaterial3D.new()
	# The detail map multiplies the colour, so a mid-grey photo against the old flat brown lands
	# about 2.5x darker than the floor used to be and the ground stops matching its own walls. The
	# colour is scaled back up so the texture changes the surface, not the tone of the room.
	fm.albedo_color = Color('7d4735') * 3.9
	fm.albedo_texture = soil.albedo
	fm.roughness = 0.92
	fm.roughness_texture = soil.rough
	fm.normal_enabled = true
	fm.normal_texture = soil.normal
	fm.normal_scale = 0.9
	fm.uv1_triplanar = true
	fm.uv1_scale = Vector3(11.0, 11.0, 11.0)
	fm.uv1_triplanar_sharpness = 5.0
	floor_mi.material_override = fm
	make_soil_mounds()
	# The walls are the largest surface in the frame and they were single smooth blobs of one tone,
	# which is most of why the shot read as unfinished. Real excavated earth is bedded: it goes down
	# in layers, and each layer catches the light differently from the one above it. Every block gets
	# four beds, sitting a little proud of its own surface and following its curve, so the layers run
	# level around the room instead of banding each blob separately.
	var wall_tones:=['60362b','744735','4f2d26','86553a']
	var wall_mats:=wall_materials(wall_tones)
	for i in 52:
		var a:=TAU*i/52.0
		var pos:=Vector3(8.5*cos(a),0,8.2*sin(a))
		var block:=orb(nest,pos,Vector3(3.4,rng.randf_range(6,10),3.5),wall_tones[i%4])
		block.rotation.y=-a
		block.material_override=wall_mats[i%4]
		for j in 4:
			orb(nest,pos*0.8+Vector3(0,rng.randf_range(0,2.2),0),Vector3(0.35,0.78,0.34)*rng.randf_range(0.32,1.16),'ffa950' if j==1 else '9b6144',0.73 if j==1 else 0.0)
	make_wall_talus()
	make_ceiling_roots()
	nest.add_child(clutch)
	clutch.position=Vector3(3.35,.28,.57)
	egg=orb(clutch,Vector3.ZERO,Vector3(.43,.57,.42),'e8d9b4',.18)
	clutch.add_child(larva)
	for j in 5:
		orb(larva,Vector3(.18*(j-2),.07*sin(j*.9),0),Vector3(.34,.38,.33),'ffe4ac' if j<4 else 'bd773c',.21)
	cocoon=orb(clutch,Vector3.ZERO,Vector3(.95,.46,.48),'d59659',.28)
	for j in 7:
		var a:=TAU*j/7
		orb(clutch,Vector3(.64*cos(a),-.15,.44*sin(a)),Vector3(.19,.17,.19),'7fd8c4',.18)
	arch(nest,Vector3(0,0,-5.9),'935936')
	orb(nest,Vector3(0,0,-6.45),Vector3(3.1,4.3,0.84),'e8dcc0',0.0)
	for i in 14:
		orb(nest,Vector3(3+rng.randf_range(-1,1),0.14,rng.randf_range(-1.5,0.8)),Vector3(0.33,0.31,0.57),'ffdbac',0.2)
	make_store_pile()
	for x in [-3,3,0]:
		var light:=OmniLight3D.new()
		nest.add_child(light)
		light.position=Vector3(x,1.8,-5 if x==0 else 0)
		light.light_color=Color('ffca73') if x else Color('fffcca')
		light.light_energy=2.7
		light.omni_range=6
	for q in [W.HOME,W.RED]:
		cyl(field,xyz(q,0.02),1.35,0.07,'351b16')
		for i in 17:
			if i in [12,13,14]: continue
			var a:=TAU*i/17.0
			orb(field,xyz(q)+Vector3(cos(a)*1.5,0.05,sin(a)*1.5),Vector3(0.9,rng.randf_range(0.4,1.15),0.9),'864624' if q==W.RED else '60462f')

var store_blocks: Array = []
var _store_shown := -1
var _drop_block: Node3D = null
var _drop_from := 0.0
var _drop_at := -100000

# The pale blocks in the nest were fourteen identical cubes on a rigid 4x4 grid, each turned by the
# same step, which read as game blocks rather than as part of the nest. They also sat exactly where
# the game already sends the player: World.STORE is (-3,1) and the nest hint says the stores are on
# the left. So the pile is that store, and how much of it the player can see is the stock level, not
# decoration: a full nest stands tall, a raided one is down to the floor.
func make_store_pile() -> void:
	var tones:=['e6d3b4','f0e2c7','d9c39c','cbb08a']
	var local:=RandomNumberGenerator.new()
	local.seed=7717
	# The spot stays marked when the pile is empty: a bare floor says "nothing here", a worn ring
	# says "the store is empty". The ring never hides; only the blocks above it follow the stock.
	var ring:=MeshInstance3D.new()
	var tm:=TorusMesh.new()
	tm.inner_radius=0.52
	tm.outer_radius=0.68
	tm.rings=10
	tm.ring_segments=8
	ring.mesh=tm
	ring.material_override=mat('5f3325')
	nest.add_child(ring)
	ring.position=Vector3(-4.17,0.02,0.97)
	var y:=0.14
	for tn in [6,5,4,3]:
		var t:int=tn
		for i in t:
			var a:=TAU*i/float(t)+t*0.7
			var rad:=0.34*(1.0-0.24*(y-0.14)/0.24)
			var sz:=local.randf_range(0.26,0.38)
			var p:=Vector3(-4.17+cos(a)*rad,y+local.randf_range(-0.02,0.02),0.97+sin(a)*rad*0.92)
			var b:=piece(nest,BoxMesh.new(),p,Vector3(sz*local.randf_range(0.86,1.14),sz*local.randf_range(0.72,1.0),sz*local.randf_range(0.86,1.14)),tones[local.randi()%4])
			b.rotation=Vector3(local.randf_range(-0.08,0.08),local.randf_range(0,TAU),local.randf_range(-0.08,0.08))
			store_blocks.append(b)
		y+=0.24

func set_store(count:int) -> void:
	# The pile used to hold twelve slots because the opening starts with twelve in the pantry - so the
	# very first delivery in the game added a block nobody could see, and the store looked full
	# before the player had done anything. Eighteen slots now, four layers, so a delivery adds a
	# block the player watches land.
	var want:=clampi(count,0,store_blocks.size())
	if want==_store_shown: return
	var grew: bool = _store_shown >= 0 and want > _store_shown
	_store_shown=want
	for i in store_blocks.size():
		(store_blocks[i] as Node3D).visible=i<want
	# The newest block drops in from just above its place and settles. Swelling the whole pile read
	# as broken geometry - the neighbours clipped into each other - while one block arriving is the
	# thing the player is actually being told: the store grew by one.
	if grew:
		var b:Node3D=store_blocks[want-1]
		_drop_block=b
		_drop_from=b.position.y+0.85
		_drop_at=Time.get_ticks_msec()
		b.position.y=_drop_from

var ramp_mat:=ShaderMaterial.new()
var night_fill:OmniLight3D
var fire_glow:OmniLight3D
func bark_texture()->ImageTexture:
	# Tileable fibres with a bent grain. Generated once, shared by the three faces.
	const N:=128
	var img:=Image.create(N,N,false,Image.FORMAT_RGBA8)
	var heights:=PackedFloat32Array()
	heights.resize(N*N)
	var random:=RandomNumberGenerator.new()
	random.seed=22701
	for y in N:
		var v:=TAU*y/N
		for x in N:
			var u:=TAU*x/N
			var bend:=u+.055*sin(v*2.0+u*4.0)+.11*sin(v+u*2.0)
			var rings:=.5+.5*cos(12.0*bend+.7*sin(4.0*u+v))
			var flakes:=.09*sin(31.0*bend+3.0*v)+.055*sin(43.0*u+v*7.0)
			heights[y*N+x]=clampf(.36+.35*rings+flakes-.25*pow(1.0-rings,7.0)+random.randf_range(-.09,.09),.0,1.0)
	for y in N:
		for x in N:
			var u:=TAU*x/N
			var v:=TAU*y/N
			var dx:=heights[y*N+(x+1)%N]-heights[y*N+(x+N-1)%N]
			var dy:=heights[((y+1)%N)*N+x]-heights[((y+N-1)%N)*N+x]
			var moss:=.43+.24*sin(3.0*u+2.0*v)+.17*sin(u-4.0*v)+.13*sin(7.0*u+5.0*v)
			img.set_pixel(x,y,Color(heights[y*N+x],.5-dx*.56,.5-dy*.35,moss))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func make_bridge() -> void:
	var surf:=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [-11.7,-10.3,-7.7]:
		var right:float=-10.3 if x< -11 else (-7.7 if x< -9 else -6.3)
		for z in range(-19,10):
			var a:=Vector2(x,z)
			var b:=Vector2(right,z)
			for q:Vector2 in [a,b,a+Vector2.DOWN,b,b+Vector2.DOWN,a+Vector2.DOWN]:
				surf.set_uv(Vector2((q.x+11.7)*.5,q.y*.19))
				surf.add_vertex(xyz(q,.012))
	ramp_mat.shader=preload('res://src/Bark.gdshader')
	ramp_mat.set_shader_parameter('grain_map',bark_texture())
	surf.set_material(ramp_mat)
	surf.generate_normals()
	surf.generate_tangents()
	var m:=MeshInstance3D.new()
	m.mesh=surf.commit()
	field.add_child(m)
	for i in 8:
		var x:float=-10.24+0.35*i
		for pair in [[10,1],[1,-10],[-10,-19]]:
			rod(field,xyz(Vector2(x,pair[0]),0),xyz(Vector2(x,pair[1]),0),0.04,'6c482e' if i%3 else '8d9b33')
	for i in 28:
		var q:=Vector2(rng.randf_range(-10,-8),rng.randf_range(-18,9))
		orb(field,xyz(q),Vector3(0.3,0.13,0.88),'a4b946')

func web_pt(a:float, r:float) -> Vector3:
	# A small sheet hung between two points, square to the camera the player actually gets: the view
	# crosses the nest from the right, so the web lies in the YZ plane.
	var c:=Vector3(1.0,1.0,-0.7)
	# The sheet leans as it rises instead of standing flat to the view: a web that is exactly square
	# to the camera reads as a drawn figure, and the lean is what says something pulled it tight.
	return c+Vector3(0.0,sin(a)*r,cos(a)*r*1.3)+Vector3(0.30*sin(a)*r-0.03*r,0.0,0.0)

func web_line(a0:float,r0:float,a1:float,r1:float,sag:Vector3,color:String,w:float,glow:float,steps:int) -> void:
	# Silk sags. A straight rod between two points reads as scaffold; the curve is what makes it a web.
	var prev:=web_pt(a0,r0)
	for i in range(1,steps+1):
		var t:=float(i)/float(steps)
		var p:=web_pt(lerpf(a0,a1,t),lerpf(r0,r1,t))+sag*sin(t*PI)
		rod(web,prev,p,w,color,glow)
		prev=p

func make_web() -> void:
	# Silk reads as silk because it is thin and lets the room through, not because it is bright. The
	# threads were 0.016 wide, opaque and lit, so a 7-spoke disc in the middle of the nest floor read
	# as a white wireframe dome standing on its own. Alpha is in the hex (mat() switches to
	# TRANSPARENCY_ALPHA for an 8-digit colour) and glow is 0: a web is not a light source.
	# A whole disc in the middle of an empty floor is a figure, not a web: an orb web that a spider
	# actually builds hangs in a gap between two or three things, so this one is a sector with a
	# straight frame line down its open edge, pulled out to the stone and the grass below.
	var spokes:=7
	var rad:=0.56
	var a_start:=PI*0.16
	var span:=PI*1.32
	for i in spokes:
		var a:=a_start+span*float(i)/float(spokes-1)
		web_line(a,0.03,a,rad,Vector3(0,-0.05,0),'bdb2988a',0.008,0.0,4)
	var rings:=[0.16,0.32,0.45,0.55]
	for rv in rings:
		var r:float=rv
		for i in spokes-1:
			var a0:=a_start+span*float(i)/float(spokes-1)
			var a1:=a_start+span*float(i+1)/float(spokes-1)
			var mid:=web_pt((a0+a1)*0.5,r)
			var sag:Vector3=(web_pt((a0+a1)*0.5,0.0)-mid)*0.06
			web_line(a0,r,a1,r,sag,'b3aa9270',0.006,0.0,3)
	# The frame line down the open side: straight, and heavier than the sheet, because on a real web
	# the frame is the part under tension.
	rod(web,web_pt(a_start,rad),web_pt(a_start+span,rad),0.010,'d8cfb8c2',0.0)
	# Dew hangs on the crossings, where a real web collects it. Small and few: at 0.075 these read as
	# beads of plastic on the wire.
	for i in spokes:
		var a:=a_start+span*float(i)/float(spokes-1)
		for j in [1,3]:
			var r:float=[0.16,0.32,0.45,0.55][j]
			if (i+j)%3==1: continue
			orb(web,web_pt(a,r),Vector3.ONE*0.042,'cfe4e2b0',0.0)
	# A web is stretched between things, never standing in the air: one thread runs to the nearest
	# lamp post of the descent and one to the rim of the way down, both short enough to end on the
	# object instead of trailing off across the floor.
	# Nothing tall stands within two units of World.WEB - the nearest grass is 5.5 away - so the silk
	# would have hung on air. Rather than move the web or the catch point, put what a web ties to on the
	# ground it already spans: a stone and a tuft of grass, both the sizes the meadow already grows.
	# The stone and the grass are what the web is tied to, so they live with the web: in the field they
	# were hidden indoors and the silk hung on air, which is why the whole thing read as a placed prop.
	orb(self,Vector3(1.72,0.15,0.26),Vector3(0.64,0.40,0.56),'6b5140')
	# Three flat green blades used to stand here and they were wrong twice over: a saturated green
	# that belongs to no colour in the room, and a plant growing inside a nest that is underground.
	# Nothing green grows in here. What the web actually hangs on is a dry root that broke out of the
	# soil and arched over, pale and woody, with smaller roots running out flat from the same spot.
	# It still reaches both thread ends, so the silk still ends on something.
	var root:=RandomNumberGenerator.new()
	root.seed=6612
	var root_col:='6f5233'
	var stem:=[Vector3(0.32,0.0,-1.46),Vector3(0.16,0.34,-1.52),Vector3(0.10,0.70,-1.58),Vector3(0.18,1.04,-1.62)]
	for i in 3:
		rod(self,stem[i],stem[i+1],0.052-0.013*i,root_col)
	# The bark of a dry root splits along its length, and the splits are what say wood rather than
	# paint at this size.
	for i in 3:
		var a0:Vector3=stem[i]
		var a1:Vector3=stem[i+1]
		var side:=Vector3(root.randf_range(-1,1),0,root.randf_range(-1,1)).normalized()*0.03
		rod(self,a0+side,a1+side,0.012,'6f5233')
	for i in 5:
		var a:=root.randf_range(0,TAU)
		var l:=root.randf_range(0.26,0.62)
		var b:=Vector3(0.32,0.005,-1.46)
		var mid:=b+Vector3(cos(a)*l*0.5,0.035,sin(a)*l*0.5)
		var e:=b+Vector3(cos(a)*l,0.0,sin(a)*l)
		rod(self,b,mid,0.022,root_col)
		rod(self,mid,e,0.013,'6f5233')
	# Two threads to the root, one to the stone: each ends on the body, none crosses open air.
	# The frame lines are the thickest threads on a real web, so these stay a little heavier than the
	# sheet and keep a touch more alpha: they are what says the web is tied to something.
	rod(web,web_pt(0.85*PI,rad),Vector3(0.18,1.04,-1.62),0.011,'d8cfb8c2',0.0)
	rod(web,web_pt(1.15*PI,rad),Vector3(0.11,0.70,-1.58),0.011,'d8cfb8c2',0.0)
	rod(web,web_pt(0.10*PI,rad),Vector3(1.62,0.34,0.24),0.010,'d8cfb8c2',0.0)
	seedling=orb(field,xyz(W.LURE,0.17),Vector3(0.33,0.42,0.55),'d0a03c')

func make_cap() -> void:
	var cap:=xyz(W.CAP,-0.47)
	cyl(field,cap,3,0.89,'115db4',0.1)
	cyl(field,cap+Vector3.UP*0.444,2.8,0.04,'1364ac',0.05)
	for i in 48:
		var a:=i*TAU/48.0
		var rib:=piece(field,BoxMesh.new(),cap+Vector3(2.99*cos(a),0,2.99*sin(a)),Vector3(0.12,0.88,0.19),'2986cc')
		rib.rotation.y=-a
	for i in 6:
		var a:=Vector2(cos(i*TAU/6),sin(i*TAU/6))
		rod(field,xyz(W.CAP+a*4.4),xyz(W.CAP+a*2.88),0.095,'768638')
	for i in 4:
		orb(plug,xyz(W.PLUG+Vector2(0,-0.56+0.35*i),0.17),Vector3(0.45,0.44,0.39),'ce803f' if i%2 else '93d7ba',0.12)
	for i in 9:
		orb(water_line,xyz(W.PLUG-Vector2(i*0.23,0.12*sin(i)),0.05),Vector3(0.52,0.11,0.42),'59dadb',0.24)
	var dew_pos:=xyz(W.CAP,0.65)+Vector3(0,0,-1.28)
	orb(dew,dew_pos,Vector3(2.94,2.53,2.9),'5fe8f4a0',0.42)
	orb(dew,dew_pos+Vector3(-0.56,0.72,0.92),Vector3(0.48,0.27,0.4),'dceef5',0.25)
	orb(dew,dew_pos+Vector3(-0.13,0.96,0.74),Vector3.ONE*0.18,'e4f2f8',0.25)
	for i in 2:
		var root:=xyz(W.CAP,0.03)+Vector3(i*0.44-0.22,0,1.4)
		rod(rune,root,root+Vector3(0,0,-0.63),0.05,'ffe08a',0.30)
		rod(rune,root+Vector3(0,0,-0.63),root+Vector3(0.46,0,-1.12),0.05,'ffe08a',0.30)
	for i in 12:
		piece(crystals,BoxMesh.new(),xyz(W.CAP,0.18)+Vector3(1.45+0.3*(i%3),0,-0.55+floorf(i/3.0)*0.39),Vector3.ONE*0.32,'ede4d3',0.09).rotation.y=0.54*i

# The near food node: a scatter of crumbs a short run from the nest, so the first foraging trips are
# short. BiomeInteract reads the same position for the harvest, so what the player sees and what the
# game lets them pick up are the same place.
var near_food_node:Node3D=null
var near_food_crumbs:Node3D=null

func make_near_food() -> void:
	var near:=Vector2(22.0,4.0)
	near_food_node=Node3D.new()
	field.add_child(near_food_node)
	# Food in the wild is not evenly spaced dots on a patch: it is a pile. The first version spread
	# seven pale specks over two metres and the CI render read as more gravel; the second ringed
	# eleven bigger ones and still read as gravel, because gravel is scattered and a pile has a
	# centre. So: a tight heap of crumbs touching each other, two of them sitting on top of it, and
	# a colour saturated enough to hold against brown soil instead of matching the grey pebbles.
	near_food_crumbs=Node3D.new()
	near_food_node.add_child(near_food_crumbs)
	var spots:=[Vector2(-0.17,0.06),Vector2(0.01,-0.13),Vector2(0.19,-0.03),Vector2(-0.05,0.17),
		Vector2(0.13,0.19),Vector2(-0.21,-0.15),Vector2(0.25,-0.19),Vector2(-0.11,0.27)]
	for i in spots.size():
		var sz:=rng.randf_range(0.25,0.33)
		orb(near_food_crumbs,xyz(near+spots[i],sz*0.55),Vector3(sz,sz*0.78,sz*1.06),['f0c14a','e8b53a','f7d878'][i%3])
	# Two crumbs on top: the pile needs a height, not just an outline on the ground.
	orb(near_food_crumbs,xyz(near+Vector2(-0.04,0.04),0.33),Vector3(0.27,0.23,0.27),'f7d878')
	orb(near_food_crumbs,xyz(near+Vector2(0.10,-0.07),0.34),Vector3(0.23,0.20,0.23),'e8b53a')
	# A darker patch of soil under the heap, so the pile reads as a place the colony knows rather than
	# as crumbs dropped at random. Not a ring: a perfect circle of soil reads as a plate set on the
	# ground, and the difference between "a place in the ground" and "something standing on it" is the
	# regularity of the edge. These are overlapping blobs with different radii, so the edge wanders.
	# A patch of its own colour reads as paint however ragged its edge is, and darkening the albedo did
	# not fix it: the old colour was already the soil's own value, so the flat surface stayed flat while
	# the ground around it stayed textured, and the eye read the difference as a stain. What is left is
	# the honest version of "less lit": a translucent shadow, so the soil's own texture shows through and
	# only the light changes.
	var shade:=Color(0.484,0.284,0.096).darkened(0.55)
	shade.a=0.40
	var shade_hex:=shade.to_html(true)
	var blobs:=[Vector2(0.0,0.0),Vector2(0.80,0.36),Vector2(-0.66,0.52),Vector2(0.28,-0.82),Vector2(-0.50,-0.60)]
	for i in blobs.size():
		var rr:=rng.randf_range(1.05,1.65)
		orb(near_food_node,xyz(near+blobs[i],0.02),Vector3(rr,0.06,rr*0.9),shade_hex)

# The crumbs go when they are eaten and come back when the patch regrows; the soil patch stays, so an
# empty patch reads as somewhere to come back to rather than as nothing being there.
func set_near_food(ready:bool) -> void:
	if near_food_crumbs==null: return
	near_food_crumbs.visible=ready

func make_sites() -> void:
	var pond:=CylinderMesh.new()
	pond.top_radius=3.45
	pond.bottom_radius=3.45
	pond.height=0.04
	pond.radial_segments=28
	pond.rings=2
	basin=MeshInstance3D.new()
	basin.mesh=pond
	basin.position=xyz(W.POOL,0.03)
	basin.material_override=Look.water_material()
	basin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.add_child(basin)
	for i in 5:
		piece(field,BoxMesh.new(),xyz(W.POOL,0.025)+Vector3(0,0,(i-2)*0.89),Vector3(4.1,0.06,0.43),'67402c').rotation.y=0.16
	brood=Node3D.new()
	field.add_child(brood)
	for i in 5: orb(brood,Vector3(cos(i)*0.32,0.16,sin(i)*0.27),Vector3(0.29,0.29,0.46),'ecdfae',0.15)
	for i in 6: orb(field,xyz(W.DRAIN,0.13)+Vector3(0,0,i*0.32-1),Vector3(0.6,0.52,0.54),'c98c42')
	rod(channel,xyz(W.DRAIN,0.08),Vector3(2,0.08,12),0.15,'57b8aa',0.31)
	build_pact()
	care_view=TrailView.new()
	care_view.build(self)
	disk=cyl(field,xyz(W.COOKIE,0.21),2.24,0.42,'e1a358')
	for i in 22:
		orb(crumbs,xyz(W.COOKIE,0.42)+Vector3(cos(i*2.4),0,sin(i*2.4))*sqrt(i+1.0)*0.43,Vector3(0.46,0.24,0.38),'60321d')
	arch(field,xyz(W.CRYSTAL),'453448')
	for i in 14:
		var q:=W.CRYSTAL+Vector2(cos(i)*2.7,sin(i)*2.1)
		var h:=rng.randf_range(0.37,1.92)
		rod(field,xyz(q),xyz(q,h),0.12,'4c9c88',0.25)
		orb(field,xyz(q,h),Vector3(0.96,0.43,0.94),'50edde',0.68)
	for i in 90:
		var drop:=MeshInstance3D.new()
		drop.mesh=Rain.streak_mesh()
		drop.material_override=Rain.streak_material()
		drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drop.basis=Rain.tilt()
		drop.position=Vector3(rng.randf_range(-8,8),rng.randf_range(0,8),rng.randf_range(-8,8))
		droplets.add_child(drop)
	splash=Rain.splashes(121)
	field.add_child(splash)

func make_trails() -> void:
	for pair in [[W.HOME,W.WEB,'bdf674'],[W.HOME,W.STEM,'77e9ff'],[W.HOME,W.DRAIN,'8ce7ff'],[W.CAP,W.HOME,'ffdb60']]:
		var route:=Node3D.new()
		paths.add_child(route)
		for i in 27:
			var q:Vector2=pair[0].lerp(pair[1],float(i)/27.0)+Vector2(sin(i*0.72)*0.3,0)
			orb(route,xyz(q,0.12),Vector3(0.109,0.109,0.24),pair[2],0.9)
	for i in 28:
		var q:=W.WEB.lerp(W.CAP,float(i)/28.0)
		orb(traces,xyz(q,0.038),Vector3(0.25,0.07,0.51),'463023')

func rodmesh() -> CylinderMesh:
	if _rod_mesh==null:
		_rod_mesh=CylinderMesh.new()
		_rod_mesh.radial_segments=6
		_rod_mesh.rings=1
	return _rod_mesh

func tf(p:Vector3,s:Vector3,rot:Vector3=Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot)*Basis.from_scale(s),p)

func seg(a:Vector3,b:Vector3,w:float) -> Transform3D:
	return Transform3D(Basis(Quaternion(Vector3.UP,a.direction_to(b)))*Basis.from_scale(Vector3(w,a.distance_to(b)*1.12,w)),(a+b)*0.5)

func batch(parent:Node,mesh:Mesh,xf:Array[Transform3D],cols:Array[Color],ec:Color=Color.BLACK,en:float=0.0) -> void:
	var id:='b'+ec.to_html()+str(en)
	if not mats.has(id):
		var m:=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.roughness=0.9
		if en>0:
			m.emission_enabled=true
			m.emission=ec
			m.emission_energy_multiplier=en
			m.roughness=0.4
		mats[id]=m
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=xf.size()
	for i in xf.size():
		mm.set_instance_transform(i,xf[i])
		mm.set_instance_color(i,cols[i])
	var mi:=MultiMeshInstance3D.new()
	mi.multimesh=mm
	mi.material_override=mats[id]
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func nest_detail() -> void:
	var low:=SphereMesh.new()
	low.radial_segments=8
	low.rings=4
	var xf:Array[Transform3D]=[]
	var cl:Array[Color]=[]
	for i in 300:
		var a:=rng.randf()*TAU
		var r:=sqrt(rng.randf())*6.4
		var z:=rng.randf_range(0.04,0.2)
		xf.append(tf(Vector3(cos(a)*r,0.0,sin(a)*r),Vector3(z*1.6,z*0.5,z*1.2),Vector3(0,rng.randf()*TAU,0)))
		cl.append(Color('a36a40').lerp(Color('3e2219'),rng.randf()).lerp(Color('d9b98a'),0.25 if i%7==0 else 0.0))
	for i in 160:
		var a:=rng.randf()*TAU
		var z:=rng.randf_range(0.12,0.4)
		xf.append(tf(Vector3(cos(a)*rng.randf_range(6.5,6.85),rng.randf_range(0.0,4.6),sin(a)*rng.randf_range(6.5,6.85)),Vector3(z,z*0.8,z),Vector3(rng.randf()*3,rng.randf()*3,0)))
		cl.append(Color('6f5642').lerp(Color('b59a78'),rng.randf()))
	batch(nest,low,xf,cl)
	var rx:Array[Transform3D]=[]
	var rc:Array[Color]=[]
	for i in 30:
		var a:=TAU*(i+rng.randf()*0.7)/30.0
		if absf(wrapf(a-1.5*PI,-PI,PI))<0.3: continue
		var r:=rng.randf_range(6.5,6.8)
		var p:=Vector3(cos(a)*r,rng.randf_range(3.6,5.2),sin(a)*r*0.97)
		var w:=rng.randf_range(0.08,0.2)
		var col:=Color(['6e4a2e','8a6038','4d3322'][i%3])
		var ph:=rng.randf()*6.0
		for k in 8:
			var q:=p+Vector3(sin(ph+k*0.9)*0.22,-rng.randf_range(0.45,0.75),cos(ph+k*0.7)*0.22)
			rx.append(seg(p,q,w))
			rc.append(col.lerp(Color('c9a070'),0.12*k/8.0))
			if rng.randf()<0.4:
				rx.append(seg(p,p+Vector3(rng.randf_range(-0.4,0.4),-0.35,rng.randf_range(-0.4,0.4)),w*0.35))
				rc.append(Color('c9a070'))
			p=q
			w*=0.88
			if p.y<0.05: break
	batch(nest,rodmesh(),rx,rc)
	var cx:Array[Transform3D]=[]
	var cc:Array[Color]=[]
	var sx:Array[Transform3D]=[]
	var sc:Array[Color]=[]
	for i in 16:
		var a:=TAU*i/16.0+rng.randf()*0.2
		if absf(wrapf(a-1.5*PI,-PI,PI))<0.35: continue
		var base:=Vector3(cos(a),0,sin(a))*rng.randf_range(5.3,6.3)
		for j in 4:
			var o:=base+Vector3(rng.randf_range(-0.35,0.35),0,rng.randf_range(-0.35,0.35))
			var z:=rng.randf_range(0.12,0.3)
			var h:=z*rng.randf_range(1.0,2.0)
			sx.append(tf(o+Vector3(0,h*0.5,0),Vector3(z*0.3,h,z*0.3)))
			sc.append(Color('d9ddc8'))
			cx.append(tf(o+Vector3(0,h,0),Vector3(z,z*0.55,z)))
			cc.append(Color('3fbf9e').lerp(Color('8fc247'),rng.randf()*0.5) if i%4 else Color('4f9fd8'))
	batch(nest,rodmesh(),sx,sc)
	# These caps were lit at 1.5, which blew every one of them to flat white: 56 pale discs on pale
	# stalks around the rim, reading as untextured placeholders instead of glowing growths. The light
	# is what makes them read, not the brightness of the cap, so the emission is down to 0.55.
	batch(nest,_orb_mesh,cx,cc,Color('3fae90'),0.55)

func make_motes() -> void:
	var sh:=Shader.new()
	sh.code="""shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,fog_disabled;
uniform vec4 tint:source_color=vec4(1.0,0.86,0.5,1.0);
uniform float amount=1.0;
varying float fade;
void vertex(){
 vec3 b=MODEL_MATRIX[3].xyz;
 float ph=INSTANCE_CUSTOM.r*40.0;
 b+=vec3(sin(TIME*0.31+ph)*0.8,TIME*0.06,cos(TIME*0.27+ph*1.3)*0.8);
 vec3 cam=INV_VIEW_MATRIX[3].xyz;
 vec3 box=vec3(22.0,7.0,22.0);
 vec3 rel=mod(b-cam+box*0.5,box)-box*0.5;
 fade=(0.55+0.45*sin(TIME*(0.8+INSTANCE_CUSTOM.g)+ph))*(1.0-smoothstep(0.55,1.0,length(rel/(box*0.5))))*amount;
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(cam+rel,1.0));
 VERTEX*=0.03+INSTANCE_CUSTOM.g*0.05;
}
void fragment(){
 ALBEDO=tint.rgb;
 ALPHA=fade*smoothstep(1.0,0.0,length(UV-vec2(0.5))*2.0)*0.8;
}
"""
	mote_mat=ShaderMaterial.new()
	mote_mat.shader=sh
	var q:=QuadMesh.new()
	q.size=Vector2.ONE
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=q
	mm.instance_count=80
	for i in 80:
		mm.set_instance_transform(i,Transform3D(Basis(),Vector3(rng.randf_range(-11,11),rng.randf_range(0,7),rng.randf_range(-11,11))))
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),0,0))
	var mi:=MultiMeshInstance3D.new()
	mi.multimesh=mm
	mi.material_override=mote_mat
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb=AABB(Vector3(-200,-200,-200),Vector3(400,400,400))
	add_child(mi)

func grade(env:Environment,on:bool) -> void:
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.08 if on else 1.05
	env.tonemap_white=5.5
	env.adjustment_enabled=true
	env.adjustment_contrast=1.14 if on else 1.12
	env.glow_enabled=on
	env.glow_intensity=0.42
	env.glow_bloom=0.06
	env.glow_hdr_threshold=0.92

func cinematic(on:bool) -> void:
	grade(sky,on)
	sky.fog_sun_scatter=0.32 if on else 0.14
	sky.fog_aerial_perspective=0.34 if on else 0.18
	sun.light_angular_distance=0.9 if on else 0.0

func _raining(s:W) -> bool:
	return s.rain() or String(s.world_events.get('weather',''))=='rainstorm_flood'

func reflect(s:W,dt:float) -> void:
	if not s.inside and not s.deep:
		var contact_at:Vector3=W.A.Climb.pose(s).origin if W.A.Climb.on(s) else xyz(s.p)
		meadow.contact(contact_at,_raining(s),s.low_fx,dt)
		ramp_mat.set_shader_parameter('wet',meadow.wetness)
	tick+=dt
	field.visible=not s.inside
	nest.visible=s.inside
	sun.visible=not s.inside
	var night_info:Dictionary=W.Night.info(s.seconds,int(s.challenge))
	var phase:String=String(night_info.get('phase','day'))
	var light:=clampf(float(night_info.get('light_factor',1.0)),0.38,1.0)
	sun.light_energy=light*(0.82 if _raining(s) else 1.32)
	if phase=='night':
		sun.light_energy=maxf(sun.light_energy,0.34)
	sky.ambient_light_energy=0.52 if s.inside else (0.28+light*0.12)
	if phase=='night':
		sky.ambient_light_energy=maxf(sky.ambient_light_energy,0.42)
	sky.fog_density=0.012 if s.inside else (0.0055 if _raining(s) else 0.0028)
	sky.fog_light_color=Color('692c22') if s.inside else Color('243053').lerp(Color('71849a') if _raining(s) else Color('b7cfd8'),light)
	sky.background_energy_multiplier=light*0.65
	sky.adjustment_saturation=1.1 if s.inside else (1.02 if _raining(s) else 1.14)
	sky.adjustment_contrast=1.12
	sky.ambient_light_color=Color('ffd0a0') if s.inside else Color('cfe0f2').lerp(Color('b9c9ff'),clampf(1.0-light,0.0,1.0)*0.6)
	var warm:=smoothstep(0.1,1.0,light)
	var base_sun:=Color('ff9a55').lerp(Color('ffcf96'),smoothstep(0.1,0.55,light)).lerp(Color('fff0d4'),smoothstep(0.55,1.0,light))
	if phase=='dawn': base_sun=base_sun.lerp(Color('ffb6a8'),0.35)
	elif phase=='dusk': base_sun=base_sun.lerp(Color('d88ae0'),0.3)
	elif phase=='night':
		base_sun=Color('b7ccff')
		sky.adjustment_contrast=1.14
		sky.adjustment_saturation=1.06
		sky.ambient_light_color=Color('8ea4d8')
	sun.light_color=base_sun
	sun.rotation_degrees.x=-lerpf(13.0,46.0,warm)
	if night_fill!=null:
		night_fill.position=xyz(s.p,1.6)
		night_fill.light_energy=0.0 if s.inside or phase!='night' else 1.15
	if _skym!=null:
		var gr:=0.55 if _raining(s) else 0.0
		_skym.sky_top_color=Color('1d2f5c').lerp(Color('2f86b2'),smoothstep(0.15,0.85,light)).lerp(Color('73858f'),gr)
		_skym.sky_horizon_color=Color('f2a56b').lerp(Color('bbdee2'),smoothstep(0.2,0.95,light)).lerp(Color('b4c0c2'),gr)
		_skym.ground_horizon_color=Color('c98a5a').lerp(Color('e9c987'),warm)
	var torch_on:bool=not s.inside and not s.deep and float(s.life.get('torch',0.0))>0.0 and phase in ['dusk','night']
	if fire_glow!=null:
		fire_glow.position=xyz(s.p,0.7)
		fire_glow.light_energy=0.85 if torch_on else (0.35 if phase=='night' and not s.inside else 0.0)
	mote_mat.set_shader_parameter('tint',Color('8dffd0') if s.inside else (Color('ffae42') if torch_on else Color('ffd98a')))
	mote_mat.set_shader_parameter('amount',0.45 if s.inside else (1.0 if torch_on else (0.2 if _raining(s) else 0.9)))
	# The web follows the spider beat wherever the player meets it, inside the nest as much as out.
	# It used to sit below the inside branch, which returns early, so indoors the silk was left at
	# whatever it was when the player walked in: always on, standing across the way down.
	web.visible=s.nova in ['caught','crossing']
	web.position.y=sin(tick*28)*0.082 if s.hunt>0 or (s.nova=='caught' and fmod(tick,2.6)<0.42) else 0.0
	if s.inside:
		var n:Dictionary=s.atlas.nursery
		egg.visible=n.stage=='egg'
		larva.visible=n.stage=='larva'
		cocoon.visible=n.stage=='cocoon'
		if larva.visible: larva.rotation.y=.18*sin(tick*4.0)
		if _drop_block != null:
			var t: float = (Time.get_ticks_msec() - int(_drop_at)) / 260.0
			if t >= 1.0:
				_drop_block.position.y = _drop_from - 0.85
				_drop_block = null
			else:
				var e: float = 1.0 - pow(1.0 - t, 3.0)
				_drop_block.position.y = _drop_from - 0.85 * e
		return
	seedling.visible=s.lure_time>0
	paths.visible=s.sense and not s.block_scent
	paths.get_child(3).visible=s.known.has('found')
	paths.position.y=0.08+0.08*sin(4*tick)
	traces.visible=s.nova=='injured'
	basin.position.y=s.depth()
	channel.visible=s.drained or (s.rain() and s.atlas.bell!='')
	brood.position=xyz(W.POOL,0.38) if s.water_saved=='' else xyz(W.DRAIN+Vector2(-1,-1),0.14)
	sync_pact(s)
	care_view.sync(s,tick)
	disk.visible=s.taken<6
	disk.scale.x=maxf(0.2,4.48-0.64*s.taken)
	crumbs.scale.x=disk.scale.x/4.48
	crumbs.position.x=W.COOKIE.x*(1-crumbs.scale.x)
	crumbs.visible=disk.visible
	dew.visible=not s.known.has('mud')
	plug.visible=not s.known.has('mark')
	water_line.visible=s.known.has('mud')
	rune.visible=s.known.has('mark') or s.sense
	for i in 12: crystals.get_child(i).visible=i<s.remaining
	var raining:=_raining(s)
	droplets.visible=raining
	var wet:bool=not s.inside and not s.deep and raining
	splash.visible=wet
	if wet: Rain.place_splashes(splash,s.p,W.height)
	if raining:
		droplets.position=xyz(s.p)
		for r:Node3D in droplets.get_children(): r.position.y=fposmod(r.position.y-12*dt,8.0)
