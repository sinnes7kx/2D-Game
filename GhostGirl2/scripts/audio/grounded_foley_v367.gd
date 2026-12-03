extends RefCounted
## Original synthesized physical foley, not recorded samples. No pitched UI
## chirps: damped string, steel modes, friction, cloth and low impact bodies.
const RATE: int=32000
# Authored original, pre-rendered hook Foley; avoid synthesizing it on first use.
const HOOK_CAST: AudioStreamWAV=preload("res://assets/audio/hook/hook_cast.wav")
const HOOK_LATCH: AudioStreamWAV=preload("res://assets/audio/hook/hook_latch.wav")
const HOOK_REEL: AudioStreamWAV=preload("res://assets/audio/hook/hook_reel.wav")
const HOOK_RETURN: AudioStreamWAV=preload("res://assets/audio/hook/hook_return.wav")
const LENGTHS: Dictionary={
	"hook_cast":0.24,"hook_latch":0.25,"hook_reel":0.56,"hook_return":0.20,
	"bow_nock":0.095,"bow_draw":0.46,"bow_release":0.19,"bow_release_heavy":0.27,
	"crossbow_fire":0.19,"crossbow_reload":0.38,
	"dagger_charge":0.34,"throw_charge":0.62,"throw_ready":0.22,
	"spell":0.29,"spell_heavy":0.48,"spell_release":0.25,"spell_release_heavy":0.38,"spell_hit":0.22,
	"dodge":0.33,"evade":0.20,"perfect_dodge":0.56,"parry":0.23,"perfect_parry":0.48,
	"armor_light_hit":0.23,"armor_heavy_hit":0.32,"arrow_metal":0.23
}

static func handles(kind: String) -> bool:
	return LENGTHS.has(kind)

static func pulse(t: float,decay: float) -> float:
	return 0.0 if t<0.0 else minf(1.0,t*850.0)*exp(-t*decay)

static func steel(t: float,heavy: bool) -> float:
	if t<0.0:
		return 0.0
	var f: float=0.84 if heavy else 1.0
	return (sin(TAU*473.0*f*t)*0.20*exp(-20.0*t)+sin(TAU*1129.0*f*t)*0.20*exp(-15.0*t)+sin(TAU*1871.0*f*t)*0.11*exp(-26.0*t)+sin(TAU*3197.0*f*t)*0.07*exp(-41.0*t))*minf(1.0,t*900.0)

