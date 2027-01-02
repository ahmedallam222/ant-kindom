extends SceneTree
## The surface larder holds 24 rations and empties in about five minutes. When it is empty the line must name
## the next thing that actually works, not keep asking for food that is not there and not hand the line to the
## story and leave it there.
const Words=preload('res://content/Words.gd')
var failed:=0
var passed:=0
func check(value:bool,test:String) -> void:
	if value:
		passed+=1
		print('PASS | ',test)
	else:
		failed+=1
		print('FAIL | ',test)

func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	main.command('slot0')
	for i in 12: await process_frame
	var s = main.s
	# Past the opening, standing on the surface.
	s.inside=false
	s.deep=false
	s.zone=0
	s.trips=3
	for k in ['od_done','od_queen_done','d_shaft']: s.known.append(k)
	s.changed=''
	s.changed_until=0.0

	# ---- food still on the map: the line is not about the farm --------------------------------------
	s.remaining=12
	var with_food:String=main.ui.guidance_key()
	check(with_food!='od_farm' and with_food!='od_trip','A1 with food on the map the line does not talk about the larder')

	# ---- the larder is empty and there is no farm --------------------------------------------------
	s.remaining=0
	s.colony_rooms['fungus']=0
	s.colony_rooms['aphid']=0
	check(main.ui.guidance_key()=='od_farm','B1 an empty larder with no farm names the farm')
	check(main.ui.text('od_farm')!='od_farm','B2 the farm line has words')

	# ---- a farm already built: the next thing that works is a trip ---------------------------------
	s.colony_rooms['fungus']=1
	check(main.ui.guidance_key()=='od_trip','C1 with a farm standing the empty larder names a trip')

	# ---- break-even names the upgrade, surplus names the trip ---------------------------------------
	s.colony_rooms['fungus']=1
	s.stocks=0
	check(main.ui.guidance_key()=='od_farm_up','C3 a level 1 farm with an empty pantry names the upgrade')
	s.stocks=6
	check(main.ui.guidance_key()=='od_trip','C4 a surplus names the trip')
	s.colony_rooms['fungus']=2
	s.stocks=0
	check(main.ui.guidance_key()=='od_trip','C5 a level 2 farm needs no upgrade even with an empty pantry')

	# ---- the aphid room counts as a farm too -------------------------------------------------------
	s.colony_rooms['fungus']=0
	s.colony_rooms['aphid']=1
	s.stocks=6
	check(main.ui.guidance_key()=='od_trip','C2 an aphid room counts as food that comes back')

	# ---- indoors is not the surface ---------------------------------------------------------------
	s.colony_rooms['aphid']=0
	s.inside=true
	var inside:String=main.ui.guidance_key()
	check(inside!='od_farm' and inside!='od_trip','D1 indoors the larder line does not claim the surface is empty')
	s.inside=false

	# ---- both lines exist in both languages ---------------------------------------------------------
	for k in ['od_farm','od_trip','od_farm_up']:
		var pair:Array=Words.TXT.get(k,[])
		check(pair.size()==2 and String(pair[0]).length()>0 and String(pair[1]).length()>0,'E1 %s is said in both languages' % k)

	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
