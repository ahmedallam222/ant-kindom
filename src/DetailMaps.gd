extends RefCounted
# Cached seamless micro-detail maps and material tuning for the Blender models, plus contact shadows.
const SIZE:=256
static var _maps:Dictionary={}
static var _shadow_mat:ShaderMaterial

# kind -> [noise frequency, noise type, albedo floor, normal strength]
const RECIPES:={
	'chitin':[0.11,FastNoiseLite.TYPE_CELLULAR,0.82,3.0],
	'wood':[0.035,FastNoiseLite.TYPE_SIMPLEX,0.66,5.0],
	'stone':[0.03,FastNoiseLite.TYPE_CELLULAR,0.68,7.0],
	'soft':[0.05,FastNoiseLite.TYPE_SIMPLEX,0.84,2.5],
	'metal':[0.09,FastNoiseLite.TYPE_SIMPLEX,0.92,0.8],
}

static func maps(kind:String) -> Dictionary:
	if _maps.has(kind): return _maps[kind]
	var recipe:Array=RECIPES[kind]
	var noise:=FastNoiseLite.new()
	noise.seed=2100
	noise.frequency=recipe[0]
	noise.noise_type=recipe[1]
	noise.fractal_octaves=4
	var height:=noise.get_seamless_image(SIZE,SIZE)
	height.convert(Image.FORMAT_RGB8)
	var albedo:=height.duplicate() as Image
	var rough:=height.duplicate() as Image
	var floor_value:float=recipe[2]
	for y in SIZE:
		for x in SIZE:
			var h:=height.get_pixel(x,y).r
			var a:=lerpf(floor_value,1.0,h)
			albedo.set_pixel(x,y,Color(a,a,a))
			var r:=lerpf(1.0,0.64,h)
			rough.set_pixel(x,y,Color(r,r,r))
	var normal:=height.duplicate() as Image
	normal.convert(Image.FORMAT_RF)
	normal.bump_map_to_normal_map(float(recipe[3]))
	var out:={}
	for pair:Array in [['albedo',albedo],['rough',rough],['normal',normal]]:
		var image:Image=pair[1]
		image.generate_mipmaps()
		out[pair[0]]=ImageTexture.create_from_image(image)
	_maps[kind]=out
	return out

static func kind_of(model_id:String,material_name:String) -> String:
	var n:=material_name.to_lower()
	for skip:String in ['glass','crystal','wing','ink','fill','puddle','face']:
		if n.contains(skip): return ''
	for key:String in ['steel','gold','metal','rim','lid','hands','cappaint','capwear','capemblem']:
		if n.contains(key): return 'metal'
	if n.contains('rock') or n.contains('moss'): return 'stone'
	for key:String in ['wood','twig','cone','acorn','block','leather']:
		if n.contains(key): return 'wood'
	if model_id.begins_with('ant_') or model_id in ['rhino_beetle','ladybug','wasp','jumping_spider','pill_bug','aphid']: return 'chitin'
	return 'soft'

# Safe to call repeatedly: imported materials are shared, so each is tuned once.
static func apply(material:BaseMaterial3D,model_id:String) -> void:
	if material.has_meta('detailed'): return
	material.set_meta('detailed',true)
	var n:=String(material.resource_name).to_lower()
	if n.contains('eye') or n.contains('pupil'):
		material.roughness=0.08
		material.metallic_specular=0.8
		return
	var kind:=kind_of(model_id,n)
	if kind=='': return
	if model_id.begins_with('ant_') and n.ends_with('trim'):
		material.albedo_color=Color(0.36,0.19,0.07)
	var tex:=maps(kind)
	material.uv1_triplanar=true
	material.uv1_scale=Vector3.ONE*(3.0 if kind=='chitin' else 1.6)
	material.albedo_texture=tex.albedo
	material.normal_enabled=true
	material.normal_texture=tex.normal
	material.normal_scale=0.6
	material.roughness_texture=tex.rough
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if kind=='chitin':
		material.roughness=0.42
		material.metallic=0.08
		material.metallic_specular=0.65

static func contact_shadow(width:float,depth:float) -> MeshInstance3D:
	if _shadow_mat==null:
		var shader:=Shader.new()
		shader.code="""shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
void fragment(){
 ALBEDO=vec3(0.02,0.015,0.01);
 ALPHA=0.5*(1.0-smoothstep(0.15,1.0,length(UV-vec2(0.5))*2.0));
}
"""
		_shadow_mat=ShaderMaterial.new()
		_shadow_mat.shader=shader
	var plane:=PlaneMesh.new()
	plane.size=Vector2(width,depth)
	var node:=MeshInstance3D.new()
	node.name='ContactShadow'
	node.mesh=plane
	node.material_override=_shadow_mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
