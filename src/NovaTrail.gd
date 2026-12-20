extends Node3D
# 07B view: the broken web Nova tore through, and the limping prints she leaves
# while escorted to the nurse. Reads world state only; never writes to it.
const W=preload('res://src/World.gd')
const Care=preload('res://src/NovaCare.gd')
const PRINTS:=24
var land:Node3D
var torn:=Node3D.new()
var prints:=Node3D.new()
var cross:=Node3D.new()

func strand(parent:Node3D,a:Vector3,b:Vector3,color:Color,width:float=.018)->void:
	var m:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=Vector3(width,width,a.distance_to(b))
	m.mesh=box
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=.35
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA if color.a<1 else BaseMaterial3D.TRANSPARENCY_DISABLED
	m.material_override=mat
	parent.add_child(m)
	m.look_at_from_position((a+b)*.5,b,Vector3.UP if absf((b-a).normalized().y)<.95 else Vector3.RIGHT)

func build(owner_land:Node3D)->void:
	land=owner_land
	name='NovaTrail'
	land.field.add_child(self)
	for part in [torn,prints,cross]: add_child(part)
	# Ragged radial threads hanging loose from the anchor stems, a few snapped short.
	var c:Vector3=land.xyz(W.WEB,.55)
	var silk:=Color(.93,.93,.88,.72)
	for i in 11:
		var ang:=i*TAU/11.0+.21*sin(i*3.1)
		var reach:=(.45 if i%3==0 else 1.05)+.12*cos(i*1.7)
		var tip:=c+Vector3(cos(ang)*reach,sin(ang)*reach*.55-.18*(i%2),.06*sin(i))
		strand(torn,c+Vector3(cos(ang),sin(ang)*.55,0)*.12,tip,silk)
		if i%3!=0: strand(torn,tip,tip+Vector3(.05*sin(i),-.32-.1*(i%2),.04),silk,.012)
	for k in 3:
		var r:=.3+k*.28
		for i in 6:
			if (i+k)%3==0: continue
			var a0:=i*TAU/6.0
			strand(torn,c+Vector3(cos(a0)*r,sin(a0)*r*.55,0),c+Vector3(cos(a0+.9)*r,sin(a0+.9)*r*.55,0),silk,.011)
	# Silk tufts dragged off with her.
	for i in 5:
		var q:Vector2=W.WEB+Vector2(-.35*i,-.55*i)+Vector2(.12*sin(i*2.0),0)
		land.orb(torn,land.xyz(q,.05),Vector3(.11,.04,.18),'efece0',.15)
	for i in PRINTS:
		var side:=1 if i%2==0 else -1
		var m:MeshInstance3D=land.orb(prints,Vector3.ZERO,Vector3(.09,.03,.14),'3a271b')
		m.set_meta('side',side)
	for j in 2: land.orb(cross,Vector3(0,.04*j,0),Vector3(.32-.1*j,.035,.32-.1*j),'5fe3cf',.7)

func sync(s:W,tick:float)->void:
	var surface:bool=not s.inside and not s.deep and s.zone==0
	torn.visible=surface and s.nova=='injured' and s.at(W.WEB,30)
	var c:Dictionary=Care.get_state(s)
	prints.visible=surface and c.stage in ['leading','waiting','home'] and s.at(Care.NURSE,40)
	cross.visible=surface and s.nova=='injured' and not s.bond.aid and s.known.has('alone')
	if cross.visible: cross.position=land.xyz(Care.NURSE,.03+.02*sin(tick*2.4))
	if not prints.visible: return
	var from:Vector2=c.from
	var to:Vector2=Care.pos(c)
	var dir:=from.direction_to(Care.NURSE)
	var normal:=Vector2(-dir.y,dir.x)
	for i in PRINTS:
		var m:MeshInstance3D=prints.get_child(i)
		var t:=float(i)/float(PRINTS-1)
		var q:Vector2=from.lerp(to,t)+normal*.13*float(m.get_meta('side'))
		m.visible=from.distance_to(to)>.2
		m.position=land.xyz(q,.025)
		m.rotation.y=atan2(-dir.x,-dir.y)
