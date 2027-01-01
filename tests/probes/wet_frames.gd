extends 'res://tests/probes/captures.gd'
# Same garden pose dry, soaked in rain, and close on the ant. Needs a display and SHOTS.
func scene(rain:bool,fx:int,label:String,zoom:float)->Image:
	var s:=W.new()
	game.s=s
	game.ui.s=s
	game.ui.mode='play'
	game.ui.zoom=zoom
	s.inside=false
	s.fx=fx
	s.seconds=25.0
	s.p=Vector2(0,12)
	s.overcast=1 if rain else 0
	s.tick(.05)
	game.yaw=0
	game.pitch=.3
	game.ui.bearing=game.yaw
	game.quality()
	game.land.meadow.wetness=.99 if rain else .01
	await capture(label)
	return root.get_texture().get_image()

func mean(img:Image)->float:
	var total:=0.0
	for y in range(0,img.get_height(),8):
		for x in range(0,img.get_width(),8): total+=img.get_pixel(x,y).get_luminance()
	return total/float((img.get_height()/8)*(img.get_width()/8))

func go()->void:
	if OS.get_environment('SHOTS').is_empty() or DisplayServer.get_name()=='headless':
		quit(2)
		return
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.preview=3.2
	var dry:=await scene(false,2,'garden_dry_cinematic',1.0)
	var wet:=await scene(true,2,'garden_wet_cinematic',1.0)
	await scene(true,1,'garden_wet_balanced',1.0)
	await scene(true,0,'garden_wet_light',1.0)
	await scene(true,2,'ant_wet_close',.75)
	await scene(false,2,'ant_dry_close',.75)
	var a:=mean(dry)
	var b:=mean(wet)
	print('LUMA dry=',snappedf(a,.001),' wet=',snappedf(b,.001))
	if absf(a-b)<.005:
		print('FAIL rain changes nothing on screen')
		failed=true
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
