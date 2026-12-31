extends RefCounted
# Offline simulation for Ant Kingdom 0.3. Entry: Away.resume(s, now). No class_name.
# Design: all time is integer sim units (360/world s). Steps sit on a grid fixed by the position inside the
# absence episode (0.25 s to 60 s, 2 s to 1 h, 8 s after), never by slice length, so one absence and any
# partition of it run the identical steps. Seconds are always sec0+units/360.0 (one division, no drift).
const L=preload('res://src/Lagoon.gd')
const FINE:=90
const MID:=720
const HOME:=Vector2(0,18)
const COARSE:=2880
const T_FINE:=21600     # 60 world s
const T_MID:=1296000    # 1 world hour

static func next_edge(u:int) -> int:
	if u<T_FINE: return u-u%FINE+FINE
	if u<T_MID: return u-(u-T_FINE)%MID+MID
	return u-(u-T_MID)%COARSE+COARSE

static func fresh(s:Variant) -> Dictionary:
	var t:float=float(s.seconds)
	return {'sec0':t,'units':0,'sim':0,'stock0':int(s.stocks),'end':t,'report':{'seconds':0.0,'sugar':0,'start':t,'end':t}}

static func step(s:Variant, dt:float, native:bool) -> void:
	if native:
		s.advance_absent(dt)
		return
	var old:bool=s.inside
	s.inside=true
	s.wildlife(dt)
	s.inside=old
	s.colony(dt)
	L.step(s,dt,true)
	if s.has_method('underground_idle'): s.underground_idle(dt)
	if s.has_method('atlas_idle'): s.atlas_idle(dt)

static func shelter(s:Variant) -> void:
	var l:Dictionary=s.lake
	if l.riding:
		l.boat=l.target
		l.riding=false
		l.pilots=int(l.pilots)+1
		s.p=l.boat
	s.velocity=Vector2.ZERO
	s.injury=0.0
	s.hunt=0.0
	if bool(s.inside) or bool(s.get('deep')): return
	var zone:Variant=s.get('zone')
	if zone!=null and int(zone)!=0 and s.has_method('room_safe'):
		# Rooms have their own coordinates: wake at the room's safe spot with a short grace, cargo untouched.
		s.p=s.room_safe()
		s.injury=2.0
		return
	if s.atlas.sea.active or s.atlas.sea.swim or s.p.x< -35.5: return
	s.p=L.COVER if s.p.x>33 else HOME

static func resume(s:Variant, now:int) -> void:
	if int(s.clock_base)==0:
		s.clock_base=now
		s.accounted=now
		return
	if now<int(s.accounted):
		s.say('clock')
		return
	var base:int=s.clock_base
	var du:int=int(s.away_units(now-base))-int(s.away_units(int(s.accounted)-base))
	s.accounted=now
	if du<=0: return
	if now-base>366*86400:
		s.clock_base=now
		s.away={}
		s.say('clock')
		return
	var a:Dictionary=s.away
	if not a.has('sim') or absf(float(a.end)-float(s.seconds))>0.0005: a=fresh(s)
	var sec0:float=a.sec0
	var tot:int=int(a.units)+du
	var sim:int=int(a.sim)
	var hp0:float=s.hp
	var known0:Array=(s.known as Array).duplicate()
	var trust0:int=int(s.bond.trust)
	var rescuer0:String=s.rescuer
	var stock_before:int=s.stocks
	var native:bool=s.has_method('advance_absent')
	while true:
		var e:int=next_edge(sim)
		if e>tot: break
		s.seconds=sec0+float(e)/360.0
		step(s,float(e-sim)/360.0,native)
		s.hp=hp0
		sim=e
	s.seconds=sec0+float(tot)/360.0
	s.hp=hp0
	s.known=known0
	s.bond.trust=trust0
	if s.rescuer!=rescuer0 and s.rescuer=='player':
		s.rescuer=rescuer0
		s.nova='injured'
		s.bond.memory=s.bond.memory.filter(func(row:Array)->bool:return row[0]!='saved')
	a.units=tot
	a.sim=sim
	a.end=s.seconds
	# The recap names the causes, not just the net: "the pantry fell by 63" tells the player nothing
	# about what to do next, while "the thief came twice and took 6, the colony ate 54, and it stood
	# empty for 6 minutes" tells them to fill the pantry before leaving.
	var thief_taken := int(a.get('thief_taken', 0))
	var eaten := maxi(0, int(a.stock0) - int(s.stocks) - thief_taken)
	a.report={'seconds':float(tot)/360.0,'sugar':int(s.stocks)-int(a.stock0),'start':sec0,'end':s.seconds,
		'thief_taken':thief_taken,'thief_visits':int(a.get('thief_visits', 0)),
		'eaten':eaten,'empty':float(a.get('empty', 0.0))}
	s.away=a
	if tot>=T_FINE:
		shelter(s)
		s.say('gained' if stock_before<int(s.stocks) else 'quiet')

# Call on actual active play, together with clock_base=accounted=now. Drops the episode and its recap.
static func end_episode(s:Variant) -> void:
	s.away={}

# Recap for the HUD, empty unless the absence lasted more than 60 simulated seconds.
static func report(s:Variant) -> Dictionary:
	var r:Dictionary=(s.away as Dictionary).get('report',{})
	return r.duplicate() if float(r.get('seconds',0.0))>60.0 else {}
