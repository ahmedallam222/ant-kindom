extends RefCounted
## One thief, one behaviour: it walks in from the edge of the map, takes rations from the pantry and
## leaves.
##
## Every other threat in the game lives far away and costs the player hp (Bosses, Territory,
## WildHunter). This is the first thing that touches the food itself, and the first threat inside the
## nest. It exists so the hunger clock has a reason to be watched.
##
## Rules:
## - it is predictable: the HUD counts down to its arrival, and it walks in through the nest exit
##   where it can be seen, so the player can time a foraging trip around it
## - it is small: STEAL rations a visit, back every PERIOD seconds, which is less than one foraging
##   trip earns back
## - it never takes the pantry below zero, and it never kills anything
## - it can be stopped with the bite that already exists: get to it before it reaches the store

const STEAL := 3
const PERIOD := 120.0
const WARN := 8.0        # seconds of visible walk from the exit to the store
const LEAVE := 3.0       # seconds it takes to run off after a steal
const STOP_RADIUS := 1.8
const SHOW_AT := 15.0    # the HUD starts counting down this many seconds before it arrives

static func make() -> Dictionary:
	return {'timer': PERIOD, 'phase': 'away', 'x': 0.0, 'z': 0.0, 'taken': 0}

static func valid(d: Variant) -> bool:
	return d is Dictionary and d.has('timer') and d.has('phase')

static func seconds_left(s: Variant) -> float:
	if not (s.thief is Dictionary):
		return PERIOD
	return maxf(0.0, float(s.thief.get('timer', PERIOD)))

## Where the thief is on screen right now, in world units. Off screen while it is away.
static func pos(s: Variant) -> Vector2:
	if not (s.thief is Dictionary):
		return Vector2.ZERO
	return Vector2(float(s.thief.get('x', 0.0)), float(s.thief.get('z', 0.0)))

static func _lerp_along(s: Variant, k: float) -> void:
	var a: Vector2 = s.EXIT if s.get('EXIT') != null else Vector2.ZERO
	var b: Vector2 = s.STORE
	var p := a.lerp(b, clampf(k, 0.0, 1.0))
	s.thief['x'] = p.x
	s.thief['z'] = p.y

## Advances the thief. Returns the number of rations stolen this tick (0 normally).
static func step(s: Variant, dt: float) -> int:
	if s.get('no_thief') == true:
		return 0
	if not (s.thief is Dictionary) or not valid(s.thief):
		s.thief = make()
	var ph := String(s.thief.get('phase', 'away'))
	var taken := 0
	match ph:
		'away':
			s.thief['timer'] = float(s.thief.get('timer', PERIOD)) - dt
			if float(s.thief['timer']) <= 0.0:
				s.thief['phase'] = 'incoming'
				s.thief['t'] = 0.0
				_lerp_along(s, 0.0)
		'incoming':
			if _blocked(s):
				s.thief['phase'] = 'fleeing'
				s.thief['t'] = 0.0
				s.say('th_blocked')
				return 0
			var t := float(s.thief.get('t', 0.0)) + dt
			s.thief['t'] = t
			_lerp_along(s, t / WARN)
			if t >= WARN:
				var have: int = maxi(0, int(s.stocks))
				var give: int = mini(STEAL, have)
				s.stocks = have - give
				if 'stolen' in s: s.stolen += give
				s.thief['taken'] = give
				s.thief['phase'] = 'leaving'
				s.thief['t'] = 0.0
				taken = give
				# The notice said three whatever it took: with one stock left the thief takes one and
				# the line still claims three. Say the number that actually left the pantry.
				s.say('th_steal' if give >= STEAL else 'th_steal_last','cue_thief')
		'leaving', 'fleeing':
			var t2 := float(s.thief.get('t', 0.0)) + dt
			s.thief['t'] = t2
			_lerp_along(s, 1.0 - t2 / LEAVE)
			if t2 >= LEAVE:
				s.thief['phase'] = 'away'
				s.thief['timer'] = PERIOD
				s.thief['t'] = 0.0
	return taken

## The bite that already exists is enough to stop it.
static func _blocked(s: Variant) -> bool:
	var me: Vector2 = s.p
	return me.distance_to(pos(s)) <= STOP_RADIUS
