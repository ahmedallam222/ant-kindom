extends SceneTree
# Test-only: what makes a frame at the far landmark sites so expensive?
# MODE=count  -> dump geometry counts and quit (fast).
# MODE=draw   -> settle, optionally hide children whose script path contains HIDE, then draw.
var game: Node
func _initialize() -> void:
	call_deferred('go')
func _tris(m) -> int:
	var t := 0
	if m == null:
		return 0
	for si in m.get_surface_count():
		var arr = m.surface_get_arrays(si)
		if arr.size() > 0 and arr[Mesh.ARRAY_INDEX] != null:
			t += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		elif arr.size() > 0 and arr[Mesh.ARRAY_VERTEX] != null:
			t += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return t

func go() -> void:
	var W = preload('res://src/World.gd')
	var Vertical = preload('res://src/Vertical.gd')
	var s = W.new()
	s.p = Vector2(0.0, 12.0)
	s.face = Vector2(0.0, -1.0)
	s.fx = 0
	s.low_fx = true
	s.lang = 'ar'
	s.inside = false
	s.seconds = 32.0
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	game.set_physics_process(false)
	game.set_process(false)
	var t0: int = Time.get_ticks_msec()
	for i in 40:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	var site: String = OS.get_environment('SITE')
	var Landmarks = preload('res://src/Landmarks.gd')
	if site == 'open_garden':
		s.p = Vector2(0.0, 12.0)
	elif site == 'honey_behind':
		s.p = Landmarks.HONEY + Vector2(0.0, -4.0)
	else:
		s.p = Vertical.TRUNK + Vector2(0.0, -4.0)
	game.pitch = 0.32
	game.yaw = 0.0
	for i in 40:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	print('COST settled at %d ms' % (Time.get_ticks_msec() - t0))
	var mode: String = OS.get_environment('MODE')
	if mode == 'show':
		var listw: Array = []
		var stw: Array = [game]
		while not stw.is_empty():
			var nw: Node = stw.pop_back()
			for gw in nw.get_children():
				stw.append(gw)
			if nw is MeshInstance3D and nw.mesh != null and nw.is_visible_in_tree():
				listw.append(nw)
		var idxs: PackedStringArray = OS.get_environment('IDX').split(',')
		for ids in idxs:
			var ix: int = int(ids)
			if ix < listw.size():
				var nw2 = listw[ix]
				var chain: PackedStringArray = PackedStringArray()
				var cur: Node = nw2
				while cur != null and cur != game:
					var sn: String = ''
					if cur.get_script() != null:
						sn = String(cur.get_script().resource_path).get_file()
					chain.append('%s[%s]' % [cur.name, sn if not sn.is_empty() else cur.get_class()])
					cur = cur.get_parent()
				var mk: String = nw2.mesh.resource_path.get_file()
				if mk.is_empty():
					mk = 'proc:' + str(nw2.mesh.get_aabb().size.snapped(Vector3(0.1,0.1,0.1)))
				var verts := 0
				for si in nw2.mesh.get_surface_count():
					var arr2 = nw2.mesh.surface_get_arrays(si)
					if arr2.size() > 0 and arr2[Mesh.ARRAY_VERTEX] != null:
						verts += (arr2[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				print('COST idx=%d key=%s verts=%d surf=%d pos=%s scale=%s' % [ix, mk, verts, nw2.mesh.get_surface_count(), str(nw2.global_position.snapped(Vector3(0.01,0.01,0.01))), str(nw2.global_transform.basis.get_scale().snapped(Vector3(0.001,0.001,0.001)))])
				print('COST idx=%d chain=%s' % [ix, ' < '.join(chain)])
				var arrv = nw2.mesh.surface_get_arrays(0)
				var vs: PackedVector3Array = arrv[Mesh.ARRAY_VERTEX]
				var bad := 0
				var mn := Vector3(1e20, 1e20, 1e20)
				var mx := Vector3(-1e20, -1e20, -1e20)
				for v in vs:
					if is_nan(v.x) or is_nan(v.y) or is_nan(v.z) or abs(v.x) > 1e9 or abs(v.y) > 1e9 or abs(v.z) > 1e9:
						bad += 1
					mn = mn.min(v)
					mx = mx.max(v)
				var idx = arrv[Mesh.ARRAY_INDEX]
				var ntri: int = (idx as PackedInt32Array).size() / 3 if idx != null else vs.size() / 3
				var mat = nw2.get_active_material(0)
				var transp: bool = mat != null and mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
				print('COST idx=%d bad_verts=%d min=%s max=%s tris=%d transparent=%s' % [ix, bad, str(mn.snapped(Vector3(0.01,0.01,0.01))), str(mx.snapped(Vector3(0.01,0.01,0.01))), ntri, str(transp)])
		quit(0)
		return
	if mode == 'big':
		var rows: Array = []
		var st9: Array = [game]
		while not st9.is_empty():
			var n9: Node = st9.pop_back()
			for g9 in n9.get_children():
				st9.append(g9)
			if n9 is MeshInstance3D and n9.mesh != null and n9.is_visible_in_tree():
				var ab: AABB = n9.global_transform * n9.mesh.get_aabb()
				var vol: float = ab.size.x * ab.size.y * ab.size.z
				rows.append({'k': n9.mesh.resource_path.get_file() if not n9.mesh.resource_path.get_file().is_empty() else 'proc:' + str(n9.mesh.get_aabb().size.snapped(Vector3(0.1,0.1,0.1))), 'vol': vol, 'sz': ab.size, 'pos': ab.position, 'sc': n9.global_transform.basis.get_scale()})
		rows.sort_custom(func(a, b): return a['vol'] > b['vol'])
		print('COST biggest visible: %d' % rows.size())
		for i in mini(12, rows.size()):
			var r = rows[i]
			print('COST   %-28s vol=%-12.1f size=%s pos=%s scale=%s' % [r['k'], r['vol'], str(r['sz'].snapped(Vector3(0.01,0.01,0.01))), str(r['pos'].snapped(Vector3(0.1,0.1,0.1))), str(r['sc'].snapped(Vector3(0.01,0.01,0.01)))])
		quit(0)
		return
	if mode == 'kinds':
		for top in game.get_children():
			if top.get_script() != null and String(top.get_script().resource_path).find('Land.gd') != -1:
				var groups := {}
				var stack: Array = [top]
				while not stack.is_empty():
					var n: Node = stack.pop_back()
					for g in n.get_children():
						stack.append(g)
					if n is MeshInstance3D and n.mesh != null:
						var key: String = n.mesh.resource_path.get_file()
						if key.is_empty():
							key = 'proc:' + str(n.mesh.get_aabb().size.snapped(Vector3(0.1, 0.1, 0.1)))
						var rec = groups.get(key, {'n': 0, 'vis': 0})
						rec['n'] += 1
						if n.is_visible_in_tree():
							rec['vis'] += 1
						groups[key] = rec
				var ks: Array = groups.keys()
				ks.sort_custom(func(a, b): return groups[a]['n'] > groups[b]['n'])
				print('COST kinds count=%d' % ks.size())
				for k in ks.slice(0, 16):
					print('COST   %-44s n=%-5d visible=%d' % [k, groups[k]['n'], groups[k]['vis']])
		quit(0)
		return
	if mode == 'land':
		for top in game.get_children():
			if top.get_script() != null and String(top.get_script().resource_path).find('Land.gd') != -1:
				var mi := 0
				var mmn := 0
				var inst := 0
				var vis := 0
				var cam: Camera3D = null
				var stack: Array = [top]
				while not stack.is_empty():
					var n: Node = stack.pop_back()
					for g in n.get_children():
						stack.append(g)
					if n is MultiMeshInstance3D and n.multimesh != null:
						mmn += 1
						inst += n.multimesh.instance_count
					elif n is MeshInstance3D and n.mesh != null:
						mi += 1
				print('COST land site=%s mi=%d mm=%d inst=%d' % [site, mi, mmn, inst])
		quit(0)
		return
	if mode == 'sub':
		for top in game.get_children():
			if top.get_script() != null and String(top.get_script().resource_path).find('Land.gd') != -1:
				for c in top.get_children()[0].get_children() + top.get_children()[1].get_children():
					var mi := 0
					var mmn := 0
					var inst := 0
					var stack: Array = [c]
					while not stack.is_empty():
						var n: Node = stack.pop_back()
						for g in n.get_children():
							stack.append(g)
						if n is MultiMeshInstance3D and n.multimesh != null:
							mmn += 1
							inst += n.multimesh.instance_count
						elif n is MeshInstance3D and n.mesh != null:
							mi += 1
					var scr: String = ''
					if c.get_script() != null:
						scr = String(c.get_script().resource_path).get_file()
					print('COST sub %-20s %-18s mi=%-5d mm=%-3d inst=%d' % [String(c.name), scr, mi, mmn, inst])
		quit(0)
		return
	if mode == 'count':
		var cache := {}
		var keys: Array = []
		for top in game.get_children():
			var mi := 0
			var mmn := 0
			var inst := 0
			var tris := 0
			var stack: Array = [top]
			while not stack.is_empty():
				var n: Node = stack.pop_back()
				for c in n.get_children():
					stack.append(c)
				if n is MultiMeshInstance3D and n.multimesh != null:
					mmn += 1
					inst += n.multimesh.instance_count
					var mid = n.multimesh.mesh.get_instance_id() if n.multimesh.mesh != null else 0
					if not cache.has(mid):
						cache[mid] = _tris(n.multimesh.mesh)
					tris += int(cache[mid]) * n.multimesh.instance_count
				elif n is MeshInstance3D and n.mesh != null:
					mi += 1
					var mid2 = n.mesh.get_instance_id()
					if not cache.has(mid2):
						cache[mid2] = _tris(n.mesh)
					tris += int(cache[mid2])
			var scr: String = ''
			if top.get_script() != null:
				scr = String(top.get_script().resource_path).get_file()
			print('COST top %-22s %-18s mi=%-5d mm=%-3d inst=%-5d tris=%d' % [String(top.name), scr, mi, mmn, inst, tris])
			keys.append(String(top.name))
		print('COST tops: %s' % ', '.join(keys))
		quit(0)
		return
	var hide: String = OS.get_environment('HIDE')
	if not hide.is_empty():
		var stack2: Array = [game]
		var hit := 0
		while not stack2.is_empty():
			var n: Node = stack2.pop_back()
			for c in n.get_children():
				stack2.append(c)
			if n.get_script() != null and String(n.get_script().resource_path).find(hide) != -1 and n is Node3D:
				n.visible = false
				hit += 1
		print('COST hid %d nodes matching %s' % [hit, hide])
	if OS.get_environment('HIDEMM') == '1':
		var st5: Array = [game]
		var hid := 0
		while not st5.is_empty():
			var n5: Node = st5.pop_back()
			for g5 in n5.get_children():
				st5.append(g5)
			if n5 is MultiMeshInstance3D:
				n5.visible = false
				hid += 1
		print('COST hid %d multimeshes' % hid)
	if OS.get_environment('HIDEMI') == '1':
		var st6: Array = [game]
		var hid2 := 0
		while not st6.is_empty():
			var n6: Node = st6.pop_back()
			for g6 in n6.get_children():
				st6.append(g6)
			if n6 is MeshInstance3D:
				n6.visible = false
				hid2 += 1
		print('COST hid %d mesh instances' % hid2)
	if OS.get_environment('NOSCRIPT') == '1':
		var st8: Array = [game]
		var off := 0
		while not st8.is_empty():
			var n8: Node = st8.pop_back()
			for g8 in n8.get_children():
				st8.append(g8)
			if n8.get_script() != null and n8 != game:
				n8.set_process(false)
				n8.set_physics_process(false)
				off += 1
		print('COST processing off for %d scripted nodes' % off)
	var hv: String = OS.get_environment('HIDEVIEW')
	if not hv.is_empty():
		var stv: Array = [game]
		var hidv := 0
		while not stv.is_empty():
			var nv: Node = stv.pop_back()
			for gv in nv.get_children():
				stv.append(gv)
			if nv.get_script() != null and String(nv.get_script().resource_path).get_file() == hv:
				var stv2: Array = [nv]
				while not stv2.is_empty():
					var nv2: Node = stv2.pop_back()
					for gv2 in nv2.get_children():
						stv2.append(gv2)
					if nv2 is MeshInstance3D:
						nv2.visible = false
						hidv += 1
		print('COST hid %d meshes under %s' % [hidv, hv])
	if OS.get_environment('HIDELONG') == '1':
		var stl: Array = [game]
		var hidl := 0
		while not stl.is_empty():
			var nl: Node = stl.pop_back()
			for gl in nl.get_children():
				stl.append(gl)
			if nl is MeshInstance3D and nl.mesh != null and nl.is_visible_in_tree():
				var abl: AABB = nl.global_transform * nl.mesh.get_aabb()
				if max(abl.size.x, max(abl.size.y, abl.size.z)) > 50.0:
					var ch: PackedStringArray = PackedStringArray()
					var cu: Node = nl
					while cu != null and cu != game:
						ch.append('%s[%s]' % [cu.name, String(cu.get_script().resource_path).get_file() if cu.get_script() != null else cu.get_class()])
						cu = cu.get_parent()
					print('COST long %s size=%s chain=%s' % [str(abl.size.snapped(Vector3(0.1,0.1,0.1))), str(abl.position.snapped(Vector3(0.1,0.1,0.1))), ' < '.join(ch)])
					nl.visible = false
					hidl += 1
		print('COST hid %d long meshes' % hidl)
	var bs: String = OS.get_environment('BISECT')
	if not bs.is_empty():
		var parts: PackedStringArray = bs.split(',')
		var lo: int = int(parts[0])
		var hi: int = int(parts[1])
		var listv: Array = []
		var stc: Array = [game]
		while not stc.is_empty():
			var nc: Node = stc.pop_back()
			for gc in nc.get_children():
				stc.append(gc)
			if nc is MeshInstance3D and nc.mesh != null and nc.is_visible_in_tree():
				listv.append(nc)
		var hidc := 0
		for i in range(max(0, lo), min(hi, listv.size())):
			listv[i].visible = false
			hidc += 1
		print('COST bisect hid [%d,%d) = %d of %d visible' % [lo, hi, hidc, listv.size()])
	var hb: String = OS.get_environment('HIDEBIG')
	if not hb.is_empty():
		var thr: float = float(hb)
		var stb: Array = [game]
		var hidb := 0
		while not stb.is_empty():
			var nb: Node = stb.pop_back()
			for gb in nb.get_children():
				stb.append(gb)
			if nb is MeshInstance3D and nb.mesh != null and nb.is_visible_in_tree():
				var abb: AABB = nb.global_transform * nb.mesh.get_aabb()
				if abb.size.x * abb.size.y * abb.size.z > thr:
					nb.visible = false
					hidb += 1
		print('COST hid %d meshes with volume > %s' % [hidb, hb])
	var hk: String = OS.get_environment('HIDEKIND')
	if not hk.is_empty():
		var st7: Array = [game]
		var hid3 := 0
		while not st7.is_empty():
			var n7: Node = st7.pop_back()
			for g7 in n7.get_children():
				st7.append(g7)
			if n7 is MeshInstance3D and n7.mesh != null:
				var k7: String = n7.mesh.resource_path.get_file()
				if k7.is_empty():
					k7 = 'proc:' + str(n7.mesh.get_aabb().size.snapped(Vector3(0.1, 0.1, 0.1)))
				if k7 == hk:
					n7.visible = false
					hid3 += 1
		print('COST hid %d of kind %s' % [hid3, hk])
	var mats := {}
	var vismi := 0
	var st3: Array = [game]
	while not st3.is_empty():
		var n3: Node = st3.pop_back()
		for g3 in n3.get_children():
			st3.append(g3)
		if n3 is MeshInstance3D and n3.mesh != null and n3.is_visible_in_tree():
			vismi += 1
			for si in n3.mesh.get_surface_count():
				var m = n3.get_active_material(si)
				mats[m.get_instance_id() if m != null else 0] = true
	print('COST visible_meshes=%d unique_materials=%d' % [vismi, mats.size()])
	if OS.get_environment('NOSHADOW') == '1':
		var st4: Array = [game]
		while not st4.is_empty():
			var n4: Node = st4.pop_back()
			for g4 in n4.get_children():
				st4.append(g4)
			if n4 is DirectionalLight3D:
				n4.shadow_enabled = false
				print('COST shadows off')
	game.ui.queue_redraw()
	var t1: int = Time.get_ticks_msec()
	if OS.get_environment('NOAWAIT') != '1':
		await process_frame
	game.ui.queue_redraw()
	RenderingServer.force_draw()
	print('COST draw1 at %d ms' % (Time.get_ticks_msec() - t1))
	var t2: int = Time.get_ticks_msec()
	RenderingServer.force_draw()
	print('COST draw2 at %d ms' % (Time.get_ticks_msec() - t2))
	var t3: int = Time.get_ticks_msec()
	RenderingServer.force_draw()
	print('COST draw3 at %d ms' % (Time.get_ticks_msec() - t3))
	quit(0)
