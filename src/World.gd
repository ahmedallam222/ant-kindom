extends RefCounted
const D=preload('res://src/Depths.gd')
const Tunnel=preload('res://src/Tunnel.gd')
const Offline=preload('res://src/Away.gd')
var deep:=false
var den:Dictionary=D.make()
var away:Dictionary={}
var recap:Dictionary={}
var surface_trail:Dictionary={}
var pin:Dictionary={}

const Hunger=preload('res://src/Hunger.gd')
const Thief=preload('res://src/Thief.gd')
const Buddy=preload('res://src/Companion.gd')
const A=preload('res://src/Atlas.gd')
const AwayRates=preload('res://src/AwayRates.gd')
const Night=preload('res://src/NightCycle.gd')
const Fight=preload('res://src/Combat.gd')
const Director=preload('res://src/WorldDirector.gd')
const Biomes=preload('res://src/BiomeRegistry.gd')
const RiverMod=preload('res://src/River.gd')
const DesertMod=preload('res://src/Desert.gd')
const ForestMod=preload('res://src/Forest.gd')
const MarshMod=preload('res://src/Marsh.gd')
const CliffMod=preload('res://src/Cliff.gd')
const LifeMod=preload('res://src/ColonyLife.gd')
const EcoLifeMod=preload('res://src/Ecology.gd')
const BioAct=preload('res://src/BiomeInteract.gd')
const Pher=preload('res://src/Pheromone.gd')
const QuestMod=preload('res://src/Quests.gd')
const SquadMod=preload('res://src/Squad.gd')
const SpiderMod=preload('res://src/JumpingSpider.gd')
const RhinoMod=preload('res://src/RhinoBeetle.gd')
const HerdMod=preload('res://src/AphidHerd.gd')
const ChainMod=preload('res://src/FoodChain.gd')
const LandmarkMod=preload('res://src/Landmarks.gd')
const VertMod=preload('res://src/Vertical.gd')
const ExpMod=preload('res://src/Expedition.gd')
const MutMod=preload('res://src/Mutations.gd')
const RoomMod=preload('res://src/ColonyRooms.gd')
const BossMod=preload('res://src/Bosses.gd')
const TerrMod=preload('res://src/Territory.gd')
const WxMod=preload('res://src/WorldEvents.gd')
const EcoSys=preload('res://src/Ecosystem.gd')
const CampMod=preload('res://src/Campaign.gd')
var bond:Dictionary=Buddy.init()
var low_fx:=false
var fx:=-1 # 0 light, 1 balanced, 2 cinematic; -1 until the device is measured
var fps_cap:=60 # 30 or 60; Settings toggle
var dyn_quality:=false # optional thermal/FPS governor
var challenge:=1 # 0 calm, 1 balanced, 2 harsh
var combat:Dictionary=Fight.make()
var director:Dictionary=Director.make()
var river:Dictionary=RiverMod.make()
var desert:Dictionary=DesertMod.make()
var forest:Dictionary=ForestMod.make()
var marsh:Dictionary=MarshMod.make()
var cliff:Dictionary=CliffMod.make()
var life:Dictionary=LifeMod.make()
var ecology:Dictionary=EcoLifeMod.make()
var pheromones:Dictionary=Pher.make()
var quests:Dictionary=QuestMod.make()
var squad:Dictionary=SquadMod.make()
var landmarks:Dictionary=LandmarkMod.make()
var vertical:Dictionary=VertMod.make()
var expedition:Dictionary=ExpMod.make()
var mutations:Dictionary=MutMod.make()
var colony_rooms:Dictionary=RoomMod.make()
var bosses:Dictionary=BossMod.make()
var territory:Dictionary=TerrMod.make()
var world_events:Dictionary=WxMod.make()
var ecosystem:Dictionary=EcoSys.make()
var muted:=false
var volume:=100 # Master volume percent; saved with the game, not yet exposed in the UI.
var lefty:=false
const Brains=preload('res://src/Brains.gd')
const L=preload('res://src/Lagoon.gd')
var intel:Dictionary={}
var lake:Dictionary=L.make()
# Atlas (schema 3): zone 0 = garden/nest/cave layers, 2 house, 5 yard, 6 street. Room state is plain Variants.
var zone:int=0
var atlas:Dictionary=A.make()
var house:Dictionary=A.House.make()
var yard:Dictionary=A.Yard.make()
var street:Dictionary=A.Street.make()
# The garden's own state: only the near food node's cooldown lives here for now.
var garden:Dictionary={}
# Logical space is the XZ plane. Surface height is shared by movement and the renderer.
const HOME := Vector2(0,18)
const EXIT := Vector2(0,-5)
# Start new games near the nest door for a quick exit.
const NEST_SPAWN := Vector2(0,-2.2)
const STORE := Vector2(-3,1)
const CAP := Vector2(0,-16)
const PLUG := Vector2(-3.36,-16.0)
const WEB := Vector2(1,0)
const ANCHOR := Vector2(-0.6,1.2)
const LURE := Vector2(4,1)
const STEM := Vector2(-9,10)
const POOL := Vector2(9,9)
const DRAIN := Vector2(5.7,9)
const COOKIE := Vector2(17,-6)
const RED := Vector2(28,-16)
const CRYSTAL := Vector2(-24,-12)
const RAMP_END := Vector2(-9,-10)
const WALK := 4.0
const RUN := 7.0
const REACH := 1.65
const SCHEMA:=3
const SAVE_FIELDS := ['lefty','deep','den','away','recap','surface_trail','pin','muted','volume','bond','low_fx','fx','fps_cap','dyn_quality','challenge','combat','director','river','desert','forest','marsh','cliff','life','ecology','pheromones','quests','squad','landmarks','vertical','expedition','mutations','colony_rooms','bosses','territory','world_events','ecosystem','lake','intel','p','face','inside','seconds','cargo','items','energy','hp','nova','scout','rescuer','spider','vibration','hunt','stun','escaped_at','stocks','hunger','thief','remaining','known','workers','wid','taken','share','drained','caravan','alarm','clock_base','accounted','game_seed','lang','trail','water_saved','leg','ant_name','injury','stamina_delay','bite','lure_time','overcast','zone','atlas','house','yard','street','garden']
var p := Vector2(0,-2.2)
var face := Vector2.UP
var inside := true
var seconds := 0.0
## The last thing that changed in the colony, and until when it holds the guidance line. A result,
## shown in the instruction's own place for a few seconds, never a second line beside it.
var changed := ''
var changed_until := 0.0
var cargo := ''
var items: Array = []
var energy := 100.0
var hp := 100.0
const FAINT_WINDOW: float=0.7
var faint_left: float=0.0
var nova := 'crossing'
var scout := Vector2(8,-2)
var rescuer := ''
var spider := Vector2(2,-2.6)
var vibration := WEB
var hunt := 0.0
var stun := 0.0
var escaped_at := 0.0
var stocks := 12
## Deliveries made since the colony started. The opening repeats the gather-and-store loop until
## this is 3, because a verb pressed once is not a verb learned.
var trips := 0
var hunger:Dictionary=Hunger.make()
var rations_eaten:int=0
var stolen:int=0
var thief:Dictionary=Thief.make()
# Test hook: parks the hunger clock so a suite can measure a mechanic without the pantry moving.
var no_eat:bool=false
var no_thief:bool=false

