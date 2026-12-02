extends RefCounted
## Room-local auditory events. No damage, no telepathic target tracking.
static func emit(source: Node2D, point: Vector2, radius: float, intensity: float = 1.0) -> void:
	if not is_instance_valid(source) or not source.is_inside_tree() or radius <= 0.0:
		return
	for listener in source.get_tree().get_nodes_in_group("enemies"):
		if listener == source or not is_instance_valid(listener) or listener.is_queued_for_deletion() or not listener.has_method("hear_noise_v354"):
			continue
		var distance: float = listener.global_position.distance_to(point)
		if distance > radius:
			continue
		var ray := PhysicsRayQueryParameters2D.create(listener.global_position,point,2)
		var clear: bool = source.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
		var effective: float = radius if clear else radius * 0.38
		if distance <= effective:
			listener.call("hear_noise_v354", point, clampf(intensity * (1.0-distance/maxf(1.0,effective)),0.12,1.0))
