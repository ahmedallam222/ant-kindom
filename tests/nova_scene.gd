extends SceneTree
# 07B headless scene sync: the real Main scene builds and shows the trail, nurse and Nova.
const W=preload('res://src/World.gd')
const Care=preload('res://src/NovaCare.gd')
var game:Node
var errors:=0
func _initialize()->void:
	call_deferred('test')
func check(ok:bool,k:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+k)
	if not ok: errors+=1
func test()->void:
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var s:=W.new()
	game.s=s
	game.ui.s=s
	game.ui.mode='play'
	for j in 1900: s.tick(.05)
	s.inside=false
	s.p=W.WEB+Vector2(-1,3)
	s.tick(.05)
	game.update_scene(.05)
	var trail:Node=game.land.care_view
	check(trail.torn.visible and not trail.prints.visible,'torn web visible after Nova escapes alone')
	for j in 600:
		if s.at(s.scout,1.0): break
		s.tick(.04,(s.scout-s.p).limit_length())
	s.interact()
	for j in 200:
		var ahead:Vector2=s.scout+s.scout.direction_to(Care.NURSE)*1.4
		s.tick(.04,(ahead-s.p).limit_length()*.6)
		game.update_scene(.04)
	check(Care.escorting(s),'escort active in scene')
	check(trail.prints.visible and trail.cross.visible,'limping prints and nurse marker shown')
	check(game.actors.has('nv_nurse') and game.actors.has('nova') and game.actors.nova.visible,'Nova and nurse actors present')
	game.ui.queue_redraw()
	# A new colony shows the opening line first; this test is about Nova's guidance, not that.
	for k in ['od_done', 'od_queen_done']:
		if not s.known.has(k): s.known.append(k)
	check(game.ui.text('nv_lead')!='nv_lead' and game.ui.guidance_key().begins_with('nv_'),'HUD shows localized 07B guidance')
	s.lang='ar'
	check(game.ui.text('nv_wait')==Care.TXT.nv_wait[0],'Arabic text resolves')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('TOTAL errors ',errors)
	quit(1 if errors else 0)
