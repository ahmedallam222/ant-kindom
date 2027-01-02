extends SceneTree
# Test-only: write the game's synthesised audio to WAV files so it can be listened to.
var game: Node
func _initialize() -> void:
	call_deferred('go')
func go() -> void:
	var out := OS.get_environment('OUT')
	var W = preload('res://src/World.gd')
	var s = W.new()
	s.p = Vector2(0.0, 12.0)
	s.inside = false
	s.zone = 0
	s.fx = 1
	s.lang = 'ar'
	s.seconds = 32.0
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	game.set_physics_process(false)
	game.set_process(false)
	for i in 10:
		game.update_scene(0.05)
	var aud = null
	var amb = null
	var st: Array = [game]
	while not st.is_empty():
		var n: Node = st.pop_back()
		for c in n.get_children():
			st.append(c)
		if n.get_script() != null:
			var f := String(n.get_script().resource_path).get_file()
			if f == 'Audio.gd': aud = n
			if f == 'Ambient.gd': amb = n
	for k in aud.sounds.keys():
		var w: AudioStreamWAV = aud.sounds[k]
		w.save_to_wav('%s/sfx_%s.wav' % [out, k])
		print('DUMP sfx_%s.wav %.2f s' % [k, float(w.data.size() / 2) / float(w.mix_rate)])
	# Let the beds settle at their real level for the garden by day, then dump them.
	for i in 240:
		amb.mix_scene(s, 1.0 / 60.0, false)
	for i in amb.beds.size():
		var b: AudioStreamPlayer = amb.beds[i]
		var w2: AudioStreamWAV = b.stream
		w2.save_to_wav('%s/bed_%d.wav' % [out, i])
		print('DUMP bed_%d.wav %.2f s at %.1f dB' % [i, w2.get_length(), b.volume_db])
	quit(0)
