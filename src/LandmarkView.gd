extends Node3D
# Giant human landmarks, visible from afar as navigation beacons.
const Landmarks = preload('res://src/Landmarks.gd')
const Look = preload('res://src/MacroLook.gd')
const Night = preload('res://src/NightCycle.gd')
const Models = preload('res://src/ModelLib.gd')
const SurfaceScatter = preload('res://src/SurfaceScatter.gd')
var built := false
var _honey: Node3D
var _watch: Node3D
var _hour: Node3D
var _minute: Node3D
var _second: Node3D
var _cap: Node3D
var _toy: Node3D
var _toy_tops: Node3D
var _pool: MeshInstance3D
var _rivals: Array[Node3D] = []
var _props: Node3D
var _land: Variant = null

func _ground(q: Vector2) -> float:
	if _land != null and _land.has_method('xyz'):
		return float(_land.call('xyz', q, 0.0).y)
	return 0.0

func build(land: Variant) -> void:
	if built:
		return
	built = true
	_land = land
	Look.apply_quality(1)
	_honey = Models.instantiate('honey_jar')
	_honey.position = Vector3(Landmarks.HONEY.x, _ground(Landmarks.HONEY), Landmarks.HONEY.y)
	add_child(_honey)

	_watch = Models.instantiate('wristwatch', 0.55)
	_watch.position = Vector3(Landmarks.WATCH.x, _ground(Landmarks.WATCH), Landmarks.WATCH.y)
	add_child(_watch)
	_hour = Models.find_named(_watch, 'HourHand') as Node3D
	_minute = Models.find_named(_watch, 'MinuteHand') as Node3D
	_second = Models.find_named(_watch, 'SecondHand') as Node3D

	_cap = Models.instantiate('bottle_cap')
	_cap.position = Vector3(Landmarks.CAP.x, _ground(Landmarks.CAP), Landmarks.CAP.y)
	add_child(_cap)

	_toy = Models.instantiate('toy_blocks')
	_toy.position = Vector3(Landmarks.TOY.x, _ground(Landmarks.TOY), Landmarks.TOY.y)
	add_child(_toy)
	# The blocks stand 2.3 m tall, so their tops are a surface of their own and the ground scatter
	# never reaches them: from the top of a block the frame was bare plate while the soil under it
	# was full of leaves. Dress the tops as a separate unit, off the prop's own triangles.
	_toy_tops = SurfaceScatter.new()
	_toy_tops.name = 'ToyTops'
	add_child(_toy_tops)
	_toy_tops.scan(_toy, Callable(self, '_ground'))
	_toy_tops.build(0x7079, 1.0)
	print('Toy top cells: ', _toy_tops.cell_total(), ' pieces: ', _toy_tops.instance_total())

	_props = Node3D.new()
	_props.name = 'HeroProps'
	add_child(_props)
	var prop_ids := ['acorn', 'mushroom_cluster', 'fallen_leaf', 'pinecone', 'mossy_rock', 'twig_arch']
	var prop_at := [
		Vector3(-6.5, 0.0, 8.5), Vector3(8.0, 0.0, 14.0), Vector3(-14.0, 0.0, -6.0),
		Vector3(16.0, 0.0, 6.0), Vector3(4.5, 0.0, -12.0), Vector3(-9.0, 0.0, 18.0),
	]
	for i in prop_ids.size():
		var p: Node3D = Models.instantiate(prop_ids[i], 1.35)
		var pq := Vector2(prop_at[i].x, prop_at[i].z)
		p.position = Vector3(pq.x, _ground(pq), pq.y)
		_props.add_child(p)

	for i in 8:
		var rival: Node3D = Models.instantiate('ant_red_rival', 0.85)
		rival.visible = false
		add_child(rival)
		_rivals.append(rival)

func sync(s: Variant, preview: float) -> void:
	if not built or s == null:
		return
	var secs := float(s.seconds) if s.get('seconds') != null else preview
	var ang := Landmarks.hand_angle(secs)
	if _hour != null:
		_hour.rotation.y = ang * 0.35
	if _minute != null:
		_minute.rotation.y = ang
	if _second != null:
		_second.rotation.y = ang * 2.4
	var night := 1.0 if bool(Night.info(secs, int(s.challenge) if s.get('challenge') != null else 1).get('nocturnal', false)) else 0.0
	Look.set_night(night, 1.0 if s.has_method('rain') and s.rain() else 0.0)
	var hot := 0.0
	if s.get('landmarks') is Dictionary:
		hot = float(s.landmarks.get('honey_hot', 0.0))
	for i in _rivals.size():
		_rivals[i].visible = hot > 0.05
		if not _rivals[i].visible:
			continue
		var a := preview * 0.7 + float(i) * 0.8
		var r := 2.2 + 0.6 * sin(preview + float(i))
		var rq := Vector2(Landmarks.HONEY.x + cos(a) * r, Landmarks.HONEY.y + sin(a) * r)
		_rivals[i].position = Vector3(rq.x, _ground(rq) + 0.02, rq.y)
		_rivals[i].rotation.y = a + PI * 0.5
	visible = int(s.zone) == 0 and not bool(s.deep) and not bool(s.inside)
	if _props != null:
		_props.visible = visible
