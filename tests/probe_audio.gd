extends SceneTree
# Test-only: does the audio chain actually produce sound, and where does it go quiet?
var game: Node
func _initialize() -> void:
	call_deferred('go')
func go() -> void:
	var W = preload('res://src/World.gd')
	var s = W.new()
	s.p = Vector2(0.0, 12.0)
	s.face = Vector2(0.0, -1.0)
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
	for i in 20:
		game.update_scene(0.05)
	var aud = game.get_node_or_null('Audio')
	if aud == null:
		var st: Array = [game]
		while not st.is_empty():
			var n: Node = st.pop_back()
			for c in n.get_children():
				st.append(c)
			if n.get_script() != null and String(n.get_script().resource_path).get_file() == 'Audio.gd':
				aud = n
	print('AUDIO node=%s voices=%d sounds=%s' % [str(aud.name) if aud != null else 'NONE', aud.voices.size() if aud != null else -1, str(aud.sounds.keys()) if aud != null else '[]'])
	for k in aud.sounds.keys():
		var w: AudioStreamWAV = aud.sounds[k]
		print('AUDIO   %-9s %.2f s  %d bytes  loop=%d' % [k, float(w.data.size() / 2) / float(w.mix_rate), w.data.size(), w.loop_mode])
	# The real gate the game uses for footsteps.
	var plays := 0
	for i in 180:
		if aud.steps(1.0 / 60.0, 2.4, true):
			plays += 1
	print('AUDIO footsteps in 3 s walking at 2.4 m/s: %d' % plays)
	var plays_zone1: int = 0
	var grounded_forest: bool = not s.inside and not s.deep and s.zone == 0 and not s.lake.riding and not s.atlas.sea.active and not bool(s.life.get('flying', false))
	print('AUDIO grounded at spawn (zone=%d): %s | inside=%s deep=%s lake_riding=%s sea=%s flying=%s' % [s.zone, str(grounded_forest), str(s.inside), str(s.deep), str(s.lake.riding), str(s.atlas.sea.active), str(s.life.get('flying', false))])
	# Ambient beds
	var amb = null
	var st2: Array = [game]
	while not st2.is_empty():
		var n2: Node = st2.pop_back()
		for c2 in n2.get_children():
			st2.append(c2)
		if n2.get_script() != null and String(n2.get_script().resource_path).get_file() == 'Ambient.gd':
			amb = n2
	if amb != null:
		print('AUDIO ambient beds=%d' % amb.beds.size())
		for b in amb.beds:
			print('AUDIO   bed playing=%s vol=%.1f dB loop=%d len=%.2f s' % [str(b.playing), b.volume_db, b.stream.loop_mode, b.stream.get_length()])
		for z in [0, 1, 2, 5, 6]:
			s.zone = z
			amb.mix_scene(s, 0.016, false)
			var vs: PackedStringArray = PackedStringArray()
			for b in amb.beds:
				vs.append('%.1f' % b.volume_db)
			print('AUDIO zone %d -> bed dB %s' % [z, ', '.join(vs)])
	quit(0)
