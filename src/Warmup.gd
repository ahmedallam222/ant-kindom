extends Node3D
# Shader warm-up. GL Compatibility compiles a material's shader the first time something draws
# with it, inside that frame. Rooms and biomes prepared hidden (Frontier.prepare,
# ChunkStreamer) would otherwise compile all their materials on the frame they first appear.
# collect() queues every material of a freshly prepared view; step() draws a few of them per
# frame on specks a few millimetres wide just in front of the camera (plain and instanced, as
# MultiMesh draws use their own variant), then removes them the next frame.
# Measured nothing on a phone: compile cost and whether the driver caches are device-specific.
const PER_FRAME:=10
const SPECK:=0.004
var queue:Array=[] # [Material, bool instanced]
var seen:Dictionary={}
var probes:Array[Node]=[]
var warmed:=0
var _quad:QuadMesh
var warm_viewport:SubViewport
var warm_camera:Camera3D
const WARM_LAYER:=1<<19


func _ready() -> void:
	warm_viewport=SubViewport.new()
	warm_viewport.size=Vector2i(64,64)
	warm_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	warm_viewport.transparent_bg=true
	warm_viewport.disable_3d=false
	warm_viewport.gui_disable_input=true
	add_child(warm_viewport)
	warm_camera=Camera3D.new()
	warm_camera.cull_mask=WARM_LAYER
	warm_camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	warm_viewport.add_child(warm_camera)
	warm_camera.current=true
	warm_camera.global_position=global_position+global_basis.z.normalized()*0.05
	warm_camera.look_at(global_position,global_basis.y.normalized())

func collect(root:Node)->void:
	if root==null: return
	for node in root.find_children('*','GeometryInstance3D',true,false)+[root]:
		if not node is GeometryInstance3D: continue
		var gi:GeometryInstance3D=node
		var instanced:=gi is MultiMeshInstance3D
		_add(gi.material_override,instanced)
		var mesh:Mesh=null
		if gi is MeshInstance3D:
			mesh=(gi as MeshInstance3D).mesh
			for i in (gi as MeshInstance3D).get_surface_override_material_count():
				_add((gi as MeshInstance3D).get_surface_override_material(i),false)
		elif instanced and (gi as MultiMeshInstance3D).multimesh!=null:
			mesh=(gi as MultiMeshInstance3D).multimesh.mesh
		if mesh!=null:
			for i in mesh.get_surface_count(): _add(mesh.surface_get_material(i),instanced)

func _add(m:Material,instanced:bool)->void:
	if m==null: return
	var key:=str(m.get_instance_id())+('i' if instanced else '')
	if seen.has(key): return
	seen[key]=true
	queue.append([m,instanced])

func pending()->int:
	return queue.size()

func step(cam:Camera3D)->void:
	for p in probes: p.queue_free()
	probes.clear()
	if queue.is_empty() or cam==null or not cam.is_inside_tree():
		warm_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	warm_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	if _quad==null:
		_quad=QuadMesh.new()
		_quad.size=Vector2.ONE*SPECK
	for k in mini(PER_FRAME,queue.size()):
		var job:Array=queue.pop_front()
		var at:=Vector3((k-(PER_FRAME-1)*0.5)*SPECK*0.5,0.0,0.0)
		var node:GeometryInstance3D
		if job[1]:
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=_quad
			mm.instance_count=1
			mm.set_instance_transform(0,Transform3D.IDENTITY)
			var mmi:=MultiMeshInstance3D.new()
			mmi.multimesh=mm
			node=mmi
		else:
			var mi:=MeshInstance3D.new()
			mi.mesh=_quad
			node=mi
		node.material_override=job[0]
		node.layers=WARM_LAYER
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=1.0
		add_child(node)
		node.transform=Transform3D(Basis.IDENTITY,at)
		probes.append(node)
		warmed+=1
