extends Node3D
# WildView: original procedural macro wilderness west of the garden (x -155..-35.5, z -65..65).
# API: build(seed_number:int) once, sync(s,t) every frame. Chunked batched ArrayMeshes, 3 shared materials + 2 additive.

const Wilds=preload('res://src/Wilds.gd')
const Biomes=preload('res://src/BiomeRegistry.gd')
# Where this mesh overlaps a streamed biome it follows the shared ground a little lower, so the
# biome's own ground wins the depth test and the ant (on Biomes.height) is never under either.
const BIOME_SINK:float=0.12
const SKIRT:float=8.0

const X_E:float=-35.5
const REG_X0:float=-155.0
const REG_Z:float=65.0
const CELL:float=1.5
const NX:int=100
const NZ:int=130
const Z0:float=-97.5
const CH:int=16
const OUT_STEP:float=7.5
const PATH_PPU:float=2.0
const POINT_R:float=4.5

const GROUND_A:Array[Color]=[Color('8fae72'),Color('34a6a0'),Color('6f8a45'),Color('9566c0')]
const GROUND_B:Array[Color]=[Color('63935c'),Color('217c8c'),Color('5a4630'),Color('6c499f')]
const FERN_B:Array[Color]=[Color('3f8a4a'),Color('0f7580'),Color('7f9b2e'),Color('6a3fa8')]
const FERN_T:Array[Color]=[Color('9ad27a'),Color('6ff0d2'),Color('dcd25a'),Color('dca0ff')]
const GRASS_B:Array[Color]=[Color('5f9a56'),Color('1b8c8a'),Color('b79a35'),Color('7a52b8')]
const GRASS_T:Array[Color]=[Color('b2d68f'),Color('66f0dc'),Color('f5d97e'),Color('e6b9ff')]
const SHRUB_B:Array[Color]=[Color('7f9f78'),Color('19838c'),Color('c4603f'),Color('7448b0')]
const SHRUB_T:Array[Color]=[Color('b9d1a8'),Color('5adbd0'),Color('f0a85a'),Color('c79bf5')]
const STEM_C:Array[Color]=[Color('e7dcc0'),Color('c4eef6'),Color('f6e2b0'),Color('ead6ff')]
const GILL_C:Array[Color]=[Color('f3e6c8'),Color('8ff3ff'),Color('ffe19a'),Color('ffa6f5')]
const GLOW_K:Array[float]=[0.05, 0.15, 0.18, 0.20]
const CAPS:Array=[
	['d4b184','e8d9b0','b9765a','c99a6a'],
	['2b7fe0','46c2ff','2468d0','3be0d0'],
	['ff7b4f','ffb347','f25f7a','ffcc55'],
	['c44fd6','8a62ff','ff6fd0','6a58e0']]
const FLOWERS:Array=[
	['f6f1e0','e9b8d0','c7b6ee','fff3a8'],
	['a5f4ff','7be0ff','c6ffe9','5aa8ff'],
	['ff6f4a','ffa530','ffd23f','ff5d8f','f2504b'],
	['e08cff','b388ff','ff9ae6','8ee0ff']]
const FLOWER_CENTER:Array[Color]=[Color('e0a21f'),Color('e8e2d2'),Color('5a2b1a'),Color('fff0ff')]
const MOTE_C:Array[Color]=[Color('fff2b0'),Color('7fe8ff'),Color('ffd06a'),Color('ff9bf0')]

const PLANT_SH:String="""
shader_type spatial;
render_mode cull_disabled;
uniform vec3 focus = vec3(0.0);
uniform float wind = 1.0;
uniform float wsp = 1.0;
uniform float glow = 1.0;
varying vec3 wpos;
vec3 s2l(vec3 c){ return mix(c/12.92, pow((c+vec3(0.055))/1.055, vec3(2.4)), step(vec3(0.04045), c)); }
void vertex(){
	vec3 wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	wpos = wp;
	float w = UV.y;
	float t = TIME*wsp;
	float g = sin(t*1.1+wp.x*0.31+wp.z*0.23)*0.55 + sin(t*0.47+wp.z*0.13-wp.x*0.07)*0.45;
	float gf = smoothstep(0.3,1.0,sin(dot(wp.xz,vec2(0.8,0.6))*0.11 - t*0.7));
	vec2 d = vec2(0.8,0.6)*(g*0.22+gf*0.4)*w*wind;
	VERTEX.xz += d;
	VERTEX.y -= length(d)*0.3;
	VERTEX.x += cos(t*3.1+wp.x*2.0)*0.012*w*wind;
	VERTEX.z += sin(t*2.7+wp.z*2.0)*0.012*w*wind;
}
void fragment(){
	// Dither only the foliage between the lens and the body, never the terrain.
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 ray = focus-eye;
	float u = dot(wpos-eye,ray)/max(.001,dot(ray,ray));
	if (u > 0.0 && u < 1.09) {
		float span = distance(wpos,eye+min(u,1.0)*ray);
		float fade = smoothstep(0.58,1.42,span);
		float grain = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
		if (fade <= grain) { discard; }
	}
	vec3 c = s2l(COLOR.rgb);
	float pul = 0.78+0.22*sin(TIME*1.6+wpos.x*0.7+wpos.z*0.5);
	ALBEDO = c;
	ROUGHNESS = 0.76;
	SPECULAR = 0.25;
	RIM = 0.25;
	RIM_TINT = 0.5;
	BACKLIGHT = c*0.3;
	EMISSION = c*(UV.x*glow*pul*1.5 + 0.06);
}
"""

const GROUND_SH:String="""
shader_type spatial;
render_mode cull_back;
uniform sampler2D path_tex : filter_linear, repeat_disable;
uniform vec4 prect = vec4(0.0,0.0,1.0,1.0);
varying vec3 wpos;
vec3 s2l(vec3 c){ return mix(c/12.92, pow((c+vec3(0.055))/1.055, vec3(2.4)), step(vec3(0.04045), c)); }
float hash(vec2 p){ p = fract(p*vec2(123.34,456.21)); p += dot(p,p+45.32); return fract(p.x*p.y); }
float vn(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1.0,0.0)),f.x), mix(hash(i+vec2(0.0,1.0)),hash(i+vec2(1.0,1.0)),f.x), f.y);
}
void vertex(){ wpos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 q = wpos.xz;
	vec3 base = s2l(COLOR.rgb);
	float n1 = vn(q*0.35); float n2 = vn(q*1.7); float n3 = vn(q*6.0);
	vec3 col = base*(0.84+0.3*n1)*(0.9+0.2*n2)*(0.93+0.14*n3);
	float sp = smoothstep(.72,.95,vn(q*11.3));
	col = mix(col, col*1.35+vec3(0.02,0.03,0.01), sp*0.4);
	float cl = smoothstep(.78,.97,vn(q*4.2+7.0)) * smoothstep(0.35,0.7,vn(q*0.6));
	col = mix(col, col*vec3(1.25,1.2,0.85), cl*0.5);
	vec2 puv = (q-prect.xy)/prect.zw;
	float pa = texture(path_tex, puv).r;
	vec3 dirt = mix(vec3(0.46,0.32,0.2), vec3(0.58,0.44,0.3), n2) * (0.9+0.2*n3);
	dirt = mix(dirt, base*1.1, 0.2);
	float peb = smoothstep(.76,.95,vn(q*17.0));
	dirt = mix(dirt, vec3(0.72,0.66,0.58), peb*0.45);
	col = mix(col, dirt, pa*0.88);
	float vein = (1.0-smoothstep(0.0,0.06,abs(vn(q*0.45+vec2(3.1,7.7))-0.5)))*UV.x*(1.0-pa);
	float orchard = UV.y;
	float litter = smoothstep(0.58,0.92,vn(q*3.4+2.2))*orchard*(1.0-pa);
	col = mix(col, mix(vec3(0.42,0.28,0.12), vec3(0.55,0.38,0.16), n2), litter*0.42);
	float tuft = smoothstep(0.45,0.8,vn(q*1.1-4.0))*orchard*(1.0-pa);
	col = mix(col, col*vec3(0.82,1.08,0.72), tuft*0.28);
	float grain = vn(q*49.0)*.28 + vn(q*114.0)*.15;
	ALBEDO = col*(.72+grain);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	EMISSION = col*0.08 + base*vein*1.4*(0.7+0.3*sin(TIME*1.3+q.x*0.5+q.y*0.4));
}
"""

const MOTE_SH:String="""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
varying vec4 vcol;
varying vec2 vuv;
void vertex(){
	float ph = UV2.x; float sp = UV2.y;
	vec3 c = VERTEX + vec3(sin(TIME*sp+ph)*0.9, sin(TIME*sp*0.7+ph*2.0)*0.5, cos(TIME*sp*0.8+ph*1.3)*0.9);
	vec4 vp = MODELVIEW_MATRIX*vec4(c,1.0);
	vp.xy += UV*COLOR.a;
	POSITION = PROJECTION_MATRIX*vp;
	vcol = COLOR; vuv = UV;
}
void fragment(){
	float r = length(vuv);
	float a = pow(clamp(1.0-r,0.0,1.0),2.0);
	ALBEDO = vcol.rgb*1.6;
	ALPHA = a*(0.6+0.4*sin(TIME*2.0+UV2.x*5.0));
}
"""

const HALO_SH:String="""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
varying vec4 vcol;
varying vec2 vuv;
void vertex(){ vcol = COLOR; vuv = UV; }
void fragment(){
	float r = length(vuv);
	float a = pow(clamp(1.0-r,0.0,1.0),1.6);
	ALBEDO = vcol.rgb;
	ALPHA = a*vcol.a*(0.8+0.2*sin(TIME*1.4+vuv.x*0.0+vcol.r*9.0));
}
"""

