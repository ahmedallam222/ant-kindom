extends RefCounted
## One way to walk. Every rule about doors, rooms and walls lives here, so a measurement cannot be
## undone by the bot pushing at a wall: the bot calls step() each frame and gets true or false.
##
## Three times in one session the bot stalled because the way out of a room was a special case
## somewhere else: the nest door at 20 m, the house gate, the pantry needing to be inside. Each stall
## produced a number that had to be thrown away.
##
## step() is one frame of walking and holds the only rule. go_to() is just step() in a loop, so a
## measurement that runs its own loop and a test that calls go_to walk the same way.
const STEP := 1.0
const MAX_FRAMES := 900

static var _stuck := 0
static var _slide := 1.0
static var _frames := 0
static var _no_progress := 0
static var _via := Vector2.INF
static func reset() -> void:
	_stuck = 0
	_slide = 1.0
	_frames = 0
	_no_progress = 0
	_via = Vector2.INF

static func _in_room(s: Variant) -> bool:
	return (bool(s.inside) and not bool(s.deep)) or int(s.zone) != 0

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
	var d: float = s.p.distance_to(target)
	var before: Vector2 = s.p
	var dirv: Vector2 = (target - s.p).normalized()
	if _stuck > 6: dirv = dirv.rotated(PI * 0.5 * _slide)
	s.p += dirv * minf(d, STEP)
	if s.p.distance_to(target) < d - 0.05:
		_no_progress = 0
	else:
		_no_progress += 1
	if s.p.distance_to(before) < 0.05:
		_stuck += 1
		if _stuck > 12: _slide = -_slide; _stuck = 0
	else:
		_stuck = 0
	return s.p.distance_to(point) <= 0.9

static func go_to(main, point: Vector2) -> bool:
	reset()
	while _frames < MAX_FRAMES:
		if step(main, point):
			return true
		await main.get_tree().process_frame
	return false
