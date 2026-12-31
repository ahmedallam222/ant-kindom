extends SceneTree
const Hunger=preload('res://src/Hunger.gd')
func _initialize() -> void:
	var zones:=[0,1,5,4]
	var names:=['surface','house/garden','yard/street','deep']
	print("workers | " + " | ".join(names))
	for n in [1,3,5,10,20,40]:
		var row:=[]
		for z in zones:
			var w:=[]
			for i in n: w.append({})
			var st:={'workers':w,'zone':z,'deep':(z==4),'atlas':{'sea':{'active':false}}}
			var sec:float=Hunger.seconds_per_ration(st)
			var life:float=sec*12.0
			row.append("%.1fs/ration  pantry %.1fmin  %.1f trips/min" % [sec,life/60.0,60.0/sec])
		print("%d | %s" % [n," | ".join(row)])
	quit(0)
