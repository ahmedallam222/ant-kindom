extends Node3D
const W=preload('res://src/World.gd')
const Critter=preload('res://src/Critter.gd')
const Land=preload('res://src/Land.gd')
const Hud=preload('res://src/Hud.gd')
const Save=preload('res://src/Save.gd')
const Foes=preload('res://src/EnemyAI.gd')
const Reeds=preload('res://src/Reeds.gd')
const Sea=preload('res://src/Sea.gd')
var ocean:=preload('res://src/BluePass.gd').new()
const Motion = preload('res://src/Motion.gd')
var hunt_view:=preload('res://src/HuntView.gd').new()
var wild_view:=preload("res://src/WildView.gd").new()
var wild_life:=preload("res://src/WildLife.gd").new()
var fruit_view:=preload('res://src/StormView.gd').new()
var eco_view:=preload("res://src/EcoView.gd").new()
var council_view:=preload("res://src/CouncilView.gd").new()
var director_view:=preload('res://src/DirectorView.gd').new()
var chunk_streamer:=preload('res://src/ChunkStreamer.gd').new()
var ecology_view:=preload('res://src/EcologyView.gd').new()
var pheromone_view:=preload('res://src/PheromoneView.gd').new()
var living_view:=preload('res://src/LivingView.gd').new()
var landmark_view:=preload('res://src/LandmarkView.gd').new()
var vertical_view:=preload('res://src/VerticalView.gd').new()
var atmosphere_view:=preload('res://src/AtmosphereView.gd').new()
var colony_view:=preload('res://src/ColonyView.gd').new()
var phase4_view:=preload('res://src/Phase4View.gd').new()
var dressing:=preload('res://src/BiomeDressing.gd').new()
var ecosystem_view:=preload('res://src/EcosystemView.gd').new()
var warmup:=preload('res://src/Warmup.gd').new()
const Look=preload('res://src/MacroLook.gd')
const Landmarks=preload('res://src/Landmarks.gd')
const CamSolve=preload('res://src/CamSolve.gd')
const SAVE_GAP:=0.5
var frontier:=preload('res://src/Frontier.gd').new()
var root_view:=preload('res://src/RootView.gd').new()
var reeds:=Reeds.new()
var depth_view:=preload('res://src/DeepView.gd').new()
var ambience:=preload('res://src/Ambient.gd').new()
var music:=preload('res://src/Music.gd').new()
var s:=W.new()
var save:Save
var land:=Land.new()
var cam:=Camera3D.new()
var ui:=Hud.new()
var actors:Dictionary={}
var loose:Array[MeshInstance3D]=[]
var yaw:=0.0
var pitch:=0.44
var elapsed:=0.0
var save_retry:=0.0
var reset_arm_key:=''
var reset_arm_ms:=-100000
var preview:=0.0
var ground_fn:=Callable(self,'ground_y')
var suspended:=false
var audio:=preload('res://src/Audio.gd').new()
var player: AudioStreamPlayer = null
var _boss_prev := ""
var _gain_seen := -1
var dash_dust:=preload('res://src/DashDust.gd').new()
var _hero_stop:=0.0
var _bite_prev:=0.0
var _attn_target:=Vector3.ZERO
var _attn_weight:=0.0
var dt_last:=0.016
var valid:=false
var hud_timer:=0.0
var last_focus:=Vector3.ZERO
var _dyn_slow:=0
var _dyn_fast:=0
var _dyn_cool:=0.0

func _ready() -> void:
	get_tree().auto_accept_quit=false
	get_tree().quit_on_go_back=false
	add_child(land)
	land.build(s.game_seed)
	land.set_store(s.stocks)
	land.set_near_food(W.BioAct.near_food_ready(s))
	land.field.add_child(wild_view)
	wild_view.build(s.game_seed)
	land.field.add_child(wild_life)
	wild_life.build(land)
	land.field.add_child(eco_view)
	eco_view.build(land)
	land.field.add_child(council_view)
	council_view.build(land)
	land.field.add_child(director_view)
	director_view.build(land)
	land.field.add_child(chunk_streamer)
	chunk_streamer.build(land)
	land.field.add_child(ecology_view)
	ecology_view.build(land)
	land.field.add_child(pheromone_view)
	pheromone_view.build(land)
	land.field.add_child(living_view)
	living_view.build(land)
	land.field.add_child(landmark_view)
	landmark_view.build(land)
	land.field.add_child(vertical_view)
	vertical_view.build(land)
	land.field.add_child(atmosphere_view)
	atmosphere_view.build(land)
	add_child(colony_view)
	colony_view.build(land)
	land.field.add_child(phase4_view)
	phase4_view.build(land)
	land.field.add_child(dressing)
	dressing.build(land)
	land.field.add_child(ecosystem_view)
	ecosystem_view.build(land)
	land.field.add_child(fruit_view)
	fruit_view.build(land)
	land.field.add_child(hunt_view)
	hunt_view.build(land)
	land.field.add_child(reeds)
	reeds.build(land)
	land.field.add_child(root_view)
	root_view.build(land)
	add_child(dash_dust)
	dash_dust.setup()
	warmup.collect(phase4_view)
	warmup.collect(dressing)
	warmup.collect(ecosystem_view)
	warmup.collect(landmark_view)
	warmup.collect(vertical_view)
	warmup.collect(atmosphere_view)
	warmup.collect(living_view)
	warmup.collect(colony_view)
	warmup.collect(ecology_view)
	warmup.collect(pheromone_view)
	warmup.collect(director_view)
	warmup.collect(eco_view)
	warmup.collect(council_view)
	warmup.collect(hunt_view)
	warmup.collect(fruit_view)
	warmup.collect(wild_view)
	warmup.collect(wild_life)
	warmup.collect(reeds)
	warmup.collect(root_view)
	warmup.collect(land)
	add_child(depth_view)
	depth_view.build(land)
	add_child(ocean)
	ocean.build(land,depth_view)
	add_child(frontier)
	frontier.build(land,depth_view)
	add_child(warmup)
	chunk_streamer.ready_hook=warmup.collect
	if 'ready_hook' in frontier: frontier.ready_hook=warmup.collect
	cam.fov=57
	cam.near=0.075
	cam.far=260.0
	cam.cull_mask=0xFFFFF & ~(1<<19) # warm-up probes live on layer 20; the player camera never draws them
	add_child(cam)
	cam.current=true
	var layer:=CanvasLayer.new()
	layer.layer=1
	add_child(layer)
	layer.add_child(ui)
	ui.start(s)
	ui.command.connect(command)
	ui.orbit.connect(look)
	add_child(audio)
	audio.setup()
	player = audio.voices[0]
	add_child(ambience)
	add_child(music)
	show_title()
	quality()
	valid=true

