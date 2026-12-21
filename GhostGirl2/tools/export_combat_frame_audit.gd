extends SceneTree
## Export the actual installed body frames, not a reconstruction or concept sheet.
## Run: godot --headless --path GhostGirl2 --script res://tools/export_combat_frame_audit.gd
const PLAYER = preload("res://scenes/player.tscn")
const PLAY = preload("res://scripts/animation/directional_playback.gd")
const ART = preload("res://scripts/ghost_diagonal_art_v247.gd")
const GAIT = preload("res://scripts/animation/grounded_visual_motion.gd")
const CROUCH = preload("res://scripts/animation/crouch_playback.gd")
const FACES: Array[String] = ["front","front_right","right","back_right","back","back_left","left","front_left"]
const STEMS: Dictionary = {
	"bow_heavy":"attack_forge_bow_heavy_",
	"bow_heavy_air":"attack_forge_bow_heavy_air_",
	"axe_heavy":"attack_axe_heavy_",
	"axe_light":"attack_axe_light_",
	"maul_heavy":"attack_maul_heavy_",
	"maul_light":"attack_maul_light_",
	"ashglass_maul_heavy":"attack_ashglass_maul_heavy_",
	"reaper_heavy":"attack_scythe_heavy_",
	"reaper_light":"attack_scythe_light_",
	"seraph_reaper_heavy":"attack_seraph_scythe_heavy_",
	"halberd_heavy":"attack_halberd_heavy_",
	"sword_air_heavy":"attack_sword_modular_heavy_air_",
	"sword_air_light":"attack_sword_modular_light_air_",
	"sword_parry":"sword_modular_idle_",
	"axe_parry":"axe_idle_",
	"maul_parry":"maul_idle_",
	"reaper_parry":"scythe_idle_",
	"bow_parry":"forge_bow_idle_"
}
const OUTPUT: String = "user://combat_frame_audit"
const GAIT_OUTPUT: String = "user://locomotion_frame_audit"
const FEET_HEIGHT: int = 64
const GUIDE_HEIGHT: int = 6
const GAIT_STEMS: Dictionary = {
	"unarmed_walk":"walk_",
	"sword_walk":"sword_modular_walk_",
	"scythe_walk":"scythe_walk_",
	"halberd_walk":"halberd_walk_",
	"dagger_walk":"dagger_walk_",
	"spear_walk":"spear_walk_",
	"dual_dagger_walk":"dual_dagger_walk_",
	"dual_sword_walk":"dual_sword_walk_",
	"thornrose_walk":"thornrose_walk_",
	"moonveil_walk":"moonveil_walk_",
	"wand_walk":"wand_walk_",
	"crossbow_walk":"crossbow_walk_",
	"sneak_walk":"sneak_walk_"
}

func _initialize() -> void:
	call_deferred("_export")

func _cardinal(face: String) -> String:
	if face.begins_with("front"):
		return "front"
	if face.begins_with("back"):
		return "back"
	return face

func _pixels(texture: Texture2D) -> Image:
	if texture == null:
		return null
	var source: Image
	if texture is AtlasTexture:
		var tile: AtlasTexture = texture as AtlasTexture
		if tile.atlas == null:
			return null
		source = tile.atlas.get_image()
		if source == null:
			return null
		if source.is_compressed() and source.decompress() != OK:
			return null
		source = source.get_region(Rect2i(tile.region))
	else:
		source = texture.get_image()
	if source == null or source.is_empty():
		return null
	if source.is_compressed() and source.decompress() != OK:
		return null
	source.convert(Image.FORMAT_RGBA8)
	return source

func _hash(pixels: Image) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(pixels.get_data())
	return context.finish().hex_encode()

