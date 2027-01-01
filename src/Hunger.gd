extends RefCounted
## The colony eats.
##
## Before this, the pantry only ever grew: nothing in the game consumed stores, so once the opening
## was done there was no reason to leave the nest. The colony now eats one ration every
## SECONDS_PER_RATION, which turns the renewable harvest sites that already exist in the biomes
## (BiomeInteract: fungi, resin, firefly, herb, amber - all on a 30 s cooldown) into the reason to
## go out.
##
## Rules, in order of importance:
## - the hunger is visible before it hurts: the pantry number turns amber at WARN_AT and the colony
##   says it is hungry at 1
## - there is no dead state: at zero the queen simply stops laying, no worker is ever lost, and one
##   ration brings the colony back
## - it is slow: a full pantry (12) lasts four minutes of standing still

const SECONDS_PER_RATION := 20.0
const WARN_AT := 3
const HUNGRY_AT := 1

# The curve, in one place.
#
# The pantry used to empty at the same rate whether the colony had three workers or thirty, while
# every worker added hands. That made success remove the pressure: the more the colony grew, the
# less the game asked of it. The appetite now grows with the colony instead.
#
# The first three workers cost nothing extra, so the opening plays exactly as it did before; nobody
# pays for the first two minutes. Past that each worker adds a small share, and each layer below the
# surface adds another, so going deeper is a decision about cost and not only about reward.
const POP_FREE := 3
const POP_SHARE := 0.030
const DEPTH_SHARE := 0.080

# How many layers down the colony is eating: the surface is 0, the house and garden 1, the yard and
# street 2, the deep and the sea 3. Kept here rather than at the call site so the curve and the
# thing it reads stay in one file.
static func depth_of(s: Variant) -> int:
	var atlas: Variant = s.get('atlas')
	if atlas is Dictionary and bool(atlas.get('sea', {}).get('active', false)):
		return 3
	var is_deep: Variant = s.get('deep')
	if is_deep != null and bool(is_deep):
		return 3
	# One argument only: on a World this is Object.get(property), which takes exactly one, and
	# passing a default here is a runtime error rather than a fallback.
	var z: Variant = s.get('zone')
	var zone: int = int(z) if z != null else 0
	if zone == 4: return 3
	if zone == 5 or zone == 6: return 2
	if zone == 1 or zone == 2 or zone == 3: return 1
	return 0

## Seconds between rations for this colony, right now.
static func seconds_per_ration(s: Variant) -> float:
	var workers: Variant = s.get('workers')
	var n: int = 1
	if workers is Array: n = maxi(1, workers.size())
	var pop: float = 1.0 + maxf(0.0, float(n - POP_FREE)) * POP_SHARE
	var depth: float = 1.0 + float(depth_of(s)) * DEPTH_SHARE
	return SECONDS_PER_RATION / (pop * depth)

static func make() -> Dictionary:
	return {'left': SECONDS_PER_RATION, 'hungry': false, 'famine': 0.0}

static func valid(d: Variant) -> bool:
	return d is Dictionary and d.has('left')

## Advances the clock. Returns the ration eaten this tick, or 0.
static func step(s: Variant, dt: float) -> int:
	if s.get('no_eat') == true:
		return 0
	if not (s.hunger is Dictionary):
		s.hunger = make()
	# Coming back from a famine: the first ration is not eaten on the same tick it arrives, or the
	# player would need two to see the colony recover.
	if int(s.stocks) > 0 and bool(s.hunger.get('hungry', false)):
		s.hunger['hungry'] = false
		s.hunger['left'] = SECONDS_PER_RATION
		return 0
	var left := float(s.hunger.get('left', SECONDS_PER_RATION)) - dt
	var eaten := 0
	while left <= 0.0:
		if int(s.stocks) > 0:
			s.stocks -= 1
			if 'rations_eaten' in s: s.rations_eaten += 1
			eaten += 1
			s.dirty = true
		else:
			# Nothing to eat: the clock parks at the edge instead of running into negative time, so
			# the first ration delivered after a famine is eaten normally.
			left = 0.0
			break
		left += seconds_per_ration(s)
	s.hunger['left'] = left
	var hungry: bool = int(s.stocks) <= 0
	if hungry and not bool(s.hunger.get('hungry', false)):
		s.hunger['hungry'] = true
		s.say('hg_empty', 'cue_hungry')
	elif not hungry and bool(s.hunger.get('hungry', false)):
		s.hunger['hungry'] = false
	return eaten

## Seconds until the next ration leaves the pantry, or 0 when the pantry is already empty.
static func seconds_left(s: Variant) -> float:
	if not (s.hunger is Dictionary):
		return SECONDS_PER_RATION
	return maxf(0.0, float(s.hunger.get('left', SECONDS_PER_RATION)))

static func starving(s: Variant) -> bool:
	return int(s.stocks) <= 0