func show_title() -> void:
	ui.ending_seen=-1
	ui.mode='title'
	ui.zoom=1.0
	ui.page=0
	ui.reset()
	ui.slot_names=[]
	for n in [1,2]:
		var f:=Save.new(n)
		var obj:=f.load_best()
		ui.slot_names.append('!' if f.broken else obj.get('ant_name',''))
	for key:String in actors:
		if key.begins_with("w"): actors[key].visible=false
	var language:=s.lang
	s=W.new()
	s.lang=language
	s.inside=false
	s.deep=true
	s.p=Vector2(-18.15,1.35)
	yaw=1.38
	s.face=Vector2(0.85,-0.58)
	s.nova='caught'
	s.scout=W.WEB
	ui.s=s
	ui.cam=cam
	ui.queue_redraw()
	save=null

# The second world is closed until the first one has a save. It used to be a second button with the
# same words and nothing to tell a new player what it was for.
func slot_open(n:int) -> bool:
	if n<=1: return true
	var first:=Save.new(1)
	return not first.load_best().is_empty()

func play(n:int) -> void:
	var f:=Save.new(n)
	var obj:=f.load_best()
	if f.broken: return
	save=f
	for key:String in actors:
		if key.begins_with("w"): actors[key].visible=false
	var language:=s.lang
	s=W.new()
	if obj.is_empty():
		# New slots vary event schedules only; keep the existing navigation mesh.
		s.game_seed=randi_range(1,2147483646)
		s.ant_name=ui.name_edit.text.strip_edges().left(14)
		if s.ant_name=='': s.ant_name='ندى' if language=='ar' else 'Dew'
		# The opening is one instruction: the goal line. The descend notice used to fire here, before
		# the player had carried anything, and it sent them away from the crumb 2.4 m from the spawn.
		# Start near the door so leaving the nest takes under 1.5 s.
		s.p=W.NEST_SPAWN
	else:
		s.restore(obj)
		s.resume_at(int(Time.get_unix_time_from_system()))
		if save.recovered: s.say('saved')
	s.lang=language
	ui.s=s
	ui.cam=cam
	ui.mode='book' if not W.Offline.report(s).is_empty() else 'play'
	ui.name_edit.release_focus()
	ui.reset()
	yaw=atan2(-s.face.x,-s.face.y) if s.deep or s.zone!=0 or s.atlas.sea.active or s.atlas.sea.swim else 0.0
	pitch=0.44
	elapsed=0
	quality()
	persist(false)
	ui.queue_redraw()

static func device_tier() -> int:
	if not OS.has_feature('mobile'): return 2
	var gpu:=RenderingServer.get_video_adapter_name().to_lower()
	for strong in ['adreno (tm) 7','adreno (tm) 8','immortalis','mali-g7','mali-g9','xclipse','apple']:
		if gpu.contains(strong) and OS.get_processor_count()>=8: return 2
	return 1

func quality() -> void:
	if s==null: return
	if s.fx<0: s.fx=0 if s.low_fx else device_tier()
	elif s.low_fx: s.fx=0
	elif s.fx==0: s.fx=1
	var cinema:=s.fx==2
	var pset:Dictionary=Look.preset(s.fx)
	Look.apply_quality(s.fx if s.fx>=0 else (0 if s.low_fx else 1))
	land.sun.shadow_enabled=bool(pset.shadows)
	land.sun.directional_shadow_max_distance=float(pset.shadow_distance)
	land.sun.directional_shadow_fade_start=0.38
	land.sun.shadow_bias=0.04
	land.sun.shadow_normal_bias=1.15
	land.sun.shadow_blur=1.6 if cinema else 2.2
	RenderingServer.directional_shadow_atlas_set_size(2048 if cinema else 1024,true)
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if s.fx<=0 else (Viewport.MSAA_4X if cinema else Viewport.MSAA_2X)
	get_viewport().scaling_3d_scale=float(pset.scaling_3d)
	var cap:=int(s.fps_cap)
	if cap!=30 and cap!=60: cap=60
	Engine.max_fps=cap
	land.cinematic(cinema)

func persist(live:bool=true) -> void:
	if save==null: return
	var now:=int(Time.get_unix_time_from_system())
	if live and not suspended and now>=s.accounted and s.away.is_empty():
		s.clock_base=now
		s.accounted=now
	elif s.clock_base==0:
		s.clock_base=now
		s.accounted=now
	if not save.commit(s):
		s.say('failed')
		save_retry=5.0
	else:
		save_retry=0.0
	elapsed=0

func cancel_pending()->void:
	if s==null: return
	if s.atlas.council.arm>0.0 or s.atlas.council.envoy.arm>0.0:
		s.atlas.council.arm=0.0
		s.atlas.council.envoy.arm=0.0
		if s.notice in ['cv_warning','ev_cost']: s.ttl=0.0

func _notification(what:int) -> void:
	if not valid or s==null: return
	if what==NOTIFICATION_OS_MEMORY_WARNING:
		frontier.discard_hidden()
		chunk_streamer.discard_hidden()
		if s.atlas is Dictionary and s.atlas.get('sea') is Dictionary and not bool(s.atlas.sea.get('active',false)): ocean.discard_hidden()
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		ambience.halt()
		music.halt()
		if not suspended: persist()
		get_tree().quit()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if ui.mode=='title': get_tree().quit()
		elif ui.mode=='book' and ui.book_tab!='journal':
			ui.book_tab='journal'
			ui.queue_redraw()
		elif ui.mode=='book': command('back')
		else: command('book')
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		if not suspended:
			ambience.halt()
			music.halt()
			cancel_pending()
			ui.reset()
			persist()
			frontier.discard_hidden()
			chunk_streamer.discard_hidden()
			suspended=true
	if what==NOTIFICATION_APPLICATION_FOCUS_IN or what==NOTIFICATION_APPLICATION_RESUMED:
		if suspended:
			if save!=null and s!=null:
				s.resume_at(int(Time.get_unix_time_from_system()))
				persist(false)
				ui.mode='book'
				ui.queue_redraw()
			suspended=false

