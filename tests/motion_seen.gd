extends SceneTree

const W=preload('res://src/World.gd')
const CamSolve=preload('res://src/CamSolve.gd')

var fails:=0
var watchdog_start_ms: int = 0
var watchdog_fired: bool = false


func check(ok:bool,msg:String) -> void:
	if ok:
		print('PASS | '+msg)
	else:
		fails += 1
		print('FAIL | '+msg)


func _initialize() -> void:
	watchdog_start_ms = Time.get_ticks_msec()
	call_deferred('go')


func _process(_delta: float) -> bool:
	if not watchdog_fired and Time.get_ticks_msec() - watchdog_start_ms > 45000:
		watchdog_fired = true
		print('MS | watchdog timeout')
		quit(2)
		return true
	return false


func go() -> void:
	print('MS | build')
	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)

	var s:=W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.fx = 1
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()

	game.preview += 1.0/60.0
	game.update_scene(1.0/60.0)
	var hero: Node = game.actors.get('hero')
	var skeletons: Array = []
	if hero != null:
		skeletons = hero.find_children('*','Skeleton3D',true,false)
	if skeletons.is_empty():
		print('MS | missing hero skeleton')
		fails += 1
		game.ambience.halt()
		game.player.stop()
		game.free()
		await process_frame
		print('TOTAL fails=',fails)
		quit(1)
		return
	var skel: Skeleton3D = skeletons[0]
	var head_idx: int = skel.find_bone('Head')
	if head_idx < 0:
		print('SEEN | no Head bone on the hero skeleton')
		check(false,'the hero skeleton exposes a Head bone')
		game.ambience.halt()
		game.player.stop()
		game.free()
		await process_frame
		print('TOTAL fails=',fails)
		quit(1)
		return

	print('MS | idle')
	for i in range(6):
		game.preview += 1.0/60.0
		game.update_scene(1.0/60.0)
	var idle_rot: Quaternion = skel.get_bone_pose_rotation(head_idx)

	print('MS | pickup')
	print_state(hero)
	s.items.append({'kind':'seed','at':s.p+Vector2(1.5,0.0),'inside':false,'deep':false,'zone':0})
	for i in range(10):
		game.preview += 1.0/60.0
		game.update_scene(1.0/60.0)
	print_state(hero)
	if not bool(hero.get('_attn_has')):
		print('STATE | items=',s.items.size())
		print('STATE | last=',s.items[s.items.size()-1])
	var attn_rot: Quaternion = skel.get_bone_pose_rotation(head_idx)
	var head_delta: float = idle_rot.angle_to(attn_rot)

	print('MS | run')
	for i in range(20):
		game.actor('hero','player',s.p+Vector2(0.05,0.0),false,Vector2(1,0),1.6,false,0.0)
		game.preview += 1.0/60.0
		game.update_scene(1.0/60.0)

	print('MS | dust')
	if game.dash_dust == null:
		print('MS | missing dash_dust')
		fails += 1
		game.ambience.halt()
		game.player.stop()
		game.free()
		await process_frame
		print('TOTAL fails=',fails)
		quit(1)
		return
	var dust_nodes: Array = game.dash_dust.find_children('*','MultiMeshInstance3D',true,false)
	if dust_nodes.is_empty():
		print('MS | missing dust_nodes')
		fails += 1
		game.ambience.halt()
		game.player.stop()
		game.free()
		await process_frame
		print('TOTAL fails=',fails)
		quit(1)
		return
	var dust: MultiMeshInstance3D = dust_nodes[0]
	var mm: MultiMesh = dust.multimesh
	if mm == null:
		print('MS | missing mm')
		fails += 1
		game.ambience.halt()
		game.player.stop()
		game.free()
		await process_frame
		print('TOTAL fails=',fails)
		quit(1)
		return
	var best_alpha: float = 0.0
	var best_xf: Transform3D = Transform3D.IDENTITY
	var best_i: int = -1
	var best_dist: float = INF
	var printed: int = 0

	print('DUST | mm=%s count=%d visible=%d node_pos=(%.3f,%.3f,%.3f) same=%s' % [str(mm.resource_name),mm.instance_count,mm.visible_instance_count,dust.global_position.x,dust.global_position.y,dust.global_position.z,str(mm == game.dash_dust.get('_multimesh'))])

	for i in range(mm.instance_count):
		var colour: Color = mm.get_instance_color(i)
		if colour.a <= 0.0:
			continue
		var instance_xf: Transform3D = mm.get_instance_transform(i)
		if printed < 24:
			print('DUST | live i=%d a=%.3f o=(%.3f,%.3f,%.3f)' % [i,colour.a,instance_xf.origin.x,instance_xf.origin.y,instance_xf.origin.z])
			printed += 1
		var dist: float = instance_xf.origin.distance_squared_to(hero.global_position)
		if dist < best_dist:
			best_dist = dist
			best_i = i
			best_alpha = colour.a
			best_xf = instance_xf

	if best_i < 0:
		print('DUST | pick none')
	else:
		var vis: bool = mm.visible_instance_count < 0 or best_i < mm.visible_instance_count
		print('DUST | pick i=%d alpha=%.3f origin=(%.3f,%.3f,%.3f) vis=%s' % [best_i,best_alpha,best_xf.origin.x,best_xf.origin.y,best_xf.origin.z,str(vis)])
	var xf: Transform3D = best_xf
	var depth: float = 0.0
	var px: float = 0.0
	if best_alpha <= 0.0:
		print('MS | no live puff')
	else:
		var puff_size: float = xf.basis.get_scale().x
		var local: Vector3 = game.cam.global_transform.affine_inverse()*xf.origin
		depth = -local.z
		if depth > 0.075:
			px = puff_size/(2.0*depth*tan(deg_to_rad(game.cam.fov)*0.5))*720.0

	print('MS | checks')
	print('SEEN | head_delta_rad=%.6f best_alpha=%.6f px=%.3f' % [head_delta,best_alpha,px])
	check(head_delta > 0.05,'head bone turns toward a nearby pickup')
	check(best_alpha > 0.2,'a dust puff is alive and opaque enough')
	check(Vector2(xf.origin.x,xf.origin.z).distance_to(s.p) <= 0.6,'the puff sits under the hero')
	check(depth > 0.075 and px >= 12.0,'the puff covers at least 12 pixels at play distance')

	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('TOTAL fails=',fails)
	quit(1 if fails > 0 else 0)


func print_state(hero: Node) -> void:
	var has: bool = bool(hero.get('_attn_has'))
	var yaw: float = float(hero.get('_attn_yaw'))
	var pitch: float = float(hero.get('_attn_pitch'))
	var skel_ok: bool = hero.get('_skel') != null
	var bone: int = int(hero.get('_bone_head'))
	print('STATE | has=%s yaw=%.4f pitch=%.4f skel=%s bone=%d' % [str(has),yaw,pitch,str(skel_ok),bone])
