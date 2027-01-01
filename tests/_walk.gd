extends RefCounted
## One way to walk. Every rule about doors, rooms and walls lives here, so a measurement cannot be
## undone by the bot pushing at a wall: the bot calls go_to and gets true or false.
##
## Three times in one session the bot stalled because the way out of a room was a special case
## somewhere else: the nest door at 20 m, the house gate, the pantry needing to be inside. Each stall
## produced a number that had to be thrown away.
const STEP := 1.0
const MAX_FRAMES := 900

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

static func go_to(main, point: Vector2) -> bool:
	var s = main.s
	var frames := 0
	var stuck := 0
	var slide_sign := 1.0
	while frames < MAX_FRAMES:
		frames += 1
		var target: Vector2 = door_for(main, point)
		if target.distance_to(s.p) <= 0.9:
			# At the door: use it. At the point itself: done.
			var a := String(s.action())
			if a != '' and (a == 'exit' or a == 'enter' or a == 'to_garden' or a == 'to_yard' or a == 'to_street' or a.begins_with('to_')):
				s.interact()
			if s.p.distance_to(point) <= 0.9: return true
		else:
			var d: float = s.p.distance_to(target)
			var before: Vector2 = s.p
			var dirv: Vector2 = (target - s.p).normalized()
			if stuck > 6: dirv = dirv.rotated(PI * 0.5 * slide_sign)
			s.p += dirv * minf(d, STEP)
			if s.p.distance_to(before) < 0.05:
				stuck += 1
				if stuck > 12: slide_sign = -slide_sign; stuck = 0
			else:
				stuck = 0
		await main.get_tree().process_frame
	return s.p.distance_to(point) <= 0.9
