extends Node2D
## Room-owned, bounded real 2D light pool. No collision or gameplay changes.
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
const PERF=preload("res://scripts/performance_profiles_v230.gd")
const TEXTURES=preload("res://scripts/atmosphere_textures_v278.gd")
const CHOICES=preload("res://scripts/visual_choices_v216.gd")
const FX_LEVEL=preload("res://scripts/fx_intensity_v1924.gd")
const GROUP: String="living_light_v308"
const DARKNESS_V365=preload("res://scripts/world/catacomb_darkness_v365.gd")
const MAX_EVENTS: int=3
var actor: Node2D
var room_key: String=""
var fill: PointLight2D
var lantern_flame: Sprite2D
var lamps: Array[PointLight2D]=[]
var events: Array[Dictionary]=[]
var clock: float=0.0
var weapon_tint: Color=Color("b8b5ed")
var target_tint: Color=Color("b8b5ed")
var weapon_strength: float=0.0
var target_strength: float=0.0
var equipment_pending: float=0.2

static func event_budget() -> int:
	if SETTINGS.strength()<=0.0:
		return 0
	match PERF.profile:
		PERF.Profile.LOW: return 0
		PERF.Profile.HIGH: return 3
		_: return 2

static func room_event_budget(key: String,quality: int,requested: int) -> int:
	if key=="hollow_veil_moor" and quality!=PERF.Profile.HIGH:
		return mini(requested,1)
	return requested

static func contact_profile(kind: String) -> Dictionary:
	match kind:
		"metal": return {"color":Color("f6d5aa"),"diameter":136.0,"energy":0.29,"life":0.23}
		"poise": return {"color":Color("cfb8f5"),"diameter":150.0,"energy":0.25,"life":0.28}
		"slam": return {"color":Color("e9bc91"),"diameter":180.0,"energy":0.20,"life":0.32}
		"magic": return {"color":Color("c4b8ff"),"diameter":220.0,"energy":0.38,"life":0.38}
		_: return {} # Dust, blood and wood are not luminous.

static func envelope(progress: float) -> float:
	var u: float=clampf(progress,0.0,1.0)
	return smoothstep(0.0,0.14,u)*(1.0-smoothstep(0.18,1.0,u))

static func emit_contact(source: Node,where: Vector2,kind: String,strength: float=1.0) -> void:
	var p: Dictionary=contact_profile(kind)
	if p.is_empty():
		return
	emit_light(source,where,p["color"],float(p["diameter"]),float(p["energy"])*clampf(strength,0.0,1.25),float(p["life"]))

static func emit_light(source: Node,where: Vector2,tint: Color,diameter: float,energy: float,life: float,follow: Node2D=null) -> void:
	if not is_instance_valid(source) or not source.is_inside_tree() or event_budget()==0:
		return
	for node in source.get_tree().get_nodes_in_group(GROUP):
		if not is_instance_valid(node) or node.is_queued_for_deletion() or node.get_viewport()!=source.get_viewport():
			continue
		node.call("request_light",where,tint,diameter,energy,life,follow)
		return

func _ready() -> void:
	add_to_group(GROUP)
	fill=_make_light("MoonlitPresence")
	if DARKNESS_V365.is_catacomb(room_key):
		fill.shadow_enabled=true
		fill.shadow_filter=Light2D.SHADOW_FILTER_PCF5
		lantern_flame=Sprite2D.new()
		lantern_flame.texture=preload("res://assets/effects/v311/spectral_mote.png")
		lantern_flame.scale=Vector2(12,12)/lantern_flame.texture.get_size()
		lantern_flame.modulate=Color("ffdaa1")
		var emissive:=CanvasItemMaterial.new()
		emissive.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
		lantern_flame.material=emissive
		lantern_flame.z_index=12
		add_child(lantern_flame)
	for i in range(MAX_EVENTS):
		lamps.append(_make_light("TransientLight%02d"%i))
		events.append({})
	_update_fill()

func _make_light(label: String) -> PointLight2D:
	var lamp: PointLight2D=PointLight2D.new()
	lamp.name=label
	lamp.texture=TEXTURES.light()
	lamp.blend_mode=Light2D.BLEND_MODE_ADD
	lamp.shadow_enabled=false
	lamp.range_z_min=-50
	lamp.range_z_max=35
	lamp.range_layer_min=0
	lamp.range_layer_max=0
	lamp.enabled=false
	add_child(lamp)
	return lamp

