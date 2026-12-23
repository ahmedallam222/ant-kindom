extends SceneTree
# Bug: "at the edges of some lands the ant sinks under the ground or disappears".
# Builds every ground mesh the player can see outdoors (meadow plane, western wilds incl. its
# outer ring, and the streamed river / desert / forest grounds), then samples positions along
# every region boundary and a few metres either side. At each walkable sample the ant is drawn
# at Main.ground_y (World.height lifted onto the drawn mesh); the visible ground is the highest
# ground triangle under that point. Asserts ant y >= visible ground - TOL, that the lift over the
# walk height stays a few centimetres (one shared height source, not two formulas), and that
# World.height has no cliff across any seam. Fails on 2745f29 by up to a metre and more.
# Run: godot --headless --path . --script res://tests/terrain_seams.gd
const W=preload('res://src/World.gd')
const B=preload('res://src/BiomeRegistry.gd')
const TOL:=0.005
const LIFT:=0.12
const BUCKET:=4.0
var failed:=0
var passed:=0
var tris:Dictionary={} # Vector2i -> Array of PackedVector3Array(3)

func check(ok:bool,msg:String)->void:
	if ok: passed+=1
	else: failed+=1
	print(('PASS' if ok else 'FAIL')+' | '+msg)

func walkable(q:Vector2)->bool:
	if B.in_expanded(q): return true
	if q.x>=-35.5 and q.x<=77.0 and absf(q.y)<=29.5: return true
	return q.x< -35.5 and q.x>=-155.0 and absf(q.y)<=65.0

func add_mesh(mi:MeshInstance3D)->int:
	var faces:=mi.mesh.get_faces()
	var xf:=mi.global_transform
	var n:=0
	for i in range(0,faces.size(),3):
		var a:=xf*faces[i]
		var b:=xf*faces[i+1]
		var c:=xf*faces[i+2]
		var lo:=Vector2(minf(a.x,minf(b.x,c.x)),minf(a.z,minf(b.z,c.z)))
		var hi:=Vector2(maxf(a.x,maxf(b.x,c.x)),maxf(a.z,maxf(b.z,c.z)))
		if hi.x-lo.x<0.0001 or hi.y-lo.y<0.0001: continue # vertical skirt strips
		var tri:=PackedVector3Array([a,b,c])
		for bx in range(floori(lo.x/BUCKET),floori(hi.x/BUCKET)+1):
			for bz in range(floori(lo.y/BUCKET),floori(hi.y/BUCKET)+1):
				var k:=Vector2i(bx,bz)
				if not tris.has(k): tris[k]=[]
				tris[k].append(tri)
		n+=1
	return n

# Highest ground triangle directly under q, or -INF when nothing is drawn there.
func visible_ground(q:Vector2)->float:
	var best:=-INF
	for tri:PackedVector3Array in tris.get(Vector2i(floori(q.x/BUCKET),floori(q.y/BUCKET)),[]):
		var a:=Vector2(tri[0].x,tri[0].z)
		var b:=Vector2(tri[1].x,tri[1].z)
		var c:=Vector2(tri[2].x,tri[2].z)
		var den:=(b.y-c.y)*(a.x-c.x)+(c.x-b.x)*(a.y-c.y)
		if absf(den)<1e-9: continue
		var l1:=((b.y-c.y)*(q.x-c.x)+(c.x-b.x)*(q.y-c.y))/den
		var l2:=((c.y-a.y)*(q.x-c.x)+(a.x-c.x)*(q.y-c.y))/den
		var l3:=1.0-l1-l2
		if l1< -1e-5 or l2< -1e-5 or l3< -1e-5: continue
		best=maxf(best,l1*tri[0].y+l2*tri[1].y+l3*tri[2].y)
	return best

func _initialize()->void:
	call_deferred('go')

