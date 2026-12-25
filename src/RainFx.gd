extends RefCounted
# Shared GL Compatibility rain visuals: translucent crossed streaks and ground splash rings.
const WIND_TILT:float=0.16
const SIZE:=Vector2(0.012,0.75)

static var _streak:ArrayMesh
static var _streak_mat:ShaderMaterial
static var _splash_base:=Vector2(INF,INF)
static var _splash_id:=0

# Two crossed quads so a streak stays visible from every camera yaw.
static func streak_mesh() -> ArrayMesh:
	if _streak!=null: return _streak
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w:=SIZE.x*0.5
	var h:=SIZE.y*0.5
	for side:Vector3 in [Vector3(w,0,0),Vector3(0,0,w)]:
		var corners:=[-side+Vector3(0,h,0),side+Vector3(0,h,0),side-Vector3(0,h,0),-side-Vector3(0,h,0)]
		var uvs:=[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
		for i:int in [0,1,2,0,2,3]:
			st.set_uv(uvs[i])
			st.add_vertex(corners[i])
	_streak=st.commit()
	return _streak

static func streak_material() -> ShaderMaterial:
	if _streak_mat!=null: return _streak_mat
	_streak_mat=_material("""shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
void fragment(){
 ALBEDO=vec3(0.78,0.86,0.94);
 ALPHA=0.45*(1.0-abs(UV.y*2.0-1.0));
}
""")
	return _streak_mat

static func tilt() -> Basis:
	return Basis(Vector3(0,0,1),WIND_TILT)

# Expanding ripple rings; each instance has its own phase in INSTANCE_CUSTOM.r.
static func splashes(count:int) -> MultiMeshInstance3D:
	var quad:=PlaneMesh.new()
	quad.size=Vector2.ONE*0.42
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=quad
	mm.instance_count=count
	for i in count: mm.set_instance_custom_data(i,Color(fposmod(i*0.618,1.0),0,0))
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.material_override=_material("""shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
varying float age;
void vertex(){
 age=fract(TIME*1.7+INSTANCE_CUSTOM.r);
}
void fragment(){
 float d=length(UV-vec2(0.5))*2.0;
 float ring=1.0-smoothstep(0.0,0.14,abs(d-age*0.85));
 ALBEDO=vec3(0.82,0.9,0.96);
 ALPHA=ring*(1.0-age)*0.55;
}
""")
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb=AABB(Vector3(-400,-20,-400),Vector3(800,80,800))
	return node

# World-snapped scatter so ripples do not slide along with the player.
static func place_splashes(node:MultiMeshInstance3D,center:Vector2,height_of:Callable) -> void:
	var mm:=node.multimesh
	var side:=ceili(sqrt(float(mm.instance_count)))
	const CELL:=1.1
	var base:=(center/CELL).floor()-Vector2.ONE*floorf(side*0.5)
	var nid:=node.get_instance_id()
	if nid==_splash_id and base.is_equal_approx(_splash_base):
		return
	_splash_id=nid
	_splash_base=base
	for i in mm.instance_count:
		var cell:=base+Vector2(i%side,i/side)
		var jitter:=Vector2(fposmod(sin(cell.dot(Vector2(12.9898,78.233)))*43758.5453,1.0),fposmod(sin(cell.dot(Vector2(39.346,11.135)))*24634.6345,1.0))
		var q:Vector2=(cell+jitter)*CELL
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(q.x,float(height_of.call(q))+0.025,q.y)))

static func _material(code:String) -> ShaderMaterial:
	var shader:=Shader.new()
	shader.code=code
	var material:=ShaderMaterial.new()
	material.shader=shader
	return material
