extends SceneTree
const B = preload('res://src/BiomeRegistry.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	check(B.biome_at(Vector2(0, 0)) == 'garden', 'origin is garden')
	check(B.biome_at(Vector2(50, 0)) == 'lagoon', 'east core is lagoon')
	check(B.biome_at(Vector2(-32, 0)) == 'wilds', 'west core is wilds')
	check(B.biome_at(Vector2(100, 0)) == 'river', 'east expanded is river')
	check(B.biome_at(Vector2(20, 60)) == 'desert', 'south expanded is desert')
	check(B.biome_at(Vector2(-20, -60)) == 'forest', 'north expanded is forest')
	check(B.in_expanded(Vector2(100, 0)) and B.in_expanded(Vector2(20, 60)) and B.in_expanded(Vector2(-20, -60)), 'in_expanded true for new biomes')
	check(not B.in_expanded(Vector2(0, 0)), 'in_expanded false for core garden')

	var c := B.chunk_id(Vector2(35, -1))
	check(c == Vector2i(1, -1), 'chunk_id uses 32m grid')
	var ac := B.active_chunks(Vector2(0, 0), 1)
	check(ac.size() == 9, 'active_chunks(r=1) returns 3x3=9 chunks')
	check(ac.has(Vector2i(0, 0)), 'active_chunks includes center chunk')

	check(is_finite(B.height(Vector2(100, 0))) and is_finite(B.height(Vector2(20, 60))) and is_finite(B.height(Vector2(-20, -60))), 'heights are finite')
	check(B.height(Vector2(0, 0)) == 0.0, 'core height returns 0.0')

	var cl := B.clamp_world(Vector2(0, 0), Vector2(100, 0))
	check(cl == Vector2(100, 0), 'clamp_world allows seamless entry to river')
	var cl_out := B.clamp_world(Vector2(0, 0), Vector2(999, 999))
	check(cl_out.x <= B.WORLD_MAX.x and cl_out.y <= B.WORLD_MAX.y, 'clamp_world clamps outer bounds')

	check(B.biome_at(Vector2(140, 60)) == 'marsh', 'east-south expanded is marsh')
	check(B.biome_at(Vector2(-140, -60)) == 'cliff', 'north-west expanded is cliff')
	check(B.in_expanded(Vector2(140, 60)) and B.in_expanded(Vector2(-140, -60)), 'in_expanded true for marsh and cliff')
	check(is_finite(B.height(Vector2(140, 60))) and is_finite(B.height(Vector2(-140, -60))), 'marsh and cliff heights are finite')
	check(B.clamp_world(Vector2(115, 60), Vector2(140, 60)) == Vector2(140, 60), 'clamp_world allows marsh entry')
	check(B.clamp_world(Vector2(-115, -60), Vector2(-140, -60)) == Vector2(-140, -60), 'clamp_world allows cliff entry')
	check(B.BIOMES.has('marsh') and B.BIOMES.has('cliff'), 'BIOMES lists marsh and cliff')

	quit(1 if failures > 0 else 0)