## Everything that may lower the pantry without the player doing it.
func eaten_and_stolen() -> int:
	return rations_eaten + stolen
var remaining := 12
var known: Array = []
var workers: Array = []
## The next worker id. Never reused, never rewound, saved with the world: a retired number stays retired
## so a reference a team or a crew holds can never come to mean a different ant.
var wid := 0
var taken := 0
var share := false
var drained := false
var caravan := Vector2(28,-16)
var alarm := 0.0
var clock_base := 0
var accounted := 0
var game_seed := 8814
var lang := 'ar'
var trail := false
var water_saved := ''
var leg := false
var ant_name := 'ندى'
var injury := 0.0
var stamina_delay := 0.0
var bite := 0.0
var lure_time := 0.0
var overcast := -1
var sense := false
var notice := ''
var ttl := 0.0
var audio_event := ''
var dirty := false
## The opening line is spoken once and is not a fact: it teaches nothing and must not appear in
## known, where the tests read it as progress the player has made.
var nurse_spoke := false
var velocity := Vector2.ZERO
var roll := 0.0
var held := false
var skip_spider := false
var block_scent := false

func _init() -> void:
	items = [{'kind':'seed','at':Vector2(-1,5),'inside':false,'zone':0},{'kind':'seed','at':Vector2(3,4),'inside':false,'zone':0},{'kind':'crumb','at':Vector2(1.8,-3.0),'inside':true,'zone':0},{'kind':'crumb','at':Vector2(-2.4,14),'inside':false,'zone':0}]
	for pos in [Vector2(-5.8,7.9),Vector2(5.8,7.9),Vector2(-4,-6.1),Vector2(4,-6.1)]:
		items.append({'kind':'seed','at':pos,'inside':false,'deep':true,'zone':0})
	for i in 10:
		workers.append({'id':i,'at':HOME+Vector2(-1.0-i*0.65,0.2*sin(i)),'load':false,'goal':0,'delay':i*1.7,'informed':false,'side':i%2,'via':false})
	wid=10

func say(key:String, sound:String='bell') -> void:
	notice=key
	ttl=3.2
	audio_event=sound

func fact(key:String) -> void:
	if not known.has(key):
		known.append(key)
		say(key)
		dirty=true

func rain() -> bool:
	return overcast==1 if overcast>=0 else fmod(seconds,120.0)>80.0

func depth() -> float:
	if drained or not rain(): return 0.03
	# Both outlets prevent a flood. The underground sluice keeps more water for the farm.
	match atlas.bell:
		'a_bell': return 0.08
		'a_valve': return 0.18
	return 0.38

static func height(q:Vector2) -> float:
	var h:float=0.0
	if Biomes.in_expanded(q): h=Biomes.height(q)
	elif q.x< -35.5: h=A.Wild.height(q)
	elif q.x< -34.5: h=.03*(-34.5-q.x)
	elif q.x>36: h=L.level(q)
	else:
		var bridge:float=3.8*clampf((10.0-q.y)/9.0,0,1)*clampf((q.y+19.0)/9.0,0,1)*clampf((2.7-absf(q.x+9.0))/1.4,0,1)
		h=maxf(bridge,0.92*clampf((4.4-q.distance_to(CAP))/1.5,0,1))
	var extra:float=VertMod.walk_height(q)
	if not is_nan(extra): h=maxf(h,extra)
	return h

func at(q:Vector2, radius:float=REACH) -> bool:
	return p.distance_squared_to(q)<radius*radius

func item_index() -> int:
	if atlas.sea.active or atlas.sea.swim: return -1
	var best:float=REACH
	var result := -1
	for i in items.size():
		var d:float=p.distance_to(items[i].at)
		if items[i].get('deep',false)==deep and items[i].inside==inside and int(items[i].get('zone',0))==zone and d<best and (not deep or D.segment(p,items[i].at,den)):
			best=d
			result=i
	return result

