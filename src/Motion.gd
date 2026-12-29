extends RefCounted
## Frame-rate independent easing.
##
## A fixed fraction per frame (lerp(x, target, 0.45)) makes the same motion run faster on faster
## hardware: the hero turned four times quicker at 120 fps than at 30. Every eased value asks this
## unit instead, and names how many seconds the motion should take.
##
## SETTLE is ln(9): the number of time constants an exponential approach needs to cover 90% of its
## remaining error, so `seconds` means "time to get within a tenth of the target".

const SETTLE := 2.197185

## Per-frame blend factor for a motion that settles within `seconds`, at this frame's delta.
static func blend(dt: float, seconds: float) -> float:
	if dt <= 0.0:
		return 0.0
	return 1.0 - exp(-dt * SETTLE / maxf(seconds, 0.0001))

static func approach(current: float, target: float, dt: float, seconds: float) -> float:
	return lerpf(current, target, blend(dt, seconds))

static func approach_angle(current: float, target: float, dt: float, seconds: float) -> float:
	return lerp_angle(current, target, blend(dt, seconds))
