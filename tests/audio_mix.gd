extends SceneTree

const Audio=preload('res://src/Audio.gd')

var passed: int = 0
var fails: int = 0

func _initialize():
	call_deferred('go')

func check(ok: bool, msg: String) -> void:
	if ok:
		passed += 1
		print('PASS | ' + msg)
	else:
		fails += 1
		print('FAIL | ' + msg)

func go() -> void:
	var audio: Audio = Audio.new()
	root.add_child(audio)
	audio.setup()

	var keys: Array[String] = ['pop','web','bell','chime','water','croak','echo_sfx','step']
	for key: String in keys:
		var stream: AudioStream = audio.sounds[key]
		check(stream != null and stream.get_length() > 0.0, 'nonempty stream: ' + key)
	print('AUDIO | voices=%d chime_len=%.3f step_len=%.3f' % [audio.voices.size(), audio.sounds['chime'].get_length(), audio.sounds['step'].get_length()])

	audio.play('chime')
	for i in range(3):
		await process_frame
	audio.play('pop')
	for i in range(3):
		await process_frame
	check(audio.playing_count() >= 2, 'short sound does not cut the long one')
	print('AUDIO | overlap=%d' % [audio.playing_count()])

	audio.set_muted(true)
	audio.play('bell')
	for i in range(2):
		await process_frame
	check(audio.playing_count() == 0, 'muted audio stays silent')
	audio.set_muted(false)

	var step_count: int = 0
	var last_step: int = -1
	var min_gap: int = 1000000
	for frame: int in range(120):
		if audio.steps(1.0/60.0, 2.0, true):
			step_count += 1
			if last_step >= 0:
				min_gap = mini(min_gap, frame - last_step)
			last_step = frame
	check(step_count >= 3 and step_count <= 5, 'walking cadence produces 3 to 5 steps')
	check(min_gap >= 10, 'consecutive steps are at least 10 frames apart')

	var standing_silent: bool = true
	for i in range(30):
		if audio.steps(1.0/60.0, 0.0, true):
			standing_silent = false
	check(standing_silent, 'standing still never steps')

	var airborne_silent: bool = true
	for i in range(30):
		if audio.steps(1.0/60.0, 2.0, false):
			airborne_silent = false
	check(airborne_silent, 'airborne never steps')
	print('AUDIO | steps=%d min_gap=%d' % [step_count, min_gap])

	print('audio_mix: %d passed, %d failed' % [passed, fails])
	quit(1 if fails > 0 else 0)
