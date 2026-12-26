extends RefCounted
# 07C. The old stem beside STEM: a single bark tube from the garden floor, up the stem,
# under the high branch and down an aerial root. Position is arc length t plus an angle
# around the bark; frames are parallel-transported so the normal turns smoothly from up,
# to the stem face, to straight down under the branch and back to up on the far ground.
# While gripping, the rest of the world runs through World.advance_absent, as if away.
const NODES:Array[Vector3]=[Vector3(-12.3,-.22,9.2),Vector3(-12.3,-.05,10.6),Vector3(-12.3,.9,11.9),Vector3(-12.3,2.8,12.45),Vector3(-12.25,4.9,12.35),Vector3(-12.05,6.35,11.2),Vector3(-11.0,6.9,8.0),Vector3(-9.2,6.8,3.0),Vector3(-7.3,6.45,-1.4),Vector3(-6.2,5.7,-3.3),Vector3(-5.85,3.9,-3.9),Vector3(-5.75,1.6,-4.05),Vector3(-5.72,.15,-4.9),Vector3(-5.7,-.22,-6.6)]
const RADII:Array[float]=[.3,.42,.7,.88,.86,.8,.74,.68,.62,.56,.46,.42,.38,.3]
const START:=Vector2(-12.3,8.85)
const FINISH:=Vector2(-5.7,-6.95)
const SUB:=12
const SPEED:=2.3
const TURN:=1.9
const END_ZONE:=.9
const TXT:={
	'rc_base':['جذر قديم يصعد إلى غصن عالٍ فوق الحديقة. اضغط «تسلّق».','An old stem rises to a high branch over the garden. Tap Climb.'],
	'rc_climb':['تسلّق','Climb'],'rc_leave':['أفلِت بأمان','Let go'],'rc_off':['انزل للأرض','Step off'],
	'rc_up':['أمسكت باللحاء. أعلى العصا يتابع الطريق، والأسفل يرجع، والجانبان يلفّان حول الساق.','Gripping the bark. Stick up follows the route, down goes back, sideways circles.'],
	'rc_under':['تمشي معلّقًا تحت الغصن. الأرجل الست مثبتة.','Hanging under the branch. All six feet hold.'],
	'rc_vista':['من أعلى الغصن ترى الحديقة كلها والشبكة تحتك.','From the top of the branch the whole garden and the web lie below.'],
	'rc_route':['عبرت الطريق العلوي فوق الشبكة ونزلت من الجذر المعلّق.','You crossed the upper road above the web and came down the hanging root.'],
	'rc_fall':['أفلتّ وهبطت بأمان مع حمولتك.','You let go and landed safely with your load.'],
	'rc_h_base':['طريق علوي آمن عبر الغصن، أو طريق أرضي أقصر قرب الشبكة.','Safe upper road over the branch, or the shorter ground road past the web.'],
	'rc_h_climb':['أعلى للتقدّم، أسفل للرجوع، جانبًا للالتفاف. «أفلِت» يهبطك بأمان.','Up advances, down returns, sideways circles. Let go drops you safely.'],
	'rc_h_under':['تحت الغصن: تابع للأمام نحو الجذر المعلّق.','Under the branch: keep going toward the hanging root.']}

static var _c:Array[Vector3]=[]
static var _t:Array[Vector3]=[]
static var _n:Array[Vector3]=[]
static var _r:Array[float]=[]
static var _s:Array[float]=[]

static func make()->Dictionary:
	return {'on':false,'t':0.0,'side':0.0,'dir':1,'map':1,'yaw':0.0,'from':0,'trips':0,'falls':0,'drop_h':0.0,'drop_at':-100.0}

