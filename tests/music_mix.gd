extends SceneTree
const AudioMod=preload('res://src/Audio.gd')
const MusicMod=preload('res://src/Music.gd')
func _peak(w:AudioStreamWAV) -> float:
	var b: PackedByteArray = w.data
	var m:=0
	var i:=0
	while i+1 < b.size():
		var v:=b.decode_s16(i)
		if absi(v)>m: m=absi(v)
		i+=2
	return float(m)/32768.0
func _initialize() -> void:
	var a:=AudioMod.new()
	for k in ['cue_hungry','cue_born','cue_thief','bell','pop']:
		var w:AudioStreamWAV=a._make(k)
		var p:=_peak(w)
		print("%s peak %.3f (%.1f dBFS) -> in game %.1f dBFS" % [k,p,20.0*log(p)/log(10.0),20.0*log(p)/log(10.0)+a.BASE_DB])
	print("music bed level %.1f dB, bed peak in the file is about -2 dBTP" % MusicMod.LEVEL_DB)
	# The beds are only ever loaded inside Music._ready, which returns early under the headless
	# display server, so nothing else in CI would notice a bed that stopped importing.
	for key: String in MusicMod.BEDS:
		var st: AudioStream = load(MusicMod.BEDS[key])
		var good: bool = st is AudioStreamOggVorbis and (st as AudioStreamOggVorbis).get_length() > 100.0
		print("bed %s: %s, %.1f s, %s" % [key, "loaded" if st != null else "MISSING", (st as AudioStreamOggVorbis).get_length() if st is AudioStreamOggVorbis else 0.0, "OK" if good else "BAD"])
	a.free()
	quit(0)
