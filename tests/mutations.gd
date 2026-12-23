extends SceneTree
const W = preload('res://src/World.gd')
const M = preload('res://src/Mutations.gd')
const E = preload('res://src/Expedition.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _fund(s: W) -> void:
	s.expedition.banked = {'golden_nectar': 12, 'rare_chitin': 12, 'spider_silk': 12, 'royal_jelly': 12}
func _initialize() -> void:
	var d := M.make()
	check(M.valid(d), 'default Mutations state is valid')
	check(not M.valid({}), 'valid() rejects empty dict')

	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.p = Vector2(-52, -36)
	s.face = Vector2(-1, 0)
	check(not M.unlock(s, 'mandibles'), 'unlock fails without banked loot')
	_fund(s)
	check(M.unlock(s, 'mandibles') and int(s.mutations.mandibles) == 1, 'crushing mandibles unlock from banked loot')
	check(M.bite_mult(s) > 1.2, 'mandibles raise bite damage')
	check(M.armor_break(s) > 0.0, 'mandibles grant armor break')

	check(M.unlock(s, 'acid') and int(s.mutations.acid) == 1, 'formic acid gland unlocks')
	s.ecology['js_active'] = true
	s.ecology['js_hp'] = 36.0
	s.ecology['js_x'] = -52.0
	s.ecology['js_z'] = -36.0
	s.p = Vector2(-50.4, -36.0)
	s.face = Vector2(-1, 0)
	var spray: Dictionary = M.spray(s)
	check(bool(spray.ok), 'acid spray fires when unlocked')
	check(float(s.mutations.acid_cd) > 0.0, 'acid spray starts cooldown')
	check(String(spray.hit) == 'spider' or float(s.ecology.js_hp) < 36.0, 'acid spray hits a nearby foe')
	check(not bool(M.spray(s).ok), 'acid spray respects cooldown')
	check(float(s.mutations.acid_dot) > 0.0, 'acid applies a damage-over-time timer')
	var hp_after_spray := float(s.ecology.js_hp)
	M.step(s, 0.5, true)
	check(float(s.ecology.js_hp) < hp_after_spray, 'acid DoT continues to damage the sprayed foe')

	check(M.unlock(s, 'claws') and int(s.mutations.claws) == 1, 'climber claws unlock')
	check(M.climb_mult(s) > 1.2, 'claws speed vertical climbing')
	check(M.stamina_bonus(s) > 0.0 and M.dodge_bonus(s) > 0.0, 'swift carapace raises stamina and dodge')

	check(M.unlock(s, 'guard') and int(s.mutations.caste_guard) == 1, 'heavy guard caste unlocks')
	check(M.unlock(s, 'scout') and int(s.mutations.caste_scout) == 1, 'fast scout carrier caste unlocks')
	check(M.unlock(s, 'medic') and int(s.mutations.caste_medic) == 1, 'medic/nurse caste unlocks')
	check(M.haul_speed_mult(s) > 1.0, 'scout carriers haul faster')
	check(M.guard_damage(s) > 0.0, 'heavy guards add frontline damage')
	s.hp = 70.0
	M.step(s, 1.0, true)
	check(s.hp > 70.0, 'medic ants gradually heal the player')

	s.mutations.acid_cd = 0.0
	s.mutations.spray_t = 0.0
	s.acid_spray()
	check(float(s.mutations.spray_t) > 0.0, 'World.acid_spray is wired')

	check(M.valid(s.mutations), 'Mutations valid after unlocks')
	var blob := var_to_bytes(s.mutations)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and M.valid(copy), 'Mutations var_to_bytes round-trip')
	var legacy := W.new()
	legacy.restore({})
	check(legacy.mutations is Dictionary and M.valid(legacy.mutations), 'restore defaults mutations')
	quit(1 if failures > 0 else 0)
