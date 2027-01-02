extends Control
const W=preload('res://src/World.gd')
const SquadMod=preload('res://src/Squad.gd')
const Hunger=preload('res://src/Hunger.gd')
const Thief=preload('res://src/Thief.gd')
const A=preload('res://src/Atlas.gd')
const Words=preload('res://content/Words.gd')
const HouseWords=preload('res://src/HouseWords.gd')
const YardWords=preload('res://src/YardWords.gd')
const StreetWords=preload('res://src/StreetWords.gd')
const F=preload('res://assets/font.ttf')
const CREAM:=Color('fff5d6')
const GOLD:=Color('ffcf69')
const DARK:=Color('0a211eee')
const INK:=Color('0b2421')
const JADE:=Color('9cf5ca')
# Region colours match the 3D gate markers in Frontier.COLORS.
const ZONE_COLORS:={1:Color('93de81'),2:Color('ffbf64'),3:Color('65ece6'),4:Color('94a2ff'),5:Color('ee8c49'),6:Color('ff8bac')}
const GATE_DEST:={'to_garden':1,'to_house':2,'to_lake':3,'to_deep':4,'to_yard':5,'to_street':6}
const ROOM_BOX:=Vector2(23,16)
const ENDING_MS:=11000
const ARM_MS:=4000
signal command(id:String)
signal orbit(delta:Vector2)
static var _words:Dictionary={}
var s:W
# The camera, handed over by Main so the objective arrow can point at where the target is on screen.
var cam:Camera3D
var mode:='title'
var bearing:=0.0
var page:=0
var book_tab:='journal'
var slot_names:Array=[]
var centers:Dictionary={}
var fingers:Dictionary={}
var origin:=Vector2.ZERO
var stick:=Vector2.ZERO
var name_edit:=LineEdit.new()
var labels:Dictionary={}
var safe:=Vector2(40,24)
var zoom:=1.0
var display_touch:=true
var ending_seen:=-1
var ending_ms:=0
var replay_ms:=-100000

func start(state:W) -> void:
	s=state
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction=Control.LAYOUT_DIRECTION_LTR
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(name_edit)
	name_edit.add_theme_font_override('font',F)
	name_edit.add_theme_font_size_override('font_size',25)
	name_edit.max_length=14
	name_edit.alignment=HORIZONTAL_ALIGNMENT_CENTER
	name_edit.placeholder_text='ندى  /  Dew'
	name_edit.clear_button_enabled=true
	name_edit.text_submitted.connect(func(_t:String)->void:name_edit.release_focus())
	name_edit.size=Vector2(310,51)
	name_edit.add_theme_stylebox_override('normal',panel(Color('29463d'),24))
	name_edit.add_theme_stylebox_override('focus',panel(Color('375748'),24))
	update_safe_area()

func update_safe_area() -> void:
	if OS.has_feature('android'):
		var r:=DisplayServer.get_display_safe_area()
		var screen:=DisplayServer.screen_get_size()
		var scale_factor:=720.0/maxf(1,screen.y)
		safe.x=maxf(42,maxf(r.position.x,screen.x-r.end.x)*scale_factor+15)
		safe.y=maxf(24,maxf(r.position.y,screen.y-r.end.y)*scale_factor+8)

func _notification(what:int) -> void:
	if what==NOTIFICATION_RESIZED:
		update_safe_area()
		queue_redraw()

# One merged table: core words plus the three regional word files (h_, y_, st_ keys).
static func words() -> Dictionary:
	if _words.is_empty():
		_words.merge(Words.TXT)
		_words.merge(A.Hunt.TXT)
		_words.merge(A.Pact.TXT)
		_words.merge(preload('res://src/NovaCare.gd').TXT)
		_words.merge(A.Climb.TXT)
		_words.merge(A.Storm.TXT)
		_words.merge(preload('res://content/SeaWords.gd').TXT)
		_words.merge(preload('res://content/WildWords.gd').TXT)
		_words.merge(preload('res://content/EcoWords.gd').TXT)
		_words.merge(preload('res://content/CouncilWords.gd').TXT)
		_words.merge(preload('res://content/S3Words.gd').TXT)
		_words.merge(preload('res://content/S4Words.gd').TXT)
		_words.merge(preload('res://content/S5Words.gd').TXT)
		_words.merge(preload('res://content/P1Words.gd').TXT)
		_words.merge(preload('res://content/P2Words.gd').TXT)
		_words.merge(preload('res://content/P3Words.gd').TXT)
		_words.merge(preload('res://content/P4Words.gd').TXT)
		_words.merge(preload('res://content/P5Words.gd').TXT)
		_words.merge(preload('res://content/P23Words.gd').TXT)
		_words.merge(HouseWords.TXT)
		_words.merge(YardWords.TXT)
		_words.merge(StreetWords.TXT)
		_words.merge(preload('res://src/Tunnel.gd').TXT)
	return _words

## Every key the HUD actually asks for this session. A word nobody ever asks for is either a dead
## string or a path that stopped working, and only the list can tell you which. Read by the text
## harness; costs one dictionary insert per drawn line and nothing else.
static var seen_keys:= {}

func text(k:String) -> String:
	seen_keys[k]=true
	var pair:Array=words().get(k,[k,k])
	return pair[0 if s.lang=='ar' else 1]

func panel(c:Color,r:int) -> StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=c
	b.set_corner_radius_all(r)
	return b

func rect(pos:Vector2,wh:Vector2,c:Color,r:int=22) -> void:
	draw_style_box(panel(c,r),Rect2(pos-wh*0.5,wh))

func fade(c:Color,a:float) -> Color:
	return Color(c.r,c.g,c.b,c.a*a)

func label(id:String,t:String,pos:Vector2,w:float,px:int=22,c:Color=CREAM,wrap:bool=false,h:float=0.0) -> void:
	if not labels.has(id):
		var l:=Label.new()
		l.mouse_filter=Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_override('font',F)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		l.clip_text=true
		add_child(l)
		labels[id]=l
	var ui:Label=labels[id]
	ui.visible=true
	ui.text=t
	ui.text_direction=Control.TEXT_DIRECTION_AUTO
	ui.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	ui.add_theme_font_size_override('font_size',px)
	ui.add_theme_color_override('font_color',c)
	ui.size=Vector2(w,h if h>0.0 else px*2.0)
	ui.position=pos-ui.size*0.5

func hit(id:String,pt:Vector2,wh:Vector2) -> void:
	centers[id]=Rect2(pt-wh*0.5,wh)

func pill(id:String,t:String,pt:Vector2,w:float,active:bool=false) -> void:
	var wh:=Vector2(w,64)
	hit(id,pt,wh)
	rect(pt,wh,GOLD if active else Color('26483f'),30)
	label(id,t,pt,w-14,23,INK if active else CREAM)

func round_key(id:String,t:String,pt:Vector2,rad:float,active:bool=false,tint:Color=GOLD,hold:bool=false) -> void:
	hit(id,pt,Vector2.ONE*(rad*2+4))
	var on:=active or fingers.values().has(id)
	draw_circle(pt,rad,tint if on else Color('092522c9'),true,-1,true)
	# A tap key and a key you keep your finger on looked identical, so "Dash" read as a dead
	# button: one quick tap and nothing happened. The held key now has a broken edge and three
	# dots under the word - the shape of a press that stays down - with no extra caption.
	if hold:
		for k in 9:
			var a0:=TAU*float(k)/9.0+0.12
			draw_arc(pt,rad-2,a0,a0+TAU/9.0-0.24,6,CREAM if on else Color('ffefbc99'),2,true)
		for k in 3: draw_circle(pt+Vector2((float(k)-1.0)*11.0,rad*0.5),2.6,INK if on else CREAM)
	else:
		draw_arc(pt,rad-2,0,TAU,56,CREAM if on else Color('ffefbc99'),2,true)
	var base_px:=22 if rad>52 else 19
	var max_w:=2*rad-10
	var tw:float=F.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,base_px).x
	var px:=base_px if tw<=max_w else maxi(12,floori(base_px*max_w/maxf(1.0,tw)))
	label(id,t,pt+Vector2(0,-4.0 if hold else 0.0),2*rad-6,px,INK if on else CREAM)

func reset() -> void:
	stick=Vector2.ZERO
	fingers.clear()
	origin=Vector2.ZERO
	replay_ms=-100000
	book_tab='journal'

# ---- state helpers -------------------------------------------------------------------

# 0 = open surface (garden and lagoon), 2/5/6 = house, yard, street rooms. Depths and nest count as 0 here.
func zone_now() -> int:
	return 0 if s.inside or s.deep else int(s.zone)

func map_layer() -> String:
	return 'field' if s.inside else A.layer(s)

func area_name() -> String:
	if s.atlas.sea.active: return 'sea_trench' if s.p.x>62.0 else 'sea_reef'
	if s.deep: return 'deep'
	if s.inside: return 'burrow'
	if int(s.zone)!=0: return String(A.NAMES[int(s.zone)])
	if s.p.x<A.Wild.EDGE: return A.Wild.region(s.p)
	var bio:String=W.Biomes.biome_at(s.p)
	if bio in ['river','desert','forest','marsh','cliff']: return 'bio_'+bio
	return 'waters' if s.p.x>33 else ('rain' if s.rain() else 'garden')

func visited(z:int) -> bool:
	return s.atlas.visited.has(z) or s.atlas.visited.has(str(z))

func regions_seen() -> int:
	var n:=0
	for z in range(1,7): if visited(z): n+=1
	return n

func ends_n() -> int:
	return (s.street.get('ends',[]) as Array).size()

func pending_ending() -> bool:
	var n:=ends_n()
	if int(s.atlas.ack)>n: s.atlas.ack=n
	return n>int(s.atlas.ack)

func dismiss_ending() -> void:
	if pending_ending():
		s.atlas.ack=ends_n()
		s.dirty=true
	ending_seen=-1

# Replay keeps the world and only resets the three street goals. The first tap arms, the second confirms.
func replay_goals() -> void:
	var now:=Time.get_ticks_msec()
	if now-replay_ms>ARM_MS:
		replay_ms=now
		get_tree().create_timer(ARM_MS/1000.0+0.1).timeout.connect(queue_redraw)
		return
	replay_ms=-100000
	A.Street.reset_goals(s)
	s.atlas.ack=0
	ending_seen=-1
	s.say('replay_on','pop')
	s.dirty=true

func toggle_pin() -> void:
	if s.inside: return
	var key:=map_layer()
	if s.pin.has(key): s.pin.erase(key)
	else: s.pin[key]=s.p
	s.dirty=true

# Keys handled here, never forwarded to Main. Returns true when consumed.
func local(key:String) -> bool:
	match key:
		'ending_ok': dismiss_ending()
		'replay': replay_goals()
		'pin': toggle_pin()
		_: return false
	queue_redraw()
	return true

func draw_objective_arrow(mid:Vector2, stack_y:float, bearing:float, zone:int, layer:String) -> void:
	# The arrow has to draw where the objective is. The first two steps of the opening - the crumb and
	# the stores - are inside the nest, and this block used to sit under `if not s.inside:`, so the one
	# place a new player starts was the one place with no arrow at all.
	# zone and layer come in as arguments because they are locals of _draw(), not of this file.
	# zone==0 only meant the arrow existed in the garden: the house, the yard and the street never drew
	# one at all, so every target mapped for those rooms was invisible to the player.
	# s.deep used to be excluded here, so the moment the player descended they lost the arrow, the
	# distance and the ring - every marker they had learned in the nest. The depths floor measures
	# 0.000 at both the player and the objective, so the same projection is correct down there.
	if (zone==0 or A.ROOMS.has(zone) or s.deep) and not s.atlas.sea.active and not s.atlas.sea.swim and not A.Climb.on(s):
		var qtarget:Vector2=objective_pos()
		var qdist:float=qtarget.distance_to(s.p)
		# 2.5 hid the arrow on the opening's own first step: the crumb sits 2.42 m from the spawn.
		if qdist>1.2:
			var qorigin:=Vector2(mid.x+(92.0 if s.pin.has(layer) else 0.0),stack_y+84)
			# NOTE: with +bearing the arrow pointed away from the crumb 2 m north of the spawn in a
			# rendered frame; the world-to-screen yaw is not settled. Left as it was for now.
			var qvec:Vector2=(qtarget-s.p).rotated(bearing).normalized()
			# The bearing rotation is approximate: measured against the camera's own unprojection it was
			# 21 degrees off in the yard. With the camera in hand the arrow can point at where the target
			# actually is on screen, which is the only thing the player can see.
			if cam!=null and is_instance_valid(cam):
				var ps:Vector2=cam.unproject_position(Vector3(s.p.x,0.2,s.p.y))
				var ts:Vector2=cam.unproject_position(Vector3(qtarget.x,0.2,qtarget.y))
				# A target straight ahead projects onto the player, so the delta collapses and the old
				# fallback drew a bearing that read as "go down". Straight ahead is up the screen.
				qvec=(ts-ps).normalized() if (ts-ps).length()>10.0 else Vector2.UP
			draw_circle(qorigin,28,DARK)
			# The way down is a hole in the floor a few metres away, so a bearing arrow drawn over it
			# reads as "climb". While the descent is the task, the arrow points into the hole instead:
			# the verb is descending, not a direction along the ground.
			if s.inside and s.known.has('od_queen_done') and not s.known.has('d_shaft'):
				var tip:=qorigin+Vector2(0,13)
				draw_line(qorigin+Vector2(0,-11),tip,JADE,3,true)
				for qa in [-0.72,0.72]: draw_line(tip,tip+Vector2(0,-1).rotated(qa)*14,JADE,3,true)
			else:
				draw_line(qorigin-qvec*11,qorigin+qvec*13,JADE,3,true)
				for qa in [-0.6,0.6]: draw_line(qorigin+qvec*13,qorigin+qvec*13-qvec.rotated(qa)*10,JADE,3,true)
			# Beside the arrow, not under it: under the circle it read as a caption for the floor.
			# 58, not 44: the arrow circle is 28 across, so at 44 the distance began about 12 px from
			# its centre and read as touching it. Measured on a rendered depths frame.
			# Under the arrow, not beside it: at +44 the distance began about 12 px from a 28 px
			# circle and read as touching it, and at +58 it ran into the target ring instead.
			label('qdist',str(roundi(qdist))+'m',qorigin+Vector2(0,34),64,14,JADE)
			# The target itself had nothing on screen: the line said to fetch a crumb and there was no
			# crumb to see. A ring on the spot, breathing, is the smallest thing that makes it visible.
			if cam!=null and is_instance_valid(cam):
				var mark:Vector2=cam.unproject_position(Vector3(qtarget.x,0.25,qtarget.y))
				var pulse:float=0.5+0.5*sin(float(Time.get_ticks_msec())/240.0)
				var frame:=Rect2(Vector2(24,120),size-Vector2(48,260))
				if not frame.has_point(mark):
					# The crumb sits behind the spawn, so on the first frame it is off screen and there
					# is nothing to walk towards. Keep the mark on the edge in its direction.
					var dir:Vector2=(mark-Vector2(size.x*0.5,size.y*0.5))
					if dir.length()<1.0: dir=Vector2.DOWN
					dir=dir.normalized()
					var c:=frame.get_center()
					var half:=frame.size*0.5
					var t:=minf(half.x/absf(dir.x) if absf(dir.x)>0.001 else 1e6, half.y/absf(dir.y) if absf(dir.y)>0.001 else 1e6)
					mark=c+dir*t
				draw_arc(mark,13.0+7.0*pulse,0.0,TAU,30,Color(0.86,1.0,0.92,0.95),3.5,true)
				draw_circle(mark,3.0,Color('eaffe6'))