static func render(kind: String) -> AudioStreamWAV:
	var source: AudioStreamWAV
	match kind:
		"hook_cast": source=HOOK_CAST
		"hook_latch": source=HOOK_LATCH
		"hook_reel": source=HOOK_REEL
		"hook_return": source=HOOK_RETURN
	if source!=null:
		var sample: AudioStreamWAV=source.duplicate() as AudioStreamWAV
		sample.loop_mode=AudioStreamWAV.LOOP_FORWARD if kind=="hook_reel" else AudioStreamWAV.LOOP_DISABLED
		if kind=="hook_reel":
			sample.loop_begin=0
			sample.loop_end=roundi(float(LENGTHS[kind])*sample.mix_rate)
		return sample
	var duration: float=float(LENGTHS.get(kind,0.2))
	var count: int=roundi(duration*RATE)
	var data:=PackedByteArray()
	data.resize(count*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=36700+kind.hash()
	var low: float=0.0
	var mid: float=0.0
	var slow: float=0.0
	var previous: float=0.0
	var heavy: bool=kind in ["bow_release_heavy","crossbow_fire","armor_heavy_hit","perfect_parry","spell_heavy","spell_release_heavy"]
	var links: Array[float]=[]
	if kind=="crossbow_reload":
		var at: float=0.005
		while at<duration-0.032:
			links.append(at)
			at+=rng.randf_range(0.026,0.075)
	for i in range(count):
		var t: float=float(i)/RATE
		var u: float=t/duration
		var white: float=rng.randf_range(-1.0,1.0)
		low=lerpf(low,white,0.025)
		mid=lerpf(mid,white,0.19)
		slow=lerpf(slow,white,0.006)
		var friction: float=mid-low
		var edge: float=white-previous
		previous=white
		var v: float=0.0
		match kind:
			"crossbow_reload":
				for at in links:
					var age: float=t-at
					if age>=0.0 and age<0.10:
						v+=(steel(age,false)*0.68+edge*0.17*pulse(age,105.0)+low*0.22*pulse(age,40.0))
				v+=friction*0.32*sin(PI*u)
			"parry","perfect_parry","armor_light_hit","armor_heavy_hit","arrow_metal":
				v=steel(t,heavy)*(1.35 if kind=="perfect_parry" else 0.85)
				v+=(edge*0.34+friction*0.70)*pulse(t,92.0)
				v+=(low*0.7+sin(TAU*93.0*t)*0.15)*pulse(t,23.0)
				if kind=="perfect_parry":
					v+=steel(t-0.025,true)*0.50+friction*0.14*pulse(t-0.07,15.0)
			"bow_release","bow_release_heavy","crossbow_fire":
				var f: float=108.0 if heavy else 146.0
				# Damped pluck, limb snap and fletching. No ascending pitch.
				v=(sin(TAU*f*t)*0.32+sin(TAU*f*2.013*t)*0.18+sin(TAU*f*3.052*t)*0.10+sin(TAU*f*5.11*t)*0.045)*pulse(t,40.0)
				v+=edge*0.21*pulse(t,155.0)+friction*1.1*pulse(t,29.0)
				v+=friction*0.47*exp(-pow((t-0.038)/0.027,2.0))+low*0.32*pulse(t,32.0)
			"bow_draw","bow_nock","dagger_charge","throw_charge","throw_ready":
				# Leather/string creaks, uneven friction and a tiny mechanical
				# settle; no musical charge-up or ready notification.
				var envelope: float=sin(PI*u)*sin(PI*u)
				var grain: float=0.55+0.25*sin(TAU*13.7*t)+0.20*sin(TAU*23.1*t)
				v=(friction*0.80+low*0.32)*envelope*grain
				v+=edge*0.10*pulse(t-0.018,90.0)+friction*0.30*pulse(t-duration*0.75,45.0)
				if kind=="bow_nock" or kind=="throw_ready":
					v+=edge*0.16*pulse(t-0.031,130.0)
			"dodge","evade","perfect_dodge":
				var perfect: bool=kind=="perfect_dodge"
				var sweep: float=pow(maxf(0.0,sin(PI*u)),1.6)
				if perfect:
					# Slowed, filtered rush and low pressure tail, NOT a bell.
					v=(low-slow)*1.6*sweep+slow*0.8*sweep
					v+=sin(TAU*59.0*t)*0.17*pulse(t-0.035,9.0)
					v+=friction*0.24*pulse(t,20.0)
				else:
					v=friction*0.95*sweep+low*0.38*pulse(t,32.0)
					v+=edge*0.12*pulse(t-0.018,80.0)
					if kind=="dodge":
						v+=low*0.55*pulse(t-0.225,42.0)
			_:
				# Dark pressure, granular air and low resonance for magic,
				# without a high rising oscillator or bright glissando.
				var envelope: float=sin(PI*u)*sin(PI*u)
				var release: bool=kind.begins_with("spell_release") or kind=="spell_hit"
				v=(low*1.15+friction*0.48)*envelope
				v+=(sin(TAU*71.0*t)*0.12+sin(TAU*117.3*t)*0.06)*envelope
				if release:
					v+=friction*0.62*pulse(t,20.0)+low*0.5*pulse(t,12.0)
		# Soft peak limit and zero endpoints avoid clipping/loop seams.
		v*=minf(1.0,t/0.004)*minf(1.0,(duration-t)/0.012)
		data.encode_s16(i*2,roundi(tanh(v*1.25)*29000.0))
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=RATE
	wav.data=data
	return wav
