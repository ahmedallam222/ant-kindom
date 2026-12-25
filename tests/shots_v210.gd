extends SceneTree
# Visual check (not in CI): SHOTS=/dir xvfb-run godot --rendering-driver opengl3 --resolution 1600x720 --script res://tests/shots_v210.gd
const W=preload('res://src/World.gd')
var game:Node
func _initialize()->void:
	call_deferred('go')
func go()->void:
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	for row:Array in [['clear',0],['rain',1]]:
		var s:=W.new()
		game.s=s
		game.ui.s=s
		game.ui.mode='play'
		s.lang='ar'
		s.inside=false
		s.seconds=32.0
		s.overcast=row[1]
		s.world_events.weather='overcast' if row[1]==1 else 'clear'
		s.p=Vector2(0,12)
		game.pitch=.32
		s.ttl=5.0 if row[1]==1 else 0.0
		s.notice='wx_overcast' if row[1]==1 else 'wx_clear'
		for i in 20:
			game.last_focus=Vector3.ONE*400
			game.update_scene(.05)
			await process_frame
		game.ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var shot_path := OS.get_environment('SHOTS').path_join(row[0]+'.png')
		if root.get_texture().get_image().save_png(shot_path) != OK:
			push_error('failed to write '+shot_path)
			quit(1)
			return
	quit(0)
