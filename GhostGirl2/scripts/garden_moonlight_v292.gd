extends Node2D
## Local, editable garden lighting landmarks. No new screen pass or physics.
const SETTINGS = preload("res://scripts/atmosphere_settings_v278.gd")
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const SOFT = preload("res://scripts/atmosphere_textures_v278.gd")
var landmarks: Node2D
var actor: Node2D
var room_key: String = ""
const WEATHER=preload("res://scripts/world/textured_weather_v311.gd")
var mote_batch: MultiMeshInstance2D
var petal_batch: MultiMeshInstance2D
var ripple_batch: MultiMeshInstance2D
var pools: Array[Dictionary]=[]
var last_origins: Array[Vector2]=[]
var last_budget: int=-1
var pending: float = 0.0
var revision: int = -1
var perf_revision: int = -1

static func particle_budget() -> int:
	if SETTINGS.strength()<=0.0:
		return 0
	match PERF.profile:
		PERF.Profile.HIGH: return 36
		PERF.Profile.LOW: return 10
		_: return 22

func _ready() -> void:
	z_as_relative=false
	z_index=2
	if not is_instance_valid(landmarks):
		set_process(false)
		return
	var bounds: Rect2=Rect2(Vector2.ZERO,Vector2.ONE)
	var water_points: Array[Vector2]=[]
	for child in landmarks.get_children():
		var marker: Marker2D=child as Marker2D
		if marker==null:
			continue
		var point: Vector2=to_local(marker.global_position)
		bounds=bounds.expand(point)
		var label: String=str(marker.name)
		if label.begins_with("MoonPool"):
			_add_pool(point,Vector2(320,210) if room_key=="glasshouse" else Vector2(260,175),Color(0.75,0.82,1.0,0.095),0.0)
			# The v309 local shader provides the moving moonbeam. Keep these
			# existing broad pools as inexpensive static textured sprites.
		elif label.begins_with("WarmPool"):
			_add_pool(point,Vector2(280,155),Color(1.0,0.72,0.43,0.09),0.0)
		elif label.begins_with("Water"):
			water_points.append(point)
	bounds=bounds.grow(180.0)
	mote_batch=WEATHER.make_batch(self,2,36,bounds)
	petal_batch=WEATHER.make_batch(self,3,9,bounds)
	ripple_batch=WEATHER.make_batch(self,1,maxi(1,water_points.size()*3),bounds)
	for i in range(water_points.size()):
		for j in range(3):
			WEATHER.seed_instance(ripple_batch,i*3+j,water_points[i],Color(float(j)/3.0,0.5,1.0,0.5))
	ripple_batch.multimesh.visible_instance_count=water_points.size()*3
	_sync()

func _add_pool(at: Vector2,extent: Vector2,ink: Color,angle: float) -> void:
	var sprite: Sprite2D=Sprite2D.new()
	sprite.texture=SOFT.shadow()
	sprite.position=at
	sprite.scale=extent/sprite.texture.get_size()
	sprite.rotation=angle
	var mat: CanvasItemMaterial=CanvasItemMaterial.new()
	mat.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
	sprite.material=mat
	add_child(sprite)
	pools.append({"sprite":sprite,"ink":ink})

func _visible_at(point: Vector2) -> bool:
	if not is_instance_valid(actor):
		return false
	var camera: Camera2D=actor.get_node_or_null("Camera2D") as Camera2D
	var focus: Vector2=camera.get_screen_center_position() if camera!=null else actor.global_position
	var half: Vector2=get_viewport_rect().size*0.5
	if camera!=null:
		half/=camera.zoom
	var d: Vector2=(point-focus).abs()
	return d.x<half.x+340.0 and d.y<half.y+340.0

func _sync() -> void:
	revision=SETTINGS.revision
	perf_revision=PERF.revision
	var strength: float=SETTINGS.strength()
	var budget: int=particle_budget()
	for entry in pools:
		var sprite: Sprite2D=entry["sprite"]
		var ink: Color=entry["ink"]
		sprite.modulate=Color(ink.r,ink.g,ink.b,ink.a*strength)
		sprite.visible=strength>0.0
	var origins: Array[Vector2]=[]
	for child in landmarks.get_children():
		if child is Marker2D and (str(child.name).begins_with("Bloom") or str(child.name).begins_with("Dust")) and _visible_at(child.global_position):
			origins.append(to_local(child.global_position))
	if origins!=last_origins or budget!=last_budget:
		last_origins=origins.duplicate()
		last_budget=budget
		var motes: int=0
		var petals: int=0
		if not origins.is_empty():
			for i in range(budget):
				var at: Vector2=origins[i%origins.size()]+Vector2(cos(float(i)*2.399963)*float(i%7)*10.0,0)
				var seed: Color=Color(fposmod(float(i)*0.618,1.0),float(i%5)/4.0,float(i%7)/6.0,float(i%3)/2.0)
				if i%4==0 and room_key!="candle_reliquary":
					WEATHER.seed_instance(petal_batch,petals,at,seed)
					petals+=1
				else:
					WEATHER.seed_instance(mote_batch,motes,at,seed)
					motes+=1
		WEATHER.show_count(mote_batch,motes)
		WEATHER.show_count(petal_batch,petals)
	for batch in [mote_batch,petal_batch,ripple_batch]:
		var mat: ShaderMaterial=batch.material as ShaderMaterial
		mat.set_shader_parameter("strength",strength*0.6)
		mat.set_shader_parameter("ink",Color("ecd0a0") if batch==mote_batch else (Color("e7a9c5") if batch==petal_batch else Color("c2d7f0")))
	ripple_batch.visible=strength>0.0 and ripple_batch.multimesh.visible_instance_count>0

func _process(delta: float) -> void:
	pending+=delta
	if revision!=SETTINGS.revision or perf_revision!=PERF.revision or pending>=0.2:
		pending=0.0
		_sync()
