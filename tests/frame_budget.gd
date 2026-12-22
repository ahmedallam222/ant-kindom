extends SceneTree
# Bug: "occasional freezes, mainly on cinematic". Headless CPU timings of the work that used to
# land in one frame: building a biome view when the ant crosses into it, building a room view on
# the frame she takes a gate, and saving the world. Asserts the structure of the fix (biomes and
# rooms are prepared ahead in budgeted steps, nothing is forced on arrival, the scene swap frame
# builds nothing) and prints the timings. This sandbox CPU is not a phone and draws nothing:
# shader compiles, GPU uploads, glow and shadow costs are not measured here.
# Run: godot --headless --path . --script res://tests/frame_budget.gd
const W=preload('res://src/World.gd')
const A=preload('res://src/Atlas.gd')
const Store=preload('res://src/Save.gd')
const RUN:=6.4/60.0
var passed:=0
var failed:=0
var game:Node

func check(ok:bool,name:String)->void:
	if ok: passed+=1
	else: failed+=1
	print(('PASS' if ok else 'FAIL')+' | '+name)

func us()->int: return Time.get_ticks_usec()

func _initialize()->void:
	call_deferred('go')

func cold_ms(V:Script,arg:Variant)->float:
	var v:Node3D=V.new()
	root.add_child(v)
	var t:=us()
	v.build(arg)
	var ms:=(us()-t)*.001
	v.free()
	return ms

func walk(s:W,a:Vector2,b:Vector2,step:float)->Dictionary:
	var worst:=0.0
	var worst_stream:=0.0
	var n:=int(a.distance_to(b)/step)
	for k in n+1:
		s.p=a.lerp(b,float(k)/n)
		var t:=us()
		game.update_scene(1.0/60.0)
		worst=maxf(worst,(us()-t)*.001)
		worst_stream=maxf(worst_stream,game.chunk_streamer.last_ms)
	return {'frame':worst,'stream':worst_stream}

func go()->void:
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var s:=W.new()
	s.inside=false
	s.fx=2
	s.low_fx=false
	game.s=s
	game.ui.s=s
	game.ui.mode='play'
	game.quality()
	game.update_scene(1.0/60.0)
	# One-shot costs, as the old code paid them inside a single frame.
	var cold:={}
	for k:String in ['river','desert','forest']:
		cold[k]=cold_ms({'river':preload('res://src/RiverView.gd'),'desert':preload('res://src/DesertView.gd'),'forest':preload('res://src/ForestView.gd')}[k],game.land)
	for z:int in [2,5,6]:
		cold[z]=cold_ms(game.frontier.VIEWS[z],game.land)
	print('cold one-frame builds (ms, this CPU): ',cold)
	# Running from the garden into each biome across its seam.
	var streamer:Node=game.chunk_streamer
	var budget:float=streamer.BUDGET_MS
	for leg:Array in [['river',Vector2(40,8),Vector2(100,8)],['desert',Vector2(10,0),Vector2(10,70)],['forest',Vector2(10,0),Vector2(10,-70)],['desert from river',Vector2(100,20),Vector2(100,80)]]:
		var r:=walk(s,leg[1],leg[2],RUN)
		print('run into %s: worst frame %.2f ms, worst streaming %.2f ms'%[leg[0],r.frame,r.stream])
		check(r.stream<budget+maxf(cold.river,maxf(cold.desert,cold.forest))*0.5,'%s: streaming never pays a whole biome build in one frame'%leg[0])
	var st:Dictionary=streamer.stats()
	check(st.forced==0,'every biome was ready before the ant reached it at run speed (forced %d)'%st.forced)
	check(st.steps>=12,'biomes were built in %d budgeted steps'%st.steps)
	# Walking up to each garden gate and taking it.
	for g:Array in A.GATES[1]:
		s.p=Vector2(0,0)
		s.zone=0
		game.update_scene(1.0/60.0)
		var before_builds:int=game.frontier.builds
		var before_forced:int=game.frontier.forced_steps
		var start:Vector2=g[1]+Vector2(0,-14.0 if g[1].y>0 else 14.0)
		var worst:=0.0
		var n:=int(start.distance_to(g[1])/RUN)
		for k in n+1:
			s.p=start.lerp(g[1],float(k)/n)
			game.update_scene(1.0/60.0)
			worst=maxf(worst,game.frontier.last_ms)
		s.interact()
		var t:=us()
		game.update_scene(1.0/60.0)
		var swap:=(us()-t)*.001
		print('%s: worst preparing frame %.2f ms, scene swap frame %.2f ms (cold build %.1f ms)'%[g[0],worst,swap,cold[g[2]]])
		check(game.frontier.forced_steps==before_forced and game.frontier.builds==before_builds+1,g[0]+': the room was fully prepared before the gate, nothing built on the swap frame')
		check(game.frontier.rooms.has(g[2]) and game.frontier.rooms[g[2]].visible,g[0]+': prepared room is the one shown')
		s.restore(W.new().snapshot())
		s.inside=false
		s.fx=2
	check(game.warmup.warmed+game.warmup.pending()>20,'prepared views queued %d materials for shader warm-up'%(game.warmup.warmed+game.warmup.pending()))
	# Saving.
	var f:=Store.new(89)
	f.base='user://budget_%d_'%us()
	var t:=us()
	for i in 5: f.commit(s)
	print('save commit (write + verify): %.2f ms each'%((us()-t)*.001/5.0))
	for k in ['0','1','0.tmp','1.tmp']: DirAccess.remove_absolute(ProjectSettings.globalize_path(f.base+k))
	check(game.SAVE_GAP>=0.4,'presses are saved within %.1f s, not on the frame of every press'%game.SAVE_GAP)
	print('TOTAL %d passed, %d failed'%[passed,failed])
	game.free()
	quit(1 if failed>0 else 0)