func objective_pos() -> Vector2:
	# The arrow follows the objective the goal line is naming, whatever kind of thing that is. It used
	# to read the tracked quest, and a new game tracks q_river_falls by default, whose target is 148 m
	# away in the river: the only directional guidance a new player had pointed at a quest they had
	# not reached, not at the crumb 2.4 m from the spawn.
	# The arrow follows the same rule as the line: while the opening is still asking for gather and
	# store, it points at the pantry or the food, not at the tracked quest. It used to stop at the
	# first delivery, so with the line still saying "gather" the arrow pointed 148 m at the river.
	if not s.known.has('od_done') or (int(s.get('trips')) < 3 and not s.known.has('od_queen_done')):
		if s.cargo != '': return W.STORE
		var best:=Vector2.INF
		var bd:=1e12
		for it in s.items:
			if bool(it.get('inside',false)) != s.inside: continue
			# The depths sit under the garden on the same plane, so an item's coordinates say nothing
			# about the layer it is on: a seed in the depths at (-5.8, 7.9) was the nearest thing to a
			# player standing in the garden, and the only verb there was "look".
			if bool(it.get('deep',false)) != s.deep: continue
			if int(it.get('zone',0)) != int(s.zone): continue
			# The pantry takes food, not seeds or pearls (World.action refuses 'deliver' for them). A
			# seed on the ground was the nearest thing, so the line said "store it in the pantry", the
			# pantry offered only 'drop', and the player carried the seed back and forth while the line
			# never moved. The arrow may only name what the step it is guiding accepts.
			if String(it.get('kind','')) in ['seed','pearl']: continue
			var at:Vector2=it.get('at',Vector2.ZERO)
			var d:=at.distance_squared_to(s.p)
			# Only food near the opening counts: the crumb pile rests for 30 s between helpings, and
			# the nearest item in the world then was a seed in the depths - so the second trip sent a
			# new player twenty metres underground for a seed.
			if d > 225.0: continue
			if d<bd: bd=d; best=at
		if best!=Vector2.INF: return best
		return preload('res://src/BiomeInteract.gd').NEAR_FOOD
	# The queen step is not a quest either. W.A.Nursery.QUEEN is (4, 1.65), inside the bowl: walking
	# to it lands the player at (3.97, 1.62) and the button reads "brood (2)". s.den.nurse, which this
	# first pointed at, is the nurse at (-15, 5) and the inside clamp stops the player at -6.2.
	if not s.known.has('od_queen_done'):
		return W.A.Nursery.QUEEN
	# Underground the tracked quest is a surface point 150 m away through rock: the arrow pointed at a
	# place the player cannot walk to from here, and the goal line was empty. Both name the next depth
	# task instead, in the order the tunnels allow it.
	if not s.known.has('d_shaft') and s.inside: return W.D.NEST
	if s.deep: return depth_pos()
	if s.zone==0 and W.Biomes.biome_at(s.p)=='river' and not bool(s.river.get('riding',false)):
		return W.RiverMod.RAFT_START
	# The line names the house; the arrow pointed at the tracked quest in the river 148 m the other
	# way. While the Atlas chain is the objective, the arrow goes to the way into the house.
	var atlas_key:String=A.objective(s)
	# The street posts are three link points, and the arrow pointed at the tracked quest in the river
	# while the player stood in the street with the work under their feet.
	# While the escort line is showing, the arrow points at the caravan. It used to point at the west
	# post, so the line said "escort the caravan" and the arrow said "go somewhere else".
	if s.zone==6 and String(s.street.get('car',{}).get('st',''))=='march':
		var cvp:Vector2=s.street.get('car',{}).get('p',Vector2.INF)
		if cvp!=Vector2.INF and s.p.distance_to(cvp)<=16.0: return cvp
	if atlas_key=='obj_posts' and s.zone==6:
		var lk:Dictionary=s.street.get('link',{})
		if not bool(lk.get('w',false)): return A.ROOMS[6].ST_W
		if not bool(lk.get('e',false)): return A.ROOMS[6].ST_E
		if not bool(lk.get('r',false)): return A.ROOMS[6].REF
	# The stations on the way to the street posts: the yard's gate in the garden, the street's gate
	# in the yard.
	if atlas_key=='obj_posts':
		if s.zone==0: return A.SCRAP
		if s.zone==5: return A.RIGHT
	# In the yard the objective is almost always somewhere else, and the arrow pointed at the tracked
	# quest in the river. The yard's way out is the can, so that is what it points at there.
	if s.zone==5: return A.ROOMS[5].mouth(s.yard)
	# Feeding the refuge and linking the damp root are the last two street steps, and the resin the
	# secret line needs comes from the yard market.
	if atlas_key=='obj_feed' and s.zone==6: return A.ROOMS[6].post(s.street)
	if atlas_key=='obj_root' and s.zone==6: return A.ROOMS[6].REF
	if atlas_key=='obj_resin': return A.ROOMS[5].SPOTS['y_market'] if s.zone==5 else A.SCRAP
	# The crossing is made where the two columns meet in the middle of the street, and that is what
	# the standoff fact watches.
	if atlas_key=='obj_cross' and s.zone==6:
		return Vector2((float(s.street.get('cy',{}).get('x',0.0))+float(s.street.get('cr',{}).get('x',0.0)))*0.5,-2.2)
	if atlas_key=='obj_white' or atlas_key=='obj_pass' or atlas_key=='obj_trade':
		if s.zone==0: return A.HOUSE
		# Inside a room the house entrance is in another layer: point at the spot the objective names
		# in this room instead, or the arrow leads back out of the door the player just came through.
		if A.ROOMS.has(s.zone):
			var spots:Dictionary=A.ROOMS[s.zone].SPOTS
			# The air path needs a crumb in hand, so the arrow goes to the crumb first, not to a wedge
			# the player cannot use yet.
			if atlas_key=='obj_pass' and s.cargo=='' and s.zone==2:
				return A.ROOMS[2].crumb_at(s.house)
			var want:String={'obj_white':'h_white','obj_pass':'h_pass','obj_trade':'h_trade'}[atlas_key]
			if spots.has(want): return spots[want]
	# Past the opening the arrow goes back to the tracked quest.
	return W.QuestMod.target_pos(s)

func depth_pos() -> Vector2:
	var d:Dictionary=s.den
	if not bool(d.nurse_spoke): return d.nurse
	if not bool(d.opened): return W.D.GATE
	if not bool(d.nursery): return W.D.ARCHIVE
	if not bool(d.fixed): return W.D.KNOT
	if String(d.vent)!='open': return W.D.VENT
	if s.cargo=='': return W.D.FARM
	return W.D.SHAFT

func depth_key() -> String:
	var d:Dictionary=s.den
	if not bool(d.nurse_spoke): return 'dp_nurse'
	if not bool(d.opened): return 'dp_gate'
	if not bool(d.nursery): return 'dp_archive'
	if not bool(d.fixed): return 'dp_mend'
	if String(d.vent)!='open': return 'dp_vent'
	if s.cargo=='': return 'dp_farm'
	return 'dp_out'

## The line answers "what do I do now", and the honest answer is the thing in front of the player. So the
## order is: what is local and concrete, then the colony campaign's current chapter, then the story chain.
## A line that says the same sentence twice in a row teaches the player to stop reading it, so a sentence that
## has held the line for a while hands it to the next one and may come back afterwards.
const LINE_HOLD := 14.0
## How close to the nest counts as working on the colony rather than out in the world.
const COLONY_REACH := 25.0
var line_key := ''
var line_at := 0.0

func guidance_key() -> String:
	# What changed takes the line for a few seconds and hands it back: one place, one message, and the
	# message is a result ("a new worker hatched"), never a description.
	if String(s.changed) != '' and float(s.seconds) < float(s.changed_until):
		return String(s.changed)
	var story:=A.objective(s)
	# The colony is where the campaign's work happens: the farm, the clutch, the trips that leave from here. Out
	# in the world the player is already walking the story chain, and a chapter title there would take the line
	# away from the step they are on.
	var at_colony:=s.p.distance_to(W.HOME)<=COLONY_REACH
	var order:Array=[local_key()]
	if not at_colony: order.append(story)
	order.append(campaign_key())
	if at_colony: order.append(story)
	return _pick_line(order)

## First non-empty candidate, held for LINE_HOLD; after that the next different one speaks, so the line
## rotates between what is true instead of repeating one sentence forever.
func _pick_line(order: Array) -> String:
	var first := ''
	for c in order:
		if String(c) != '':
			first = String(c)
			break
	if first == '': return ''
	if first != line_key or float(s.seconds) - line_at < LINE_HOLD:
		if first != line_key:
			line_key = first
			line_at = float(s.seconds)
		return first
	for c in order:
		var cand := String(c)
		if cand != '' and cand != first:
			line_key = cand
			line_at = float(s.seconds)
			return cand
	return first

## The session's work: the campaign chapter the colony is on, unless it is finished.
func campaign_key() -> String:
	var camp:Dictionary=W.CampMod.blob(s)
	var cid:=String(camp.get('chapter',''))
	if cid=='' or bool(camp.done.get(cid,false)): return ''
	return cid

