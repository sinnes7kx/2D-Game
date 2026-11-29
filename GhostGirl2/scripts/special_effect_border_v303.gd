extends Control
## Palette-driven glitter, drawn over the panel, not its contents.
## Stable particle locations; no frame-by-frame random numbers or flashing.
const ROLL = preload("res://scripts/special_effect_roll_v303.gd")
var _colors: Array[Color] = []
var _prismatic: bool = false
var _special: bool = false
var _draw_elapsed: float = 0.0
var _phase: float = 0.0
var _seed_phase: float = 0.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	focus_mode=Control.FOCUS_NONE
	z_index=12
	visibility_changed.connect(_refresh_visibility)
	hide()
	set_process(false)

func bind(item: Variant,active: bool) -> void:
	if not active or item==null or item.get_slot()=="none":
		hide()
		set_process(false)
		return
	var colors: Array[Color] = item.glow_gradient_colors()
	if colors.size()!=6:
		hide()
		set_process(false)
		return
	_colors=colors
	_prismatic=item.is_prismatic()
	_special=item.has_special_effect() or item.rainbow_skin
	_seed_phase=float(ROLL.ticket(item.drop_effect_identity(),"border-phase")%1000)/1000.0*TAU
	show()
	_refresh_visibility()
	queue_redraw()

func _refresh_visibility() -> void:
	set_process(is_visible_in_tree() and _colors.size()==6)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_phase=fposmod(_phase+delta,TAU*120.0)
	_draw_elapsed+=delta
	if _draw_elapsed>=1.0/30.0:
		_draw_elapsed=0.0
		queue_redraw()

func _point(u: float,inset: float) -> Vector2:
	var w: float = maxf(0.0,size.x-2.0*inset)
	var h: float = maxf(0.0,size.y-2.0*inset)
	var d: float = fposmod(u,1.0)*2.0*(w+h)
	if d<w:
		return Vector2(inset+d,inset)
	d-=w
	if d<h:
		return Vector2(inset+w,inset+d)
	d-=h
	if d<w:
		return Vector2(inset+w-d,inset+h)
	return Vector2(inset,inset+h-(d-w))

func _ink(u: float) -> Color:
	var x: float = fposmod(u,1.0)*6.0
	var i: int = mini(5,floori(x))
	return _colors[i].lerp(_colors[(i+1)%6],x-float(i))

func _draw() -> void:
	if _colors.size()!=6 or size.x<10.0 or size.y<10.0:
		return
	var pulse: float = 0.72+0.20*sin(_phase*TAU/2.8+_seed_phase)
	var power: float = 0.75 if _prismatic else (0.53 if _special else 0.24)
	# Thin colored edge plus very fine, softly breathing flecks.
	for i in range(72):
		var u: float = float(i)/72.0
		var ink: Color = _ink(u)
		var a: Vector2 = _point(u,1.0)
		var b: Vector2 = _point(float(i+1)/72.0,1.0)
		# Do not draw diagonally through a corner; use independent dots there.
		if absf(a.x-b.x)<0.01 or absf(a.y-b.y)<0.01:
			draw_line(a,b,Color(ink.r,ink.g,ink.b,0.15*pulse*power),3.0,true)
			draw_line(a,b,Color(ink.r,ink.g,ink.b,0.66*pulse*(0.55+power*0.45)),1.0,true)
	var count: int = clampi(roundi((size.x+size.y)*0.16),42,145)
	for i in range(count):
		var u: float = fposmod(float(i)*0.61803398875+_seed_phase*0.07,1.0)
		var flicker: float = pow(0.5+0.5*sin(_phase*(0.62+float(i%7)*0.075)+float(i)*2.399963),3.0)
		var inset: float = 1.2+float(i%5)*0.53
		var at: Vector2 = _point(u,inset)
		var ink: Color = _ink(u).lerp(Color.WHITE,0.08+0.23*flicker)
		var alpha: float = minf(0.96,(0.09+0.65*flicker)*pulse*power)
		ink.a=alpha
		draw_circle(at,0.48+0.42*flicker,ink)
		if i%19==0:
			ink.a*=0.30
			draw_circle(at,2.1,ink)
