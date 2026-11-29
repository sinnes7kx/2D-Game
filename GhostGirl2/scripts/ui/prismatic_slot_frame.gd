extends RefCounted
## Small mouse-transparent shader overlays. Only update geometry and palette
## on inventory changes; the renderer animates TIME without CPU redraw loops.
const SHADER=preload("res://assets/effects/prismatic_slot.gdshader")

static func bind(parent: Control,key: String,bounds: Rect2,item: Variant) -> bool:
	var frame: ColorRect=parent.get_node_or_null(key) as ColorRect
	if item==null or item.visual_border_tier()!=2:
		if is_instance_valid(frame):
			frame.hide()
		return false
	var colors: Array[Color]=item.glow_gradient_colors()
	if colors.size()!=6:
		if is_instance_valid(frame):
			frame.hide()
		return false
	if not is_instance_valid(frame):
		frame=ColorRect.new()
		frame.name=key
		frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
		frame.z_index=1
		var shader_mat: ShaderMaterial=ShaderMaterial.new()
		shader_mat.shader=SHADER
		frame.material=shader_mat
		parent.add_child(frame)
	frame.position=bounds.position
	frame.size=bounds.size
	var mat: ShaderMaterial=frame.material as ShaderMaterial
	mat.set_shader_parameter("slot_size",bounds.size)
	var key_now: String=str(colors)+":"+str(item.item_seed)
	if str(frame.get_meta("palette_key",""))!=key_now:
		frame.set_meta("palette_key",key_now)
		for i in range(6):
			mat.set_shader_parameter("palette_"+str(i),colors[i])
		mat.set_shader_parameter("phase",float(posmod(item.item_seed,1000))/1000.0)
	frame.show()
	return true
