extends StaticBody2D
## Editor-placed, friendly resident. No save, combat, or inventory ownership.
@export var resident_name: String = ""
@export var occupation: String = ""
@export var remarks: PackedStringArray = PackedStringArray()
@export var idle_seconds: float = 2.0
var next_remark: int = 0

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("town_resident_v317")
	# A restrained, foot-anchored idle breath, not a walk animation.
	var art: Sprite2D = $Art
	var idle: Tween = create_tween().set_loops()
	idle.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	idle.tween_property(art, "scale:y", 1.015, idle_seconds)
	idle.tween_property(art, "scale:y", 1.0, idle_seconds)

func prompt_text() -> String:
	return "E  TALK TO " + resident_name.to_upper() + "  ·  " + occupation.to_upper()

func interact() -> String:
	if remarks.is_empty():
		return ""
	var line: String = remarks[next_remark]
	next_remark = (next_remark + 1) % remarks.size()
	return resident_name + " · " + line
