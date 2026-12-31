extends SceneTree
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	var ui = main.ui
	var w:Dictionary = ui.words()
	var keys:=w.keys()
	keys.sort()
	var f=FileAccess.open('/tmp/textdump.tsv',FileAccess.WRITE)
	for k in keys:
		var v=w[k]
		var ar:String = str(v[0]) if v is Array else str(v)
		f.store_line('%s\t%s' % [String(k), ar.replace('\n',' ')])
	f.close()
	print('TEXTDUMP keys=%d' % keys.size())
	quit(0)