static func _build()->void:
	if not _c.is_empty(): return
	var n:=NODES.size()
	for i in n-1:
		for k in SUB:
			var u:=float(k)/SUB
			var a:Vector3=NODES[maxi(i-1,0)]
			var b:Vector3=NODES[i]
			var c:Vector3=NODES[i+1]
			var d:Vector3=NODES[mini(i+2,n-1)]
			_c.append(.5*((2.0*b)+(-a+c)*u+(2.0*a-5.0*b+4.0*c-d)*u*u+(-a+3.0*b-3.0*c+d)*u*u*u))
			_r.append(lerpf(RADII[i],RADII[i+1],smoothstep(0.0,1.0,u)))
	_c.append(NODES[n-1])
	_r.append(RADII[n-1])
	_s.append(0.0)
	for i in range(1,_c.size()): _s.append(_s[i-1]+_c[i].distance_to(_c[i-1]))
	for i in _c.size():
		var t:Vector3=(_c[mini(i+1,_c.size()-1)]-_c[maxi(i-1,0)]).normalized()
		_t.append(t)
	var nn:Vector3=(Vector3.UP-_t[0]*_t[0].dot(Vector3.UP)).normalized()
	_n.append(nn)
	for i in range(1,_c.size()):
		var axis:=_t[i-1].cross(_t[i])
		if axis.length()>1e-6: nn=nn.rotated(axis.normalized(),_t[i-1].signed_angle_to(_t[i],axis.normalized()))
		nn=(nn-_t[i]*_t[i].dot(nn)).normalized()
		_n.append(nn)

static func length()->float:
	_build()
	return _s.back()

static func samples()->Dictionary:
	_build()
	return {'c':_c,'t':_t,'n':_n,'r':_r,'s':_s}

static func frame(t:float)->Dictionary:
	_build()
	t=clampf(t,0.0,_s.back())
	var lo:=0
	var hi:=_s.size()-1
	while hi-lo>1:
		var mid:=(lo+hi)/2
		if _s[mid]<=t: lo=mid
		else: hi=mid
	var f:=0.0 if _s[hi]==_s[lo] else (t-_s[lo])/(_s[hi]-_s[lo])
	var tan:Vector3=_t[lo].lerp(_t[hi],f).normalized()
	var nor:Vector3=_n[lo].lerp(_n[hi],f)
	nor=(nor-tan*tan.dot(nor)).normalized()
	return {'c':_c[lo].lerp(_c[hi],f),'tan':tan,'n':nor,'b':tan.cross(nor),'r':lerpf(_r[lo],_r[hi],f)}

# Bark ridges: the renderer and the feet use the same radius, so contact is exact.
static func radius(t:float,side:float)->float:
	return ridge(frame(t).r,t,side)

static func ridge(r:float,t:float,side:float)->float:
	var swell:float=.052*sin(1.7*t+.24*sin(side))+.024*sin(.73*t+1.9+.18*cos(side))+.012*sin(.41*t-2.3+.12*sin(2.0*side+.4))
	return r*(1.0+swell+.045*sin(7.0*side+.9*t)+.025*sin(3.0*side-2.1*t))

static func surface(t:float,side:float)->Dictionary:
	var f:=frame(t)
	var dir:Vector3=f.n*cos(side)+f.b*sin(side)
	return {'pos':f.c+dir*ridge(f.r,t,side),'n':dir,'tan':f.tan}

# Transform at the feet: origin on the bark, +Y the surface normal, -Z the walking direction.
static func pose(s:Variant)->Transform3D:
	var c:Dictionary=s.atlas.climb
	var q:=surface(c.t,c.side)
	var up:Vector3=q.n
	var fwd:Vector3=(q.tan*float(c.dir)-up*up.dot(q.tan*float(c.dir))).normalized()
	var z:=-fwd
	return Transform3D(Basis(up.cross(z),up,z),q.pos)

static func limit(t:float)->float:
	return PI*smoothstep(.8,2.8,minf(t,length()-t))

static func on(s:Variant)->bool:
	return s.atlas.has('climb') and bool(s.atlas.climb.get('on',false))

