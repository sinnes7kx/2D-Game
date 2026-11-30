extends RefCounted
## Active for exactly two simulation seconds. One-second reacquisition window
## prevents fast volleys permanently disabling AI. No stacking or refresh.
const DURATION: float=2.0
const RECOVERY: float=1.0
const TOTAL: float=DURATION+RECOVERY

static func active(clock: float) -> bool:
	return clock>RECOVERY

static func advance(clock: float,delta: float) -> float:
	return maxf(0.0,clock-maxf(0.0,delta))

static func wander(heading: Vector2,clock: float) -> Vector2:
	var axis: Vector2=heading.normalized() if not heading.is_zero_approx() else Vector2.DOWN
	return axis.rotated(0.65*sin(clock*3.0))

static func draw_marker(canvas: Node2D,where: Vector2,clock: float) -> void:
	if not active(clock):
		return
	var alpha: float=0.65*clampf((clock-RECOVERY)*4.0,0.0,1.0)
	canvas.draw_arc(where,11.0,0.22,PI-0.22,14,Color(1.0,0.91,0.63,alpha),1.6,true)
	canvas.draw_line(where+Vector2(-6,-4),where+Vector2(6,4),Color(1.0,0.91,0.63,alpha),1.4,true)