func action() -> String:
	var grip:=A.Climb.action(self)
	if grip!='': return grip
	var vert_key:=VertMod.action(self)
	if vert_key!='': return vert_key
	var marine:=A.Sea.act_key(self)
	if marine!='': return marine
	var branch:=Tunnel.action(self)
	if branch!='': return branch
	# A gate in reach beats every nearby activity: the lake frog's 10 m 'decoy' used to replace
	# the street drain gate while carrying a seed, so the gate could not be taken at all.
	if not inside and not A.gate(self).is_empty(): return A.special(self)
	if deep:
		var passage:=A.special(self)
		return passage if passage!='' else D.action(self)
	if zone!=0: return A.special(self)
	if inside:
		var care:=A.Nursery.action(self)
		if care!='': return care
		if at(D.NEST,1.64): return 'down_nest'
		if at(EXIT,1.9): return 'exit'
		if at(STORE,2) and cargo!='' and cargo not in ['seed','pearl']: return 'deliver'
		if A.Council.action(self)=='cv_supply': return 'cv_supply'
		var room_key:=RoomMod.action(self)
		if room_key!='': return room_key
		var nest_bank:=ExpMod.action(self)
		if nest_bank!='': return nest_bank
	else:
		if at(CRYSTAL,2.3) and known.has('cave'): return 'down_west'
		if at(D.LAKE,1.95): return 'down_east'
		var special:=L.action(self)
		if special!='': return special
		var travel_key:=A.special(self)
		if travel_key!='': return travel_key
		var group:=A.Team.action(self)
		if group!='': return group
		var fruit:=A.Storm.action(self)
		if fruit!='': return fruit
		var garden:=A.Eco.action(self)
		if garden!='': return garden
		var refuge:=A.Hunt.action(self)
		if refuge!='': return refuge
		var wild_action:=A.Wild.action(self)
		if wild_action!='': return wild_action
		var bio_action:=BioAct.action(self)
		if bio_action!='': return bio_action
		var lm_action:=LandmarkMod.action(self)
		if lm_action!='': return lm_action
		if at(HOME,1.9): return 'enter'
		if cargo=='seed' and at(WEB,5.5) and nova in ['crossing','caught']: return 'lure'
		if at(ANCHOR) and nova in ['caught','crossing'] and cargo=='': return 'cut'
		if at(DRAIN) and not drained and cargo=='': return 'drain'
		var care_key:=Buddy.Care.action(self)
		if care_key!='': return care_key
		var pact_key:=A.Pact.action(self)
		if pact_key!='': return pact_key
		var council_key:=A.Council.action(self)
		if council_key!='': return council_key
		if at(COOKIE,2.4) and taken<6 and cargo=='': return 'split' if not share else 'take_cookie'
		if at(PLUG,1.23) and not known.has('mark') and cargo=='': return 'unplug'
		if at(CAP,1.35) and not known.has('mark'): return 'align'
		if at(CAP,3.5) and cargo=='' and remaining>0: return 'take'
		if at(CRYSTAL,2.5) and not known.has('cave'): return 'listen'
		# Phase 1 verbs sit after established garden/pact/council actions so they cannot steal older prompts.
		EcoLifeMod.ensure(ecology)
		if ecology.get('herds') is Array:
			var herd_action:=HerdMod.action(self,ecology.herds)
			if herd_action!='': return herd_action
		if RhinoMod.can_feed(self,ecology): return 'rh_feed'
		if cargo in ['crumb','sugar','honeydew','nectar'] and p.distance_to(Vector2(float(ecology.get('red_x',24.0)),float(ecology.get('red_z',-12.0))))<=3.6:
			return 'fc_lure'
		if bool(ecology.get('spoils',false)) and at(Vector2(float(ecology.spoils_x),float(ecology.spoils_z)),1.9):
			return 'fc_spoils'
		if bool(ecology.get('js_loot',false)) and at(Vector2(float(ecology.js_loot_x),float(ecology.js_loot_z)),1.8):
			return 'js_loot'
		var boss_loot:=BossMod.action(self)
		if boss_loot!='': return boss_loot
		var cache_key:=WxMod.action(self)
		if cache_key!='': return cache_key
		var eco_key:=EcoSys.action(self)
		if eco_key!='': return eco_key
	if cargo!='': return 'drop'
	var idx := item_index()
	if idx>=0: return 'pick_'+str(items[idx].kind)
	if not inside:
		var exp_key:=ExpMod.action(self)
		if exp_key!='': return exp_key
	return 'look'

func drop() -> void:
	if cargo!='':
		items.append({'at':drop_spot(),'inside':inside,'kind':cargo,'deep':deep,'zone':zone})
		cargo=''

# Where a dropped (or fainted-with) item lands: never inside an obstacle, never on a gate (gates beat pickups).
func drop_spot() -> Vector2:
	var q:=p
	if inside or lake.riding: return q
	if zone==5 and yard.rides: q=A.Yard.can_pos(yard)+Vector2(0,2.9)
	if zone!=0: q=room_free(q)
	var gates:Array=A.GATES.get(A.gate_zone(self),[])
	var near:Vector2=Vector2.INF
	for g:Array in gates:
		if q.distance_to(g[1])<2.4: near=g[1]
	if near==Vector2.INF: return q
	var dir:Vector2=near.direction_to(q) if q.distance_to(near)>0.01 else near.direction_to(Vector2.ZERO)
	for ring:float in [2.7,3.4]:
		for i in 8:
			var cand:Vector2=near+dir.rotated(i*PI/4.0)*ring
			var clear:=true
			for g:Array in gates:
				if cand.distance_to(g[1])<2.4: clear=false
			if not clear: continue
			if deep:
				if D.valid(cand,den): return cand
			elif zone!=0:
				if room_free(cand).distance_to(cand)<0.001: return cand
			elif cand.x>-35.5 and cand.x<77.0 and cand.y>-29.5 and cand.y<29.5 and (cand.x<38.0 or L.land(cand,lake.bridge)):
				return cand
	return q

func free_scout(who:String) -> void:
	if not nova in ['caught','crossing']: return
	rescuer=who
	if who=='player':
		bond.trust+=1
		Buddy.remember(self,'saved')
	nova='prevented' if nova=='crossing' else ('injured' if who=='' else 'freed')
	escaped_at=seconds
	if who=='player': fact('prevented' if nova=='prevented' else 'freed')
	dirty=true

## Used by the exit prompt and by the automatic exit when the ant walks out through the door.
func leave_nest() -> void:
	inside=false
	p=HOME+Vector2(0,-1.87)
	face=Vector2.UP
	say('outside')