class Batch:
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var c:=PackedColorArray()
	var u:=PackedVector2Array()
	var xf:Transform3D=Transform3D.IDENTITY
	var tris:int=0
	func tri(a:Vector3,b:Vector3,d:Vector3,ca:Color,cb:Color,cd:Color,e:Vector3,w:Vector3)->void:
		var pa:Vector3=xf*a
		var pb:Vector3=xf*b
		var pd:Vector3=xf*d
		var nn:Vector3=(pd-pa).cross(pb-pa)
		if nn.length_squared()<1e-10:
			return
		nn=nn.normalized()
		v.push_back(pa); v.push_back(pb); v.push_back(pd)
		n.push_back(nn); n.push_back(nn); n.push_back(nn)
		c.push_back(ca); c.push_back(cb); c.push_back(cd)
		u.push_back(Vector2(e.x,w.x)); u.push_back(Vector2(e.y,w.y)); u.push_back(Vector2(e.z,w.z))
		tris+=1
	func quad(a:Vector3,b:Vector3,cc:Vector3,d:Vector3,clo:Color,chi:Color,elo:float,ehi:float,wlo:float,whi:float)->void:
		tri(a,b,cc,clo,clo,chi,Vector3(elo,elo,ehi),Vector3(wlo,wlo,whi))
		tri(a,cc,d,clo,chi,chi,Vector3(elo,ehi,ehi),Vector3(wlo,whi,whi))
	func mesh()->ArrayMesh:
		if v.is_empty():
			return null
		var arr:Array=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=v
		arr[Mesh.ARRAY_NORMAL]=n
		arr[Mesh.ARRAY_COLOR]=c
		arr[Mesh.ARRAY_TEX_UV]=u
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		return m

var triangle_count:int=0
var build_ms:int=0
var big_tris:int=0
var det_tris:int=0
var _seed:int=0
var _bn:FastNoiseLite
var _nz:FastNoiseLite
var _hn:FastNoiseLite
var _fn:FastNoiseLite
var _hg:PackedFloat32Array=PackedFloat32Array()
var _pd:PackedFloat32Array=PackedFloat32Array()
var _pw:int=0
var _ph:int=0
var _pts:Array[Vector2]=[]
var _paths:Array[PackedVector2Array]=[]
var _plant_mat:ShaderMaterial
var _ground_mat:ShaderMaterial
var _mote_mat:ShaderMaterial
var _halo_mat:ShaderMaterial
var _big_nodes:Array[MeshInstance3D]=[]
var _det_nodes:Array[MeshInstance3D]=[]
var _fx_nodes:Array[MeshInstance3D]=[]
var _halos:Array=[]
var _low:bool=false
var _built:bool=false

func build(seed_number:int)->void:
	if _built:
		return
	_built=true
	var t0:int=Time.get_ticks_msec()
	_seed=seed_number
	_bn=_mk_noise(seed_number+11,0.03)
	_nz=_mk_noise(seed_number+23,1.0)
	_hn=_mk_noise(seed_number+37,1.0)
	_fn=_mk_noise(seed_number+51,1.0)
	for p in Wilds.POINTS:
		_pts.append(p as Vector2)
	_mk_materials()
	_build_paths()
	_cache_heights()
	var cols:int=ceili(float(NX)/CH)
	var rows:int=ceili(float(NZ)/CH)
	for ci in range(cols):
		for cj in range(rows):
			var gm:ArrayMesh=_ground_chunk(ci,cj)
			var gi:=MeshInstance3D.new()
			gi.mesh=gm
			gi.material_override=_ground_mat
			gi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gi.add_to_group('terrain')
			add_child(gi)
			_scatter_chunk(ci,cj)
	_build_outer()
	_build_far()
	_build_fx()
	_apply_lod()
	build_ms=Time.get_ticks_msec()-t0

func _mk_noise(sd:int,freq:float)->FastNoiseLite:
	var f:=FastNoiseLite.new()
	f.seed=sd
	f.frequency=freq
	f.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return f

func _mk_materials()->void:
	var sh:=Shader.new()
	sh.code=PLANT_SH
	_plant_mat=ShaderMaterial.new()
	_plant_mat.shader=sh
	var gs:=Shader.new()
	gs.code=GROUND_SH
	_ground_mat=ShaderMaterial.new()
	_ground_mat.shader=gs
	var ms:=Shader.new()
	ms.code=MOTE_SH
	_mote_mat=ShaderMaterial.new()
	_mote_mat.shader=ms
	var hs:=Shader.new()
	hs.code=HALO_SH
	_halo_mat=ShaderMaterial.new()
	_halo_mat.shader=hs

# ---------------------------------------------------------------- terrain
func _hgt(x:float,z:float)->float:
	var shared:=_biome_hgt(x,z)
	if not is_nan(shared): return shared
	var qx:float=clampf(x,REG_X0,X_E)
	var qz:float=clampf(z,-REG_Z,REG_Z)
	var h:float=maxf(Wilds.height(Vector2(qx,qz)),0.03)
	var dx:float=maxf(REG_X0-x,0.0)
	var dz:float=maxf(absf(z)-REG_Z,0.0)
	var d:float=sqrt(dx*dx+dz*dz)
	if d>0.0:
		var seam:float=smoothstep(-37.0,-52.0,x)
		var nn:float=_hn.get_noise_2d(x*0.02,z*0.02)*0.5+0.5
		h+=(smoothstep(0.0,14.0,d)*(1.0+nn)+smoothstep(10.0,90.0,d)*(9.0+8.0*nn))*seam
	return h

# NAN outside the forest. Inside it (and in a skirt just past its outer-world edges, so the coarse
# outer ring cannot lean a hill over the forest edge) the shared biome ground.
func _biome_hgt(x:float,z:float)->float:
	var q:=Vector2(x,z)
	for r:Rect2 in [Biomes.FOREST_RECT,Biomes.CLIFF_RECT]:
		if r.has_point(q): return Biomes.height(q)-BIOME_SINK
	for r:Rect2 in [Biomes.FOREST_RECT,Biomes.CLIFF_RECT]:
		if r.grow(SKIRT).has_point(q):
			if r==Biomes.CLIFF_RECT and z>r.end.y: continue
			if x>=REG_X0 and absf(z)<=REG_Z and x<X_E: return NAN
			var c:=Vector2(clampf(x,r.position.x,r.end.x-0.001),clampf(z,r.position.y,r.end.y-0.001))
			return Biomes.height(c)-BIOME_SINK
	return NAN

func _cache_heights()->void:
	_hg.resize((NX+1)*(NZ+1))
	for i in range(NX+1):
		var x:float=X_E-i*CELL
		for j in range(NZ+1):
			_hg[i*(NZ+1)+j]=_hgt(x,Z0+j*CELL)

func _gh(x:float,z:float)->float:
	var fi:float=clampf((X_E-x)/CELL,0.0,float(NX)-0.001)
	var fj:float=clampf((z-Z0)/CELL,0.0,float(NZ)-0.001)
	var i:int=int(fi)
	var j:int=int(fj)
	var a:float=fi-i
	var b:float=fj-j
	var s:int=NZ+1
	var h00:float=_hg[i*s+j]
	var h10:float=_hg[(i+1)*s+j]
	var h01:float=_hg[i*s+j+1]
	var h11:float=_hg[(i+1)*s+j+1]
	return lerpf(lerpf(h00,h01,b),lerpf(h10,h11,b),a)

# Height of the drawn ground triangle at (x,z) (same a/cc/b + b/cc/d split as _ground_chunk), or
# NAN outside the fine grid. Main keeps the ant on top of this where a cell bulges above the formula.
func surface_at(x:float,z:float)->float:
	if not _built or _hg.is_empty(): return NAN
	var fi:float=(X_E-x)/CELL
	var fj:float=(z-Z0)/CELL
	if fi<0.0 or fj<0.0 or fi>float(NX) or fj>float(NZ): return NAN
	var i:int=mini(int(fi),NX-1)
	var j:int=mini(int(fj),NZ-1)
	var u:float=fi-i
	var v:float=fj-j
	var s:int=NZ+1
	var a:float=_hg[i*s+j]
	var b:float=_hg[(i+1)*s+j]
	var c:float=_hg[i*s+j+1]
	var d:float=_hg[(i+1)*s+j+1]
	if u+v<=1.0: return a+u*(b-a)+v*(c-a)
	return d+(1.0-u)*(c-d)+(1.0-v)*(b-d)

func _bio(x:float,z:float)->Vector4:
	var wx:float=x+_bn.get_noise_2d(x*0.03,z*0.03)*14.0
	var wz:float=z+_bn.get_noise_2d(x*0.03+50.0,z*0.03)*8.0
	var w:float=smoothstep(-100.0,-124.0,wx)
	var nn:float=smoothstep(-6.0,-24.0,wz)*(1.0-w)
	var s:float=smoothstep(12.0,28.0,wz)*(1.0-w)*(1.0-nn)
	var e:float=maxf(0.0,1.0-w-nn-s)
	return Vector4(e,nn,s,w)

func _pick(w:Vector4,rng:RandomNumberGenerator)->int:
	var r:float=rng.randf()*(w.x+w.y+w.z+w.w)
	if r<w.x:
		return 0
	r-=w.x
	if r<w.y:
		return 1
	r-=w.y
	if r<w.z:
		return 2
	return 3

func _gcol(x:float,z:float)->Color:
	var w:Vector4=_bio(x,z)
	var n:float=_nz.get_noise_2d(x*0.11,z*0.11)*0.5+0.5
	var c:Color=Color(0,0,0)
	var ws:Array[float]=[w.x,w.y,w.z,w.w]
	for k in range(4):
		if ws[k]>0.001:
			var ck:Color=GROUND_A[k].lerp(GROUND_B[k],n)
			c+=Color(ck.r*ws[k],ck.g*ws[k],ck.b*ws[k],0.0)
	c.a=1.0
	var soil:float=smoothstep(0.25,0.6,_nz.get_noise_2d(x*0.4+99.0,z*0.4))
	c=c.lerp(Color('7a5a3a'),soil*0.22)
	if w.z>0.08:
		var grass:float=smoothstep(0.18,0.82,_nz.get_noise_2d(x*0.85+12.0,z*0.85))
		var leaf:float=smoothstep(0.35,0.8,_nz.get_noise_2d(x*1.35-8.0,z*1.35+3.0))
		var orchard:Color=Color('4a5530').lerp(Color('86a84e'),grass)
		orchard=orchard.lerp(Color('9a5a22'),leaf*0.62)
		orchard=orchard.lerp(Color('355226'),smoothstep(0.4,0.85,_nz.get_noise_2d(x*0.41,z*0.37))*0.5)
		c=c.lerp(orchard,clampf(w.z,0.0,1.0))
	return c