func local_key() -> String:
	# The first minute: one sentence that says what to do, from the first frame, before anything
	# else can claim the line. A new player starts inside the nest with no idea what they are.
	# Three trips, not one. The opening used to move on the first delivery, so the player met a new
	# verb every 4.6 seconds and repeated none of them: 13 verbs in 61 s, each pressed once. A verb
	# that is pressed once is watched, not learned, so gather and store repeat until the third
	# delivery and the queen waits for them.
	if not s.known.has('od_done') or (int(s.get('trips')) < 3 and not s.known.has('od_queen_done')):
		return 'od_store' if s.cargo != '' else 'od_gather'
	# The step after the pantry: the stores the player just filled buy a new worker, which is the
	# first thing in the game that grows the colony. The story quest can wait for this.
	if not s.known.has('od_queen_done'):
		return 'od_queen'
	# The surface larder holds 24 rations and empties in about five minutes. Once it is empty and nothing is
	# left to gather up here, the line has to name the next thing that actually works: the farm if the colony
	# has none, the bank if it does. A line asking for food that is not there is the same bug as a line
	# describing a state the game no longer has.
	if not s.inside and not s.deep and s.zone==0 and int(s.remaining)<=0:
		var farm:=int(s.colony_rooms.get('fungus',0))
		var herd:=int(s.colony_rooms.get('aphid',0))
		if farm<=0 and herd<=0: return 'od_farm'
		# Measured over ten minutes: a level 1 farm feeds a colony of twelve and ends with an empty pantry,
		# level 2 ends with a surplus of more than two hundred. At break-even the honest next step is the
		# upgrade, not a trip, and the line says so.
		if maxi(farm,herd)==1 and int(s.stocks)<=0: return 'od_farm_up'
		return 'od_trip'
	if s.inside and s.action()=='cv_supply': return 'cv_pantry'
	# Indoors used to return nothing at all, so the line vanished the moment the player stepped
	# back into the nest. The main objective holds the line instead.
	# Inside the nest the line asks for the way down first. The opening is 1.6 m from the spawn and
	# holds a working nurse, hunter, knot, farm and supply runs; the house quest is 148 m away and used
	# to be named first, so the best thing in the game waited behind silence. It stays scoped to the
	# nest: out in the garden the other systems (Nova, the climb, the quests) keep their own lines.
	if s.inside and not s.deep and not pending_ending():
		if not s.known.has('d_shaft'): return 'od_descend'
		# Losing ants is the one loss the player can undo, and nothing said so: the nest went quiet once
		# the shaft was known and the queen's prompt offered an action without a reason. Measured, three
		# lost ants take about six minutes and six rations to raise again, so this is worth a sentence
		# while it is true and worth silence the moment the colony is whole.
		if s.workers.size()<W.A.Nursery.FOUNDERS: return 'od_short_ants'
		return ''
	if s.deep: return '' if pending_ending() else depth_key()
	if s.inside or pending_ending(): return ''
	# The walk to the street posts is 125 m and the line used to change four times on the way - the
	# pantry, the shore, the raft - just because the player passed them. A long objective needs
	# stations, so while the posts are the objective the line names the next door and nothing else.
	if A.objective(s)=='obj_posts' and not s.inside and not s.deep and not s.atlas.sea.active and not s.atlas.sea.swim:
		if s.zone==0: return 'st_yard'
		if s.zone==5: return 'st_street'
	if s.zone==0:
		if s.atlas.sea.active and s.atlas.sea.aim>=0 and not s.atlas.sea.alarm: return A.Sea.KEYS[s.atlas.sea.aim]
		if s.atlas.sea.active: return 'sea_low' if s.atlas.sea.alarm else 'sea_guide'
		if s.atlas.sea.swim: return 'sea_float'
		if A.Sea.can_swim(s): return 'sea_coast'
		# The tracked quest ends at the waterfall, which is only reachable by the raft upstream, and
		# nothing named the raft: walking east into the current just pushes the player back. The line
		# names the boat, then the ride.
		if W.Biomes.biome_at(s.p)=='river':
			return 'rv_go_ride' if bool(s.river.get('riding',false)) else 'rv_go_raft'
		if A.Climb.on(s): return A.Climb.hint(s)
		var fruit_hint:=A.Storm.hint(s)
		if fruit_hint!='': return fruit_hint
		var care_hint:=W.Buddy.Care.hint(s)
		if care_hint!='': return care_hint
		var grip_hint:=A.Climb.hint(s)
		if grip_hint!='': return grip_hint
		var pact_hint:=A.Pact.hint(s)
		if pact_hint!='': return pact_hint
		var threat:=A.Hunt.hint(s)
		if threat!='': return threat
		var council_hint:=A.Council.hint(s)
		if council_hint!='': return council_hint
		var w:Dictionary=s.atlas.wild
		if s.action()=='tc_scent': return 'wx_in'
		if s.atlas.team.stage in ['calling','paused','hauling'] and s.at(s.atlas.team.pos,18): return 'tc_info_'+str(s.atlas.team.stage)
		if s.p.x<A.Wild.EDGE:
			if w.ping>0: return 'wx_path'
			if w.trust>0 and w.route<4 and not w.open:
				return 'wx_wait' if w.trust==1 and s.rain() and w.route>0 else 'wx_buddy'
			if w.seen.size()<8: return 'wx_seek'
		if not s.atlas.team.found and s.at(W.HOME,10): return 'wx_start'
		# The line used to go blank here until the player had been inside the house once, so the whole
		# walk from the nest to the house had no instruction at all - only an arrow, and that arrow
		# pointed at the tracked quest in the river. It falls through to the objective now.
	if s.zone==2 and s.atlas.pact.truce and s.house.a7=='secret': return 'rp_repair'
	# The air path the fan asks for is made by wedging a crumb under it, and standing at the wedge with
	# empty hands showed the same line and no verb at all: a dead end with nothing to read.
	if s.zone==2 and s.cargo=='' and A.objective(s)=='obj_pass': return 'obj_pass_crumb'
	# Walking the caravan is the slowest gate in the game, and the line said obj_posts the whole way,
	# so the player had no sign that the caravan was the thing that opens the street. Near the marching
	# caravan the line says what they are doing.
	if s.zone==6 and String(s.street.get('car',{}).get('st',''))=='march':
		var cp:Vector2=s.street.get('car',{}).get('p',Vector2.INF)
		if cp!=Vector2.INF and s.p.distance_to(cp)<=16.0: return 'st_escort'
	return ''

func _input(e:InputEvent) -> void:
	if e is InputEventScreenTouch:
		if not e.pressed or e.canceled:
			if fingers.get(e.index)=='stick': stick=Vector2.ZERO
			fingers.erase(e.index)
			return
		if mode=='book' and s.atlas.sea.active:
			var base:=size*.5-Vector2(415.2,12)
			var a:Dictionary=s.atlas.sea
			var best:=26.0
			var picked:=-1
			for i in A.Sea.POINTS.size():
				if not a.seen.has(i) and not (i==5 and a.shell): continue
				var dist:float=e.position.distance_to(base+A.Sea.POINTS[i]*2.8)
				if dist<best:
					picked=i
					best=dist
			if picked>=0:
				a.aim=picked if a.aim!=picked else -1
				s.sense=a.aim>=0
				s.dirty=true
				queue_redraw()
				return
		for key:String in centers:
			if centers[key].has_point(e.position):
				if key=='use' and fingers.values().has('use'): return
				fingers[e.index]=key
				if not local(key): command.emit(key)
				return
		if mode!='play': return
		if ((s.lefty and e.position.x>size.x*0.54) or (not s.lefty and e.position.x<size.x*0.46)) and not fingers.values().has('stick'):
			fingers[e.index]='stick'
			origin=e.position
		else: fingers[e.index]='orbit'
	elif e is InputEventScreenDrag:
		match fingers.get(e.index,''):
			'stick': stick=((e.position-origin)/76.0).limit_length()
			'orbit': orbit.emit(e.relative)
	elif e is InputEventKey and e.pressed and not e.echo and not name_edit.has_focus():
		match e.physical_keycode:
			KEY_V: command.emit('swim')
			KEY_E: command.emit('use')
			KEY_SPACE: command.emit('bite')
			KEY_Q: command.emit('sense')
			KEY_Z: command.emit('zoom')
			KEY_C: command.emit('sneak')
			KEY_F: command.emit('buddy')
			KEY_1: command.emit('attack')
			KEY_2: command.emit('carry')
			KEY_3: command.emit('rally')
			KEY_4: command.emit('acid')
			KEY_X: local('ending_ok')
			KEY_ESCAPE,KEY_M: command.emit('book')
			KEY_ENTER: command.emit('slot0' if mode=='title' else 'back')
			KEY_F6: command.emit('weather')
			KEY_F7: command.emit('advance')

# ---- drawing -------------------------------------------------------------------------

var _title_card_gradient: GradientTexture2D

var _card_shadow: StyleBoxFlat
var _card_base: StyleBoxFlat
var _card_edge: StyleBoxFlat

func _card_styles() -> void:
	if _card_shadow == null:
		_card_shadow = StyleBoxFlat.new()
		_card_shadow.bg_color = Color(0, 0, 0, 0)
		_card_shadow.set_corner_radius_all(46)
		_card_shadow.shadow_color = Color(0, 0, 0, 0.45)
		_card_shadow.shadow_size = 22
		_card_shadow.shadow_offset = Vector2(0, 10)
		_card_base = StyleBoxFlat.new()
		_card_base.bg_color = Color('092320ec')
		_card_base.set_corner_radius_all(46)
		_card_edge = StyleBoxFlat.new()
		_card_edge.bg_color = Color(0, 0, 0, 0)
		_card_edge.set_corner_radius_all(46)
		_card_edge.border_width_top = 1
		_card_edge.border_width_left = 0
		_card_edge.border_width_right = 0
		_card_edge.border_width_bottom = 0
		_card_edge.border_color = Color(0.60, 0.90, 0.72, 0.65)

func title_card(pos:Vector2,wh:Vector2) -> void:
	_card_styles()
	var card_rect: Rect2 = Rect2(pos - wh * 0.5, wh)
	draw_style_box(_card_shadow, card_rect)
	draw_style_box(_card_base, card_rect)
	if _title_card_gradient == null:
		var gradient: Gradient = Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 1.0])
		gradient.colors = PackedColorArray([Color(0.62, 0.95, 0.80, 0.10), Color(0.0, 0.02, 0.02, 0.30)])
		var texture: GradientTexture2D = GradientTexture2D.new()
		texture.width = 4
		texture.height = 256
		texture.fill_from = Vector2(0, 0)
		texture.fill_to = Vector2(0, 1)
		texture.gradient = gradient
		_title_card_gradient = texture
	var inner_rect: Rect2 = Rect2(pos - wh * 0.5 + Vector2(0, 46), Vector2(wh.x, wh.y - 92))
	draw_texture_rect(_title_card_gradient, inner_rect, false)
	draw_style_box(_card_edge, card_rect)

func draw_credits() -> void:
	var vp:Vector2=get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO,vp),Color('031414aa'))
	var mid:Vector2=vp*0.5
	var pw:float=minf(760.0,vp.x-48.0)
	var ph:float=minf(470.0,vp.y-40.0)
	var v:float=ph/470.0
	rect(mid,Vector2(pw,ph),DARK,36)
	label('cred_title',text('cred_title'),mid+Vector2(0,-186.0*v),pw-60,34,GOLD)
	label('cred_vinish',"'Ant' by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0",mid+Vector2(0,-134.0*v),pw-80,18,CREAM)
	var vinish_label:Label=labels['cred_vinish']
	if vinish_label!=null:
		vinish_label.text_direction=Control.TEXT_DIRECTION_LTR
	label('cred_license',text('cred_license')+'  https://creativecommons.org/licenses/by/4.0/',mid+Vector2(0,-100.0*v),pw-80,17,JADE)
	label('cred_mods',text('cred_mods'),mid+Vector2(0,-24.0*v),pw-90,16,CREAM,true,96.0*v)
	label('cred_cc0',text('cred_cc0'),mid+Vector2(0,96.0*v),pw-90,16,JADE,true,110.0*v)
	pill('credits_back',text('cred_back'),mid+Vector2(0,minf(200.0,vp.y*0.5-56.0)),200)

func draw_title() -> void:
	var mid:=size*0.5
	draw_rect(Rect2(Vector2.ZERO,size),Color('09221c33'))
	var center:=Vector2(safe.x+244,mid.y)
	title_card(center,Vector2(482,596))
	for i in 2: draw_line(center+Vector2(-143+i*183,-258),center+Vector2(-40+i*183,-258),Color('9abc83'),2,true)
	for j in 3: draw_circle(center+Vector2(0,-268+10*j),4.8 if j!=1 else 3.4,GOLD)
	label('title',text('title'),center+Vector2(0,-200),460,54,GOLD)
	label('sub',text('sub'),center+Vector2(0,-143),430,30,CREAM)
	for i in 6:
		draw_circle(center+Vector2(-60+i*24,-103),4.4,ZONE_COLORS[i+1],true,-1,true)
	for i in 2:
		var dir:=-1.0 if i==0 else 1.0
		draw_line(center+Vector2(dir*84,-103),center+Vector2(dir*176,-103),Color('9abc83aa'),2,true)
	label('tagline',text('tagline'),center+Vector2(0,-70),430,19,JADE)
	pill('ar','العربية',center+Vector2(-82,-14),150,s.lang=='ar')
	pill('en','English',center+Vector2(82,-14),150,s.lang=='en')
	name_edit.position=center+Vector2(-155,42)
	for i in slot_names.size():
		var slot:String=slot_names[i]
		# The second world used to sit there with the same button and no explanation of what makes it
		# different. It opens once the first world has a save, and until then the row says why.
		var locked:bool=i==1 and String(slot_names[0])==''
		var t:String=text('slot')+' '+str(i+1)+'   ·   '+(text('locked_w1') if locked else (text('broken') if slot=='!' else (text('new') if slot=='' else text('resume')+'  '+slot)))
		if locked:
			label('slot'+str(i),t,center+Vector2(0,150+78*i),392,17,Color('9cf5ca88'),false,40.0)
		else:
			pill('slot'+str(i),t,center+Vector2(0,150+78*i),392,i==0)
	label('foot',text('foot'),center+Vector2(0,272),400,15,Color('9cf5ca99'))
	var vp_title:Vector2=get_viewport_rect().size
	pill('credits',text('cred_btn'),vp_title-Vector2(96.0,safe.y+34.0),150)

# Exploration map for the current layer only: tracks, landmarks, gates, pin and player never cross layers.
func sea_map(mid:Vector2)->void:
	var a:Dictionary=s.atlas.sea
	var origin:=mid-Vector2(151.2,0)
	rect(mid,Vector2(416,354),Color('102e48'))
	for j in 9:
		var start:=origin+Vector2(j*33.6,-151.2)
		draw_rect(Rect2(start,Vector2(33.6,302.4)),Color('146170').lerp(Color('272952'),j/8.0))
	for cell:Vector2i in a.trail: draw_circle(origin+(Vector2(cell)+Vector2.ONE*.5)*8.4,5,Color('a2ebf268'))
	for i in A.Sea.POINTS.size():
		if not a.seen.has(i) and not (i==5 and a.shell): continue
		var at:Vector2=origin+A.Sea.POINTS[i]*2.8
		if a.aim==i: draw_arc(at,12,0,TAU,24,Color('ff9659'),2.5,true)
		draw_circle(at,5,JADE if i in A.Sea.AIR else Color('deafff') if i==5 else GOLD)
		label('sea_site'+str(i),str(roundi(A.Sea.level(i))),at-Vector2(0,15),42,14)
	var me:=origin+s.p*2.8
	draw_arc(me,8,0,TAU,24,Color.WHITE,2,true)
	draw_line(me,me+Vector2.UP.rotated(-bearing)*16,Color.WHITE,2,true)
	if s.pin.has('sea'): draw_circle(origin+Vector2(s.pin.sea)*2.8,5,Color('ff8469'))
	label('maptitle',text('sea_chart'),mid-Vector2(0,165),380,17,JADE)
	pill('pin',text('unpin' if s.pin.has('sea') else 'pin'),size*.5+Vector2(-395,-266),164)

