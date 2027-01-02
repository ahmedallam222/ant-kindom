extends SceneTree
## What does a chapter cost and what does it pay? Rewards today: 3 rations per chapter, 2-4 per bounty.
## Rations are the colony's clock: one ration is 20 s of colony life, an egg is 2 rations.
const W=preload('res://src/World.gd')
const C=preload('res://src/Campaign.gd')
const Hunger=preload('res://src/Hunger.gd')
func _initialize() -> void:
	var s:=W.new()
	var per:=int(Hunger.SECONDS_PER_RATION)
	print('RATION seconds=%d  chapter_reward=%d rations  egg=%d rations' % [per, 3, 2])
	for ch in C.CHAPTERS:
		var pr:Array=C.progress(s,String(ch.id))
		print('CH %s need=%d have=%d pays=3 rations (%d s of colony)' % [String(ch.id), int(pr[1]), int(pr[0]), 3*per])
	for b in C.BOUNTIES:
		print('BOUNTY %s pays=%d rations' % [String(b.id), int(b.reward)])
	print('TOTAL chapters=%d bounties=%d chapter_pay_seconds=%d' % [C.CHAPTERS.size(), C.BOUNTIES.size(), 3*per])
	quit(0)
