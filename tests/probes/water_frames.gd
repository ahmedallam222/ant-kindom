extends 'res://tests/probes/captures.gd'
# Frame check of lagoon water response in the real scene: SHOTS=/absolute/existing/folder, optional SHOT_ONLY=day,rain,night.
# Each shot plays 0.1 s steps so ring history and rain ramp are real, then captures. Reports ring count and update cost.
const L=preload('res://src/Lagoon.gd')
# name, seconds (day clock), rain, afloat, start, end, yaw, pitch
const SHOTS:Array=[
	['day',0.0,false,false,Vector2(54,-3.6),Vector2(54,-9.0),0.0,0.3],
	['rain',200.0,true,true,Vector2(41,0),Vector2(48,0),-1.57,0.3],
	['night',720.0,false,true,Vector2(41,0),Vector2(49,0),-1.57,0.28]]
func go()->void:
	if OS.get_environment('SHOTS').is_empty() or DisplayServer.get_name()=='headless':
		quit(2)
		return
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.preview=5.0
	game.ui.mode='play'
	var selected:=OS.get_environment('SHOT_ONLY').split(',',false)
	for shot:Array in SHOTS:
		var name:String=shot[0]
		if not selected.is_empty() and not selected.has(name): continue
		var s:=W.new()
		game.s=s
		game.ui.s=s
		s.inside=false
		s.zone=0
		s.lang='en'
		s.ant_name='Dew'
		s.seconds=shot[1]
		s.overcast=1 if shot[2] else 0
		s.lake.riding=shot[3]
		s.lake.fruit=true
		s.lake.offered=name=='night'
		var a:Vector2=shot[4]
		var b:Vector2=shot[5]
		game.yaw=shot[6]
		game.pitch=shot[7]
		s.face=Vector2.UP.rotated(-game.yaw)
		game.preview+=2.0
		var steps:=50
		var cost:=0
		for i in steps+1:
			var k:=float(i)/steps
			s.p=a.lerp(b,k)
			s.velocity=(b-a)/(steps*0.1)
			if s.lake.riding:
				s.lake.boat=s.p
				s.lake.target=L.FAR
			game.preview+=0.1
			game.last_focus=Vector3.ONE*400
			var t0:=Time.get_ticks_usec()
			game.update_scene(0.1)
			cost+=Time.get_ticks_usec()-t0
		var lake:Object=game.reeds.lake
		print('WATER ',name,' rings=',lake.wk.alive(),' emitted=',lake.wk.emitted,' rain_k=',lake.rain_k,' update_us=',cost/(steps+1))
		if lake.wk.alive()==0: failed=true
		game.ui.bearing=game.yaw
		await capture(name)
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
