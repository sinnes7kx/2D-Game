@tool
extends Node2D
const BOSS = preload("res://scripts/arena_boss_v279.gd")
@export_enum("iron","bell","astral","gravebound") var boss_id: String = "iron"
@export var four_vows: bool=false
var controller: Node
var displayed_mastery: int = -1

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		add_to_group("arena_challenge_v279")
		controller=get_node_or_null("../../ArenaController")

func prompt_text() -> String:
	if not is_instance_valid(controller):
		return ""
	return str(controller.call("gauntlet_prompt")) if four_vows else str(controller.call("prompt",boss_id))

func interact() -> String:
	if not is_instance_valid(controller):
		return ""
	return str(controller.call("interact_gauntlet")) if four_vows else str(controller.call("interact_boss",boss_id,Input.is_physical_key_pressed(KEY_SHIFT)))

func _process(_delta: float) -> void:
	if four_vows or Engine.is_editor_hint() or not is_instance_valid(controller):
		return
	var level: int = int(controller.call("mastery",boss_id))
	if level!=displayed_mastery:
		displayed_mastery=level
		queue_redraw()

func _draw() -> void:
	if four_vows:
		_draw_four_vows()
		return
	var ink: Color = BOSS.DATA[boss_id]["color"]
	_draw_contact_shadow()
	draw_colored_polygon(PackedVector2Array([Vector2(-42,10),Vector2(-31,-39),Vector2(0,-62),Vector2(31,-39),Vector2(42,10)]),Color("37303c"))
	draw_polyline(PackedVector2Array([Vector2(-42,10),Vector2(-31,-39),Vector2(0,-62),Vector2(31,-39),Vector2(42,10),Vector2(-42,10)]),ink,2.0,true)
	draw_texture_rect(BOSS.ART[boss_id],Rect2(-22,-55,44,48),false,Color.WHITE)
	if boss_id=="gravebound":
		draw_set_transform(Vector2(10,-26),0.32)
		draw_texture_rect(BOSS.EXECUTIONER_CLEAVER,Rect2(-4,-23,11,26),false,Color.WHITE)
		draw_set_transform(Vector2.ZERO)
	for i in range(maxi(0,displayed_mastery)):
		var p: Vector2 = Vector2(float(i-1)*15.0,-73.0)
		var medal: Color = Color("a99bad") if i==0 else (Color("e9bd7d") if i==1 else Color("f6e5f8"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-6),p+Vector2(5,0),p+Vector2(0,6),p+Vector2(-5,0)]),medal)
	var font: Font = ThemeDB.fallback_font
	var text: String = str(BOSS.DATA[boss_id]["title"])
	draw_string(font,Vector2(-font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x*0.5,31),text,HORIZONTAL_ALIGNMENT_LEFT,-1,13,ink)

func _draw_contact_shadow() -> void:
	draw_set_transform(Vector2(0,7),0.0,Vector2(1.0,0.28))
	draw_circle(Vector2.ZERO,49.0,Color(0.04,0.03,0.06,0.45))
	draw_set_transform(Vector2.ZERO)

# An editor-visible plaque assembled from the four existing boss emblems.
# No new boss or painted asset is implied.
func _draw_four_vows() -> void:
	_draw_contact_shadow()
	var ink: Color=Color("c5aecf")
	var outline: PackedVector2Array=PackedVector2Array([Vector2(-54,10),Vector2(-43,-45),Vector2(0,-68),Vector2(43,-45),Vector2(54,10),Vector2(-54,10)])
	draw_colored_polygon(outline,Color("29252f"))
	draw_polyline(outline,ink,2.0,true)
	var ids: Array[String]=["iron","bell","astral","gravebound"]
	for i in range(ids.size()):
		var p: Vector2=Vector2(-29+float(i%2)*30,-54+float(floori(float(i)*0.5))*24)
		draw_texture_rect(BOSS.ART[ids[i]],Rect2(p,Vector2(28,29)),false,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(-53,30),"THE FOUR VOWS",HORIZONTAL_ALIGNMENT_CENTER,106.0,13,ink)
