extends Node3D

const B = preload('res://src/BiomeRegistry.gd')
const RiverView = preload('res://src/RiverView.gd')
const DesertView = preload('res://src/DesertView.gd')
const ForestView = preload('res://src/ForestView.gd')

var _land: Variant = null
var _views: Dictionary = {}
var _lru: Array[String] = []
var _builds := 0
var _evictions := 0
var _max_cap := 3

func build(land: Variant) -> void:
	_land = land

# The biome the ant stands in, by the same rectangles the walk uses. The old thresholds
# (x >= 72 river, y >= 26 desert) streamed the river view while the ant stood in the desert
# east of x = 77 above y = 55, so no desert ground was drawn under her.
func _biome_for(p: Vector2) -> String:
	var b := B.biome_at(p)
	return b if b in ['river', 'desert', 'forest'] else ''

func _create_view(id: String) -> Node3D:
	var v: Node3D
	match id:
		'river': v = RiverView.new()
		'desert': v = DesertView.new()
		'forest': v = ForestView.new()
		_: return null
	add_child(v)
	v.call('build', _land)
	_builds += 1
	return v

func _evict_to_cap() -> void:
	while _lru.size() > _max_cap:
		var oldest: String = _lru.pop_front()
		if _views.has(oldest):
			var node: Node = _views[oldest]
			_views.erase(oldest)
			if is_instance_valid(node):
				node.queue_free()
			_evictions += 1

func sync(s: Variant, t: float) -> void:
	if s == null: return
	_max_cap = 1 if bool(s.low_fx) else 3
	var outdoors := not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	if not outdoors:
		for id: String in _views:
			_views[id].visible = false
		return
	var target := _biome_for(s.p)
	if target != '':
		if not _views.has(target):
			var created := _create_view(target)
			if created != null:
				_views[target] = created
		_lru.erase(target)
		_lru.append(target)
	_evict_to_cap()
	for id: String in _views:
		_views[id].call('sync', s, t)

# Highest drawn biome ground under q among built views, NAN when none draws there.
func surface_at(q: Vector2) -> float:
	var best := NAN
	for id: String in _views:
		var h: float = _views[id].call('surface_at', q.x, q.y)
		if not is_nan(h) and (is_nan(best) or h > best): best = h
	return best

func discard_hidden() -> void:
	for id: String in _views.keys():
		var node: Node = _views[id]
		if is_instance_valid(node):
			node.queue_free()
		_evictions += 1
	_views.clear()
	_lru.clear()

func stats() -> Dictionary:
	return {
		'active': _views.size(),
		'builds': _builds,
		'evictions': _evictions,
		'max_cap': _max_cap,
	}