func _export() -> void:
	var actor: Node = PLAYER.instantiate()
	actor.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(actor)
	var body: AnimatedSprite2D = actor.get_node("Ghost") as AnimatedSprite2D
	var frames: SpriteFrames = body.sprite_frames
	var gait_mode: bool=OS.get_cmdline_user_args().has("--locomotion")
	var dir: String = ProjectSettings.globalize_path(GAIT_OUTPUT if gait_mode else OUTPUT)
	var stems: Dictionary=GAIT_STEMS if gait_mode else STEMS
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		push_error("Cannot create audit directory")
		quit(1)
		return
	var report: Dictionary = {"face_order":FACES,"families":{}}
	if gait_mode:
		report["scope"]="Installed body textures and provisional support guides, not in-engine foot planting or rendered weapon layers"
		report["feet_band_height"]=FEET_HEIGHT
		report["guide_colors"]={"first":"teal","second":"rose"}
	for family in stems:
		var stem: String = stems[family]
		var records: Array[Dictionary] = []
		var clips: Array[String] = []
		var columns: int = 8
		for face in FACES:
			var cardinal: String = _cardinal(face)
			var clip: String
			if gait_mode:
				# Use the same family/direction selection as gameplay. An
				# unresolved request is reported, not silently replaced.
				if family=="sneak_walk":
					CROUCH.play(body,face,true,84.0)
					clip=str(body.animation)
					CROUCH.leave(body)
				else:
					clip=PLAY.locomotion_clip(stem+cardinal,face,cardinal,family!="unarmed_walk",frames)
			else:
				clip=ART.guard_clip(stem,face,cardinal,frames) if str(family).ends_with("_parry") else PLAY.action_clip(stem+cardinal,face,frames)
			clips.append(clip)
			if frames.has_animation(clip):
				columns = maxi(columns,frames.get_frame_count(clip))
		var sheet: Image = Image.create(columns*256,FACES.size()*220,false,Image.FORMAT_RGBA8)
		var feet: Image
		if gait_mode:
			feet=Image.create_empty(columns*256,FACES.size()*(FEET_HEIGHT+GUIDE_HEIGHT),false,Image.FORMAT_RGBA8)
		for row in range(FACES.size()):
			var clip: String = clips[row]
			var record: Dictionary = {"direction":FACES[row],"resolved_clip":clip,"authored":bool(frames.get_meta("authored_combat_"+clip,false)),"reused":bool(frames.get_meta("v294_reused_"+clip,false)) or bool(frames.get_meta("reused_guard_"+clip,false)),"frames":[]}
			var seen: Dictionary = {}
			var seen_feet: Dictionary={}
			var guide: Vector2i=GAIT.contact_guide(frames,clip)
			if gait_mode:
				record["requested_directional_clip"]=stem+FACES[row]
				record["directional_fallback"]=clip!=stem+FACES[row]
				var gait_eight: bool=PLAY.has_clip(frames,clip) and GAIT.MOTION.is_walk_clip(clip) and frames.get_frame_count(clip)==8 and frames.get_animation_loop(clip)
				record["distance_driven_eligible"]=gait_eight
				record["contact_frames"]=[guide.x,guide.y] if gait_eight else []
				var profiles: Variant=frames.get_meta(GAIT.CONTACT_PROFILE,{})
				var override: Variant=profiles.get(clip) if profiles is Dictionary else null
				record["contact_guide_source"]=("explicit_override" if override is Vector2i and GAIT.CONTACTS.valid_contact_frames(override) else "provisional_default") if gait_eight else "not_applicable"
			if frames.has_animation(clip):
				for index in range(frames.get_frame_count(clip)):
					var tile: Texture2D = frames.get_frame_texture(clip,index)
					var pixels: Image = _pixels(tile)
					if pixels == null:
						record["frames"].append({"index":index,"error":"unreadable texture"})
						continue
					var signature: String = _hash(pixels)
					var entry: Dictionary = {"index":index,"path":tile.resource_path,"size":str(pixels.get_size()),"pixel_sha256":signature,"duplicate_of":seen.get(signature,-1),"duration_weight":frames.get_frame_duration(clip,index)}
					if tile is AtlasTexture:
						entry["atlas"]=(tile as AtlasTexture).atlas.resource_path
						entry["region"]=str((tile as AtlasTexture).region)
					if not seen.has(signature):
						seen[signature]=index
					if gait_mode:
						var height: int=mini(FEET_HEIGHT,pixels.get_height())
						var foot_region:=Rect2i(0,pixels.get_height()-height,mini(256,pixels.get_width()),height)
						var foot_pixels: Image=pixels.get_region(foot_region)
						var foot_hash: String=_hash(foot_pixels)
						entry["lower_band_sha256"]=foot_hash
						entry["lower_band_duplicate_of"]=seen_feet.get(foot_hash,-1)
						var bounds: Rect2i=pixels.get_used_rect()
						entry["silhouette_bounds"]=[bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y]
						if not seen_feet.has(foot_hash):
							seen_feet[foot_hash]=index
						var y: int=row*(FEET_HEIGHT+GUIDE_HEIGHT)
						feet.blit_rect(foot_pixels,Rect2i(Vector2i.ZERO,foot_pixels.get_size()),Vector2i(index*256,y+GUIDE_HEIGHT+FEET_HEIGHT-height))
						if bool(record["distance_driven_eligible"]) and index in [guide.x,guide.y]:
							feet.fill_rect(Rect2i(index*256,y,256,GUIDE_HEIGHT),Color("519c98") if index==guide.x else Color("ad7896"))
					record["frames"].append(entry)
					# Keep pixel dimensions unchanged; abnormal sizes are recorded.
					var region := Rect2i(0,0,mini(256,pixels.get_width()),mini(220,pixels.get_height()))
					sheet.blit_rect(pixels,region,Vector2i(index*256,row*220))
			record["distinct_readable_cells"]=seen.size()
			if gait_mode:
				record["distinct_lower_bands"]=seen_feet.size()
			records.append(record)
		report["families"][family]=records
		if gait_mode and feet.save_png(dir.path_join(str(family)+"_feet.png"))!=OK:
			push_error("Could not save lower-band audit "+str(family))
			actor.free()
			quit(1)
			return
		if sheet.save_png(dir.path_join(str(family)+".png")) != OK:
			push_error("Could not save "+str(family))
			actor.free()
			quit(1)
			return
	var output: FileAccess = FileAccess.open(dir.path_join("report.json"),FileAccess.WRITE)
	if output == null:
		actor.free()
		quit(1)
		return
	output.store_string(JSON.stringify(report,"  "))
	output.close()
	actor.free()
	print("Actual installed body frame audit: "+dir)
	quit(0)
