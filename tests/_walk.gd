extends RefCounted
## One way to walk. Every rule about doors, rooms, walls and furniture lives here, so a measurement
## cannot be undone by the bot pushing at a wall: the bot calls step() each frame and gets true or
## false.
##
## Three times in one session the bot stalled because the way out of a room was a special case
## somewhere else, and twice more because it pushed at a wall it could not see around: the house is a
## room with furniture metres deep, and the game clamps the position back to the same spot every
## frame, so sliding along the wall just bounces in the same corner.
##
## step() is one frame of walking and holds the only rules. go_to() is step() in a loop.
const STEP := 1.0
const MAX_FRAMES := 900
const CELL := 0.5

static var _frames := 0
static var _no_progress := 0
static var _via := Vector2.INF
static var _path: Array = []
static var _path_for := Vector2.INF
static var _path_i := 0

static func reset() -> void:
	_frames = 0
	_no_progress = 0
	_via = Vector2.INF
	_path = []
	_path_for = Vector2.INF
	_path_i = 0

## Where the player has to stand to leave the room they are in, or the point itself when no door is
## needed.
static func door_for(main, point: Vector2) -> Vector2:
	var s = main.s
	if bool(s.inside) and not bool(s.deep):
		# The nest: anything further than the nest's own size is outside it.
		if point.distance_to(s.p) > 8.0: return main.W.EXIT
	elif int(s.zone) == 2:
		if point.distance_to(s.p) > 30.0: return main.W.A.SOUTH
	return point

## Is this spot free? The room's own mover answers, so the answer is the game's, not a guess: a point
## it has to push means a wall or furniture.
static func _free(main, q: Vector2) -> bool:
	var s = main.s
	if int(s.zone) == 0: return true
	return main.W.A.travel(s, q).distance_to(q) < 0.05

static func _direct(main, a: Vector2, b: Vector2) -> bool:
	var n := int(ceil(a.distance_to(b) / CELL))
	for i in range(1, n + 1):
		if not _free(main, a.lerp(b, float(i) / float(maxi(n, 1)))): return false
	return true

## A route around the furniture, walked on a half-metre grid. One rule: a cell is walkable when the
## room's mover leaves it alone. Breadth-first, so the route is the shortest one.
static func _plan(main, from: Vector2, to: Vector2) -> Array:
	var lo := Vector2(minf(from.x, to.x), minf(from.y, to.y)) - Vector2(12, 12)
	var hi := Vector2(maxf(from.x, to.x), maxf(from.y, to.y)) + Vector2(12, 12)
	var start := Vector2i(floori(from.x / CELL), floori(from.y / CELL))
	var goal := Vector2i(floori(to.x / CELL), floori(to.y / CELL))
	var seen := {start: true}
	var queue: Array = [start]
	var came := {}
	var head := 0
	var found := false
	while head < queue.size() and queue.size() < 20000:
		var cur: Vector2i = queue[head]
		head += 1
		if cur == goal:
			found = true
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var nx: Vector2i = cur + d
			if seen.has(nx): continue
			var c := Vector2(float(nx.x) + 0.5, float(nx.y) + 0.5) * CELL
			if c.x < lo.x or c.y < lo.y or c.x > hi.x or c.y > hi.y: continue
			if not _free(main, c): continue
			seen[nx] = true
			came[nx] = cur
			queue.append(nx)
	if not found: return []
	var out: Array = []
	var node := goal
	while node != start:
		out.push_front(Vector2(float(node.x) + 0.5, float(node.y) + 0.5) * CELL)
		node = came[node]
	return out

## One frame of walking toward point. Returns true when the player is standing on it.
static func step(main, point: Vector2) -> bool:
	var s = main.s
	_frames += 1
	# The nest floor and the garden share one coordinate plane, so a point cannot say which side of
	# the mouth it is on, and walking at a nest-floor point from outside stops at the wall with the
	# distance already at zero. What says it is a step that stops closing the distance: the way in
	# from the garden is the mouth.
	if _via != Vector2.INF and bool(s.inside):
		_via = Vector2.INF
		_no_progress = 0
	elif _via == Vector2.INF and not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0 and _no_progress > 24:
		_via = main.W.HOME
		_no_progress = 0
	var target: Vector2 = _via if _via != Vector2.INF else door_for(main, point)
	if target.distance_to(s.p) <= 0.9:
		# At the door: use it. At the point itself: done.
		var a := String(s.action())
		if a != '' and (a == 'exit' or a == 'enter' or a == 'to_garden' or a == 'to_yard' or a == 'to_street' or a.begins_with('to_')):
			s.interact()
		return s.p.distance_to(point) <= 0.9
	# Around the furniture, not into it: when the straight line is not free, plan a route once and
	# follow it. A plan is only valid for the target it was made for.
	if not _direct(main, s.p, target):
		if _path_for != target or _path.is_empty():
			_path = _plan(main, s.p, target)
			_path_for = target
			_path_i = 0
		while _path_i < _path.size() and s.p.distance_to(_path[_path_i]) < 0.7:
			_path_i += 1
		if _path_i < _path.size():
			target = _path[_path_i]
	var d: float = s.p.distance_to(target)
	var before: Vector2 = s.p
	var dirv: Vector2 = (target - s.p).normalized()
	s.p += dirv * minf(d, STEP)
	if s.p.distance_to(target) < d - 0.05:
		_no_progress = 0
	else:
		_no_progress += 1
	return s.p.distance_to(point) <= 0.9

static func go_to(main, point: Vector2) -> bool:
	reset()
	while _frames < MAX_FRAMES:
		if step(main, point):
			return true
		await main.get_tree().process_frame
	return false
