extends SceneTree

## Diagnostic: where is the player camera, where is the hero node, and are they the same thing
## the renderer draws. Prints, never asserts. Test-only.

const STEP: float = 1.0 / 60.0

var game: Node = null
var sim: Object = null


func _initialize() -> void:
	call_deferred("go")


func advance() -> void:
	var preview: float = float(game.get("preview"))
	game.set("preview", preview + STEP)
	game.call("_process", STEP)


func go() -> void:
	root.size = Vector2i(960, 540)
	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	game = scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(960, 540)
	game.call("command", "slot0")
	if ui != null:
		ui.set("mode", "play")
	game.set("suspended", false)
	sim = game.get("s") as Object
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)
	sim.set("cargo", "")
	sim.set("p", Vector2(9.0, 4.0))
	sim.call("tick", STEP, Vector2.ZERO, false, 0.0)

	var settle: int = 45
	var settle_text: String = OS.get_environment("SETTLE")
	if not settle_text.is_empty():
		settle = settle_text.to_int()
	for _i in range(settle):
		advance()

	# Main owns the gameplay camera as `cam`; the warm-up probes have their own Camera3D inside a
	# SubViewport, and it also reports current=true, so a scene-wide search finds the wrong one.
	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("D | no current camera")
		quit(1)
		return

	print("D | cam path=%s pos=(%.2f, %.2f, %.2f) current=%s fov=%.1f near=%.3f far=%.1f" % [
		str(cam.get_path()), cam.global_position.x, cam.global_position.y, cam.global_position.z,
		str(cam.current), cam.fov, cam.near, cam.far])
	var fwd: Vector3 = -cam.global_transform.basis.z
	print("D | cam forward=(%.2f, %.2f, %.2f) look_target=pos+forward" % [fwd.x, fwd.y, fwd.z])
	print("D | sim p=%s zone=%d inside=%s deep=%s" % [str(sim.get("p")), int(sim.get("zone")), str(sim.get("inside")), str(sim.get("deep"))])

	var actors_value: Variant = game.get("actors")
	if actors_value is Dictionary:
		var actors: Dictionary = actors_value as Dictionary
		print("D | actors count=%d" % actors.size())
		for key in actors.keys():
			var node: Node = actors[key] as Node
			if node == null or not is_instance_valid(node):
				continue
			var n3: Node3D = node as Node3D
			var gpos: Vector3 = n3.global_position if n3 != null else Vector3.ZERO
			var in_frustum: bool = cam.is_position_in_frustum(gpos) if n3 != null else false
			print("D | actor id=%s path=%s visible=%s pos=(%.2f, %.2f, %.2f) dist_to_cam=%.2f in_frustum=%s" % [
				str(key), str(node.get_path()), str(n3.visible if n3 != null else false),
				gpos.x, gpos.y, gpos.z, cam.global_position.distance_to(gpos), str(in_frustum)])

	var hero: Node = null
	if actors_value is Dictionary:
		hero = (actors_value as Dictionary).get("hero", null) as Node
	if hero == null:
		print("D | hero null")
		quit(0)
		return
	var h3: Node3D = hero as Node3D
	print("D | hero path=%s visible=%s visible_in_tree=%s local=(%.2f, %.2f, %.2f) global=(%.2f, %.2f, %.2f)" % [
		str(hero.get_path()), str(h3.visible), str(h3.is_visible_in_tree()),
		h3.position.x, h3.position.y, h3.position.z,
		h3.global_position.x, h3.global_position.y, h3.global_position.z])
	print("D | hero parent=%s parent_global=(%.2f, %.2f, %.2f)" % [
		str(h3.get_parent().name), (h3.get_parent() as Node3D).global_position.x,
		(h3.get_parent() as Node3D).global_position.y, (h3.get_parent() as Node3D).global_position.z])
	var sp: Vector2 = cam.unproject_position(h3.global_position)
	print("D | hero screen pos=(%.1f, %.1f) of (%d, %d)" % [sp.x, sp.y, root.size.x, root.size.y])
	var body: Node = hero.find_child("Ant_Body", true, false)
	if body is MeshInstance3D:
		var mi2: MeshInstance3D = body as MeshInstance3D
		var aabb: AABB = mi2.get_aabb()
		var world_aabb: AABB = mi2.global_transform * aabb
		print("D | Ant_Body local_aabb size=(%.3f, %.3f, %.3f) world_aabb size=(%.3f, %.3f, %.3f) center_screen=(%.1f, %.1f)" % [
			aabb.size.x, aabb.size.y, aabb.size.z,
			world_aabb.size.x, world_aabb.size.y, world_aabb.size.z,
			cam.unproject_position(world_aabb.get_center()).x, cam.unproject_position(world_aabb.get_center()).y])
	print("D | cam.distance_to(hero)=%.2f hero_in_frustum=%s" % [
		cam.global_position.distance_to(h3.global_position), str(cam.is_position_in_frustum(h3.global_position))])
	var meshes: Array = hero.find_children("*", "MeshInstance3D", true, false)
	print("D | hero mesh count=%d" % meshes.size())
	var shown: int = 0
	for m in meshes:
		var mi: MeshInstance3D = m as MeshInstance3D
		if mi == null:
			continue
		if not mi.is_visible_in_tree():
			continue
		print("D | hero mesh path=%s global=(%.2f, %.2f, %.2f) in_frustum=%s" % [
			str(mi.get_path()), mi.global_position.x, mi.global_position.y, mi.global_position.z,
			str(cam.is_position_in_frustum(mi.global_position))])
		shown += 1
		if shown >= 4:
			break
	print("D | hero visible meshes listed=%d" % shown)
	print("D | game.hero=%s" % str(game.get("hero")))
	frames_seen = 0
	process_frame.connect(_on_frame)


var frames_seen: int = 0


func _on_frame() -> void:
	frames_seen += 1
	if frames_seen < 3:
		return
	var img: Image = root.get_texture().get_image()
	if img == null:
		print("D | capture null")
		quit(1)
		return
	img.save_png("/downloads/diag_cam.png")
	var cam: Camera3D = game.get("cam") as Camera3D
	var actors_value: Variant = game.get("actors")
	var hero: Node3D = null
	if actors_value is Dictionary:
		hero = (actors_value as Dictionary).get("hero", null) as Node3D
	print("D | capture wrote /downloads/diag_cam.png (%dx%d) frame=%d cam=(%.2f, %.2f, %.2f) hero=(%.2f, %.2f, %.2f) dist=%.2f in_frustum=%s" % [
		img.get_width(), img.get_height(), frames_seen,
		cam.global_position.x, cam.global_position.y, cam.global_position.z,
		hero.global_position.x, hero.global_position.y, hero.global_position.z,
		cam.global_position.distance_to(hero.global_position),
		str(cam.is_position_in_frustum(hero.global_position))])
	quit(0)
