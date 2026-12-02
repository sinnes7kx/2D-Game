extends SceneTree
const PLAY=preload("res://scripts/animation/directional_playback.gd")
const AUDIO=preload("res://scripts/combat_juice_v194.gd")
const ROOM=preload("res://scripts/world/room_soundscape.gd")
const SCORE=preload("res://scripts/world/continuous_score_v315.gd")
const PLAYER=preload("res://scripts/player.gd")
func _initialize() -> void:
    var frames: SpriteFrames=SpriteFrames.new()
    var image: Image=Image.create(2,2,false,Image.FORMAT_RGBA8)
    var tile: ImageTexture=ImageTexture.create_from_image(image)
    for family in ["attack_sword_modular_light_","attack_axe_heavy_","attack_dual_dagger_light_a_","attack_forge_dagger_pierce_","attack_thornrose_light_"]:
        var south: String=family+"front"
        frames.add_animation(south)
        frames.add_frame(south,tile)
        for direction in ["front_left","front_right"]:
            var clip: String=family+direction
            frames.add_animation(clip)
            frames.add_frame(clip,tile)
            frames.set_meta("v294_reused_"+clip,true)
            var expected: String=clip if family.contains("thornrose") else south
            assert(PLAY.action_clip(south,direction,frames)==expected)
            frames.set_meta("authored_combat_"+clip,true)
            assert(PLAY.action_clip(south,direction,frames)==clip)
    var parry: AudioStreamWAV=AUDIO._render("parry")
    var perfect: AudioStreamWAV=AUDIO._render("perfect_parry")
    assert(parry.get_length()<perfect.get_length() and parry.data!=perfect.data)
    assert(perfect.mix_rate==AUDIO.RATE)
    assert(PLAYER.precision_dodge_v325(0.08) and not PLAYER.precision_dodge_v325(0.19))
    assert(SCORE.BASE_DB==-32.0)
    assert(ROOM.cue_stream("weeping_brook",0)==ROOM.WATER_CUE)
    assert(ROOM.cue_stream("westwood_road",1)==ROOM.WOODLAND_CUE)
    print("PASS: southern melee fallback, authored priority, defensive cues, quiet score")
    quit(0)
