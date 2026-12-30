extends SceneTree
## Every place the arrow sends the player has to offer something to do. A target with no verb is a
## dead end even when the arrow is right, and that is what the last four defects looked like from the
## player's side: the right place with nothing to press.
const W=preload('res://src/World.gd')
const A=preload('res://src/Atlas.gd')
const H=preload('res://src/House.gd')
const St=preload('res://src/Street.gd')
const Y=preload('res://src/Yard.gd')
var bad:=0
var ui
func ok(c:bool,m:String) -> void:
	print(('PASS | ' if c else 'FAIL | ')+m)
	if not c: bad+=1
func probe(s,tag:String) -> void:
	var at:Vector2=ui.objective_pos()
	s.p=at
	s.tick(1.0/60.0,Vector2.ZERO)
	var a:String=s.action()
	ok(a!='' and a!='look','%s: the arrow target %s offers a verb (%s)' % [tag,str(at),a])
# Three targets are meant to have no button: they resolve by standing there (a fact fires) or by
# walking through (the crossing). Those are checked by what they produce, not by a verb.
func probe_fact(s,tag:String,key:String) -> void:
	var at:Vector2=ui.objective_pos()
	s.p=at
	for i in 60: s.tick(1.0/60.0,Vector2.ZERO)
	ok(s.known.has(key),'%s: standing at %s fires %s' % [tag,str(at),key])
func _initialize() -> void:
	var s=W.new()
	var Hud: GDScript = load('res://src/Hud.gd')
	ui = Hud.new()
	root.add_child(ui)
	ui.start(s)
	ui.mode='play'
	for k in ['od_done','od_queen_done','d_shaft']: s.known.append(k)
	s.inside=false
	s.atlas.ack=3
	s.p=Vector2(10,0)
	probe(s,'garden obj_white')
	s.zone=2
	s.p=Vector2(0,11.6)
	probe_fact(s,'house obj_white','h_white')
	s.p=H.WHITE
	s.tick(1.0/60.0,Vector2.ZERO)
	probe(s,'house obj_pass empty-handed')
	s.cargo='crumb'
	probe(s,'house obj_pass with a crumb')
	s.cargo=''
	s.known.append('h_white'); s.known.append('h_pass')
	s.p=ui.objective_pos()
	for i in 600: s.tick(1.0/60.0,Vector2.ZERO)
	ok(float(s.house.get('watch',0.0))>0.0,'house obj_trade: standing at the wall starts the watch (%.1f)' % float(s.house.get('watch',0.0)))
	s.known.append('h_trade')
	s.zone=6
	s.p=Vector2(0,0)
	probe(s,'street obj_posts west')
	s.street.link.w=true
	probe(s,'street obj_posts east')
	s.street.link.e=true
	probe(s,'street obj_posts refuge')
	s.street.link.r=true
	s.street.net=true
	s.p=ui.objective_pos()
	ok(s.action()=='look','street obj_cross: the crossing is walked, not pressed (%s)' % s.action())
	s.street.ends=['shared']
	s.street.chamber='line'; s.street.settled=true
	probe(s,'street obj_feed')
	s.street.fed=true
	s.street.link.r=false
	probe(s,'street obj_root')
	s.street.ends=['shared','refuge']
	s.zone=0
	s.inside=false
	probe(s,'garden obj_resin entrance')
	s.zone=5
	probe(s,'yard')
	print('atlas_reach: %d failed' % bad)
	quit(1 if bad>0 else 0)
