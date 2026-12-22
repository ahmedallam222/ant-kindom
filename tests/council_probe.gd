extends SceneTree
# Microbenchmark of Council.step (including Envoy). Excludes rendering, all other systems and file IO.
const W=preload('res://src/World.gd')
const C=preload('res://src/Council.gd')
func _initialize()->void:
	var s:=W.new()
	s.inside=false
	s.p=C.STONE
	s.atlas.council.envoy.choice='cistern'
	s.atlas.council.envoy.phase='done'
	var samples:Array[float]=[]
	for batch in 110:
		var start:=Time.get_ticks_usec()
		for frame in 120:
			s.seconds+=1.0/60.0
			C.step(s,1.0/60.0,true)
		if batch>=10: samples.append(float(Time.get_ticks_usec()-start)/120.0)
	samples.sort()
	print('Council.step us/tick, 10 warmup + 100 batches of 120 ticks, median=%.2f p95=%.2f'%[(samples[49]+samples[50])*.5,samples[94]])
	quit(0 if C.valid(s.atlas.council) else 1)