func look(d:Vector2) -> void:
	if ui.mode=='play':
		yaw-=d.x*0.006
		pitch=clampf(pitch+d.y*0.004,-.15 if s.atlas.sea.active else .15,1.13)

func command(k:String) -> void:
	if ui.mode=='title':
		if k in ['ar','en']: s.lang=k
		if k=='credits': ui.mode='credits'
		if k in ['slot0','slot1']:
			if k=='slot1' and not slot_open(2): return
			play(1 if k=='slot0' else 2)
		if k in ['reset_slot0','reset_slot1']:
			var now_ms:=Time.get_ticks_msec()
			if reset_arm_key!=k or now_ms-reset_arm_ms>4000:
				reset_arm_key=k
				reset_arm_ms=now_ms
				return
			reset_arm_key=''
			reset_arm_ms=-100000
			var n:=1 if k=='reset_slot0' else 2
			for suffix in ['0','1','0.tmp','1.tmp']:
				var p:String='user://garden_%d_'%n+suffix
				if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
			show_title()
	elif ui.mode=='credits':
		if k in ['back','credits_back']: ui.mode='title'
		return
	elif k in ['back','book']:
		cancel_pending()
		ui.page=0
		ui.mode='book' if ui.mode=='play' else 'play'
		ui.reset()
		persist()
	elif ui.mode=='book':
		if k=='older': ui.page+=1
		if k=='newer': ui.page-=1
		if k=='pin': ui.toggle_pin()
		if k=='mute': s.muted=not s.muted
		if k=='hand': s.lefty=not s.lefty
		if k=='quality':
			s.fx=(s.fx+2)%3
			s.low_fx=s.fx==0
			quality()
		if k=='fps':
			s.fps_cap=30 if int(s.fps_cap)!=30 else 60
			quality()
			s.dirty=true
		if k=='dynq':
			s.dyn_quality=not bool(s.dyn_quality)
			s.dirty=true
		if k=='challenge':
			var cur:=int(s.get('challenge')) if s.get('challenge')!=null else 1
			s.set('challenge',(cur+1)%3)
			s.dirty=true
		if k=='tab_colony': ui.book_tab='colony'
		if k=='tab_p3': ui.book_tab='p3'
		if k=='tab_p4': ui.book_tab='p4'
		if k=='tab_campaign': ui.book_tab='campaign'
		if k=='tab_journal': ui.book_tab='journal'
		if k.begins_with('chc_'):
			W.CampMod.claim_chapter(s,k.substr(4))
			s.dirty=true
		if k=='bounty_claim':
			W.CampMod.claim_bounty(s)
			s.dirty=true
		if k.begins_with('mu_'):
			var kind:=k.substr(3)
			if kind=='guard' or kind=='scout' or kind=='medic' or kind in W.MutMod.MUTATIONS:
				if s.mutations is Dictionary:
					W.MutMod.unlock(s,kind)
					s.dirty=true
		if k.begins_with('ru_'):
			if k=='ru_collect':
				W.RoomMod.collect_food(s)
			elif not W.RoomMod.upgrade(s,k.substr(3)):
				# A tap that cannot pay used to do nothing at all, so it read as a dead button.
				s.say('cr_locked','pop')
			s.dirty=true
		if k=='spec_next':
			var specs:=W.LifeMod.SPECS
			var idx:=specs.find(String(s.life.get('spec','')))
			W.LifeMod.set_spec(s.life,specs[(idx+1)%specs.size()])
			s.dirty=true
		if k=='collect_dew':
			W.LifeMod.collect_honeydew(s)
			s.dirty=true
		if k=='add_aphid':
			W.LifeMod.upgrade_aphids(s)
			s.dirty=true
		if k=='found_daughter':
			W.LifeMod.found_daughter_colony(s)
		if k=='torch':
			W.LifeMod.light_torch(s.life)
			s.dirty=true
		if k=='fly':
			W.LifeMod.toggle_fly(s.life)
			s.dirty=true
		if k.begins_with('wp_'):
			if W.QuestMod.travel(s,k.substr(3)):
				ui.book_tab='journal'
				ui.mode='play'
				ui.reset()
		if k.begins_with('qt_'):
			W.QuestMod.track(s,k.substr(3))
		if k.begins_with('qc_'):
			W.QuestMod.claim(s,k.substr(3))
			s.dirty=true
		if k=='switch': s.lang='ar' if s.lang=='en' else 'en'
		if k=='menu':
			persist()
			show_title()
	else:
		var outdoors:bool=s.zone==0 and not s.inside and not s.deep and not bool(s.atlas.sea.active) and not bool(s.atlas.sea.swim)
		match k:
			'attack':
				if outdoors:
					s.squad_attack()
			'carry':
				if outdoors:
					s.squad_carry()
			'rally':
				if outdoors:
					s.squad_rally()
			'acid':
				if outdoors:
					s.acid_spray()
			'outpost':
				if outdoors:
					W.ExpMod.deploy_outpost(s)
					s.dirty=true
			'scent':
				# Retired player-facing scent drawing; keep the command as a no-op for old HUD taps.
				pass
			'torch':
				if outdoors:
					W.LifeMod.light_torch(s.life)
					s.dirty=true
			'fly':
				if outdoors:
					W.LifeMod.toggle_fly(s.life)
					s.dirty=true
			'use':
				var was:=s.inside
				var below:=s.deep
				var was_diving:bool=s.atlas.sea.active
				var origin_zone:=s.zone
				s.interact()
				if was!=s.inside or below!=s.deep or origin_zone!=s.zone or was_diving!=s.atlas.sea.active:
					if was_diving!=s.atlas.sea.active: pitch=.44
					yaw=atan2(-s.face.x,-s.face.y) if s.deep or s.zone!=0 or s.atlas.sea.active or s.atlas.sea.swim else 0.0
					last_focus=Vector3(400,400,400)
					s.velocity=Vector2.ZERO
					ui.reset()
			'swim':
				if Sea.can_swim(s):
					Sea.start(s)
					yaw=atan2(-s.face.x,-s.face.y)
					ui.reset()
			'sneak':
				if s.deep:
					s.den.sneak=not s.den.sneak
					s.say('hush' if s.den.sneak else 'normal')
			'bite': s.chomp()
			'buddy':
				if not W.A.Climb.on(s): W.Buddy.request(s)
			'sense': s.sense=not s.sense
			'zoom': ui.zoom=1.47 if ui.zoom<1.1 else (0.75 if ui.zoom>1.25 else 1.0)
			'weather':
				if OS.is_debug_build(): s.overcast=1 if not s.rain() else 0
			'advance':
				if OS.is_debug_build(): s.seconds+=360.0
	ui.queue_redraw()

