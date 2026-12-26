extends SceneTree

var fails:int = 0

func check(ok:bool, msg:String) -> void:
	if ok:
		print("PASS | " + msg)
	else:
		print("FAIL | " + msg)
		fails += 1

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	walk_dir("res://src")
	print("TOTAL fails=%d" % fails)
	quit(1 if fails > 0 else 0)

func walk_dir(path:String) -> void:
	var dir:DirAccess = DirAccess.open(path)
	if dir == null:
		check(false, path + ":0 unable to open directory")
		return
	dir.list_dir_begin()
	var entry:String = dir.get_next()
	while entry != "":
		var full_path:String = path.path_join(entry)
		if dir.current_is_dir():
			walk_dir(full_path)
		elif entry.ends_with(".gdshader"):
			scan_shader(full_path)
		entry = dir.get_next()
	dir.list_dir_end()

func is_alpha_assignment(line:String) -> bool:
	var stripped:String = line.strip_edges()
	if stripped.begins_with("//") or not stripped.begins_with("ALPHA"):
		return false
	var remainder:String = stripped.substr(5).strip_edges()
	return remainder.begins_with("=") and not remainder.begins_with("==")

func scan_shader(path:String) -> void:
	var file:FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		check(false, path + ":0 unable to read file")
		return
	var text:String = file.get_as_text()
	var lines:PackedStringArray = text.split("\n")
	var writes_depth_always:bool = false
	for line:String in lines:
		if line.contains("render_mode") and line.contains("depth_draw_always"):
			writes_depth_always = true
			break
	if not writes_depth_always:
		check(true, path + " (skipped: no depth_draw_always)")
		return

	var failures_before:int = fails
	var uses_depth_texture:bool = text.contains("hint_depth_texture")
	var first_alpha_line:int = -1
	var first_alpha_text:String = ""

	for index:int in range(lines.size()):
		var line:String = lines[index]
		if not is_alpha_assignment(line):
			continue
		if first_alpha_line == -1:
			first_alpha_line = index + 1
			first_alpha_text = line.strip_edges()

		var last_close:int = line.rfind(")")
		if last_close >= 0:
			var trailing:String = line.substr(last_close + 1).strip_edges()
			if trailing.begins_with("*") and trailing.substr(1).strip_edges() != "":
				check(false, "%s:%d %s | ALPHA must not have a trailing multiplier" % [path, index + 1, line.strip_edges()])

	if uses_depth_texture and first_alpha_line >= 0:
		check(false, "%s:%d %s | hint_depth_texture must not be combined with an ALPHA assignment when depth_draw_always is used" % [path, first_alpha_line, first_alpha_text])

	if fails == failures_before:
		check(true, path)