func _ground_chunk(ci:int,cj:int)->ArrayMesh:
	var i0:int=ci*CH
	var i1:int=mini(i0+CH,NX)
	var j0:int=cj*CH
	var j1:int=mini(j0+CH,NZ)
	var s:int=NZ+1
	var vs:=PackedVector3Array()
	var ns:=PackedVector3Array()
	var cs:=PackedColorArray()
	var us:=PackedVector2Array()
	var idx:=PackedInt32Array()
	var wj:int=j1-j0+1
	for i in range(i0,i1+1):
		var x:float=X_E-i*CELL
		for j in range(j0,j1+1):
			var z:float=Z0+j*CELL
			var h:float=_hg[i*s+j]
			var hxm:float=_hg[maxi(i-1,0)*s+j]
			var hxp:float=_hg[mini(i+1,NX)*s+j]
			var hzm:float=_hg[i*s+maxi(j-1,0)]
			var hzp:float=_hg[i*s+mini(j+1,NZ)]
			var dhdx:float=-(hxp-hxm)/(2.0*CELL)
			var dhdz:float=(hzp-hzm)/(2.0*CELL)
			vs.push_back(Vector3(x,h,z))
			ns.push_back(Vector3(-dhdx,1.0,-dhdz).normalized())
			cs.push_back(_gcol(x,z))
			var w:Vector4=_bio(x,z)
			var vein:float=(w.y+w.w)*(0.6+0.4*(_nz.get_noise_2d(x*0.2,z*0.2)*0.5+0.5))
			us.push_back(Vector2(vein,w.z))
	for i in range(i1-i0):
		for j in range(j1-j0):
			var a:int=i*wj+j
			var b:int=(i+1)*wj+j
			var cc:int=i*wj+j+1
			var d:int=(i+1)*wj+j+1
			idx.push_back(a); idx.push_back(cc); idx.push_back(b)
			idx.push_back(b); idx.push_back(cc); idx.push_back(d)
	triangle_count+=idx.size()/3
	var arr:Array=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=vs
	arr[Mesh.ARRAY_NORMAL]=ns
	arr[Mesh.ARRAY_COLOR]=cs
	arr[Mesh.ARRAY_TEX_UV]=us
	arr[Mesh.ARRAY_INDEX]=idx
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return m

func _build_outer()->void:
	var vs:=PackedVector3Array()
	var ns:=PackedVector3Array()
	var cs:=PackedColorArray()
	var us:=PackedVector2Array()
	var idx:=PackedInt32Array()
	var nxo:int=36
	var nzo:int=54
	var zo0:float=-OUT_STEP*27.0
	var hole_x:int=int(round((X_E-(X_E-NX*CELL))/OUT_STEP))
	var hz0:int=int(round((Z0-zo0)/OUT_STEP))
	var hz1:int=int(round((Z0+NZ*CELL-zo0)/OUT_STEP))
	for i in range(nxo+1):
		var x:float=X_E-i*OUT_STEP
		for j in range(nzo+1):
			var z:float=zo0+j*OUT_STEP
			var h:float=_hgt(x,z)
			vs.push_back(Vector3(x,h,z))
			var e:float=0.8
			var nrm:Vector3=Vector3(-(_hgt(x-e,z)-_hgt(x+e,z))/(2.0*e)*-1.0,1.0,-(_hgt(x,z+e)-_hgt(x,z-e))/(2.0*e))
			nrm.x=(_hgt(x-e,z)-_hgt(x+e,z))/(2.0*e)
			ns.push_back(nrm.normalized())
			var gc:Color=_gcol(x,z)
			cs.push_back(gc.lerp(Color('a9a4d8'),clampf((h-3.0)/16.0,0.0,0.5)))
			us.push_back(Vector2(0.3,0.0))
	var wj:int=nzo+1
	for i in range(nxo):
		for j in range(nzo):
			if i<hole_x and j>=hz0 and j<hz1:
				continue
			var a:int=i*wj+j
			var b:int=(i+1)*wj+j
			var cc:int=i*wj+j+1
			var d:int=(i+1)*wj+j+1
			idx.push_back(a); idx.push_back(cc); idx.push_back(b)
			idx.push_back(b); idx.push_back(cc); idx.push_back(d)
	# skirts along the hole boundary hide T-junction cracks
	var base:int=vs.size()
	var edge:Array=[]
	var xw:float=X_E-NX*CELL
	for j in range(NZ+1):
		edge.append(Vector2(xw,Z0+j*CELL))
	for i in range(NX+1):
		edge.append(Vector2(X_E-i*CELL,Z0))
		edge.append(Vector2(X_E-i*CELL,Z0+NZ*CELL))
	for q in edge:
		var qq:Vector2=q as Vector2
		var h:float=_hgt(qq.x,qq.y)
		var gc:Color=_gcol(qq.x,qq.y)
		vs.push_back(Vector3(qq.x,h,qq.y)); ns.push_back(Vector3.UP); cs.push_back(gc); us.push_back(Vector2.ZERO)
		vs.push_back(Vector3(qq.x,h-1.6,qq.y)); ns.push_back(Vector3.UP); cs.push_back(gc*0.8); us.push_back(Vector2.ZERO)
	for k in range(0,edge.size()-2,1):
		var q0:Vector2=edge[k] as Vector2
		var q1:Vector2=edge[k+1] as Vector2
		if q0.distance_to(q1)>CELL*1.1:
			continue
		var a:int=base+k*2
		idx.push_back(a); idx.push_back(a+2); idx.push_back(a+1)
		idx.push_back(a+1); idx.push_back(a+2); idx.push_back(a+3)
		idx.push_back(a); idx.push_back(a+1); idx.push_back(a+2)
		idx.push_back(a+2); idx.push_back(a+1); idx.push_back(a+3)
	triangle_count+=idx.size()/3
	var arr:Array=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=vs
	arr[Mesh.ARRAY_NORMAL]=ns
	arr[Mesh.ARRAY_COLOR]=cs
	arr[Mesh.ARRAY_TEX_UV]=us
	arr[Mesh.ARRAY_INDEX]=idx
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	var mi:=MeshInstance3D.new()
	mi.mesh=m
	mi.material_override=_ground_mat
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group('terrain')
	add_child(mi)

# ---------------------------------------------------------------- paths
func _build_paths()->void:
	var nodes:Array[Vector2]=[Vector2(X_E,13.0)]
	for p in _pts:
		nodes.append(p)
	nodes.append(Vector2(-80.0,-32.0))
	nodes.append(Vector2(-120.0,18.0))
	nodes.append(Vector2(-58.0,42.0))
	nodes.append(Vector2(-95.0,-45.0))
	var inside:Array[bool]=[]
	for k in range(nodes.size()):
		inside.append(k==0)
	var edges:Array=[]
	for step in range(nodes.size()-1):
		var best:float=1e9
		var ba:int=-1
		var bb:int=-1
		for a in range(nodes.size()):
			if not inside[a]:
				continue
			for b in range(nodes.size()):
				if inside[b]:
					continue
				var dd:float=nodes[a].distance_to(nodes[b])
				if dd<best:
					best=dd
					ba=a
					bb=b
		inside[bb]=true
		edges.append([ba,bb])
	edges.append([3,8])
	edges.append([6,10])
	_pw=int(ceil(150.0*PATH_PPU))
	_ph=int(ceil(195.0*PATH_PPU))
	_pd.resize(_pw*_ph)
	_pd.fill(9.0)
	var ei:int=0
	for e in edges:
		var ea:Vector2=nodes[(e as Array)[0] as int]
		var eb:Vector2=nodes[(e as Array)[1] as int]
		var trail:bool=absf(ea.y-13.0)<0.01 and absf(eb.y-13.0)<0.01 and ea.x>-57.0 and eb.x>-57.0
		var ln:float=ea.distance_to(eb)
		var amp:float=0.9 if trail else minf(7.0,ln*0.16)
		var ph:float=float(ei)*1.9+float(_seed%97)*0.1
		var dir:Vector2=(eb-ea)/ln
		var perp:Vector2=Vector2(-dir.y,dir.x)
		var nn:int=int(ln/0.5)
		var line:=PackedVector2Array()
		for k in range(nn+1):
			var u:float=float(k)/nn
			var off:float=sin(u*PI)*amp*(0.6*sin(u*7.1+ph)+0.4*sin(u*13.3+ph*2.0))
			var p:Vector2=ea.lerp(eb,u)+perp*off
			line.append(p)
			_stamp(p,3.0)
		_paths.append(line)
		ei+=1

func _stamp(p:Vector2,r:float)->void:
	var cx:int=int((p.x+185.5)*PATH_PPU)
	var cz:int=int((p.y+97.5)*PATH_PPU)
	var rr:int=int(r*PATH_PPU)
	for i in range(maxi(cx-rr,0),mini(cx+rr+1,_pw)):
		for j in range(maxi(cz-rr,0),mini(cz+rr+1,_ph)):
			var qx:float=(i+0.5)/PATH_PPU-185.5
			var qz:float=(j+0.5)/PATH_PPU-97.5
			var d:float=Vector2(qx,qz).distance_to(p)
			var k:int=j*_pw+i
			if d<_pd[k]:
				_pd[k]=d

func _path_d(x:float,z:float)->float:
	var i:int=int((x+185.5)*PATH_PPU)
	var j:int=int((z+97.5)*PATH_PPU)
	if i<0 or j<0 or i>=_pw or j>=_ph:
		return 9.0
	return _pd[j*_pw+i]

func _path_texture()->ImageTexture:
	var img:=Image.create(_pw,_ph,false,Image.FORMAT_R8)
	for j in range(_ph):
		for i in range(_pw):
			var d:float=_pd[j*_pw+i]
			var a:float=1.0-smoothstep(0.9,1.7,d)
			img.set_pixel(i,j,Color(a,a,a,1.0))
	return ImageTexture.create_from_image(img)

