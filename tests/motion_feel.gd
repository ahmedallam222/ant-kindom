extends SceneTree

const CRITTER := preload('res://src/Critter.gd')
const DASH_DUST := preload('res://src/DashDust.gd')

var failed := 0
var passed := 0


## Records a single test result.
func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print('PASS | ', label)
	else:
		failed += 1
		print('FAIL | ', label)


func _initialize() -> void:
	call_deferred('go')


## Runs all motion-feel checks and quits with a failure status if needed.
func go() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var a := CRITTER.new()
	holder.add_child(a)
	a.setup('player')

	a.set_attention(Vector3(2.0, 0.3, -1.0), 1.0)
	for i in range(12):
		a.pose((float(i) + 1.0) / 60.0, 0.0, false, 0.0)
	check(a.head_yaw() < -0.05, 'head yaw follows attention target')

	a.clear_attention()
	for i in range(20):
		a.pose((float(i) + 13.0) / 60.0, 0.0, false, 0.0)
	check(absf(a.head_yaw()) < 0.03, 'clearing attention restores idle head yaw')

	var dust := DASH_DUST.new()
	holder.add_child(dust)
	dust.setup()
	for _i in range(40):
		dust.step(1.0 / 60.0, Vector3.ZERO, 1.6, true)
	check(dust.active_count() <= DASH_DUST.COUNT and dust.active_count() > 0, 'dash dust respects cap while emitting')

	var slow_dust := DASH_DUST.new()
	holder.add_child(slow_dust)
	slow_dust.setup()
	for _i in range(60):
		slow_dust.step(1.0 / 60.0, Vector3.ZERO, 0.1, true)
	check(slow_dust.active_count() == 0, 'dash dust stays silent when slow')

	var air_dust := DASH_DUST.new()
	holder.add_child(air_dust)
	air_dust.setup()
	for _i in range(60):
		air_dust.step(1.0 / 60.0, Vector3.ZERO, 1.6, false)
	check(air_dust.active_count() == 0, 'dash dust stays silent when airborne')

	for _i in range(60):
		dust.step(1.0 / 60.0, Vector3.ZERO, 0.0, true)
	check(dust.active_count() == 0, 'dash dust particles expire')

	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	check(is_equal_approx(game.hero_hitstop(0.016, 0.0), 1.0), 'hit-stop is inactive without a bite')
	check(is_equal_approx(game.hero_hitstop(0.016, 0.6), 0.15), 'hit-stop starts on bite rising edge')
	var hitstop_scale := 1.0
	for _i in range(6):
		hitstop_scale = game.hero_hitstop(0.016, 0.6)
	check(is_equal_approx(hitstop_scale, 1.0), 'hit-stop expires after its window')

	game.free()
	holder.free()
	print('motion_feel: ', passed, ' passed, ', failed, ' failed')
	quit(1 if failed > 0 else 0)
