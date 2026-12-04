extends RefCounted
## Recorded impact foley and original synthesized cue layers.
## Only presentation: never changes damage, stamina, animation timing or saves.
const RATE: int = 32000
const MAX_VOICES: int = 12
static var sound_level: float = 1.0
static var shake_level: float = 1.0
static var _cached: Dictionary = preload("res://scripts/combat/recorded_impact_foley.gd").streams()
# Presentation randomness must not consume the gameplay RNG stream.
static var _voice_serial: int=0

static func voice_pitch(serial: int,kind: String) -> float:
    return lerpf(0.965,1.035,float(posmod(serial*7919+kind.hash(),1009))/1008.0)

static func set_sound_level(value: float) -> void:
    sound_level = clampf(value, 0.0, 1.5)

static func set_shake_level(value: float) -> void:
    shake_level = clampf(value, 0.0, 1.5)

static func play(parent: Node, where: Vector2, kind: String, volume_db: float = -15.0) -> void:
    if sound_level <= 0.0 or not is_instance_valid(parent) or not parent.is_inside_tree():
        return
    if parent.get_tree().get_nodes_in_group("ghost_impact_audio").size() >= MAX_VOICES:
        return
    if not _cached.has(kind):
        _cached[kind] = _render(kind)
    var voice: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
    voice.stream = _cached[kind] as AudioStream
    voice.volume_db = volume_db + linear_to_db(maxf(0.001, sound_level))
    # Quiet, bounded variation prevents identical repeated farming cues.
    _voice_serial=posmod(_voice_serial+1,1009)
    voice.pitch_scale = voice_pitch(_voice_serial,kind)
    voice.max_distance = 980.0
    voice.bus = "Master"
    voice.add_to_group("ghost_impact_audio")
    parent.add_child(voice)
    voice.global_position = where
    voice.finished.connect(voice.queue_free)
    voice.play()

# Sword sounds need the *motion of displaced air*, not a pitched buzz
# or an impact drum. Band-limited stochastic noise, an accelerating crest
# and a short descending harmonic form one original, airy sword whoosh.
# Original synthetic foley, not a prerecorded sample. A pair of filtered
# noise bands creates quiet fabric/air motion; the very small low harmonic
# supplies weight without the old high pitched sci-fi buzz.
static func _render_air_sweep(kind: String) -> AudioStreamWAV:
    var duration: float = 0.20
    var air_weight: float = 0.80
    var bass_weight: float = 0.020
    match kind:
        "rapier_thrust":
            duration = 0.13
            air_weight = 1.0
            bass_weight = 0.012
        "axe_swing":
            duration = 0.29
            air_weight = 1.04
            bass_weight = 0.085
        "axe_heavy_swing":
            duration = 0.46
            air_weight = 1.21
            bass_weight = 0.13
        "dagger_swing":
            duration = 0.145
            air_weight = 0.72
            bass_weight = 0.008
        "blunt_heavy_swing":
            duration = 0.48
            air_weight = 0.92
            bass_weight = 0.16
        "blunt_swing":
            duration = 0.35
            air_weight = 0.88
            bass_weight = 0.12
        "polearm_heavy_swing":
            duration = 0.43
            air_weight = 1.08
            bass_weight = 0.10
        "polearm_swing":
            duration = 0.28
            air_weight = 1.02
            bass_weight = 0.055
        "dodge":
            duration = 0.22
            air_weight = 0.60
            bass_weight = 0.012
        "scythe_heavy":
            duration = 0.64
            air_weight = 1.22
            bass_weight = 0.11
        "heavy_swing":
            duration = 0.38
            air_weight = 1.05
            bass_weight = 0.050
        "jump_swing":
            duration = 0.43
            air_weight = 1.0
            bass_weight = 0.065
        "charged_swing":
            duration = 0.34
            air_weight = 0.96
            bass_weight = 0.042
    var count: int = roundi(duration * RATE)
    var pcm: PackedByteArray = PackedByteArray()
    pcm.resize(count * 2)
    var state: int = posmod(kind.hash() + 18523, 2147483646) + 1
    var mid: float = 0.0
    var low: float = 0.0
    var phase: float = 0.0
    for i in range(count):
        var t: float = float(i) / float(count)
        state = (state * 16807) % 2147483647
        var white: float = float(state % 65535) / 32767.5 - 1.0
        mid = lerpf(mid, white, 0.095)
        low = lerpf(low, white, 0.012)
        var feather: float = mid - low
        var pulse: float = pow(maxf(0.0, sin(PI * t)), 1.9)
        var acceleration: float = 0.64 + 0.36 * sin(PI * clampf(t * 1.13, 0.0, 1.0))
        phase += TAU * lerpf(110.0, 58.0, t) / RATE
        var sound: float = (feather * air_weight + sin(phase) * bass_weight) * pulse * acceleration
        var sample: int = clampi(roundi(sound * 12500.0), -32768, 32767)
        var packed: int = sample & 0xffff
        pcm[i * 2] = packed & 255
        pcm[i * 2 + 1] = (packed >> 8) & 255
    var stream: AudioStreamWAV = AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.stereo = false
    stream.data = pcm
    return stream

