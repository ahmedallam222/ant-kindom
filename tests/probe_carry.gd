extends SceneTree

const Critter = preload('res://src/Critter.gd')

const STEP: float = 1.0 / 60.0


func _initialize() -> void:
	call_deferred("go")


func advance(game: Node) -> void:
	var preview: float = float(game.get("preview"))
	game.set("preview", preview + STEP)
	game.call("_process", STEP)


func warm(game: Node, count: int) -> void:
	for _i in range(count):
		advance(game)


func hero_node(game: Node) -> Node:
	var actors_value: Variant = game.get("actors")
	if actors_value is Dictionary:
		return (actors_value as Dictionary).get("hero", null) as Node
	return null


var frames_seen: int = 0
var shot_path: String = ""
var pending_state: String = ""


var last_usec: int = 0


func _on_frame() -> void:
	frames_seen += 1
	var cap_at: int = 3
	var cap_text: String = OS.get_environment("CAP_AT")
	if not cap_text.is_empty():
		cap_at = maxi(1, cap_text.to_int())
	var now_usec: int = Time.get_ticks_usec()
	var dt_ms: float = 0.0
	if last_usec > 0:
		dt_ms = float(now_usec - last_usec) / 1000.0
	last_usec = now_usec
	if frames_seen <= 6:
		print("HB | frame %d after %.1f ms" % [frames_seen, dt_ms])
	if frames_seen < cap_at:
		return
	var img: Image = root.get_texture().get_image()
	if img == null:
		if frames_seen < cap_at + 9:
			return
		print("CAPTURE | image=null after %d frames" % frames_seen)
		quit(1)
		return
	var chk: Node = hero_ref.find_child("Cargo", true, false)
	if chk is Node3D:
		print("CAPTURE | cargo scale at capture = %s visible=%s" % [str((chk as Node3D).scale), str((chk as Node3D).visible)])
	img.save_png(shot_path)
	print(pending_state)
	print("CAPTURE | wrote %s (%dx%d) on frame %d" % [shot_path, img.get_width(), img.get_height(), frames_seen])
	quit(0)


func state_text(tag: String, sim: Object, hero: Node) -> String:
	var cargo: String = str(sim.get("cargo"))
	var carrying: String = str(hero.get("_carrying"))
	var carry_w: String = str(hero.get("_carry_w"))
	var cargo_node: Node = hero.find_child("Cargo", true, false)
	var vis: String = "none"
	var scl: String = "none"
	if cargo_node is Node3D:
		vis = str((cargo_node as Node3D).visible)
		scl = "%.2f" % (cargo_node as Node3D).scale.x
	var pos: Vector3 = hero.global_position
	var cam: Camera3D = game_ref.get("cam") as Camera3D
	var dist: float = -1.0
	var inframe: String = "n/a"
	var cpos: Vector3 = Vector3.ZERO
	if cam != null:
		dist = cam.global_position.distance_to(pos)
		if cargo_node is Node3D:
			cpos = (cargo_node as Node3D).global_position
			inframe = str(cam.is_position_in_frustum(cpos))
	var actors_now: Variant = game_ref.get("actors")
	var live_hero: Node = null
	if actors_now is Dictionary:
		live_hero = (actors_now as Dictionary).get("hero", null) as Node
	var live_id: String = str(live_hero.get_instance_id()) if live_hero != null else "null"
	var mine_id: String = str(hero.get_instance_id())
	var ui_now: Control = game_ref.get("ui") as Control
	var mode_now: String = str(ui_now.get("mode")) if ui_now != null else "null"
	var susp: String = str(game_ref.get("suspended"))
	return "C | %s hero_mine=%s hero_live=%s same=%s ui_mode=%s suspended=%s inside=%s deep=%s zone=%s sim_p=%s cargo='%s' carrying=%s carry_w=%s Cargo.visible=%s Cargo.scale=%s Cargo.at=(%.2f, %.2f, %.2f) in_frustum=%s pos=(%.2f, %.2f, %.2f) cam_dist=%.2f" % [
		tag, mine_id, live_id, str(mine_id == live_id), mode_now, susp, str(sim.get("inside")), str(sim.get("deep")), str(sim.get("zone")), str(sim.get("p")), cargo, carrying, carry_w, vis, scl, cpos.x, cpos.y, cpos.z, inframe, pos.x, pos.y, pos.z, dist]


