extends Node
const Biomes=preload('res://src/BiomeRegistry.gd')
const Night=preload('res://src/NightCycle.gd')
# Small, original seamless beds, generated once at boot. No streaming or permissions.
var beds:Array[AudioStreamPlayer]=[]
func _ready() -> void:
	if DisplayServer.get_name()=="headless": return
	var rng:=RandomNumberGenerator.new()
	rng.seed=1049
	for index in 5:
		var wav:=AudioStreamWAV.new()
		wav.mix_rate=11025
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		var n:=wav.mix_rate*5
		var b:=PackedByteArray()
		b.resize(n*2)
		var slow:=0.0
		var fast:=0.0
		for i in n:
			var t:=float(i)/wav.mix_rate
			var noise:=rng.randf_range(-1,1)
			slow=lerpf(slow,noise,0.024)
			fast=lerpf(fast,noise,0.33)
			var wave:float=slow
			match index:
				0:
					var beat:=fmod(t,1.25)
					wave=slow*1.4+0.09*sin(TAU*105*t)*exp(-6*beat)*sin(17*beat)
				1:
					var beat:=fmod(t,2.5)
					wave=slow*(0.6+0.3*cos(2*TAU*t/5))+0.12*fast
					if beat<0.5: wave+=0.055*sin(TAU*(1800*beat+132*beat*beat))*pow(sin(PI*beat*6),4)
				2:
					var beat:=fmod(t,0.625)
					wave=0.64*fast+slow+0.10*sin(TAU*(430*beat+700*beat*beat))*exp(-14*beat)
				3: wave=(noise+fast)*0.4+slow
				4:
					var z:=fmod(t,2.5)
					wave=slow*.68+.08*sin(TAU*64*t)+.05*sin(TAU*96*t)+.25*exp(-7*z)*sin(TAU*(810*z-90*z*z))
			b.encode_s16(2*i,clampi(int(29500*wave*minf(1,minf(t,5-t)*42)),-32760,32760))
		wav.data=b
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=n
		var audio:=AudioStreamPlayer.new()
		add_child(audio)
		audio.stream=wav
		audio.volume_db=-65.0
		audio.play()
		beds.append(audio)
func mix_scene(s:Variant,dt:float,quiet:bool) -> void:
	if beds.is_empty(): return
	if not quiet: resume()
	var amount:float=clampf((s.p.x-25)/15,0,1)
	var gains:=[1.0 if s.inside else 0.0,0.0 if s.inside else 1.0-amount*0.85,0.0 if s.inside else amount,1.0 if s.rain() and not s.inside else 0.0]
	gains.append(0.0)
	if s.deep: gains=[0.0,0.0,0.0,0.0,1.0]
	if s.zone==2: gains=[0.42,0.0,0.0,0.0,0.12]
	elif s.zone==5: gains=[0.0,0.26,0.0,0.65 if s.rain() else 0.0,0.0]
	elif s.zone==6: gains=[0.0,0.0,0.0,0.85 if s.rain() else 0.0,0.21]
	elif s.zone==0 and not s.inside and not s.deep:
		var bio:String=Biomes.biome_at(s.p)
		if bio=='river': gains=[0.0,0.35,0.95,gains[3],0.0]
		elif bio in ['desert','cliff']: gains=[0.0,0.85,0.0,gains[3]*0.5,0.15]
		elif bio=='forest': gains=[0.25,0.55,0.0,gains[3],0.25]
		elif bio=='marsh': gains=[0.18,0.25,0.65,gains[3],0.3]
		var ninfo:Dictionary=Night.info(float(s.seconds),int(s.challenge))
		if String(ninfo.get('phase','day'))=='night': gains[1]=float(gains[1])*0.45
	if s.atlas.sea.active: gains=[0.0,0.0,.42,0.0,.69]
	for i in 5:
		var db:float=-66.0 if quiet or gains[i]<=0.01 else linear_to_db(float(gains[i]))-22.0-(4.0 if i>=2 else 0.0)
		beds[i].volume_db=move_toward(beds[i].volume_db,db,dt*62)
func resume() -> void:
	for a in beds:
		if not a.playing: a.play()
func halt() -> void:
	for a in beds: a.stop()
