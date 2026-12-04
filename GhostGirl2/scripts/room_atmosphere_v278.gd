extends Node2D
## Room-owned presentation. Existing editable lamp/shrine markers are the
## only sources. The nearest bounded pool lights actual world CanvasItems.
const SETTINGS = preload("res://scripts/atmosphere_settings_v278.gd")
const LIVING_LIGHT=preload("res://scripts/world/living_light_v308.gd")
const LANTERN_AIR=preload("res://scripts/world/lantern_air_v309.gd")
var lantern_air: Node2D
const SOUNDSCAPE=preload("res://scripts/world/room_soundscape.gd")
const TEXTURES = preload("res://scripts/atmosphere_textures_v278.gd")
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const MIST = preload("res://assets/effects/world_mist_v278.gdshader")
const WOODLAND_DETAIL = preload("res://assets/effects/woodland_material_detail.gdshader")
const WOODLAND_TEXTURE = preload("res://assets/world/materials/woodland_microrelief.png")
var woodland_material: ShaderMaterial
const CATACOMB_STONE=preload("res://assets/effects/catacomb_stone_material.gdshader")
const STONE_RASTER=preload("res://assets/world/lanternhaven_plaza_stonework.png")
var catacomb_material: ShaderMaterial
const MAX_LIGHTS: int = 8
const WET_ROOMS: Array[String] = ["hollow_veil_moor","weeping_brook","lily_pond","briar_hollow","moonthorn_woods"]
const WARM_ROOMS: Array[String] = ["lanternhaven","candle_reliquary","blackbrick_court","ashglass_vault","ashen_causeway","bellwether_court"]
var room_key: String = ""
var room_root: Node2D
var actor: Node2D
var anchors: Array[Dictionary] = []
var lights: Array[PointLight2D] = []
var halos: Array[Sprite2D] = []
var far_mist: ColorRect
var near_mist: ColorRect
var clock: float = 0.0
var pending: float = 0.0
var revision: int = -1
var perf_revision: int = -1
var initialized: bool = false
const DARKNESS_V365=preload("res://scripts/world/catacomb_darkness_v365.gd")

# Only the foreground veil clears gently around the character. Far fog
# preserves the painted room's depth, and LOW still disables near fog.
static func readability_radius(key: String) -> float:
	match key:
		"colosseum": return 250.0
		"drowned_rose_reliquary": return 250.0
		"lanternhaven": return 180.0
		"westwood_road", "moonthorn_woods": return 210.0
		_: return 170.0

# Moor-specific GPU budget: keep the rain and painted atmosphere while
# avoiding a second full-screen fog pass and numerous overlapping lights.
static func foreground_allowed(key: String,profile_id: int) -> bool:
	return profile_id!=PERF.Profile.LOW and (key!="hollow_veil_moor" or profile_id==PERF.Profile.HIGH)

static func room_light_budget(key: String,profile_id: int,requested: int) -> int:
	if key!="hollow_veil_moor" or profile_id==PERF.Profile.HIGH:
		return requested
	return mini(requested,1 if profile_id==PERF.Profile.LOW else 2)

static func woodland_room(key: String) -> bool:
	return key in ["hollow_veil_moor","moonthorn_woods","briar_hollow"]

# Keep the expensive Moor profile bounded. Canopy contrast is evaluated
# inside the existing backdrop material, not another CanvasItem pass.
static func canopy_strength(key: String,quality: int,amount: float) -> float:
	if not woodland_room(key) or quality==PERF.Profile.LOW:
		return 0.0
	var depth: float=0.58 if key=="moonthorn_woods" else (0.50 if key=="hollow_veil_moor" else 0.42)
	return depth*(1.0 if quality==PERF.Profile.HIGH else 0.75)*clampf(amount,0.0,1.0)

static func detail_strength(key: String,quality: int,amount: float) -> float:
	if not woodland_room(key) or quality==PERF.Profile.LOW:
		return 0.0
	return (0.62 if quality==PERF.Profile.HIGH else 0.46)*clampf(amount,0.0,1.0)