# Muted metallic/fabric contact: two short noise bands plus a tiny decaying
# steel resonance. Strong hits have weight, but no sharp synthetic beep.
static func _render_soft_contact(kind: String) -> AudioStreamWAV:
    var parry: bool = kind == "parry"
    var duration: float = 0.115 if parry else 0.16
    var count: int = roundi(duration * RATE)
    var pcm: PackedByteArray = PackedByteArray()
    pcm.resize(count * 2)
    var state: int = posmod(kind.hash() + 19431, 2147483646) + 1
    var mid: float = 0.0
    var low: float = 0.0
    var phase: float = 0.0
    for i in range(count):
        var t: float = float(i) / float(count)
        state = (state * 16807) % 2147483647
        var white: float = float(state % 65535) / 32767.5 - 1.0
        mid = lerpf(mid, white, 0.18)
        low = lerpf(low, white, 0.025)
        var body: float = low * exp(-7.0 * t)
        var scrape: float = (mid - low) * exp(-12.0 * t)
        phase += TAU * lerpf(830.0, 500.0, t) / RATE
        var resonance: float = sin(phase) * (0.13 if parry else 0.042) * exp(-13.0 * t)
        var attack: float = minf(1.0, t / 0.008)
        var sound: float = (body * 0.95 + scrape * 0.62 + resonance) * attack
        if parry:
            var sec: float = float(i) / float(RATE)
            sound = (sin(TAU * 1560.0 * sec) * 0.32 + sin(TAU * 2330.0 * sec) * 0.18 + scrape * 0.28) * attack * exp(-6.0 * t)
        var sample: int = clampi(roundi(sound * 13000.0), -32768, 32767)
        var packed: int = sample & 0xffff
        pcm[i * 2] = packed & 255
        pcm[i * 2 + 1] = (packed >> 8) & 255
    var stream: AudioStreamWAV = AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.stereo = false
    stream.data = pcm
    return stream

# Original filtered-air and glass-resonance magic, not a rising beep.
static func _render_wand(kind: String) -> AudioStreamWAV:
    var heavy: bool = kind in ["spell_heavy", "spell_release_heavy"]
    var hit: bool = kind == "spell_hit"
    var release: bool = kind.begins_with("spell_release")
    var duration: float = 0.40 if heavy else (0.23 if hit else (0.25 if release else 0.32))
    var count: int = roundi(duration * RATE)
    var pcm: PackedByteArray = PackedByteArray()
    pcm.resize(count * 2)
    var state: int = posmod(kind.hash() + 92813, 2147483646) + 1
    var low: float = 0.0
    var mid: float = 0.0
    var phase: float = 0.0
    for i in range(count):
        var t: float = float(i) / float(count)
        state = (state * 16807) % 2147483647
        var white: float = float(state % 65535) / 32767.5 - 1.0
        mid = lerpf(mid, white, 0.13)
        low = lerpf(low, white, 0.018)
        var air: float = (mid - low) * pow(maxf(0.0, sin(PI * t)), 1.5)
        phase += TAU * lerpf(340.0 if heavy else 460.0, 260.0 if hit else 520.0, t) / RATE
        var attack: float = minf(1.0, t / 0.035)
        var decay: float = pow(1.0 - t, 2.2) * attack
        var glass: float = (sin(phase) * 0.16 + sin(phase * 2.37) * 0.055 + sin(phase * 3.11) * 0.022) * decay
        var sound: float = air * (1.20 if heavy or release else 0.85) + glass + low * decay * (0.5 if hit else 0.12)
        var sample: int = clampi(roundi(sound * 14500.0), -32768, 32767)
        var packed: int = sample & 0xffff
        pcm[i * 2] = packed & 255
        pcm[i * 2 + 1] = (packed >> 8) & 255
    var stream: AudioStreamWAV = AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.stereo = false
    stream.data = pcm
    return stream