var vertical_swim:=0.0
func _refresh_attention() -> void:
	_attn_weight=0.0
	var hero:Node3D=actors['hero']
	var origin:Vector3=hero.global_position
	var found:=false
	if s.bosses is Dictionary:
		var engaged:=String(s.bosses.get('engaged',''))
		if engaged!='':
			var boss_data:Variant=s.bosses.get(engaged)
			if boss_data is Dictionary:
				if boss_data.has('x') and boss_data.has('z'):
					var bp:=Vector2(float(boss_data.get('x')),float(boss_data.get('z')))
					_attn_target=Vector3(bp.x,W.height(bp),bp.y)
					found=true
	if not found:
		var best:=INF
		var hero_xz:=Vector2(origin.x,origin.z)
		for item in s.items:
			if not (item is Dictionary):
				continue
			var zone_i:int=int(item.get('zone',0))
			var inside_i:bool=bool(item.get('inside',false))
			var deep_i:bool=bool(item.get('deep',false))
			if zone_i!=s.zone or inside_i!=s.inside or deep_i!=s.deep:
				continue
			var q:Vector2=item.get('at',Vector2.ZERO)
			var distance:=hero_xz.distance_to(q)
			if distance<=6.0 and distance<best:
				best=distance
				_attn_target=Vector3(q.x,W.height(q),q.y)
				found=true
	if found:
		var distance:=origin.distance_to(_attn_target)
		_attn_weight=clampf((6.0-distance)/2.0,0.0,1.0)

## TURN_TIME is the wall-clock time a 90 degree turn takes to land within 10 degrees.
const TURN_TIME := 0.15
## Seconds for the honey-jar camera swing to settle at full pull: the old 0.85 per frame at 60 fps.
const JAR_SWING := 0.019

func actor(id:String,kind:String,q:Vector2,indoor:bool,direction:Vector2,speed:float,load_item:bool=false,bite:float=0.0,alert:float=0.0) -> void:
	if not actors.has(id):
		var a:=Critter.new()
		add_child(a)
		a.setup(kind, id.hash())
		actors[id]=a
	var c:Critter=actors[id]
	var fx_now:=s.fx if s.fx>=0 else (0 if s.low_fx else 1)
	var pset:Dictionary=Look.preset(fx_now)
	var cull:=float(pset.actor_cull)
	c.visible=((s.zone==0 and not s.deep) or id=='hero') and indoor==s.inside and q.distance_squared_to(s.p)<cull*cull
	if not c.visible: return
	if (s.low_fx or fx_now<=0) and id!='hero' and q.distance_squared_to(s.p)>float(pset.foliage_distance)*float(pset.foliage_distance) and Engine.get_process_frames()%3!=0: return
	var pos:=Vector3(q.x,0,q.y) if indoor or s.deep or s.zone!=0 else land.xyz(q)
	if id=='hero' and s.zone==5 and s.yard.rides:
		pos.y=W.A.Yard.can_height(s.yard)+0.12
	if direction.length_squared()<0.01: direction=Vector2(pos.x-c.position.x,pos.z-c.position.z)
	if direction.length_squared()>0.000001:
		# Turning is a time, not a per-frame fraction: a fixed 0.45 per frame turned the body four
		# times faster on a 120 Hz screen than on a 30 Hz one. TURN_TIME is how long a 90 degree
		# turn takes to settle within 10 degrees, whatever the frame rate.
		var turn_k: float = 0.45
		if dt_last > 0.0:
			turn_k = Motion.blend(dt_last, TURN_TIME)
		c.rotation.y=lerp_angle(c.rotation.y,atan2(-direction.x,-direction.y),turn_k)
	if id=='hero' and s.lake.riding: pos.y=0.23+sin(preview*1.6)*0.012
	c.position=pos
	c.set_alert(alert)
	if id=='hero':
		_refresh_attention()
		if _attn_weight>0.01:
			c.set_attention(_attn_target,_attn_weight)
		else:
			c.clear_attention()
	c.paddling=id=='hero' and (s.atlas.sea.active or s.atlas.sea.swim)
	c.terrain=ground_fn if not indoor and not s.deep and s.zone==0 and not (id=='hero' and s.lake.riding) else Callable()
	c.pose(preview,speed,load_item,bite)
	if id=='hero':
		dash_dust.step(dt_last,c.position,speed,c._footing)

## Sim-time multiplier for the hero's bite hit-stop. Ramps on the rising edge of a bite.
func hero_hitstop(dt: float, bite: float) -> float:
	if bite>0.35 and _bite_prev<=0.35:
		_hero_stop=0.06
	_hero_stop=maxf(0.0,_hero_stop-dt)
	_bite_prev=bite
	return 0.15 if _hero_stop>0.0 else 1.0

