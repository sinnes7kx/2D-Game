extends RefCounted
## Pure geometry + existing authored world interactions for wand shots.
## No new puzzle flags, damage queries or extra visual-projectile contacts.
static func circle_entry(start: Vector2,finish: Vector2,center: Vector2,radius: float) -> float:
	var delta: Vector2=finish-start
	var offset: Vector2=start-center
	var a: float=delta.length_squared()
	if radius<=0.0 or a<0.000001:
		return -1.0
	var c: float=offset.length_squared()-radius*radius
	if c<=0.0:
		return 0.0
	var b: float=offset.dot(delta)
	var disc: float=b*b-a*c
	if disc<0.0:
		return -1.0
	var t: float=(-b-sqrt(disc))/a
	return t if t>=0.0 and t<=1.0 else -1.0

static func can_activate(element: int,returning: bool,secondary: bool) -> bool:
	return element in [1,2,3] and not returning and not secondary

static func barrier_target(wall: Dictionary,element: int) -> Node2D:
	if element!=2:
		return null
	var collider: Node=wall.get("collider") as Node
	if not is_instance_valid(collider) or collider.name!="UnfrozenBarrier":
		return null
	var target: Node2D=collider.get_parent() as Node2D
	if not is_instance_valid(target) or not target.is_in_group("v139_elemental_world") or not target.has_method("on_elemental_arrow_hit"):
		return null
	return target

static func _visible(space: PhysicsDirectSpaceState2D,from: Vector2,target: Node2D,owner_rid: RID) -> bool:
	if from.distance_squared_to(target.global_position)<0.000001:
		return true
	var query: PhysicsRayQueryParameters2D=PhysicsRayQueryParameters2D.create(from,target.global_position,6)
	query.hit_from_inside=true
	if owner_rid.is_valid():
		query.exclude=[owner_rid]
	var wall: Dictionary=space.intersect_ray(query)
	return wall.is_empty() or wall.get("collider")==target

static func activate(projectile: Node2D,space: PhysicsDirectSpaceState2D,start: Vector2,finish: Vector2,wall: Dictionary,element: int,owner_rid: RID) -> Dictionary:
	if not projectile.is_inside_tree() or element not in [1,2,3]:
		return {}
	var candidates: Array[Dictionary]=[]
	var group_name: String="v140_light_reveal" if element==3 else "v139_elemental_world"
	for node in projectile.get_tree().get_nodes_in_group(group_name):
		var target: Node2D=node as Node2D
		if not is_instance_valid(target) or target.is_queued_for_deletion():
			continue
		var radius: float=0.0
		if element==1:
			if not (target.is_in_group("v139_flammable") or target.is_in_group("v140_flammable")) or not target.has_method("on_elemental_arrow_hit"):
				continue
			radius=float(target.get("trigger_radius"))
		elif element==2:
			if not target.is_in_group("v135_frost_targets") or not target.has_method("on_elemental_arrow_hit"):
				continue
			radius=float(target.get("trigger_radius"))
		else:
			if not target.has_method("reveal_from_light"):
				continue
			radius=140.0 if target.is_in_group("v139_elemental_world") else float(target.get("reveal_radius"))
		var t: float=circle_entry(start,finish,target.global_position,radius)
		if t<0.0:
			continue
		# Use the closest point on the already wall/enemy-clipped segment
		# for the existing reveal-radius callback and lateral visibility test.
		var delta: Vector2=finish-start
		var near_t: float=clampf((target.global_position-start).dot(delta)/maxf(delta.length_squared(),0.000001),0.0,1.0)
		var point: Vector2=start.lerp(finish,near_t)
		if not _visible(space,point,target,owner_rid):
			continue
		candidates.append({"t":t,"target":target,"point":point,"kind":"light" if element==3 else "prop"})
	if element==2:
		for node in projectile.get_tree().get_nodes_in_group("water_body"):
			var target: Node2D=node as Node2D
			if not is_instance_valid(target) or target.is_queued_for_deletion() or not target.has_method("freeze_contact_fraction"):
				continue
			var t: float=float(target.call("freeze_contact_fraction",start,finish))
			if t>=0.0:
				candidates.append({"t":t,"target":target,"point":start.lerp(finish,t),"kind":"water"})
		var bridge: Node2D=barrier_target(wall,element)
		if bridge!=null:
			candidates.append({"t":1.0,"target":bridge,"point":finish,"kind":"prop"})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if is_equal_approx(float(a["t"]),float(b["t"])):
			return int(a["target"].get_instance_id())<int(b["target"].get_instance_id())
		return float(a["t"])<float(b["t"]))
	for entry in candidates:
		var target: Node2D=entry["target"]
		if not is_instance_valid(target) or target.is_queued_for_deletion():
			continue
		var accepted: bool=false
		match str(entry["kind"]):
			"water": accepted=bool(target.call("freeze_arrow_segment",start,finish,10.0))
			"light": accepted=bool(target.call("reveal_from_light",entry["point"]))
			"prop": accepted=bool(target.call("on_elemental_arrow_hit",element,0,false,false))
		if accepted:
			return {"point":start.lerp(finish,float(entry["t"])),"target":target}
	return {}
