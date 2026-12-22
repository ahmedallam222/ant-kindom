extends SceneTree
const W = preload('res://src/World.gd')
const Streamer = preload('res://src/ChunkStreamer.gd')

var passed := 0
var failed := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print('PASS: ', msg)
	else:
		failed += 1
		print('FAIL: ', msg)

func _init() -> void:
	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.low_fx = false

	var st := Streamer.new()
	root.add_child(st)
	st.build(null)

	# Lazy: nothing built in core garden
	s.p = Vector2(0, 0)
	st.sync(s, 0.0)
	check(st.stats().active == 0 and st.stats().builds == 0, 'lazy build in core garden')

	# River builds once
	s.p = Vector2(90, 0)
	st.sync(s, 1.0)
	check(st.stats().active == 1 and st.stats().builds == 1, 'river view built lazily')

	# Desert builds (cap 3 in balanced)
	s.p = Vector2(30, 50)
	st.sync(s, 2.0)
	check(st.stats().active == 2 and st.stats().builds == 2, 'desert view built alongside river')

	# Forest builds (cap 3)
	s.p = Vector2(0, -50)
	st.sync(s, 3.0)
	check(st.stats().active == 3 and st.stats().builds == 3, 'forest view built up to cap 3')

	# Marsh builds and evicts oldest (river)
	s.p = Vector2(130, 50)
	st.sync(s, 3.5)
	check(st.stats().active == 3 and st.stats().builds == 4 and st.stats().evictions >= 1, 'marsh view streams and evicts oldest LRU view')

	# Cliff builds and evicts oldest (desert)
	s.p = Vector2(-130, -50)
	st.sync(s, 3.8)
	check(st.stats().active == 3 and st.stats().builds == 5 and st.stats().evictions >= 2, 'cliff view streams and evicts oldest LRU view')

	# Low FX evicts down to cap 1 (keeps most recently used: cliff)
	s.low_fx = true
	st.sync(s, 4.0)
	check(st.stats().active == 1 and st.stats().max_cap == 1 and st.stats().evictions >= 4, 'low_fx evicts LRU views to cap 1')

	# discard_hidden frees all
	st.discard_hidden()
	check(st.stats().active == 0, 'discard_hidden clears all active views')

	st.queue_free()
	print('chunk_streamer: %d passed, %d failed' % [passed, failed])
	quit(0 if failed == 0 else 1)
