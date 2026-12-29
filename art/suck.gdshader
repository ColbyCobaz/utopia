// The violet portal: a little whirlpool in space. It bends the picture around it
// and drags light inward.
shader_type canvas_item;
#include "noise.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float open = 1.0;
uniform float glow = 0.5;
uniform float busy = 0.0;    // 1 while something is going in
varying vec2 px;

void vertex() {
	px = VERTEX;
}

void fragment() {
	vec2 p = floor(px);
	float r = length(p);
	float turn = atan(p.y, p.x);
	float t = floor(TIME * 24.0) / 24.0;
	float size = 5.3 * open + 0.35 * sin(turn * 3.0 + t * 5.0) * open;
	float reach = 13.0 * open;
	if (r > reach) discard;
	float near = clamp(1.0 - (r - size) / max(reach - size, 0.1), 0.0, 1.0);
	// Bend what's behind it.
	float twist = near * near * 1.1;
	vec2 bent = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist))) * p * (1.0 + near * near * 0.45);
	vec3 color = texture(screen, SCREEN_UV + (floor(bent + 0.5) - p) * SCREEN_PIXEL_SIZE).rgb;
	color *= 1.0 - 0.45 * near * near;
	// Threads of light spiralling in.
	float thread = blobs(vec2(turn * 2.546 + 8.0 + log(r + 1.0) * 5.0 + t * 4.0, log(r + 1.0) * 5.0 + t * (2.0 + busy * 3.0)));
	color += vec3(0.62, 0.36, 1.0) * smoothstep(0.58 - busy * 0.08, 0.85, thread) * near * near * (0.16 + 0.8 * glow);
	color += vec3(0.40, 0.20, 0.85) * near * near * near * 0.42 * glow;
	if (r <= size) {
		float deep = r / max(size, 0.1);
		float arm = sin(turn * 2.0 + r * 0.95 + t * 8.0);
		vec3 inside = mix(vec3(0.030, 0.008, 0.070), vec3(0.24, 0.09, 0.50), deep * deep);
		inside = mix(inside, vec3(0.34, 0.16, 0.70), smoothstep(0.1, 0.9, arm) * smoothstep(0.15, 0.7, deep));
		if (hash(p + floor(t * 3.0) + 20.0) > 0.95 && deep < 0.7) inside += 0.35;
		color = inside;
		if (r > size - 1.05) {
			// The hot edge, brightest where it's spinning toward you.
			float hot = 0.5 + 0.5 * sin(turn - t * 7.0);
			color = mix(vec3(0.36, 0.21, 0.66), vec3(0.60, 0.48, 0.78), floor(hot * 3.0 + 0.3) / 3.0);
		}
	}
	COLOR = vec4(color, 1.0);
}
