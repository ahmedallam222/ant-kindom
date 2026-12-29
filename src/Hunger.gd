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

static func make() -> Dictionary:
	return {'left': SECONDS_PER_RATION, 'hungry': false}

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
		left += SECONDS_PER_RATION
	s.hunger['left'] = left
	var hungry: bool = int(s.stocks) <= 0
	if hungry and not bool(s.hunger.get('hungry', false)):
		s.hunger['hungry'] = true
		s.say('hg_empty', 'bell')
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
