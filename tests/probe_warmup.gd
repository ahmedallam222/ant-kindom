extends SceneTree

const STEP: float = 1.0 / 60.0

var game: Node = null
var warm_node: Node = null
var frames_seen: int = 0


func _initialize() -> void:
	call_deferred("go")


func advance() -> void:
	var preview: float = float(game.get("preview"))
	game.set("preview", preview + STEP)
	game.call("_process", STEP)


func _on_frame() -> void:
	frames_seen += 1
	if frames_seen < 4:
		return
	if warm_node == null:
		print("WARM | node missing")
		quit(1)
		return
	var wc: Camera3D = warm_node.get("warm_camera") as Camera3D
	if wc != null:
		print("WARM | cam pos=%s current=%s cull=%d near=%.3f far=%.0f" % [str(wc.global_position), str(wc.current), wc.cull_mask, wc.near, wc.far])
	var pl: Array = warm_node.get("probes")
	if pl.size() > 0:
		var p0: Node3D = pl[0] as Node3D
		print("WARM | probe0 pos=%s layers=%d visible=%s in_frustum=%s" % [
			str(p0.global_position), (p0 as GeometryInstance3D).layers, str(p0.visible),
			str(wc.is_position_in_frustum(p0.global_position)) if wc != null else "n/a"])
	print("WARM | warmed=%s pending=%s probes=%s" % [
		str(warm_node.get("warmed")), str(warm_node.call("pending")), str((warm_node.get("probes") as Array).size())])
	var vp: SubViewport = warm_node.get("warm_viewport") as SubViewport
	if vp == null:
		print("WARM | viewport missing")
		quit(1)
		return
	var tex: ViewportTexture = vp.get_texture()
	if tex == null:
		print("WARM | texture missing")
		quit(1)
		return
	var img: Image = tex.get_image()
	if img == null:
		print("WARM | image null")
		quit(1)
		return
	var drawn: int = 0
	var sample: Color = img.get_pixel(img.get_width() / 2, img.get_height() / 2)
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.01:
				drawn += 1
	print("WARM | viewport %dx%d centre=(%.2f, %.2f, %.2f, %.2f) pixels_with_alpha=%d" % [
		img.get_width(), img.get_height(), sample.r, sample.g, sample.b, sample.a, drawn])
	quit(0)


func go() -> void:
	root.size = Vector2i(960, 540)
	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	game = scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(960, 540)
	for _i in range(30):
		advance()
	for ch in game.get_children():
		var scr: Script = ch.get_script() as Script
		if scr != null and scr.resource_path == "res://src/Warmup.gd":
			warm_node = ch
			break
	print("WARM | found=%s" % str(warm_node != null))
	process_frame.connect(_on_frame)
