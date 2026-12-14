extends SceneTree
const RULES = preload("res://scripts/combat/melee_rules.gd")
const MOTION = preload("res://scripts/combat/grounded_motion.gd")
const GENTLE = preload("res://scripts/gentle_weapon_motion_v191.gd")
const PLAYER = preload("res://scripts/player.gd")
const JUICE = preload("res://scripts/combat_juice_v194.gd")
const WEAPON_RENDER=preload("res://scripts/animation/weapon_render_contract.gd")
const BURST = preload("res://scripts/impact_burst_v149.gd")
const RELICS = preload("res://scripts/relic_mechanics_v288.gd")

func _initialize() -> void:
	for style in ["blade","axe","maul","scythe","halberd","rapier","spear"]:
		var light: Dictionary=JUICE.melee_contact(style,false,false,false,false)
		var heavy: Dictionary=JUICE.melee_contact(style,true,false,false,false)
		assert(float(heavy["hold"])>float(light["hold"]))
		assert(float(heavy["kick"])>float(light["kick"]))
		assert(float(heavy["hold"])<=0.125)
		assert(JUICE.melee_contact(style,true,false,true,false)["cue"]=="parry")
	for style in ["maul","axe","halberd","scythe"]:
		assert(PLAYER.weapon_weight_speed(style)<1.0 and PLAYER.heavy_commitment(style)>1.0)
	assert(PLAYER.weapon_weight_speed("dagger")==1.0 and PLAYER.heavy_commitment("dagger")==1.0)
	assert(PLAYER.weapon_weight_speed("maul")<PLAYER.weapon_weight_speed("scythe"))
	for cue in ["heavy_blade_hit","polearm_impact","crushing_impact","player_hurt","player_hurt_heavy"]:
		var sample: AudioStreamWAV=JUICE._render(cue)
		assert(sample.mix_rate==JUICE.RATE and sample.data.size()>0)
	assert(JUICE.contact_cue("maul",true,false,false,true,"metal",true)=="armor_heavy_hit")
	assert(JUICE.contact_cue("maul",false,false,false,true,"metal",true)=="armor_light_hit")
	assert(JUICE.contact_cue("maul",true,false,true,true,"metal",true)=="parry")
	assert(JUICE.contact_cue("axe",true,false,false,false,"stone",true)=="masonry_heavy_hit")
	assert(JUICE.contact_cue("dagger",false,false,false,false,"flesh",true)=="dagger_contact")
	assert(JUICE.contact_cue("spear",true,false,false,false,"flesh",true)=="polearm_heavy_impact")
	assert(JUICE.contact_cue("unarmed",true,false,false,false,"flesh",false)=="unarmed_heavy_hit")
	assert(JUICE.nearer_contact(Vector2.ZERO,Vector2.INF,Vector2(20,0)))
	assert(not JUICE.nearer_contact(Vector2.ZERO,Vector2(20,0),Vector2(30,0)))
	assert(JUICE.nearer_contact(Vector2.ZERO,Vector2(20,0),Vector2(-20,0)))
	assert(not JUICE.nearer_contact(Vector2.ZERO,Vector2(-20,0),Vector2(20,0)))
	assert(BURST.particle_budget(0,true)==0 and BURST.particle_budget(0,false)==0)
	assert(BURST.particle_budget(10,true)==6)
	var shaft: PackedVector2Array=PackedVector2Array([Vector2.ZERO,Vector2(70,0)])
	var fitted: PackedVector2Array=WEAPON_RENDER.fit_two_wrist_shaft(shaft,Vector2(10,4),Vector2(35,4))
	assert(is_equal_approx(fitted[0].y,4.0) and is_equal_approx(fitted[1].y,4.0))
	assert(is_equal_approx(fitted[0].distance_to(fitted[1]),70.0))
	assert(WEAPON_RENDER.fit_two_wrist_shaft(shaft,Vector2.INF,Vector2.ZERO)==shaft)
	assert(WEAPON_RENDER.fit_two_wrist_shaft(shaft,Vector2.ZERO,Vector2(0,30))==shaft)
	assert(WEAPON_RENDER.fit_two_wrist_shaft(shaft,Vector2.ZERO,Vector2(90,0))==shaft)
	# Combo finisher is a real three-pulse action with an unchanged total
	# pre-modifier damage/poise budget. Normal heavy retains its old timing.
	assert(is_equal_approx(RULES.twinblade_finisher_weight(0)+RULES.twinblade_finisher_weight(1)+RULES.twinblade_finisher_weight(2),2.0*PLAYER.TWINBLADE_HIT_POWER_V272))
	assert(RULES.twinblade_finisher_weight(-1)==0.0 and RULES.twinblade_finisher_weight(3)==0.0)
	assert(not PLAYER.twinblade_second_due_v272(true,0.51,1.0))
	assert(PLAYER.twinblade_second_due_v272(true,0.30,1.0))
	assert(not PLAYER.twinblade_second_due_v272(true,0.53,1.0,true))
	assert(PLAYER.twinblade_second_due_v272(true,0.52,1.0,true))
	assert(not PLAYER.twinblade_second_due_v272(false,0.0,1.0,true))
	assert(not PLAYER.twinblade_third_due(true,0.25,1.0))
	assert(PLAYER.twinblade_third_due(true,0.24,1.0))
	assert(not PLAYER.twinblade_third_due(false,0.0,1.0))
	assert(not PLAYER.twinblade_third_due(true,0.0,0.0))
	for heading in range(8):
		var grip: Vector2=Vector2(12,-7)
		var original: PackedVector2Array=PackedVector2Array([grip,grip+Vector2.from_angle(heading*PI/4.0)*76.0])
		assert(WEAPON_RENDER.twinblade_combo_span(original,Vector2.RIGHT,0.0)==original)
		assert(WEAPON_RENDER.twinblade_combo_span(original,Vector2.RIGHT,1.0)==original)
		for step in range(101):
			var span: PackedVector2Array=WEAPON_RENDER.twinblade_combo_span(original,Vector2.RIGHT,float(step)/100.0)
			assert(span[0]==grip and is_equal_approx(span[0].distance_to(span[1]),76.0))
		var final_cut: PackedVector2Array=WEAPON_RENDER.twinblade_combo_span(original,Vector2.RIGHT,0.76)
		assert(absf(final_cut[1].y-final_cut[0].y)<0.001)
	assert(WEAPON_RENDER.twinblade_combo_span(PackedVector2Array(),Vector2.RIGHT,0.5).is_empty())
	# Original balance fixture: light reach, heavy reach, light multiplier,
	# heavy multiplier, light dot, heavy dot, poise. Independent of new module.
	var expected: Dictionary = {
		"blade":[144.0,174.0,1.0,1.0,0.32,0.12,1.0],
		"scythe":[184.0,216.0,0.95,1.06,0.12,-0.05,1.12],
		"halberd":[206.0,242.0,1.08,1.28,0.48,0.34,1.35],
		"dagger":[112.0,143.0,0.77,0.90,0.10,0.08,0.70],
		"dual_dagger":[122.0,153.0,0.80,0.96,0.15,0.14,0.73],
		"dual_sword":[165.0,199.0,0.97,1.18,0.12,0.08,0.96],
		"spear":[213.0,252.0,0.96,1.18,0.71,0.64,1.12],
		"rapier":[176.0,214.0,0.94,1.10,0.91,0.86,0.85],
		"axe":[172.0,208.0,1.09,1.37,0.15,-0.02,1.52],
		"maul":[173.0,211.0,1.13,1.45,0.23,0.04,1.65],
		"twinblade":[168.0,206.0,0.87,1.05,0.01,-0.10,0.85]
	}
	for family in expected:
		var row: Array = expected[family]
		for heavy in [false,true]:
			var h: int = int(heavy)
			for combo in range(3):
				var profile = RULES.base_profile(family,heavy,true,combo)
				assert(is_equal_approx(profile.reach,float(row[h])))
				assert(is_equal_approx(profile.power,(34.0 if heavy else [16.0,19.0,24.0][combo])*float(row[2+h])))
				assert(is_equal_approx(profile.arc,float(row[4+h])))
				assert(is_equal_approx(profile.poise,float(row[6])))
	assert(RULES.base_profile("unarmed",false,false,0).reach==106.0)
	assert(RULES.base_profile("unarmed",true,false,0).reach==128.0)
	for i in range(8):
		var aim: Vector2 = Vector2.from_angle(float(i)*PI/4.0)
		assert(RULES.frontal_contact(aim*60.0,aim,4.0,100.0,0.60))
		assert(not RULES.frontal_contact(-aim*60.0,aim,4.0,100.0,0.60))
		assert(not RULES.frontal_contact(aim*101.0,aim,4.0,100.0,0.60))
		assert(not RULES.frontal_contact(Vector2.ZERO,aim,4.0,100.0,0.60))
		assert(PLAYER.parry_result(0.10,aim,aim*60.0)==2)
		assert(RELICS.physical_contact(aim*60.0,aim,100.0,0.60))
		assert(RELICS.parry_contact_v289(aim*60.0,aim))
	assert(RULES.frontal_contact(Vector2(100,0),Vector2.RIGHT,4.0,100.0,1.0))
	assert(not RULES.frontal_contact(Vector2(2,0),Vector2.RIGHT,4.0,100.0,0.60))
	assert(not RULES.frontal_contact(Vector2(60,0),Vector2.ZERO,4.0,100.0,0.60))
	assert(RULES.frontal_contact(Vector2(10000,0),Vector2.RIGHT,1.0,-1.0,0.50))
	var dt: float = 1.0/60.0
	for i in range(8):
		var heading: Vector2 = Vector2.from_angle(float(i)*PI/4.0)
		assert(MOTION.walking_velocity(Vector2.ZERO,heading,175.0,dt).is_equal_approx(heading*1700.0*dt))
		assert(MOTION.walking_velocity(heading*100.0,-heading,175.0,dt).is_equal_approx(heading*(100.0-1900.0*dt)))
		assert(MOTION.walking_velocity(heading*100.0,Vector2.ZERO,175.0,dt).is_equal_approx(heading*55.0))
		assert(MOTION.charge_target(heading*0.5,200.0).is_equal_approx(heading*45.0))
		assert(MOTION.charge_velocity(heading*200.0,heading,200.0,dt).is_equal_approx(heading*90.0))
		assert(MOTION.channel_velocity(Vector2.ZERO,heading,140.0,dt).is_equal_approx(heading*1700.0*dt))
	# Partial stick travel must stay partial, not jump to full walking speed.
	for i in range(8):
		var heading: Vector2 = Vector2.from_angle(float(i)*PI/4.0)
		for strength in [0.25, 0.5, 0.75, 1.0]:
			var travel: Vector2 = heading * strength
			assert(MOTION.walking_velocity(Vector2.ZERO,travel,175.0,1.0).is_equal_approx(heading*175.0*strength))
			assert(MOTION.channel_velocity(Vector2.ZERO,travel,140.0,1.0).is_equal_approx(heading*140.0*strength))
	assert(MOTION.walking_velocity(Vector2.ZERO,Vector2(1,1),175.0,1.0).length()<=175.001)
	assert(MOTION.walking_velocity(Vector2.ZERO,Vector2.RIGHT*0.05,175.0,1.0)==Vector2.ZERO)
	assert(MOTION.charge_target(Vector2(1,1),200.0).length()<=90.001)
	assert(MOTION.charge_target(Vector2.RIGHT,-10.0)==Vector2.ZERO)
	var sprite: AnimatedSprite2D = AnimatedSprite2D.new()
	var frames: SpriteFrames = SpriteFrames.new()
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = Gradient.new()
	for clip in ["cardinal","diagonal"]:
		frames.add_animation(clip)
		for frame in range(16 if clip=="cardinal" else 8):
			frames.add_frame(clip,texture,1.0)
	sprite.sprite_frames=frames
	sprite.animation="cardinal"
	sprite.set_frame_and_progress(12,0.0)
	var phase: float = GENTLE.phase_of(sprite)
	sprite.animation="diagonal"
	GENTLE.seek_phase(sprite,phase,false)
	assert(sprite.frame==6 and is_zero_approx(sprite.frame_progress))
	GENTLE.seek_phase(sprite,1.0,false)
	assert(sprite.frame==7 and is_equal_approx(sprite.frame_progress,1.0))
	GENTLE.seek_phase(sprite,1.0,true)
	assert(sprite.frame==0 and is_zero_approx(sprite.frame_progress))
	sprite.free()
	print("Combat foundation: 66 legacy weapon profiles and shared frontal geometry PASS")
	quit(0)
