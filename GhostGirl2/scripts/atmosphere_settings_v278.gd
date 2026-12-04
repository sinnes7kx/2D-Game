extends RefCounted
## Independent persisted visual setting. OFF returns to the previous room look.
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const CONFIG: String = "user://ghost_girl_atmosphere_v278.cfg"
const NAMES: Array[String] = ["OFF","SUBTLE","CINEMATIC"]
static var preset: int = 2
enum ShadowQuality { LOW, MEDIUM, HIGH }
const SHADOW_NAMES := ["Low", "Medium", "High"]
const SHADOW_BUDGETS := [1, 3, 8]
const SHADOW_FILTERS := [Light2D.SHADOW_FILTER_NONE, Light2D.SHADOW_FILTER_PCF5, Light2D.SHADOW_FILTER_PCF13]
static var shadow_quality: int = ShadowQuality.MEDIUM
static var audio_preset: int=3
static var music_preset: int=4
const MUSIC_NAMES: Array[String] = ["Off","50%","100%","10%","25%"]
const MUSIC_ORDER: Array[int] = [0,3,4,1,2]
const AUDIO_NAMES: Array[String]=["Off","50%","100%","10%","25%"]
const AUDIO_ORDER: Array[int]=[0,3,4,1,2]
static var revision: int = 0
static var loaded: bool = false

static func ensure_loaded() -> void:
	if loaded:
		return
	loaded=true
	var config: ConfigFile = ConfigFile.new()
	if config.load(CONFIG)==OK:
		preset=clampi(int(config.get_value("graphics","atmosphere",2)),0,2)
		shadow_quality = clampi(int(config.get_value("graphics", "shadows", ShadowQuality.MEDIUM)), 0, 2)
		audio_preset=clampi(int(config.get_value("audio","ambience",3)),0,4)
		music_preset=clampi(int(config.get_value("audio","music",4)),0,4)

static func cycle() -> String:
	ensure_loaded()
	preset=(preset+1)%NAMES.size()
	revision+=1
	_write()
	return NAMES[preset]

static func cycle_shadows() -> String:
	ensure_loaded()
	shadow_quality = (shadow_quality + 1) % SHADOW_NAMES.size()
	revision += 1
	_write()
	return SHADOW_NAMES[shadow_quality]

static func shadow_budget() -> int:
	ensure_loaded()
	return SHADOW_BUDGETS[shadow_quality]

static func apply_shadow(lamp: Light2D, eligible: bool) -> void:
	ensure_loaded()
	var filter: Light2D.ShadowFilter = SHADOW_FILTERS[shadow_quality]
	if lamp.shadow_enabled != eligible:
		lamp.shadow_enabled = eligible
	if lamp.shadow_filter != filter:
		lamp.shadow_filter = filter

static func cycle_audio() -> String:
	ensure_loaded()
	audio_preset=AUDIO_ORDER[(AUDIO_ORDER.find(audio_preset)+1)%AUDIO_ORDER.size()]
	_write()
	return AUDIO_NAMES[audio_preset]

static func cycle_music() -> String:
	ensure_loaded()
	music_preset=MUSIC_ORDER[(MUSIC_ORDER.find(music_preset)+1)%MUSIC_ORDER.size()]
	_write()
	return MUSIC_NAMES[music_preset]

static func music_strength() -> float:
	ensure_loaded()
	return float([0.0,0.5,1.0,0.1,0.25][music_preset])

static func audio_strength() -> float:
	ensure_loaded()
	return float([0.0,0.5,1.0,0.1,0.25][audio_preset])

static func _write() -> void:
	var config: ConfigFile=ConfigFile.new()
	config.load(CONFIG)
	config.set_value("graphics","atmosphere",preset)
	config.set_value("graphics", "shadows", shadow_quality)
	config.set_value("audio","ambience",audio_preset)
	config.set_value("audio","music",music_preset)
	config.save(CONFIG)

static func strength() -> float:
	ensure_loaded()
	return float([0.0,0.55,1.0][preset])

static func light_budget() -> int:
	ensure_loaded()
	if preset==0:
		return 0
	match PERF.profile:
		PERF.Profile.LOW: return 3
		PERF.Profile.HIGH: return 8
		_: return 6

static func foreground_fog() -> bool:
	return strength()>0.0 and PERF.profile!=PERF.Profile.LOW
