extends SceneTree
## A lost ant can be raised again, and nothing said so. Measured, three lost ants cost about six minutes and
## six rations at the queen, so the nest names it while it is true and goes quiet the moment the colony is
## whole - the same rule as every other line: say the state the game is actually in.
const Words=preload('res://content/Words.gd')
const W=preload('res://src/World.gd')
var failed:=0
var passed:=0
func check(value:bool,test:String) -> void:
	if value:
		passed+=1
		print('PASS | ',test)
	else:
		failed+=1
		print('FAIL | ',test)
## The line is a held line: "what changed" takes it for a few seconds and the hold keeps a sentence for
## fourteen. Settle it the way the game does, by letting time pass, so the check reads the state and not
## whatever was speaking a frame earlier.
func settle(main, s) -> String:
	var key:=''
	for i in 5:
		s.changed=''
		s.seconds+=30.0
		key=String(main.ui.guidance_key())
	return key

func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	main.command('slot0')
	for i in 12: await process_frame
	var s = main.s
	# In the nest, past the opening: the first-minute lines own the line until they are done, and a
	# colony that has founded itself is exactly when losing ants starts to matter.
	s.inside=true
	s.deep=false
	for k in ['d_shaft','od_done','od_queen_done']:
		if not s.known.has(k): s.known.append(k)
	s.trips=maxi(int(s.trips),3)
	check(settle(main,s)!='od_short_ants','A1 a whole colony is not told it is short')
	var ten:int=s.workers.size()
	for i in 3: s.workers.remove_at(s.workers.size()-1)
	s.atlas.nursery['lost']=int(s.atlas.nursery.get('lost',0))+3
	check(settle(main,s)=='od_short_ants','B1 three ants short and the nest says so')
	check(s.workers.size()<int(W.A.Nursery.FOUNDERS),'B2 the colony is short by ants, which the queen can raise')
	# And it stops the moment the colony is whole again.
	# A worker is a full record, not just a position: the scene reads its delay and goal every frame, and a
	# half-built one raises an engine error that the CI treats as a failed test.
	while s.workers.size()<ten:
		var id:int=900+s.workers.size()
		s.workers.append({'id':id,'at':s.p,'load':false,'goal':0,'delay':0.0,'informed':false,'side':id%2,'via':false})
	s.atlas.nursery['lost']=0
	check(settle(main,s)!='od_short_ants','C1 a raised colony is not told it is short')
	for k in ['od_short_ants']:
		var pair:Array=Words.TXT.get(k,[])
		check(pair.size()==2 and String(pair[0]).length()>0 and String(pair[1]).length()>0,'D1 %s is said in both languages' % k)
	print('RESULT passed=%d failed=%d' % [passed,failed])
	quit(1 if failed>0 else 0)