# Six compact, original material-specific impact transients. These are
# synthesized once per cue by the existing capped positional audio cache.
static func _render_arrow(kind: String) -> AudioStreamWAV:
    var duration: float = 0.16
    var frequency: float = 260.0
    var resonance: float = 0.12
    var noise_weight: float = 0.55
    var decay: float = 9.0
    var filter_rate: float = 0.20
    match kind:
        "arrow_flesh":
            duration = 0.13
            frequency = 105.0
            resonance = 0.32
            noise_weight = 0.48
            filter_rate = 0.08
        "arrow_wood":
            duration = 0.17
            frequency = 315.0
            resonance = 0.30
            noise_weight = 0.68
            decay = 12.0
        "arrow_stone":
            duration = 0.19
            frequency = 720.0
            resonance = 0.20
            noise_weight = 0.85
            filter_rate = 0.48
        "arrow_metal":
            duration = 0.29
            frequency = 1260.0
            resonance = 0.47
            noise_weight = 0.30
            decay = 5.0
            filter_rate = 0.52
        "arrow_water":
            duration = 0.24
            frequency = 180.0
            resonance = 0.18
            noise_weight = 0.77
            decay = 6.0
            filter_rate = 0.11
        "arrow_magic":
            duration = 0.33
            frequency = 680.0
            resonance = 0.39
            noise_weight = 0.22
            decay = 5.0
    var count: int = roundi(duration * RATE)
    var pcm: PackedByteArray = PackedByteArray()
    pcm.resize(count * 2)
    var state: int = posmod(kind.hash() + 53177, 2147483646) + 1
    var low: float = 0.0
    var band: float = 0.0
    var phase: float = 0.0
    for i in range(count):
        var t: float = float(i) / float(count)
        state = (state * 16807) % 2147483647
        var white: float = float(state % 65535) / 32767.5 - 1.0
        band = lerpf(band, white, filter_rate)
        low = lerpf(low, white, 0.035)
        var transient: float = (band - low * 0.65) * noise_weight * exp(-13.0 * t)
        var pitch: float = frequency
        if kind == "arrow_water":
            pitch *= 1.0 + 0.36 * sin(t * TAU * 3.0)
            transient += band * 0.21 * sin(PI * t) * exp(-4.0 * t)
        elif kind == "arrow_flesh":
            pitch *= 1.0 - t * 0.48
        phase += TAU * pitch / RATE
        var ring: float = (sin(phase) + 0.18 * sin(phase * (1.48 if kind == "arrow_metal" else 2.01))) * resonance * exp(-decay * t) * (0.75 if kind == "arrow_metal" or kind == "arrow_magic" else 0.42)
        transient += (band-low)*0.38*exp(-42.0*t)
        if kind == "arrow_magic":
            ring += sin(phase * 2.73) * 0.09 * exp(-4.0 * t)
        var envelope: float = minf(1.0, t / 0.008) * pow(1.0 - t, 1.8)
        var sample: int = clampi(roundi((transient + ring) * envelope * 19500.0), -32768, 32767)
        var packed: int = sample & 0xffff
        pcm[i * 2] = packed & 255
        pcm[i * 2 + 1] = (packed >> 8) & 255
    var stream: AudioStreamWAV = AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.stereo = false
    stream.data = pcm
    return stream

