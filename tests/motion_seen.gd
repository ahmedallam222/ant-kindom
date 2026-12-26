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
	# MultiMesh buffers are empty in --headless, so only the counter is checked here; the look is verified in a real render.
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
	var active: int = int(game.dash_dust.active_count())
	print('DUST | active=%d' % active)
	check(active > 0,'the dash dust system produced live puffs while the hero ran')

	print('MS | checks')
	print('SEEN | head_delta_rad=%.6f' % head_delta)
	check(head_delta > 0.05,'head bone turns toward a nearby pickup')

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
