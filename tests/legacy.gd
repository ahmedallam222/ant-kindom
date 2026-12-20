extends SceneTree
const World=preload('res://src/World.gd')
const Store=preload('res://src/Save.gd')
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1:
		print('Usage: --script res://tests/legacy.gd -- /absolute/path/to/disposable-v02-save')
		quit(2)
		return
	var f:=Store.new(883)
	var snapshot:=f.read_one(args[0])
	if snapshot.is_empty():
		print('FAIL | Legacy format not readable')
		quit(1)
		return
	var w:=World.new()
	w.restore(snapshot.data)
	var success:bool=(w.ant_name=='Dew' and w.p==Vector2(-1,-10) and w.cargo=='sugar' and w.remaining==11 and w.known.has('mark') and not w.deep and not w.den.opened and w.items.size()==8)
	print(('PASS' if success else 'FAIL')+' | Existing 0.2 save retains ant, cargo, position, known facts, inventory and adds four cave seeds')
	quit(0 if success else 1)