static func here(s:Variant)->bool:
	return s.zone==0 and not s.inside and not s.deep and not s.lake.riding and not s.atlas.sea.active and not s.atlas.sea.swim

# Screen-space joystick to the world input World.tick expects (Main rotates by -yaw).
static func stick(s:Variant,local:Vector2)->Vector2:
	return local.rotated(-float(s.atlas.climb.yaw))

static func action(s:Variant)->String:
	if on(s):
		var t:float=s.atlas.climb.t
		return 'rc_off' if t<END_ZONE or t>length()-END_ZONE else 'rc_leave'
	if not here(s): return ''
	if s.at(START,1.6) or s.at(FINISH,1.6): return 'rc_climb'
	return ''

static func act(s:Variant,k:String)->void:
	if k!=action(s): return
	var c:Dictionary=s.atlas.climb
	match k:
		'rc_climb':
			var far:bool=s.p.distance_to(FINISH)<s.p.distance_to(START)
			c.on=true
			c.from=1 if far else 0
			c.t=length() if far else 0.0
			c.side=0.0
			c.dir=-1 if far else 1
			c.map=1
			c.yaw=heading_yaw(s)
			s.velocity=Vector2.ZERO
			s.sense=false
			s.fact('rc_up')
			s.say('rc_up','pop')
			place(s)
		'rc_off': dismount(s,1 if c.t>length()*.5 else 0)
		'rc_leave': release(s)
	s.dirty=true

static func heading(s:Variant)->Vector3:
	var c:Dictionary=s.atlas.climb
	var f:=frame(c.t)
	var h:Vector3=f.tan*(-1.0 if int(c.from)==1 else 1.0)
	h.y=0
	if h.length()<.35:
		h=-surface(c.t,c.side).n
		h.y=0
	return h.normalized() if h.length()>.01 else Vector3.FORWARD

static func heading_yaw(s:Variant)->float:
	var h:=heading(s)
	return atan2(-h.x,-h.z)

static func place(s:Variant)->void:
	var x:=pose(s)
	s.p=Vector2(x.origin.x,x.origin.z)
	var f:=Vector2(-x.basis.z.x,-x.basis.z.z)
	if f.length()>.15: s.face=f.normalized()

static func move(s:Variant,dt:float,input:Vector2)->void:
	var c:Dictionary=s.atlas.climb
	var local:=input.rotated(float(c.yaw)).limit_length()
	var yaw:float=c.yaw
	var right:=Vector3(cos(yaw),0,-sin(yaw))
	var q:=surface(c.t,c.side)
	# Stick up always follows the route away from the end the climb began at; the camera looks the same way.
	var along:float=-local.y*(1.0 if int(c.from)==0 else -1.0)
	# The sideways sense is picked when the thumb starts a sideways push and held, so a long push circles the bark.
	var spin:float=q.tan.cross(q.n).dot(right)
	if absf(local.x)<.2 and absf(spin)>.3: c.map=1 if spin>0 else -1
	var around:float=local.x*float(c.map)
	var pace:float=SPEED*(.72 if s.cargo!='' else 1.0)*(.74 if s.rain() else 1.0)
	var r:float=frame(c.t).r
	s.velocity=Vector2.ZERO
	if absf(along)>.05: c.dir=1 if along>0 else -1
	var total:=length()
	var t:float=c.t+along*pace*dt
	if t<=0.0 and along<0 and c.t<=.001:
		dismount(s,0)
		return
	if t>=total and along>0 and c.t>=total-.001:
		dismount(s,1)
		return
	c.t=clampf(t,0.0,total)
	var side:float=c.side+around*TURN*dt*.85/maxf(r,.3)
	var lim:=limit(c.t)
	if lim>=PI-.001: side=wrapf(side,-PI,PI)
	else: side=clampf(side,-lim,lim)
	c.side=side
	c.yaw=lerp_angle(yaw,heading_yaw(s),1.0-exp(-dt*2.6))
	place(s)
	var n:Vector3=surface(c.t,c.side).n
	if n.y< -.8 and c.t>6.0: s.fact('rc_under')
	if n.y>.75 and c.t>6.0 and c.t<total-6.0: s.fact('rc_vista')