var game_ref: Node = null
var hero_ref: Node = null


func go() -> void:
	var w: int = 960
	var h: int = 540
	var size_text: String = OS.get_environment("SIZE")
	if not size_text.is_empty():
		var size_parts: PackedStringArray = size_text.split(",")
		if size_parts.size() >= 2:
			w = int(size_parts[0])
			h = int(size_parts[1])
	root.size = Vector2i(w, h)

	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	if scene == null:
		print("DONE")
		quit(0)
		return

	var game: Node = scene.instantiate()
	game_ref = game
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	var sim: Object = game.get("s") as Object
	if sim == null:
		push_error("ABORT: world state read as null from Main.s (expected RefCounted)")
		print("ABORT | sim=null")
		quit(1)
		return

	warm(game, 8)
	game.call("command", "slot0")

	# Loading or starting a world leaves the journal open (ui.mode 'book') and the hero inside
	# the nest, so clear both before positioning: a position set while inside gets clamped to
	# the room, and 'book' stops update_scene running at all.
	if ui != null:
		ui.set("mode", "play")
	game.set("suspended", false)
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)
	sim.set("cargo", "")
	sim.set("p", Vector2(0.0, -16.0))
	sim.call("tick", STEP, Vector2.ZERO, false, 0.0)
	advance(game)
	warm(game, 4)

	var hero: Node = hero_node(game)
	if hero == null or not is_instance_valid(hero):
		push_error("ABORT: actors[hero] is null")
		print("ABORT | hero=null")
		quit(1)
		return
	hero_ref = hero
	print("C | hero_path=%s" % str(hero.get_path()))

	print("C | state p=%s inside=%s deep=%s zone=%s remaining=%s cargo='%s' ui_mode=%s" % [
		str(sim.get("p")), str(sim.get("inside")), str(sim.get("deep")), str(sim.get("zone")),
		str(sim.get("remaining")), str(sim.get("cargo")), str(ui.get("mode") if ui != null else "null")])
	var offered: Variant = sim.call("action")
	print("C | action_at_cap=%s" % str(offered))

	var tag: String = OS.get_environment("TAG")
	if tag.is_empty():
		tag = "carry"
	var out_dir: String = OS.get_environment("OUT")
	if out_dir.is_empty():
		out_dir = "/downloads"

	var frame_text: String = OS.get_environment("FRAME")
	var frame: int = 0
	if not frame_text.is_empty():
		frame = frame_text.to_int()

	if frame >= 0:
		sim.call("interact")
		print("C | action_after_align=%s cargo='%s' known=%s" % [str(sim.call("action")), str(sim.get("cargo")), str(sim.get("known"))])
		sim.call("interact")
		print("C | action_after_take=%s cargo='%s'" % [str(sim.call("action")), str(sim.get("cargo"))])

	if OS.get_environment("MOVE_OPEN") == "1":
		sim.set("p", Vector2(9.0, 4.0))
		sim.call("tick", STEP, Vector2.ZERO, false, 0.0)
		advance(game)
		print("MOVE | hero moved to open ground (9,4); pos=(%.2f, %.2f, %.2f) p=%s" % [
			hero.global_position.x, hero.global_position.y, hero.global_position.z, str(sim.get("p"))])

	var done: int = 0
	while done < frame:
		var input: Vector2 = Vector2.ZERO
		if done >= 6 and OS.get_environment("NOWALK") != "1":
			input = Vector2(-0.75, 0.0)
		sim.call("tick", STEP, input, false, 0.0)
		advance(game)
		var ui_l: Control = game.get("ui") as Control
		if done < 3:
			print("LOOP | done=%d mode=%s suspended=%s p=%s carrying=%s" % [done, str(ui_l.get("mode")) if ui_l != null else "null", str(game.get("suspended")), str(sim.get("p")), str(hero.get("_carrying"))])
		done += 1
		if done == 10:
			sim.set("p", Vector2(9.0, 4.0))
			advance(game)

	if OS.get_environment("DROP_CARRY") == "1":
		sim.set("cargo", "")
		for _d in range(12):
			sim.call("tick", STEP, Vector2.ZERO, false, 0.0)
			advance(game)
		print("DROP | cargo cleared, carry_w now %s" % str(hero.get("_carry_w")))

	if OS.get_environment("PRINT_CARGO") == "1":
		var cnode0: Node = hero.find_child("Cargo", true, false)
		if cnode0 != null:
			print("CARGO | node=%s scale=%s visible=%s children=%d" % [
				str(cnode0.get_path()), str((cnode0 as Node3D).scale), str((cnode0 as Node3D).visible), cnode0.get_child_count()])
			for ch in cnode0.get_children():
				if ch is MeshInstance3D:
					var cmi: MeshInstance3D = ch as MeshInstance3D
					var mm2: Material = cmi.material_override
					if mm2 == null and cmi.mesh != null and cmi.mesh.get_surface_count() > 0:
						mm2 = cmi.get_active_material(0)
					var vcount: int = -1
					if cmi.mesh != null and cmi.mesh.get_surface_count() > 0:
						var arr: Array = cmi.mesh.surface_get_arrays(0)
						if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] != null:
							vcount = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
					var texp2: String = "none"
					if mm2 is StandardMaterial3D:
						var t2: Texture2D = (mm2 as StandardMaterial3D).albedo_texture
						if t2 != null:
							texp2 = t2.resource_path
					var bx: AABB = cmi.get_aabb()
					print("CARGO |   %s class=%s res=%s surfaces=%d verts=%d aabb=(%.3f, %.3f, %.3f) mat=%s tex=%s" % [
						str(cmi.name), cmi.mesh.get_class() if cmi.mesh != null else "null",
						cmi.mesh.resource_path if cmi.mesh != null else "",
						cmi.mesh.get_surface_count() if cmi.mesh != null else -1, vcount,
						bx.size.x, bx.size.y, bx.size.z,
						mm2.get_class() if mm2 != null else "none", texp2])

	var scale_text: String = OS.get_environment("CARGO_SCALE")
	if not scale_text.is_empty():
		var mult: float = float(scale_text)
		var cnode: Node = hero.find_child("Cargo", true, false)
		if cnode is Node3D:
			game.set_process(false)
			var base: Vector3 = (cnode as Node3D).scale
			(cnode as Node3D).scale = base * mult
			var head_bone: int = -1
			var sk: Skeleton3D = hero.get("_skel") as Skeleton3D
			var head_pos: Vector3 = Vector3.ZERO
			if sk != null:
				head_bone = sk.find_bone("Head")
				if head_bone >= 0:
					head_pos = sk.global_transform * sk.get_bone_global_pose(head_bone).origin
			var cpos2: Vector3 = (cnode as Node3D).global_position
			var forward: Vector3 = -hero.global_transform.basis.z
			var ahead: float = (cpos2 - head_pos).dot(forward)
			print("SCALE | mult=%.2f base=(%.2f, %.2f, %.2f) now=(%.2f, %.2f, %.2f) head=(%.2f, %.2f, %.2f) cargo=(%.2f, %.2f, %.2f) cargo_minus_head_along_forward=%.3f" % [
				mult, base.x, base.y, base.z, (cnode as Node3D).scale.x, (cnode as Node3D).scale.y, (cnode as Node3D).scale.z,
				head_pos.x, head_pos.y, head_pos.z, cpos2.x, cpos2.y, cpos2.z, ahead])

	var land_node: Object = game.get("land") as Object
	if land_node != null and land_node.has_method("xyz"):
		print("C | land.xyz(9,4)=%s land.xyz(0,-16)=%s" % [str(land_node.call("xyz", Vector2(9.0, 4.0))), str(land_node.call("xyz", Vector2(0.0, -16.0)))])
	game.call("actor", "hero", "player", sim.get("p"), bool(sim.get("inside")), Vector2.ZERO, 0.0, true, 0.0)
	var hpar: Node = hero.get_parent()
	print("C | after direct actor() local=%s global=%s parent=%s parent_xf=%s carrying=%s visible=%s" % [
		str((hero as Node3D).position), str(hero.global_position), str(hpar.name) if hpar != null else "null",
		str((hpar as Node3D).global_transform.origin) if hpar is Node3D else "n/a", str(hero.get("_carrying")), str(hero.visible)])
	game.call("update_scene", STEP)
	print("C | after explicit update_scene pos=(%.2f, %.2f, %.2f) carrying=%s visible=%s fx=%s low_fx=%s" % [
		hero.global_position.x, hero.global_position.y, hero.global_position.z, str(hero.get("_carrying")),
		str(hero.visible), str(sim.get("fx")), str(sim.get("low_fx"))])

	var label: String = "pre-pickup" if frame < 0 else ("f%02d" % frame)
	shot_path = "%s/%s_%s.png" % [out_dir, tag, label]
	pending_state = state_text(label, sim, hero)
	if OS.get_environment("RAY") == "1":
		var cam3: Camera3D = game.get("cam") as Camera3D
		var found: Array = []
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = node as MeshInstance3D
			if not mi.is_visible_in_tree():
				continue
			var gp: Vector3 = mi.global_position
			var d: float = cam3.global_position.distance_to(gp) if cam3 != null else 0.0
			var sp: Vector2 = cam3.unproject_position(gp) if cam3 != null else Vector2.ZERO
			found.append({"path": str(mi.get_path()), "d": d, "sp": sp, "mi": mi})
		found.sort_custom(func(a, b): return a["d"] < b["d"])
		var target_px: Vector2 = Vector2(470.0, 268.0)
		var hits: int = 0
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var mih: MeshInstance3D = node as MeshInstance3D
			if not mih.is_visible_in_tree():
				continue
			var gb: AABB = mih.global_transform * mih.get_aabb()
			var lo: Vector2 = Vector2(1e9, 1e9)
			var hi: Vector2 = Vector2(-1e9, -1e9)
			for ci in range(8):
				var corner: Vector3 = gb.position + Vector3(
					gb.size.x if (ci & 1) != 0 else 0.0,
					gb.size.y if (ci & 2) != 0 else 0.0,
					gb.size.z if (ci & 4) != 0 else 0.0)
				var sp2: Vector2 = cam3.unproject_position(corner)
				lo = Vector2(minf(lo.x, sp2.x), minf(lo.y, sp2.y))
				hi = Vector2(maxf(hi.x, sp2.x), maxf(hi.y, sp2.y))
			var area: float = (hi.x - lo.x) * (hi.y - lo.y)
			if area > 60000.0:
				continue
			if target_px.x >= lo.x and target_px.x <= hi.x and target_px.y >= lo.y and target_px.y <= hi.y:
				hits += 1
				if hits > 10:
					continue
				var mm: Material = mih.material_override
				if mm == null and mih.mesh != null and mih.mesh.get_surface_count() > 0:
					mm = mih.get_active_material(0)
				var mname: String = "none"
				if mm != null:
					mname = mm.get_class() + ":" + mm.resource_name
				print("COVER | path=%s mesh=%s mat=%s screenbox=(%.0f, %.0f)-(%.0f, %.0f) d=%.2f" % [
					str(mih.get_path()), str(mih.mesh.resource_name if mih.mesh != null else "null"), mname,
					lo.x, lo.y, hi.x, hi.y, cam3.global_position.distance_to(mih.global_position)])
		print("COVER | total meshes covering the bar pixel: %d" % hits)

		var tp: Vector2 = Vector2(470.0, 268.0)
		for node in root.find_children("*", "MultiMeshInstance3D", true, false):
			var mmi: MultiMeshInstance3D = node as MultiMeshInstance3D
			if not mmi.is_visible_in_tree() or mmi.multimesh == null:
				continue
			var msh: String = mmi.multimesh.mesh.get_class() if mmi.multimesh.mesh != null else "null"
			var mmat: String = "none"
			var m2b: Material = mmi.material_override
			if m2b != null:
				mmat = m2b.get_class() + ":" + m2b.resource_name
			var texb: String = "none"
			if m2b is StandardMaterial3D:
				var tb: Texture2D = (m2b as StandardMaterial3D).albedo_texture
				if tb != null:
					texb = tb.resource_path
			print("MMI | path=%s instances=%d mesh=%s mat=%s tex=%s screen=(%.0f, %.0f)" % [
				str(mmi.get_path()), mmi.multimesh.instance_count, msh, mmat, texb,
				cam3.unproject_position(mmi.global_position).x, cam3.unproject_position(mmi.global_position).y])
		for node in root.find_children("*", "Control", true, false):
			var ctl: Control = node as Control
			if not ctl.is_visible_in_tree():
				continue
			var r: Rect2 = ctl.get_global_rect()
			if r.has_point(tp):
				var texp: String = "none"
				if ctl is TextureRect:
					var t: Texture2D = (ctl as TextureRect).texture
					if t != null:
						texp = t.resource_path
				print("UI | path=%s class=%s rect=(%.0f, %.0f, %.0f, %.0f) tex=%s" % [
					str(ctl.get_path()), ctl.get_class(), r.position.x, r.position.y, r.size.x, r.size.y, texp])
		for node in root.find_children("*", "Sprite3D", true, false):
			var s3: Sprite3D = node as Sprite3D
			if not s3.is_visible_in_tree():
				continue
			var sp3: Vector2 = cam3.unproject_position(s3.global_position)
			if absf(sp3.x - tp.x) < 220.0 and absf(sp3.y - tp.y) < 120.0:
				var t3: String = "none"
				if s3.texture != null:
					t3 = s3.texture.resource_path
				print("SPR | path=%s screen=(%.0f, %.0f) tex=%s d=%.2f" % [
					str(s3.get_path()), sp3.x, sp3.y, t3, cam3.global_position.distance_to(s3.global_position)])

		var probe_node: Node = root.find_child("@Node3D@4083", true, false)
		if probe_node == null:
			probe_node = root.find_child("*4083*", true, false)
		if probe_node != null:
			var chain: String = str(probe_node.get_path())
			var par: Node = probe_node.get_parent()
			while par != null:
				chain = "%s <- %s" % [chain, par.name]
				par = par.get_parent()
			var quads: int = 0
			for ch in probe_node.get_children():
				if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is QuadMesh:
					quads += 1
			print("NODE | chain=%s children=%d quads=%d visible=%s pos=%s script=%s" % [
				chain, probe_node.get_child_count(), quads, str(probe_node.get("visible")),
				str((probe_node as Node3D).global_position) if probe_node is Node3D else "n/a",
				str(probe_node.get_script())])

		var shown: int = 0
		for entry in found:
			if shown >= 14:
				break
			var spx: float = entry["sp"].x
			var spy: float = entry["sp"].y
			if spx < 360.0 or spx > 620.0 or spy < 200.0 or spy > 320.0:
				continue
			var mi2: MeshInstance3D = entry["mi"]
			var mesh_name: String = "null"
			if mi2.mesh != null:
				mesh_name = mi2.mesh.resource_name
				if mesh_name.is_empty():
					mesh_name = mi2.mesh.get_class()
			var mat_name: String = "none"
			if mi2.material_override != null:
				mat_name = mi2.material_override.get_class() + ":" + mi2.material_override.resource_name
			elif mi2.mesh != null and mi2.mesh.get_surface_count() > 0:
				var m: Material = mi2.get_active_material(0)
				if m != null:
					mat_name = m.get_class() + ":" + m.resource_name
			var box: AABB = mi2.get_aabb()
			var tex_name: String = "none"
			var m2: Material = mi2.material_override
			if m2 == null and mi2.mesh != null and mi2.mesh.get_surface_count() > 0:
				m2 = mi2.get_active_material(0)
			if m2 is StandardMaterial3D:
				var tex: Texture2D = (m2 as StandardMaterial3D).albedo_texture
				if tex != null:
					tex_name = tex.resource_path
			print("RAY | d=%.2f screen=(%.0f, %.0f) path=%s mesh=%s mat=%s tex=%s size=(%.2f, %.2f, %.2f)" % [
				entry["d"], entry["sp"].x, entry["sp"].y, entry["path"], mesh_name, mat_name, tex_name,
				box.size.x, box.size.y, box.size.z])
			shown += 1

	if OS.get_environment("SWAP_CRYSTAL") == "1":
		var croot: Node = hero.find_child("Cargo", true, false)
		var plain := StandardMaterial3D.new()
		plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		plain.albedo_color = Color(1.0, 1.0, 1.0)
		plain.emission_enabled = false
		var swapped: int = 0
		if croot != null:
			for mi_node in croot.get_children():
				if mi_node is MeshInstance3D:
					(mi_node as MeshInstance3D).material_override = plain
					swapped += 1
		print("SWAP | crystal meshes on a plain unshaded material: %d" % swapped)

	if OS.get_environment("KILL_CRYSTAL") == "1":
		var cargo_root: Node = hero.find_child("Cargo", true, false)
		var killed: int = 0
		if cargo_root != null:
			for mi_node in cargo_root.get_children():
				if mi_node is MeshInstance3D:
					(mi_node as MeshInstance3D).layers = 0
					killed += 1
		print("KILL | crystal meshes removed from render layers: %d" % killed)

	var skel: Skeleton3D = hero.get("_skel") as Skeleton3D
	if skel != null:
		var bad: int = 0
		for bi in range(skel.get_bone_count()):
			var tr: Transform3D = skel.get_bone_pose(bi)
			var vals: Array[float] = [tr.basis.x.x, tr.basis.x.y, tr.basis.x.z, tr.basis.y.x, tr.basis.y.y, tr.basis.y.z, tr.basis.z.x, tr.basis.z.y, tr.basis.z.z, tr.origin.x, tr.origin.y, tr.origin.z]
			var ok: bool = true
			for v: float in vals:
				if not is_finite(v):
					ok = false
			if not ok:
				bad += 1
				print("NAN | bone %d %s" % [bi, str(tr)])
		print("NAN | bones=%d bad=%d" % [skel.get_bone_count(), bad])
		var far: float = 0.0
		var far_bone: String = ""
		var lo: Vector3 = Vector3(1e9, 1e9, 1e9)
		var hi: Vector3 = Vector3(-1e9, -1e9, -1e9)
		for bi in range(skel.get_bone_count()):
			var gp: Transform3D = skel.get_bone_global_pose(bi)
			var o: Vector3 = gp.origin
			lo = Vector3(minf(lo.x, o.x), minf(lo.y, o.y), minf(lo.z, o.z))
			hi = Vector3(maxf(hi.x, o.x), maxf(hi.y, o.y), maxf(hi.z, o.z))
			if o.length() > far:
				far = o.length()
				far_bone = skel.get_bone_name(bi)
		print("BONES | extent_min=(%.2f, %.2f, %.2f) extent_max=(%.2f, %.2f, %.2f) furthest=%.2f at %s" % [
			lo.x, lo.y, lo.z, hi.x, hi.y, hi.z, far, far_bone])
	else:
		print("NAN | skeleton not found")

	var cargo_ref: Node = hero.find_child("Cargo", true, false)
	print("AABB | hero meshes:")
	for node in hero.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		var box: AABB = mi.get_aabb()
		var world_size: Vector3 = mi.global_transform.basis * box.size
		var is_cargo: bool = cargo_ref != null and cargo_ref.is_ancestor_of(mi)
		print("AABB |   %s cargo=%s skinned=%s local=(%.2f, %.2f, %.2f) world=(%.2f, %.2f, %.2f)" % [
			str(mi.name), str(is_cargo), str(mi.skeleton != null),
			box.size.x, box.size.y, box.size.z,
			absf(world_size.x), absf(world_size.y), absf(world_size.z)])

	if OS.get_environment("DIAG_HIDE_CARGO") == "1":
		var cn: Node = hero.find_child("Cargo", true, false)
		if cn is Node3D:
			(cn as Node3D).visible = false
		print("DIAG | Cargo hidden before capture")
	process_frame.connect(_on_frame)