func interact() -> void:
	var a := action()
	dirty=true
	audio_event='pop'
	if a.begins_with('rc_'):
		A.Climb.act(self,a)
		return
	if a.begins_with('vt_'):
		VertMod.act(self,a)
		return
	if a.begins_with('lm_'):
		LandmarkMod.act(self,a)
		return
	# Anything the biome module offers belongs to it. The crumb pile offers 'md_crumb' and World.action
	# returned it, but act() only forwarded rv_/ds_/fr_/ms_/cl_ back, so the button at the pile did
	# nothing when pressed: the pile's verb was dead and a player had no way to gather there.
	if BioAct.action(self) == a:
		BioAct.act(self, a)
		return
	if a.begins_with('rv_') or a.begins_with('ds_') or a.begins_with('fr_') or a.begins_with('ms_') or a.begins_with('cl_'):
		BioAct.act(self,a)
		return
	# The nursery's own verbs are routed the same way the biome's are: whatever the module offers at
	# this spot belongs to it, so a verb cannot be offered and then do nothing because a prefix list
	# somewhere else did not name it. The queen's 'n_lay' was reachable only through the inside-and-n_
	# branch; a verb offered outdoors or from a room would have been dead.
	if A.Nursery.action(self) == a:
		A.Nursery.act(self,a)
		return
	if inside and a.begins_with('n_'):
		A.Nursery.act(self,a)
		return
	if a.begins_with('tn_'):
		Tunnel.act(self,a)
		return
	if a.begins_with('sea_'):
		A.Sea.act(self,a)
		return
	if a.begins_with('nv_'):
		Buddy.Care.act(self,a)
		return
	if a.begins_with('rp_'):
		A.Pact.act(self,a)
		return
	if a.begins_with('tc_'):
		A.Team.act(self,a)
		return
	if a.begins_with('cv_') or a.begins_with('ev_'):
		A.Council.act(self,a)
		return
	if a.begins_with('sf_'):
		A.Storm.act(self,a)
		return
	if a.begins_with('ec_'):
		A.Eco.act(self,a)
		return
	if a.begins_with('mh_'):
		A.Hunt.act(self,a)
		return
	if a.begins_with('wx_'):
		A.Wild.act(self,a)
		return
	if a in ['ah_tend','ah_harvest','rh_feed','fc_lure','fc_spoils','js_loot']:
		_phase1_act(a)
		return
	if a.begins_with('ex_'):
		ExpMod.act(self,a)
		return
	if a.begins_with('cr_'):
		RoomMod.act(self,a)
		return
	if a.begins_with('bs_'):
		BossMod.act(self,a)
		return
	if a=='wx_cache':
		WxMod.collect_cache(self)
		return
	if a=='we_picnic':
		WxMod.collect_picnic(self)
		return
	if a.begins_with('es_'):
		EcoSys.act(self,a)
		if a=='es_worm':
			CampMod.note(self,'worm')
		return
	if a=='st_discard':
		A.Street.act(self,a)
		return
	if zone!=0 or a.begins_with('to_') or a=='a_valve' or a=='a_bell':
		A.act(self,a)
		return
	if deep:
		D.act(self,a)
		return
	match a:
		'down_west','down_east','down_nest': D.portal(self,a)
		'ride','beckon','sailing','pearl_get','bridge_make','offer','listen_party','decoy': L.act(self,a)
		'exit':
			leave_nest()
		'enter':
			inside=true
			p=EXIT+Vector2(0,1)
			face=Vector2.DOWN
			say('nest')
			ExpMod.bank(self)
		'deliver':
			stocks+=1
			trips+=1
			# First delivery of a new colony: the pantry number jumps and the line changes, so the
			# player sees something happen instead of reading that something happened.
			var first_delivery: bool = not known.has('od_done')
			if first_delivery:
				known.append('od_done')
				say('od_reward')
			if cargo=='fungus':
				den.delivered+=1
				hp=minf(100,hp+25)
				fact('fungus_home')
				if den.fixed: say('supply_open')
				D.record(self,'harvest','player')
			elif cargo=='sugar':
				trail=true
				fact('route')
			elif not first_delivery: say('stored')
			ExpMod.grant_forage(self,cargo)
			cargo=''
			ExpMod.bank(self)
		'pick_seed','pick_crumb','pick_sugar','pick_pearl','pick_fungus':
			cargo=items.pop_at(item_index()).kind
			ExpMod.grant_forage(self,cargo)
			say('loaded')
		'drop': drop()
		'lure':
			cargo=''
			vibration=LURE
			hunt=5.0
			lure_time=5.0
			say('distracted','web')
		'cut':
			bite=0.42
			if lure_time<=0:
				vibration=ANCHOR
				hunt=2.3
			free_scout('player')
		'drain':
			drained=true
			if water_saved=='': water_saved='player'
			fact('channel')
		'split':
			share=true
			fact('peace')
		'take_cookie':
			taken+=1
			cargo='crumb'
		'align': fact('mark')
		'unplug':
			known.append('mark')
			fact('mud')
		'take':
			remaining-=1
			cargo='sugar'
			say('return')
		'listen': fact('cave')
		'look':
			sense=not sense
			say('smell' if sense else 'normal')

func _phase1_act(a:String) -> void:
	EcoLifeMod.ensure(ecology)
	match a:
		'ah_tend':
			if HerdMod.tend(self,ecology.herds):
				say('ah_tended','pop')
				SquadMod.juice(self,'pickup',0.08)
		'ah_harvest':
			var got:=HerdMod.harvest(self,ecology.herds)
			if got>0:
				say('ah_got','pop')
				SquadMod.juice(self,'pickup',0.1)
		'rh_feed':
			if RhinoMod.feed(self,ecology):
				say('rh_ally','pop')
				SquadMod.juice(self,'pickup',0.12)
		'fc_lure':
			if ChainMod.place_lure(self,ecology):
				say('fc_lured','pop')
		'fc_spoils':
			var n:=ChainMod.collect_spoils(self,ecology)
			if n>0:
				ExpMod.grant_forage(self,'crumb')
				SquadMod.juice(self,'pickup',0.12)
		'js_loot':
			var kind:=SpiderMod.collect_loot(self,ecology)
			if kind!='' and cargo=='':
				cargo='pearl' if kind=='pearl' else 'silk'
				ExpMod.grant_forage(self,'silk' if kind!='pearl' else 'pearl')
				say('js_loot','pop')
				SquadMod.juice(self,'pickup',0.12)

func squad_attack() -> void:
	SquadMod.order_attack(self)
	chomp()
	TerrMod.on_squad_order(self)
	dirty=true

