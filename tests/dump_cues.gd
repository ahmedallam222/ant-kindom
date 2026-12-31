extends SceneTree
const AudioMod=preload("res://src/Audio.gd")
func _initialize() -> void:
	var a:=AudioMod.new()
	for k in ['cue_hungry','cue_born','cue_thief']:
		var w:AudioStreamWAV=a._make(k)
		var f:=FileAccess.open('/tmp/%s.raw'%k, FileAccess.WRITE)
		f.store_buffer(w.data)
		f.close()
		print("%s samples=%d rate=%d" % [k, w.data.size()/2, w.mix_rate])
	a.free()
	quit(0)