func _map_blob(center:Vector2,rx:float,rz:float,color:Color,wobble:float) -> void:
	var pts:=PackedVector2Array()
	for i in 20:
		var a:=TAU*float(i)/20.0
		var r:=1.0+0.11*sin(a*3.0+wobble)+0.06*cos(a*5.0-wobble)
		pts.append(center+Vector2(cos(a)*rx*r,sin(a)*rz*r))
	draw_colored_polygon(pts,color)

func draw_map(map_center:Vector2) -> void:
	if s.atlas.sea.active:
		sea_map(map_center)
		return
	var zone:=zone_now()
	var layer:=map_layer()
	var color:=Color('67c5bd45')
	var anchor:=map_center
	var unit:=8.4
	var cells:Dictionary={}
	var cell_size:=2.0
	var name_key:='z_surface'
	if s.deep:
		unit=7.25
		cells=s.den.mask
		name_key='z_cave'
	elif zone!=0:
		cells=s.atlas.tracks.get(zone,s.atlas.tracks.get(str(zone),{}))
		name_key=String(A.NAMES[zone])
	else:
		unit=1.61
		anchor=map_center+Vector2(62,0)
		name_key='wx_map'
		cells=s.surface_trail
		cell_size=3.0
	rect(map_center,Vector2(416,354),Color('21453c'))
	if not s.deep and zone==0:
		_map_blob(anchor+Vector2(-137,0)*unit,18*unit,62*unit,Color('513e65'),0.4)
		_map_blob(anchor+Vector2(-77,-40)*unit,40*unit,24*unit,Color('225968'),1.1)
		_map_blob(anchor+Vector2(-77,41)*unit,40*unit,22*unit,Color('675134'),1.7)
		_map_blob(anchor+Vector2(-77,1)*unit,40*unit,16*unit,Color('315b48'),2.2)
		_map_blob(anchor+Vector2(20,0)*unit,54*unit,28*unit,Color('40684c'),0.8)
		_map_blob(anchor+Vector2(116,0)*unit,36*unit,50*unit,Color('3d6d78'),2.6)
		_map_blob(anchor+Vector2(40,70)*unit,70*unit,36*unit,Color('c2a15a'),0.3)
		_map_blob(anchor+Vector2(-20,-68)*unit,88*unit,34*unit,Color('2f5a38'),1.4)
		_map_blob(anchor+Vector2(140,62)*unit,24*unit,30*unit,Color('3a5a48'),2.0)
		_map_blob(anchor+Vector2(-140,-62)*unit,24*unit,30*unit,Color('6a6a62'),0.9)
		draw_circle(anchor+W.HOME*unit,7,Color('d8c48a'))
		draw_circle(anchor+W.HOME*unit,3,INK)
		for lid:String in ['honey','watch','cap','toy']:
			var lp:Vector2=W.LandmarkMod.site(lid)
			draw_rect(Rect2(anchor+lp*unit-Vector2(4,4),Vector2(8,8)),GOLD)
		if s.bosses is Dictionary:
			for bid:String in ['mantis','frog']:
				var bd:Dictionary=s.bosses.get(bid,{})
				if bd is Dictionary:
					var bp:=Vector2(float(bd.get('x',0.0)),float(bd.get('z',0.0)))
					draw_arc(anchor+bp*unit,9,0,TAU,18,Color('ff8c78'),2,true)
		if s.territory is Dictionary:
			for sid:String in W.TerrMod.SECTORS:
				var home:Vector2=W.TerrMod.home_of(sid)
				draw_arc(anchor+home*unit,7,0,TAU,16,Color('c45a3a'),1.5,true)
		for i in range(1,A.Wild.POINTS.size()):
			if not s.atlas.wild.seen.has(i): continue
			var pos:Vector2=anchor+A.Wild.POINTS[i]*unit
			draw_arc(pos,6,0,TAU,20,JADE if i in [3,6] else GOLD,2,true)
		if s.known.has('mh_territory'):
			draw_arc(anchor+A.Hunt.HOME*unit,A.Hunt.RADIUS*unit,0,TAU,28,Color('ff805c'),1.5,true)
			for i in range(1,A.Hunt.SAFE.size()): draw_line(anchor+A.Hunt.SAFE[i-1]*unit,anchor+A.Hunt.SAFE[i]*unit,JADE,2,true)
			for shelter:Vector2 in A.Hunt.HIDES: draw_circle(anchor+shelter*unit,3,JADE)
		if s.atlas.team.found and s.atlas.team.stage not in ['done','cut']: draw_circle(anchor+Vector2(s.atlas.team.pos)*unit,5,Color('ff625f'))
		if s.atlas.wild.trust>0: draw_circle(anchor+Vector2(s.atlas.wild.beetle)*unit,4,JADE)
	if zone!=0:
		draw_rect(Rect2(anchor-ROOM_BOX*unit,ROOM_BOX*2.0*unit),Color('2a5549'))
		draw_rect(Rect2(anchor-ROOM_BOX*unit,ROOM_BOX*2.0*unit),fade(ZONE_COLORS[zone],0.5),false,2.0)
	for i in range(-3,4):
		draw_line(map_center+Vector2(-207,i*50),map_center+Vector2(207,i*50),Color('ffffff13'))
		draw_line(map_center+Vector2(i*50,-176),map_center+Vector2(i*50,176),Color('ffffff13'))
	for cell:Vector2i in cells:
		var q:Vector2=(Vector2(cell)+Vector2.ONE*0.5)*cell_size
		draw_circle(anchor+q*unit,unit*cell_size*0.81,color,true,-1,true)
	var landmarks:Dictionary={}
	if s.deep: landmarks=W.D.SPOTS
	elif zone!=0: landmarks=A.ROOMS[zone].SPOTS
	else: landmarks={'home':W.HOME,'threads':W.WEB,'stem':W.STEM,'vista':W.RAMP_END,'found':W.CAP,'pond':W.POOL,'biscuit':W.COOKIE,'echo':W.CRYSTAL,'rivals':W.RED,'shore':W.L.DOCK,'island':W.L.CENTER,'north':W.L.ROOT,'sanctuary':W.L.REFUGE,'east':W.L.BANK,'lake_cave':W.D.LAKE}
	if s.deep:
		for r:Rect2 in W.D.SOLID:
			var near:=false
			for cell:Vector2i in cells:
				if r.grow(3.0).has_point(Vector2(cell)*2.0):
					near=true
					break
			if near: draw_rect(Rect2(anchor+r.position*unit,r.size*unit),Color('112d30'))
		if s.atlas.sea.link or s.at(A.Sea.MOUTH,6): draw_circle(anchor+A.Sea.MOUTH*unit,7,Color('5be6ff'))
		if s.known.has('d_gate') and not s.den.opened: draw_line(anchor+Vector2(-13,-58),anchor+Vector2(13,-58),GOLD,5)
	elif zone==0 and s.known.has('lake'):
		var loc:=anchor+W.L.CENTER*unit
		draw_circle(loc,14*unit,Color('26777d'))
		if s.known.has('island'): draw_circle(loc,4.44*unit,Color('7b9d66'))
		if s.known.has('branch') or s.known.has('red_help'): draw_line(loc,loc+Vector2(14.3*unit,0),GOLD,4)
		if s.known.has('north'): draw_line(loc,loc-Vector2(0,15*unit),JADE,4)
	if A.Pact.pending(s) and s.known.has('rp_tracks'):
		draw_line(anchor+W.COOKIE*unit,anchor+W.RED*unit,Color('ffb668'),2.0,true)
		draw_circle(anchor+W.RED*unit,5,Color('d55342'))
	for k:String in landmarks:
		if (k=='home' and zone==0 and not s.deep) or s.known.has(k):
			var at:Vector2=anchor+Vector2(landmarks[k])*unit
			if k in ['home','d_shaft','d_west','d_east','lake_cave','echo']:
				draw_circle(at,8,JADE)
				draw_circle(at,4,INK)
			else: draw_circle(at,5,GOLD)
	if A.Pact.pending(s) and s.atlas.pact.stage in ['guiding','waiting','home']:
		var scout_at:=anchor+A.Pact.pos(s.atlas.pact)*unit
		draw_circle(scout_at,6,Color('ff873a'))
		draw_arc(scout_at,7,0,TAU,16,CREAM,1.5,true)
	if zone==0 and not s.inside and s.known.has('tn_shortcut') and s.den.tunnel.stage!='none':
		draw_arc(anchor+(W.Tunnel.END if s.deep else W.Tunnel.SURF)*unit,7,0,TAU,16,JADE,2,true)
	if zone==0 and not s.deep and not s.inside:
		for spot in A.Storm.SITES.size():
			if (int(s.atlas.storm.seen)&(1<<spot))!=0:
				draw_circle(anchor+A.Storm.SITES[spot]*unit,5,JADE if s.atlas.storm.roots.has(spot) else Color('ef6d4d'))
		if s.atlas.eco.stage=='open': draw_circle(anchor+A.Eco.SITE*unit,6,Color('ac91ff'))
		draw_council(anchor,unit)
		if s.known.has('rc_base'): draw_circle(anchor+A.Climb.START*unit,5,GOLD)
		if s.known.has('rc_route'):
			draw_line(anchor+A.Climb.START*unit,anchor+A.Climb.FINISH*unit,GOLD,2,true)
			draw_circle(anchor+A.Climb.FINISH*unit,5,GOLD)
	if zone==0 and not s.deep and s.nova=='injured' and s.known.has('alone') and not s.bond.aid:
		var nova_at:=anchor+s.scout*unit
		draw_circle(nova_at,6,Color('3fe0c8'))
		draw_arc(nova_at,7,0,TAU,16,CREAM,1.5,true)
		if W.Buddy.Care.escorting(s): draw_line(nova_at,anchor+W.Buddy.Care.NURSE*unit,Color('3fe0c899'),2.0,true)
	if zone==0 and (s.known.has('a_sound') or s.atlas.bell!=''):
		var bell_at:Vector2=anchor+(A.VALVE if s.deep else A.BELL)*unit
		draw_arc(bell_at,7,0,TAU,20,GOLD,2,true)
		if s.atlas.bell!='': draw_circle(bell_at,3,GOLD)
	var gz:int=1 if s.inside else A.gate_zone(s)
	var gi:=0
	for g:Array in A.GATES.get(gz,[]):
		if not s.atlas.seen.has(str(gz)+String(g[0])): continue
		var gp:Vector2=anchor+Vector2(g[1])*unit
		var gc:Color=ZONE_COLORS[int(g[2])]
		draw_circle(gp,10,Color('0b2421cc'),true,-1,true)
		draw_arc(gp,9,0,TAU,24,gc,3,true)
		draw_circle(gp,3.2,gc)
		label('gate'+str(gi),text(String(g[0])),gp+Vector2(0,-21),96,15,gc)
		gi+=1
	var player:=anchor+(W.HOME if s.inside else s.p)*unit
	draw_arc(player,11,0,TAU,36,Color.WHITE,3,true)
	draw_line(player,player+Vector2.UP.rotated(-bearing)*19,Color.WHITE,3,true)
	if s.pin.has(layer):
		var pos:Vector2=anchor+Vector2(s.pin[layer])*unit
		draw_line(pos,pos+Vector2(0,-22),Color('ff928b'),4)
		draw_circle(pos+Vector2(0,-22),6,Color('ff928b'))
	label('maptitle',text(name_key),map_center+Vector2(0,-166),380,17,Color('9cf5ca'))
	if not s.inside: pill('pin',text('unpin' if s.pin.has(layer) else 'pin'),size*0.5+Vector2(-395,-266),164)

func draw_progress(mid:Vector2) -> void:
	var y:=mid.y-141.0
	for i in 6:
		var on:=visited(i+1)
		var c:Color=ZONE_COLORS[i+1]
		draw_circle(Vector2(mid.x-30+22*i,y),6,c if on else Color('ffffff22'),true,-1,true)
		if on: draw_arc(Vector2(mid.x-30+22*i,y),8.5,0,TAU,20,fade(c,0.5),1.5,true)
	var n:=ends_n()
	for i in 3:
		var at:=Vector2(mid.x+125+22*i,y)
		var pts:=PackedVector2Array([at+Vector2(0,-8),at+Vector2(7,0),at+Vector2(0,8),at+Vector2(-7,0)])
		draw_colored_polygon(pts,GOLD if i<n else Color('ffffff22'))
	if n>=3:
		var armed:=Time.get_ticks_msec()-replay_ms<=ARM_MS
		var pt:=Vector2(mid.x+345,y)
		hit('replay',pt,Vector2(280,40))
		rect(pt,Vector2(280,36),GOLD if armed else Color('26483f'),18)
		label('replay',text('replay_sure' if armed else 'replay'),pt,268,16 if armed else 19,INK if armed else GOLD)
	else:
		# Below the recap, which now owns the top of this column: the recap is the news and the progress
		# row is a standing figure, so the standing figure gives way.
		label('prog',text('p_regions')+'  '+str(regions_seen())+'/6     '+text('p_roads')+'  '+str(n)+'/3',Vector2(mid.x+230,mid.y-120),250,16,JADE)

