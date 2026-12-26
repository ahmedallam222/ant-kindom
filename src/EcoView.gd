extends Node3D
# 07E rain garden: a real 3D plant at Eco.SITE. Pods = stock, size = regrowth, grey stalks when exhausted.
const E=preload('res://src/Eco.gd')
var land:Variant
var living:=Node3D.new()
var dead:=Node3D.new()
var ring:=Node3D.new()
var pods:Array[MeshInstance3D]=[]
var drops:Array[MeshInstance3D]=[]

func build(v:Variant)->void:
	land=v
	add_child(living)
	add_child(dead)
	add_child(ring)
	for j in 3:
		var a:=TAU*j/3.0+.4
		var base:=Vector3(cos(a)*.5,0,sin(a)*.5)
		var top:=base+Vector3(cos(a)*.35,1.15+.18*j,sin(a)*.35)
		land.rod(living,base,top,.07,'4f8a3a')
		land.rod(dead,base,base+Vector3(cos(a)*.2,.5,sin(a)*.2),.05,'6e6a55')
		for k in 2:
			var leaf:MeshInstance3D=land.orb(living,base.lerp(top,.35+.3*k)+Vector3(cos(a)*.3,0,sin(a)*.3),Vector3(.7,.08,.28),'6ec04b')
			leaf.rotation=Vector3(0,-a,.45)
		var pod:MeshInstance3D=land.orb(living,top+Vector3(0,.2,0),Vector3(.5,.55,.5),'7f5cff',.35)
		pods.append(pod)
		land.orb(pod,Vector3(.15,.2,.15),Vector3(.2,.2,.2),'c2dfe8',0.35)
	land.orb(self,Vector3(0,.04,0),Vector3(1.9,.14,1.9),'4b3a2c')
	for j in 10:
		var a:=TAU*j/10.0
		land.orb(ring,Vector3(cos(a)*2.3,.07,sin(a)*2.3),Vector3(.17,.1,.17),'9ee8ff',.9)
	for j in 6:
		drops.append(land.orb(self,Vector3.ZERO,Vector3(.07,.14,.07),'bfeaff',.9))

func sync(s:Variant,t:float)->void:
	var e:Dictionary=s.atlas.eco
	visible=E.eligible(s) and s.at(E.SITE,45)
	if not visible: return
	position=land.xyz(E.SITE)
	var st:=E.state(e)
	living.visible=st!='spent'
	dead.visible=st=='spent'
	var grown:float=1.0 if st=='ripe' else .22+.6*float(e.growth)
	living.scale=Vector3.ONE*grown
	for i in pods.size(): pods[i].visible=st=='ripe' and i<int(e.stock)
	ring.visible=e.stage=='open' and st!='spent'
	for i in drops.size():
		drops[i].visible=s.rain() and st!='spent'
		if drops[i].visible:
			var f:float=fmod(t*.9+i*.37,1.0)
			var a:=i*1.05
			drops[i].position=Vector3(cos(a)*.9,2.4-2.3*f,sin(a)*.9)
