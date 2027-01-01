extends SceneTree
# Controlled GL sample. Never use software timings as a phone FPS estimate.
# godot --resolution 960x540 --audio-driver Dummy --path . --script res://tests/probes/frame_probe.gd
const W=preload('res://src/World.gd')
const COUNT:=32
const WARMUP:=8
var game:Node
func _initialize()->void:
	call_deferred('bench')
func bench()->void:
	if DisplayServer.get_name()=='headless':
		quit(2)
		return
	print('ADAPTER ',RenderingServer.get_video_adapter_name(),' ',root.size)
	for low:bool in [false,true]:
		game=load('res://Main.tscn').instantiate()
		root.add_child(game)
		game.set_process(false)
		game.set_physics_process(false)
		game.ui.mode='play'
		for tag:String in ['branch','reef','return']:
			await sample(tag,low)
		game.ambience.halt()
		game.player.stop()
		game.free()
		await process_frame
	quit()
func sample(tag:String,low:bool)->void:
	var s:=W.new()
	game.s=s
	game.ui.s=s
	s.inside=false
	s.low_fx=low
	s.seconds=25
	game.quality()
	Engine.max_fps=0
	game.yaw=0.0
	game.pitch=.4
	match tag:
		'branch':
			s.p=W.A.Climb.START
			s.interact()
			s.atlas.climb.t=12.5
			W.A.Climb.place(s)
		'reef':
			s.p=Vector2(9,0)
			s.atlas.sea.active=true
			s.atlas.sea.depth=4.4
			s.atlas.sea.air=54.6
			game.yaw=-1.57
		'return': s.p=Vector2(0,14.5)
	var samples:Array[float]=[]
	var logic:Array[float]=[]
	var previous:=Time.get_ticks_usec()
	var first:=0.0
	for i in COUNT+WARMUP:
		var start:=Time.get_ticks_usec()
		s.tick(1.0/60.0,W.A.Climb.stick(s,Vector2.UP) if tag=='branch' else Vector2.UP)
		var cost:float=(Time.get_ticks_usec()-start)*.001
		game.preview=3.2+i/60.0
		game.update_scene(1.0/60.0)
		game.ui.queue_redraw()
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		if i==0: first=(now-previous)*.001
		if i>=WARMUP:
			samples.append((now-previous)*.001)
			logic.append(cost)
		previous=now
	samples.sort()
	logic.sort()
	print('PROBE ',tag,' low=',low,' n=',COUNT,' first_ms=',first,' median_ms=',(samples[15]+samples[16])*.5,' p95_ms=',samples[30],' logic_median_ms=',(logic[15]+logic[16])*.5,' engine_static_mib=',snappedf(OS.get_static_memory_usage()/1048576.0,.1))
	if tag=='reef': print('REEF_BUILD_MS ',game.ocean.load_ms)