# Original charge shimmer, explosive air release and deep confirmed-hit foley.
static func _render_throw_v276(kind: String) -> AudioStreamWAV:
    var duration: float = 0.62 if kind=="throw_charge" else (0.25 if kind=="throw_ready" else (0.32 if kind=="throw_release" else 0.24))
    var count: int = roundi(duration*RATE)
    var pcm: PackedByteArray = PackedByteArray()
    pcm.resize(count*2)
    var state: int = posmod(kind.hash()+71297,2147483646)+1
    var low: float = 0.0
    var mid: float = 0.0
    var phase: float = 0.0
    for i in range(count):
        var t: float = float(i)/float(count)
        state=(state*16807)%2147483647
        var white: float = float(state%65535)/32767.5-1.0
        low=lerpf(low,white,0.025)
        mid=lerpf(mid,white,0.22)
        var sample: float = 0.0
        if kind=="throw_charge" or kind=="throw_ready":
            phase+=TAU*lerpf(160.0,430.0,t)/RATE if kind=="throw_charge" else TAU*610.0/RATE
            var envelope: float = pow(sin(PI*t),1.2) if kind=="throw_charge" else minf(1.0,t*50.0)*exp(-6.0*t)
            sample=((mid-low)*0.46+sin(phase)*0.15+sin(phase*2.03)*0.04)*envelope
        else:
            phase+=TAU*lerpf(155.0,46.0,t)/RATE
            var attack: float = minf(1.0,t*90.0)
            var thump: float = sin(phase)*exp(-9.0*t)*0.55
            var air: float = (mid-low)*exp(-6.0*t)*(1.12 if kind=="throw_release" else 0.8)
            sample=(thump+air+low*exp(-7.0*t)*0.7)*attack
        var packed: int = clampi(roundi(sample*26000.0),-32768,32767)&0xffff
        pcm[i*2]=packed&255
        pcm[i*2+1]=(packed>>8)&255
    var stream: AudioStreamWAV = AudioStreamWAV.new()
    stream.format=AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate=RATE
    stream.stereo=false
    stream.data=pcm
    return stream

# Contact weight is chosen once per confirmed strike, not per enemy.
static func melee_contact(style: String,heavy: bool,plunge: bool,counter: bool,blunt: bool) -> Dictionary:
    if counter:
        return {"cue":"parry","hold":0.105,"kick":7.0,"push":3.5}
    if plunge:
        return {"cue":"crushing_impact" if blunt else "heavy_blade_hit","hold":0.089,"kick":8.3,"push":6.5}
    if blunt or style in ["maul","mace","morningstar","flail"]:
        return {"cue":"crushing_impact" if heavy else "blunt_hit","hold":0.125 if heavy else 0.052,"kick":7.4 if heavy else 3.2,"push":4.8 if heavy else 2.4}
    if style=="axe":
        return {"cue":"axe_impact","hold":0.115 if heavy else 0.050,"kick":6.8 if heavy else 2.8,"push":4.5 if heavy else 2.1}
    if style in ["scythe","halberd","spear"]:
        return {"cue":"polearm_impact","hold":(0.085 if style=="spear" else 0.108) if heavy else 0.044,"kick":(5.0 if style=="spear" else 6.3) if heavy else 2.4,"push":4.0 if heavy else 1.9}
    if style=="rapier":
        return {"cue":"rapier_impact","hold":0.055 if heavy else 0.034,"kick":3.0 if heavy else 1.6,"push":2.5 if heavy else 1.5}
    return {"cue":"heavy_blade_hit" if heavy else "blade_hit","hold":0.065 if heavy else 0.040,"kick":3.9 if heavy else 2.1,"push":3.5 if heavy else 1.8}

# Contact choice is independent of rarity, damage, loot and the hitstop policy.
# Keep the counter chime recognizable even on an armored target.
static func contact_cue(style: String,heavy: bool,plunge: bool,counter: bool,blunt: bool,surface: String,armed: bool) -> String:
    if counter:
        return "parry"
    if surface=="metal":
        return "armor_heavy_hit" if heavy or plunge else "armor_light_hit"
    if surface=="stone":
        return "masonry_heavy_hit" if heavy or plunge else "surface_stone"
    if surface in ["wood","water","magic"]:
        return "surface_"+surface
    if not armed:
        return "unarmed_heavy_hit" if heavy or plunge else "hit"
    if style in ["dagger","dual_dagger"] and not heavy and not plunge:
        return "dagger_contact"
    if style in ["scythe","halberd","spear"] and heavy and not plunge:
        return "polearm_heavy_impact"
    return str(melee_contact(style,heavy,plunge,false,blunt)["cue"])