static func dismount(s:Variant,end:int)->void:
	var c:Dictionary=s.atlas.climb
	var done:bool=end!=int(c.from)
	c.on=false
	c.t=0.0 if end==0 else length()
	c.side=0.0
	s.p=START if end==0 else FINISH
	s.face=(START-Vector2(NODES[1].x,NODES[1].z)).normalized() if end==0 else (FINISH-Vector2(NODES[12].x,NODES[12].z)).normalized()
	s.velocity=Vector2.ZERO
	if done:
		c.trips=int(c.trips)+1
		s.fact('rc_route')
		s.say('rc_route','chime')
	s.dirty=true

# Safe detach: straight down to the nearest walkable garden ground, cargo kept, no damage.
static func release(s:Variant)->void:
	var c:Dictionary=s.atlas.climb
	var x:=pose(s)
	var q:=Vector2(x.origin.x,x.origin.z)
	var off:=q.x+9.0
	if q.y<10.0 and q.y> -19.0 and absf(off)<2.7:
		q.x=-9.0+signf(off+.0001)*(1.2 if absf(off)<1.95 else 2.75)
	q=q.clamp(Vector2(-35,-29),Vector2(35,29))
	c.on=false
	c.drop_h=x.origin.y
	c.drop_at=float(s.seconds)
	c.falls=int(c.falls)+1
	c.side=0.0
	s.p=q
	s.velocity=Vector2.ZERO
	s.fact('rc_fall')
	s.say('rc_fall','pop')
	s.dirty=true

static func hint(s:Variant)->String:
	if on(s):
		return 'rc_h_under' if surface(s.atlas.climb.t,s.atlas.climb.side).n.y< -.6 else 'rc_h_climb'
	if here(s) and (s.at(START,4.0) or s.at(FINISH,4.0)): return 'rc_h_base'
	return ''

static func step(s:Variant)->void:
	if not on(s) and here(s) and s.at(START,3.0): s.fact('rc_base')

static func valid(data:Dictionary)->bool:
	var a:Variant=data.get('atlas')
	if not a is Dictionary: return false
	if not a.has('climb'): a.climb=make()
	var c:Variant=a.climb
	if not c is Dictionary: return false
	for k in make():
		if not c.has(k) or typeof(c[k])!=typeof(make()[k]): return false
	for k in ['t','side','yaw','drop_h','drop_at']:
		if not is_finite(c[k]): return false
	if c.t<0.0 or c.t>length() or absf(c.side)>PI+.001: return false
	if c.dir not in [-1,1] or c.map not in [-1,1] or c.from not in [0,1] or c.trips<0 or c.falls<0: return false
	if c.on:
		if data.get('zone',0)!=0 or data.get('deep',false) or data.get('inside',false): return false
		if data.lake.get('riding',false) or a.sea.get('active',false) or a.sea.get('swim',false): return false
	return true

# After restore: invalid or impossible grips are released at the start; a valid grip re-derives p.
static func repair(s:Variant)->void:
	if not s.atlas.get('climb') is Dictionary: s.atlas.climb=make()
	var c:Dictionary=s.atlas.climb
	var probe:={'atlas':s.atlas,'zone':s.zone,'deep':s.deep,'inside':s.inside,'lake':s.lake}
	if not valid(probe):
		s.atlas.climb=make()
		return
	if c.on: place(s)

# A long absence shelters the ant at home (Away.shelter); she is no longer on the bark.
static func settle(s:Variant)->void:
	if not on(s): return
	var x:=pose(s)
	if s.p.distance_to(Vector2(x.origin.x,x.origin.z))>.01:
		s.atlas.climb.on=false
		s.atlas.climb.side=0.0
