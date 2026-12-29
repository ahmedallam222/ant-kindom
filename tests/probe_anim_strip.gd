extends SceneTree

## NOTE for whoever shoots the next strip: a scene-wide search for a `current` Camera3D finds the
## warm-up SubViewport's probe camera first (fov 75, near 0.05, far 4000, at (0,0,0.05)) and it also
## reports current=true. That produced a wrong "hero not in frustum" answer once. Read Main's camera
## as game.get("cam"); it is the one at fov 57, near 0.075, far 260.
##
## At gameplay framing the hero is ~11 px long on a 960x540 frame (~94 px per metre at 5.32 m), so a
## pose cannot be judged there. CAM=close holds the gameplay sightline at DIST metres (default 0.8)
## with a 40 degree lens; the header of every panel says which camera it used.


const STEP: float = 1.0 / 60.0

var game: Node = null
var hero: Node = null
var sim: Object = null
var frames_seen: int = 0
var shot_path: String = ""
var pending_state: String = ""


func _initialize() -> void:
	call_deferred("go")


func advance() -> void:
	var preview: float = float(game.get("preview"))
	game.set("preview", preview + STEP)
	game.call("_process", STEP)


func hero_node() -> Node:
	var actors_value: Variant = game.get("actors")
	if actors_value is Dictionary:
		return (actors_value as Dictionary).get("hero", null) as Node
	return null


func state_text(label: String) -> String:
	var pos: Vector3 = hero.global_position
	var local: Vector3 = (hero as Node3D).position
	var cargo_node: Node = hero.find_child("Cargo", true, false)
	var cargo_vis: String = "none"
	if cargo_node is Node3D:
		cargo_vis = str((cargo_node as Node3D).visible)
	# The pose layer's own weights, so a panel can be labelled with what the animation actually
	# applied rather than only the sim's bite timer.
	var snap_w: String = "n/a"
	var anim_bite: String = "n/a"
	var layer: Variant = hero.get("_ant_layer")
	if layer != null and layer is Object:
		snap_w = "%.2f" % float((layer as Object).call("_weight", "snap"))
		anim_bite = "%.2f" % float((layer as Object).call("_weight", "bite"))
	var climb_on: String = "n/a"
	if sim.has_method("action"):
		climb_on = str(sim.call("action"))
	return "S | %s mode=%s p=%s hero_local=(%.2f, %.2f, %.2f) hero_global=(%.2f, %.2f, %.2f) climb_w=%s bite=%s carrying=%s cargo_vis=%s action=%s" % [
		label, str(OS.get_environment("MODE")), str(sim.get("p")),
		local.x, local.y, local.z, pos.x, pos.y, pos.z,
		str(hero.get("_climbing")), str(sim.get("bite")), str(hero.get("_carrying")), cargo_vis, climb_on] + " snap_w=%s bite_w=%s" % [snap_w, anim_bite]


func _on_frame() -> void:
	frames_seen += 1
	if frames_seen < 3:
		return
	var img: Image = root.get_texture().get_image()
	if img == null:
		if frames_seen < 12:
			return
		print("CAPTURE | image null")
		quit(1)
		return
	img.save_png(shot_path)
	print(pending_state)
	print("CAPTURE | wrote %s (%dx%d) on frame %d" % [shot_path, img.get_width(), img.get_height(), frames_seen])
	quit(0)


