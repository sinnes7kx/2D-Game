extends SceneTree
const MARKUP=preload("res://scripts/item_rich_text.gd")
const ELEMENTS=preload("res://scripts/combat/unique_elements.gd")
const AFFLICTIONS=preload("res://scripts/combat/afflictions_v331.gd")

func _initialize() -> void:
	var physical: String=MARKUP.damage_header_v356(30.8,"SWORD",true,{}, {})
	assert(physical.contains("#f3df86") and not physical.contains("[img"))
	for element in [1,2,3]:
		var profile: Dictionary=ELEMENTS.for_element(element)
		var rendered: String=MARKUP.damage_header_v356(30.8,"BOW",true,profile,{})
		assert(rendered.contains("#"+str(profile["ink"])))
		assert(rendered.contains("[img=15x15]"))
		assert(rendered.find("30.8")<rendered.find("[img="))
	for kind in AFFLICTIONS.RULES:
		var profile: Dictionary=AFFLICTIONS.RULES[kind].duplicate()
		profile["kind"]=kind
		var rendered: String=MARKUP.damage_header_v356(30.8,"SWORD",true,{},profile)
		assert(rendered.contains("#"+str(profile["ink"])) and rendered.contains("[img=15x15]"))
	for key in ["fire","cold","light","poison","bleed","shock"]:
		assert(ResourceLoader.exists("res://assets/ui/damage_types_v356/"+key+".svg","Texture2D"))
	print("Damage header presentation checks complete")
	quit()
