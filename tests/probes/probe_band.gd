extends SceneTree

const STEP: float = 1.0 / 60.0

var game: Node = null
var frames_seen: int = 0
var shot_path: String = ""


func _initialize() -> void:
	call_deferred("go")


func advance() -> void:
	var preview: float = float(game.get("preview"))
	game.set("preview", preview + STEP)
	game.call("_process", STEP)


func _on_frame() -> void:
	frames_seen += 1
	if frames_seen < 3:
		return
	var img: Image = root.get_texture().get_image()
	if img == null:
		if frames_seen < 12:
			return
		print("BAND | image=null")
		quit(1)
		return
	var sx: int = 470
	var sy: int = 268
	var st: String = OS.get_environment("SAMPLE")
	if not st.is_empty():
		var parts: PackedStringArray = st.split(",")
		if parts.size() >= 2:
			sx = parts[0].to_int()
			sy = parts[1].to_int()
	var px: Color = img.get_pixel(sx, sy)
	print("BAND | pixel(%d,%d) = (%.0f, %.0f, %.0f)" % [sx, sy, px.r * 255.0, px.g * 255.0, px.b * 255.0])
	img.save_png(shot_path)
	quit(0)


func go() -> void:
	var w: int = 960
	var h: int = 540
	root.size = Vector2i(w, h)

	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	if scene == null:
		print("BAND | no scene")
		quit(1)
		return
	game = scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	for _i in range(40):
		advance()

	var kids: Array[Node] = []
	for ch in game.get_children():
		kids.append(ch)
	print("BAND | game children: %d" % kids.size())
	for i in range(kids.size()):
		print("BAND |   [%d] %s class=%s" % [i, str(kids[i].name), kids[i].get_class()])

	var hide_text: String = OS.get_environment("HIDE")
	if not hide_text.is_empty():
		for part: String in hide_text.split(","):
			var idx: int = part.to_int()
			if idx >= 0 and idx < kids.size():
				if kids[idx] is Node3D:
					(kids[idx] as Node3D).visible = false
				elif kids[idx] is CanvasItem:
					(kids[idx] as CanvasItem).visible = false
				print("BAND | hid [%d] %s" % [idx, str(kids[idx].name)])

	var sub_text: String = OS.get_environment("SUB")
	if not sub_text.is_empty() and kids.size() > 6:
		var parts: PackedStringArray = sub_text.split(",")
		if parts.size() >= 2:
			var lo: int = parts[0].to_int()
			var hi: int = parts[1].to_int()
			var parent_node: Node = kids[6]
			var sub_kids: Array[Node] = []
			for ch in parent_node.get_children():
				sub_kids.append(ch)
			print("BAND | sub children of %s: %d, hiding %d..%d" % [str(parent_node.name), sub_kids.size(), lo, hi])
			for i in range(maxi(0, lo), mini(hi + 1, sub_kids.size())):
				var sk: Node = sub_kids[i]
				for node2 in sk.find_children("*", "MeshInstance3D", true, false):
					(node2 as MeshInstance3D).layers = 0
				if sk is MeshInstance3D:
					(sk as MeshInstance3D).layers = 0

	if OS.get_environment("INFO") == "1" and kids.size() > 6:
		var n6: Node = kids[6]
		var scr: Script = n6.get_script() as Script
		print("INFO | node6 class=%s name=%s script_path=%s children=%d" % [n6.get_class(), str(n6.name), scr.resource_path if scr != null else "none", n6.get_child_count()])
		for ch in n6.get_children():
			if ch is MultiMeshInstance3D:
				var mm: MultiMeshInstance3D = ch as MultiMeshInstance3D
				var mname: String = "null"
				var texp: String = "none"
				if mm.material_override is StandardMaterial3D:
					var t: Texture2D = (mm.material_override as StandardMaterial3D).albedo_texture
					if t != null:
						texp = t.resource_path
				if mm.multimesh != null and mm.multimesh.mesh != null:
					mname = mm.multimesh.mesh.get_class()
				print("INFO |   MMI %s instances=%d mesh=%s tex=%s" % [str(mm.name), mm.multimesh.instance_count if mm.multimesh != null else -1, mname, texp])
		var counts: Dictionary = {}
		for ch in n6.get_children():
			var key: String = ch.get_class() + "|" + str(ch.get_script())
			counts[key] = int(counts.get(key, 0)) + 1
		for k: String in counts.keys():
			print("INFO |   %d x %s" % [int(counts[k]), k])

	if OS.get_environment("KILLTEX") == "1" and kids.size() > 6:
		var killed: int = 0
		for ch in kids[6].get_children():
			if ch is MultiMeshInstance3D:
				var mm2: MultiMeshInstance3D = ch as MultiMeshInstance3D
				if mm2.material_override is StandardMaterial3D:
					var t2: Texture2D = (mm2.material_override as StandardMaterial3D).albedo_texture
					if t2 != null and t2.resource_path.is_empty():
						mm2.layers = 0
						killed += 1
		print("INFO | killed %d warmup quads with generated textures" % killed)

	var tag: String = OS.get_environment("TAG")
	if tag.is_empty():
		tag = "band"
	shot_path = "/downloads/%s.png" % tag
	process_frame.connect(_on_frame)
