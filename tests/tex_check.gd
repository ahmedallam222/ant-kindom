extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	var ok: Array = []
	var bad: Array = []
	walk("res://assets/materials/pbr_library/materials/", ok, bad)
	print("TEX | loaded=%d failed=%d" % [ok.size(), bad.size()])
	for i in range(mini(bad.size(), 10)):
		print("TEX | FAIL " + bad[i])
	quit(0)

func walk(path: String, ok: Array, bad: Array) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		print("TEX | open_failed " + path)
		return
	dir.list_dir_begin()
	while true:
		var entry: String = dir.get_next()
		if entry == "":
			break
		if entry == "." or entry == "..":
			continue
		if dir.current_is_dir():
			walk(path + entry + "/", ok, bad)
		elif entry.ends_with(".jpg"):
			var tex: Texture2D = load(path + entry) as Texture2D
			if tex == null or tex.get_width() == 0:
				bad.append(path + entry)
			else:
				ok.append(path + entry)
	dir.list_dir_end()
