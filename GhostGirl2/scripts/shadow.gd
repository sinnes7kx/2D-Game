extends Node2D
## Ground contact stays at feet when the character jumps. Shared radial
## texture replaces the old solid ellipse when atmosphere is enabled.
const SETTINGS = preload("res://scripts/atmosphere_settings_v278.gd")
const TEXTURES = preload("res://scripts/atmosphere_textures_v278.gd")
const PERF=preload("res://scripts/performance_profiles_v230.gd")
@export var width: float = 23.0
@export var depth: float = 8.0
var lift: float = 0.0
var previous_revision: int = -1
var actor: Node
var cast_vector: Vector2=Vector2.ZERO
var target_cast: Vector2=Vector2.ZERO
var light_pending: float=0.15

func _ready() -> void:
	actor=get_parent() if get_parent().has_method("snap_render_after_teleport") else null
	SETTINGS.ensure_loaded()
	queue_redraw()

# A ground-plane approximation, not a physical occluder. Keep the existing
# contact shadow and stretch a separate soft lobe away from a nearby lamp.
static func cast_from(at: Vector2,source: Vector2,energy: float,radius: float) -> Vector2:
	var away: Vector2=at-source
	var distance: float=away.length()
	if radius<=0.0 or distance<1.0 or distance>=radius:
		return Vector2.ZERO
	var weight: float=clampf(energy*2.0,0.0,1.0)*(1.0-distance/radius)
	return away.normalized()*38.0*weight

func _sample_lamps() -> void:
	target_cast=Vector2.ZERO
	if not is_instance_valid(actor) or SETTINGS.strength()<=0.0 or PERF.profile==PERF.Profile.LOW:
		return
	var strongest: float=0.0
	for pool in get_tree().get_nodes_in_group("living_light_v308"):
		if not is_instance_valid(pool) or pool.get_viewport()!=get_viewport():
			continue
		var ambience: Node=pool.get_parent()
		for lamp in ambience.get("lights"):
			if not is_instance_valid(lamp) or not lamp.enabled:
				continue
			var cast: Vector2=cast_from(global_position,lamp.global_position,lamp.energy,lamp.texture_scale*64.0)
			if cast.length_squared()>strongest:
				strongest=cast.length_squared()
				target_cast=cast

func _process(delta: float) -> void:
	light_pending+=delta
	if light_pending>=0.12:
		light_pending=0.0
		_sample_lamps()
	var next_cast: Vector2=cast_vector.lerp(target_cast,1.0-exp(-delta*9.0))
	if next_cast.distance_to(cast_vector)>0.015 or (target_cast.is_zero_approx() and not cast_vector.is_zero_approx() and next_cast.length()<0.1):
		cast_vector=Vector2.ZERO if next_cast.length()<0.1 else next_cast
		queue_redraw()
	var next_lift: float = 0.0
	if is_instance_valid(actor) and float(actor.get("jump_time_left"))>0.0:
		var ratio: float = clampf(float(actor.get("jump_time_left"))/maxf(0.001,float(actor.get("jump_duration"))),0.0,1.0)
		next_lift=sin(ratio*PI)
	if absf(next_lift-lift)>0.008 or previous_revision!=SETTINGS.revision:
		lift=next_lift
		previous_revision=SETTINGS.revision
		queue_redraw()

func _draw() -> void:
	var strength: float = SETTINGS.strength()
	if strength<=0.0:
		var vertices := PackedVector2Array()
		for i in range(32):
			var angle := TAU*float(i)/32.0
			vertices.append(Vector2(cos(angle)*width,sin(angle)*depth))
		draw_colored_polygon(vertices,Color(0.04,0.03,0.10,0.34))
		return
	var spread: float = lerpf(1.0,1.40,lift)
	var outer: Vector2 = Vector2(width*1.52,depth*1.70)*spread
	var core: Vector2 = Vector2(width*0.95,depth*0.86)*spread
	var alpha: float = lerpf(0.51,0.16,lift)
	if cast_vector.length()>0.1 and PERF.profile!=PERF.Profile.LOW:
		var extension: float=cast_vector.length()
		var cast_size: Vector2=Vector2(width+extension,depth*1.35)
		draw_set_transform(cast_vector*0.65,cast_vector.angle())
		draw_texture_rect(TEXTURES.shadow(),Rect2(-cast_size,cast_size*2.0),false,Color(0.045,0.032,0.075,alpha*0.34*minf(1.0,extension/12.0)))
		draw_set_transform(Vector2.ZERO)
	draw_texture_rect(TEXTURES.shadow(),Rect2(-outer,outer*2.0),false,Color(0.045,0.032,0.075,alpha*0.72))
	draw_texture_rect(TEXTURES.shadow(),Rect2(-core,core*2.0),false,Color(0.035,0.025,0.055,alpha*0.88))
