extends RefCounted
## Locked attack selection and contact geometry shared by the tell and hit.
const SWEEP: String="sweep"
const THRUST: String="thrust"
const PULSE: String="pulse"
const BASH: String="bash"

static func choose(role: int,index: int,hp: float,maximum: float,guardian: bool) -> String:
	if guardian:
		var cycle: Array[String]=[SWEEP,THRUST,BASH] if maximum<=0.0 or hp>maximum*0.5 else [SWEEP,PULSE,THRUST,BASH]
		return cycle[posmod(index-1,cycle.size())]
	if role==3:
		return SWEEP
	if role==4:
		return THRUST
	if role==2 and index%3==0:
		return BASH
	return ""

static func profile(kind: String) -> Dictionary:
	match kind:
		SWEEP: return {"reach":124.0,"half":1.02,"width":0.0,"windup":1.18,"recovery":1.22,"damage":1.20}
		THRUST: return {"reach":177.0,"half":0.0,"width":24.0,"windup":0.94,"recovery":0.98,"damage":1.05}
		PULSE: return {"reach":143.0,"half":PI,"width":0.0,"windup":1.45,"recovery":1.48,"damage":1.10}
		BASH: return {"reach":83.0,"half":0.67,"width":0.0,"windup":0.68,"recovery":0.82,"damage":0.76}
	return {}

static func contact(kind: String,offset: Vector2,facing: Vector2,airborne: bool) -> bool:
	var p: Dictionary=profile(kind)
	if p.is_empty() or facing.is_zero_approx():
		return false
	var unit: Vector2=facing.normalized()
	var reach: float=float(p["reach"])
	if kind==THRUST:
		var along: float=offset.dot(unit)
		return along>=0.0 and along<=reach and absf(offset.cross(unit))<=float(p["width"])
	if offset.length_squared()>reach*reach:
		return false
	if kind==PULSE:
		return not airborne
	return offset.length_squared()<1.0 or unit.dot(offset.normalized())>=cos(float(p["half"]))

static func parryable(kind: String) -> bool:
	return kind in [SWEEP,THRUST,BASH]