func request_light(where: Vector2,tint: Color,diameter: float,energy: float,life: float,follow: Node2D=null) -> void:
	var budget: int=room_event_budget(room_key,PERF.profile,event_budget())
	if budget==0 or lamps.is_empty() or energy<=0.0 or life<=0.0:
		return
	# Don't evict every nearby spark during rapid multihit combat: merge
	# static lights very close together, keeping the stronger event.
	var selected: int=-1
	var weakest: float=INF
	for i in range(budget):
		var e: Dictionary=events[i]
		if e.is_empty():
			selected=i
			break
		if follow==null and e.get("follow")==null and where.distance_squared_to(e["where"])<32.0*32.0:
			if float(e["energy"])>=energy and float(e["age"])<0.12:
				return
			selected=i
			break
		var remaining: float=float(e["energy"])*(1.0-float(e["age"])/float(e["life"]))
		if remaining<weakest:
			weakest=remaining
			selected=i
	if selected<0:
		return
	if not events[selected].is_empty() and weakest<INF and energy<weakest*0.65:
		return
	events[selected]={"where":where,"color":tint,"diameter":clampf(diameter,48.0,640.0),"energy":clampf(energy,0.0,0.55),"life":clampf(life,0.12,6.0),"age":0.0,"follow":weakref(follow) if is_instance_valid(follow) else null}
	var lamp: PointLight2D=lamps[selected]
	lamp.global_position=where
	lamp.color=tint
	lamp.texture_scale=float(events[selected]["diameter"])/128.0
	lamp.energy=0.0
	lamp.enabled=true

# Use the existing fill, not a second point light for each equipped item.
func _sample_equipment() -> void:
	target_tint=Color("b8b5ed")
	target_strength=0.0
	if not is_instance_valid(actor) or not actor.has_method("snap_render_after_teleport"):
		return
	var world: Node=actor.get("world") as Node
	var inv: Node=world.get("inventory") as Node if is_instance_valid(world) else null
	if inv==null:
		return
	for slot in ["sword","wand"]:
		var item: GhostItemInstance=inv.get_equipped(slot)
		if item==null or item.glow_level_override==0 or (item.weapon_style()=="bow" and CHOICES.bow_mode(item)==0):
			continue
		var amount: float=CHOICES.effect_scale(item)*FX_LEVEL.intensity
		if amount<=target_strength:
			continue
		var palette: Array[Color]=item.glow_gradient_colors()
		if palette.is_empty():
			continue
		target_tint=palette[0].lerp(palette[floori(float(palette.size())*0.5)],0.5)
		target_strength=amount

func _update_fill() -> void:
	if DARKNESS_V365.is_catacomb(room_key):
		var lit: bool=DARKNESS_V365.lantern_enabled and is_instance_valid(actor) and actor.is_visible_in_tree()
		fill.enabled=lit
		if is_instance_valid(lantern_flame):
			lantern_flame.visible=lit
		if lit:
			fill.global_position=actor.global_position+Vector2(0,-8)
			fill.color=Color("ffd6a2")
			var world: Node=actor.get("world") as Node
			var inv: Node=world.get_node_or_null("Inventory") if is_instance_valid(world) else null
			fill.texture_scale=(float(inv.call("lantern_diameter")) if inv!=null else 600.0)/128.0
			fill.energy=1.12+0.035*sin(clock*3.1)+0.018*sin(clock*8.2)
			if is_instance_valid(lantern_flame):
				lantern_flame.global_position=actor.global_position+Vector2(-13,-34)
		return
	var active: bool=SETTINGS.strength()>0.0 and PERF.profile!=PERF.Profile.LOW and is_instance_valid(actor) and actor.is_visible_in_tree()
	fill.enabled=active
	if not active:
		return
	fill.global_position=actor.global_position+Vector2(0,-18)
	fill.color=Color("b8b5ed").lerp(weapon_tint,clampf(weapon_strength*0.9,0.0,0.7))
	fill.texture_scale=225.0/128.0
	fill.energy=(0.095+weapon_strength*0.11)*SETTINGS.strength()*(0.95+0.05*sin(clock*1.1))

func _process(delta: float) -> void:
	clock+=delta
	equipment_pending+=delta
	if equipment_pending>=0.15:
		equipment_pending=0.0
		_sample_equipment()
	var blend: float=1.0-exp(-delta*6.0)
	weapon_tint=weapon_tint.lerp(target_tint,blend)
	weapon_strength=lerpf(weapon_strength,target_strength,blend)
	_update_fill()
	var budget: int=room_event_budget(room_key,PERF.profile,event_budget())
	for i in range(lamps.size()):
		var lamp: PointLight2D=lamps[i]
		var e: Dictionary=events[i]
		if i>=budget or e.is_empty():
			lamp.enabled=false
			events[i]={}
			continue
		e["age"]=float(e["age"])+delta
		if float(e["age"])>=float(e["life"]):
			lamp.enabled=false
			events[i]={}
			continue
		var ref: WeakRef=e.get("follow") as WeakRef
		if ref!=null:
			var target: Node2D=ref.get_ref() as Node2D
			if not is_instance_valid(target) or not target.is_inside_tree() or target.is_queued_for_deletion():
				lamp.enabled=false
				events[i]={}
				continue
			lamp.global_position=target.global_position
		lamp.energy=float(e["energy"])*SETTINGS.strength()*envelope(float(e["age"])/float(e["life"]))
		lamp.enabled=true
