extends SceneTree
const Hunger=preload('res://src/Hunger.gd')
const Rooms=preload('res://src/ColonyRooms.gd')

func _st(n:int, zone:int=0) -> Dictionary:
	var w:=[]
	for i in n: w.append({})
	return {'workers':w,'zone':zone,'deep':(zone==4),'atlas':{'sea':{'active':false}}}

func _eat(n:int) -> float:
	return 60.0 / Hunger.seconds_per_ration(_st(n))

func _farm(level:int) -> float:
	return float(level) * 60.0 / Rooms.FUNGUS_INTERVAL

func _balance(prod:float) -> float:
	return 3.0 + (prod / 3.0 - 1.0) / Hunger.POP_SHARE

func _initialize() -> void:
	print("== consumption at the surface (rations/min) ==")
	for n in [1,3,5,10,20,40]:
		print("%d workers: %.2f/min   pantry %.1f min   %.1f deliveries/min" % [n,_eat(n),Hunger.seconds_per_ration(_st(n))*12.0/60.0,_eat(n)])
	print("== farm output (rations/min, dry) ==")
	for lv in [1,2,3]:
		print("farm lv%d: %.1f/min   supports %d workers" % [lv,_farm(lv),int(_balance(_farm(lv)))])
	print("== the scenario that showed the problem ==")
	print("10 workers, farm lv1: eat %.2f/min, farm %.1f/min, net %+.2f/min" % [_eat(10),_farm(1),_farm(1)-_eat(10)])
	print("20 workers, farm lv1: eat %.2f/min, farm %.1f/min, net %+.2f/min" % [_eat(20),_farm(1),_farm(1)-_eat(20)])
	print("20 workers, farm lv3: eat %.2f/min, farm %.1f/min, net %+.2f/min" % [_eat(20),_farm(3),_farm(3)-_eat(20)])
	print("== depth ==")
	for n in [10,20]:
		print("%d workers deep: %.2f/min" % [n, 60.0/Hunger.seconds_per_ration(_st(n,4))])
	quit(0)