func _tall_ok(x:float,z:float,rad:float)->bool:
	if Vector2(x,z).distance_to(Vector2(-91,12))<7.0+rad: return false
	if _path_d(x,z)<1.9+rad*0.6:
		return false
	if x>-56.5 and x<-35.0 and absf(z-13.0)<2.0+rad*0.6:
		return false
	for p in _pts:
		if Vector2(x,z).distance_to(p)<POINT_R+rad*0.85+0.2:
			return false
	return true

# ---------------------------------------------------------------- scatter
func _vary(c:Color,rng:RandomNumberGenerator,amt:float)->Color:
	return Color.from_hsv(fposmod(c.h+rng.randf_range(-amt,amt)*0.12,1.0),clampf(c.s+rng.randf_range(-amt,amt),0.0,1.0),clampf(c.v+rng.randf_range(-amt,amt)*0.8,0.0,1.0))

func _rr(rng:RandomNumberGenerator,a:float,b:float)->float:
	return rng.randf_range(a,b)

func _scatter_chunk(ci:int,cj:int)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=_seed*7919+ci*104729+cj*1299709+13
	var xa:float=X_E-minf((ci+1)*CH,NX)*CELL
	var xb:float=X_E-ci*CH*CELL
	var za:float=Z0+cj*CH*CELL
	var zb:float=Z0+minf((cj+1)*CH,NZ)*CELL
	var big:=Batch.new()
	var det:=Batch.new()
	var cxm:float=(xa+xb)*0.5
	var czm:float=(za+zb)*0.5
	var outside:float=maxf(maxf(REG_X0-cxm,0.0),maxf(absf(czm)-REG_Z,0.0))
	var dscale:float=1.0 if outside<=0.0 else 0.4
	var attempts:int=int(34.0*dscale)
	for k in range(attempts):
		var x:float=_rr(rng,xa,xb)
		var z:float=_rr(rng,za,zb)
		if x>-37.0:
			continue
		var seam:float=smoothstep(-37.0,-50.0,x)
		var dens:float=smoothstep(0.1,0.6,_fn.get_noise_2d(x*0.045,z*0.045)*0.5+0.5)*0.75+0.25
		if rng.randf()>dens*(0.25+0.75*seam):
			continue
		var w:Vector4=_bio(x,z)
		var bi:int=_pick(w,rng)
		_spawn_big(big,bi,x,z,rng)
	var da:int=int(85.0*dscale)
	for k in range(da):
		var x:float=_rr(rng,xa,xb)
		var z:float=_rr(rng,za,zb)
		if x>-36.0:
			continue
		var bi:int=_pick(_bio(x,z),rng)
		_spawn_detail(det,bi,x,z,rng)
	_commit(big,_big_nodes,1)
	_commit(det,_det_nodes,0)

func _commit(b:Batch,store:Array[MeshInstance3D],kind:int)->void:
	var m:ArrayMesh=b.mesh()
	if m==null:
		return
	triangle_count+=b.tris
	if kind==1:
		big_tris+=b.tris
	else:
		det_tris+=b.tris
	var mi:=MeshInstance3D.new()
	mi.mesh=m
	mi.material_override=_plant_mat
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	store.append(mi)

func _place(b:Batch,x:float,z:float,yaw:float,lean:Vector3=Vector3.ZERO)->float:
	var y:float=_gh(x,z)-0.06
	var bas:Basis=Basis(Vector3.UP,yaw)
	if lean!=Vector3.ZERO:
		bas=bas*Basis.from_euler(lean)
	b.xf=Transform3D(bas,Vector3(x,y,z))
	return y

func _spawn_big(b:Batch,bi:int,x:float,z:float,rng:RandomNumberGenerator)->void:
	var r:float=rng.randf()
	var yaw:float=rng.randf()*TAU
	var kind:String=""
	match bi:
		0:
			if r<0.14: kind="fern"
			elif r<0.30: kind="shrub"
			elif r<0.52: kind="daisy"
			elif r<0.72: kind="grass"
			elif r<0.80: kind="rock"
			elif r<0.88: kind="mush"
			else: kind="bell"
		1:
			if r<0.50: kind="mush"
			elif r<0.68: kind="fern"
			elif r<0.78: kind="lantern"
			elif r<0.84: kind="rock"
			elif r<0.93: kind="grass"
			else: kind="tulip"
		2:
			if r<0.18: kind="daisy"
			elif r<0.32: kind="tulip"
			elif r<0.44: kind="bell"
			elif r<0.54: kind="lily"
			elif r<0.78: kind="grass"
			elif r<0.88: kind="shrub"
			elif r<0.93: kind="fern"
			elif r<0.97: kind="rock"
			else: kind="mush"
		_:
			if r<0.24: kind="cfern"
			elif r<0.52: kind="mush"
			elif r<0.62: kind="lantern"
			elif r<0.80: kind="grass"
			elif r<0.88: kind="lily"
			elif r<0.93: kind="bell"
			else: kind="rock"
	var size:float=1.0
	match kind:
		"fern","cfern":
			size=_rr(rng,0.8,1.5)
		"mush":
			size=_rr(rng,0.6,1.7) if rng.randf()>0.07 else _rr(rng,2.2,3.0)
		"rock":
			size=_rr(rng,0.5,1.6)
		_:
			size=_rr(rng,0.75,1.4)
	var foot:float=3.2*size if (kind=="fern" or kind=="cfern") else (1.2*size)
	if kind!="rock" and not _tall_ok(x,z,foot):
		return
	match kind:
		"fern":
			_place(b,x,z,yaw)
			_fern(b,bi,size,false,rng)
		"cfern":
			_place(b,x,z,yaw)
			_fern(b,bi,size,true,rng)
		"mush":
			_mushroom_any(b,bi,x,z,size,rng)
		"shrub":
			_place(b,x,z,yaw)
			_shrub(b,bi,size,rng)
		"grass":
			_place(b,x,z,yaw)
			_grass_clump(b,bi,size,rng)
		"rock":
			_place(b,x,z,yaw)
			_rock(b,bi,size,rng)
		"lantern":
			_place(b,x,z,yaw)
			_lantern(b,bi,size,rng)
		_:
			_place(b,x,z,yaw)
			_flower_any(b,kind,bi,size,rng)

func _spawn_detail(b:Batch,bi:int,x:float,z:float,rng:RandomNumberGenerator)->void:
	var d:float=_path_d(x,z)
	var r:float=rng.randf()
	var yaw:float=rng.randf()*TAU
	if d<1.3 and r>0.15:
		if r>0.3:
			return
		_place(b,x,z,yaw)
		_pebbles(b,bi,rng)
		return
	_place(b,x,z,yaw)
	if r<0.5:
		_tuft(b,bi,rng)
	elif r<0.7:
		if bi==0 or bi==2:
			_clover(b,bi,rng)
		else:
			_tuft(b,bi,rng)
	elif r<0.82:
		_pebbles(b,bi,rng)
	elif r<0.92:
		_tiny_flower(b,bi,rng)
	else:
		_tiny_mush(b,bi,rng)

# ---------------------------------------------------------------- primitives
func _prof(mode:int,t:float)->float:
	match mode:
		0:
			return pow(maxf(1.0-t,0.0),0.85)
		1:
			return pow(maxf(sin(PI*lerpf(0.12,1.0,t)),0.0),0.7)
		2:
			return maxf(sin(PI*lerpf(0.05,1.0,t)),0.0)
		_:
			return 1.0-t*t*t

func _ribbon(b:Batch,base:Vector3,dirh:Vector3,a0:float,bend:float,ln:float,wid:float,segs:int,mode:int,c0:Color,c1:Color,e0:float,e1:float,w0:float,w1:float)->Vector3:
	var sv:Vector3=dirh.cross(Vector3.UP)
	var p:Vector3=base
	var pl:Vector3=p-sv*wid*0.5*_prof(mode,0.0)
	var pr:Vector3=p+sv*wid*0.5*_prof(mode,0.0)
	var cl:Color=c0
	var el:float=e0
	var wl:float=w0
	for j in range(1,segs+1):
		var t:float=float(j)/segs
		var a:float=a0+bend*(t-0.5/segs)
		p+=(dirh*cos(a)+Vector3.UP*sin(a))*(ln/segs)
		var wp:float=wid*_prof(mode,t)
		var nl:Vector3=p-sv*wp*0.5
		var nr:Vector3=p+sv*wp*0.5
		var cc:Color=c0.lerp(c1,t)
		var ee:float=lerpf(e0,e1,t)
		var ww:float=lerpf(w0,w1,t)
		b.quad(pl,pr,nr,nl,cl,cc,el,ee,wl,ww)
		pl=nl
		pr=nr
		cl=cc
		el=ee
		wl=ww
	return p

func _lathe(b:Batch,rs:Array,ys:Array,ribs:Array,cols:Array,es:Array,ws:Array,sides:int)->void:
	var n:int=rs.size()
	for k in range(n-1):
		var r0:float=rs[k] as float
		var r1:float=rs[k+1] as float
		var y0:float=ys[k] as float
		var y1:float=ys[k+1] as float
		for i in range(sides):
			var a0:float=TAU*i/sides
			var a1:float=TAU*(i+1)/sides
			var m0:float=1.0+(ribs[k] as float)*(1.0 if i%2==0 else -1.0)
			var m1:float=1.0+(ribs[k] as float)*(1.0 if (i+1)%2==0 else -1.0)
			var n0:float=1.0+(ribs[k+1] as float)*(1.0 if i%2==0 else -1.0)
			var n1:float=1.0+(ribs[k+1] as float)*(1.0 if (i+1)%2==0 else -1.0)
			var pa:Vector3=Vector3(cos(a0)*r0*m0,y0,sin(a0)*r0*m0)
			var pb:Vector3=Vector3(cos(a1)*r0*m1,y0,sin(a1)*r0*m1)
			var pc:Vector3=Vector3(cos(a1)*r1*n1,y1,sin(a1)*r1*n1)
			var pd:Vector3=Vector3(cos(a0)*r1*n0,y1,sin(a0)*r1*n0)
			var c0:Color=cols[k] as Color
			var c1:Color=cols[k+1] as Color
			var e0:float=es[k] as float
			var e1:float=es[k+1] as float
			var w0:float=ws[k] as float
			var w1:float=ws[k+1] as float
			if r0<1e-4:
				b.tri(pa,pc,pd,c0,c1,c1,Vector3(e0,e1,e1),Vector3(w0,w1,w1))
			elif r1<1e-4:
				b.tri(pa,pb,pc,c0,c0,c1,Vector3(e0,e0,e1),Vector3(w0,w0,w1))
			else:
				b.quad(pa,pb,pc,pd,c0,c1,e0,e1,w0,w1)

