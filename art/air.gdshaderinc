// The dusty air: lightest up where daylight leaks in, and darker toward the edges.
vec3 air(vec3 color, vec2 uv) {
	float low = smoothstep(0.2, 1.0, uv.y);
	float near_sun = 1.0 - smoothstep(0.0, 0.75, length((uv - vec2(0.66, 0.10)) * vec2(1.0, 0.8)));
	return color * (0.66 + 0.10 * low + 0.46 * near_sun);
}