func draw_ending(el:int) -> void:
	var a:=minf(1.0,el/400.0)*clampf((ENDING_MS-el)/900.0,0.0,1.0)
	var n:=ends_n()
	var e:String=String(s.street.ends[n-1])
	var c:=Vector2(size.x*0.5,size.y*0.5-30)
	var w:=minf(620.0,size.x-2*safe.x-300.0)
	rect(c,Vector2(w,184),fade(Color('092320'),0.93*a),34)
	draw_line(c+Vector2(-w*0.5+34,-91),c+Vector2(w*0.5-34,-91),fade(GOLD,a),3,true)
	for i in 3:
		var at:=c+Vector2(-w*0.5+34+22*i,-64)
		var pts:=PackedVector2Array([at+Vector2(0,-8),at+Vector2(7,0),at+Vector2(0,8),at+Vector2(-7,0)])
		draw_colored_polygon(pts,fade(GOLD if i<n else Color('ffffff33'),a))
	label('end_tag',text('end_tag'),c+Vector2(0,-64),180,17,fade(JADE,a))
	var btn:=c+Vector2(w*0.5-82,-64)
	hit('ending_ok',btn,Vector2(120,42))
	rect(btn,Vector2(112,36),fade(GOLD,a),18)
	label('end_go',text('end_go'),btn,104,18,fade(INK,a))
	label('end_title',text('end_'+e),c+Vector2(0,-28),w-40,32,fade(GOLD,a))
	label('end_desc',text('st_'+e),c+Vector2(0,24),w-64,18,fade(CREAM,a),true,58)
	label('end_next',text('end_all' if n>=3 else 'end_more'),c+Vector2(0,72),w-64,16,fade(JADE,a))

# A notice that repeats what the goal line already says is noise. During the descent the goal read
# "follow the green glow and ask the nurse" and the notice said "the moss absorbs your steps. follow
# the green glow" a line under it - the same instruction twice, and the player has to work out which
# one is the task. Any sentence of the notice the goal line already carries is dropped; when nothing
# is left the notice does not draw at all.
func notice_body() -> String:
	var t:=text(s.notice)
	if t=='' : return ''
	var k:=guidance_key()
	if k=='' : return t
	var g:=text(k)
	var parts:=t.split('.',false)
	var kept:Array[String]=[]
	for part in parts:
		var q:String=part.strip_edges()
		if q=='' : continue
		if g.find(q)>=0 : continue
		kept.append(q)
	if kept.size()==parts.size() : return t
	if kept.size()==0 : return ''
	return '. '.join(kept)+'.'

func measure_notice(w:float, dy:float=0.0) -> Dictionary:
	var t:=notice_body()
	var inner:=w-44.0
	var px:=20
	var lines:=1
	var wide:float=F.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if wide>inner:
		px=18
		wide=F.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		lines=maxi(2,ceili(wide*1.08/inner))
		if lines>2:
			px=16
			wide=F.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			lines=mini(3,maxi(2,ceili(wide*1.08/inner)))
	return {'text':t,'px':px,'lines':lines,'inner':inner,'h':maxf(61.0,lines*px*1.4+30.0),'dy':dy}

func draw_notice(x:float,w:float,dy:float=0.0) -> void:
	var m:=measure_notice(w,dy)
	var t:String=m.text
	if t=='' : return
	var px:int=m.px
	var lines:int=m.lines
	var inner:float=m.inner
	var h:float=m.h
	var cy:=safe.y+5.5+h*0.5+dy
	rect(Vector2(x,cy),Vector2(w,h),Color('09221ed9'),27 if lines==1 else 24)
	label('notice',t,Vector2(x,cy),inner,px,CREAM,lines>1,h-16.0 if lines>1 else 0.0)

var _probe:Label

func measure_pill(t:String, px:int, min_w:float, max_w:float) -> Dictionary:
	if _probe == null:
		_probe=Label.new()
		add_child(_probe)
		_probe.add_theme_font_override('font',F)
		_probe.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_probe.autowrap_mode=TextServer.AUTOWRAP_OFF
		_probe.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		_probe.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		_probe.modulate.a=0.0
	_probe.add_theme_font_size_override('font_size',px)
	_probe.text=t
	_probe.size=Vector2(4096.0,float(px*2))
	var natural:float=_probe.get_combined_minimum_size().x
	var w:float=clampf(natural+28.0,min_w,max_w)
	var lines:int=ceili(natural/(w-20.0))
	var h:float=maxf(26.0,lines*(px+4.0)+8.0)
	return {'w':w,'lines':lines,'h':h}

# Where the tracked-quest pill starts in a room. The room notice sits 46 px under the goal line, and
# the first version of this pill was drawn straight on top of it: the two texts overlapped and neither
# could be read. Below the notice when there is one, otherwise below the goal line.
func quest_pill_top() -> float:
	var top:float=safe.y+78.0
	if s and s.ttl>0:
		top=maxf(top,safe.y+51.5+float(measure_notice(notice_width()).h)+10.0)
	return top

func notice_width() -> float:
	return minf(645,size.x-2*safe.x-590)

# First free y below the top banner; objective, warnings and compasses stack from here.
func shows_goal() -> bool:
	return guidance_key()!=''

func center_stack_top() -> float:
	if s.ttl>0:
		var h:=float(measure_notice(notice_width()).h)
		# During the opening the goal line draws on top and the notice 46 px under it, so the stack
		# has to start below the notice, not below where the notice would be without the goal.
		# Without this the objective pill sat on the notice: measured 204x31 px of overlap.
		if shows_goal(): h += 32.0+goal_height()
		return safe.y+5.5+h+10.0
	# 58, not 50: the goal line above ends at y 76.5 and the stack used to start inside it.
	return safe.y+58.0

# The first quest that is finished and not yet paid, or '' when there is nothing to collect. A finished
# quest keeps its reward until it is claimed, and the journal used to be the only place to do it.
# The first quest in the catalog that is neither done nor claimed, for the journal's hint line when
# nothing is tracked yet.
func first_open_quest() -> String:
	if not s: return ''
	var qd:Variant=s.get('quests')
	if not (qd is Dictionary): return ''
	var done:Variant=qd.get('done',{})
	if not (done is Dictionary): return ''
	for item in W.QuestMod.catalog():
		var qid:String=String(item.id)
		if not bool(done.get(qid,false)):
			return qid
	return ''

func claimable_quest() -> String:
	if not s: return ''
	var qd:Variant=s.get('quests')
	if not (qd is Dictionary): return ''
	var done:Variant=qd.get('done',{})
	var claimed:Variant=qd.get('claimed',{})
	if not (done is Dictionary) or not (claimed is Dictionary): return ''
	for item in W.QuestMod.catalog():
		var qid:String=String(item.id)
		if bool(done.get(qid,false)) and not bool(claimed.get(qid,false)):
			return qid
	return ''

# The quest the player last tracked in the journal, or '' when nothing worth showing is tracked: the
# default quest is the one the game starts on, and a finished quest has nothing left to point at.
func tracked_quest() -> String:
	if not s: return ''
	var qd:Variant=s.get('quests')
	if not (qd is Dictionary): return ''
	var tracked:String=String(qd.get('active','q_river_falls'))
	if tracked=='' or tracked=='q_river_falls': return ''
	var done:Variant=qd.get('done',{})
	if done is Dictionary and done.has(tracked): return ''
	return tracked

# How tall the goal pill is this frame. The notice sits under it by this much, so the two must agree
# or the bars collide the moment a cost line is added.
func goal_height() -> float:
	var k:=guidance_key()
	if k=='': return 0.0
	return 54.0 if text(k+'_cost')!=k+'_cost' else 38.0

func draw_goal(x:float,w:float,with_notice:bool=false) -> void:
	var key:=guidance_key()
	if key=='': return
	var t:=text(key)
	var wide:float=F.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	# The queen step used to carry "(costs 2 food)" inside the line, which forced the whole sentence
	# down to 13 px - smaller than the notice beside it. The cost is its own quiet line now, so the
	# verb stays at full size and the goal always reads louder than a notice.
	# 20 to match the notice's own size: a notice used to be set larger than the line telling the
	# player what to do, so the message outranked the instruction. The goal never drops below the
	# notice's floor of 16 either.
	var px:=maxi(16,mini(20,floori(20.0*(w-60.0)/maxf(1.0,wide))))
	var cost:=text(key+'_cost')
	var gh:=54.0 if cost!=key+'_cost' else 38.0
	var bw:=minf(w,F.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+62.0)
	# A notice used to be its own box under the goal pill, so a new player read three stacked boxes at
	# the top of the screen: goal, cost, notice. It is a line inside the goal pill now - one box that
	# says what to do and what just happened, in that order. The pill grows by the notice's own
	# measured height, and the arrow and the goal text keep their place at the top of it.
	var nm:Dictionary={}
	if with_notice:
		nm=measure_notice(maxf(w,bw+40.0))
	var extra:float=0.0
	if not nm.is_empty() and String(nm.text)!='':
		extra=float(nm.h)
	var cy:=safe.y+27
	var bw2:=bw
	if extra>0.0: bw2=maxf(bw,minf(w,float(nm.inner)+44.0))
	# The pill grows downward from where the goal line already sat, so nothing above it moves when a
	# notice arrives. Centring the taller box on the old centre pushed the notice text half outside
	# the bottom edge - measured on the rendered frame, the second line straddled the border.
	rect(Vector2(x,cy+extra*0.5),Vector2(bw2,gh+extra),Color('09221eaa'),19)
	var d:=Vector2(x-bw2*0.5+19,cy+(-8.0 if cost!=key+'_cost' else 0.0))
	draw_colored_polygon(PackedVector2Array([d+Vector2(0,-6),d+Vector2(5,0),d+Vector2(0,6),d+Vector2(-5,0)]),GOLD)
	label('goal',t,Vector2(x+10,cy+(-8.0 if cost!=key+'_cost' else 0.0)),bw2-44,px,Color('9cf5cae6'))
	if cost!=key+'_cost':
		label('goal_cost',cost,Vector2(x+10,cy+16),bw2-44,13,Color('9cf5ca88'))
	if extra>0.0:
		var npx:int=int(nm.px)
		var nlines:int=int(nm.lines)
		var ny:float=cy+gh*0.5+extra*0.5-4.0
		label('notice',String(nm.text),Vector2(x,ny),bw2-40.0,npx,CREAM,nlines>1,extra-14.0 if nlines>1 else 0.0)