func squad_carry() -> void:
	SquadMod.order_carry(self)
	if cargo=='':
		var loot:=SquadMod.nearest_loot(self)
		if String(loot.kind)!='' and float(loot.dist)<=1.7:
			if String(loot.kind)=='spoils':
				_phase1_act('fc_spoils')
			elif String(loot.kind)=='silk':
				_phase1_act('js_loot')
			elif int(loot.index)>=0:
				interact()
	dirty=true

func squad_rally() -> void:
	Fight.rally(self)
	SquadMod.order_rally(self)
	TerrMod.on_squad_order(self)
	dirty=true

func acid_spray() -> void:
	MutMod.spray(self)
	dirty=true

func note_faint() -> void:
	# An expedition is not free to fail. The mistake is read before the forfeit, because the forfeit can end the
	# trip it is measured by, and the colony pays for it with a worker rather than the ant paying with its life.
	var trip:bool = not inside and not deep and zone==0 and bool(expedition.get('active',false))
	ExpMod.on_faint(self)
	BossMod.on_faint(self)
	if trip: A.Nursery.death(self)

## A haul on your back was the only thing that could put you down, so an ant could never faint on a trip it
## was not carrying for. An expedition in progress is a risk in itself now: a mistake out there costs the
## colony a worker, and the player can only make that mistake if the ant can actually go down.
func hp_floor() -> float:
	if ExpMod.haul_total(expedition)>0: return 0.0
	if inside or deep or zone!=0: return 1.0
	return 0.0 if bool(expedition.get('active',false)) else 1.0

func chomp() -> void:
	if atlas.sea.active or atlas.sea.swim: return
	if lake.riding or A.Climb.on(self): return
	if cargo!='':
		say('full','pop')
		return
	if bite>0: return
	if deep:
		if action() in ['excavate','tn_dig','tn_drain']: interact()
		else:
			bite=0.46
			D.noise(self,p,12.0,'bite')
			audio_event='echo_sfx'
		return
	bite=0.46
	audio_event='pop'
	if inside or zone!=0: return
	if A.Team.bite(self) or A.Wild.bite(self): return
	if action()=='cut':
		interact()
	elif at(spider,1.6) and face.dot(p.direction_to(spider))>0.15:
		stun=1.8
		hunt=0
		if roll>0: Fight.tactical_strike(self,true)
		else: Fight.fast_strike(self)
		SquadMod.juice(self,'hit',0.14)
	elif BossMod.try_chomp(self):
		SquadMod.juice(self,'hit',0.16)
	elif _phase1_chomp():
		pass
	elif at(COOKIE,2.4) and taken<6:
		taken+=1
		cargo='crumb'
		say('loaded')
	elif LandmarkMod.bite(self):
		SquadMod.juice(self,'hit',0.12)
	elif EcoSys.bite(self):
		SquadMod.juice(self,'hit',0.1)

func _phase1_chomp() -> bool:
	EcoLifeMod.ensure(ecology)
	var ni:=Night.info(seconds,challenge)
	var loot_mult:=float(ni.get('loot_mult',1.0))
	var js:=Vector2(float(ecology.get('js_x',-52.0)),float(ecology.get('js_z',-36.0)))
	if bool(ecology.get('js_active',false)) and at(js,1.8):
		var strike:Dictionary=Fight.tactical_strike(self,roll>0.0) if String(ecology.get('js_state',''))=='recover' or roll>0.0 else Fight.fast_strike(self)
		var dmg:=float(strike.get('damage',8.0))*MutMod.bite_mult(self)
		if String(ecology.get('js_state',''))=='recover':
			dmg*=1.6
		SpiderMod.hurt(ecology,dmg,loot_mult)
		SquadMod.juice(self,'punish' if String(ecology.get('js_state',''))=='recover' else 'hit',0.16)
		if not bool(ecology.get('js_active',true)):
			say('js_down','web')
		return true
	var rh:=Vector2(float(ecology.get('rh_x',18.0)),float(ecology.get('rh_z',52.0)))
	if at(rh,2.1):
		if MutMod.armor_break(self)>0.0:
			var brk:=9.0*MutMod.bite_mult(self)*(1.0+MutMod.armor_break(self))
			ecology['rh_hp']=maxf(0.0,float(ecology.get('rh_hp',48.0))-brk)
			say('mu_mandibles','pop')
		else:
			RhinoMod.provoke(self,ecology)
			say('rh_telegraph','web')
		SquadMod.juice(self,'hit',0.1)
		return true
	var wasp:=Vector2(float(ecology.get('wasp_x',0.0)),float(ecology.get('wasp_z',-18.0)))
	if at(wasp,2.0):
		Fight.fast_strike(self)
		ecology['wasp_hp']=maxf(0.0,float(ecology.get('wasp_hp',22.0))-9.0*MutMod.bite_mult(self))
		SquadMod.juice(self,'hit',0.12)
		return true
	return false