static func profile(key: String) -> Dictionary:
	match key:
		"catacomb_ashen_entry": return {"ink":Color("88818d"),"far":0.028,"near":0.006,"drift":0.8}
		"catacomb_ashen_ossuary": return {"ink":Color("9b8e82"),"far":0.040,"near":0.009,"drift":0.65}
		"catacomb_ashen_cistern": return {"ink":Color("748d98"),"far":0.057,"near":0.012,"drift":1.6}
		"catacomb_ashen_watch": return {"ink":Color("697682"),"far":0.024,"near":0.005,"drift":0.9}
		"catacomb_ashen_sanctum": return {"ink":Color("9a879f"),"far":0.038,"near":0.007,"drift":0.45}
	if key.begins_with("lanternhaven_"):
		return {"ink":Color("a58e93"),"far":0.0,"near":0.0,"drift":0.0}
	if key=="briarbound_sanctuary":
		return {"ink":Color("8f9891"),"far":0.065,"near":0.021,"drift":2.4}
	if key=="silent_sacristy":
		return {"ink":Color("92849d"),"far":0.055,"near":0.018,"drift":1.5}
	if key=="alderfall_brook":
		return {"ink":Color("81979a"),"far":0.067,"near":0.023,"drift":2.5}
	if key=="willowfen_marsh":
		return {"ink":Color("738e91"),"far":0.095,"near":0.035,"drift":3.8}
	if key=="hollow_bell_abbey":
		return {"ink":Color("9b8998"),"far":0.055,"near":0.018,"drift":2.2}
	if key=="starless_orchard":
		return {"ink":Color("81778d"),"far":0.075,"near":0.026,"drift":2.9}
	if key=="drowned_rose_reliquary":
		return {"ink":Color("858ba7"),"far":0.095,"near":0.035,"drift":3.2}
	if key=="hollow_veil_moor":
		return {"ink":Color("69798b"),"far":0.092,"near":0.042,"drift":4.0}
	if key=="moonthorn_woods":
		return {"ink":Color("627b86"),"far":0.092,"near":0.024,"drift":2.5}
	if key=="briar_hollow":
		return {"ink":Color("747786"),"far":0.084,"near":0.023,"drift":2.8}
	if key in WET_ROOMS and key!="moonthorn_woods":
		return {"ink":Color("85899f"),"far":0.115,"near":0.062,"drift":8.0}
	if key=="colosseum":
		return {"ink":Color("8b90ac"),"far":0.046,"near":0.012,"drift":2.4}
	if key=="lanternhaven":
		return {"ink":Color("a58e93"),"far":0.052,"near":0.014,"drift":1.9}
	if key in ["westwood_road","moonthorn_woods"]:
		return {"ink":Color("8393a8"),"far":0.098,"near":0.028,"drift":4.3}
	if key=="ebon_aqueduct":
		return {"ink":Color("778c9c"),"far":0.09,"near":0.032,"drift":3.0}
	if key=="ironroot_catacombs":
		return {"ink":Color("938292"),"far":0.065,"near":0.018,"drift":2.1}
	if key=="sable_archive":
		return {"ink":Color("a18b90"),"far":0.048,"near":0.012,"drift":1.8}
	if key=="vow_cistern":
		return {"ink":Color("728894"),"far":0.095,"near":0.028,"drift":2.8}
	if key=="candle_reliquary":
		return {"ink":Color("9b8995"),"far":0.040,"near":0.015,"drift":2.0}
	if key in WARM_ROOMS:
		return {"ink":Color("a68b8d"),"far":0.066,"near":0.029,"drift":3.0}
	if key in ["garden","garden_bridge","garden_arbor","glasshouse"]:
		return {"ink":Color("a7a5bc"),"far":0.055,"near":0.021,"drift":3.0}
	if key=="veiled_rose_gardens":
		return {"ink":Color("a499aa"),"far":0.040,"near":0.012,"drift":1.8}
	if key=="silverglass_conservatory":
		return {"ink":Color("87aaa9"),"far":0.072,"near":0.023,"drift":2.5}
	if key=="thornwake_cemetery":
		return {"ink":Color("8a8097"),"far":0.085,"near":0.028,"drift":2.8}
	if key=="moonlace_terrace":
		return {"ink":Color("9d92b7"),"far":0.060,"near":0.016,"drift":2.0}
	if key=="observatory":
		return {"ink":Color("7e83b5"),"far":0.082,"near":0.034,"drift":2.5}
	return {"ink":Color("85809c"),"far":0.085,"near":0.036,"drift":4.5}

