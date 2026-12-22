extends SceneTree
# Bug: "gates/portals sometimes get stuck". Every gate of every zone must offer its own key
# whatever the ant carries and wherever the lake frog sits, arrivals must land outside every
# trigger with the ant free to move, the way back must work, a double press must not bounce
# the ant through two gates, and a save written right after a transition (before the next
# tick) must load into a state whose gates still work.
# Run: godot --headless --path . --script res://tests/gates.gd
const W=preload('res://src/World.gd')
const A=preload('res://src/Atlas.gd')
const L=preload('res://src/Lagoon.gd')
const Store=preload('res://src/Save.gd')
var passed:=0
var failed:=0

func check(ok:bool,name:String)->void:
	if ok: passed+=1
	else: failed+=1
	print(('PASS' if ok else 'FAIL')+' | '+name)

func at_gate(gz:int,q:Vector2)->W:
	var s:=W.new()
	s.inside=false
	s.overcast=0
	if gz==4: s.deep=true
	elif gz!=1: s.zone=gz
	s.p=q
	return s

func run(s:W,t:float,input:Vector2=Vector2.ZERO)->void:
	for _i in roundi(t*60.0): s.tick(1.0/60.0,input,false)

func origin_back(gz:int,dz:int)->Array:
	# The gate in the destination that leads back where the ant came from.
	for h:Array in A.GATES.get(dz,[]):
		if h[2]==gz or (gz==1 and h[2]==3): return h
	return []

func _initialize()->void:
	# 1. The reported trap: carrying a seed past the street drain while the frog perches nearby.
	var s:=at_gate(1,A.DRAIN)
	s.cargo='seed'
	s.lake.frog=L.PERCH[2]
	check(s.action()=='to_street','street drain gate wins over the frog decoy (was "decoy")')
	s.interact()
	check(s.zone==6 and s.cargo=='seed','pressing it takes the ant and the seed to the street')
	# 2. Every gate, every cargo, every frog perch, centre and 1.5 m around.
	var masked:Array=[]
	for gz:int in A.GATES:
		for g:Array in A.GATES[gz]:
			for cargo:String in ['','crumb','seed','fungus','pearl','sugar']:
				for perch:Vector2 in L.PERCH:
					for k in 9:
						var off:=Vector2.ZERO if k==8 else Vector2.RIGHT.rotated(k*PI/4.0)*1.5
						var t:=at_gate(gz,g[1]+off)
						t.cargo=cargo
						t.lake.frog=perch
						var key:=t.action()
						if key!=g[0]: masked.append('%d %s cargo=%s frog=%s -> %s'%[gz,g[0],cargo,perch,key])
	check(masked.is_empty(),'no activity hides a gate (%d cases)%s'%[masked.size(),'' if masked.is_empty() else ': '+str(masked.slice(0,3))])
	# 3. Arrival, freedom to move, the way back, double press, save right after the jump.
	for gz:int in A.GATES:
		for g:Array in A.GATES[gz]:
			var tag:='%d %s'%[gz,g[0]]
			s=at_gate(gz,g[1])
			s.interact()
			var dz:=A.gate_zone(s)
			check(dz==(1 if g[2]==3 else g[2]),tag+': lands in its zone')
			check(A.gate(s).is_empty() and not s.action().begins_with('to_'),tag+': arrival is outside every trigger')
			var before:=s.snapshot()
			s.interact()
			check(A.gate_zone(s)==dz and s.p==before.p,tag+': a second press in the same frame does not bounce the ant on')
			s.restore(before)
			var moved:=0
			for k in 8:
				var t:=W.new()
				t.restore(before)
				run(t,0.5,Vector2.RIGHT.rotated(k*PI/4.0))
				if t.p.distance_to(before.p)>0.3: moved+=1
			check(moved>=6,tag+': free to walk away (%d/8 directions)'%moved)
			# Save before the next tick, as if the phone was locked right after the press.
			var f:=Store.new(88)
			f.base='user://gates_test_%d_'%Time.get_ticks_usec()
			check(f.commit(s),tag+': save right after the jump')
			var loaded:=W.new()
			var data:=Store.new(88)
			data.base=f.base
			var obj:=data.load_best()
			loaded.restore(obj)
			check(not obj.is_empty() and A.gate_zone(loaded)==dz and loaded.p==s.p,tag+': that save loads in the new zone')
			for k in ['0','1','0.tmp','1.tmp']: DirAccess.remove_absolute(ProjectSettings.globalize_path(f.base+k))
			var back:=origin_back(gz,dz)
			var used:=false
			if not back.is_empty():
				for i in 900:
					var d:=loaded.p.direction_to(back[1]) if loaded.p.distance_to(back[1])>0.3 else Vector2.ZERO
					loaded.tick(1.0/60.0,d)
					if loaded.action()==back[0]:
						loaded.interact()
						used=A.gate_zone(loaded)==gz or (gz==1 and A.gate_zone(loaded)==1)
						break
			check(used,tag+': walking back to '+(back[0] if back.size() else '?')+' and pressing returns')
	# 4. A save taken while standing on a gate loads with the gate ready (nothing latched).
	s=at_gate(5,A.LEFT)
	var snap:=s.snapshot()
	var copy:=W.new()
	copy.restore(snap)
	check(copy.action()=='to_house','restored on a gate: the gate is offered at once')
	print('TOTAL %d passed, %d failed'%[passed,failed])
	quit(1 if failed>0 else 0)