func walk(dt:float, input:Vector2, sprint:bool) -> void:
	if lake.riding:
		velocity=Vector2.ZERO
		return
	if input.length_squared()>0.01: face=input.normalized()
	if sprint and not held and energy>=18 and input.length()>0.1:
		roll=0.19+MutMod.dodge_bonus(self)
		energy-=18
	held=sprint
	roll=maxf(0,roll-dt)
	var run:bool=sprint and energy>0.5 and input.length()>0.1
	if run:
		energy=maxf(0,energy-12*dt)
		stamina_delay=0.8
	elif stamina_delay<=0: energy=minf(100,energy+(8.0+MutMod.stamina_bonus(self))*dt*RoomMod.recovery_mult(self))
	stamina_delay-=dt
	var speed:float=10.0 if roll>0 else (RUN if run else WALK)
	if cargo!='': speed*=0.78
	if zone==0 and not inside and not deep:
		speed*=TerrMod.haul_mult(self) if cargo!='' else 1.0
		if WxMod.raft_on(self): speed*=0.86
		speed*=LandmarkMod.haste_mult(self)
	if deep and den.sneak and not sprint: speed=1.38
	var flying:bool=zone==0 and not inside and not deep and bool(life.get('flying',false))
	var bio_now:String=Biomes.biome_at(p) if zone==0 and not inside and not deep else ''
	if flying:
		speed*=1.25
	elif zone==0 and not inside and not deep:
		if at(POOL,3.4) and depth()>0.2: speed*=0.4
		if bio_now=='desert': speed*=DesertMod.sand_drag(p)
		if bio_now=='marsh': speed*=MarshMod.mud_drag(p)
	velocity=velocity.move_toward(input.limit_length()*speed,dt*52.0)
	var q:=p+velocity*dt
	if not flying and zone==0 and not inside and not deep:
		if bio_now=='river' and RiverMod.in_water(p,rain()) and not RiverMod.on_stone(p) and not VertMod.on_bridge(p) and not bool(river.get('riding',false)):
			q+=RiverMod.flow_vec(p,rain())*dt
		if bio_now=='desert':
			q+=DesertMod.trap_pull(p)*dt
	if zone!=0:
		var before:=p
		p=A.travel(self,q)
		velocity=(p-before)/maxf(dt,0.0001)
		return
	if deep:
		var previous:=p
		p=D.slide(p,q,den)
		velocity=(p-previous)/maxf(dt,0.0001)
		return
	var bounds:=Vector2(6.2,5.9) if inside else Vector2(35.5,29.5)
	if not inside and (q.x< -35.5 or p.x< -35.5) and not Biomes.in_expanded(q):
		q=A.Wild.bounds(p,q)
	elif not inside: q=Biomes.clamp_world(p,q)
	else: q=q.clamp(-bounds,bounds)
	if not inside:
		if LandmarkMod.watch_blocks(p,q,seconds):
			q=p
		if not flying and q.x>=38.0 and q.x<=77.0 and absf(q.y)<=29.5 and not L.land(q,lake.bridge):
			if L.land(Vector2(p.x,q.y),lake.bridge): q.x=p.x
			elif L.land(Vector2(q.x,p.y),lake.bridge): q.y=p.y
			else: q=p
		if q.x<35 and absf(q.y)<=29.5 and absf(height(q)-height(p))>q.distance_to(p)*1.04+0.0001:
			q.x=p.x
		if not flying and not WxMod.raft_on(self) and q.distance_to(POOL)<2.9 and depth()>0.2 and not at(POOL,2.9): q=POOL+POOL.direction_to(q)*2.91
	p=q

func tick(dt:float, input:Vector2=Vector2.ZERO, sprint:bool=false, dive_axis:float=0.0) -> void:
	if faint_left>0.0:
		faint_left=maxf(faint_left-dt,0.0)
		if faint_left<=0.0:
			p=HOME
			hp=100.0
			dirty=true
			faint_left=0.0
		return
	seconds+=dt
	ttl-=dt
	# The opening instruction is the one line that tells a new player what to do, and it used to end
	# on a 6 s timer: it was gone before most players took a first step, and nothing replaced it.
	# It now lasts until the player acts on it, because leaving the nest says 'outside' over it.
	if notice=='open' and ttl<1.0: ttl=1.0
	bite=maxf(0,bite-dt)
	injury=maxf(0,injury-dt)
	if atlas.sea.active or atlas.sea.swim:
		A.Sea.move(self,dt,input,sprint,dive_axis)
		advance_absent(dt,false)
		A.Sea.step(self,dt,true)
		if atlas.sea.swim: surface_trail[Vector2i(floori(p.x/3.0),floori(p.y/3.0))]=true
		return
	if A.Climb.on(self):
		# On the bark the rest of the world runs exactly as if the player were away.
		A.Climb.move(self,dt,input)
		advance_absent(dt)
		return
	if VertMod.climb_on(self):
		VertMod.climb_move(self,dt,input)
		advance_absent(dt)
		VertMod.step(self,dt,true)
		return
	A.Sea.step(self,dt,false)
	walk(dt,input,sprint)
	var nest_layer:=inside
	inside=inside or deep or zone!=0
	wildlife(dt)
	colony(dt)
	L.step(self,dt)
	inside=nest_layer
	D.step(self,dt,deep)
	A.simulate(self,dt,true)
	var live:=not inside and not deep and zone==0
	A.Team.step(self,dt,live)
	A.Wild.step(self,dt,live)
	A.Eco.step(self,dt,live)
	A.Council.step(self,dt,live)
	A.Hunt.step(self,dt,live)
	Night.step(self,dt,live)
	Fight.step(combat,dt)
	Director.step(self,dt,live)
	RiverMod.step(self,dt,live)
	DesertMod.step(self,dt,live)
	ForestMod.step(self,dt,live)
	MarshMod.step(self,dt,live)
	CliffMod.step(self,dt,live)
	EcoLifeMod.step(self,ecology,dt,live)
	Pher.step(self,dt,live)
	SquadMod.step(self,dt,live)
	QuestMod.step(self,dt,live)
	LandmarkMod.step(self,dt,live)
	VertMod.step(self,dt,live)
	LifeMod.step(life,dt,rain())
	ExpMod.step(self,dt,live)
	MutMod.step(self,dt,live)
	RoomMod.step(self,dt,rain())
	BossMod.step(self,dt,live)
	TerrMod.step(self,dt,live)
	WxMod.step(self,dt,live)
	EcoSys.step(self,dt,live)
	CampMod.step(self,dt,live)
	# The nurse speaks once, at the very start, and about the stake rather than the step: the goal
	# line already says what to do, and two lines saying the same thing in one frame is the
	# duplication the notice rule exists to stop. She says what food actually does - a fed larva grows
	# at twice the rate (Nursery.gd: rate 2.0 fed, 1.0 unfed). She used to say the brood would not
	# survive an empty pantry, which the game has no way to make true: nothing can die.
	if not nurse_spoke and not known.has('od_done'):
		nurse_spoke=true
		say('od_nurse')
	if live: Hunger.step(self,dt)
	if live: Thief.step(self,dt)
	if live and hp<=0.0 and faint_left<=0.0:
		note_faint()
		drop()
		say('ex_down','bell')
		dirty=true
		faint_left=FAINT_WINDOW
	if A.Climb.on(self): LifeMod.gain_skill(life,'climb',dt*0.5)
	if atlas.sea.active or atlas.sea.swim: LifeMod.gain_skill(life,'swim',dt*0.5)
	if zone!=0 and hp<=0.0: faint_room()
	if inside and atlas.nursery.born>atlas.nursery.reported:
		atlas.nursery.reported=atlas.nursery.born
		fact('n_joined')
		say('n_joined','cue_born')
		dirty=true
	if inside and den.loads>0: fact('runner_home')
	if inside or deep or zone!=0: return
	surface_trail[Vector2i(floori(p.x/3.0),floori(p.y/3.0))]=true
	Tunnel.surface(self)
	A.Storm.step(self)
	if at(D.LAKE,4): fact('lake_cave')
	if at(CRYSTAL,4) and den.vent=='open': fact('garden_spores')
	if at(Vector2(11,16),4.5) and not at(A.Council.POST,3.0): fact('water_hint')
	if at(WEB,8) and nova=='caught' and not known.has('threads'): fact('threads')
	if at(STEM,2.8): fact('stem')
	A.Climb.step(self)
	if at(RAMP_END,3.0): fact('vista')
	if at(CAP,4.5): fact('found')
	if at(PLUG,2.3) and not known.has('mark'): fact('seep')
	if at(COOKIE,5.0):
		if taken<6: fact('biscuit')
		elif share and atlas.pact.stage!='signed': fact('rp_empty')
	if at(POOL,5.8):
		fact('pond')
		if rain() and not drained and atlas.bell!='': fact('a_shallows')
	if at(CRYSTAL,6): fact('echo')
	if at(RED,3): fact('rivals')
	A.Pact.step(self,dt)
	Buddy.Care.step(self,dt)
	if at(scout,2.4) and nova=='injured' and not bond.aid: fact('alone')

