extends SceneTree
const W=preload('res://src/World.gd')
const Save=preload('res://src/Save.gd')
var failed:int=0
var passed:int=0
func check(value:bool,test:String) -> void:
	if value:
		passed+=1
		print('PASS | ',test)
	else:
		failed+=1
		print('FAIL | ',test)
func run_for(s:W,t:float,move:Vector2=Vector2.ZERO) -> void:
	for _i in roundi(t*60): s.tick(1.0/60,move)
func nest_crumb(s:W) -> Vector2:
	for it in s.items:
		if String(it.kind)=='crumb' and bool(it.inside) and int(it.get('zone',0))==0:
			return it.at
	return Vector2.ZERO

func _initialize() -> void:
	var s:=W.new()
	s.p=nest_crumb(s)
	s.interact()
	check(s.cargo=='crumb','M0 nest pickup')
	s.p=W.EXIT
	s.interact()
	check(not s.inside and s.cargo=='crumb','M0 cross layer with cargo')
	s.chomp()
	check(s.bite==0,'M0 cargo blocks jaws')
	s.interact()
	check(s.inside and s.cargo=='crumb','M0 same ant and cargo on return')
	s.p=W.STORE
	s.interact()
	check(s.stocks==13 and s.cargo=='','M0 deposit exactly once')
	s=W.new()
	s.inside=false
	s.p=W.STEM
	run_for(s,4.8,Vector2.UP)
	check(W.height(s.p)>3.5 and s.known.has('vista'),'T03 climb root without visiting the spider')
	run_for(s,2.6,Vector2.UP)
	run_for(s,2.3,Vector2.RIGHT)
	run_for(s,0.95,Vector2.DOWN)
	check(s.known.has('found') and not s.known.has('threads'),'T03 reach lid from alternate route')
	for path in ['cut','lure','ignored','preempt']:
		s=W.new()
		s.inside=false
		s.p=W.HOME
		if path!='preempt': run_for(s,10)
		match path:
			'preempt','cut':
				s.p=W.ANCHOR
				s.interact()
			'lure':
				s.p=Vector2(3,4)
				s.interact()
				s.interact()
				run_for(s,2.1)
			'ignored': run_for(s,82)
		check(s.nova=={'cut':'freed','lure':'freed','preempt':'prevented','ignored':'injured'}[path] and s.rescuer==('' if path=='ignored' else 'player'),'T04 '+path+' credit and outcome')
		var clone:=W.new()
		clone.restore(s.snapshot())
		clone.free_scout('player')
		check(clone.rescuer==s.rescuer and clone.nova==s.nova,'T04 '+path+' no repeated credit')
		clone.p=W.CAP
		clone.interact()
		clone.interact()
		check(clone.known.has('mark') and clone.cargo=='sugar','A04 inscription & sugar after '+path)
	s=W.new()
	s.inside=false
	s.p=W.CAP
	run_for(s,18)
	check(s.remaining==12,'T05 no worker takes lid sugar before report')
	s.interact()
	s.interact()
	s.p=W.HOME
	s.interact()
	s.p=W.STORE
	s.interact()
	check(s.trail and s.stocks==13 and s.remaining==11,'T05 one physical delivery unlocks route')
	run_for(s,57)
	var cargo:int=0
	for w:Dictionary in s.workers: cargo+=int(w.load)
	check(s.stocks>13 and s.remaining+cargo+s.stocks==24,'T17 worker deliveries conserve inventory')
	s=W.new()
	s.inside=false
	s.p=W.DRAIN
	s.overcast=1
	var old:=s.depth()
	s.interact()
	check(s.depth()<old and s.water_saved=='player','A02 open drain')
	s=W.new()
	s.overcast=1
	run_for(s,13)
	check(s.water_saved=='nurse','A02 unattended evacuation')
	s=W.new()
	s.inside=false
	s.p=W.COOKIE
	s.interact()
	s.interact()
	check(s.share and s.taken==1 and s.cargo=='crumb','A03 share and pick a piece')
	for t:int in [0,28800,259200,2592000]:
		s=W.new()
		s.resume_at(100)
		s.resume_at(t+100)
		var val:float={0:0.0,28800:5760.0,259200:13440.0,2592000:19920.0}[t]
		check(absf(s.seconds-val)<0.0001 and s.hp==100,'T12 offline seconds '+str(t))
		var state:=s.snapshot()
		s.resume_at(t+100)
		check(s.snapshot()==state,'T12 no duplicate resume '+str(t))
		s.resume_at(50)
		check(s.snapshot()==state,'T14 clock rollback '+str(t))
	s=W.new()
	s.inside=false
	s.p=W.PLUG
	s.interact()
	check(s.known.has('mud') and s.known.has('mark'),'A04 drain at west plug')
	var f:=Save.new(88)
	f.base='user://test_only_'+str(Time.get_ticks_usec())+'_'
	s=W.new()
	s.cargo='seed'
	check(f.commit(s),'T14 first valid revision')
	s.stocks+=1
	check(f.commit(s),'T14 second valid revision')
	var corrupt:=FileAccess.open(f.base+'0',FileAccess.WRITE)
	corrupt.store_8(12)
	corrupt.close()
	var restored:=f.load_best()
	check(f.recovered and restored.get('stocks')==12 and restored.get('cargo')=='seed','T14 valid previous revision recovered')
	for k in ['0','1']: DirAccess.remove_absolute(ProjectSettings.globalize_path(f.base+k))
	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