func update_scene(dt:float) -> void:
	land.set_store(s.stocks)
	land.set_near_food(W.BioAct.near_food_ready(s))
	var diving:bool=s.atlas.sea.active
	ocean.visible=diving
	ocean.budget(s,dt)
	if (diving or s.zone!=0 or s.deep or s.inside) and reeds.lake.wk.last_t>=0: reeds.lake.quiet()
	Critter.set_wet(land.meadow.wetness if s.zone==0 and not s.deep and not s.inside and not diving else 0.0)
	if s.zone==0 and not diving:
		land.reflect(s,dt)
		if not s.deep and not s.inside:
			reeds.sync(s,preview,dt)
			wild_view.visible=s.p.x<33
			if wild_view.visible: wild_view.sync(s,preview)
			wild_life.sync(s,preview)
			eco_view.sync(s,preview)
			council_view.sync(s,preview,dt)
			director_view.sync(s,preview)
			chunk_streamer.sync(s,preview)
			var boss_fight:bool=s.bosses is Dictionary and String(s.bosses.get('engaged',''))!=''
			chunk_streamer.set_combat_clear(boss_fight and String(s.bosses.get('engaged',''))=='mantis')
			if reeds!=null and reeds.lake!=null and reeds.lake.foliage!=null:
				reeds.lake.foliage.visible=not (boss_fight and String(s.bosses.get('engaged',''))=='frog')
			ecology_view.sync(s,preview)
			pheromone_view.sync(s,preview)
			living_view.sync(s,preview)
			landmark_view.sync(s,preview)
			vertical_view.sync(s,preview)
			atmosphere_view.sync(s,preview)
			phase4_view.sync(s,preview)
			dressing.sync(s,preview)
			ecosystem_view.sync(s,preview)
			fruit_view.sync(s,preview)
			hunt_view.sync(s,preview,dt)
	colony_view.sync(s,preview)
	if s.deep or diving:
		land.nest.visible=false
		land.field.visible=false
		land.sun.visible=false
		land.mote_mat.set_shader_parameter('amount',0.0)
	depth_view.sync(s,preview,cam)
	frontier.sync(s,preview,cam,ui,dt)
	if diving: frontier.film.visible=false
	var t:=s.seconds
	actor('hero','player',s.p,s.inside,s.face,s.velocity.length(),s.cargo in ['crumb','sugar'],maxf(0,s.bite*2.1))
	var hero:Critter=actors.hero
	var muts:Dictionary=s.mutations if s.mutations is Dictionary else {}
	hero.apply_look(int(muts.get('mandibles',0)),int(muts.get('claws',0)),int(muts.get('acid',0)))
	if not hero.has_node('Seed'):
		var seed_mesh:=land.orb(hero,Vector3(0,0.30,-0.78),Vector3(0.16,0.14,0.24),'c9842a',0.08)
		seed_mesh.name='Seed'
	hero.get_node('Seed').visible=s.cargo=='seed'
	if not hero.has_node('Pearl'):
		var pearl:=land.orb(hero,Vector3(0,0.31,-0.76),Vector3.ONE*0.18,'e8c15a',0.35)
		pearl.name='Pearl'
	hero.get_node('Pearl').visible=s.cargo=='pearl'
	if not hero.has_node('Fungus'):
		var mush:=land.orb(hero,Vector3(0,0.32,-0.76),Vector3(.22,.14,.20),'3ecfba',0.28)
		mush.name='Fungus'
	hero.get_node('Fungus').visible=s.cargo=='fungus'
	if not hero.has_node('Leaf'):
		var leaf:=land.orb(hero,Vector3(0,.36,-.78),Vector3(.34,.04,.52),'6a9a38',.06)
		leaf.name='Leaf'
		leaf.rotation.x=.42
		land.rod(leaf,Vector3(0,.22,-.28),Vector3(0,.22,.28),.012,'b7d45a')
		var brood:=land.orb(hero,Vector3(0,.33,-.76),Vector3(.24,.16,.18),'e8d2a0',.12)
		brood.name='Brood'
		for i in [-1,1]: land.orb(brood,Vector3(.12*i,.02,0),Vector3(.16,.18,.18),'f0e2c0',.08)
	hero.get_node('Leaf').visible=s.cargo=='leaf'
	hero.get_node('Brood').visible=s.cargo=='brood'
	var blob_visible: bool = not diving and not s.atlas.sea.swim and not s.inside and not s.deep
	hero.set_blob_shadow(blob_visible)
	hero.set_contact_ao(not diving and not s.atlas.sea.swim)
	hero.rotation.x=(.065*sin(preview*3.1)-vertical_swim*.48) if diving else 0.0
	if diving:
		for key:String in actors:
			if key!='hero': actors[key].visible=false
		for mesh in loose: mesh.visible=false
		hero.position=Sea.where(s)
		var look_dir:=Vector3(0,0,-1).rotated(Vector3.UP,yaw)
		var angle:=clampf(pitch-.29,-.44,.84)
		var delta:=Vector3(0,sin(angle),cos(angle)).rotated(Vector3.UP,yaw)*4.6*ui.zoom
		cam.position=hero.position+delta
		cam.position.y=clampf(cam.position.y,-Sea.depth_limit(Vector2(cam.position.x,cam.position.z))+.1,-.32)
		cam.look_at(hero.position+Vector3.UP*.38+look_dir*.52)
		ocean.sync(s,preview,cam)
		return
	if s.atlas.sea.swim: hero.position.y=.108+.036*sin(3.1*preview)
	if s.zone==0 and not s.inside and not s.deep and bool(s.life.get('flying',false)):
		hero.position.y+=2.6+0.15*sin(preview*3.5)
	if s.zone==0 and not s.inside and not s.deep and W.VertMod.climb_on(s):
		hero.position=Vector3(W.VertMod.TRUNK.x,W.VertMod.climb_y(s),W.VertMod.TRUNK.y)
	if hero is Critter:
		var climbing: float = 1.0 if s.zone == 0 and not s.inside and not s.deep and W.VertMod.climb_on(s) else 0.0
		(hero as Critter).ant_climb(climbing)
		(hero as Critter).ant_die(1.0 if s.faint_left > 0.0 else 0.0)
	var convoy:Vector2=s.lake.party
	for j in 3:
		var side:=Vector2(-0.72*j,(j%2)*0.43-0.2)
		if s.lake.arrived: side=Vector2(cos(j*2.08),sin(j*2.08))*1.7
		actor('reed'+str(j),'nurse' if j==0 else 'red',convoy+side,false,Vector2.ZERO,1.1 if s.lake.bridge and not s.lake.arrived else 0.0,j==0 and not s.lake.arrived)
	if s.lake.built_by=='red' or (s.share and not s.lake.bridge):
		actor('helper','guard',s.lake.help_pos,false,Vector2.ZERO,0.8)
	elif actors.has('helper'): actors.helper.visible=false
	if W.A.Pact.pending(s):
		var pact:Dictionary=s.atlas.pact
		var moving:bool=pact.stage=='guiding' and s.velocity.length()>.05
		actor('red_scout','red',W.A.Pact.pos(pact),false,W.COOKIE.direction_to(W.RED),2.2 if moving else 0.0)
	elif actors.has('red_scout'): actors.red_scout.visible=false
	var care:Dictionary=W.Buddy.Care.get_state(s)
	# Nova is the one surface actor with a beat inside the nest: she crosses to the web over
	# World.WEB, which sits in the nest bowl, and is caught there. actor() hides every actor whose
	# indoor flag disagrees with s.inside, so with a hard false she crossed and was caught without
	# ever being drawn. Only nova gets this, and only on the stretch where she is at the web.
	var nova_indoor:bool = s.inside and s.scout.distance_to(W.WEB) < 2.6
	actor('nova','nova',s.scout,nova_indoor,W.Buddy.Care.NURSE-s.scout if care.stage=='leading' else Vector2.ZERO,0.0 if s.nova=='caught' or s.bond.order=='wait' or care.stage=='waiting' else 1.0)
	var nurse_seen:bool=s.nova=='injured' and (care.stage!='none' or (s.known.has('alone') and not s.bond.aid))
	if nurse_seen: actor('nv_nurse','nurse',W.Buddy.Care.NURSE+Vector2(.55,.45),false,W.Buddy.Care.NURSE.direction_to(s.scout),0.0)
	elif actors.has('nv_nurse'): actors.nv_nurse.visible=false
	actor('spider','spider',s.spider,false,s.vibration-s.spider,4 if s.hunt>0 else 0,false,1 if s.hunt>0 else 0)
	if s.skip_spider: actors.spider.visible=false
	actor('queen','queen',Vector2(4,1.65),true,Vector2(-1,-0.2),0)
	for i in 2:
		var phase:=t*0.8+PI*i
		actor('n'+str(i),'nurse',Vector2(2.65+sin(phase),1.8*cos(phase)),true,Vector2(cos(phase),-sin(phase)),1.15,i==0)
	var foes:Array=s.atlas.get('enemies', [])
	for entry in foes:
		var foe:Dictionary=entry
		actor(String(foe['id']),String(foe['kind']),foe['at'],bool(foe['indoor']),foe['dir'],float(foe['spd']),false,0.0,float(foe['alert']))
	for i in s.workers.size():
		var w:Dictionary=s.workers[i]
		actor('w'+str(i),'worker',w.at,false,Vector2.ZERO,0 if w.delay>0 else 1.9,w.load)
	while loose.size()<s.items.size(): loose.append(land.orb(self,Vector3.ZERO,Vector3.ONE,'ffedb0'))
	# The crumb was a small dim orb on an orange floor: the player was told to fetch something they
	# could not see. The item the goal line is pointing at now breathes and glows, brighter than the
	# rest, so the thing to walk to is the thing that catches the eye.
	var goal_at:Vector2=ui.objective_pos()
	var breath:float=0.5+0.5*sin(float(Time.get_ticks_msec())/300.0)
	for i in loose.size():
		var mesh:=loose[i]
		mesh.visible=i<s.items.size() and s.items[i].get('zone',0)==s.zone and s.items[i].inside==s.inside and s.items[i].get('deep',false)==s.deep
		if mesh.visible:
			var q:Vector2=s.items[i].at
			var is_seed:bool=s.items[i].kind=='seed'
			mesh.position=Vector3(q.x,.21,q.y) if s.deep or s.inside or s.zone!=0 else land.xyz(q,0.21)
			var is_goal:bool=q.distance_to(goal_at)<0.05
			var base:Vector3=Vector3(0.43,0.44,0.8) if is_seed else Vector3.ONE*0.45
			mesh.scale=base*1.1*(1.0+0.12*breath) if is_goal else base
			var glow:float=1.4+0.6*breath if is_goal else 0.34
			mesh.material_override=land.mat('60ffe0' if s.items[i].kind=='fungus' else 'ffd277' if s.items[i].kind=='pearl' else ('ffb737' if is_seed else ('fff2c2' if is_goal else 'fff8db')),glow)
	var center:=hero.position+Vector3.UP*0.26
	if center.distance_to(last_focus)>3: last_focus=center
	last_focus=last_focus.lerp(center,1.0-exp(-20.0*dt))
	center=last_focus
	var height_angle:=maxf(0.68,pitch) if s.inside else (maxf(0.54,pitch) if s.lake.riding else pitch)
	var dist:=4.15 if s.inside else ((6.6 if s.hunt>0 or s.lake.phase in ['warn','strike'] else 5.2)*ui.zoom)
	if s.zone==0 and not s.inside and not s.deep and s.bosses is Dictionary and String(s.bosses.get('engaged',''))!='':
		height_angle=maxf(height_angle,0.78)
		dist=maxf(dist,6.2*ui.zoom)
	if s.zone!=0:
		dist=5.2*ui.zoom
		height_angle=maxf(.35,pitch)
		if s.zone==5 and s.yard.rides: height_angle=maxf(1.12,pitch)
	if ui.mode=='title':
		height_angle=0.295
		dist=3.22
		center-=Vector3.RIGHT.rotated(Vector3.UP,yaw)*1.10
	if s.deep and ui.mode!='title':
		dist=(6.9 if s.den.phase in ['warn','chase'] else 5.45)*ui.zoom
		height_angle=maxf(0.24,pitch)
	var attention:=W.A.Storm.attention(s)
	height_angle=lerpf(height_angle,.16,attention)
	dist+=attention*1.2
	# Tall landmark framing: the honey jar rim stands 7.4 m above the pool, so while the hero works
	# it the camera pulls back, lifts its angle and raises the aim until the rim sits inside the
	# frame with the hero still on screen. The effect fades out by 6 m from the jar.
	if s.zone==0 and not s.inside and not s.deep and ui.mode=='play':
		var jar_gap:=s.p.distance_to(Landmarks.HONEY)
		var near_jar:=clampf(1.0-(jar_gap-2.5)/3.5,0.0,1.0)
		if near_jar>0.0:
			dist=lerpf(dist,12.0,near_jar)
			height_angle=lerpf(height_angle,0.60,near_jar)
			center.y+=1.8*near_jar
			# Keep the camera on the far side of the hero from the jar so its body cannot hide the ant.
			var away:Vector2=s.p-Landmarks.HONEY
			if away.length_squared()>0.0001:
				away=away.normalized()
				# A swing that settles in a time, not in a fraction of the angle per frame: the old
				# 0.85 per frame put the camera 19 degrees apart at 30 and 144 fps while walking in.
				yaw=Motion.approach_angle(yaw,atan2(away.x,away.y),dt,JAR_SWING/maxf(near_jar,0.001))
	var offset:=Vector3(0,sin(height_angle),cos(height_angle)).rotated(Vector3.UP,yaw)
	var desired:=center+offset*dist
	if s.inside:
		desired.x=clampf(desired.x,-6.2,6.2)
		desired.z=clampf(desired.z,-5.55,5.6)
	elif s.zone!=0 or s.deep:
		# Keep the sightline on the player's side of solid walls, even with a wide zoom.
		for i in range(1,17):
			var probe:=center.lerp(desired,float(i)/16.0)
			var q:=Vector2(probe.x,probe.z)
			if obstructed(q):
				desired=center.lerp(desired,maxf(.05,(i-1.0)/16.0))
				desired.y=maxf(desired.y,center.y+1.25)
				break
	else:
		for i in range(1,9):
			var a:=float(i)/8.0
			var sample:=center.lerp(desired,a)
			var obstacle:=ground_y(Vector2(sample.x,sample.z))
			if sample.y<obstacle+0.24: desired.y+=(obstacle+0.24-sample.y)/a
		if not W.A.Climb.on(s): desired=root_view.ground_camera(center,desired)
		var extra:Array=[]
		if chunk_streamer!=null and chunk_streamer.has_method('camera_blockers'):
			extra=chunk_streamer.camera_blockers()
		var boss_at:=Vector3(INF,INF,INF)
		if s.bosses is Dictionary and String(s.bosses.get('engaged',''))!='':
			var engaged:=String(s.bosses.engaged)
			var b:Dictionary=s.bosses.get(engaged,{})
			if b is Dictionary:
				var bq:=Vector2(float(b.get('x',0.0)),float(b.get('z',0.0)))
				boss_at=Vector3(bq.x,ground_y(bq)+0.45,bq.y)
		desired=CamSolve.solve(center,desired,Callable(self,'ground_y'),extra,boss_at)
		if is_finite(boss_at.x):
			desired.y=maxf(desired.y,ground_y(Vector2(desired.x,desired.z))+4.8)
			desired.y=maxf(desired.y,center.y+4.2)
	if s.director is Dictionary and String(s.director.get('phase',''))=='active' and String(s.director.get('event','')) in ['giant_step','lawn_mower']:
		desired+=Vector3(sin(preview*47.0),cos(preview*53.0)*0.6,sin(preview*41.0))*0.14
	if cam.position.length()<0.05 or cam.position.distance_to(desired)>6.5:
		cam.position=desired
	else:
		cam.position=cam.position.lerp(desired,1.0-exp(-14.0*maxf(dt,0.001)))
	if s.zone==0 and not s.inside and not s.deep:
		cam.position.y=maxf(cam.position.y,ground_y(Vector2(cam.position.x,cam.position.z))+0.38)
	var target:=center+Vector3(0,0.02+attention*1.48,-0.84).rotated(Vector3.UP,yaw)
	if s.bosses is Dictionary and String(s.bosses.get('engaged',''))!='':
		var engaged2:=String(s.bosses.engaged)
		var b2:Dictionary=s.bosses.get(engaged2,{})
		if b2 is Dictionary:
			var bq2:=Vector2(float(b2.get('x',0.0)),float(b2.get('z',0.0)))
			target=target.lerp(Vector3(bq2.x,ground_y(bq2)+0.55,bq2.y),0.38)
	if Vector2(target.x-cam.position.x,target.z-cam.position.z).length()<0.12: target.z-=0.17
	cam.look_at(target)
	root_view.sync(s,preview,dt,cam,hero,self)

