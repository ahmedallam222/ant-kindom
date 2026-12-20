extends SceneTree
const W=preload('res://src/World.gd')
const Store=preload('res://src/Save.gd')
func _initialize()->void:
	var s:=W.new()
	s.ant_name='Dew'
	s.inside=false
	s.p=W.CAP
	s.interact()
	s.interact()
	s.p=Vector2(-1,-10)
	var store:=Store.new(88)
	store.base='user://test_legacy_'+str(Time.get_ticks_usec())+'_'
	var ok:=store.commit(s)
	if ok: print('FIXTURE=',ProjectSettings.globalize_path(store.base+'1'))
	quit(0 if ok else 1)
