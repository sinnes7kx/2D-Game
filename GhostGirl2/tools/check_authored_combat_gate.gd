extends SceneTree
## Focused source-review regression; run from the project with Godot.
## godot --headless --path GhostGirl2 --script res://tools/check_authored_combat_gate.gd
const ART = preload("res://scripts/ghost_diagonal_art_v247.gd")
const TRAIL = preload("res://scripts/animation/weapon_sweep_trail.gd")
const MOTION = preload("res://scripts/gentle_weapon_motion_v191.gd")
const CELL := Vector2i(256,220)
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var image: Image = Image.create(2048,1760,false,Image.FORMAT_RGBA8)
	image.fill(Color(0,0,0,0))
	for index in range(8):
		image.fill_rect(Rect2i(index*CELL.x+20+index,40,30,70),Color.WHITE)
	_check(ART.authored_row_pixels_valid(ImageTexture.create_from_image(image),0),"Eight distinct opaque poses must pass the pixel gate")
	var duplicate: Image = image.duplicate() as Image
	duplicate.blit_rect(image,Rect2i(0,0,CELL.x,CELL.y),Vector2i(CELL.x,0))
	_check(not ART.authored_row_pixels_valid(ImageTexture.create_from_image(duplicate),0),"A copied pose must be rejected")
	duplicate.set_pixel(CELL.x,0,Color(1,0,1,0))
	_check(not ART.authored_row_pixels_valid(ImageTexture.create_from_image(duplicate),0),"Invisible padding cannot disguise a duplicate")
	var blank: Image = image.duplicate() as Image
	blank.fill_rect(Rect2i(7*CELL.x,0,CELL.x,CELL.y),Color(0,0,0,0))
	_check(not ART.authored_row_pixels_valid(ImageTexture.create_from_image(blank),0),"A blank cell must be rejected")
	_check(not ART.authored_row_pixels_valid(ImageTexture.create_from_image(image),8),"An invalid atlas row must be rejected")
	var span := PackedVector2Array([Vector2(4,8),Vector2(24,8)])
	_check(is_zero_approx(TRAIL.relative_motion(span,span)),"A stationary body-relative weapon has no cutting motion")
	var rotated := PackedVector2Array([Vector2(4,8),Vector2(4,28)])
	_check(TRAIL.relative_motion(span,rotated)>1.6,"A genuine swing must contribute motion")
	var moved_grip := PackedVector2Array([Vector2(8,8),Vector2(24,8)])
	_check(is_equal_approx(TRAIL.relative_motion(span,moved_grip),4.0),"Grip movement must be measured, even when the tip stays still")
	var sprite := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.add_animation("attack_test")
	var tile: ImageTexture = ImageTexture.create_from_image(image.get_region(Rect2i(0,0,CELL.x,CELL.y)))
	frames.add_frame("attack_test",tile,3.0)
	frames.add_frame("attack_test",tile,1.0)
	sprite.sprite_frames=frames
	sprite.animation="attack_test"
	sprite.set_frame_and_progress(1,0.0)
	_check(is_equal_approx(MOTION.phase_of(sprite),0.75),"Unequal frame weights must use elapsed duration, not frame index")
	sprite.free()
	print("Authored combat gate checks: ",failures," failures")
	quit(0 if failures==0 else 1)
