extends Node2D
## Editor-run mechanical lab (F6), not a new game dungeon or finished artwork.
const HEIGHT=preload("res://scripts/world/height_traversal.gd")
const WEST: Rect2=Rect2(160,330,160,100)
const EAST: Rect2=Rect2(580,330,160,100)
const BRIDGE: Rect2=Rect2(320,330,260,100)
var actor: CharacterBody2D
var deck: Polygon2D
var caption: Label

func _ready() -> void:
	# Common outer walls. Upper walkway cannot walk into the lower room;
	# lower route remains open directly beneath its deck.
	_wall(Rect2(36,70,12,570),HEIGHT.LOW_WALL)
	_wall(Rect2(852,70,12,570),HEIGHT.LOW_WALL)
	_wall(Rect2(36,58,828,12),HEIGHT.LOW_WALL)
	_wall(Rect2(36,640,828,12),HEIGHT.LOW_WALL)
	for lane in [WEST,EAST]:
		_wall(Rect2(lane.position.x,lane.position.y-10,lane.size.x,10),HEIGHT.LOW_WALL|HEIGHT.HIGH_WALL)
		_wall(Rect2(lane.position.x,lane.end.y,lane.size.x,10),HEIGHT.LOW_WALL|HEIGHT.HIGH_WALL)
	_wall(Rect2(320,320,260,10),HEIGHT.HIGH_WALL)
	_wall(Rect2(320,430,260,10),HEIGHT.HIGH_WALL)
	_wall(Rect2(160,330,10,100),HEIGHT.HIGH_WALL)
	_wall(Rect2(730,330,10,100),HEIGHT.HIGH_WALL)
	# On the lower stratum these endcaps prevent entry onto the bridge from
	# a stair without passing its transition midpoint.
	_wall(Rect2(310,330,10,100),HEIGHT.LOW_WALL)
	_wall(Rect2(580,330,10,100),HEIGHT.LOW_WALL)
	deck=_quad(BRIDGE,Color("897b96"),8)
	_quad(Rect2(320,330,260,7),Color("c4b1a2"),8)
	_quad(Rect2(320,423,260,7),Color("c4b1a2"),8)
	actor=CharacterBody2D.new()
	actor.position=Vector2(108,380)
	actor.collision_layer=0
	actor.collision_mask=0
	actor.z_index=4
	var collider:=CollisionShape2D.new()
	var shape:=CircleShape2D.new()
	shape.radius=12.0
	collider.shape=shape
	actor.add_child(collider)
	var marker:=Polygon2D.new()
	marker.polygon=PackedVector2Array([Vector2(0,-15),Vector2(12,0),Vector2(0,15),Vector2(-12,0)])
	marker.color=Color("f3ded4")
	actor.add_child(marker)
	add_child(actor)
	HEIGHT.apply_level(actor,0)
	caption=Label.new()
	caption.position=Vector2(55,14)
	caption.z_index=30
	caption.add_theme_font_size_override("font_size",18)
	add_child(caption)
	_update_label()

func _quad(rect: Rect2,ink: Color,depth: int) -> Polygon2D:
	var p:=Polygon2D.new()
	p.polygon=PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
	p.color=ink
	p.z_index=depth
	add_child(p)
	return p

func _wall(rect: Rect2,layer: int) -> void:
	var body:=StaticBody2D.new()
	body.position=rect.get_center()
	body.collision_layer=layer
	body.collision_mask=0
	var shape:=RectangleShape2D.new()
	shape.size=rect.size
	var c:=CollisionShape2D.new()
	c.shape=shape
	body.add_child(c)
	add_child(body)
	_quad(rect,Color("403849"),9 if (layer&HEIGHT.HIGH_WALL)!=0 else 1)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(actor):
		return
	var before: Vector2=actor.position
	actor.velocity=Input.get_vector("ui_left","ui_right","ui_up","ui_down")*190.0
	actor.move_and_slide()
	var old: int=HEIGHT.level_of(actor)
	var next: int=HEIGHT.level_after_step(old,before,actor.position,WEST,Vector2.RIGHT)
	if next==old:
		next=HEIGHT.level_after_step(old,before,actor.position,EAST,Vector2.LEFT)
	if next!=old:
		HEIGHT.apply_level(actor,next)
		_update_label()
	# Keep the avatar readable under the bridge without putting it on top.
	deck.color=Color(0.54,0.48,0.59,0.50 if next==0 and BRIDGE.has_point(actor.position) else 1.0)

func _update_label() -> void:
	caption.text="Traversal lab  |  Arrow keys  |  "+("UPPER BRIDGE" if HEIGHT.level_of(actor)==1 else "LOWER CHAMBER")

func _draw() -> void:
	draw_rect(Rect2(0,0,900,700),Color("191720"))
	draw_rect(Rect2(48,70,804,570),Color("514956"))
	draw_rect(Rect2(415,70,70,570),Color("64777b"))
	draw_line(Vector2(450,95),Vector2(450,615),Color("a9b5b1"),2.0)
	for lane in [WEST,EAST]:
		draw_rect(lane,Color("756576"))
		for i in range(1,8):
			var x: float=lane.position.x+i*20.0
			draw_line(Vector2(x,lane.position.y),Vector2(x,lane.end.y),Color("b8a49d"),2.0)
