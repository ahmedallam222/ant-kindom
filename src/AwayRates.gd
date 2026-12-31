extends RefCounted
## What an absence costs, in one place.
##
## The numbers an absence is priced with used to live nowhere: hunger only ran while the player was
## looking at the game, and the thief only ran while the player was there to stop it, so ten minutes
## away cost exactly nothing (measured: stocks 12 -> 12). Now that an absence has a price, the price
## lives here and nowhere else, the same way Build.VERSION is the only copy of the version number.
##
## The rules these numbers implement, in the words they were asked for:
## - the colony eats at half rate while the player is away, so filling the pantry before leaving is a
##   real decision instead of a chore
## - the thief visits at most THIEF_VISITS_MAX times per absence, counted absolutely: eight hours away
##   is not sixteen times thirty minutes, or a player who closed the game for a day comes back to a
##   colony that was punished for it
## - nothing dies and nothing locks: an empty pantry stops growth, and that is all it does
## - an absence before the first new worker is free: the game does not charge a player who is still
##   learning what the loop is
const Hunger = preload('res://src/Hunger.gd')
const Thief = preload('res://src/Thief.gd')

const HUNGER_OFFLINE := 0.5
const THIEF_VISITS_MAX := 3

## Absences only start to cost anything once the colony has produced a worker of its own.
static func charged(s: Variant) -> bool:
	var known = s.get('known')
	return known is Array and known.has('od_queen_done')

## How long the thief may keep working inside one absence: exactly the time it needs for its cap.
static func thief_window() -> float:
	return Thief.PERIOD * float(THIEF_VISITS_MAX)

## Rations the colony would eat in an absence of this length, at the offline rate.
static func eaten(seconds: float, workers: int) -> float:
	var s := {'workers': [], 'zone': 0, 'deep': false}
	for i in workers:
		s['workers'].append({})
	var per_ration := Hunger.seconds_per_ration(s)
	return (seconds / per_ration) * HUNGER_OFFLINE

## How long one thief visit takes end to end: countdown, walk in, walk out.
static func cycle() -> float:
	return Thief.PERIOD + Thief.WARN + Thief.LEAVE

## Rations the colony eats per second while the player is away.
static func eat_rate(workers: int) -> float:
	var s := {'workers': [], 'zone': 0, 'deep': false}
	for i in workers:
		s['workers'].append({})
	return HUNGER_OFFLINE / Hunger.seconds_per_ration(s)

## What an absence of this length costs, as a pure function of how long it was.
##
## The first version stepped hunger and the thief slice by slice inside the simulation, and that made
## the bill depend on how the absence was partitioned: one resume and two resumes of the same 160 s
## left different pantries, which is what tests/nursery.gd caught. A bill computed once from the
## elapsed time cannot depend on the slicing, because there is no slicing in it.
static func absence(seconds: float, workers: int, stocks: int) -> Dictionary:
	var rate := eat_rate(workers)
	var visits := mini(THIEF_VISITS_MAX, int(seconds / cycle()))
	var stolen := mini(visits * Thief.STEAL, stocks)
	var after_thief := stocks - stolen
	var want := rate * seconds
	var eaten := mini(int(round(want)), after_thief)
	var empty := 0.0
	if want > float(after_thief):
		empty = seconds - (float(after_thief) / rate if rate > 0.0 else 0.0)
	return {'visits': visits, 'stolen': stolen, 'eaten': eaten, 'empty': maxf(0.0, empty), 'seconds': seconds}
