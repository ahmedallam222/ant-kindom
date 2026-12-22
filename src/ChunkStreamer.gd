extends Node3D
# Streams the river / desert / forest views. A view is built in small steps (its build_steps),
# a few per frame under a time budget, starting PREFETCH metres before the ant reaches the
# biome. Crossing a seam therefore no longer builds a whole biome (ground, props, materials)
# inside one frame. If the ant arrives before a view is finished, the rest is built at once:
# never worse than the old single-frame build.
const B = preload('res://src/BiomeRegistry.gd')
const RiverView = preload('res://src/RiverView.gd')
const DesertView = preload('res://src/DesertView.gd')
const ForestView = preload('res://src/ForestView.gd')
const IDS: Array[String] = ['river', 'desert', 'forest']
# Start building this far ahead of a biome; the ant walks ~3.6 m/s, runs ~6.4 m/s.
const PREFETCH := 18.0
# Keep views needed now even past the cap; the cap only bounds the cached extras.
const NEED := 6.0
# Milliseconds of building per frame while prefetching.
const BUDGET_MS := 3.0

var _land: Variant = null
var _views: Dictionary = {}
var _pending: Dictionary = {} # id -> {'steps': Array[Callable], 'i': int}
var _lru: Array[String] = []
var _builds := 0
var _evictions := 0
var _max_cap := 3
var _steps_run := 0
var _forced := 0
var last_ms := 0.0
# Called with each view once it is fully built (Main warms its shaders before it shows).
var ready_hook: Callable = Callable()

func build(land: Variant) -> void:
	_land = land

# Distance from p to biome id's own ground, by the same rectangles the walk uses (the old
# x >= 72 / y >= 26 thresholds streamed the river view while the ant stood in the desert).
static func distance_to(id: String, p: Vector2) -> float:
	if B.biome_at(p) == id: return 0.0
	var r := B.rect_of(id)
	var c := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return p.distance_to(c)

func _create_view(id: String) -> Node3D:
	var v: Node3D
	match id:
		'river': v = RiverView.new()
		'desert': v = DesertView.new()
		'forest': v = ForestView.new()
		_: return null
	add_child(v)
	v.visible = false
	_views[id] = v
	_pending[id] = {'steps': v.call('build_steps', _land), 'i': 0}
	_builds += 1
	return v

func ready_view(id: String) -> bool:
	return _views.has(id) and not _pending.has(id)

func _run_steps(id: String, deadline_us: int) -> void:
	var job: Dictionary = _pending[id]
	var steps: Array = job.steps
	while job.i < steps.size():
		(steps[job.i] as Callable).call()
		job.i += 1
		_steps_run += 1
		if deadline_us > 0 and Time.get_ticks_usec() >= deadline_us: break
	if job.i >= steps.size():
		_pending.erase(id)
		if ready_hook.is_valid(): ready_hook.call(_views[id])

func _evict_to_cap(keep: Array[String]) -> void:
	var i := 0
	while _lru.size() > _max_cap and i < _lru.size():
		var id: String = _lru[i]
		if keep.has(id):
			i += 1
			continue
		_lru.remove_at(i)
		_drop(id)

func _drop(id: String) -> void:
	_pending.erase(id)
	if _views.has(id):
		var node: Node = _views[id]
		_views.erase(id)
		if is_instance_valid(node): node.queue_free()
		_evictions += 1

func sync(s: Variant, t: float) -> void:
	if s == null: return
	var t0 := Time.get_ticks_usec()
	_max_cap = 1 if bool(s.low_fx) else 3
	var outdoors := not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	if not outdoors:
		for id: String in _views:
			_views[id].visible = false
		return
	var p: Vector2 = s.p
	var keep: Array[String] = []
	var deadline := t0 + int(BUDGET_MS * 1000.0)
	for id: String in IDS:
		var d := distance_to(id, p)
		if d > PREFETCH: continue
		if not _views.has(id): _create_view(id)
		if d <= NEED: keep.append(id)
		_lru.erase(id)
		_lru.append(id)
		if _pending.has(id):
			if d <= 0.0:
				# Standing in it already: finish now rather than show a hole.
				_forced += 1
				_run_steps(id, 0)
			elif Time.get_ticks_usec() < deadline:
				_run_steps(id, deadline)
	_evict_to_cap(keep)
	for id: String in _views:
		var v: Node3D = _views[id]
		if _pending.has(id):
			v.visible = false
		else:
			v.call('sync', s, t)
	last_ms = (Time.get_ticks_usec() - t0) * 0.001

# Highest drawn biome ground under q among finished views, NAN when none draws there.
func surface_at(q: Vector2) -> float:
	var best := NAN
	for id: String in _views:
		if _pending.has(id): continue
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
	_pending.clear()
	_lru.clear()

func stats() -> Dictionary:
	return {
		'active': _views.size(),
		'builds': _builds,
		'evictions': _evictions,
		'max_cap': _max_cap,
		'pending': _pending.size(),
		'steps': _steps_run,
		'forced': _forced,
	}
