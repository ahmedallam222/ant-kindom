extends SceneTree
const World=preload('res://src/World.gd')
const Council=preload('res://src/Council.gd')
const Envoy=preload('res://src/Envoy.gd')

var checks:=0

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		push_error('FAIL: '+msg)
		quit(1)

func fresh()->Object:
	var s=World.new()
	s.zone=0
	s.inside=false
	s.deep=false
	return s

func _init()->void:
	call_deferred('_run')

func _run()->void:
	var s=fresh()
	var c:Dictionary=s.atlas.council
	var e:Dictionary=c.envoy

	# 1. Filling the leaf away from red nest without envoy returning does NOT update leaf_known or send red caravan to leaf.
	e.choice='cistern'
	e.phase='back'
	e.u=Envoy.first()*0.5
	e.full=true
	e.rain_id=0
	c.leaf_known=false
	c.leaf_report_at=-1.0
	Council.depart(c,'red',false)
	check(c.leaf_known==false,'leaf_known stays false before envoy returns')
	check(c.red.route=='open','red caravan takes open route before envoy returns')
	check(Council.valid(c),'valid before envoy return')

	# 2. After envoy returns, leaf_known and leaf_report_at update.
	s.seconds=42.5
	e.u=0.05
	Envoy.step(s,c,1.0,false)
	check(e.phase=='done','envoy finished returning home')
	check(c.leaf_known==true,'leaf_known updated to true when envoy returned full')
	check(is_equal_approx(c.leaf_report_at,42.5),'leaf_report_at recorded s.seconds')
	check(Council.valid(c),'valid after envoy return')

	# 3. Emptying the leaf after report still sends red caravan on stale intel,
	#    which then discovers empty bowl and corrects leaf_known to false.
	e.full=false
	Council.depart(c,'red',false)
	check(c.red.route=='leaf','red caravan departs to leaf on stale intel')
	check(Council.valid(c),'outbound leaf caravan with empty live leaf is valid')
	c.red.leg='draw'
	c.red.t=0.0
	c.red.u=Council.length(Council.way('red','leaf'))
	check(Council.valid(c),'drawing leaf caravan with empty live leaf is valid')
	var dry_before:int=c.ledger.red.dry
	Council.collect(c,'red')
	check(c.leaf_known==false,'leaf_known cleared on discovering empty bowl')
	check(c.red.load==0,'red caravan carries no load from empty bowl')
	check(c.red.leg=='back','red caravan turns back after empty bowl')
	check(c.ledger.red.dry==dry_before+1,'red dry counter increments')
	check(c.thirsty==true,'red thirsty set true on empty bowl')
	check(Council.valid(c),'returning empty leaf caravan is valid')

	# 4. standing clamps at -3 on raid and Council.valid() passes.
	c.terms='split'
	c.sap=2
	c.standing=-2
	c.arm=1.0
	s.cargo=''
	s.p=Council.NORTH
	Council.act(s,'cv_seize_confirm')
	check(c.standing==-3,'standing clamped to -3 on raid')
	check(Council.valid(c),'Council.valid() passes after raid from standing -2')

	# 5. influence shifts toward red/black appropriately and stays within [-1.0, 1.0].
	c.influence=0.0
	c.black.load=1
	Council.deliver(c,'black')
	check(c.influence>0.0,'black delivery shifts influence positive')
	c.red.load=1
	Council.deliver(c,'red')
	check(is_equal_approx(c.influence,0.0),'red delivery shifts influence back negative')
	c.influence=0.98
	c.black.load=1
	Council.deliver(c,'black')
	check(is_equal_approx(c.influence,1.0),'influence clamped at 1.0')
	c.influence=-0.98
	c.red.load=1
	Council.deliver(c,'red')
	check(is_equal_approx(c.influence,-1.0),'influence clamped at -1.0')
	check(Council.valid(c),'Council.valid() passes after influence updates')

	print('border_intel OK (%d checks)' % checks)
	quit(0)