# Use the nearest confirmed enemy, not group iteration order, to locate
# the single main contact sound. Ties are stable in world coordinates.
static func nearer_contact(origin: Vector2,current: Vector2,candidate: Vector2) -> bool:
    if not candidate.is_finite():
        return false
    if not current.is_finite():
        return true
    var a: float=origin.distance_squared_to(candidate)
    var b: float=origin.distance_squared_to(current)
    return a<b or (a==b and (candidate.x<current.x or (candidate.x==current.x and candidate.y<current.y)))

static func _render_shatter(kind: String) -> AudioStreamWAV:
    # Deterministic short foley; cached by the existing capped audio system.
    var glass: bool = kind == "glass_shatter"
    var frames: int = int(RATE * (0.32 if glass else 0.23))
    var data := PackedByteArray()
    data.resize(frames * 2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 7832 if glass else 7833
    var prev: float = 0.0
    for i in range(frames):
        var t: float = float(i) / float(RATE)
        var noise: float = rng.randf_range(-1.0, 1.0)
        var edge: float = noise - prev
        prev = noise
        var hz: float = 2400.0 if glass else 520.0
        var ring: float = sin(TAU * hz * t) + 0.37 * sin(TAU * hz * 1.71 * t)
        var scatter: float = exp(-absf(t - 0.045) * 90.0) + 0.5 * exp(-absf(t - 0.105) * 110.0)
        var value: float = edge * (0.30 if glass else 0.22) * exp(-35.0 * t) + ring * 0.17 * exp(-(18.0 if glass else 45.0) * t) + noise * scatter * 0.12
        value *= minf(1.0, t * 1200.0) * minf(1.0, float(frames - i) / 160.0)
        data.encode_s16(i * 2, clampi(roundi(value * 26000.0), -32768, 32767))
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = RATE
    wav.data = data
    return wav

# Short, damped wooden impacts and string release, not a long synthesized buzz.
static func _render_wood_and_string(kind: String) -> AudioStreamWAV:
    var bow: bool = kind.begins_with("bow_release")
    var barrel: bool = kind == "wood_barrel_break"
    var heavy: bool = kind == "bow_release_heavy"
    var duration: float = (0.24 if heavy else 0.145) if bow else (0.34 if barrel else 0.27)
    var count: int = roundi(duration * RATE)
    var pcm: PackedByteArray = PackedByteArray()
    pcm.resize(count * 2)
    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 57211 + kind.hash()
    var low: float = 0.0
    var mid: float = 0.0
    for i in range(count):
        var t: float = float(i) / RATE
        var white: float = rng.randf_range(-1.0,1.0)
        low = lerpf(low,white,0.045)
        mid = lerpf(mid,white,0.31)
        var v: float = 0.0
        if bow:
            # Very short natural string harmonics plus arrow feather/air release.
            var f: float = 142.0 if heavy else 198.0
            v = (sin(TAU*f*t)*0.20 + sin(TAU*f*2.013*t)*0.13 + sin(TAU*f*3.06*t)*0.055)*exp(-t*48.0)
            v += (mid-low)*0.72*exp(-t*24.0)
            v += (mid-low)*0.31*exp(-pow((t-0.045)/0.026,2.0))
        else:
            # Individual overlapping splinter snaps and a muted hollow body.
            for j in range(5):
                var age: float = t - float(j)*0.022 - float(posmod(j*13,7))*0.003
                if age >= 0.0:
                    var env: float = minf(1.0,age/0.0015)*exp(-age*(63.0+float(j)*8.0))
                    v += (mid-low)*env*(0.66-float(j)*0.08)
            var f: float = 105.0 if barrel else 172.0
            v += (sin(TAU*f*t)*0.19+sin(TAU*f*1.76*t)*0.09+low*0.52)*exp(-t*32.0)
            v += (mid-low)*0.18*exp(-pow((t-0.13)/0.042,2.0))
        v *= minf(1.0,t/0.002)*minf(1.0,(duration-t)/0.018)
        pcm.encode_s16(i*2,roundi(clampf(v*0.70,-0.88,0.88)*32767.0))
    var stream: AudioStreamWAV = AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.stereo = false
    stream.data = pcm
    return stream

# Original steel-on-steel modal foley: broadband strike, inharmonic ringing
# and a short low body resonance. No copied game samples or gameplay RNG.
static func _render_deflect(perfect: bool) -> AudioStreamWAV:
    var duration: float=0.46 if perfect else 0.22
    var count: int=roundi(duration*RATE)
    var pcm: PackedByteArray=PackedByteArray()
    pcm.resize(count*2)
    var state: int=71431 if perfect else 17031
    var low: float=0.0
    var previous: float=0.0
    var modes: Array[float]=[612.0,1089.0,1757.0,2813.0,4211.0,5881.0]
    var weights: Array[float]=[0.21,0.23,0.22,0.15,0.10,0.05]
    for i in range(count):
        var t: float=float(i)/RATE
        state=(state*16807)%2147483647
        var white: float=float(state%65535)/32767.5-1.0
        low=lerpf(low,white,0.10)
        var transient: float=(white-low)*exp(-t*(115.0 if perfect else 155.0))*0.55
        transient+=(white-previous)*exp(-t*320.0)*0.16
        previous=white
        var ring: float=0.0
        for m in range(modes.size()):
            var hz: float=modes[m]*(1.0 if perfect else 0.83)
            var decay: float=(10.0+float(m)*5.5) if perfect else (25.0+float(m)*8.0)
            ring+=sin(TAU*hz*t+float(m)*0.41)*exp(-t*decay)*weights[m]
        var body: float=sin(TAU*166.0*t)*exp(-t*55.0)*0.14
        var attack: float=minf(1.0,t*1800.0)
        var tail: float=clampf((duration-t)/0.025,0.0,1.0)
        var value: float=tanh((transient+ring+body)*(1.45 if perfect else 1.0))*attack*tail
        pcm.encode_s16(i*2,clampi(roundi(value*30000.0),-32768,32767))
    var stream: AudioStreamWAV=AudioStreamWAV.new()
    stream.format=AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate=RATE
    stream.stereo=false
    stream.data=pcm
    return stream

static func _render(kind: String) -> AudioStreamWAV:
    if kind in ["parry","perfect_parry"]:
        return _render_deflect(kind=="perfect_parry")
    if kind=="perfect_dodge":
        return _render_air_sweep("dodge")
    if kind in ["ceramic_shatter", "glass_shatter"]:
        return _render_shatter(kind)
    if kind == "level_up":
        return preload("res://assets/audio/level_up_bell.wav")
    if kind == "healing_glass":
        return preload("res://assets/audio/healing_glass.wav")
    if kind in ["wood_container_break","wood_crate_break","wood_barrel_break","bow_release","bow_release_heavy"]:
        return _render_wood_and_string(kind)
    if kind in ["bow_draw","bow_nock"]:
        return _render_bow_tension(kind)
    if kind in ["player_hurt","player_hurt_heavy"]:
        return _render_foley(kind)
    if kind in ["throw_charge","throw_ready","throw_release","throw_impact"]:
        return _render_throw_v276(kind)
    if kind in ["axe_impact", "rapier_impact", "blunt_hit", "blade_hit", "heavy_blade_hit", "polearm_impact", "crushing_impact", "armor_heavy_hit", "armor_light_hit", "masonry_heavy_hit", "unarmed_heavy_hit", "dagger_contact", "polearm_heavy_impact", "crossbow_fire", "crossbow_reload", "bow_release", "ground_slam", "combo_finisher", "evade"]:
        return _render_foley(kind)
    if kind.begins_with("surface_"):
        return _render_arrow("arrow_" + kind.trim_prefix("surface_"))
    if kind in ["arrow_flesh", "arrow_wood", "arrow_stone", "arrow_metal", "arrow_water", "arrow_magic"]:
        return _render_arrow(kind)
    if kind in ["spell", "spell_heavy", "spell_release", "spell_release_heavy", "spell_hit"]:
        return _render_wand(kind)
    if kind in ["rapier_thrust", "axe_swing", "axe_heavy_swing", "swing", "heavy_swing", "jump_swing", "charged_swing", "scythe_heavy", "dagger_swing", "blunt_swing", "blunt_heavy_swing", "polearm_swing", "polearm_heavy_swing", "dodge"]:
        return _render_air_sweep(kind)
    if kind == "hit":
        return _render_soft_contact(kind)
    var duration: float = 0.19
    var start_hz: float = 350.0
    var end_hz: float = 100.0
    var noise_mix: float = 0.45
    match kind:
        "combo_finisher":
            duration = 0.31
            start_hz = 420.0
            end_hz = 72.0
            noise_mix = 0.42
        "ground_slam":
            duration = 0.36
            start_hz = 105.0
            end_hz = 34.0
            noise_mix = 0.68
        "crossbow_fire":
            duration = 0.10
            start_hz = 520.0
            end_hz = 130.0
            noise_mix = 0.76
        "crossbow_reload":
            duration = 0.18
            start_hz = 930.0
            end_hz = 390.0
            noise_mix = 0.56
        "swing":
            duration = 0.12
            start_hz = 450.0
            end_hz = 120.0
            noise_mix = 0.80
        "hit":
            duration = 0.15
            start_hz = 165.0
            end_hz = 57.0
            noise_mix = 0.63
        "parry":
            duration = 0.27
            start_hz = 1280.0
            end_hz = 650.0
            noise_mix = 0.17
        "dodge":
            duration = 0.20
            start_hz = 620.0
            end_hz = 155.0
            noise_mix = 0.65
        "spell":
            duration = 0.28
            start_hz = 370.0
            end_hz = 880.0
            noise_mix = 0.12
        "debris":
            duration = 0.43
            start_hz = 130.0
            end_hz = 38.0
            noise_mix = 0.84
        "evade":
            duration = 0.16
            start_hz = 790.0
            end_hz = 420.0
            noise_mix = 0.16
    var count: int = roundi(duration * RATE)
    var pcm: PackedByteArray = PackedByteArray()
    pcm.resize(count * 2)
    var phase: float = 0.0
    var noise_state: int = 18637 + kind.hash() & 0x7fffffff
    for i in range(count):
        var t: float = float(i) / float(count)
        phase += TAU * lerpf(start_hz, end_hz, t) / RATE
        noise_state = (noise_state * 16807) % 2147483647
        var noise: float = float(noise_state % 65535) / 32767.5 - 1.0
        var attack: float = minf(1.0, t / 0.018)
        var envelope: float = attack * pow(1.0 - t, 2.6)
        var body: float = sin(phase) * (1.0 - noise_mix) + noise * noise_mix
        if kind == "parry":
            body += 0.3 * sin(phase * 1.505)
        elif kind == "spell":
            body += 0.2 * sin(phase * 2.01)
        var sample: int = clampi(roundi(body * envelope * 15000.0), -32768, 32767)
        var packed: int = sample & 0xffff
        pcm[i * 2] = packed & 255
        pcm[i * 2 + 1] = (packed >> 8) & 255
    var stream: AudioStreamWAV = AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.stereo = false
    stream.data = pcm
    return stream

# Original layered foley: filtered contact, a low body resonance and a
# small secondary mechanical transient. Cached once per cue, no audio assets.
# A short friction sound and very faint rising string resonance.
# Cached by play(), no audio-generation work during subsequent shots.
static func _render_bow_tension(kind: String) -> AudioStreamWAV:
    var duration: float=0.32 if kind=="bow_draw" else 0.095
    var count: int=roundi(float(RATE)*duration)
    var pcm: PackedByteArray=PackedByteArray()
    pcm.resize(count*2)
    var rng: RandomNumberGenerator=RandomNumberGenerator.new()
    rng.seed=6137 if kind=="bow_draw" else 6138
    var friction: float=0.0
    var phase: float=0.0
    for i in range(count):
        var t: float=float(i)/float(RATE)
        var u: float=t/duration
        friction=lerpf(friction,rng.randf_range(-1.0,1.0),0.17)
        phase+=TAU*lerpf(105.0,235.0,u)/float(RATE)
        var env: float=sin(PI*u)*sin(PI*u)
        var click: float=exp(-pow((u-0.18)*16.0,2.0))*rng.randf_range(-1.0,1.0)
        var sample: float=(friction*0.52+sin(phase)*0.065)*env+click*0.08
        pcm.encode_s16(i*2,roundi(clampf(sample,-1.0,1.0)*32767.0))
    var stream: AudioStreamWAV=AudioStreamWAV.new()
    stream.format=AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate=RATE
    stream.stereo=false
    stream.data=pcm
    return stream

static func _render_foley(kind: String) -> AudioStreamWAV:
    var duration: float = 0.24
    var fundamental: float = 135.0
    var mass: float = 0.36
    var grit: float = 0.45
    var clicks: float = 0.0
    var ring: float = 0.025
    match kind:
        "player_hurt", "player_hurt_heavy":
            duration = 0.28 if kind=="player_hurt_heavy" else 0.17
            fundamental = 85.0 if kind=="player_hurt_heavy" else 155.0
            mass = 0.55 if kind=="player_hurt_heavy" else 0.32
            grit = 0.62
            ring = 0.0
        "blunt_hit", "ground_slam":
            duration = 0.34
            fundamental = 74.0
            mass = 0.62
            grit = 0.42
        "axe_impact":
            duration = 0.29
            fundamental = 89.0
            mass = 0.60
            grit = 0.68
            ring = 0.045
        "rapier_impact":
            duration = 0.14
            fundamental = 240.0
            mass = 0.17
            grit = 0.58
            ring = 0.095
        "heavy_blade_hit":
            duration = 0.26
            fundamental = 108.0
            mass = 0.49
            grit = 0.78
            ring = 0.055
        "polearm_impact":
            duration = 0.23
            fundamental = 125.0
            mass = 0.37
            grit = 0.62
            ring = 0.085
        "crushing_impact":
            duration = 0.39
            fundamental = 62.0
            mass = 0.77
            grit = 0.54
            ring = 0.018
        "armor_heavy_hit":
            duration=0.36
            fundamental=96.0
            mass=0.65
            grit=0.80
            ring=0.24
            clicks=0.18
        "armor_light_hit":
            duration=0.21
            fundamental=210.0
            mass=0.25
            grit=0.54
            ring=0.25
        "masonry_heavy_hit":
            duration=0.34
            fundamental=70.0
            mass=0.74
            grit=0.89
            ring=0.015
        "unarmed_heavy_hit":
            duration=0.24
            fundamental=85.0
            mass=0.53
            grit=0.23
            ring=0.0
        "dagger_contact":
            duration=0.11
            fundamental=195.0
            mass=0.16
            grit=0.53
            ring=0.025
        "polearm_heavy_impact":
            duration=0.32
            fundamental=95.0
            mass=0.59
            grit=0.67
            ring=0.075
        "blade_hit":
            duration = 0.17
            fundamental = 155.0
            mass = 0.26
            grit = 0.64
        "crossbow_fire", "bow_release":
            duration = 0.20
            fundamental = 215.0 if kind == "bow_release" else 140.0
            clicks = 0.30
            ring = 0.12
        "crossbow_reload":
            duration = 0.34
            fundamental = 250.0
            mass = 0.10
            grit = 0.23
            clicks = 0.60
        "combo_finisher":
            duration = 0.31
            fundamental = 105.0
            mass = 0.50
            ring = 0.08
        "evade":
            duration = 0.27
            fundamental = 395.0
            mass = 0.08
            grit = 0.18
            ring = 0.18
    var count: int = roundi(duration*RATE)
    var pcm: PackedByteArray = PackedByteArray()
    pcm.resize(count*2)
    var state: int = posmod(kind.hash()+77321,2147483646)+1
    var low: float = 0.0
    var mid: float = 0.0
    var phase: float = 0.0
    for i in range(count):
        var t: float = float(i)/float(count)
        state = (state*16807)%2147483647
        var white: float = float(state%65535)/32767.5-1.0
        low = lerpf(low,white,0.023)
        mid = lerpf(mid,white,0.21)
        phase += TAU*fundamental*(1.0-0.27*t)/RATE
        var contact: float = (mid-low)*grit*exp(-16.0*t)
        var body: float = (sin(phase)+low*0.7)*mass*exp(-11.0*t)
        var metal: float = (sin(phase*2.71)+0.22*sin(phase*4.13))*ring*exp(-7.0*t)
        var mechanical: float = (mid-low)*clicks*(exp(-absf(t-0.19)*48.0)+0.64*exp(-absf(t-0.53)*60.0))
        var env: float = minf(1.0,t/0.014)*pow(1.0-t,1.2)
        var value: int = clampi(roundi((contact+body+metal+mechanical)*env*19000.0),-32768,32767)&0xffff
        pcm[i*2] = value&255
        pcm[i*2+1] = (value>>8)&255
    var stream: AudioStreamWAV = AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.data = pcm
    return stream
