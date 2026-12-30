extends SceneTree
## Every step of the Atlas chain has to point somewhere the player can act, in the room they are in.
## The arrow used to fall through to the tracked quest - q_river_falls at (148,0) - for every key that
## was not mapped, so inside the house and in the street it pointed at the river.
const W=preload('res://src/World.gd')
const A=preload('res://src/Atlas.gd')
const H=preload('res://src/House.gd')
const St=preload('res://src/Street.gd')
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
	s.p=Vector2(10,0)
	ok(ui.objective_pos()==A.HOUSE,'obj_white outside points at the way into the house (%s)' % str(ui.objective_pos()))
	s.zone=2
	s.p=Vector2(0,11.6)
	ok(ui.objective_pos()==H.WHITE,'obj_white inside points at the white lands (%s)' % str(ui.objective_pos()))
	s.known.append('h_white')
	ok(ui.objective_pos()==H.crumb_at(s.house),'obj_pass empty-handed points at a crumb (%s)' % str(ui.objective_pos()))
	s.cargo='crumb'
	ok(ui.objective_pos()==H.SPOTS['h_pass'],'obj_pass with a crumb points at the wedge (%s)' % str(ui.objective_pos()))
	s.cargo=''
	s.known.append('h_pass')
	ok(ui.objective_pos()==H.SLC,'obj_trade points at the wall (%s)' % str(ui.objective_pos()))
	s.known.append('h_trade')
	s.zone=6
	s.p=Vector2(0,0)
	ok(ui.objective_pos()==St.ST_W,'obj_posts points at the west post first (%s)' % str(ui.objective_pos()))
	s.street.link.w=true
	ok(ui.objective_pos()==St.ST_E,'then the east post (%s)' % str(ui.objective_pos()))
	s.street.link.e=true
	ok(ui.objective_pos()==St.REF,'then the refuge (%s)' % str(ui.objective_pos()))
	s.street.link.r=true
	s.street.net=true
	ok(absf(ui.objective_pos().y+2.2)<0.01 and absf(ui.objective_pos().x)<25.0,'obj_cross points into the street, not the river (%s)' % str(ui.objective_pos()))
	s.street.ends=['shared']
	ok(ui.objective_pos()==St.post(s.street),'obj_feed points at the post the fungus goes to (%s)' % str(ui.objective_pos()))
	s.street.fed=true
	ok(ui.objective_pos()==St.REF,'obj_root points at the refuge link (%s)' % str(ui.objective_pos()))
	s.street.ends=['shared','refuge']
	ok(ui.objective_pos()==A.SCRAP,'obj_resin points at the yard entrance from the garden (%s)' % str(ui.objective_pos()))
	s.zone=5
	ok(ui.objective_pos()==A.ROOMS[5].mouth(s.yard),'in the yard the arrow points at the way out, the can (%s)' % str(ui.objective_pos()))
	print('atlas_arrow: %d failed' % bad)
	quit(1 if bad>0 else 0)