func _draw() -> void:
	if not s: return
	centers.clear()
	for l:Label in labels.values(): l.visible=false
	name_edit.visible=mode=='title'
	var mid:=size*0.5
	var stack_y:=center_stack_top()
	var right:=size.x-safe.x
	var bottom:=size.y-safe.y
	if mode=='title':
		draw_title()
		return
	if mode=='credits':
		draw_credits()
		return
	if mode=='book':
		draw_rect(Rect2(Vector2.ZERO,size),Color('031414aa'))
		var jw:=minf(1030.0,size.x-24.0)
		rect(mid,Vector2(jw,668),DARK,42)
		if book_tab=='p3':
			label('journal',text('tab_p3')+'   /   '+s.ant_name,mid+Vector2(0,-268),424,27,GOLD)
			pill('tab_journal',text('tab_journal'),mid+Vector2(-380,-266),160,true)
			var banked:Dictionary=s.expedition.get('banked',{}) if s.expedition is Dictionary else {}
			label('p3_haul',text('golden_nectar')+' '+str(int(banked.get('golden_nectar',0)))+'  ·  '+text('rare_chitin')+' '+str(int(banked.get('rare_chitin',0)))+'  ·  '+text('spider_silk')+' '+str(int(banked.get('spider_silk',0)))+'  ·  '+text('royal_jelly')+' '+str(int(banked.get('royal_jelly',0))),mid+Vector2(0,-205),720,16,JADE)
			pill('mu_mandibles',text('mu_mandibles')+' '+str(int(s.mutations.get('mandibles',0))),mid+Vector2(-230,-148),280,int(s.mutations.get('mandibles',0))>0)
			pill('mu_acid',text('mu_acid')+' '+str(int(s.mutations.get('acid',0))),mid+Vector2(-230,-80),280,int(s.mutations.get('acid',0))>0)
			pill('mu_claws',text('mu_claws')+' '+str(int(s.mutations.get('claws',0))),mid+Vector2(-230,-12),280,int(s.mutations.get('claws',0))>0)
			pill('mu_guard',text('mu_guard')+' '+str(int(s.mutations.get('caste_guard',0))),mid+Vector2(-230,56),280,int(s.mutations.get('caste_guard',0))>0)
			pill('mu_scout',text('mu_scout')+' '+str(int(s.mutations.get('caste_scout',0))),mid+Vector2(-230,124),280,int(s.mutations.get('caste_scout',0))>0)
			pill('mu_medic',text('mu_medic')+' '+str(int(s.mutations.get('caste_medic',0))),mid+Vector2(-230,192),280,int(s.mutations.get('caste_medic',0))>0)
			# The rows said a name and a level, so the price and the missing part only appeared as a
			# failed tap. Each row is a fixed 42 px box with its price on a line under it, drawn here
			# rather than with pill(): the selected pill is taller than the others, which pushed its
			# price line into the pill and the row above it.
			var room_y:=-160.0
			for rm:String in W.RoomMod.ROOMS:
				var lvl:int=int(s.colony_rooms.get(rm,0))
				var on:bool=lvl>0
				rect(mid+Vector2(230,room_y),Vector2(280,42),GOLD if on else Color('26483f'),13)
				hit('ru_'+rm,mid+Vector2(230,room_y),Vector2(280,42))
				label('ru_'+rm,text('cr_'+rm)+'  '+str(lvl),mid+Vector2(230,room_y),264,17,INK if on else CREAM,false,40.0)
				var cost_txt:String=''
				var cost_col:Color=Color('d8f2e4')
				if lvl>=W.RoomMod.MAX_LEVEL:
					cost_txt=text('cr_max')
				else:
					var cost:Dictionary=W.RoomMod.effective_cost(s,rm)
					var parts:Array=[]
					if int(cost.stocks)>0: parts.append(text('stock')+' '+str(int(cost.stocks)))
					for lk:String in ['golden_nectar','rare_chitin','spider_silk','royal_jelly']:
						if int(cost[lk])>0: parts.append(text(lk)+' '+str(int(cost[lk])))
					if not W.RoomMod.can_afford(s,rm):
						cost_col=Color('ffd27a')
						cost_txt=text('cr_need')+'  '+' · '.join(parts)
					else:
						cost_txt=' · '.join(parts)
				if cost_txt!='':
					label('rc_'+rm,cost_txt,mid+Vector2(230,room_y+31),380,14,cost_col)
				room_y+=80.0
			pill('ru_collect',text('cr_collect'),mid+Vector2(230,170),280)
			pill('back',text('wait'),mid+Vector2(325,278),280,true)
			return
		if book_tab=='p4':
			label('journal',text('tab_p4')+'   /   '+s.ant_name,mid+Vector2(0,-268),424,27,GOLD)
			pill('tab_journal',text('tab_journal'),mid+Vector2(-380,-266),160,true)
			var bosses:Dictionary=s.bosses if s.bosses is Dictionary else {}
			var mantis:Dictionary=bosses.get('mantis',{})
			var frog:Dictionary=bosses.get('frog',{})
			label('p4_b',text('p4_bosses'),mid+Vector2(0,-214),420,18,GOLD)
			label('p4_m',text('boss_mantis')+'  ·  '+(text('p4_down') if bool(mantis.get('defeated',false)) else text('p4_alive'))+'  ·  '+str(ceili(float(mantis.get('hp',0.0)))),mid+Vector2(0,-182),640,16,JADE)
			label('p4_f',text('boss_frog')+'  ·  '+(text('p4_down') if bool(frog.get('defeated',false)) else text('p4_alive'))+'  ·  '+str(ceili(float(frog.get('hp',0.0)))),mid+Vector2(0,-154),640,16,JADE)
			label('p4_s',text('p4_sectors'),mid+Vector2(0,-120),420,18,GOLD)
			var rows:Array=W.TerrMod.summary(s)
			for i in rows.size():
				var row:Dictionary=rows[i]
				var line:String=text('sec_'+String(row.id))+'  '+text('own_'+String(row.owner))+'  '+str(ceili(float(row.influence)*100.0))+'%'
				label('p4_sec'+str(i),line,mid+Vector2(0,-90+28*i),640,15,CREAM)
			var wx:Dictionary=s.world_events if s.world_events is Dictionary else {}
			var wk:String='wx_flood' if String(wx.get('weather',''))=='rainstorm_flood' else ('wx_overcast' if String(wx.get('weather',''))=='overcast' else 'wx_clear')
			label('p4_e',text('p4_events')+'  ·  '+text(wk)+(('  ·  '+text('wx_raft')) if bool(wx.get('raft',false)) else ''),mid+Vector2(0,92),640,16,GOLD)
			if String(wx.get('warn',''))!='':
				label('p4_w',text(String(wx.warn)),mid+Vector2(0,120),640,16,Color('ff8c78'))
			pill('back',text('wait'),mid+Vector2(325,278),280,true)
			return
		if book_tab=='campaign':
			label('journal',text('camp_title')+'   /   '+s.ant_name,mid+Vector2(0,-268),424,27,GOLD)
			pill('tab_journal',text('tab_journal'),mid+Vector2(-380,-266),160,true)
			var camp:Dictionary=W.CampMod.blob(s)
			label('camp_ch',text(String(camp.get('chapter','ch_forage'))),mid+Vector2(0,-210),640,18,JADE)
			var yi:=0
			var claim_ch:=''
			for ch in W.CampMod.CHAPTERS:
				var cid:String=String(ch.id)
				var done_c:bool=bool(camp.done.get(cid,false))
				var claimed_c:bool=bool(camp.claimed.get(cid,false))
				var line:String=text(String(ch.title_key))+(' ✓' if done_c else '')
				label('camp_l'+str(yi),line,mid+Vector2(-80,-160+42*yi),420,16,CREAM)
				if done_c and not claimed_c and claim_ch=='':
					claim_ch=cid
				yi+=1
			if claim_ch!='':
				pill('chc_'+claim_ch,text('camp_claim'),mid+Vector2(280,200),140,true)
			label('camp_b',text('camp_bounty')+'  ·  '+text(String(camp.get('bounty','b_worm'))),mid+Vector2(-40,110),420,16,GOLD)
			if bool(camp.get('bounty_done',false)) and not bool(camp.get('bounty_claimed',false)):
				pill('bounty_claim',text('camp_claim'),mid+Vector2(280,110),140,true)
			pill('back',text('wait'),mid+Vector2(325,278),280,true)
			return
		if book_tab=='colony':
			label('journal',text('tab_colony')+'   /   '+s.ant_name,mid+Vector2(0,-268),424,27,GOLD)
			pill('tab_journal',text('tab_journal'),mid+Vector2(-380,-266),160,true)
			var sk:Dictionary=s.life.get('skills',{})
			var spec_k:=String(s.life.get('spec',''))
			var sk_txt:='%s %d  ·  %s %d  ·  %s %d  ·  %s %d'%[text('sk_climb'),int(sk.get('climb',0)),text('sk_swim'),int(sk.get('swim',0)),text('sk_combat'),int(sk.get('combat',0)),text('sk_diplomacy'),int(sk.get('diplomacy',0))]
			label('c_skills',sk_txt,mid+Vector2(-150,-185),560,18,JADE)
			pill('spec_next',text('lf_spec')+': '+(text('spec_'+spec_k) if spec_k!='' else '-'),mid+Vector2(290,-198),260)
			var aph_txt:='%s %d  ·  %s %d  ·  %s %d  ·  %s %d'%[text('lf_aphids'),int(s.life.get('aphids',0)),text('lf_honeydew'),int(s.life.get('honeydew',0)),text('lf_resin'),int(s.life.get('resin',0)),text('lf_gen'),int(s.life.get('generation',1))]
			label('c_life',aph_txt,mid+Vector2(-150,-132),560,18,CREAM)
			pill('collect_dew',text('lf_collect'),mid+Vector2(230,-132),150)
			pill('add_aphid',text('lf_add_aphid'),mid+Vector2(395,-132),150)
			pill('torch',text('lf_torch')+' '+str(int(s.life.get('torch',0))),mid+Vector2(-280,-64),190,float(s.life.get('torch',0))>0.0)
			# Only once the colony can actually do it: the pill used to be there from the first minute and
			# founding the daughter colony was one free tap worth the biggest reward in the game.
			if W.LifeMod.can_found_daughter(s) or bool(s.life.get('daughter_colony',false)):
				pill('found_daughter',text('lf_found_daughter'),mid+Vector2(-60,-64),210,bool(s.life.get('daughter_colony',false)))
			if bool(s.life.get('fly_mount',false)):
				pill('fly',text('lf_flying'),mid+Vector2(170,-64),180,bool(s.life.get('flying',false)))
			label('c_wpt',text('wp_title'),mid+Vector2(-370,4),200,17,GOLD)
			var wps:Dictionary=s.quests.get('wps',{})
			var wx:=0
			for wid:String in W.QuestMod.WAYPOINTS:
				if not bool(wps.get(wid,false)): continue
				pill('wp_'+wid,text('wp_'+wid),mid+Vector2(-350+145*(wx%5),58+68*int(wx/5)),132)
				wx+=1
			var cat:Array=W.QuestMod.catalog()
			var active_q:=String(s.quests.get('active',''))
			var done_q:Dictionary=s.quests.get('done',{})
			var claimed_q:Dictionary=s.quests.get('claimed',{})
			label('c_qt',text('q_title'),mid+Vector2(290,-58),220,17,GOLD,false,20.0)
			# All ten quests, not the first three. The list stopped at three, so seven of them could not
			# be tracked or claimed at all: their pills were never drawn and there is no other way to
			# switch the tracked quest. Compact rows because ten of them have to fit the panel.
			# Two columns of five, because a Label's minimum height follows the font (42 px at 14) and ten
			# of them in one column do not fit the panel. Tapping a finished quest claims it, tapping any
			# other tracks it, so both actions stay reachable without a second row of buttons.
			for i in cat.size():
				var qd:Dictionary=cat[i]
				var qid:String=String(qd.id)
				var is_done:bool=bool(done_q.get(qid,false))
				var is_claimed:bool=bool(claimed_q.get(qid,false))
				var claimable:bool=is_done and not is_claimed
				var on:bool=qid==active_q
				var cx:=212.0+214.0*float(i%2)
				var ry:=8.0+52.0*float(i/2)
				var rid:String=('qc_' if claimable else 'qt_')+qid
				rect(mid+Vector2(cx,ry),Vector2(200,42),GOLD if on else Color('26483f'),13)
				hit(rid,mid+Vector2(cx,ry),Vector2(200,42))
				var row_txt:String=text(qid)+(' ✓' if is_done else '')
				if claimable: row_txt+=' · '+text('q_claim')
				label(rid,row_txt,mid+Vector2(cx,ry),190,13,INK if on else CREAM,false,40.0)
			# Ten names and nothing else: a player could read «رعي المن» and still not know what the game
			# wanted. The line beside the way back says what the tracked quest asks for.
			var hint_q:String=tracked_quest()
			if hint_q=='': hint_q=first_open_quest()
			if hint_q!='':
				label('q_hint',text('q_hint')+' · '+text('qh_'+hint_q),mid+Vector2(-160,278),420,15,CREAM)
			pill('back',text('wait'),mid+Vector2(325,278),280,true)
			return
		label('journal',text('journal')+'   /   '+s.ant_name,mid+Vector2(0,-268),424,27,GOLD)
		pill('tab_colony',text('tab_colony'),mid+Vector2(jw*0.5-88.0,-188),130)
		pill('tab_p3',text('tab_p3'),mid+Vector2(jw*0.5-88.0,-124),130)
		pill('tab_p4',text('tab_p4'),mid+Vector2(jw*0.5-88.0,-60),130)
		pill('tab_campaign',text('tab_campaign'),mid+Vector2(jw*0.5-88.0,4),130)
		pill('mute',text('muted' if s.muted else 'sound'),mid+Vector2(397,-266),180)
		draw_map(mid+Vector2(-264,-12))
		pill('hand',text('lefty' if s.lefty else 'righty'),mid+Vector2(-233,-266),137)
		label('mapkey',text('sea_mapkey' if s.atlas.sea.active else 'mask'),mid+Vector2(-264,176),440,19,JADE)
		var n:int=s.known.size()
		page=clampi(page,0,maxi(0,ceili(n/5.0)-1))
		var notes:Array=s.known.slice(maxi(0,n-5*(page+1)),n-5*page)
		notes.reverse()
		if notes.is_empty(): notes.append('empty')
		for i in notes.size():
			var t:=text(notes[i])
			var px:=mini(18,floori(18*300/maxf(1,F.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)))
			label('log'+str(i),t,mid+Vector2(230,-68+34*i),250,maxi(13,px),CREAM,true,32)
		if n>5:
			if page>0: pill('newer',text('next'),mid+Vector2(248,118),120)
			if n>5*(page+1): pill('older',text('prev'),mid+Vector2(48,118),120)
			label('pages',str(page+1)+' / '+str(ceili(n/5.0)),mid+Vector2(148,118),90,17,JADE)
		var info:=text('records')+'  ·  '+str(n)
		var sub:=''
		if not s.recap.is_empty():
			# Two lines, and the gain leads. An absence is a trade, not a punishment: the player comes
			# back to a new worker and a pantry that fell. A line that shows only the loss reads as a
			# fine and hides the reason they came back at all.
			var sugar:=int(s.recap.get('sugar',0))
			var born:=int(s.recap.get('born',0))
			var stolen:=int(s.recap.get('thief_taken',0))
			var visits:=int(s.recap.get('thief_visits',0))
			var ate:=int(s.recap.get('eaten',0))
			var empty_min:=snappedf(float(s.recap.get('empty',0.0))/60.0,0.1)
			# 69 minutes, not 69.0: the tenth is only worth a character when it is not zero.
			var empty_txt:=str(int(round(empty_min))) if is_equal_approx(empty_min, roundf(empty_min)) else str(empty_min)
			var mins:=int(round(float(s.recap.get('seconds',0.0))/60.0))
			var news:Array=[]
			if born==1: news.append(text('recap_born'))
			elif born>1: news.append(text('recap_born_n')+' '+str(born))
			if sugar!=0: news.append(text('stock')+' '+text('recap_fell' if sugar<0 else 'recap_rose')+' '+str(absi(sugar)))
			if not news.is_empty(): info=' · '.join(news)
			if ate>0: sub=text('recap_ate')+' '+str(ate)
			if stolen>0:
				if sub!='': sub+=' · '
				sub+=text('recap_took')+' '+str(stolen)
				if visits>0: sub+=' ('+str(visits)+' '+text('recap_visits')+')'
			if empty_min>0.0:
				if sub!='': sub+=' · '
				sub+=text('recap_empty')+' '+empty_txt+' '+text('minutes_short')
			if mins>0:
				if sub!='': sub+=' · '
				sub+=str(mins)+' '+text('recap_min')
		# Width from the worst case, not from today's text: the longest line this can ever be - the
		# largest pantry, the most workers, the longest absence - measures 298 px for the news line and
		# 711 px for the breakdown at 15 px. The box is 380 px, so the news keeps a 21% margin and the
		# breakdown wraps to two lines (38 px of the 58 it is given) instead of three. It grows to the
		# LEFT, where the space is: its right edge stops at 355, 7 px short of the tab column, and its
		# left edge at -25 leaves 30 px to the map panel, whose right edge is -55. Below it sits the
		# progress row at -136, and the box stops at -147.
		label('summary',info,mid+Vector2(165,-222),380,15,JADE)
		if sub!='': label('summary2',sub,mid+Vector2(165,-176),380,15,JADE,true,58)
		draw_progress(mid)
		var ch_idx:=clampi(int(s.get('challenge')) if s.get('challenge')!=null else 1,0,2)
		var ch_key:String=['calm','balanced','harsh'][ch_idx]
		var ch_lbl:String=text(ch_key)
		if ch_lbl==ch_key: ch_lbl=(['هادئ','متوازن','قاسٍ'] if s.lang=='ar' else ['Calm','Balanced','Harsh'])[ch_idx]
		pill('fps',text('fps_30' if int(s.fps_cap)==30 else 'fps_60'),mid+Vector2(48,206),120,int(s.fps_cap)==60)
		pill('dynq',text('dynq_on' if bool(s.dyn_quality) else 'dynq_off'),mid+Vector2(198,206),150,bool(s.dyn_quality))
		pill('menu',text('menu'),mid+Vector2(-405,278),145)
		pill('switch','English' if s.lang=='ar' else 'العربية',mid+Vector2(-245,278),150)
		pill('quality',text(['light','detail','cinema'][clampi(s.fx,0,2)]),mid+Vector2(-75,278),165)
		pill('challenge',ch_lbl,mid+Vector2(95,278),150)
		pill('back',text('wait'),mid+Vector2(325,278),280,true)
		return
	var zone:=zone_now()
	var status:=safe+Vector2(142,36)
	rect(status,Vector2(283,74),Color('09221ecc'),28)
	label('hud',s.ant_name+'   /   '+text(area_name()),status+Vector2(0,-12),270,21)
	for i in 2:
		var start:=status+Vector2(-111+i*117,17)
		draw_line(start,start+Vector2(105,0),Color('ffffff43'),6,true)
		draw_line(start,start+Vector2(1.05*(s.energy if i else s.hp),0),JADE if i else GOLD,6,true)
	if zone==0 and not s.inside and not s.deep:
		var ni:Dictionary=W.Night.info(s.seconds,int(s.get('challenge')) if s.get('challenge')!=null else 1)
		var pk:String='phase_'+String(ni.get('phase','day'))
		label('phase',text(pk),status+Vector2(150,48),140,14,Color('9cf5cacc'))
		var dv:Variant=s.get('director')
		if dv is Dictionary and String(dv.get('phase','idle')) in ['telegraph','active']:
			var evk:String='ev_'+String(dv.get('event',''))
			var st_k:String='ev_warn' if String(dv.get('phase'))=='telegraph' else 'ev_active'
			label('dir_ev',text(st_k)+': '+text(evk),Vector2(mid.x,stack_y+16.0),340,16,Color('ff8c78') if st_k=='ev_active' else GOLD)
			stack_y+=40.0
		var bh:Dictionary=W.BossMod.hud(s)
		if bool(bh.get('on',false)):
			# The panel was 46 tall for three rows, so the phase caption hung over its bottom edge and
			# into the objective pill. It is 58 tall now and the rows sit inside it.
			var boss_y:=stack_y+29.0
			rect(Vector2(mid.x,boss_y),Vector2(280,58),Color('09221ecc'),18)
			label('boss_nm',text(String(bh.name_key)),Vector2(mid.x,boss_y-14),250,15,GOLD)
			var ratio:=clampf(float(bh.hp)/maxf(1.0,float(bh.max_hp)),0.0,1.0)
			draw_line(Vector2(mid.x-110,boss_y+6),Vector2(mid.x+110,boss_y+6),Color('ffffff43'),6,true)
			draw_line(Vector2(mid.x-110,boss_y+6),Vector2(mid.x-110+220.0*ratio,boss_y+6),Color('ff8c78'),6,true)
			var cue:String=text('ph_'+String(bh.phase))
			if bool(bh.get('enraged',false)): cue+=' · '+text('boss_enraged')
			if bool(bh.get('weak',false)): cue+=' · '+text('boss_weak')
			label('boss_ph',cue,Vector2(mid.x,boss_y+26),260,13,JADE)
			stack_y+=86.0
		var wxh:Variant=s.get('world_events')
		if wxh is Dictionary:
			if bool(wxh.get('raft',false)):
				label('raft_cue',text('wx_raft'),safe+Vector2(160,220),220,15,JADE)
			elif String(wxh.get('weather',''))=='rainstorm_flood':
				label('wx_cue',text('wx_flood'),safe+Vector2(160,220),220,15,GOLD)
			if String(wxh.get('warn',''))!='':
				var warn:String=text(String(wxh.warn))
				var wp:Dictionary = measure_pill(warn,17,300.0,640.0)
				rect(Vector2(mid.x,stack_y+float(wp['h'])*0.5),Vector2(float(wp['w']),float(wp['h'])),Color('09221ef2'),13)
				label('wx_warn',warn,Vector2(mid.x,stack_y+float(wp['h'])*0.5),float(wp['w'])-16.0,17,Color('ffb2a0'),int(wp['lines'])>1,float(wp['h']))
				stack_y+=float(wp['h'])+12.0
		# Tracking a quest in the journal used to change nothing the player could see: the pill under the
		# goal kept showing the campaign bounty, so the quest they had just tracked never appeared again
		# and two quests sharing one target were indistinguishable. The tracked quest wins, and it follows
		# the player into the rooms as well, because the journal can be opened anywhere.
		var tracked:String=tracked_quest()
		if (zone==0 and not s.inside and not s.deep) or tracked!='':
			# While the opening's own line is on screen it IS the objective. The campaign chapter sat
			# under it as a second goal line saying something else, and a new player could not tell
			# which one they were being asked to do. The campaign line returns once that step is done.
			var obj:String=tracked if tracked!='' else ('' if shows_goal() else W.CampMod.objective_line(s))
			if obj!='':
				# The goal line above ends 10 px inside this pill. Measured from the label boxes: the two
				# touched, so the objective starts with a gap rather than against the goal.
				stack_y+=12.0
				var obj_text:String = text('obj_pill')+' · '+text(obj)
				var op:Dictionary = measure_pill(obj_text,14,220.0,900.0)
				rect(Vector2(mid.x,stack_y+float(op['h'])*0.5),Vector2(float(op['w']),float(op['h'])),Color('09221ecc'),13)
				label('obj_pill',obj_text,Vector2(mid.x,stack_y+float(op['h'])*0.5),float(op['w'])-16.0,14,GOLD,int(op['lines'])>1,float(op['h']))
				stack_y+=float(op['h'])+10.0
	# The journal opens in any room, so a tracked quest has to stay on screen there too. The garden pill
	# above already carries it; this is the same line for the rooms, directly under the goal.
	if not s.inside and not (zone==0 and not s.deep):
		var tq:String=tracked_quest()
		if tq!='':
			var tt:String=text('obj_pill')+' · '+text(tq)
			var tp:Dictionary=measure_pill(tt,14,220.0,900.0)
			var ty:float=quest_pill_top()+float(tp['h'])*0.5
			rect(Vector2(mid.x,ty),Vector2(float(tp['w']),float(tp['h'])),Color('09221ecc'),13)
			label('quest_pill',tt,Vector2(mid.x,ty),float(tp['w'])-16.0,14,GOLD,int(tp['lines'])>1,float(tp['h']))
	var claim_q:String=claimable_quest()
	if claim_q!='':
		# Sized from the words, not a fixed width: the first version was 270 px wide and the quest's own
		# name ran off the right edge of the screen, cut off mid-word.
		var ct:String=text('q_claim')+' · '+text(claim_q)
		var cp:Dictionary=measure_pill(ct,16,200.0,400.0)
		var cw:float=float(cp['w'])
		var cc:=Vector2(right-cw*0.5-14.0,safe.y+240.0+float(cp['h'])*0.5)
		rect(cc,Vector2(cw,float(cp['h'])),GOLD,16)
		hit('qc_'+claim_q,cc,Vector2(cw,float(cp['h'])))
		label('qc_'+claim_q,ct,cc,cw-16.0,16,INK,false,float(cp['h']))
	round_key('book',text('book'),Vector2(right-43,safe.y+44),42)
	draw_objective_arrow(mid,stack_y,bearing,zone,map_layer())
	# Watching the wall is nine silent seconds with nothing on screen. The line already says to watch;
	# the pill says how far in the player is, so standing still does not read as a broken control.
	if s.zone==2 and String(s.house.get('a7',''))=='' and float(s.house.get('watch',0.0))>0.0:
		pill('watch_now',text('watch_now')+' '+str(mini(9,int(float(s.house.watch))))+'/9',Vector2(mid.x,safe.y+120),240)
	if not s.inside:
		round_key('zoom','× '+str(snappedf(1.0/zoom,0.1)),Vector2(right-43,safe.y+142),47,zoom!=1)
		if s.deep:
			round_key('sneak',text('silent'),Vector2(safe.x+315 if s.lefty else right-315,bottom-125),45,s.den.sneak)
			var reason:=''
			if s.den.fixed and s.den.delivered>0 and s.at(s.den.runner,4.5):
				reason='ai_hold' if s.den.trip=='hold' else ('ai_supplier' if s.den.trip=='out' else ('ai_return' if s.den.parcel else 'ai_empty'))
			if s.at(s.den.nurse,4.2) and W.D.segment(s.p,s.den.nurse,s.den): reason='n_'+str(s.den.nurse_goal)
			if s.at(s.den.hunter,9) and W.D.acoustic(s.p):
				if s.den.phase in ['listen','chase']: reason='watch'
				if s.den.phase in ['warn','strike']: reason='attack'
				if s.den.phase=='recover': reason='resting'
			if reason!='':
				rect(Vector2(mid.x,bottom-60),Vector2(350,50),DARK)
				label('thinking',text(reason),Vector2(mid.x,bottom-60),336,20,Color('ff8c78') if reason=='attack' else JADE)
		var layer:=map_layer()
		if s.pin.has(layer):
			var origin_pin:=Vector2(mid.x,stack_y+88)
			var vec:Vector2=(Vector2(s.pin[layer])-s.p).rotated(bearing)
			var forward:=vec.normalized()
			draw_circle(origin_pin,33,DARK)
			draw_line(origin_pin-forward*14,origin_pin+forward*15,Color('ff928b'),4,true)
			for a in [-0.6,0.6]: draw_line(origin_pin+forward*15,origin_pin+forward*15-forward.rotated(a)*13,Color('ff928b'),4,true)
			# The squad orders used to sit at the top of the left column, which is the one corner a thumb
			# cannot reach on a phone held in one hand - and they were drawn on top of the pantry line.
			# They are round keys in a second row of the same cluster as the action buttons, so the hand
			# finds one group of round keys in one place instead of two kinds of control in two places.
			# The row is shifted 100 px inward so rally clears the sense key under it. Left-handed play
			# shifts it further, because outpost stays on the left and rally would otherwise meet it
			# once the safe-area margin grows.
			round_key('attack',text('btn_attack'),Vector2(safe.x+530 if s.lefty else right-430,bottom-300),48,String(s.squad.get('order',''))=='attack')
			round_key('carry',text('btn_carry'),Vector2(safe.x+415 if s.lefty else right-315,bottom-300),48,String(s.squad.get('order',''))=='carry')
			round_key('rally',text('btn_rally'),Vector2(safe.x+300 if s.lefty else right-200,bottom-300),48,String(s.squad.get('order',''))=='rally')
			if int(s.mutations.get('acid',0))>0:
				# It was left behind at the old top-left row when the squad orders moved, where it sat on
				# top of the phase caption. It is a round key in the same row now.
				round_key('acid',text('btn_acid'),Vector2(safe.x+645 if s.lefty else right-545,bottom-300),48,float(s.mutations.get('acid_cd',0.0))<=0.0)
			var haul_now:=0
			if s.expedition is Dictionary:
				for lk2:String in W.ExpMod.LOOT:
					haul_now+=int(s.expedition.get('haul',{}).get(lk2,0))
			if haul_now>0:
				label('ex_haul',text('ex_haul')+' '+str(haul_now)+' ×'+str(snappedf(float(s.expedition.get('last_mult',1.0)),0.1)),safe+Vector2(160,198),240,15,GOLD)
			if W.ExpMod.can_deploy(s):
				pill('outpost',text('ex_deploy'),safe+Vector2(160,258),150)
			if String(s.squad.get('target_kind',''))!='':
				label('squad_tgt',text('btn_'+String(s.squad.order))+' · '+str(s.squad.target_kind)+' · '+SquadMod.count_text(s),safe+Vector2(160,174),220,16,GOLD)
			if int(s.life.get('resin',0))>0 or float(s.life.get('torch',0.0))>0.0:
				pill('torch',text('btn_torch'),safe+Vector2(68,174),104,float(s.life.get('torch',0.0))>0.0)
			if bool(s.life.get('fly_mount',false)):
				pill('fly',text('btn_fly'),safe+Vector2(182,174),104,bool(s.life.get('flying',false)))
			var word:=W.Buddy.prompt(s)
			if word!='': pill('buddy',text(word),Vector2(mid.x,bottom-153),262,true)
			var wid:=s.nearest_worker()
			var wkr:Dictionary=s.worker(wid) if wid>=0 else {}
			if not wkr.is_empty():
				var pos:=Vector2(mid.x,bottom-61)
				rect(pos,Vector2(418,79),Color('09221edb'),26)
				label('brain',text('worker')+' '+str(wid+1)+'    ·    '+text('ai_'+W.Brains.reason(wkr)),pos-Vector2(0,15),399,21,JADE)
				label('nature',text('bold' if wkr.get('c',1.0)<1.0 else 'careful'),pos+Vector2(0,16),397,17,CREAM)
	var nw:=notice_width()
	var nx:=mid.x+48
	# A notice used to replace the goal line outright, so the one sentence that tells a new player
	# what to do vanished the moment anything happened. During the opening both are drawn: the goal
	# on top, the notice under it.
	# The notice used to replace the goal line once the opening was over, and notices fire constantly
	# underground, so the one line that says what to do was hidden exactly when the player was doing
	# it. The two share the top of the screen in every state now: goal on top, notice 46 px under it.
	var with_goal:=shows_goal()
	if s.ttl>0:
		if with_goal: draw_goal(nx,nw,true)
		else: draw_notice(nx,nw)
	elif with_goal: draw_goal(nx,nw)
	# The pantry number never leaves the screen. It is the number the player is managing, and it used
	# to be replaced by the name of whatever they were carrying, so it vanished exactly when they were
	# thinking about it. The cargo now gets its own line under it instead.
	# The pantry, the hunger clock and the colony's head count were two boxes stacked on top of each
	# other. On a 1280x720 frame the left column took 28% of the screen's height, and a new player is
	# looking past it at the world. They are one line now, measured from the words: the box is as
	# wide as what it says, so outdoors - where there is no colony line - it stays the narrow box it
	# always was.
	var stock_txt: String = text('stock')+'   '+str(s.stocks)
	var stock_col: Color = GOLD
	# The colony eats, so this number is also the hunger meter: amber at WARN_AT, red at zero, with
	# the seconds to the next ration beside it so the player never has to go looking for why it fell.
	if int(s.stocks) <= Hunger.WARN_AT:
		stock_col = Color('ffb347') if int(s.stocks) > 0 else Color('ff6b5e')
	# This used to be the seconds until the next ration, which never moved when the player delivered:
	# the colony eats on its own clock whether or not food arrived, so the one number beside the
	# pantry was deaf to the thing the player does most. It is how long the pantry lasts now -
	# stocks times the ration interval - so every crumb delivered adds twenty seconds in front of
	# them, and the number answers "what did that do?" instead of "when does it happen again?".
	var lasts:=int(s.stocks)*int(Hunger.SECONDS_PER_RATION)
	stock_txt += '   ·   '+text('lasts')+' %d:%02d%s' % [int(lasts/60), int(lasts%60), ('د' if s.lang=='ar' else 'm')]
	if s.inside:
		var n:Dictionary=s.atlas.nursery
		# Every item on this line is a name and a value. The queen's caption used to end the old
		# two-box layout as "Queen . 2 food", which read as two stray fragments once it shared a row
		# with real numbers: a name with no value and a value with no name. Whether the queen is
		# there is a state, and the goal line already says what to do about it; the stage is a real
		# countdown, so it stays and carries its own name.
		var caption:=text('n_workers')+' '+str(s.workers.size())
		if n.stage!='idle':
			caption+='  ·  '+text('n_'+str(n.stage))+' '+str(ceili(n.left/(2.0 if n.fed else 1.0)))+text('n_seconds')
		stock_txt+='   ·   '+caption
	# The line has to stop before the centre stack: the notice starts at mid.x-260 and the goal pill
	# above it, so the column's own ceiling is 366 px from its left edge. The size drops a step at a
	# time rather than the box growing into the notice, and it never drops below 13 - under that the
	# Arabic stops being readable at arm's length.
	var stock_px:=15
	if F.get_string_size(stock_txt,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+22.0>366.0: stock_px=14
	if F.get_string_size(stock_txt,HORIZONTAL_ALIGNMENT_LEFT,-1,stock_px).x+22.0>366.0: stock_px=13
	var stock_w:=clampf(F.get_string_size(stock_txt,HORIZONTAL_ALIGNMENT_LEFT,-1,stock_px).x+22.0,188.0,366.0)
	# The column's left edge stays where it was and the box grows to the right, not around its old
	# centre: growing symmetrically pushed the first word off the left of the screen.
	var stock_pos:=Vector2(status.x-136.0+stock_w*0.5,status.y+69.0)
	rect(stock_pos,Vector2(stock_w,42),Color('09221eca'))
	label('cargo',stock_txt,stock_pos,stock_w-8.0,stock_px,stock_col)
	if s.cargo!='':
		var cy: float = 121.0
		rect(status+Vector2(-42,cy),Vector2(188,34),Color('09221eca'))
		label('cargo_now',text(s.cargo),status+Vector2(-42,cy),183,17,CREAM)
	# A thief is an event, not a state, so its badge lives where events go: under the line that tells
	# the player what to do, not in the left column. The column is fixed furniture and must never
	# move because of something that happens every couple of minutes. The badge exists only while a
	# thief is on its way, and it is drawn outside the nest too, which is when the decision matters.
	var thief_phase: String = String(s.thief.get('phase','away'))
	if thief_phase != 'away':
		var thief_txt: String = text('th_soon')
		if thief_phase == 'incoming': thief_txt += ' %d' % int(ceil(Thief.seconds_left(s)))
		var tw: float = F.get_string_size(thief_txt,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+56.0
		# The badge used to start at the top of the centre stack, which is where the objective pill is,
		# so the two were drawn on top of each other. It takes its own place in the stack instead.
		var tcy: float = stack_y+29.0
		rect(Vector2(nx,tcy),Vector2(tw,38),Color('3a1410ee'),19)
		label('thief',thief_txt,Vector2(nx,tcy),tw-30.0,17,Color('ffb347'))
		stack_y+=56.0
	var base:=origin if fingers.values().has('stick') else Vector2(right-129 if s.lefty else safe.x+129,bottom-119)
	draw_circle(base,85,Color('0a231e66'),true,-1,true)
	draw_arc(base,84,0,TAU,64,Color('fffbee77'),2,true)
	draw_circle(base+stick*61,34,Color('ffefbbc4'),true,-1,true)
	var act:=s.action()
	var tint:Color=ZONE_COLORS[GATE_DEST[act]] if GATE_DEST.has(act) else GOLD
	round_key('use',text(act),Vector2(safe.x+105 if s.lefty else right-105,bottom-112),64,act not in ['look','sea_sonar'] or s.sense,tint)
	var col:=safe.x+229 if s.lefty else right-229
	if s.atlas.sea.active:
		var a:Dictionary=s.atlas.sea
		# The air meter used to start at y 72, on top of the pantry line and the phase caption. It sits
		# in the band under them now, above the outpost key.
		var meter:=status+Vector2(17,196 if s.cargo!='' else 148)
		var air_color:=Color('ff8c71') if a.alarm else Color('70e6ff')
		rect(meter,Vector2(315,62),Color('071d32df'),19)
		var caption:=text('sea_air')+' '+str(ceili(a.air*100.0/A.Sea.MAX_AIR))+'%   ·   '+text('sea_depth')+' '+str(snappedf(a.depth,.1))
		label('depth',caption,meter-Vector2(0,7),302,19,air_color)
		draw_line(meter+Vector2(-133,15),meter+Vector2(133,15),Color('315267'),5)
		draw_line(meter+Vector2(-133,15),meter+Vector2(-133+266*a.air/A.Sea.MAX_AIR,15),air_color,5)
		if s.sense or a.alarm:
			var i:=A.Sea.target(s)
			var delta:Vector2=(A.Sea.POINTS[i]-s.p).rotated(bearing)
			var p:=Vector2(mid.x,bottom-54)
			rect(p,Vector2(304,56),Color('081c32e6'))
			var head:=p-Vector2(114,0)
			var d:=delta.normalized()
			if d.length()>.01:
				draw_line(head-12*d,head+12*d,JADE,3,true)
				for side:int in [-1,1]: draw_line(head+12*d,head+12*d-10*d.rotated(side*.6),JADE,3,true)
			label('aim',text('sea_aim')+' '+str(roundi(delta.length()))+'   ·   '+text('sea_depth')+' '+str(snappedf(A.Sea.level(i),.1)),p+Vector2(21,0),234,18,JADE)
		round_key('sink',text('sea_down'),Vector2(col,bottom-65),47, false,JADE)
		round_key('rise',text('sea_up'),Vector2(col,bottom-297),47, false,JADE)
	elif A.Sea.can_swim(s): round_key('swim',text('sea_swim'),Vector2(col,bottom-65),47,true,JADE)
	elif not s.atlas.sea.swim and not s.inside: round_key('bite',text('bite'),Vector2(col,bottom-65),47)
	# Bite does nothing in the nest: World.chomp() sets the bite and returns at
	# `if inside or zone!=0: return`, so the key sat there with no result. It comes back on the
	# surface; indoors the two keys above it drop into the freed slot so no hole is left.
	var run_y:=bottom-65 if s.inside else bottom-183
	round_key('run',text('run'),Vector2(safe.x+217 if s.lefty else right-217,run_y),49,false,GOLD,true)
	if act not in ['look','sea_sonar','sea_dive']: round_key('sense',text('look'),Vector2(safe.x+85 if s.lefty else right-85,bottom-183 if s.inside else bottom-244),49,s.sense)
	# The build's own number, in the bottom corner and dimmed. It is for the two of us, not the
	# player: the tag on the release and the number inside the APK have to be the same one, and
	# nothing read application/config/version at all, so the file still said 2.1.0 while the
	# release said 2.2.2. Small and quiet, in the corner the stick is not using, so it never
	# competes with the world and never adds a box to the top.
	var build:=String(ProjectSettings.get_setting('application/config/version',''))
	if build!='':
		label('build','v'+build,Vector2((right-45.0) if s.lefty else (safe.x+45.0),bottom-2.0),90,12,Color('fffbee4d'))
		# A 1 px dark rim, not more alpha. Raising the alpha to survive pale sand made the number
		# loud on the dark wood instead, which is the same problem the other way round. The rim is
		# what lets one faint colour read on both: the text stays quiet, the edge does the work.
		var bl:Label=labels['build']
		bl.add_theme_constant_override('outline_size',3)
		bl.add_theme_color_override('font_outline_color',Color('04100c9e'))
	if pending_ending():
		var n:=ends_n()
		if ending_seen!=n:
			ending_seen=n
			ending_ms=Time.get_ticks_msec()
		var el:=Time.get_ticks_msec()-ending_ms
		if el>=ENDING_MS: dismiss_ending()
		else: draw_ending(el)

# 08 council markers: only places the ant has stood near; caravans only when seen this session in range.
func draw_council(anchor:Vector2,unit:float) -> void:
	var c:Dictionary=s.atlas.council
	var seen:int=int(c.seen)
	if seen&2!=0:
		draw_circle(anchor+A.Council.SPRING*unit,6,Color('f0b53c'))
		draw_arc(anchor+A.Council.SPRING*unit,8,0,TAU,16,Color('ffe9a8'),1.5,true)
	if seen&4!=0: draw_circle(anchor+A.Council.STONE*unit,5,{'feud':Color('e04b3a'),'split':Color('f6d27a'),'mended':JADE}.get(c.observed,CREAM))
	if seen&8!=0:
		var path:Array[Vector2]=A.Council.RIDGE
		for i in range(1,path.size()):
			draw_line(anchor+path[i-1]*unit,anchor+path[i]*unit,JADE if c.ridge>=2 else Color('7d8a6e'),2.0 if c.route=='ridge' else 1.0,true)
	if seen&1!=0 and seen&2!=0:
		var open:Array[Vector2]=A.Council.OPEN
		for i in range(1,open.size()):
			draw_line(anchor+open[i-1]*unit,anchor+open[i]*unit,GOLD,2.0 if c.route=='open' else 1.0,true)
	var e:Dictionary=c.envoy
	if s.known.has('ev_fold'):
		var fold:Vector2=anchor+A.Council.Envoy.FOLD*unit
		draw_arc(fold,6,0,TAU,18,Color('b0edca'),2.0,true)
		if e.choice=='cistern': draw_circle(fold,3,Color('65cfe4'))
		if e.phase in ['lead','stone']: draw_dashed_line(fold,anchor+A.Council.STONE*unit,CREAM,1.5,4.0)
	if not A.Council.here(s): return
	var messenger:=A.Council.Envoy.location(e)
	if e.phase not in ['home','done'] and s.at(messenger,12.0): draw_circle(anchor+messenger*unit,3.5,CREAM)
	if s.at(A.Council.pos(c,'black'),12.0): draw_circle(anchor+A.Council.pos(c,'black')*unit,4,Color('2b2622'))
	if c.red.leg!='off' and s.at(A.Council.pos(c,'red'),12.0): draw_circle(anchor+A.Council.pos(c,'red')*unit,4,Color('d55342'))
