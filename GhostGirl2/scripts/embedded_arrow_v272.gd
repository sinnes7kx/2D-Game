extends Node2D
## Visual remnant only. Room cleanup, bounded lifetime and cap; no collider.
const ENV = preload("res://scripts/archery_environment_v272.gd")
var direction: Vector2 = Vector2.RIGHT
var bolt: bool = false
var burning: bool = false
var tint: Color = Color("e4dce5")
var age: float = 0.0
var surface: WeakRef
var local_anchor: Vector2
var local_axis: Vector2

func bind_surface(value: Object,point: Vector2,heading: Vector2) -> void:
	direction=heading.normalized() if not heading.is_zero_approx() else Vector2.RIGHT
	# Origin is the actual contact point. The tip penetrates slightly;
	# the visible shaft and fletching extend back toward the shooter.
	global_position=point
	global_rotation=direction.angle()
	if value is Node2D:
		surface=weakref(value)
		local_anchor=value.to_local(global_position)
		local_axis=value.to_local(global_position+direction)-local_anchor

func _ready() -> void:
	z_index=12
	add_to_group("embedded_arrow_v272")
	queue_redraw()

func _process(delta: float) -> void:
	age+=delta
	if age>=ENV.EMBED_SECONDS:
		queue_free()
		return
	if surface!=null:
		var attached: Node2D = surface.get_ref() as Node2D
		if not is_instance_valid(attached) or attached.is_queued_for_deletion() or (attached.is_in_group("breakable_cover") and bool(attached.get("broken"))):
			queue_free()
			return
		global_position=attached.to_global(local_anchor)
		var axis: Vector2 = (attached.to_global(local_anchor+local_axis)-global_position).normalized()
		if not direction.is_equal_approx(axis):
			direction=axis
			global_rotation=direction.angle()
			queue_redraw()
	if burning or age>ENV.EMBED_SECONDS-2.0:
		queue_redraw()

static func embedded_geometry(is_bolt: bool) -> Dictionary:
	var length: float=24.0 if is_bolt else 40.0
	return {"tip":Vector2(2.0,0.0),"neck":Vector2(-5.0,0.0),"tail":Vector2(-length,0.0),"feather_root":Vector2(-length+10.0,0.0),"feather_tail":Vector2(-length+1.0,4.0 if is_bolt else 5.0)}

func _draw() -> void:
	var a: float = clampf((ENV.EMBED_SECONDS-age)/2.0,0.0,1.0)
	var geometry: Dictionary=embedded_geometry(bolt)
	var tip: Vector2=geometry["tip"]
	var neck: Vector2=geometry["neck"]
	var tail: Vector2=geometry["tail"]
	var root: Vector2=geometry["feather_root"]
	var feather: Vector2=geometry["feather_tail"]
	var shaft: Color=Color(tint.r,tint.g,tint.b,a)
	draw_line(tail,neck,shaft,2.1,true)
	draw_colored_polygon(PackedVector2Array([tip,neck+Vector2(0,2.8),neck-Vector2(0,2.8)]),shaft.lightened(0.15))
	for side in [-1.0,1.0]:
		draw_colored_polygon(PackedVector2Array([root,Vector2(feather.x,feather.y*side),tail]),shaft.darkened(0.12))
	if burning and age<5.0:
		var f: float = (1.0-age/5.0)*a
		var point: Vector2 = neck
		draw_circle(point,5.0+sin(age*12.0),Color(1.0,0.42,0.13,0.23*f))
		draw_line(point,point+Vector2(sin(age*9.0)*2.0,-7.0),Color(1.0,0.75,0.33,0.85*f),1.6,true)
