extends SceneTree
## The river quest end to end: the line names the raft, boarding it carries the player to the falls,
## the crossing completes q_river_falls, and claiming pays what the catalog promises. The quest was
## tracked from the first frame with nothing naming the raft, so the only guidance pointed at a
## waterfall on the far side of water the player cannot walk across.
const W=preload('res://src/World.gd')
const R=preload('res://src/River.gd')
const Q=preload('res://src/Quests.gd')
var bad:=0
var ui
func ok(c:bool,m:String) -> void:
	print(('PASS | ' if c else 'FAIL | ')+m)
	if not c: bad+=1
func _initialize() -> void:
	var s=W.new()
	var Hud: GDScript = load('res://src/Hud.gd')
	ui = Hud.new()
	root.add_child(ui)
	ui.start(s)
	ui.mode='play'
	for k in ['od_done','od_queen_done','d_shaft']: s.known.append(k)
	s.inside=false
	s.p=R.RAFT_START
	ok(ui.guidance_key()=='rv_go_raft','the river line names the raft (%s)' % ui.guidance_key())
	ok(ui.objective_pos()==R.RAFT_START,'the arrow points at the raft, not across the water (%s)' % str(ui.objective_pos()))
	ok(s.action()=='rv_board','the raft is boardable where the line points (action=%s)' % s.action())
	s.interact()
	ok(bool(s.river.riding),'boarding starts the ride')
	ok(ui.guidance_key()=='rv_go_ride','while riding the line says to let the current carry you (%s)' % ui.guidance_key())
	var t:=0
	while int(s.river.crossings)==0 and t<3600:
		s.tick(1.0/60.0,Vector2.ZERO)
		t+=1
	ok(int(s.river.crossings)==1,'the ride reaches the falls and counts a crossing (%d after %.0fs)' % [int(s.river.crossings),t/60.0])
	ok(bool(s.quests.get('done',{}).get('q_river_falls',false)),'the crossing completes q_river_falls')
	var before:=int(s.stocks)
	ok(Q.claim(s,'q_river_falls'),'the quest can be claimed')
	ok(int(s.stocks)==before+2,'claiming pays the catalog reward (%d -> %d)' % [before,int(s.stocks)])
	ok(float(s.life.get('swim',0.0))>0.0,'claiming pays the swim skill (%s)' % str(s.life.get('swim','-')))
	print('river_quest: %d failed' % bad)
	quit(1 if bad>0 else 0)