func obstructed(q:Vector2) -> bool:
	if s.deep: return not W.D.valid(q,s.den)
	if absf(q.x)>23.45 or absf(q.y)>16.45: return true
	match s.zone:
		2:
			if W.A.House.FRIDGE.has_point(q): return true
			for leg:Vector2 in W.A.House.LEGS:
				if leg.distance_squared_to(q)<.85: return true
		5:
			if not s.yard.rides and s.yard.cs!='lift' and q.distance_to(W.A.Yard.can_pos(s.yard))<2.15: return true
		6:
			return q.y< -12.0 or (q.x>20 and q.y<7.0)
	return false

func ground_y(q:Vector2) -> float:
	var h:float=W.height(q)
	if wild_view!=null and wild_view.has_method('surface_at'):
		var wh:float=wild_view.call('surface_at',q.x,q.y)
		if not is_nan(wh) and wh>h: h=wh
	if chunk_streamer!=null:
		var ch:float=chunk_streamer.surface_at(q)
		if not is_nan(ch) and ch>h: h=ch
	if vertical_view!=null:
		var vh:float=vertical_view.surface_at(q.x,q.y)
		if not is_nan(vh) and vh>h: h=vh
	return h

func _physics_process(dt:float) -> void:
	if s==null or suspended or ui.mode!='play': return
	if not s.away.is_empty(): s.begin_play(int(Time.get_unix_time_from_system()))
	var move:=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	if ui.stick.length()>0.03: move=ui.stick
	yaw+=dt*1.9*(float(Input.is_key_pressed(KEY_LEFT))-float(Input.is_key_pressed(KEY_RIGHT)))
	ui.bearing=yaw
	var channel_chime:=s.audio_event=='chime'
	var axis:=float(ui.fingers.values().has('sink') or Input.is_key_pressed(KEY_R))-float(ui.fingers.values().has('rise') or Input.is_key_pressed(KEY_T))
	var diving:bool=s.atlas.sea.active
	var old_depth:float=s.atlas.sea.depth
	# Grip input must not depend on rendering cadence or a second finger dragging.
	var travel:=W.A.Climb.stick(s,move) if W.A.Climb.on(s) else move.rotated(-yaw)
	if W.VertMod.climb_on(s): travel=move
	dt_last=dt
	var sim_dt:=dt*hero_hitstop(dt,s.bite)
	if s.squad is Dictionary and float(s.squad.get('hitstop',0.0))>0.0:
		sim_dt*=0.12
	s.tick(sim_dt,travel,ui.fingers.values().has('run') or Input.is_key_pressed(KEY_SHIFT),axis)
	var grounded: bool = not s.inside and not s.deep and s.zone == 0 and not s.lake.riding and not s.atlas.sea.active and not bool(s.life.get('flying',false))
	if audio.steps(sim_dt, s.velocity.length(), grounded): audio.play('step')
	var engaged: String = String(s.bosses.get('engaged','')) if s.bosses is Dictionary else ''
	if engaged != '' and _boss_prev == '':
		audio.play('bell')
	_boss_prev = engaged
	if s.squad is Dictionary and float(s.squad.get('haptic',0.0))>0.0:
		Input.vibrate_handheld(int(clampf(float(s.squad.haptic)*80.0,12.0,28.0)))
		s.squad['haptic']=0.0
	vertical_swim=lerpf(vertical_swim,clampf((s.atlas.sea.depth-old_depth)/maxf(.0001,dt*4.25),-1,1),1.0-exp(-dt*9)) if diving else 0.0
	if diving and not s.atlas.sea.active:
		yaw=atan2(-s.face.x,-s.face.y)
		pitch=.44
		ui.reset()
		last_focus=Vector3.ONE*400
	if channel_chime: s.audio_event='chime'
	if s.muted: s.audio_event=''
	audio.set_muted(s.muted)
	if s.volume != _gain_seen:
		_gain_seen = s.volume
		audio.set_gain(clampf(float(s.volume)/100.0,0.0,1.0))
	if s.audio_event!='': audio.play(s.audio_event); s.audio_event=''
	if save_retry>0.0: save_retry=maxf(0.0,save_retry-dt)
	elapsed+=dt
	if (elapsed>12 or (s.dirty and elapsed>=SAVE_GAP)) and save_retry<=0.0: persist()

