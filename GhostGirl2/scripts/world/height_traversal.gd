extends RefCounted
## Experimental two-stratum collision contract. No production combat callers yet.
## Bits 21–24 (one-based inspector layer numbers) are isolated from existing gameplay.
const LOW_WALL: int=1<<20
const HIGH_WALL: int=1<<21
const LOW_ACTOR: int=1<<22
const HIGH_ACTOR: int=1<<23
const HEIGHT_MASK: int=LOW_WALL|HIGH_WALL|LOW_ACTOR|HIGH_ACTOR
const LEVEL_META: StringName=&"traversal_level"
const BASE_Z_META: StringName=&"traversal_base_z"

static func level_of(actor: Node) -> int:
	return clampi(int(actor.get_meta(LEVEL_META,0)),0,1)

static func same_level(a: Node,b: Node) -> bool:
	return level_of(a)==level_of(b)

static func plane_mask(level: int) -> int:
	return (LOW_WALL|LOW_ACTOR) if level==0 else (HIGH_WALL|HIGH_ACTOR)

# Called only by the experimental lab for now. Preserve unrelated mask bits,
# but do not assume production interaction queries are already layer-aware.
static func apply_level(actor: CharacterBody2D,level: int) -> void:
	var height: int=clampi(level,0,1)
	if not actor.has_meta(BASE_Z_META):
		actor.set_meta(BASE_Z_META,actor.z_index)
	actor.set_meta(LEVEL_META,height)
	actor.collision_mask=(actor.collision_mask&~HEIGHT_MASK)|plane_mask(height)
	actor.collision_layer=(actor.collision_layer&~HEIGHT_MASK)|(LOW_ACTOR if height==0 else HIGH_ACTOR)
	actor.z_index=int(actor.get_meta(BASE_Z_META))+height*8

# Crossing only changes height while both samples are within the authored stair
# lane. The lateral rails are physical walls on BOTH strata. No teleport or
# arbitrary overlap-zone elevation change; movement across the midpoint is real.
static func level_after_step(level: int,before: Vector2,after: Vector2,lane: Rect2,up_axis: Vector2) -> int:
	if not lane.has_point(before) or not lane.has_point(after) or up_axis.is_zero_approx():
		return level
	if before.distance_to(after)>40.0:
		return level # spawn, reset and discontinuous movement are not stairs
	var axis: Vector2=up_axis.normalized()
	var center: Vector2=lane.get_center()
	var first: float=(before-center).dot(axis)
	var second: float=(after-center).dot(axis)
	if level==0 and first<0.0 and second>=0.0:
		return 1
	if level==1 and first>=0.0 and second<0.0:
		return 0
	return level