func go()->void:
	var game:Node=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var s:=W.new()
	s.inside=false
	s.low_fx=false
	game.s=s
	for at:Vector2 in [Vector2(110,0),Vector2(30,80),Vector2(-20,-70)]:
		s.p=at
		game.chunk_streamer.sync(s,0.0)
	check(game.chunk_streamer.stats().active==3 and game.chunk_streamer.stats().pending==0,'river, desert and forest views streamed in')
	var count:=0
	var meshes:=0
	for node in root.get_tree().get_nodes_in_group('terrain'):
		if node is MeshInstance3D and node.mesh!=null:
			count+=add_mesh(node)
			meshes+=1
	check(meshes>=4 and count>10000,'ground meshes collected: %d meshes, %d triangles'%[meshes,count])
	# Every region boundary, plus mesh edges (meadow plane, wilds grid) where a seam can hide.
	var segs:=[
		['wilds|garden x=-35.5',Vector2(-35.5,-65),Vector2(-35.5,110),Vector2.RIGHT],
		['lagoon|river x=77',Vector2(77,-55),Vector2(77,55),Vector2.RIGHT],
		['garden|lagoon x=36',Vector2(36,-29.5),Vector2(36,29.5),Vector2.RIGHT],
		['wilds|forest x=-115',Vector2(-115,-105),Vector2(-115,-29.5),Vector2.RIGHT],
		['desert east x=115',Vector2(115,55),Vector2(115,110),Vector2.RIGHT],
		['meadow plane x=105',Vector2(105,-67),Vector2(105,67),Vector2.RIGHT],
		['meadow plane x=-105',Vector2(-105,-67),Vector2(-105,67),Vector2.RIGHT],
		['core|desert y=29.5',Vector2(-155,29.5),Vector2(155,29.5),Vector2.DOWN],
		['core|forest y=-29.5',Vector2(-155,-29.5),Vector2(155,-29.5),Vector2.DOWN],
		['river|desert y=55',Vector2(77,55),Vector2(155,55),Vector2.DOWN],
		['river south y=-55',Vector2(77,-55),Vector2(155,-55),Vector2.DOWN],
		['wilds edge y=65',Vector2(-155,65),Vector2(-35.5,65),Vector2.DOWN],
		['wilds edge y=-65',Vector2(-155,-65),Vector2(-35.5,-65),Vector2.DOWN],
		['wilds grid y=-97.5',Vector2(-115,-97.5),Vector2(-35.5,-97.5),Vector2.DOWN],
		['meadow plane y=67',Vector2(-105,67),Vector2(105,67),Vector2.DOWN],
		['meadow plane y=-67',Vector2(-105,-67),Vector2(105,-67),Vector2.DOWN],
		['forest north y=-105',Vector2(-115,-104.9),Vector2(77,-104.9),Vector2.DOWN],
		['desert south y=110',Vector2(-35.5,109.9),Vector2(115,109.9),Vector2.DOWN],
	]
	var offsets:=[-10.0,-6.0,-3.0,-1.0,-0.3,-0.05,0.05,0.3,1.0,3.0,6.0,10.0]
	var worst_all:=0.0
	for seg:Array in segs:
		var a:Vector2=seg[1]
		var b:Vector2=seg[2]
		var nrm:Vector2=seg[3]
		var n:=int(a.distance_to(b)/0.75)
		var worst:=-INF
		var worst_at:=Vector2.ZERO
		var lift:=0.0
		var lift_at:=Vector2.ZERO
		var samples:=0
		var cliff:=0.0
		var cliff_at:=Vector2.ZERO
		for k in n+1:
			var base:=a.lerp(b,float(k)/n)
			for o:float in offsets:
				var q:=base+nrm*o
				if not walkable(q): continue
				var ground:=visible_ground(q)
				if ground==-INF: continue
				samples+=1
				var drawn:float=game.ground_y(q)
				var sink:=ground-drawn
				if sink>worst:
					worst=sink
					worst_at=q
				if drawn-W.height(q)>lift:
					lift=drawn-W.height(q)
					lift_at=q
			var l:=base-nrm*0.02
			var r:=base+nrm*0.02
			if walkable(l) and walkable(r):
				var jump:=absf(W.height(l)-W.height(r))
				if jump>cliff:
					cliff=jump
					cliff_at=base
		worst_all=maxf(worst_all,worst)
		check(samples>0 and worst<=TOL,'%s: ant never below visible ground (%d samples, worst %.3f m at %s)'%[seg[0],samples,worst,worst_at])
		check(lift<=LIFT,'%s: drawn ant stays on the shared walk height (lift %.3f m at %s)'%[seg[0],lift,lift_at])
		check(cliff<0.05,'%s: no height step across the seam (max %.3f m at %s)'%[seg[0],cliff,cliff_at])
	# Interior sweep of each biome on a coarse grid: the formula and the mesh agree everywhere.
	for b:String in ['river','desert','forest']:
		var r:=B.rect_of(b)
		var worst:=-INF
		var at:=Vector2.ZERO
		for x in range(int(r.position.x)+1,int(r.end.x),3):
			for z in range(int(r.position.y)+1,int(r.end.y),3):
				var q:=Vector2(x+0.37,z+0.61)
				if B.biome_at(q)!=b: continue
				var g:=visible_ground(q)
				if g==-INF: continue
				var sink:float=g-float(game.ground_y(q))
				if sink>worst:
					worst=sink
					at=q
		check(worst<=TOL,'%s interior: ant never below visible ground (worst %.3f m at %s)'%[b,worst,at])
		check(visible_ground(r.get_center())>-INF,'%s has its own ground mesh under its centre'%b)
	print('worst sink along seams %.3f m'%worst_all)
	print('TOTAL %d passed, %d failed'%[passed,failed])
	game.free()
	quit(1 if failed>0 else 0)