func _tube(b:Batch,pts:PackedVector3Array,radii:PackedFloat32Array,sides:int,c0:Color,c1:Color,e0:float,e1:float,w0:float,w1:float)->void:
	var n:int=pts.size()
	var rings:Array=[]
	for i in range(n):
		var t:Vector3=(pts[mini(i+1,n-1)]-pts[maxi(i-1,0)]).normalized()
		var ref:Vector3=Vector3.UP if absf(t.y)<0.9 else Vector3.RIGHT
		var s1:Vector3=t.cross(ref).normalized()
		var s2:Vector3=t.cross(s1).normalized()
		var ring:PackedVector3Array=PackedVector3Array()
		for k in range(sides):
			var a:float=TAU*k/sides
			ring.push_back(pts[i]+(s1*cos(a)+s2*sin(a))*radii[i])
		rings.append(ring)
	for i in range(n-1):
		var ra:PackedVector3Array=rings[i] as PackedVector3Array
		var rb:PackedVector3Array=rings[i+1] as PackedVector3Array
		var ta:float=float(i)/(n-1)
		var tb:float=float(i+1)/(n-1)
		var ca:Color=c0.lerp(c1,ta)
		var cb:Color=c0.lerp(c1,tb)
		for k in range(sides):
			var k2:int=(k+1)%sides
			b.quad(ra[k],ra[k2],rb[k2],rb[k],ca,cb,lerpf(e0,e1,ta),lerpf(e0,e1,tb),lerpf(w0,w1,ta),lerpf(w0,w1,tb))

# ---------------------------------------------------------------- ferns
func _frond(b:Batch,L:float,phi0:float,k1:float,k2:float,nseg:int,leaf:float,cb:Color,ct:Color,glow:float,wmul:float)->void:
	var pts:=PackedVector3Array()
	var rad:=PackedFloat32Array()
	var tans:Array[Vector3]=[]
	var p:Vector3=Vector3.ZERO
	var ds:float=L/nseg
	for i in range(nseg+1):
		var s:float=float(i)/nseg
		var phi:float=phi0+k1*s+k2*pow(s,4.0)
		var t:Vector3=Vector3(sin(phi),cos(phi),0.0)
		pts.push_back(p)
		tans.append(t)
		rad.push_back(L*0.022*(1.0-0.85*s)+0.01)
		p+=t*ds
	_tube(b,pts,rad,3,cb*0.75,cb.lerp(ct,0.4),0.0,glow*0.2,0.0,wmul)
	for i in range(1,nseg):
		var s:float=float(i)/nseg
		var ll:float=leaf*sin(PI*pow(s,0.75))*(1.0-0.45*s)
		if s>0.96 or ll<0.05:
			continue
		var t:Vector3=tans[i]
		var wid:float=ll*0.26
		for sg in [-1.0,1.0]:
			var sgf:float=sg as float
			var dir:Vector3=(Vector3(0.0,0.0,sgf)+t*0.55+Vector3(0.0,-0.28,0.0)).normalized()
			var pp:Vector3=pts[i]
			var m1:Vector3=pp+dir*ll*0.42+t*wid
			var m2:Vector3=pp+dir*ll*0.42-t*wid
			var tp:Vector3=pp+dir*ll+Vector3(0.0,-ll*0.12,0.0)
			var c_b:Color=cb.lerp(ct,s*0.5)
			var c_m:Color=cb.lerp(ct,0.35+s*0.4)
			var wv:float=s*wmul
			b.tri(pp,m1,m2,c_b,c_m,c_m,Vector3(0.0,glow*0.1,glow*0.1),Vector3(wv,wv,wv))
			b.tri(m1,tp,m2,c_m,ct,c_m,Vector3(glow*0.1,glow,glow*0.1),Vector3(wv,wv*1.05+0.05,wv))
	if k2>3.0:
		var tip:Vector3=pts[nseg]
		_lathe(b,[0.0,L*0.045,L*0.03,0.0],[tip.y+L*0.05,tip.y+L*0.02,tip.y-L*0.03,tip.y-L*0.06],[0.0,0.0,0.0,0.0],[ct,ct,cb.lerp(ct,0.5),cb],[glow,glow*0.8,glow*0.3,0.0],[wmul,wmul,wmul,wmul],5)

func _fern(b:Batch,bi:int,size:float,croz:bool,rng:RandomNumberGenerator)->void:
	var base:Transform3D=b.xf
	var cb:Color=_vary(FERN_B[bi],rng,0.06)
	var ct:Color=_vary(FERN_T[bi],rng,0.06)
	var glow:float=0.0
	if bi==1:
		glow=0.22
	elif bi==3:
		glow=0.18
	var nf:int=rng.randi_range(4,6)
	for k in range(nf):
		var yaw:float=TAU*k/nf+rng.randf()*0.5
		b.xf=base*Transform3D(Basis(Vector3.UP,yaw),Vector3.ZERO)
		var young:bool=croz and rng.randf()<0.45
		if young:
			_frond(b,_rr(rng,1.6,2.6)*size,_rr(rng,0.1,0.35),_rr(rng,0.8,1.3),_rr(rng,6.0,8.0),13,0.55*size,cb,ct,glow,1.3)
		else:
			var L:float=_rr(rng,3.0,5.0)*size
			var arch:float=_rr(rng,0.9,2.0)
			_frond(b,L,_rr(rng,0.18,0.75),arch,_rr(rng,0.0,1.1)+(3.2 if croz and rng.randf()<0.3 else 0.0),10,L*0.2,cb,ct,glow,1.5)
	b.xf=base

# ---------------------------------------------------------------- mushrooms
func _mushroom_any(b:Batch,bi:int,x:float,z:float,size:float,rng:RandomNumberGenerator)->void:
	var kind:int=rng.randi_range(0,2)
	if bi==3 and rng.randf()<0.35:
		kind=2
	if size>2.0 and bi!=0:
		kind=0
	var cnt:int=1
	if size<1.1 and rng.randf()<0.4:
		cnt=rng.randi_range(2,4)
	for k in range(cnt):
		var xx:float=x+(rng.randf()-0.5)*1.6*(1.0 if k>0 else 0.0)
		var zz:float=z+(rng.randf()-0.5)*1.6*(1.0 if k>0 else 0.0)
		var sz:float=size*(1.0 if k==0 else _rr(rng,0.45,0.8))
		var lean:Vector3=Vector3(_rr(rng,-0.18,0.18),0.0,_rr(rng,-0.18,0.18))
		_place(b,xx,zz,rng.randf()*TAU,lean)
		_mushroom(b,bi,kind,sz,rng)
		if GLOW_K[bi]>0.12 and sz>0.9:
			_halos.append([Vector3(xx,_gh(xx,zz)+0.12,zz),sz*2.6,MOTE_C[bi]])

