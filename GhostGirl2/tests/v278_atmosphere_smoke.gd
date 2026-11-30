extends SceneTree
const AUDIO=preload("res://scripts/world/room_soundscape.gd")
const ROOM_FX = preload("res://scripts/room_atmosphere_v278.gd")
const SETTINGS = preload("res://scripts/atmosphere_settings_v278.gd")
const TEXTURES = preload("res://scripts/atmosphere_textures_v278.gd")
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const LANTERN = preload("res://scripts/moor_lantern.gd")
const SHADOW = preload("res://scripts/shadow.gd")
const IMPACT = preload("res://scripts/impact_spawner_v149.gd")
const BURST = preload("res://scripts/impact_burst_v149.gd")
const LIVING=preload("res://scripts/world/living_light_v308.gd")
const AIR=preload("res://scripts/world/lantern_air_v309.gd")
const GRADE=preload("res://scripts/gothic_grade_v277.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	# Session-only test overrides: never persist test presets to user config.
	SETTINGS.loaded=true
	SETTINGS.preset=2
	SETTINGS.revision+=1
	PERF.profile=PERF.Profile.HIGH
	PERF.revision+=1
	assert(SETTINGS.light_budget()==8)
	assert(AUDIO.bed_kind("drowned_rose_reliquary")=="flooded")
	assert(AUDIO.bed_kind("moonthorn_woods")=="woods" and AUDIO.bed_kind("lanternhaven")=="haven")
	assert(AUDIO.bed_kind("colosseum")=="ritual" and AUDIO.bed_kind("moonwake_crypt")=="crypt")
	var woods_bed: AudioStreamWAV=AUDIO.woodland_bed("hollow_veil_moor")
	assert(woods_bed!=null and is_equal_approx(woods_bed.get_length(),28.0))
	assert(woods_bed.loop_mode==AudioStreamWAV.LOOP_FORWARD and woods_bed.loop_end==roundi(woods_bed.get_length()*woods_bed.mix_rate))
	assert(AUDIO.woodland_bed("moonthorn_woods")!=null and AUDIO.woodland_bed("lanternhaven")==null)
	assert(is_equal_approx(AUDIO.approach_gain(0.0,1.0,0.4),0.5))
	assert(AUDIO.approach_gain(0.5,0.0,1.0)==0.0)
	var score: AudioStreamWAV=AUDIO.fallback_score()
	assert(score!=null and score.get_length()>32.0 and score.get_length()<33.0)
	assert(score.loop_mode==AudioStreamWAV.LOOP_FORWARD and score.loop_begin==0)
	assert(score.loop_end==roundi(score.get_length()*score.mix_rate))
	SETTINGS.audio_preset=2
	SETTINGS.music_preset=0
	assert(SETTINGS.music_strength()==0.0 and SETTINGS.audio_strength()==1.0)
	var continuous: AudioStreamPlayer=preload("res://scripts/world/continuous_score_v315.gd").new()
	root.add_child(continuous)
	assert(continuous.stream!=null and continuous.stream_paused)
	var temporary_room: Node2D=Node2D.new()
	root.add_child(temporary_room)
	var local_sound: Node=AUDIO.new()
	local_sound.call("setup","lanternhaven",temporary_room)
	temporary_room.add_child(local_sound)
	assert(not local_sound.get("using_fallback_score"))
	temporary_room.free()
	assert(is_instance_valid(continuous) and continuous.is_in_group("continuous_score_v315"))
	SETTINGS.music_preset=2
	continuous.call("_process",0.4)
	assert(not continuous.stream_paused and continuous.get("gain")>0.0)
	continuous.call("set_room","lanternhaven")
	continuous.call("_process",1.0)
	assert(continuous.get("current_town") and continuous.stream.get_length()>42.0 and continuous.stream.get_length()<43.0)
	continuous.call("_process",0.5)
	assert(continuous.get("gain")>0.0)
	continuous.call("set_room","westwood_road")
	continuous.call("_process",1.0)
	assert(not continuous.get("current_town") and continuous.stream.get_length()>32.0 and continuous.stream.get_length()<33.0)
	continuous.call("set_room","hollow_veil_moor")
	continuous.call("_process",1.0)
	assert(continuous.get("current_track")=="woods" and not continuous.get("current_town"))
	var woods_stream: AudioStreamWAV=continuous.stream as AudioStreamWAV
	assert(woods_stream!=null and is_equal_approx(woods_stream.get_length(),32.0))
	assert(woods_stream.loop_mode==AudioStreamWAV.LOOP_FORWARD)
	continuous.call("set_room","moonthorn_woods")
	continuous.call("_process",0.5)
	assert(continuous.stream==woods_stream and continuous.get("current_track")=="woods")
	continuous.call("set_room","lanternhaven")
	continuous.call("_process",1.0)
	assert(continuous.get("current_track")=="town")
	continuous.free()
	SETTINGS.audio_preset=2
	assert(SETTINGS.audio_strength()==1.0)
	SETTINGS.audio_preset=0
	assert(SETTINGS.audio_strength()==0.0)
	SETTINGS.audio_preset=2
	assert(ROOM_FX.readability_radius("drowned_rose_reliquary")==250.0)
	assert(float(ROOM_FX.profile("drowned_rose_reliquary")["near"])<0.04)
	assert(ROOM_FX.profile("hollow_veil_moor")["far"]>ROOM_FX.profile("lanternhaven")["far"])
	assert(ROOM_FX.profile("observatory")["ink"]!=ROOM_FX.profile("lanternhaven")["ink"])
	assert(ROOM_FX.profile("westwood_road")["far"]>ROOM_FX.profile("colosseum")["far"])
	assert(ROOM_FX.profile("colosseum")["near"]<0.02)
	assert(TEXTURES.light()==TEXTURES.light())
	assert(TEXTURES.shadow()==TEXTURES.shadow())
	assert(TEXTURES.light().width==128)
	assert(TEXTURES.shadow().width==64)
	assert(TEXTURES.dust()==TEXTURES.dust() and TEXTURES.dust().width==64)
	assert(ROOM_FX.readability_radius("colosseum")>ROOM_FX.readability_radius("lanternhaven"))
	var room: Node2D = Node2D.new()
	root.add_child(room)
	var painted: Sprite2D = Sprite2D.new()
	painted.name="PaintedRoom"
	painted.centered=false
	painted.texture=TEXTURES.light()
	room.add_child(painted)
	var player: Node2D = Node2D.new()
	root.add_child(player)
	player.position=Vector2(80,80)
	for i in range(12):
		var marker: Node2D = LANTERN.new()
		marker.position=Vector2(40+float(i)*9.0,100)
		room.add_child(marker)
	var atmosphere: Node2D = ROOM_FX.new()
	atmosphere.call("setup",room,player,"hollow_veil_moor")
	room.add_child(atmosphere)
	assert(atmosphere.get("anchors").size()==12)
	assert(atmosphere.has_node("RoomSoundscape"))
	var soundscape: Node=atmosphere.get_node("RoomSoundscape")
	assert(soundscape.get_child_count()<=2)
	assert(atmosphere.get("lights").size()==8)
	assert(atmosphere.get("halos").size()==8)
	assert(atmosphere.get("far_mist").z_index==-43)
	assert(atmosphere.get("near_mist").z_index==38)
	assert(atmosphere.get("near_mist").mouse_filter==Control.MOUSE_FILTER_IGNORE)
	assert(atmosphere.get("far_mist").size==Vector2(128,128))
	assert(atmosphere.get("far_mist").visible)
	assert(atmosphere.get("near_mist").visible)
	assert(_enabled_count(atmosphere)==8)
	assert(painted.material is ShaderMaterial)
	var detail: ShaderMaterial=painted.material as ShaderMaterial
	assert(float(detail.get_shader_parameter("detail_strength"))>0.0)
	var living: Node2D=atmosphere.get_node("LivingLightV308") as Node2D
	assert(living!=null and LIVING.event_budget()==3)
	var local_air: Node2D=atmosphere.get_node("LanternAirV309") as Node2D
	assert(local_air!=null and AIR.patch_budget()==4)
	var patches: Array=local_air.get("patches")
	assert(patches.size()==4)
	for patch in patches:
		assert(patch.visible and patch.mouse_filter==Control.MOUSE_FILTER_IGNORE and patch.material is ShaderMaterial)
	assert(SHADOW.cast_from(Vector2(50,0),Vector2.ZERO,0.5,100.0).is_equal_approx(Vector2(19,0)))
	assert(SHADOW.cast_from(Vector2(110,0),Vector2.ZERO,0.5,100.0)==Vector2.ZERO)
	assert(SHADOW.cast_from(Vector2.ZERO,Vector2.ZERO,0.5,100.0)==Vector2.ZERO)
	var fill: PointLight2D=living.get("fill")
	assert(fill.enabled)
	var transient: Array= living.get("lamps")
	assert(transient.size()==3)
	assert(LIVING.contact_profile("flesh").is_empty())
	assert(LIVING.contact_profile("metal")["energy"]>0.0)
	assert(is_zero_approx(LIVING.envelope(0.0)) and is_zero_approx(LIVING.envelope(1.0)))
	assert(LIVING.envelope(0.2)>LIVING.envelope(0.8))
	for i in range(10):
		LIVING.emit_light(room,Vector2(100+i*60,100),Color.VIOLET,120.0,0.3,0.4)
	living.call("_process",0.08)
	var active_events: int=0
	for lamp in transient:
		if lamp.enabled:
			active_events+=1
			assert(lamp.energy>0.0 and lamp.energy<=0.55 and not lamp.shadow_enabled)
	assert(active_events==3)
	living.call("_process",0.5)
	for lamp in transient:
		assert(not lamp.enabled)
	var follower: Node2D=Node2D.new()
	room.add_child(follower)
	LIVING.emit_light(room,follower.global_position,Color.BLUE,120.0,0.3,1.0,follower)
	follower.position=Vector2(50,90)
	living.call("_process",0.15)
	assert(transient[0].enabled and transient[0].global_position==follower.global_position)
	follower.free()
	living.call("_process",0.01)
	assert(not transient[0].enabled)
	assert(GRADE.bloom_for(2,PERF.Profile.HIGH)>0.0)
	assert(GRADE.bloom_for(2,PERF.Profile.BALANCED)==0.0 and GRADE.bloom_for(2,PERF.Profile.LOW)==0.0)
	assert(GRADE.bloom_for(0,PERF.Profile.HIGH)==0.0)
	assert(GRADE.tint_for_room("lanternhaven").x>1.0)
	assert(GRADE.tint_for_room("drowned_rose_reliquary").z>1.0)
	assert(GRADE.tint_for_room("unknown")==Vector3.ONE)
	assert(GRADE.ripple_allowed(2,PERF.Profile.HIGH,1.0))
	assert(not GRADE.ripple_allowed(0,PERF.Profile.HIGH,1.0))
	assert(not GRADE.ripple_allowed(2,PERF.Profile.BALANCED,1.0))
	assert(not GRADE.ripple_allowed(2,PERF.Profile.HIGH,0.0))
	var grade: CanvasLayer=GRADE.new()
	root.add_child(grade)
	grade.set("preset",2)
	grade.call("_apply")
	grade.call("set_room","lanternhaven")
	var before: Vector3=grade.get("room_tint")
	grade.call("set_room","drowned_rose_reliquary")
	assert(grade.get("room_tint")==before)
	grade.call("_process",0.15)
	var during: Vector3=grade.get("room_tint")
	assert(during.x<before.x and during.x>GRADE.tint_for_room("drowned_rose_reliquary").x)
	grade.call("magic_ripple",Vector2(80,90))
	assert(grade.get("ripple_age")==0.0)
	grade.call("_process",0.15)
	var lens: ShaderMaterial=grade.get("grade_material")
	assert(float(lens.get_shader_parameter("ripple_strength"))>0.0)
	grade.call("set_room","lanternhaven")
	assert(float(lens.get_shader_parameter("ripple_strength"))==0.0)
	grade.free()
	var near: ShaderMaterial=atmosphere.get("near_mist").material as ShaderMaterial
	var far: ShaderMaterial=atmosphere.get("far_mist").material as ShaderMaterial
	assert(is_equal_approx(float(near.get_shader_parameter("clear_strength")),0.72))
	assert(is_zero_approx(float(far.get_shader_parameter("clear_strength"))))
	player.position=Vector2(96,112)
	atmosphere.call("_update_readability")
	assert(near.get_shader_parameter("clear_center")==player.global_position)
	assert(near.get_shader_parameter("clear_radius")==170.0)
	assert(BURST.particle_budget(10,true)==6 and BURST.particle_budget(10,false)==10)
	for heading in [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN]:
		assert(BURST.spark_direction(heading,0.0).is_equal_approx(heading))
		assert(BURST.spark_direction(heading,PI).dot(heading)>0.0)
	var fx_parent: Node2D=Node2D.new()
	fx_parent.position=Vector2(200,100)
	room.add_child(fx_parent)
	for i in range(32):
		IMPACT.burst(fx_parent,Vector2(300+i,220),"poise",1.0,Vector2.RIGHT,33)
	var live: int=0
	for effect in fx_parent.get_children():
		if not effect.is_queued_for_deletion():
			live+=1
	assert(live==IMPACT.MAX_BURSTS)
	var newest: Node2D=fx_parent.get_child(fx_parent.get_child_count()-1)
	assert(newest.global_position==Vector2(331,220))
	assert(newest.get("fragments").size()==7)
	IMPACT.burst(fx_parent,Vector2(331,220),"poise",1.0,Vector2.RIGHT,33)
	var repeat: Node2D=fx_parent.get_child(fx_parent.get_child_count()-1)
	assert(repeat.get("fragments")==newest.get("fragments"))
	IMPACT.burst(fx_parent,Vector2(332,220),"poise",1.0,Vector2.RIGHT,33)
	var moved: Node2D=fx_parent.get_child(fx_parent.get_child_count()-1)
	assert(moved.get("fragments")!=repeat.get("fragments"))
	PERF.profile=PERF.Profile.LOW
	PERF.revision+=1
	atmosphere.call("_refresh")
	assert(SETTINGS.light_budget()==3)
	assert(_enabled_count(atmosphere)==1)
	assert(not atmosphere.get("near_mist").visible)
	assert(bool(far.get_shader_parameter("economical")))
	assert(painted.material is ShaderMaterial)
	var material: ShaderMaterial=painted.material as ShaderMaterial
	assert(is_zero_approx(float(material.get_shader_parameter("detail_strength"))))
	living.call("_process",0.01)
	assert(not fill.enabled and LIVING.event_budget()==0 and AIR.patch_budget()==0)
	for patch in patches:
		assert(not patch.visible)
	for lamp in transient:
		assert(not lamp.enabled)
	SETTINGS.preset=0
	SETTINGS.revision+=1
	atmosphere.call("_refresh")
	assert(_enabled_count(atmosphere)==0)
	assert(not atmosphere.get("far_mist").visible)
	assert(not atmosphere.get("near_mist").visible)
	assert(is_zero_approx(float(material.get_shader_parameter("woodland_grade"))))
	var shadow: Node2D = SHADOW.new()
	player.add_child(shadow)
	assert(shadow.get("width")==23.0)
	room.free()
	assert(not is_instance_valid(atmosphere) and not is_instance_valid(soundscape) and not is_instance_valid(living) and not is_instance_valid(local_air))
	player.free()
	print("v2.78 atmosphere pool, shader resources, quality presets and room lifetime PASS")
	quit(0)

func _enabled_count(atmosphere: Node) -> int:
	var count: int = 0
	for light in atmosphere.get("lights"):
		if light.enabled:
			count+=1
	return count