func _govern_quality(dt:float) -> void:
	if s==null or not bool(s.dyn_quality) or ui.mode!='play': return
	_dyn_cool=maxf(0.0,_dyn_cool-dt)
	var cap:=30 if int(s.fps_cap)==30 else 60
	var budget:=1.0/float(cap)
	if dt>budget*1.18:
		_dyn_slow+=1
		_dyn_fast=0
	elif dt<budget*0.92:
		_dyn_fast+=1
		_dyn_slow=0
	if _dyn_cool>0.0: return
	if _dyn_slow>=36 and s.fx>0:
		s.fx-=1
		s.low_fx=s.fx==0
		quality()
		_dyn_cool=3.5
		_dyn_slow=0
	elif _dyn_fast>=150 and s.fx<2:
		s.fx+=1
		s.low_fx=false
		quality()
		_dyn_cool=5.0
		_dyn_fast=0

var rim_l:OmniLight3D
var fill_l:OmniLight3D
var side_l:OmniLight3D

func hero_rig(hero:Node3D) -> void:
	if rim_l == null:
		rim_l = OmniLight3D.new()
		rim_l.light_color = Color(0.66, 0.82, 1.0)
		rim_l.light_energy = 2.2
		rim_l.omni_range = 5.5
		rim_l.shadow_enabled = false
		rim_l.light_cull_mask = 0xFFFFF & ~4
	if rim_l.get_parent() == null:
		add_child(rim_l)
	if fill_l == null:
		fill_l = OmniLight3D.new()
		fill_l.light_color = Color(0.62, 0.80, 1.0)
		fill_l.light_energy = 0.9
		fill_l.omni_range = 3.6
		fill_l.shadow_enabled = false
		fill_l.light_cull_mask = 0xFFFFF & ~4
	if fill_l.get_parent() == null:
		add_child(fill_l)
	if side_l == null:
		side_l = OmniLight3D.new()
		side_l.light_color = Color(0.72, 0.84, 1.0)
		side_l.light_energy = 0.8
		side_l.omni_range = 4.0
		side_l.shadow_enabled = false
		side_l.light_cull_mask = 0xFFFFF & ~4
	if side_l.get_parent() == null:
		add_child(side_l)
	var fwd:Vector3 = -cam.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() <= 0.001:
		return
	fwd = fwd.normalized()
	var side:Vector3 = fwd.cross(Vector3.UP).normalized()
	rim_l.global_position = hero.global_position - fwd * 1.3 - side * 1.7 + Vector3(0, 2.0, 0)
	fill_l.global_position = hero.global_position + fwd * 1.5 - side * 1.1 + Vector3(0, 2.1, 0)
	side_l.global_position = hero.global_position + side * 2.0 - fwd * 0.4 + Vector3(0, 0.55, 0)
	rim_l.visible = true
	fill_l.visible = true
	side_l.visible = true

func hero_rig_hide() -> void:
	if is_instance_valid(rim_l):
		rim_l.visible = false
	if is_instance_valid(fill_l):
		fill_l.visible = false
	if is_instance_valid(side_l):
		side_l.visible = false
func _process(dt:float) -> void:
	if s==null: return
	ambience.mix_scene(s,dt,suspended or ui.mode!='play' or s.muted)
	music.mix_scene(s,dt,suspended or ui.mode!='play' or s.muted)
	if suspended or ui.mode=='book': return
	_govern_quality(dt)
	preview+=dt
	if ui.mode=='play' and not suspended:
		Foes.step(s,dt,s.seconds,not s.inside and not s.deep and s.zone == 0)
	update_scene(dt)
	warmup.step(cam)
	var hero_node:Node3D=null
	if actors.has('hero'): hero_node=actors['hero'] as Node3D
	if hero_node!=null: hero_rig(hero_node)
	else: hero_rig_hide()
	if s.inside and warmup.pending()>0:
		warmup.step(cam)
	hud_timer+=dt
	if hud_timer>0.04:
		ui.queue_redraw()
		hud_timer=0