static func catacomb_texture_strength(key: String,quality: int,amount: float) -> float:
	if not DARKNESS_V365.is_catacomb(key) or quality==PERF.Profile.LOW:
		return 0.0
	var weight: float=0.76 if key=="catacomb_ashen_watch" else (0.50 if key=="catacomb_ashen_cistern" else 0.65)
	return weight*(1.0 if quality==PERF.Profile.HIGH else 0.72)*clampf(amount,0.0,1.0)

func setup(root: Node2D, player: Node2D, key: String) -> void:
	room_root=root
	actor=player
	room_key=key

func _ready() -> void:
	if not is_instance_valid(room_root):
		set_process(false)
		return
	SETTINGS.ensure_loaded()
	_collect_anchors()
	if DARKNESS_V365.is_catacomb(room_key):
		var dark: Node2D=DARKNESS_V365.new()
		dark.name="CatacombDarknessV365"
		dark.room_root=room_root
		dark.light_anchors=anchors
		add_child(dark)
	elif room_key == "opening_crypt":
		DARKNESS_V365.install_wall_occluders(self, room_root.get_node_or_null("Collisions"))
		var gate := room_root.get_node_or_null("Gameplay/CatacombDevicesV353/SluiceGate")
		if gate != null:
			gate.call("enable_catacomb_shadow_v366")
	elif room_key == "westwood_road":
		_install_trunk_occluders()
	var bounds: Rect2 = _room_bounds()
	var painted: Sprite2D=room_root.get_node_or_null("PaintedRoom") as Sprite2D
	if woodland_room(room_key) and is_instance_valid(painted) and painted.material==null:
		woodland_material=ShaderMaterial.new()
		woodland_material.shader=WOODLAND_DETAIL
		woodland_material.set_shader_parameter("microrelief",WOODLAND_TEXTURE)
		painted.material=woodland_material
	if DARKNESS_V365.is_catacomb(room_key) and is_instance_valid(painted) and painted.material==null:
		catacomb_material=ShaderMaterial.new()
		catacomb_material.shader=CATACOMB_STONE
		catacomb_material.set_shader_parameter("stone_raster",STONE_RASTER)
		catacomb_material.set_shader_parameter("material_scale",240.0 if room_key=="catacomb_ashen_sanctum" else (155.0 if room_key=="catacomb_ashen_ossuary" else 190.0))
		painted.material=catacomb_material
	far_mist=_make_mist(bounds,-43,0.0,0.84)
	near_mist=_make_mist(bounds,38,4.0,0.56)
	var emissive: CanvasItemMaterial = CanvasItemMaterial.new()
	emissive.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	emissive.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for i in range(MAX_LIGHTS):
		var lamp: PointLight2D = PointLight2D.new()
		lamp.name="NearbyLight%02d"%i
		lamp.texture=TEXTURES.light()
		lamp.blend_mode=Light2D.BLEND_MODE_ADD
		lamp.range_z_min=-50
		lamp.range_z_max=35
		lamp.range_layer_min=0
		lamp.range_layer_max=0
		lamp.enabled=false
		add_child(lamp)
		lights.append(lamp)
		var halo: Sprite2D = Sprite2D.new()
		halo.name="LanternHalo%02d"%i
		halo.texture=TEXTURES.shadow()
		halo.material=emissive
		halo.z_as_relative=false
		halo.z_index=36
		halo.visible=false
		add_child(halo)
		halos.append(halo)
	var living: Node2D=LIVING_LIGHT.new()
	living.name="LivingLightV308"
	living.set("actor",actor)
	living.set("room_key",room_key)
	add_child(living)
	lantern_air=LANTERN_AIR.new()
	lantern_air.name="LanternAirV309"
	add_child(lantern_air)
	initialized=true
	_refresh()
	var soundscape: Node=SOUNDSCAPE.new()
	soundscape.name="RoomSoundscape"
	soundscape.call("setup",room_key,room_root,actor)
	add_child(soundscape)
	if room_key=="lanternhaven":
		var details: Node2D = preload("res://scripts/lanternhaven_atmosphere_v290.gd").new()
		details.name="LanternhavenLivingAirV290"
		details.set("ambience",self)
		add_child(details)
		var cozy: Node2D = preload("res://scripts/lanternhaven_cozy_v291.gd").new()
		cozy.name="LanternhavenCozyV291"
		cozy.set("ambience",self)
		add_child(cozy)
	var markers: Node2D = room_root.get_node_or_null("AtmosphereV292") as Node2D
	if markers!=null:
		var garden: Node2D = preload("res://scripts/garden_moonlight_v292.gd").new()
		garden.name="GardenMoonlightV292"
		garden.set("landmarks",markers)
		garden.set("actor",actor)
		garden.set("room_key",room_key)
		add_child(garden)

