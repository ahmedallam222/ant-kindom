extends SceneTree
# The colony screen showed a room's name and level and nothing else: the price and the missing part
# only appeared as a tap that did nothing. The screen now reads effective_cost, the same function the
# charge uses, so the row cannot promise one price and take another.
const W = preload('res://src/World.gd')
const R = preload('res://src/ColonyRooms.gd')

func _initialize() -> void:
	var fails: Array = []
	var s = W.new()
	s.stocks = 0
	# 1. the first fungus and aphid rank are paid in stocks only, so a new colony is not soft-locked
	for room in ['fungus', 'aphid']:
		var c: Dictionary = R.effective_cost(s, room)
		for k in ['golden_nectar', 'rare_chitin', 'spider_silk', 'royal_jelly']:
			if int(c[k]) != 0:
				fails.append('%s at rank 0 asks for %s %d' % [room, k, int(c[k])])
		if int(c.stocks) <= 0:
			fails.append('%s at rank 0 costs no stocks at all' % room)
	# 2. the brood and the barracks need expedition loot, and the row has to say which
	var brood: Dictionary = R.effective_cost(s, 'brood')
	if int(brood.royal_jelly) <= 0 or int(brood.rare_chitin) <= 0:
		fails.append('the brood room does not ask for its loot: %s' % str(brood))
	if R.can_afford(s, 'brood'):
		fails.append('the brood room is affordable with no stocks and no loot')
	# 3. with the stocks and the loot it becomes affordable, and the charge is exactly the row's price
	s.stocks = 40
	s.expedition['banked'] = {'golden_nectar': 4, 'rare_chitin': 4, 'spider_silk': 4, 'royal_jelly': 4}
	if not R.can_afford(s, 'brood'):
		fails.append('the brood room is not affordable with 40 stocks and 4 of each loot')
	var before_stocks: int = int(s.stocks)
	var before_jelly: int = int(s.expedition.banked.royal_jelly)
	if not R.upgrade(s, 'brood'):
		fails.append('the brood room did not upgrade when it was affordable')
	if int(s.stocks) != before_stocks - int(brood.stocks):
		fails.append('the brood room charged %d stocks, the row said %d' % [before_stocks - int(s.stocks), int(brood.stocks)])
	if int(s.expedition.banked.royal_jelly) != before_jelly - int(brood.royal_jelly):
		fails.append('the brood room took %d royal jelly, the row said %d' % [before_jelly - int(s.expedition.banked.royal_jelly), int(brood.royal_jelly)])
	# 4. a room the colony cannot pay for does not change, and the tap is not silent
	var poor = W.new()
	poor.stocks = 0
	var level0: int = int(poor.colony_rooms.get('barracks', 0))
	if R.upgrade(poor, 'barracks'):
		fails.append('the barracks upgraded with no stocks and no loot')
	if int(poor.colony_rooms.get('barracks', 0)) != level0:
		fails.append('a refused upgrade still moved the room')
	# 5. the top rank costs nothing and is not offered as a purchase
	var maxed = W.new()
	maxed.colony_rooms['fungus'] = R.MAX_LEVEL
	if R.can_afford(maxed, 'fungus'):
		fails.append('a room at the top rank is still offered for sale')
	print('brood cost=%s  fungus0=%s  stocks %d -> %d' % [str(brood), str(R.effective_cost(W.new(), 'fungus')), before_stocks, int(s.stocks)])
	if fails.size() > 0:
		for f in fails: print('FAIL: ', f)
		print('COLONY_COST FAIL (%d)' % fails.size())
		quit(1)
		return
	print('COLONY_COST OK')
	quit(0)