func _mushroom(b:Batch,bi:int,kind:int,size:float,rng:RandomNumberGenerator)->void:
	var cap:Color=_vary(Color(CAPS[bi][rng.randi()%4] as String),rng,0.05)
	var gill:Color=GILL_C[bi]
	var stem:Color=STEM_C[bi]
	var glow:float=GLOW_K[bi]
	var H:float=_rr(rng,1.2,2.4)*size
	var R:float=_rr(rng,0.9,1.5)*size
	var cH:float=R*0.62
	var sr:float=R*0.16
	if kind==1:
		cH=R*1.15
		R*=0.8
	elif kind==2:
		H*=1.5
		cH=R*0.28
		R*=1.25
		sr=R*0.07
	var sc:Color=stem*0.85
	_lathe(b,[sr*1.5,sr*1.05,sr*0.9,sr*0.85,sr*0.95],[0.0,H*0.15,H*0.5,H*0.85,H],[0.0,0.0,0.0,0.0,0.0],[sc*0.7,sc*0.9,sc,stem,stem],[0.0,0.0,glow*0.05,glow*0.1,glow*0.15],[0.0,0.08,0.12,0.18,0.22],7)
	if kind==0 and rng.randf()<0.7:
		var ry:float=H*0.62
		_lathe(b,[sr*0.9,sr*2.1,sr*1.0],[ry+H*0.04,ry,ry-H*0.12],[0.0,0.0,0.0],[stem,stem*0.9,stem*0.8],[0.0,glow*0.2,0.0],[0.2,0.2,0.2],7)
	var ang:Array[float]=[0.0,0.38,0.78,1.15,1.5708]
	var rs:Array=[]
	var ys:Array=[]
	var ribs:Array=[]
	var cols:Array=[]
	var es:Array=[]
	var ws:Array=[]
	var rimc:Color=cap.lerp(gill,0.55)
	for a in ang:
		var af:float=a as float
		var shape:float=1.0
		if kind==1:
			rs.append(R*pow(sin(af),1.25))
			ys.append(H+cH*(1.0-pow(1.0-cos(af),1.0))*1.0)
		else:
			rs.append(R*sin(af))
			ys.append(H+cH*cos(af)*shape)
		var tt:float=af/1.5708
		ribs.append(0.0 if tt<0.7 else 0.045*tt)
		cols.append(cap.lerp(cap*0.7,tt*0.5) if tt<0.99 else rimc)
		es.append(glow*0.1+(glow*0.55 if tt>0.99 else 0.0))
		ws.append(0.25)
	rs.append(R*1.02)
	ys.append(H-cH*0.05)
	ribs.append(0.06)
	cols.append(rimc)
	es.append(glow*0.9)
	ws.append(0.25)
	_lathe(b,rs,ys,ribs,cols,es,ws,10)
	# glowing pleated gills seen from beneath / the rim
	var gn:int=10
	var gy:float=H-cH*0.05
	var iy:float=H+cH*0.12
	var ir:float=sr*1.2
	for i in range(gn):
		var a0:float=TAU*i/gn
		var a1:float=TAU*(i+1)/gn
		var am:float=(a0+a1)*0.5
		var o0:Vector3=Vector3(cos(a0)*R*0.98,gy,sin(a0)*R*0.98)
		var o1:Vector3=Vector3(cos(a1)*R*0.98,gy,sin(a1)*R*0.98)
		var om:Vector3=Vector3(cos(am)*R*0.96,gy-cH*0.07,sin(am)*R*0.96)
		var i0:Vector3=Vector3(cos(a0)*ir,iy,sin(a0)*ir)
		var i1:Vector3=Vector3(cos(a1)*ir,iy,sin(a1)*ir)
		var im:Vector3=Vector3(cos(am)*ir,iy-cH*0.03,sin(am)*ir)
		var dk:Color=gill*0.5
		b.tri(o0,om,i0,dk,gill,dk,Vector3(glow*0.4,glow,glow*0.3),Vector3(0.2,0.2,0.2))
		b.tri(om,im,i0,gill,gill,dk,Vector3(glow,glow,glow*0.3),Vector3(0.2,0.2,0.2))
		b.tri(om,o1,i1,gill,dk,dk,Vector3(glow,glow*0.4,glow*0.3),Vector3(0.2,0.2,0.2))
		b.tri(om,i1,im,gill,dk,gill,Vector3(glow,glow*0.3,glow),Vector3(0.2,0.2,0.2))
	# cap spots
	var spots:int=rng.randi_range(3,8) if (kind!=2 and (bi!=1 or rng.randf()<0.7)) else 0
	var spc:Color=Color('fff4dc') if bi!=1 and bi!=3 else gill
	for s in range(spots):
		var sa:float=rng.randf()*TAU
		var sf:float=_rr(rng,0.15,0.62)*1.4
		var af2:float=minf(sf,1.25)
		var px:float=cos(sa)*R*sin(af2)
		var pz:float=sin(sa)*R*sin(af2)
		var py:float=H+cH*cos(af2)+0.01*R
		var nrm:Vector3=Vector3(cos(sa)*sin(af2)*cH,R*cos(af2),sin(sa)*sin(af2)*cH).normalized()
		var tx:Vector3=nrm.cross(Vector3.UP)
		if tx.length_squared()<0.01:
			tx=Vector3.RIGHT
		tx=tx.normalized()
		var tz:Vector3=nrm.cross(tx).normalized()
		var rr:float=R*_rr(rng,0.07,0.15)
		var ctr:Vector3=Vector3(px,py,pz)
		for q in range(5):
			var q0:float=TAU*q/5.0
			var q1:float=TAU*(q+1)/5.0
			b.tri(ctr+nrm*rr*0.15,ctr+(tx*cos(q0)+tz*sin(q0))*rr,ctr+(tx*cos(q1)+tz*sin(q1))*rr,spc,spc*0.9,spc*0.9,Vector3(glow*0.9,glow*0.5,glow*0.5),Vector3(0.25,0.25,0.25))
	if glow>0.5 and kind!=2 and rng.randf()<0.5:
		# luminous frill ring on top of the cap
		var fy:float=H+cH*0.6
		var fr:float=R*0.62
		_lathe(b,[fr*0.96,fr,fr*0.96],[fy-0.02,fy+cH*0.05,fy+0.07*cH],[0.0,0.0,0.0],[gill,gill,gill],[glow,glow*1.3,glow],[0.25,0.25,0.25],10)

func _lantern(b:Batch,bi:int,size:float,rng:RandomNumberGenerator)->void:
	var pts:=PackedVector3Array()
	var rad:=PackedFloat32Array()
	var H:float=_rr(rng,2.0,3.6)*size
	var bx:float=_rr(rng,-1.0,1.0)*size
	var bz:float=_rr(rng,-1.0,1.0)*size
	for i in range(6):
		var t:float=float(i)/5.0
		pts.push_back(Vector3(bx*t*t,H*sin(t*1.45)*0.7+H*0.3*t-0.25*H*t*t*t,bz*t*t))
		rad.push_back(0.07*size*(1.0-0.6*t)+0.01)
	_tube(b,pts,rad,4,FERN_B[bi]*0.8,FERN_T[bi]*0.8,0.0,0.1,0.0,0.7)
	var tip:Vector3=pts[5]
	var bc:Color=MOTE_C[bi] if bi!=2 else Color('ffd06a')
	var R:float=_rr(rng,0.28,0.45)*size
	_lathe(b,[0.0,R*0.7,R,R*0.8,R*0.35,0.0],[tip.y-R*0.1,tip.y-R*0.45,tip.y-R*1.2,tip.y-R*1.9,tip.y-R*2.4,tip.y-R*2.6],[0.0,0.0,0.0,0.0,0.0,0.0],[FERN_T[bi],bc.lerp(FERN_T[bi],0.4),bc,bc,bc.lerp(FERN_T[bi],0.5),bc],[0.2,0.8,1.1,1.0,0.8,0.8],[0.9,0.9,0.9,0.9,0.9,0.9],7)
	_halos.append([Vector3(tip.x,tip.y-R*1.2,tip.z)+b.xf.origin,R*5.0,bc])

# ---------------------------------------------------------------- flowers
func _flower_any(b:Batch,kind:String,bi:int,size:float,rng:RandomNumberGenerator)->void:
	var pal:Array=FLOWERS[bi] as Array
	var pc:Color=_vary(Color(pal[rng.randi()%pal.size()] as String),rng,0.04)
	var cc:Color=FLOWER_CENTER[bi]
	var H:float=_rr(rng,1.2,2.8)*size
	if kind=="bell":
		H*=1.5
	var bx:float=_rr(rng,-0.5,0.5)*size
	var bz:float=_rr(rng,-0.5,0.5)*size
	var pts:=PackedVector3Array()
	var rad:=PackedFloat32Array()
	for i in range(5):
		var t:float=float(i)/4.0
		pts.push_back(Vector3(bx*t*t,H*t,bz*t*t))
		rad.push_back(0.045*size*(1.0-0.35*t))
	var gc:Color=Color('3d8a3a').lerp(GRASS_B[bi],0.5)
	_tube(b,pts,rad,3,gc*0.8,gc,0.0,0.0,0.0,0.7)
	# basal + stem leaves
	var nl:int=rng.randi_range(2,4)
	for l in range(nl):
		var la:float=rng.randf()*TAU
		var hy:float=H*_rr(rng,0.0,0.4)
		var lc:Color=_vary(gc,rng,0.05)
		_ribbon(b,Vector3(0.0,hy,0.0),Vector3(cos(la),0.0,sin(la)),_rr(rng,0.4,0.9),-_rr(rng,0.6,1.3),_rr(rng,0.7,1.3)*size,0.34*size,3,2,lc*0.8,lc,0.0,0.0,0.15,0.6)
	var top:Vector3=pts[4]
	var tangent:Vector3=(pts[4]-pts[3]).normalized()
	var saved:Transform3D=b.xf
	var up:Vector3=tangent
	var ax:Vector3=up.cross(Vector3.RIGHT).normalized()
	if ax.length_squared()<0.01:
		ax=Vector3.FORWARD
	var az:Vector3=ax.cross(up).normalized()
	b.xf=saved*Transform3D(Basis(ax,up,az),top)
	var glow:float=0.0
	if bi==1 or bi==3:
		glow=0.55
	match kind:
		"daisy":
			_daisy(b,pc,cc,size,glow,rng)
		"tulip":
			_cup(b,pc,size,glow,rng,6,1.15,0.9)
		"lily":
			_cup(b,pc,size,glow,rng,6,0.7,-0.7)
		"bell":
			b.xf=saved
			_bells(b,pts,pc,size,glow,rng)
	b.xf=saved
	if glow>0.3:
		_halos.append([saved.origin+top+Vector3(0,0.2,0),size*1.6,pc])

func _daisy(b:Batch,pc:Color,cc:Color,size:float,glow:float,rng:RandomNumberGenerator)->void:
	var cr:float=0.2*size*_rr(rng,0.9,1.5)
	var np:int=rng.randi_range(10,15)
	var pl:float=_rr(rng,0.55,0.9)*size
	var pw:float=pl*0.28
	for i in range(np):
		var a:float=TAU*i/np
		var dirh:Vector3=Vector3(cos(a),0.0,sin(a))
		_ribbon(b,dirh*cr*0.8,dirh,_rr(rng,0.05,0.35),-_rr(rng,0.3,0.7),pl,pw,2,1,pc.lerp(cc,0.15),pc.lightened(0.18),glow*0.2,glow*0.5,0.4,0.8)
	var top:Vector3=Vector3(0.0,cr*0.55,0.0)
	for q in range(9):
		var q0:float=TAU*q/9.0
		var q1:float=TAU*(q+1)/9.0
		b.tri(top,Vector3(cos(q0)*cr,0.0,sin(q0)*cr),Vector3(cos(q1)*cr,0.0,sin(q1)*cr),cc.lightened(0.15),cc,cc*0.85,Vector3(glow,glow*0.6,glow*0.6),Vector3(0.5,0.5,0.5))

func _cup(b:Batch,pc:Color,size:float,glow:float,rng:RandomNumberGenerator,np:int,a0:float,bend:float)->void:
	var pl:float=_rr(rng,0.9,1.4)*size
	for i in range(np):
		var a:float=TAU*i/np+rng.randf()*0.15
		var dirh:Vector3=Vector3(cos(a),0.0,sin(a))
		_ribbon(b,dirh*0.07*size,dirh,a0+_rr(rng,-0.1,0.1),bend,pl,0.5*size,3,1,pc*0.8,pc.lightened(0.25),glow*0.2,glow*0.8,0.5,0.9)
	for i in range(5):
		var a:float=TAU*i/5.0
		var dirh:Vector3=Vector3(cos(a),0.0,sin(a))
		_ribbon(b,dirh*0.03*size,dirh,1.35,-0.25,0.5*size,0.04*size,2,0,Color('fff0a0'),Color('ffb020'),0.6,1.0,0.4,0.6)

