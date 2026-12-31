extends Node
## A small round-robin voice pool with procedurally synthesised sound effects.

const VOICES := 6
const STEP_VARIANTS := 5   # distinct footstep samples, chosen at random per step
const BASE_DB := -12.0

var voices: Array[AudioStreamPlayer] = []
var sounds: Dictionary = {}
var _next := 0
var _muted := false
var _gain := 1.0
var _step_dist := 0.0
var _step_gap := 0.0
var _played_at: Array[int] = []
var _play_tick := 0
var _step_keys: Array[String] = ['step']


func setup() -> void:
	if not voices.is_empty():
		return
	var keys: Array[String] = ["pop", "web", "bell", "chime", "water", "croak", "echo_sfx", "step", "step2", "step3", "step4", "step5", "cue_hungry", "cue_born", "cue_thief"]
	for key in keys:
		sounds[key] = _make(key)
	for n in range(2, STEP_VARIANTS + 1):
		_step_keys.append('step%d' % n)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = BASE_DB + linear_to_db(_gain)
		add_child(voice)
		voices.append(voice)
		_played_at.append(0)


func play(key: String) -> void:
	if _muted or voices.is_empty():
		return
	var sound_key := key
	if sound_key == 'step':
		# One sample on repeat reads as a machine gun, so each step picks one of five takes.
		sound_key = _step_keys[randi() % _step_keys.size()]
	if not sounds.has(sound_key):
		sound_key = "pop"
	var trim := 0.0
	match sound_key:
		"step":
			trim = -16.0
		"water":
			trim = -3.0
		"croak":
			trim = -4.0
		"echo_sfx":
			trim = -6.0
	var chosen := -1
	for offset in voices.size():
		var candidate := (_next + offset) % voices.size()
		if not voices[candidate].playing:
			chosen = candidate
			break
	if chosen == -1:
		chosen = 0
		for i in range(1, voices.size()):
			if _played_at[i] < _played_at[chosen]:
				chosen = i
	var voice: AudioStreamPlayer = voices[chosen]
	voice.stop()
	voice.stream = sounds[sound_key] as AudioStreamWAV
	voice.volume_db = BASE_DB + linear_to_db(_gain) + trim
	# Pitch and level wander a little too, so consecutive steps never sound identical.
	if sound_key.begins_with('step'):
		voice.pitch_scale = randf_range(0.93, 1.07)
		voice.volume_db += randf_range(-1.5, 1.5)
	else:
		voice.pitch_scale = 1.0
	_play_tick += 1
	_played_at[chosen] = _play_tick
	_next = (chosen + 1) % voices.size()
	voice.play()


func playing_count() -> int:
	var count := 0
	for voice in voices:
		if voice.playing:
			count += 1
	return count


func stop_all() -> void:
	for voice in voices:
		voice.stop()
	_step_dist = 0.0
	_step_gap = 0.0


func set_muted(on: bool) -> void:
	if _muted == on:
		return
	_muted = on
	if _muted:
		stop_all()


func set_gain(linear: float) -> void:
	_gain = clampf(linear, 0.0, 1.0)
	for voice in voices:
		voice.volume_db = BASE_DB + linear_to_db(_gain)


func steps(dt: float, speed: float, grounded: bool) -> bool:
	if not grounded or speed < 0.4:
		_step_dist = 0.0
		return false
	_step_dist += speed * dt
	_step_gap -= dt
	if _step_dist >= 0.9 and _step_gap <= 0.0:
		_step_dist = 0.0
		_step_gap = 0.18 + randf() * 0.14
		return true
	return false


func _make(key: String) -> AudioStreamWAV:
	var wav:=AudioStreamWAV.new()
	wav.mix_rate=22050
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	var b:=PackedByteArray()
	var samples:=1400 if key.begins_with('step') else (33075 if key in ['chime','bell'] else (26460 if key.begins_with('cue_') else 10000))
	b.resize(samples*2)
	var previous_noise:=0.0
	for i in samples:
		var t:=i/22050.0
		var v:float=sin(TAU*(730*t+80*t*t))*exp(-8*t)+0.5*sin(1095*TAU*t)*exp(-10*t)
		if key=='chime':
			v=(sin(TAU*660*t)+.38*sin(TAU*1325*t)+.18*sin(TAU*1813*t))*exp(-3.9*t)
		if key=='bell':
			v=(sin(TAU*523*t)+.5*sin(TAU*1046*t)+.25*sin(TAU*1568*t))*exp(-2.8*t)
		if key=='web': v=sin((144+18*sin(t*45))*TAU*t)*exp(-6*t)
		if key=='water': v=sin(TAU*(510*t+340*t*t))*exp(-12*t)+0.45*sin(TAU*890*t)*exp(-8*t)
		if key=='croak': v=(sin(TAU*(96*t+sin(31*t)*0.37))+0.45*sin(205*t*TAU))*absf(sin(t*24))*exp(-4*t)
		if key=='echo_sfx':
			v=sin(273*TAU*t)*exp(-19*t)
			for delay in [0.11,0.23,0.34]:
				if t>delay: v+=0.49*sin(557*TAU*(t-delay))*exp(-26*(t-delay))
		if key=='pop': v=sin(TAU*(365*t-270*t*t))*exp(-31*t)
		# The three cues are the ones that tell the player something happened before they see it, so
		# they are longer than an effect and shaped to be recognised on a phone speaker: the hunger
		# cue falls, the birth cue rises, the thief cue is a low pulse that does not resolve.
		# The trailing gain on each one is set so the cue peaks about 8 dB above the music bed, which
		# sits at -18: a cue that lands under the bed is a cue the player never hears.
		if key=='cue_hungry':
			var f:float=232.0-58.0*minf(t,1.2)
			v=(0.55*sin(TAU*f*t)+0.22*sin(TAU*f*0.5*t))*minf(t*12.0,1.0)*exp(-1.7*t)*2.33
		if key=='cue_born':
			var g:float=523.0 if t<0.16 else 784.0
			v=(0.5*sin(TAU*g*t)+0.18*sin(TAU*g*2.0*t))*minf(t*40.0,1.0)*exp(-4.2*t)*2.70
		if key=='cue_thief':
			v=(0.62*sin(TAU*104.0*t)+0.2*sin(TAU*155.0*t))*absf(sin(TAU*3.1*t))*minf(t*18.0,1.0)*exp(-1.9*t)*2.04
		if key.begins_with('step'):
			var variant: int = int(key.substr(4)) if key.length() > 4 else 1
			var freq: float = [85.0, 96.0, 74.0, 90.0, 79.0][variant - 1]
			var decay: float = [900.0, 780.0, 1150.0, 1000.0, 860.0][variant - 1]
			var thump: float = [0.75, 0.62, 0.85, 0.70, 0.80][variant - 1]
			var noise:=randf_range(-1.0,1.0)
			var high_noise:=noise-previous_noise
			previous_noise=noise
			v=(thump*sin(TAU*freq*t)*exp(-75.0*t)+0.45*high_noise*exp(-decay*t))*(9000.0/19500.0)
		b.encode_s16(i*2,int(v*19500))
	wav.data=b
	return wav
