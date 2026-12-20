extends RefCounted
const Model=preload('res://src/World.gd')
var base: String
var revision:=0
var recovered:=false
var broken:=false
func _init(slot:int=1) -> void:
	base='user://garden_%d_'%slot
func read_one(path:String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var raw:=FileAccess.get_file_as_bytes(path)
	if raw.size()<40 or raw.size()>2000000: return {}
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(raw.slice(32))
	if ctx.finish()!=raw.slice(0,32): return {}
	var data:Variant=bytes_to_var(raw.slice(32))
	if not data is Dictionary or data.get('schema') not in [1,2] or not data.get('data') is Dictionary: return {}
	if not data.get('revision') is int: return {}
	if data.schema==1:
		var defaults:=Model.new().snapshot()
		for k in ['lefty','deep','den','away','recap','surface_trail','pin']:
			if not data.data.has(k): data.data[k]=defaults[k]
		for item:Dictionary in defaults.items:
			if item.get('deep',false): data.data.items.append(item)
	for k in Model.SAVE_FIELDS:
		if not data.data.has(k): return {}
	if not data.data.den is Dictionary or not data.data.lake is Dictionary: return {}
	if not data.data.den.has_all(['hunter','nurse','phase','opened','mask','vent','age']): return {}
	if data.data.deep and (data.data.inside or data.data.lake.riding): return {}
	if not data.data.p is Vector2 or not data.data.p.is_finite() or data.data.workers.size()!=10: return {}
	return data
func load_best() -> Dictionary:
	var latest:Dictionary={}
	for slot in ['0','1']:
		var path:String=base+slot
		var d:=read_one(path)
		if d.is_empty() and FileAccess.file_exists(path): recovered=true
		if d.get('revision',0)>latest.get('revision',0): latest=d
	broken=latest.is_empty() and recovered
	revision=latest.get('revision',0)
	return latest.get('data',{})
func commit(world:Model) -> bool:
	var next:=revision+1
	var path:=base+str(next%2)
	var bytes:=var_to_bytes({'schema':2,'revision':next,'data':world.snapshot()})
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var out:=FileAccess.open(path+'.tmp',FileAccess.WRITE)
	if out==null: return false
	out.store_buffer(ctx.finish())
	out.store_buffer(bytes)
	out.close()
	if read_one(path+'.tmp').get('revision')!=next: return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(path+'.tmp'),ProjectSettings.globalize_path(path))!=OK: return false
	revision=next
	world.dirty=false
	return true
