extends RefCounted

const METAL_LIGHT_A := preload("res://assets/audio/impact_foley/impact_metal_light_000.wav")
const METAL_LIGHT_B := preload("res://assets/audio/impact_foley/impact_metal_light_003.wav")
const METAL_HEAVY := preload("res://assets/audio/impact_foley/impact_metal_heavy_001.wav")
const HEAVY_BELL := preload("res://assets/audio/impact_foley/impact_bell_heavy_003.wav")
const STONE_STEP := preload("res://assets/audio/impact_foley/footstep_concrete_003.wav")

static func streams() -> Dictionary:
	return {
		"armor_light_hit": _alternating_metal(),
		"armor_heavy_hit": METAL_HEAVY,
		"surface_metal": _alternating_metal(),
		"parry": METAL_LIGHT_B,
		"perfect_parry": METAL_HEAVY,
		"bell_chain": HEAVY_BELL,
		"stone_heel": STONE_STEP,
		"element_fire": preload("res://assets/audio/elemental/fire.wav"),
		"element_cold": preload("res://assets/audio/elemental/cold.wav"),
		"element_light": preload("res://assets/audio/elemental/light.wav"),
		"element_shock": preload("res://assets/audio/elemental/shock.wav"),
		"heavy_step": preload("res://assets/audio/elemental/heavy_step.wav"),
		"overhead_step": preload("res://assets/audio/elemental/overhead_step.wav"),
		"hook_seat": preload("res://assets/audio/elemental/hook_seat.wav"),
		"earth_step": preload("res://assets/audio/elemental/earth_step.wav"),
		"water_step": preload("res://assets/audio/elemental/water_step.wav"),
	}

static func _alternating_metal() -> AudioStreamRandomizer:
	var sounds := AudioStreamRandomizer.new()
	sounds.add_stream(0, METAL_LIGHT_A)
	sounds.add_stream(1, METAL_LIGHT_B)
	sounds.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	return sounds
