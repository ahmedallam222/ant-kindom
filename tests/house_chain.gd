extends SceneTree
## The house chain on foot: find the white lands, then make the air path the fan asks for. Both steps
## have to be reachable and the line and arrow have to follow them, because the house is where the
## campaign goes after the nest.
const W=preload('res://src/World.gd')
const H=preload('res://src/House.gd')
const A=preload('res://src/Atlas.gd')
var bad:=0
var ui
func ok(c:bool,m:String) -> void:
	print(('PASS | ' if c else 'FAIL | ')+m)
	if not c: bad+=1
func walk(s,to:Vector2,limit:int=4000) -> bool:
	for i in limit:
		if (to-s.p).length()<0.6: return true
		s.tick(1.0/60.0,(to-s.p).normalized())
	return false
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
	# The line answers what is in front of the player. Twenty metres from the nest, that is the colony's own
	# work (the chapter: founding and first forage), not a house 148 m away. Out in the world the story chain
	# takes the line back, which the rest of this test walks step by step.
	ok(ui.guidance_key()=='ch_forage','the garden line names the colony chapter (%s)' % ui.guidance_key())
	ok(ui.objective_pos()==A.HOUSE,'the garden arrow points at the way in (%s)' % str(ui.objective_pos()))
	s.zone=2
	s.p=Vector2(0,11.6)
	ok(ui.objective_pos()==H.WHITE,'inside the house the arrow points at the white lands, not the door (%s)' % str(ui.objective_pos()))
	ok(walk(s,H.WHITE),'the white lands can be walked to (%s)' % str(s.p))
	s.tick(1.0/60.0,Vector2.ZERO)
	ok(s.known.has('h_white'),'reaching them records h_white')
	# Empty-handed the line already asks for the crumb, which is the actionable half of the air path.
	ok(ui.guidance_key()=='obj_pass_crumb','the line moves to the air path (%s)' % ui.guidance_key())
	s.p=H.WEDGE
	s.tick(1.0/60.0,Vector2.ZERO)
	ok(ui.guidance_key()=='obj_pass_crumb','empty-handed at the fan the line asks for a crumb (%s)' % ui.guidance_key())
	ok(s.action()!='h_wedge','and the wedge is not offered without one (action=%s)' % s.action())
	ok(ui.objective_pos()==H.crumb_at(s.house),'the arrow points at the crumb (%s)' % str(ui.objective_pos()))
	s.cargo='crumb'
	ok(s.action()=='h_wedge','with a crumb the wedge is offered (action=%s)' % s.action())
	s.interact()
	ok(s.known.has('h_pass'),'wedging it secures the air path')
	ok(ui.guidance_key()=='obj_trade','and the line moves on (%s)' % ui.guidance_key())
	ok(ui.objective_pos()==H.SLC,'the arrow points at the wall the trade happens behind (%s)' % str(ui.objective_pos()))
	# Nine seconds of standing still with nothing on screen reads as a broken control, so the pill
	# counts them. It is drawn from _draw, so this checks the value the draw reads.
	s.p=H.SLC
	s.tick(1.0/60.0,Vector2.ZERO)
	ok(float(s.house.get('watch',0.0))>0.0,'standing at the wall starts the watch (%.1f)' % float(s.house.get('watch',0.0)))
	ok(String(s.house.get('a7',''))=='','nothing is revealed before the watch completes')
	for i in 660: s.tick(1.0/60.0,Vector2.ZERO)
	ok(String(s.house.get('a7',''))=='secret','watching it through reveals the trade (a7=%s)' % str(s.house.get('a7','')))
	ok(s.known.has('h_trade'),'and records h_trade')
	ok(ui.guidance_key()=='obj_posts','and the line moves on (%s)' % ui.guidance_key())
	print('house_chain: %d failed' % bad)
	quit(1 if bad>0 else 0)