func wildlife(dt:float) -> void:
	stun=maxf(0,stun-dt)
	hunt=maxf(0,hunt-dt)
	lure_time=maxf(0,lure_time-dt)
	if nova=='crossing':
		scout=scout.move_toward(WEB,dt*0.77)
		if scout==WEB:
			nova='caught'
			dirty=true
	elif nova=='caught':
		if seconds>=90.0: free_scout('')
		elif lure_time>0 and spider.distance_to(LURE)<0.65: free_scout('player')
	elif nova in ['freed','prevented','injured']:
		Buddy.tick(self,dt)
	if skip_spider or stun>0: return
	if hunt<=0 and not inside and at(WEB,3.45) and velocity.length()>0.4 and nova in ['caught','crossing']:
		vibration=p
		hunt=1.55
		if injury<=0: audio_event='web'
	if hunt<=1.12 or hunt>2.5:
		spider=spider.move_toward(vibration if hunt>0 else Vector2(2,-2.6),dt*(4.9 if hunt>0 else 1.15))
	if not inside and hunt>0 and hunt<1.13 and at(spider,1.1) and injury<=0 and roll<=0:
		hp-=25
		injury=1.7
		say('danger','web')
		if hp<=0:
			note_faint()
			drop()
			p=HOME
			hp=100
			say('hurt')
			dirty=true

func colony(dt:float) -> void:
	if depth()>0.2 and water_saved=='':
		alarm+=dt
		if alarm>=12: water_saved='nurse'
	if taken>=6 and not leg and caravan!=RED:
		caravan=caravan.move_toward(RED,dt*1.12)
	elif taken<6 or leg:
		caravan=caravan.move_toward(RED if leg else COOKIE,dt*(1.45 if share else 1.12))
		if caravan==COOKIE and not leg:
			taken+=1
			leg=true
		elif leg and caravan==RED: leg=false
	Brains.step(self,dt)
	A.Nursery.step(self,dt)

## The nearest worker's own id, or -1. An id and not a position: the player is looking at one ant, and
## the ants around it must not be renumbered the moment one of them is gone.
func nearest_worker() -> int:
	if inside or deep or zone!=0 or atlas.sea.active or A.Climb.on(self) or not sense: return -1
	var limit:=5.75
	var best:=-1
	for i in workers.size():
		var worker:Dictionary=workers[i]
		var d:=p.distance_to(worker.at)
		if d<limit and absf(height(p)-height(worker.at))<1.1:
			limit=d
			best=int(worker.get('id',i))
	return best

## One id for a new worker, taken from the counter and never handed out twice.
func new_worker_id() -> int:
	wid=maxi(wid,next_worker_id())
	var id:=wid
	wid+=1
	return id

## One past the highest id anyone holds, so a load can never hand out a live number again.
func next_worker_id() -> int:
	var top:=-1
	for w in workers:
		if w is Dictionary: top=maxi(top,int(w.get('id',-1)))
	return top+1

## Gives every worker an id and answers one past the highest. A list with no ids at all is a save from
## before ids existed: each worker takes its position, which is exactly what that save's team members and
## crew entries already meant. A list that already has ids only fills the gaps, from one past the highest,
## so a retired number is never handed to a different ant.
static func assign_missing_ids(list:Array) -> int:
	var any_id:=false
	var top:=-1
	for w in list:
		if w is Dictionary and w.has('id'):
			any_id=true
			top=maxi(top,int(w['id']))
	var next:=top+1
	for i in list.size():
		var w:Variant=list[i]
		if not w is Dictionary or w.has('id'): continue
		w['id']=i if not any_id else next
		next+=1
	return maxi(next,top+1)

## The worker that holds this id, or {} when nobody does. Every module that holds a worker across frames
## holds its id and asks here, so a worker that is gone reads as gone instead of as whoever moved up.
func worker(id:int) -> Dictionary:
	for w in workers:
		if w is Dictionary and int(w.get('id',-1))==id: return w
	return {}

func worker_index(id:int) -> int:
	for i in workers.size():
		var w:Variant=workers[i]
		if w is Dictionary and int(w.get('id',-1))==id: return i
	return -1

static func away_units(t:int) -> int:
	return mini(t,28800)*72+clampi(t-28800,0,230400)*12+maxi(0,t-259200)