func go() -> void:
	var w: int = 960
	var h: int = 540
	var size_text: String = OS.get_environment("SIZE")
	if not size_text.is_empty():
		var parts: PackedStringArray = size_text.split(",")
		if parts.size() >= 2:
			w = int(parts[0])
			h = int(parts[1])
	root.size = Vector2i(w, h)

	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	game = scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	# Only step the game from advance(); otherwise the engine also runs _process on its own clock and
	# the state printed is not the state rendered.
	game.set_process(false)
	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	game.call("command", "slot0")
	# Loading or starting a world leaves the journal open and the hero inside the nest, so clear
	# both before positioning: 'book' stops update_scene running, and a position set while inside
	# gets clamped to the room.
	if ui != null:
		ui.set("mode", "play")
	game.set("suspended", false)

	sim = game.get("s") as Object
	if sim == null:
		print("ABORT | sim null")
		quit(1)
		return
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)
	sim.set("cargo", "")

	var mode: String = OS.get_environment("MODE")
	if mode.is_empty():
		mode = "bite"

	if mode == "climb":
		sim.set("p", Vector2(-70.0, -50.0))
	else:
		sim.set("p", Vector2(9.0, 4.0))
	sim.call("tick", STEP, Vector2.ZERO, false, 0.0)
	# The camera chases the hero, so let it arrive before the trigger; otherwise every frame of a
	# strip is shot from a different place and the poses cannot be compared.
	var settle: int = 6
	var settle_text: String = OS.get_environment("SETTLE")
	if not settle_text.is_empty():
		settle = settle_text.to_int()
	for _i in range(settle):
		advance()

	hero = hero_node()
	if hero == null or not is_instance_valid(hero):
		print("ABORT | hero null")
		quit(1)
		return
	print("S | hero_path=%s" % str(hero.get_path()))

	if mode == "climb":
		print("S | before interact action=%s" % str(sim.call("action")))
		sim.call("interact")
		print("S | after interact action=%s climb=%s" % [str(sim.call("action")), str(sim.get("vertical"))])
	else:
		sim.call("chomp")

	var frame_text: String = OS.get_environment("FRAME")
	var frame: int = 0
	if not frame_text.is_empty():
		frame = frame_text.to_int()

	# CLIMB_UP drives the real climb input (up = -input.y) so the ant actually ascends the trunk
	# instead of standing at the bottom of it.
	var climb_input: Vector2 = Vector2.ZERO
	if OS.get_environment("CLIMB_UP") == "1":
		climb_input = Vector2(0.0, -1.0)
	var done: int = 0
	while done < frame:
		sim.call("tick", STEP, climb_input, false, 0.0)
		advance()
		done += 1

	# CAM=close: hold the gameplay sightline but stand 0.3 m from the hero instead of 5.2 m, so the
	# pose is more than a few pixels. Off by default; the strip header says which camera it used.
	if OS.get_environment("CAM") == "face":
		# Low and straight in front of the head: the mandibles sit under the head, so from above or
		# from the side they are lost against the body. Level with the mouth they read against the
		# background instead.
		var cam3: Camera3D = game.get("cam") as Camera3D
		var reach3: float = 0.85
		var reach3_text: String = OS.get_environment("DIST")
		if not reach3_text.is_empty():
			reach3 = reach3_text.to_float()
		# Fixed world direction, not the ant's own basis: the basis shifts slightly between runs and
		# then every panel of a strip is shot from a different place. The ant stands still facing -Z,
		# so -Z is the face.
		var front3: Vector3 = Vector3(0.0, 0.0, -1.0)
		cam3.fov = 40.0
		# Standing at head height puts the lens inside the ring of workers that crowd the hero, and a
		# worker's body then blocks the frame. Sit above them and look down at the head instead.
		var height3: float = 0.50
		var height_text: String = OS.get_environment("HEIGHT")
		if not height_text.is_empty():
			height3 = height_text.to_float()
		cam3.global_position = hero.global_position + front3 * reach3 + Vector3(0.0, height3, 0.0)
		cam3.look_at(hero.global_position + Vector3(0.0, 0.10, 0.0))
		# Workers wander through the gap between the lens and the hero and one body fills the whole
		# frame. Probe-only: draw the hero alone so the pose is readable. Nothing about the hero's own
		# simulation changes; the others keep ticking, they are just not drawn.
		if OS.get_environment("HIDE_OTHERS") == "1":
			var actors_hide: Variant = game.get("actors")
			if actors_hide is Dictionary:
				for key in (actors_hide as Dictionary).keys():
					var other: Variant = (actors_hide as Dictionary)[key]
					if other is Node3D and other != hero:
						(other as Node3D).visible = false
			print("CAM | non-hero actors hidden (probe only)")
		if OS.get_environment("FILL") == "1":
			# Probe-only fill lights: the hero is a dark species and the head is otherwise a silhouette.
			# The scene's own lighting is untouched; these are added by the probe and die with it.
			for side in [-1.0, 1.0]:
				var fill3: OmniLight3D = OmniLight3D.new()
				fill3.light_energy = 6.0
				fill3.omni_range = 3.0
				game.add_child(fill3)
				fill3.global_position = hero.global_position + Vector3(0.32 * side, 0.42, -0.55)
				print("CAM | probe fill light at (%.2f, %.2f, %.2f) energy=6.0" % [
					fill3.global_position.x, fill3.global_position.y, fill3.global_position.z])
		print("CAM | face dist=%.2f fov=%.1f cam=(%.2f, %.2f, %.2f) hero=(%.2f, %.2f, %.2f)" % [
			reach3, cam3.fov, cam3.global_position.x, cam3.global_position.y, cam3.global_position.z,
			hero.global_position.x, hero.global_position.y, hero.global_position.z])
		if ui != null:
			ui.visible = false

	if OS.get_environment("CAM") == "out":
		# Climb puts the ant on the trunk, so the lens has to stand off the surface the way the
		# gameplay camera does; standing on the sun side buries it in bark. Uses the gameplay
		# camera's own direction as "outward", swung 30 degrees round for a side view.
		var cam2: Camera3D = game.get("cam") as Camera3D
		var reach2: float = 2.5
		var reach2_text: String = OS.get_environment("DIST")
		if not reach2_text.is_empty():
			reach2 = reach2_text.to_float()
		var out_dir: Vector3 = cam2.global_position - hero.global_position
		out_dir.y = 0.0
		if out_dir.length() < 0.01:
			out_dir = Vector3(0.0, 0.0, 1.0)
		out_dir = out_dir.normalized()
		var swing: Vector3 = out_dir.cross(Vector3.UP).normalized()
		cam2.fov = 40.0
		cam2.global_position = hero.global_position + out_dir * reach2 * 0.92 + swing * reach2 * 0.38 + Vector3(0.0, reach2 * 0.42, 0.0)
		cam2.look_at(hero.global_position + Vector3(0.0, 0.05, 0.0))
		print("CAM | out dist=%.2f fov=%.1f cam=(%.2f, %.2f, %.2f) hero=(%.2f, %.2f, %.2f)" % [
			reach2, cam2.fov, cam2.global_position.x, cam2.global_position.y, cam2.global_position.z,
			hero.global_position.x, hero.global_position.y, hero.global_position.z])

	if OS.get_environment("CAM") == "sun" or OS.get_environment("CAM") == "close":
		var cam: Camera3D = game.get("cam") as Camera3D
		var reach: float = 0.80
		var reach_text: String = OS.get_environment("DIST")
		if not reach_text.is_empty():
			reach = reach_text.to_float()
		# Stand on the LIT side of the ant. The sun's own basis says where the light comes from, so the
		# camera goes that way and the head is lit instead of silhouetted; the side offset keeps it a
		# three-quarter view rather than a flat head-on one.
		var sun: DirectionalLight3D = null
		for n in game.find_children("*", "DirectionalLight3D", true, false):
			sun = n as DirectionalLight3D
			break
		var from_sun: Vector3 = Vector3(0.0, 0.0, 1.0)
		if sun != null:
			from_sun = sun.global_transform.basis.z.normalized()
		from_sun.y = 0.0
		if from_sun.length() < 0.01:
			from_sun = Vector3(0.0, 0.0, 1.0)
		from_sun = from_sun.normalized()
		var flank: Vector3 = from_sun.cross(Vector3.UP).normalized()
		cam.fov = 40.0
		cam.global_position = hero.global_position + from_sun * reach * 0.82 + flank * reach * 0.45 + Vector3(0.0, reach * 0.55, 0.0)
		cam.look_at(hero.global_position + Vector3(0.0, 0.05, 0.0))
		if OS.get_environment("FILL") == "1":
			# Probe-only fill light: the pose sheet is about whether the mandible moves, so the subject
			# is allowed to be lit. The scene's own lighting is untouched.
			# The hero is a dark species, so one soft fill is not enough to separate a mandible from a
			# head. Two probe lights, front-left and front-right of the head, labelled in the header.
			for light_dir in [from_sun * 0.7 + flank * 0.5, from_sun * 0.7 - flank * 0.5]:
				var fill: OmniLight3D = OmniLight3D.new()
				fill.light_energy = 6.0
				fill.omni_range = 3.0
				game.add_child(fill)
				fill.global_position = hero.global_position + light_dir + Vector3(0.0, 0.45, 0.0)
				print("CAM | probe fill light at (%.2f, %.2f, %.2f) energy=6.0" % [
					fill.global_position.x, fill.global_position.y, fill.global_position.z])
		if ui != null:
			ui.visible = false
			print("CAM | HUD hidden for the pose sheet (probe only)")
		print("CAM | close dist=%.2f fov=%.1f cam=(%.2f, %.2f, %.2f) hero=(%.2f, %.2f, %.2f)" % [
			reach, cam.fov, cam.global_position.x, cam.global_position.y, cam.global_position.z,
			hero.global_position.x, hero.global_position.y, hero.global_position.z])

	var tag: String = OS.get_environment("TAG")
	if tag.is_empty():
		tag = mode
	shot_path = "/downloads/%s_f%02d.png" % [tag, frame]
	pending_state = state_text("f%02d" % frame)
	process_frame.connect(_on_frame)
