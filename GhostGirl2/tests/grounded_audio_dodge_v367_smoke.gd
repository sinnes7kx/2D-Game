extends SceneTree
const PLAYER=preload("res://scripts/player.gd")
const FOLEY=preload("res://scripts/audio/grounded_foley_v367.gd")
const JUICE=preload("res://scripts/combat_juice_v194.gd")

func _initialize() -> void:
	var actor: CharacterBody2D=PLAYER.new()
	actor.set("dodge_time_left",0.001)
	assert(actor.call("is_damage_invulnerable_v367"))
	actor.set("dodge_time_left",0.0)
	actor.set("dodge_recovery_left_v367",PLAYER.DODGE_RECOVERY_V367)
	assert(not actor.call("is_damage_invulnerable_v367"))
	actor.set("invulnerable_time",0.2)
	assert(actor.call("is_damage_invulnerable_v367"))
	assert(PLAYER.precision_dodge_v325(0.10))
	assert(not PLAYER.precision_dodge_v325(0.20))
	actor.free()
	# Test the first available post-dodge tick at several physics rates.
	for hz in [30, 60, 120, 144]:
		var dt: float = 1.0 / float(hz)
		for remaining in [0.01, 0.10, 0.21]:
			var wait: float = (ceilf(remaining/dt) + ceilf(PLAYER.DODGE_RECOVERY_V367/dt)) * dt
			for action in ["light", "heavy"]:
				assert(PLAYER.combat_buffer_duration(action,remaining,dt)>wait)
		assert(PLAYER.combat_buffer_duration("dodge",0.21,dt)==PLAYER.INPUT_BUFFER)
		assert(PLAYER.combat_buffer_duration("light",0.0,dt)==PLAYER.INPUT_BUFFER)
	var samples: Dictionary={}
	for kind in FOLEY.LENGTHS:
		var wav: AudioStreamWAV=JUICE.stream_for(str(kind))
		assert(wav!=null and wav.mix_rate==FOLEY.RATE)
		assert(wav.data.size()==roundi(float(FOLEY.LENGTHS[kind])*FOLEY.RATE)*2)
		assert(wav.data.decode_s16(0)==0)
		assert(abs(wav.data.decode_s16(wav.data.size()-2))<256)
		samples[kind]=wav.data
	assert(JUICE._render("dodge").data == JUICE._render_air_sweep("dodge").data)
	assert(JUICE._render("perfect_dodge").data == JUICE._render_air_sweep("dodge").data)
	assert(JUICE._render("evade").data == JUICE._render_foley("evade").data)
	for kind in ["spell", "spell_heavy", "spell_release", "spell_release_heavy", "spell_hit"]:
		assert(JUICE._render(kind).data == JUICE._render_wand(kind).data)
		assert(JUICE.stream_for(kind) == JUICE.stream_for(kind))
	assert(samples["parry"]!=samples["perfect_parry"])
	assert(JUICE.stream_for("hook_reel").loop_mode==AudioStreamWAV.LOOP_FORWARD)
	assert(JUICE.stream_for("hook_latch").loop_mode==AudioStreamWAV.LOOP_DISABLED)
	assert(JUICE.stream_for("hook_cast").loop_mode==AudioStreamWAV.LOOP_DISABLED)
	assert(JUICE.stream_for("hook_return").loop_mode==AudioStreamWAV.LOOP_DISABLED)
	assert(JUICE.stream_for("hook_reel").loop_end==roundi(0.56*FOLEY.RATE))
	assert(samples["hook_cast"]!=samples["hook_latch"])
	assert(samples["hook_return"]!=samples["hook_reel"])
	assert(JUICE.stream_for("hook_cast")==JUICE.stream_for("hook_cast"))
	for kind in ["hook_cast","hook_latch","hook_reel","hook_return"]:
		var pcm: PackedByteArray=samples[kind]
		var peak: int=0
		for i in range(0,pcm.size(),2):
			peak=maxi(peak,absi(pcm.decode_s16(i)))
		assert(peak>1000 and peak<28000)
		if kind=="hook_reel":
			assert(peak<13000)
	print("Grounded audio and dodge state checks complete")
	quit()