func advance_absent(dt:float, grow_reef:bool=true) -> void:
	if grow_reef: A.Sea.step(self,dt,false)
	var prev:=inside
	inside=true
	wildlife(dt)
	colony(dt)
	L.step(self,dt,true)
	inside=prev
	D.step(self,dt,false)
	atlas_idle(dt)
	A.Team.step(self,dt,false)
	A.Wild.step(self,dt,false)
	A.Eco.step(self,dt,false)
	A.Council.step(self,dt,false)
	A.Hunt.step(self,dt,false)
	Director.step(self,dt,false)
	RiverMod.step(self,dt,false)
	DesertMod.step(self,dt,false)
	ForestMod.step(self,dt,false)
	MarshMod.step(self,dt,false)
	CliffMod.step(self,dt,false)
	EcoLifeMod.step(self,ecology,dt,false)
	Pher.step(self,dt,false)
	SquadMod.step(self,dt,false)
	QuestMod.step(self,dt,false)
	LandmarkMod.step(self,dt,false)
	VertMod.step(self,dt,false)
	LifeMod.step(life,dt,rain())
	ExpMod.step(self,dt,false)
	MutMod.step(self,dt,false)
	RoomMod.step(self,dt,rain())
	BossMod.step(self,dt,false)
	TerrMod.step(self,dt,false)
	WxMod.step(self,dt,false)
	EcoSys.step(self,dt,false)
	CampMod.step(self,dt,false)

# Off-screen rooms keep their own clocks while the player is elsewhere or away; they never hurt or grant facts.
func atlas_idle(dt:float) -> void:
	A.simulate(self,dt,false)
	settle_room()

# Nearest legal point in the current room; the Yard's own resolve ignores the can the ant may be riding.
func room_free(q:Vector2) -> Vector2:
	if zone==5: return A.Yard.resolve(yard,q)
	return A.travel(self,q)

func room_safe() -> Vector2:
	match zone:
		2: return A.House.SAFE
		5: return A.Yard.SAFE
		6: return A.Street.SAFE
	return HOME

# Keep the ant out of walls and out from under a landing can after the room moved without her.
func settle_room() -> void:
	if zone==0: return
	velocity=Vector2.ZERO
	if zone==5 and yard.cs=='lift':
		var nodes:Array=A.Yard.NODES
		if p.distance_to(nodes[(int(yard.cn)+1)%nodes.size()])<2.8: p=A.Yard.SAFE
	p=A.travel(self,p)

func faint_room() -> void:
	note_faint()
	drop()
	yard.rides=false
	yard.grip=false
	p=room_safe()
	hp=100.0
	injury=1.0
	velocity=Vector2.ZERO
	say({2:'h_lost',5:'y_faint',6:'st_safe'}.get(zone,'h_lost'),'bell')
	dirty=true

func resume_at(now:int) -> void:
	Offline.resume(self,now)
	A.Climb.settle(self)
	var report:=Offline.report(self)
	if not report.is_empty():
		recap=report
		if deep: den.grace=3.5
		elif zone!=0: injury=maxf(injury,3.5)

func begin_play(now:int) -> void:
	if away.is_empty(): return
	clock_base=maxi(now,accounted)
	accounted=clock_base
	Offline.end_episode(self)

func snapshot() -> Dictionary:
	var d:Dictionary={}
	for k in SAVE_FIELDS: d[k]=get(k)
	return d.duplicate(true)

static func fill_missing(dst:Dictionary, src:Dictionary) -> void:
	for k in src:
		if not dst.has(k):
			dst[k]=src[k].duplicate(true) if (src[k] is Dictionary or src[k] is Array) else src[k]
		elif dst[k] is Dictionary and src[k] is Dictionary: fill_missing(dst[k],src[k])

func restore(d:Dictionary) -> void:
	var cloned:=d.duplicate(true)
	var base:Variant=null
	for k in SAVE_FIELDS:
		if cloned.has(k): set(k,cloned[k])
		else:
			if base==null: base=get_script().new()
			set(k,base.get(k))
	velocity=Vector2.ZERO
	sense=false
	repair()
	atlas.council.envoy.arm=0.0
	atlas.council.arm=0.0 # A restored game must never inherit consent to raid.
	dirty=false

# Idempotent on a consistent state: only fixes what an older or damaged save can get wrong.
func repair() -> void:
	if not A.ROOMS.has(zone): zone=0
	for key in ['atlas','house','yard','street']:
		if not get(key) is Dictionary: set(key,{})
	fill_missing(atlas,A.make())
	fill_missing(house,A.House.make())
	fill_missing(yard,A.Yard.make())
	fill_missing(street,A.Street.make())
	if not squad is Dictionary: squad=SquadMod.make()
	fill_missing(squad,SquadMod.make())
	if not landmarks is Dictionary: landmarks=LandmarkMod.make()
	LandmarkMod.ensure(landmarks)
	if not vertical is Dictionary: vertical=VertMod.make()
	VertMod.ensure(vertical)
	if not expedition is Dictionary: expedition=ExpMod.make()
	ExpMod.ensure(expedition)
	if not mutations is Dictionary: mutations=MutMod.make()
	MutMod.ensure(mutations)
	if not colony_rooms is Dictionary: colony_rooms=RoomMod.make()
	RoomMod.ensure(colony_rooms)
	if not bosses is Dictionary: bosses=BossMod.make()
	BossMod.ensure(bosses)
	if not territory is Dictionary: territory=TerrMod.make()
	TerrMod.ensure(territory)
	if not world_events is Dictionary: world_events=WxMod.make()
	WxMod.ensure(world_events)
	if not ecosystem is Dictionary: ecosystem=EcoSys.make()
	EcoSys.ensure(ecosystem)
	if quests is Dictionary: CampMod.ensure_quests(quests)
	if ecology is Dictionary: EcoLifeMod.ensure(ecology)
	# A save written before workers had ids gets them here, and the counter goes one past the highest so a
	# load and the play that follows can never reuse a number.
	wid=maxi(wid,assign_missing_ids(workers))
	if fps_cap != 30 and fps_cap != 60: fps_cap = 60
	dyn_quality = bool(dyn_quality)
	if zone!=0:
		deep=false
		inside=false
		lake.riding=false
		if not p.is_finite(): p=room_safe()
		p=p.clamp(Vector2(-23,-16),Vector2(23,16))
	if zone!=5:
		yard.rides=false
		yard.grip=false
	A.Climb.repair(self)
	if den is Dictionary: Tunnel.settle(self)
