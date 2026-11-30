extends SceneTree
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const WARM=preload("res://scripts/world/room_warm_policy.gd")
const WEATHER=preload("res://scripts/world/textured_weather_v311.gd")
const RAIN=preload("res://scripts/moor_rain.gd")
const MOOR=preload("res://scripts/moor_performance_director_v1462.gd")
const ATM=preload("res://scripts/room_atmosphere_v278.gd")
const AIR=preload("res://scripts/world/lantern_air_v309.gd")
const LIVING=preload("res://scripts/world/living_light_v308.gd")
const GRADE=preload("res://scripts/gothic_grade_v277.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _count(hz: float, render_hz: int) -> int:
	var accumulated: float = 0.0
	var updates: int = 0
	for i in range(render_hz * 4):
		accumulated += 1.0 / float(render_hz)
		if PERF.due(accumulated, hz):
			updates += 1
			accumulated = PERF.remainder(accumulated, hz)
	return updates

func _verify() -> void:
	for profile in [PERF.Profile.HIGH, PERF.Profile.BALANCED, PERF.Profile.LOW]:
		PERF.profile = profile
		var ambient: float = PERF.ambient_hz()
		var rain: float = PERF.rain_hz()
		for render_hz in [60, 120, 144]:
			var expected_ambient: float = float(render_hz * 4) if ambient <= 0.0 else ambient * 4.0
			var expected_rain: float = float(render_hz * 4) if rain <= 0.0 else rain * 4.0
			if absf(float(_count(ambient, render_hz)) - expected_ambient) > 1.0 or absf(float(_count(rain, render_hz)) - expected_rain) > 1.0:
				_fail("Cadence drifted from target")
				return
		if not is_equal_approx(PERF.rain_density(), 0.60 if profile == PERF.Profile.LOW else 1.0):
			_fail("Unexpected rain density")
			return
	PERF.profile = PERF.Profile.BALANCED
	var before: int = PERF.revision
	PERF.cycle()
	if PERF.profile != PERF.Profile.LOW or PERF.revision != before + 1:
		_fail("Profile cycle did not invalidate decorations")
		return
	PERF.cycle()
	PERF.cycle()
	if PERF.profile != PERF.Profile.BALANCED:
		_fail("Profile cycle failed to restore balanced")
		return
	# Scene wiring regression: the dormant director must actually be present.
	var scene_text: String=FileAccess.get_file_as_string("res://scenes/rooms/hollow_veil_moor.tscn")
	# Raw tscn is available in source/headless tests, not necessarily exports.
	assert(scene_text.contains('[node name="MoorPerformanceDirector" type="Node" parent="."]'))
	assert(scene_text.contains('script = ExtResource("moor_budget")'))
	var view: Rect2=Rect2(-640,-360,1280,720)
	assert(not MOOR.should_sleep(Vector2(900,0),Vector2.ZERO,view,1500.0,300.0))
	assert(MOOR.should_sleep(Vector2(2400,0),Vector2.ZERO,view,1950.0,500.0))
	assert(not MOOR.should_sleep(Vector2(2400,0),Vector2.ZERO,Rect2(-3000,-2000,6000,4000),1950.0,500.0))
	assert(not MOOR.should_sleep(Vector2(0,0),Vector2.ZERO,view,1500.0,300.0))
	assert(not WARM.cache_allowed("hollow_veil_moor") and WARM.cache_allowed("lanternhaven"))
	assert(WARM.nearest_destination([{"id":"hollow_veil_moor","opened":true,"position":Vector2(1,0)}],{"hollow_veil_moor":"moor"},{},{},"a",Vector2.ZERO)=="")
	assert(not ATM.foreground_allowed("hollow_veil_moor",PERF.Profile.BALANCED))
	assert(ATM.foreground_allowed("hollow_veil_moor",PERF.Profile.HIGH))
	assert(ATM.foreground_allowed("lanternhaven",PERF.Profile.BALANCED))
	assert(ATM.room_light_budget("hollow_veil_moor",PERF.Profile.BALANCED,6)==2)
	assert(ATM.room_light_budget("hollow_veil_moor",PERF.Profile.LOW,3)==1)
	assert(ATM.room_light_budget("hollow_veil_moor",PERF.Profile.HIGH,8)==8)
	assert(ATM.room_light_budget("hollow_veil_moor",PERF.Profile.BALANCED,0)==0)
	assert(ATM.room_light_budget("lanternhaven",PERF.Profile.BALANCED,6)==6)
	assert(ATM.WOODLAND_TEXTURE.get_size()==Vector2(512,512))
	assert(ATM.detail_strength("hollow_veil_moor",PERF.Profile.LOW,1.0)==0.0)
	assert(ATM.detail_strength("hollow_veil_moor",PERF.Profile.BALANCED,1.0)>0.0)
	assert(ATM.detail_strength("moonthorn_woods",PERF.Profile.HIGH,1.0)>ATM.detail_strength("moonthorn_woods",PERF.Profile.BALANCED,1.0))
	assert(ATM.detail_strength("lanternhaven",PERF.Profile.HIGH,1.0)==0.0)
	assert(AIR.room_budget("hollow_veil_moor",PERF.Profile.BALANCED,2)==0)
	assert(AIR.room_budget("hollow_veil_moor",PERF.Profile.HIGH,4)==4)
	assert(LIVING.room_event_budget("hollow_veil_moor",PERF.Profile.BALANCED,2)==1)
	assert(LIVING.room_event_budget("lanternhaven",PERF.Profile.BALANCED,2)==2)
	assert(not GRADE.grade_allowed("hollow_veil_moor",PERF.Profile.LOW,2))
	assert(GRADE.grade_allowed("hollow_veil_moor",PERF.Profile.BALANCED,2))
	assert(GRADE.grade_allowed("lanternhaven",PERF.Profile.LOW,2))
	var known: Dictionary={"a":"a","b":"b","c":"c","d":"d"}
	var candidates: Array=[{"id":"a","opened":true,"position":Vector2(1,0)},{"id":"b","opened":false,"position":Vector2(2,0)},{"id":"c","opened":true,"position":Vector2(100,0)},{"id":"d","opened":true,"position":Vector2(420,0)}]
	assert(WARM.nearest_destination(candidates,known,{},{},"a",Vector2.ZERO)=="c")
	assert(WARM.nearest_destination(candidates,known,{"c":true},{},"a",Vector2.ZERO)=="d")
	assert(WARM.nearest_destination(candidates,known,{},{"c":true},"a",Vector2(-1,0))=="")
	assert(WARM.nearest_destination(candidates,known,{},{},"a",Vector2(1000,0))=="")
	var cache: Dictionary={}
	var order: Array[String]=[]
	for id in ["a","b","c","a","d"]:
		WARM.touch_cache(cache,order,id,id,3)
	assert(order==["c","a","d"] and not cache.has("b") and cache.size()==3)
	WARM.touch_cache(cache,order,"b",null,3)
	assert(order==["c","a","d"])
	# Eviction must not cause another speculative request during this visit.
	assert(WARM.nearest_destination(candidates,known,{},{"c":true,"d":true},"a",Vector2.ZERO)=="")
	var tied: Array=[{"id":"d","opened":true,"position":Vector2(50,0)},{"id":"c","opened":true,"position":Vector2(-50,0)}]
	assert(WARM.nearest_destination(tied,known,{},{},"a",Vector2.ZERO)=="c")
	assert(WEATHER.RAIN.get_size()==Vector2(16,64))
	assert(WEATHER.GLINT.get_size()==Vector2(64,32))
	assert(WEATHER.MOTE.get_size()==Vector2(32,32) and WEATHER.PETAL.get_size()==Vector2(32,32))
	assert(RAIN.visible_count(140,0.38,1.0)==53)
	assert(RAIN.visible_count(140,0.38,0.60)==32)
	assert(RAIN.visible_count(140,0.0,1.0)==0)
	var host: Node2D=Node2D.new()
	root.add_child(host)
	var batch: MultiMeshInstance2D=WEATHER.make_batch(host,2,32,Rect2(-100,-100,200,200))
	assert(batch.multimesh.instance_count==32)
	assert(batch.multimesh.visible_instance_count==0)
	assert(batch.texture==WEATHER.MOTE and batch.material is ShaderMaterial)
	WEATHER.seed_instance(batch,0,Vector2(5,9),Color(0.2,0.4,0.6,0.8))
	var before_transform: Transform2D=batch.multimesh.get_instance_transform_2d(0)
	assert(before_transform.origin.is_equal_approx(Vector2(5,9)))
	WEATHER.show_count(batch,999)
	assert(batch.visible and batch.multimesh.visible_instance_count==32)
	WEATHER.show_count(batch,0)
	assert(not batch.visible and batch.multimesh.visible_instance_count==0)
	assert(batch.multimesh.get_instance_transform_2d(0).is_equal_approx(before_transform))
	host.free()
	print("v2.30 PASS: visual-only profiles, cadence budgets and bounded room-warm policy")
	quit(0)

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
