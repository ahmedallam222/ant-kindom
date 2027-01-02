extends RefCounted
const Model=preload('res://src/World.gd')
var base: String
var revision:=0
var recovered:=false
var broken:=false
var migrated:=false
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
	if not data is Dictionary or data.get('schema') not in [1,2,3] or not data.get('data') is Dictionary: return {}
	if not data.get('revision') is int: return {}
	if not data.data.get('items') is Array or not data.data.get('workers') is Array: return {}
	if data.schema==1:
		var defaults:=Model.new().snapshot()
		for k in ['lefty','deep','den','away','recap','surface_trail','pin']:
			if not data.data.has(k): data.data[k]=defaults[k]
		for item:Dictionary in defaults.items:
			if item.get('deep',false): data.data.items.append(item)
	if data.schema<3:
		# Schema 1/2 -> 3: the atlas fields start fresh, every existing item belongs to zone 0 (garden, nest, cave).
		var fresh:=Model.new().snapshot()
		for k in ['zone','atlas','house','yard','street']:
			if not data.data.has(k): data.data[k]=fresh[k]
		if data.data.get('items') is Array:
			for item in data.data.items:
				if item is Dictionary and not item.has('zone'): item.zone=0
		data['from_schema']=data.schema
		data.schema=3
	if not data.data.has('fx'): data.data['fx']=-1
	if not data.data.has('fps_cap'): data.data['fps_cap']=60
	if not data.data.has('dyn_quality'): data.data['dyn_quality']=false
	if not data.data.has('challenge'): data.data['challenge']=1
	if not data.data.has('combat'): data.data['combat']=Model.Fight.make()
	if not data.data.has('director'): data.data['director']=Model.Director.make()
	if not data.data.has('river'): data.data['river']=Model.RiverMod.make()
	if not data.data.has('desert'): data.data['desert']=Model.DesertMod.make()
	if not data.data.has('forest'): data.data['forest']=Model.ForestMod.make()
	if not data.data.has('marsh'): data.data['marsh']=Model.MarshMod.make()
	if not data.data.has('cliff'): data.data['cliff']=Model.CliffMod.make()
	if not data.data.has('life'): data.data['life']=Model.LifeMod.make()
	if not data.data.has('ecology'): data.data['ecology']=Model.EcoLifeMod.make()
	if not data.data.has('pheromones'): data.data['pheromones']=Model.Pher.make()
	if not data.data.has('quests'): data.data['quests']=Model.QuestMod.make()
	if not data.data.has('squad'): data.data['squad']=Model.SquadMod.make()
	if not data.data.has('landmarks'): data.data['landmarks']=Model.LandmarkMod.make()
	if not data.data.has('vertical'): data.data['vertical']=Model.VertMod.make()
	if not data.data.has('expedition'): data.data['expedition']=Model.ExpMod.make()
	if not data.data.has('mutations'): data.data['mutations']=Model.MutMod.make()
	if not data.data.has('colony_rooms'): data.data['colony_rooms']=Model.RoomMod.make()
	if not data.data.has('bosses'): data.data['bosses']=Model.BossMod.make()
	if not data.data.has('territory'): data.data['territory']=Model.TerrMod.make()
	if not data.data.has('world_events'): data.data['world_events']=Model.WxMod.make()
	if not data.data.has('ecosystem'): data.data['ecosystem']=Model.EcoSys.make()
	# Workers carry their own id, and the counter never goes backwards: a save written before ids existed gets
	# each worker its position, which is what its team members and crew entries already meant, and the counter
	# goes one past the highest id so no number is ever handed out twice.
	var next_id:=Model.assign_missing_ids(data.data.workers)
	if not data.data.get('wid') is int: data.data['wid']=next_id
	# A save from before workers could be lost has lost nobody.
	if data.data.get('atlas') is Dictionary and data.data.atlas.get('nursery') is Dictionary:
		if not data.data.atlas.nursery.get('lost') is int: data.data.atlas.nursery['lost']=0
	data.data['wid']=maxi(int(data.data['wid']),next_id)
	if data.data.life is Dictionary: Model.fill_missing(data.data.life,Model.LifeMod.make())
	if data.data.get('ecology') is Dictionary: Model.EcoLifeMod.ensure(data.data.ecology)
	if data.data.get('squad') is Dictionary: Model.fill_missing(data.data.squad,Model.SquadMod.make())
	if data.data.get('landmarks') is Dictionary: Model.LandmarkMod.ensure(data.data.landmarks)
	if data.data.get('vertical') is Dictionary: Model.VertMod.ensure(data.data.vertical)
	if data.data.get('expedition') is Dictionary: Model.ExpMod.ensure(data.data.expedition)
	if data.data.get('mutations') is Dictionary: Model.MutMod.ensure(data.data.mutations)
	if data.data.get('colony_rooms') is Dictionary: Model.RoomMod.ensure(data.data.colony_rooms)
	if data.data.get('bosses') is Dictionary: Model.BossMod.ensure(data.data.bosses)
	if data.data.get('territory') is Dictionary: Model.TerrMod.ensure(data.data.territory)
	if data.data.get('world_events') is Dictionary: Model.WxMod.ensure(data.data.world_events)
	if data.data.get('ecosystem') is Dictionary: Model.EcoSys.ensure(data.data.ecosystem)
	if data.data.get('quests') is Dictionary: Model.CampMod.ensure_quests(data.data.quests)
	for k in Model.SAVE_FIELDS:
		if not data.data.has(k): return {}
	if not data.data.den is Dictionary or not data.data.lake is Dictionary: return {}
	if not data.data.den.has_all(['hunter','nurse','phase','opened','mask','vent','age']): return {}
	if not data.data.lake.get('riding') is bool: return {}
	for item in data.data.items:
		if not item is Dictionary or not item.get('at') is Vector2 or not item.at.is_finite() or not item.get('kind') is String or not item.get('inside') is bool: return {}
	for w in data.data.workers:
		if not w is Dictionary or not w.get('at') is Vector2 or not w.at.is_finite() or not w.has_all(['id','load','goal','delay','side','via']): return {}
	if data.data.deep and (data.data.inside or data.data.lake.riding): return {}
	var zone:Variant=data.data.zone
	if not (zone is int) or (zone!=0 and not Model.A.ROOMS.has(zone)): return {}
	for k in ['atlas','house','yard','street']:
		if not data.data[k] is Dictionary: return {}
	if not data.data.atlas.get('visited') is Dictionary or not data.data.atlas.get('tracks') is Dictionary or not data.data.atlas.get('log') is Array: return {}
	if zone!=0 and (data.data.deep or data.data.inside or data.data.lake.riding): return {}
	if zone!=5 and data.data.yard.get('rides',false): return {}
	Model.fill_missing(data.data.atlas,Model.A.make())
	Model.fill_missing(data.data.house,Model.A.House.make())
	Model.fill_missing(data.data.yard,Model.A.Yard.make())
	Model.fill_missing(data.data.street,Model.A.Street.make())
	if not data.data.p is Vector2 or not data.data.p.is_finite(): return {}
	if not data.data.atlas.nursery is Dictionary or not Model.A.Nursery.valid(data.data.atlas.nursery,data.data.workers): return {}
	if not data.data.atlas.team is Dictionary or not Model.A.Team.valid(data.data.atlas.team,data.data.workers): return {}
	if not data.data.atlas.wild is Dictionary or not Model.A.Wild.valid(data.data.atlas.wild): return {}
	if not data.data.atlas.eco is Dictionary or not Model.A.Eco.valid(data.data.atlas.eco,data.data.workers,data.data.atlas.team): return {}
	if not Model.A.Hunt.valid(data.data.atlas.hunter): return {}
	if not Model.A.Sea.valid(data.data): return {}
	if not Model.A.Pact.valid(data.data): return {}
	if not Model.Buddy.Care.valid(data.data): return {}
	if not Model.A.Climb.valid(data.data): return {}
	if not data.data.game_seed is int or not Model.A.Storm.valid(data.data.atlas.storm): return {}
	if not Model.Tunnel.valid(data.data): return {}
	if not Model.A.Council.valid(data.data.atlas.council): return {}
	if not Model.Fight.valid(data.data.combat): return {}
	if not Model.Director.valid(data.data.director): return {}
	for pair:Array in [['river',Model.RiverMod.make()],['desert',Model.DesertMod.make()],['forest',Model.ForestMod.make()],['marsh',Model.MarshMod.make()],['cliff',Model.CliffMod.make()],['life',Model.LifeMod.make()],['pheromones',Model.Pher.make()],['quests',Model.QuestMod.make()]]:
		var k:String=pair[0]
		if data.data.get(k) is Dictionary: Model.fill_missing(data.data[k],pair[1])
	if not Model.RiverMod.valid(data.data.river): return {}
	if not Model.DesertMod.valid(data.data.desert): return {}
	if not Model.ForestMod.valid(data.data.forest): return {}
	if not Model.MarshMod.valid(data.data.marsh): return {}
	if not Model.CliffMod.valid(data.data.cliff): return {}
	if not Model.LifeMod.valid(data.data.life): return {}
	if not Model.EcoLifeMod.valid(data.data.ecology): return {}
	if not Model.Pher.valid(data.data.pheromones): return {}
	if not Model.QuestMod.valid(data.data.quests): return {}
	if not Model.SquadMod.valid(data.data.squad): return {}
	if not Model.ExpMod.valid(data.data.expedition): return {}
	if not Model.MutMod.valid(data.data.mutations): return {}
	if not Model.RoomMod.valid(data.data.colony_rooms): return {}
	if not Model.BossMod.valid(data.data.bosses): return {}
	if not Model.TerrMod.valid(data.data.territory): return {}
	if not Model.WxMod.valid(data.data.world_events): return {}
	if not Model.EcoSys.valid(data.data.ecosystem): return {}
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
	migrated=latest.has('from_schema')
	return latest.get('data',{})
func commit(world:Model) -> bool:
	var next:=revision+1
	var path:=base+str(next%2)
	var bytes:=var_to_bytes({'schema':Model.SCHEMA,'revision':next,'data':world.snapshot()})
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var out:=FileAccess.open(path+'.tmp',FileAccess.WRITE)
	if out==null: return false
	out.store_buffer(ctx.finish())
	out.store_buffer(bytes)
	var write_err:=out.get_error()
	out.close()
	if write_err!=OK: return false
	if read_one(path+'.tmp').get('revision')!=next: return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(path+'.tmp'),ProjectSettings.globalize_path(path))!=OK: return false
	revision=next
	world.dirty=false
	return true
