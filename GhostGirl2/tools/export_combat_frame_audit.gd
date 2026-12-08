extends SceneTree
## Export the actual installed body frames, not a reconstruction or concept sheet.
## Run: godot --headless --path GhostGirl2 --script res://tools/export_combat_frame_audit.gd
const PLAYER = preload("res://scenes/player.tscn")
const PLAY = preload("res://scripts/animation/directional_playback.gd")
const ART = preload("res://scripts/ghost_diagonal_art_v247.gd")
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
	var dir: String = ProjectSettings.globalize_path(OUTPUT)
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		push_error("Cannot create audit directory")
		quit(1)
		return
	var report: Dictionary = {"face_order":FACES,"families":{}}
	for family in STEMS:
		var stem: String = STEMS[family]
		var records: Array[Dictionary] = []
		var clips: Array[String] = []
		var columns: int = 8
		for face in FACES:
			var cardinal: String = _cardinal(face)
			var clip: String = ART.guard_clip(stem,face,cardinal,frames) if str(family).ends_with("_parry") else PLAY.action_clip(stem+cardinal,face,frames)
			clips.append(clip)
			if frames.has_animation(clip):
				columns = maxi(columns,frames.get_frame_count(clip))
		var sheet: Image = Image.create(columns*256,FACES.size()*220,false,Image.FORMAT_RGBA8)
		for row in range(FACES.size()):
			var clip: String = clips[row]
			var record: Dictionary = {"direction":FACES[row],"resolved_clip":clip,"authored":bool(frames.get_meta("authored_combat_"+clip,false)),"reused":bool(frames.get_meta("v294_reused_"+clip,false)) or bool(frames.get_meta("reused_guard_"+clip,false)),"frames":[]}
			var seen: Dictionary = {}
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
					record["frames"].append(entry)
					# Keep pixel dimensions unchanged; abnormal sizes are recorded.
					var region := Rect2i(0,0,mini(256,pixels.get_width()),mini(220,pixels.get_height()))
					sheet.blit_rect(pixels,region,Vector2i(index*256,row*220))
			record["distinct_readable_cells"]=seen.size()
			records.append(record)
		report["families"][family]=records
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
