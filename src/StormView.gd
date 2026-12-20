extends Node3D
const F=preload('res://src/StormFall.gd')
var plants:Array[Node3D]=[]
var fruits:Array[Node3D]=[]
var skins:Array[Node3D]=[]
var drops:Array[MeshInstance3D]=[]
var stems:Array[Node3D]=[]
var locs:Array[Node3D]=[]
func build(land:Variant)->void:
	for p in F.SITES:
		var loc:=Node3D.new()
		add_child(loc)
		locs.append(loc)
		loc.position=land.xyz(p)
		var twig:=Node3D.new()
		loc.add_child(twig)
		stems.append(twig)
		var prev:=Vector3(2.4,0,-1.3)
		for j in 9:
			var f:=float(j+1)/9.0
			var end:=Vector3(2.4*cos(f*PI*.5),5.4*sin(f*1.9),-1.3*(1.0-f))
			land.rod(twig,prev,end,.115-.073*f,'577730')
			if j%2==0:
				var leaf:MeshInstance3D=land.orb(twig,end+Vector3(-.4,.05,0),Vector3(1.22,.085,.45),'8fba39')
				leaf.rotation.z=-.38
			prev=end
		var fruit:=Node3D.new()
		loc.add_child(fruit)
		fruits.append(fruit)
		var flesh:MeshInstance3D=land.orb(fruit,Vector3.ZERO,Vector3(1.38,1.25,1.32),'bd2e24')
		flesh.material_override=flesh.material_override.duplicate()
		flesh.material_override.roughness=.34
		for j in 16:
			var a:=j*2.4
			var h:float=(j-7.5)/10.0
			var k:=sqrt(1.0-h*h)
			land.orb(fruit,Vector3(cos(a)*.67*k,.61*h,sin(a)*.64*k),Vector3(.062,.1,.063),'ffbd4f')
		land.rod(fruit,Vector3(0,.55,0),Vector3(.12,.93,0),.05,'67512a')
		var skin:=Node3D.new()
		loc.add_child(skin)
		skins.append(skin)
		land.orb(skin,Vector3(0,.036,0),Vector3(1.45,.05,1.23),'6f3020')
		var plant:=Node3D.new()
		loc.add_child(plant)
		plants.append(plant)
		land.rod(plant,Vector3.ZERO,Vector3(0,1.04,0),.082,'4d881e')
		for j in 7:
			var a:=TAU*j/7.0
			var dir:=Vector3(cos(a),0,sin(a))
			var petal:MeshInstance3D=land.orb(plant,dir*.45+Vector3.UP*1.12,Vector3(1.3,.14,.61),'77b839' if j%2==0 else '4f9e38')
			petal.rotation=Vector3(0,-a,.44)
			var shard:MeshInstance3D=land.orb(skin,dir*(.68+.08*sin(j))+.12*Vector3.UP,Vector3(.5,.19,.36),'a93d29')
			shard.rotation=Vector3(.2,-a,.4*sin(j))
		drops.append(land.orb(plant,Vector3.UP*1.3,Vector3(.93,.57,.93),'5cdaed',.32))
func sync(s:Variant,t:float)->void:
	for i in locs.size():
		locs[i].visible=s.at(F.SITES[i],21.0 if s.low_fx else 36.0)
		if not locs[i].visible: continue
		var state:=F.phase(s,i)
		fruits[i].visible=state in ['shake','fall','fruit']
		skins[i].visible=state in ['rind','leaf','dew']
		plants[i].visible=state in ['leaf','dew']
		drops[i].visible=state=='dew'
		stems[i].rotation.z=.022*sin(t*2+i)
		if not fruits[i].visible: continue
		var u:=clampf(s.seconds-F.when(s.game_seed,F.cycle(s)),0,1)
		fruits[i].position=Vector3(.13*sin(t*8.0)*(1.0-u),4.3-3.7*u*u,0)
		fruits[i].rotation.z=.17*sin(t*7.0)*(1.0-u)+u*1.05
