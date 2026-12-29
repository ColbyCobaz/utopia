// The cyan portal: the same kind of whirlpool as the violet one (see suck.gdshader),
// but where that one lies flat on the screen, this one is a disc seen from the side: a
// tall, thin oval facing the way it shoots, with light thrown out of the front. Empty
// and held open (catching), it spins inward instead, ready to take something in.
shader_type canvas_item;
#include "noise.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 way = vec2(1.0, 0.0);   // which way it shoots
uniform float open = 1.0;
uniform float power = 0.0;           // 1 while something is coming out
uniform float catching = 0.0;
uniform float glow = 0.5;
uniform float stuck = 0.0;           // 1 when it's stuck to stone
varying vec2 px;
const float TALL = 8.4;   // half its height, in pixels
const float WIDE = 3.0;   // half its width: closer to TALL turns it more toward you

void vertex() {
	px = VERTEX;
}

void fragment() {
	vec2 p = floor(px);
	float t = floor(TIME * 24.0) / 24.0;
	float run = catching > 0.5 ? 1.0 : -1.0;   // 1 = inward, -1 = outward
	float u = dot(p, way);
	float v = dot(p, vec2(-way.y, way.x));
	float grown = max(open, 0.05);
	float tall = TALL * grown;
	float wide = (WIDE + 0.4 * power) * grown;
	// Where this pixel is on the disc itself, if you looked at it straight on.
	vec2 disc = vec2(u / wide, v / tall);
	float r = length(disc);            // 1 at the edge
	float turn = atan(disc.y, disc.x);
	// The air around it, which it bends: a rounder oval.
	float away = length(vec2(u / (wide + 5.0 * grown), v / (tall + 4.5 * grown)));

	// Light thrown out of the front.
	float ahead = max(u, 0.0);
	float cone = smoothstep(1.0, 0.35, abs(v) / (tall + ahead * 0.2)) * step(0.0, u) * max(1.0 - ahead / (12.0 + 8.0 * power), 0.0);
	float wisp = blobs(vec2(u * 0.22 + run * t * 5.0, v * 0.55 + 9.0));
	float spill = cone * smoothstep(0.42, 0.8, wisp) * (0.20 + 0.65 * power) * glow * open;
	// Cracks of light in the stone it's stuck to.
	if (stuck > 0.5 && u < 0.0 && u > -6.0 && abs(v) < 12.0) {
		float crack = abs(blobs(vec2(v * 0.55 + 3.0, u * 0.35)) - 0.5);
		spill = max(spill, step(crack, 0.06) * (1.0 + u / 7.0) * (0.28 + 0.10 * sin(t * 3.0)) * open);
	}
	vec3 cyan = vec3(0.36, 0.90, 0.96);
	if (away > 1.0 && r > 1.0) {
		COLOR = vec4(cyan, spill);
	} else if (r > 1.0) {
		float near = clamp((1.0 - away) * 2.2, 0.0, 1.0);
		// Bend what's behind it.
		float twist = run * near * near * 0.8;
		vec2 bent = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist))) * p * (1.0 + near * near * 0.35);
		vec3 color = texture(screen, SCREEN_UV + (floor(bent + 0.5) - p) * SCREEN_PIXEL_SIZE).rgb;
		color *= 1.0 - 0.40 * near * near;
		// Threads of light spiralling out (or in).
		float thread = blobs(vec2(turn * 2.546 + 8.0 + away * 6.0 + run * t * 4.0, away * 7.0 + run * t * 3.0));
		color += vec3(0.20, 0.62, 0.72) * smoothstep(0.58 - power * 0.08, 0.85, thread) * near * (0.12 + 0.6 * glow);
		color += vec3(0.08, 0.42, 0.52) * near * near * 0.30 * glow;
		COLOR = vec4(mix(color, cyan, spill), 1.0);
	} else {
		// Into the disc: dark in the middle, with the same turning arms.
		float arm = sin(turn * 2.0 + r * 5.0 + run * t * 8.0);
		vec3 color = mix(vec3(0.006, 0.030, 0.060), vec3(0.05, 0.27, 0.38), r * r);
		color = mix(color, vec3(0.12, 0.58, 0.72), smoothstep(0.1, 0.9, arm) * smoothstep(0.25, 0.8, r));
		if (hash(p + floor(t * 3.0) + 20.0) > 0.95 && r < 0.7) color += 0.35;
		// The edge, one pixel thick. The far rim is darker, which is what gives it depth.
		vec2 out_u = vec2((abs(u) + 1.0) / wide, disc.y);
		vec2 out_v = vec2(disc.x, (abs(v) + 1.0) / tall);
		if (length(out_u) > 1.0 || length(out_v) > 1.0) {
			float hot = 0.35 + 0.35 * sin(turn - run * t * 7.0) + 0.45 * smoothstep(-0.3, 0.8, disc.x) + 0.3 * power * step(0.0, u);
			color = mix(vec3(0.09, 0.36, 0.47), vec3(0.42, 0.72, 0.78), floor(clamp(hot, 0.0, 1.0) * 3.0 + 0.3) / 3.0);
		}
		COLOR = vec4(color, 1.0);
	}
}
