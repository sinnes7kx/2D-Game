// A Sprite2D is a quad: this bends its top edge while pinning its bottom edge.
// Derive phase from the tree origin, not individual vertices or loot RNG.
float tree_sway_offset(vec2 uv, vec2 origin, float time, float amplitude, float speed) {
	float height_weight = clamp(1.0 - uv.y, 0.0, 1.0);
	float phase = dot(origin, vec2(0.007, 0.004));
	float breeze = sin(time * speed + phase);
	float gust = sin(time * speed * 0.43 + phase * 0.67);
	return amplitude * height_weight * (0.72 * breeze + 0.28 * gust);
}
