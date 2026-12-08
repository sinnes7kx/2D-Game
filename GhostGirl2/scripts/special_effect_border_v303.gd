extends Control
## A non-drawing binding for the actual painted frame. The GPU animates the
## panel's own stylebox continuously; contents keep their original materials.
const ROLL=preload("res://scripts/special_effect_roll_v303.gd")
const FRAME_SHADER=preload("res://assets/effects/painted_prestige_frame.gdshader")
var _colors: Array[Color]=[]
var _prismatic: bool=false
var _special: bool=false
var _active: bool=false
var _target: PanelContainer
var _previous: Material
var _frame: ShaderMaterial
var _key: String=""

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	focus_mode=Control.FOCUS_NONE
	visibility_changed.connect(_refresh_visibility)
	hide()
	set_process(false)

func attach_frame(panel: PanelContainer) -> void:
	if _target==panel:
		return
	_detach()
	if is_instance_valid(_target):
		_target.resized.disconnect(_resize)
		_target.visibility_changed.disconnect(_refresh_visibility)
	_target=panel
	if is_instance_valid(_target):
		_target.resized.connect(_resize)
		_target.visibility_changed.connect(_refresh_visibility)
	_refresh_visibility()

static func tier_power(tier: int) -> float:
	return 0.88 if tier==2 else (0.62 if tier==1 else 0.26)

func bind(item: Variant,active: bool) -> void:
	if not active or item==null or item.get_slot()=="none":
		_clear()
		return
	var colors: Array[Color]=item.glow_gradient_colors()
	if colors.size()!=6:
		_clear()
		return
	_colors=colors.duplicate()
	var tier: int=item.visual_border_tier()
	_prismatic=tier==2
	_special=tier>=1
	_active=_special or (item.has_debug_palette_preview() and item.debug_border_tier>=0) or (OS.is_debug_build() and item.debug_lens_border_v329>=0)
	# Ordinary items retain the original painted style, with no animated trim.
	if _active:
		if _frame==null:
			_frame=ShaderMaterial.new()
			_frame.shader=FRAME_SHADER
		var identity: String=item.drop_effect_identity()
		var key: String=identity+":"+str(tier)+":"+str(_colors)
		if _key!=key:
			_key=key
			for i in range(6):
				_frame.set_shader_parameter("palette_%d"%i,_colors[i])
			_frame.set_shader_parameter("seed_offset",float(ROLL.ticket(identity,"border-phase")%1000)/1000.0)
			_frame.set_shader_parameter("power",tier_power(tier)*0.68)
			_frame.set_shader_parameter("motion",1.0 if _special else 0.0)
	show()
	_refresh_visibility()

func _clear() -> void:
	_active=false
	_prismatic=false
	_special=false
	_colors.clear()
	_key=""
	hide()
	_detach()

func _resize() -> void:
	if not is_instance_valid(_target) or _frame==null:
		return
	_frame.set_shader_parameter("panel_size",_target.size.max(Vector2.ONE))
	var style: StyleBox=_target.get_theme_stylebox("panel")
	if style is StyleBoxTexture:
		_frame.set_shader_parameter("margins",Vector4(style.get_texture_margin(SIDE_LEFT),style.get_texture_margin(SIDE_TOP),style.get_texture_margin(SIDE_RIGHT),style.get_texture_margin(SIDE_BOTTOM)))

func _refresh_visibility() -> void:
	if not is_instance_valid(_target):
		return
	if _active and _frame!=null and is_visible_in_tree() and _target.is_visible_in_tree():
		_resize()
		if _target.material!=_frame:
			_previous=_target.material
			_target.material=_frame
	else:
		_detach()

func _detach() -> void:
	if is_instance_valid(_target) and _frame!=null and _target.material==_frame:
		_target.material=_previous
	_previous=null

func _exit_tree() -> void:
	_detach()