func _install_trunk_occluders() -> void:
	var shape := OccluderPolygon2D.new()
	var outline := PackedVector2Array()
	for i in range(10):
		outline.append(Vector2.from_angle(TAU * float(i) / 10.0) * Vector2(18, 12))
	shape.polygon = outline
	for trunk in get_tree().get_nodes_in_group("westwood_shadow_trunk"):
		if not room_root.is_ancestor_of(trunk):
			continue
		var occluder := LightOccluder2D.new()
		occluder.occluder = shape
		trunk.add_child(occluder)

func _room_bounds() -> Rect2:
	var painted: Sprite2D = room_root.get_node_or_null("PaintedRoom") as Sprite2D
	var bounds: Rect2 = Rect2(Vector2.ZERO,Vector2(2389,1792))
	if painted!=null and painted.texture!=null:
		var r: Rect2 = painted.get_rect()
		bounds=Rect2(to_local(painted.to_global(r.position)),r.size*painted.global_scale.abs())
	var wing: Node = room_root.get_node_or_null("ArmoryWingV172")
	if wing!=null:
		bounds.size.x=maxf(bounds.size.x,float(wing.get("room_right_edge"))-bounds.position.x)
	return bounds

func _make_mist(bounds: Rect2, depth: int, phase: float, spatial: float) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rect.z_as_relative=false
	rect.z_index=depth
	rect.position=bounds.position
	rect.size=bounds.size
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader=MIST
	mat.set_shader_parameter("layer_phase",phase)
	mat.set_shader_parameter("spatial_scale",spatial)
	rect.material=mat
	add_child(rect)
	return rect

