extends SceneTree
## Measures the music and the cues as they actually come out of the mixer, not on paper.
##
## The beds are only loaded when the display server is not headless, so this has to run under xvfb.
## The audio driver can stay dummy: the mixer still processes the buses, and AudioEffectCapture reads
## the master bus after everything has been summed, which is exactly the signal a player hears.
##
## Run: xvfb-run -a godot --path . --audio-driver Dummy --script tests/music_in_game.gd

var cap: AudioEffectCapture
var music: Node
var main: Node

func _initialize() -> void:
	main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 30: await process_frame
	main.command('slot0')
	for i in 60: await process_frame
	music = main.get('music')
	cap = AudioEffectCapture.new()
	cap.buffer_length = 6.0
	AudioServer.add_bus_effect(0, cap)
	AudioServer.set_bus_mute(0, false)
	AudioServer.set_bus_volume_db(0, 0.0)
	await _settle(2.5)
	var bed := _window(1.5)
	print("BED bed=%s peak=%.4f rms=%.4f" % [music.call('audible_bed'), bed[0], bed[1]])
	# The hunger cue, played through the same path the game uses.
	main.audio.play('cue_hungry')
	var cue := _window(1.4)
	print("CUE peak=%.4f rms=%.4f" % [cue[0], cue[1]])
	var bed_db: float = 20.0 * log(bed[0]) / log(10.0) if bed[0] > 0.0 else -120.0
	var cue_db: float = 20.0 * log(cue[0]) / log(10.0) if cue[0] > 0.0 else -120.0
	print("RESULT cue is %.1f dB above the bed (cue %.1f dBFS, bed %.1f dBFS)" % [cue_db - bed_db, cue_db, bed_db])
	# And the loop: run long enough for the bed to wrap, then look for a step at the seam.
	print("BEDLEN %.1f s" % (music.get('players')['nest'] as AudioStreamPlayer).stream.get_length())
	quit(0)

func _settle(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await process_frame
		t += 1.0 / 60.0
		cap.clear_buffer()

## Peak and rms of the last `seconds` of captured audio, read as mono (the mix is centred).
func _window(seconds: float) -> Array:
	var frames := int(seconds * 44100.0)
	var got := PackedVector2Array()
	while cap.get_frames_available() > 0:
		got.append_array(cap.get_buffer(cap.get_frames_available()))
	if got.size() > frames:
		got = got.slice(got.size() - frames)
	var peak := 0.0
	var sum := 0.0
	for v in got:
		var a: float = absf((v.x + v.y) * 0.5)
		peak = maxf(peak, a)
		sum += a * a
	var rms: float = sqrt(sum / maxf(1.0, float(got.size())))
	return [peak, rms]
