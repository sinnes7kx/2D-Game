extends RefCounted
## Original short modal-resonance foley, cached by weapon class and surface.
## Neither the gameplay RNG nor item seed is modified.
const JUICE=preload("res://scripts/combat_juice_v194.gd")
const RATE: int=22050
# root metallic/wood mode, body mode, decay, metal share, tail duration
const PROFILES: Dictionary={
	"axe":[376.0,105.0,16.0,0.82,0.35],
	"maul":[245.0,68.0,22.0,0.65,0.30],
	"blade":[662.0,185.0,19.0,0.86,0.31],
	"rapier":[970.0,245.0,24.0,0.87,0.24],
	"dagger":[1250.0,320.0,35.0,0.77,0.18],
	"dual_dagger":[1180.0,290.0,32.0,0.78,0.23],
	"dual_sword":[705.0,195.0,20.0,0.82,0.36],
	"spear":[495.0,130.0,25.0,0.62,0.31],
	"halberd":[430.0,102.0,17.0,0.75,0.35],
	"scythe":[545.0,144.0,15.0,0.79,0.37],
	"twinblade":[780.0,190.0,21.0,0.81,0.34],
	"bow":[301.0,138.0,36.0,0.12,0.22],
	"crossbow":[390.0,110.0,27.0,0.37,0.29],
	"wand":[849.0,185.0,29.0,0.30,0.23],
	"jewel":[1573.0,440.0,30.0,0.66,0.21],
	"cloth":[145.0,73.0,48.0,0.0,0.17],
	"relic":[720.0,225.0,30.0,0.55,0.22]
}
static var cache: Dictionary={}
static var serial: int=0
static func kind_for(data: GhostItemData) -> String:
	if data==null:
		return "relic"
	if data.equip_slot=="sword":
		return data.weapon_style if PROFILES.has(data.weapon_style) else "blade"
	if data.equip_slot=="wand":
		return "wand"
	if data.item_class in ["gem","rune"] or data.equip_slot in ["charm","trinket","helm"]:
		return "jewel"
	if data.equip_slot in ["dress","wings","companion"]:
		return "cloth"
	return "relic"

static func stream_for(kind: String,ground: bool) -> AudioStreamWAV:
	var selected: String=kind if PROFILES.has(kind) else "relic"
	var key: String=selected+(":ground" if ground else ":bag")
	if cache.has(key):
		return cache[key]
	var p: Array=PROFILES[selected]
	var duration: float=float(p[4])*(1.18 if ground else 1.0)
	var count: int=roundi(duration*RATE)
	var pcm: PackedByteArray=PackedByteArray()
	pcm.resize(count*2)
	var state: int=7109+selected.length()*197+(619 if ground else 0)
	var low: float=0.0
	var ratio: Array[float]=[1.0,1.51,2.13,3.37,4.76]
	for i in range(count):
		var t: float=float(i)/RATE
		state=(state*16807)%2147483647
		var white: float=float(state%65535)/32767.5-1.0
		low=lerpf(low,white,0.15)
		var metal: float=float(p[3])
		var ring: float=0.0
		for m in range(ratio.size()):
			var hz: float=float(p[0])*ratio[m]
			ring+=sin(TAU*hz*t+float(m)*0.45)*exp(-t*(float(p[2])+float(m)*7.0))/(2.2+float(m)*1.3)
		var body: float=sin(TAU*float(p[1])*t)*exp(-t*(30.0 if ground else 44.0))
		var contact: float=(white-low)*exp(-t*(120.0 if ground else 190.0))
		var rustle: float=low*exp(-t*38.0)
		var value: float=ring*metal*0.68+body*(0.39 if ground else 0.18)+contact*(0.28 if ground else 0.16)+rustle*(0.38 if metal<0.2 else 0.09)
		if selected in ["dual_dagger","dual_sword","crossbow"] and t>0.042:
			var second: float=t-0.042
			value+=sin(TAU*float(p[0])*1.14*second)*exp(-second*42.0)*metal*0.19
		value=tanh(value*1.6)*minf(1.0,t*2200.0)*clampf((duration-t)/0.025,0.0,1.0)
		pcm.encode_s16(i*2,clampi(roundi(value*28000.0),-32768,32767))
	var stream: AudioStreamWAV=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	stream.stereo=false
	stream.data=pcm
	cache[key]=stream
	return stream

static func play(parent: Node,data: GhostItemData,ground: bool=false,where: Vector2=Vector2.ZERO) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree() or JUICE.sound_level<=0.0:
		return
	if parent.get_tree().get_nodes_in_group("item_foley_v327").size()>=8:
		return
	var voice: Node=AudioStreamPlayer2D.new() if ground else AudioStreamPlayer.new()
	voice.set("stream",stream_for(kind_for(data),ground))
	voice.set("volume_db",(-17.0 if ground else -21.0)+linear_to_db(maxf(0.001,JUICE.sound_level)))
	serial=posmod(serial+1,19)
	voice.set("pitch_scale",0.97+float(serial%7)*0.01)
	voice.add_to_group("item_foley_v327")
	parent.add_child(voice)
	var spatial: AudioStreamPlayer2D=voice as AudioStreamPlayer2D
	if spatial!=null:
		spatial.global_position=where
		spatial.max_distance=680.0
	voice.connect("finished",Callable(voice,"queue_free"))
	voice.call("play")