func _collect_anchors() -> void:
	anchors.clear()
	for node in room_root.find_children("*","Node2D",true,false):
		var source: Node2D = node as Node2D
		if source is Marker2D and source.get_parent().name in ["AtmosphereV292","AtmosphereAnchors"] and (str(source.name).begins_with("MoonPool") or str(source.name).begins_with("WarmPool")):
			var warm: bool = str(source.name).begins_with("WarmPool")
			anchors.append({"source":source,"offset":Vector2.ZERO,"color":Color("ffc88e") if warm else Color("b8c5ff"),"diameter":380.0 if warm else 440.0,"energy":0.18 if warm else 0.24,"phase":float(anchors.size())*1.713})
			continue
		var script: Script = source.get_script() as Script
		if script==null:
			continue
		var path: String = script.resource_path.get_file()
		var offset: Vector2 = Vector2.ZERO
		var tint: Color = Color("ffc589")
		var diameter: float = 320.0
		var energy: float = 0.35
		match path:
			"hearth_light_v242.gd":
				if DARKNESS_V365.is_catacomb(room_key) and str(source.name).contains("FireV365"):
					var world: Node=actor.get("world") as Node if is_instance_valid(actor) else null
					var inv: Node=world.get_node_or_null("Inventory") if is_instance_valid(world) else null
					var seed_id: int=int(source.get("light_seed"))
					source.call("configure_dungeon_fire",inv,"dungeon_fire:"+room_key+":"+str(source.name),seed_id%4==0 and not str(source.name).begins_with("Gallery"),seed_id%4==3)
				var hearth: bool = str(source.get("kind"))=="hearth"
				offset=Vector2(0,-32) if hearth else Vector2.ZERO
				diameter=610.0 if hearth else 350.0
				energy=0.46 if hearth else 0.36
				if room_key=="lanternhaven":
					tint=Color("ffb77a") if hearth else Color("ffd5a1")
					diameter=720.0 if hearth else 405.0
					energy=0.61 if hearth else 0.45
			"moor_lantern.gd":
				offset=Vector2(19,-47)
				tint=source.get("lamp_color")
				diameter=310.0
				energy=0.38*float(source.get("glow_strength"))
			"lantern_shrine.gd":
				offset=Vector2(0,-33)
				diameter=290.0
				energy=0.34
			_:
				continue # Existing flame PointLight2D nodes are not duplicated.
		if DARKNESS_V365.is_catacomb(room_key):
			diameter=520.0 if path=="hearth_light_v242.gd" else clampf(diameter,290.0,430.0)
			energy=0.94 if path=="hearth_light_v242.gd" else 0.78
		anchors.append({"source":source,"offset":offset,"color":tint,"diameter":diameter,"energy":energy,"phase":float(anchors.size())*1.713})

func _process(delta: float) -> void:
	if not initialized:
		return
	clock+=delta
	# Update only two uniforms on the existing near-fog material; do not
	# redraw or reselect lights every render frame.
	_update_readability()
	pending+=delta
	var hz: float = PERF.ambient_hz()
	if revision!=SETTINGS.revision or perf_revision!=PERF.revision or PERF.due(pending,hz):
		pending=PERF.remainder(pending,hz)
		_refresh()

func _update_readability() -> void:
	if not is_instance_valid(near_mist) or not near_mist.visible:
		return
	var mat: ShaderMaterial=near_mist.material as ShaderMaterial
	var active: bool=is_instance_valid(actor)
	mat.set_shader_parameter("clear_strength",0.72 if active else 0.0)
	if active:
		mat.set_shader_parameter("clear_center",actor.global_position)
		mat.set_shader_parameter("clear_radius",readability_radius(room_key))

