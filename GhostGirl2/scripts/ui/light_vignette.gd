extends CanvasLayer
## One reusable overlay between the world grade and HUD. Visual feedback only.
const SHADER=preload("res://assets/effects/light_vignette.gdshader")
const FX=preload("res://scripts/fx_intensity_v1924.gd")
const DURATION: float=0.90
const ATTACK: float=0.15
const COOLDOWN: float=1.15
const MAX_ALPHA: float=0.18
var age: float=DURATION
var cooldown_left: float=0.0
var overlay: ColorRect
var ink: ShaderMaterial

func _ready() -> void:
	layer=11
	overlay=ColorRect.new()
	overlay.name="LightEdge"
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ink=ShaderMaterial.new()
	ink.shader=SHADER
	overlay.material=ink
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clear()
	
static func envelope(seconds: float) -> float:
	if seconds<0.0 or seconds>=DURATION:
		return 0.0
	return smoothstep(0.0,ATTACK,seconds)*(1.0-smoothstep(ATTACK,DURATION,seconds))

static func opacity(seconds: float, intensity: float) -> float:
	return MAX_ALPHA*envelope(seconds)*clampf(intensity,0.0,1.0)

func trigger() -> bool:
	if not is_instance_valid(overlay) or cooldown_left>0.0 or FX.intensity<=0.0:
		return false
	age=0.0
	cooldown_left=COOLDOWN
	ink.set_shader_parameter("strength",0.0)
	overlay.show()
	set_process(true)
	return true

func clear() -> void:
	age=DURATION
	cooldown_left=0.0
	if is_instance_valid(overlay):
		overlay.hide()
		ink.set_shader_parameter("strength",0.0)
	set_process(false)

func _process(delta: float) -> void:
	age=minf(DURATION,age+maxf(0.0,delta))
	cooldown_left=maxf(0.0,cooldown_left-maxf(0.0,delta))
	if FX.intensity<=0.0:
		age=DURATION
	var strength: float=opacity(age,FX.intensity)
	ink.set_shader_parameter("strength",strength)
	overlay.visible=age<DURATION and FX.intensity>0.0
	if cooldown_left<=0.0 and age>=DURATION:
		set_process(false)