func _bells(b:Batch,pts:PackedVector3Array,pc:Color,size:float,glow:float,rng:RandomNumberGenerator)->void:
	var saved:Transform3D=b.xf
	var nb:int=rng.randi_range(5,8)
	for i in range(nb):
		var t:float=0.4+0.6*float(i)/nb
		var idx:int=clampi(int(t*4.0),0,3)
		var pa:Vector3=pts[idx].lerp(pts[idx+1],t*4.0-idx)
		var a:float=i*2.4
		var dirh:Vector3=Vector3(cos(a),0.0,sin(a))
		var bell_o:Vector3=pa+dirh*0.12*size
		b.xf=saved*Transform3D(Basis(Vector3.UP,a),bell_o)
		var bs:float=_rr(rng,0.8,1.15)*size*(1.15-0.5*float(i)/nb)
		var inner:Color=pc.lightened(0.3)
		_lathe(b,[0.0,0.08*bs,0.2*bs,0.34*bs,0.42*bs],[0.12*bs,0.04*bs,-0.18*bs,-0.45*bs,-0.62*bs],[0.0,0.0,0.0,0.0,0.07],[pc*0.8,pc*0.9,pc,pc.lightened(0.1),inner],[0.0,0.0,glow*0.3,glow*0.5,glow*0.9],[0.5,0.5,0.6,0.7,0.8],6)
	b.xf=saved

# ---------------------------------------------------------------- shrubs, grass, rocks
func _shrub(b:Batch,bi:int,size:float,rng:RandomNumberGenerator)->void:
	var nl:int=rng.randi_range(9,14)
	var c0:Color=_vary(SHRUB_B[bi],rng,0.05)
	var c1:Color=_vary(SHRUB_T[bi],rng,0.05)
	var glow:float=0.3 if (bi==1 or bi==3) else 0.0
	for i in range(nl):
		var a:float=TAU*i/nl+rng.randf()*0.4
		var dirh:Vector3=Vector3(cos(a),0.0,sin(a))
		var ring:float=float(i%3)/3.0
		_ribbon(b,dirh*0.15*size,dirh,_rr(rng,0.55,1.25)-ring*0.2,-_rr(rng,0.4,1.1),_rr(rng,1.3,2.2)*size*(1.0-ring*0.3),0.75*size,3,2,c0*0.8,c1,0.0,glow,0.15,0.75)

func _grass_clump(b:Batch,bi:int,size:float,rng:RandomNumberGenerator)->void:
	var nb:int=rng.randi_range(6,10)
	var tall:float=1.0
	if bi==3 or bi==2:
		tall=1.5
	var c0:Color=_vary(GRASS_B[bi],rng,0.05)
	var c1:Color=_vary(GRASS_T[bi],rng,0.05)
	var glow:float=0.0
	if bi==1:
		glow=0.7
	elif bi==3:
		glow=0.8
	for i in range(nb):
		var a:float=rng.randf()*TAU
		var dirh:Vector3=Vector3(cos(a),0.0,sin(a))
		var o:Vector3=dirh*_rr(rng,0.0,0.3)
		_ribbon(b,o,dirh,_rr(rng,1.0,1.45),-_rr(rng,0.3,1.2),_rr(rng,1.4,2.8)*size*tall,0.17*size,3,0,c0*0.8,c1,0.0,glow,0.1,1.2)

func _rock(b:Batch,bi:int,size:float,rng:RandomNumberGenerator)->void:
	var R:float=_rr(rng,0.6,1.2)*size
	var rock:Color=Color('8a8478').lerp(GROUND_B[bi],0.25)
	var moss:Color=GRASS_B[bi].lerp(GROUND_A[bi],0.4)
	var rows:int=4
	var cols:int=7
	var sx:float=_rr(rng,0.9,1.5)
	var sz:float=_rr(rng,0.8,1.3)
	var grid:Array=[]
	var ph:float=rng.randf()*10.0
	for r in range(rows+1):
		var polar:float=PI*0.5*float(r)/rows
		var row:Array=[]
		for c in range(cols):
			var az:float=TAU*c/cols
			var rn:float=1.0+0.28*sin(az*3.0+ph+polar*2.0)+0.15*sin(az*5.0+ph*2.0)
			var rad:float=R*rn
			row.append(Vector3(cos(az)*sin(polar+0.0)*rad*sx,cos(polar)*R*0.75*rn-R*0.15,sin(az)*sin(polar)*rad*sz))
		grid.append(row)
	for r in range(rows):
		for c in range(cols):
			var c2:int=(c+1)%cols
			var a:Vector3=(grid[r] as Array)[c] as Vector3
			var bb:Vector3=(grid[r] as Array)[c2] as Vector3
			var cc:Vector3=(grid[r+1] as Array)[c2] as Vector3
			var d:Vector3=(grid[r+1] as Array)[c] as Vector3
			var t0:float=clampf(1.0-float(r)/rows,0.0,1.0)
			var ca:Color=rock.lerp(moss,clampf(t0*1.3-0.1,0.0,0.85))
			var cb:Color=rock.lerp(moss,clampf((t0-0.25)*1.3,0.0,0.85))
			if r==0:
				b.tri(a,cc,d,ca,cb,cb,Vector3.ZERO,Vector3.ZERO)
			else:
				b.quad(a,bb,cc,d,ca,cb,0.0,0.0,0.0,0.0)

func _pebbles(b:Batch,bi:int,rng:RandomNumberGenerator)->void:
	for k in range(rng.randi_range(2,4)):
		var o:Vector3=Vector3(_rr(rng,-0.5,0.5),0.0,_rr(rng,-0.5,0.5))
		var r:float=_rr(rng,0.07,0.17)
		var pc:Color=Color('a39a8c').lerp(GROUND_A[bi],0.25)*_rr(rng,0.85,1.15)
		pc.a=1.0
		var top:Vector3=o+Vector3(0.0,r*0.85,0.0)
		for q in range(5):
			var a0:float=TAU*q/5.0
			var a1:float=TAU*(q+1)/5.0
			b.tri(top,o+Vector3(cos(a0)*r*1.2,0.0,sin(a0)*r),o+Vector3(cos(a1)*r*1.2,0.0,sin(a1)*r),pc.lightened(0.15),pc,pc*0.9,Vector3.ZERO,Vector3.ZERO)

func _tuft(b:Batch,bi:int,rng:RandomNumberGenerator)->void:
	var c0:Color=GRASS_B[bi]*_rr(rng,0.85,1.1)
	var c1:Color=GRASS_T[bi]*_rr(rng,0.85,1.05)
	c0.a=1.0
	c1.a=1.0
	var glow:float=0.35 if (bi==1 or bi==3) else 0.0
	var tall:float=1.5 if bi==2 or bi==3 else 1.0
	for i in range(4):
		var a:float=rng.randf()*TAU
		var dirh:Vector3=Vector3(cos(a),0.0,sin(a))
		_ribbon(b,dirh*_rr(rng,0.0,0.2),dirh,_rr(rng,1.0,1.4),-_rr(rng,0.2,0.9),_rr(rng,0.5,1.0)*tall,0.1,2,0,c0*0.85,c1,0.0,glow,0.1,0.8)

func _clover(b:Batch,bi:int,rng:RandomNumberGenerator)->void:
	var lc:Color=Color('5fa65a') if bi==0 else Color('9bb04a')
	lc=_vary(lc,rng,0.05)
	for k in range(rng.randi_range(2,4)):
		var o:Vector3=Vector3(_rr(rng,-0.6,0.6),0.0,_rr(rng,-0.6,0.6))
		var h:float=_rr(rng,0.18,0.4)
		var cen:Vector3=o+Vector3(0.0,h,0.0)
		b.tri(o,o+Vector3(0.015,0.0,0.0),cen,lc*0.7,lc*0.7,lc,Vector3.ZERO,Vector3(0.1,0.1,0.5))
		var a0:float=rng.randf()*TAU
		for l in range(3):
			var a:float=a0+TAU*l/3.0
			var d:Vector3=Vector3(cos(a),0.0,sin(a))
			var s:Vector3=d.cross(Vector3.UP)
			var r:float=_rr(rng,0.14,0.2)
			var mid:Vector3=cen+d*r*1.0+Vector3(0.0,0.02,0.0)
			var tip:Vector3=cen+d*r*2.0
			var lcc:Color=lc.lightened(0.1)
			b.tri(cen,mid+s*r*0.85,mid-s*r*0.85,lc,lcc,lcc,Vector3.ZERO,Vector3(0.5,0.6,0.6))
			b.tri(mid+s*r*0.85,tip,mid-s*r*0.85,lcc,lc.lightened(0.2),lcc,Vector3.ZERO,Vector3(0.6,0.7,0.6))
		if rng.randf()<0.4 and bi==0:
			var bl:Vector3=cen+Vector3(0.0,0.17,0.0)
			var bc:Color=Color('f2c6d8')
			for q in range(5):
				var qa:float=TAU*q/5.0
				var qb:float=TAU*(q+1)/5.0
				b.tri(bl+Vector3(0.0,0.13,0.0),bl+Vector3(cos(qa),0.0,sin(qa))*0.08,bl+Vector3(cos(qb),0.0,sin(qb))*0.08,bc.lightened(0.2),bc,bc,Vector3.ZERO,Vector3(0.7,0.7,0.7))

func _tiny_flower(b:Batch,bi:int,rng:RandomNumberGenerator)->void:
	var pal:Array=FLOWERS[bi] as Array
	var pc:Color=Color(pal[rng.randi()%pal.size()] as String)
	var h:float=_rr(rng,0.35,0.8)
	var s:Vector3=Vector3(_rr(rng,-0.1,0.1),h,_rr(rng,-0.1,0.1))
	var gc:Color=GRASS_B[bi]*0.9
	gc.a=1.0
	b.tri(Vector3.ZERO,Vector3(0.025,0.0,0.0),s,gc*0.7,gc*0.7,gc,Vector3.ZERO,Vector3(0.0,0.0,0.8))
	var glow:float=0.5 if (bi==1 or bi==3) else 0.0
	var r:float=_rr(rng,0.1,0.17)
	for q in range(5):
		var a0:float=TAU*q/5.0
		var a1:float=TAU*(q+1)/5.0
		b.tri(s+Vector3(0.0,0.02,0.0),s+Vector3(cos(a0),0.12,sin(a0))*r,s+Vector3(cos(a1),0.12,sin(a1))*r,FLOWER_CENTER[bi],pc,pc.lightened(0.1),Vector3(glow,glow,glow),Vector3(0.9,1.0,1.0))

