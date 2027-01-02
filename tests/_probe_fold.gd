extends SceneTree
const W=preload('res://src/World.gd')
const E=preload('res://src/Envoy.gd')
func _initialize()->void: call_deferred('go')
func go()->void:
	var s:=W.new()
	s.inside=false
	s.cargo='crumb'
	s.p=E.FOLD+Vector2(0,1.2)
	var n:=0
	var last:=''
	while n<400:
		for i in 10:
			s.tick(.05)
			n+=10
		var a:=String(s.action())
		if a!=last:
			print("TICKS %d action=[%s]" % [n, a])
			last=a
	quit(0)