func _refresh() -> void:
	var changed: bool = revision!=SETTINGS.revision or perf_revision!=PERF.revision
	revision=SETTINGS.revision
	perf_revision=PERF.revision
	var strength: float = SETTINGS.strength()
	if changed:
		var p: Dictionary = profile(room_key)
		if woodland_material!=null:
			woodland_material.set_shader_parameter("detail_strength",detail_strength(room_key,PERF.profile,strength))
			woodland_material.set_shader_parameter("woodland_grade",strength)
			woodland_material.set_shader_parameter("canopy_strength",canopy_strength(room_key,PERF.profile,strength))
		if catacomb_material!=null:
			catacomb_material.set_shader_parameter("detail_strength",catacomb_texture_strength(room_key,PERF.profile,strength))
		far_mist.visible=strength>0.0 and float(p["far"])>0.0
		near_mist.visible=SETTINGS.foreground_fog() and foreground_allowed(room_key,PERF.profile) and float(p["near"])>0.0
		_update_readability()
		for rect in [far_mist,near_mist]:
			var mat: ShaderMaterial = rect.material as ShaderMaterial
			mat.set_shader_parameter("economical",room_key=="hollow_veil_moor" and PERF.profile!=PERF.Profile.HIGH)
			mat.set_shader_parameter("fog_ink",p["ink"])
			mat.set_shader_parameter("density",float(p["far"] if rect==far_mist else p["near"])*strength)
			mat.set_shader_parameter("drift",float(p["drift"])*(1.0 if rect==far_mist else 1.65))
	var budget: int = room_light_budget(room_key,PERF.profile,SETTINGS.light_budget())
	var illumination_strength: float=strength
	if DARKNESS_V365.is_catacomb(room_key):
		budget=maxi(budget,3)
		illumination_strength=1.0
	var candidates: Array[Dictionary] = []
	if budget>0 and is_instance_valid(actor):
		var camera: Camera2D = actor.get_node_or_null("Camera2D") as Camera2D
		var focus: Vector2 = camera.get_screen_center_position() if camera!=null else actor.global_position
		var half: Vector2 = get_viewport_rect().size*0.5
		if camera!=null:
			half/=camera.zoom
		for anchor in anchors:
			var source: Node2D = anchor["source"]
			if not is_instance_valid(source) or not source.is_visible_in_tree():
				continue
			if source.has_method("is_flame_lit") and not bool(source.call("is_flame_lit")):
				continue
			var at: Vector2 = source.to_global(anchor["offset"])
			var radius: float = float(anchor["diameter"])*0.5
			var relative: Vector2 = (at-focus).abs()
			if relative.x>half.x+radius or relative.y>half.y+radius:
				continue
			var entry: Dictionary = anchor.duplicate()
			entry["at"]=at
			entry["distance"]=at.distance_squared_to(focus)
			candidates.append(entry)
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["distance"])<float(b["distance"]))
	if is_instance_valid(lantern_air):
		lantern_air.call("sync_sources",candidates,room_key)
	var painted: Node=room_root.get_node_or_null("PaintedRoom")
	if is_instance_valid(painted) and painted.has_method("set_water_light"):
		if candidates.is_empty() or PERF.profile==PERF.Profile.LOW:
			painted.call("set_water_light",Vector2.ZERO,Color.WHITE,0.0)
		else:
			var nearest: Dictionary=candidates[0]
			painted.call("set_water_light",nearest["at"],nearest["color"],float(nearest["energy"])*strength)
	var shadowed_room := DARKNESS_V365.is_catacomb(room_key) or room_key in ["opening_crypt", "westwood_road"]
	var shadow_budget := SETTINGS.shadow_budget() if shadowed_room else 0
	for i in range(lights.size()):
		var lamp: PointLight2D = lights[i]
		var active: bool = i<budget and i<candidates.size()
		lamp.enabled=active
		SETTINGS.apply_shadow(lamp, active and i < shadow_budget)
		var halo: Sprite2D = halos[i]
		halo.visible=active
		if not active:
			continue
		var entry: Dictionary = candidates[i]
		var flicker: float = 0.94+0.045*sin(clock*2.7+float(entry["phase"]))+0.015*sin(clock*5.2+float(entry["phase"]))
		if entry["source"] is Marker2D:
			flicker=0.98+0.02*sin(clock*0.7+float(entry["phase"]))
		lamp.global_position=entry["at"]
		lamp.texture_scale=float(entry["diameter"])/128.0
		lamp.color=entry["color"]
		lamp.energy=float(entry["energy"])*illumination_strength*flicker*(1.12 if room_key=="lanternhaven" else 1.0)
		# Small emissive bloom at the source, not a full-screen glow pass.
		halo.global_position=entry["at"]
		# In the dungeon the unshaded cosmetic halo is only a flame core;
		# the shadowed PointLight2D supplies the actual pool of light.
		var bloom_scale: float=0.10 if DARKNESS_V365.is_catacomb(room_key) else 0.46
		halo.scale=Vector2.ONE*(float(entry["diameter"])*bloom_scale/64.0)
		var tint: Color = entry["color"]
		halo.modulate=Color(tint.r,tint.g,tint.b,(0.17 if room_key=="lanternhaven" else 0.12)*strength*flicker)