func _tiny_mush(b:Batch,bi:int,rng:RandomNumberGenerator)->void:
	var cap:Color=Color(CAPS[bi][rng.randi()%4] as String)
	var glow:float=GLOW_K[bi]
	var gill:Color=GILL_C[bi]
	for k in range(rng.randi_range(1,3)):
		var o:Vector3=Vector3(_rr(rng,-0.5,0.5),0.0,_rr(rng,-0.5,0.5))
		var h:float=_rr(rng,0.18,0.42)
		var r:float=h*_rr(rng,0.6,0.95)
		_lathe_off(b,o,[0.04,0.035,0.0,r*0.8,r,0.0],[0.0,h,h,h+r*0.4,h+r*0.05,h+r*0.65],[STEM_C[bi]*0.8,STEM_C[bi],cap*0.8,cap,gill,cap],[0.0,0.0,glow*0.3,glow*0.2,glow*0.8,glow*0.1])

func _lathe_off(b:Batch,o:Vector3,rs:Array,ys:Array,cols:Array,es:Array)->void:
	var rr:Array=[]
	var yy:Array=[]
	var rb:Array=[]
	var ww:Array=[]
	for i in range(rs.size()):
		rr.append(rs[i])
		yy.append((ys[i] as float))
		rb.append(0.0)
		ww.append(0.1)
	var saved:Transform3D=b.xf
	b.xf=saved*Transform3D(Basis(),o)
	# order rings as stem(0,1), cap rim(3,4), top(5)
	var order:Array=[0,1,3,4]
	var r2:Array=[rs[0],rs[1],rs[3],rs[4],rs[5]]
	var y2:Array=[ys[0],ys[1],ys[1],ys[4],ys[5]]
	var c2:Array=[cols[0],cols[1],cols[3],cols[4],cols[5]]
	var e2:Array=[es[0],es[1],es[3],es[4],es[5]]
	var z:Array=[0.0,0.0,0.0,0.0,0.0]
	var w2:Array=[0.1,0.1,0.1,0.1,0.1]
	r2=[rs[0],rs[1],rs[3],rs[4],0.0]
	y2=[ys[0],ys[1],ys[1],ys[4],ys[5]]
	_lathe(b,r2,y2,z,c2,e2,w2,5)
	b.xf=saved
	if order.size()==0:
		return

# ---------------------------------------------------------------- far backdrop, fx
func _build_far()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=_seed*31+7
	var b:=Batch.new()
	var mist:Color=Color('b7a8e0')
	for k in range(70):
		var x:float=_rr(rng,-300.0,-60.0)
		var z:float=_rr(rng,-190.0,190.0)
		if x>-185.5 and absf(z)<97.0:
			continue
		var h:float=_hgt(x,z)
		var bi:int=_pick(_bio(clampf(x,-155.0,-36.0),clampf(z,-65.0,65.0)),rng)
		b.xf=Transform3D(Basis(Vector3.UP,rng.randf()*TAU),Vector3(x,h-0.4,z))
		var sz:float=_rr(rng,5.0,11.0)
		if rng.randf()<0.62:
			var cap:Color=Color(CAPS[bi][rng.randi()%4] as String).lerp(mist,0.38)
			var stem:Color=STEM_C[bi].lerp(mist,0.4)
			var H:float=sz*_rr(rng,1.6,2.6)
			var R:float=sz*_rr(rng,0.9,1.6)
			var gl:float=GLOW_K[bi]*0.7
			_lathe(b,[sz*0.34,sz*0.22,sz*0.2,sz*0.24],[0.0,H*0.3,H*0.7,H],[0.0,0.0,0.0,0.0],[stem*0.7,stem,stem,stem],[0.0,0.0,0.1,0.1],[0.0,0.0,0.0,0.0],6)
			_lathe(b,[0.0,R*0.55,R*0.9,R,R*0.7],[H+R*0.5,H+R*0.42,H+R*0.2,H-R*0.02,H+R*0.05],[0.0,0.0,0.0,0.04,0.0],[cap,cap,cap*0.85,cap.lerp(GILL_C[bi],0.5),GILL_C[bi]],[gl*0.1,gl*0.1,gl*0.15,gl*0.7,gl],[0.0,0.0,0.0,0.0,0.0],9)
		else:
			var cb:Color=FERN_B[bi].lerp(mist,0.4)
			var ct:Color=FERN_T[bi].lerp(mist,0.35)
			for f in range(5):
				b.xf=Transform3D(Basis(Vector3.UP,TAU*f/5.0+rng.randf()),Vector3(x,h-0.4,z))
				_frond(b,sz*_rr(rng,2.0,3.0),_rr(rng,0.2,0.6),_rr(rng,1.2,2.0),_rr(rng,0.2,1.4),9,sz*0.5,cb,ct,GLOW_K[bi]*0.3,0.0)
	var m:ArrayMesh=b.mesh()
	if m!=null:
		triangle_count+=b.tris
		var mi:=MeshInstance3D.new()
		mi.mesh=m
		mi.material_override=_plant_mat
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _build_fx()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=_seed*13+5
	# ground glow halos beneath luminous growth
	var hv:=PackedVector3Array()
	var hc:=PackedColorArray()
	var hu:=PackedVector2Array()
	var hi:int=0
	for hrec in _halos:
		var h:Array=hrec as Array
		var p:Vector3=h[0] as Vector3
		var r:float=h[1] as float
		var col:Color=h[2] as Color
		col.a=0.5
		if p.x>-37.0:
			continue
		var corners:Array[Vector2]=[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
		for cn in corners:
			var vx:float=p.x+cn.x*r
			var vz:float=p.z+cn.y*r
			hv.push_back(Vector3(vx,_gh(vx,vz)+0.12,vz))
			hc.push_back(col)
			hu.push_back(cn)
		hi+=4
	if hi>0:
		var idx:=PackedInt32Array()
		for q in range(hi/4):
			var o:int=q*4
			idx.push_back(o); idx.push_back(o+2); idx.push_back(o+1)
			idx.push_back(o); idx.push_back(o+3); idx.push_back(o+2)
		var arr:Array=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=hv
		arr[Mesh.ARRAY_COLOR]=hc
		arr[Mesh.ARRAY_TEX_UV]=hu
		arr[Mesh.ARRAY_INDEX]=idx
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		var mi:=MeshInstance3D.new()
		mi.mesh=m
		mi.material_override=_halo_mat
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end=110.0
		add_child(mi)
		_fx_nodes.append(mi)
		triangle_count+=hi/2
	# drifting motes: spores (north/west), pollen (south), a few fireflies east
	var mv:=PackedVector3Array()
	var mc:=PackedColorArray()
	var mu:=PackedVector2Array()
	var m2:=PackedVector2Array()
	var cnt:int=0
	var corn:Array[Vector2]=[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
	for k in range(520):
		var x:float=_rr(rng,REG_X0,-38.0)
		var z:float=_rr(rng,-REG_Z,REG_Z)
		var bi:int=_pick(_bio(x,z),rng)
		if bi==0 and rng.randf()<0.7:
			continue
		var p:Vector3=Vector3(x,_gh(x,z)+_rr(rng,0.6,6.0),z)
		var col:Color=MOTE_C[bi]
		col.a=_rr(rng,0.07,0.16)
		var ph:float=rng.randf()*TAU
		var sp:float=_rr(rng,0.25,0.7)
		for cn in corn:
			mv.push_back(p)
			mc.push_back(col)
			mu.push_back(cn)
			m2.push_back(Vector2(ph,sp))
		cnt+=1
	if cnt>0:
		var idx2:=PackedInt32Array()
		for q in range(cnt):
			var o:int=q*4
			idx2.push_back(o); idx2.push_back(o+2); idx2.push_back(o+1)
			idx2.push_back(o); idx2.push_back(o+3); idx2.push_back(o+2)
		var arr2:Array=[]
		arr2.resize(Mesh.ARRAY_MAX)
		arr2[Mesh.ARRAY_VERTEX]=mv
		arr2[Mesh.ARRAY_COLOR]=mc
		arr2[Mesh.ARRAY_TEX_UV]=mu
		arr2[Mesh.ARRAY_TEX_UV2]=m2
		arr2[Mesh.ARRAY_INDEX]=idx2
		var mm:=ArrayMesh.new()
		mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr2)
		mm.custom_aabb=AABB(Vector3(-190.0,-2.0,-100.0),Vector3(160.0,20.0,200.0))
		var mi2:=MeshInstance3D.new()
		mi2.mesh=mm
		mi2.material_override=_mote_mat
		mi2.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi2)
		_fx_nodes.append(mi2)
	_ground_mat.set_shader_parameter("path_tex",_path_texture())
	_ground_mat.set_shader_parameter("prect",Vector4(-185.5,-97.5,float(_pw)/PATH_PPU,float(_ph)/PATH_PPU))

# ---------------------------------------------------------------- per frame
func _apply_lod()->void:
	var big_end:float=55.0 if _low else 95.0
	var det_end:float=34.0
	for n in _big_nodes:
		n.visibility_range_end=big_end
	for n in _det_nodes:
		n.visibility_range_end=det_end
		n.visible=not _low
	for n in _fx_nodes:
		n.visible=not _low

func sync(s:Variant,t:float)->void:
	var lf:bool=false
	if typeof(s)==TYPE_OBJECT and s!=null:
		lf=(s as Object).get("low_fx")==true
	if lf!=_low:
		_low=lf
		_apply_lod()
	if _plant_mat!=null:
		_plant_mat.set_shader_parameter("focus",Vector3(s.p.x,Wilds.height(s.p)+.34 if s.p.x<Wilds.EDGE else .34,s.p.y))
		_plant_mat.set_shader_parameter("wind",(0.8 if _low else 1.0)*(1.0+0.25*sin(t*0.13)))
