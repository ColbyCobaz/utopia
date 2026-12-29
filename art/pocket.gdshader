// The pocket dimension: a window in a ring of carved bone. Sand settles at the
// bottom, wet sand on that, water on top, with a violet starry void above. The
// eight studs round the ring light up as it fills.
shader_type canvas_item;
#include "noise.gdshaderinc"

uniform sampler2D things : filter_nearest, repeat_disable;   // what's in there, cell by cell
uniform float whirl = 0.0;        // how far it has been spun round
uniform float stir = 0.0;
uniform float fill = 0.0;
uniform float tilt = 0.0;         // sloshing
uniform float going_in = 0.0;
uniform float going_out = 0.0;
varying vec2 px;

const float GLASS = 13.0;

int thing(vec2 q) {
	return length(q) > 13.4 ? 1 : int(texelFetch(things, ivec2(q) + 15, 0).r * 255.0 + 0.5);
}

void vertex() {
	px = VERTEX;
}

void fragment() {
	vec2 p = floor(px);
	float r = length(p);
	float t = floor(TIME * 20.0) / 20.0;
	vec4 result = vec4(0.0);
	if (r <= GLASS) {
		// The void: slow violet swirls and a few stars.
		float turn = atan(p.y, p.x);
		float cloud = blobs(vec2(p.x * 0.16 + sin(t * 0.2) * 2.0, p.y * 0.16 - t * 0.12) + 20.0);
		vec3 color = mix(vec3(0.050, 0.022, 0.105), vec3(0.235, 0.105, 0.400), floor(smoothstep(0.3, 0.85, cloud) * 4.0) / 4.0);
		float swirl = sin(turn * 2.0 + r * 0.55 + t * (1.0 + going_in * 5.0 - going_out * 5.0));
		color += mix(vec3(0.20, 0.09, 0.42), vec3(0.05, 0.27, 0.36), step(going_in, going_out)) * max(going_in, going_out) * smoothstep(0.35, 0.9, swirl) * 0.6;
		float star = hash(p + 40.0);
		if (star > 0.965) color = mix(color, vec3(0.86, 0.78, 1.0), 0.35 + 0.35 * sin(t * 2.0 + star * 900.0));
		// What you're carrying: real grains and drops, simulated just like the world outside.
		// It leans when you move, and spins when you stir it.
		float round_it = whirl + (r / GLASS - 1.0) * stir * 2.5 + tilt * 0.7;
		vec2 q = floor(vec2(p.x * cos(round_it) - p.y * sin(round_it), p.x * sin(round_it) + p.y * cos(round_it)) + 0.5);
		int m = thing(q);
		float grit = hash(q + 7.0);
		bool top = thing(q - vec2(0.0, 1.0)) == 0;
		float light = blobs(vec2(q.x * 0.30 + t * 0.9, q.y * 0.42 - t * 0.5));
		if (m == 2) color = top ? vec3(1.0, 0.85, 0.55) : mix(vec3(0.66, 0.43, 0.22), vec3(0.96, 0.74, 0.38), floor(grit * 4.0) / 3.0);
		else if (m == 4) color = top ? vec3(0.68, 0.47, 0.32) : mix(vec3(0.38, 0.24, 0.17), vec3(0.56, 0.37, 0.24), floor(grit * 4.0) / 3.0);
		else if (m == 3) color = top ? vec3(0.74, 0.94, 0.94) : mix(vec3(0.12, 0.34, 0.52), vec3(0.27, 0.62, 0.72), light);
		else if (m == 9) color = top ? vec3(0.56, 0.45, 0.66) : mix(vec3(0.12, 0.09, 0.15), vec3(0.28, 0.17, 0.33), step(0.6, light));
		else if (m == 10) color = mix(vec3(0.95, 0.38, 0.12), vec3(1.0, 0.92, 0.55), hash(q + floor(TIME * 12.0)));
		else if (m == 11) color = mix(vec3(0.75, 0.20, 0.08), vec3(1.0, 0.72, 0.28), light);
		else if (m == 12) color = mix(vec3(0.36, 0.32, 0.86), vec3(0.72, 0.88, 1.0), light);
		else if (m == 13) color = mix(color, vec3(0.86, 0.92, 0.94), 0.25 + 0.4 * hash(q + floor(TIME * 8.0)));
		else if (m == 15) color = mix(vec3(1.0, 0.55, 0.20), vec3(1.0, 0.92, 0.66), grit);
		else if (m == 6) color = vec3(0.60, 0.86, 0.80);
		// Round glass: shaded at the rim, with a shine at the upper right.
		color *= 1.0 - 0.55 * smoothstep(0.68, 1.0, r / GLASS);
		float shine = length(p - vec2(1.0, -1.0));
		if (shine > 9.0 && shine < 10.6 && p.x > 2.0 && p.y < -2.0) color += vec3(0.20, 0.18, 0.22);
		if (p == vec2(-7.0, 7.0) || p == vec2(-6.0, 8.0)) color += 0.10;
		result = vec4(color, 1.0);
	} else if (r <= 17.4) {
		// Pale carved bone, lit from the upper right, with a groove round the middle.
		vec2 out_way = p / r;
		float lit = dot(out_way, vec2(0.6, -0.8)) * (r > 15.6 ? 1.0 : -0.6);
		vec3 brass = mix(vec3(0.52, 0.39, 0.33), vec3(1.0, 0.94, 0.82), floor((lit * 0.5 + 0.5) * 4.0 + 0.4) / 4.0);
		brass *= 0.92 + 0.12 * blobs(p * 0.7 + 11.0);
		if (r > 14.9 && r <= 15.7) brass *= 0.72;
		if (r <= 14.0 || r > 16.6) brass = vec3(0.16, 0.10, 0.12);
		vec3 magic = mix(vec3(0.63, 0.40, 1.0), vec3(0.36, 0.86, 0.92), step(going_in, going_out));
		if (r > 14.0 && r <= 14.9) brass = mix(brass, magic, max(going_in, going_out) * 0.75);
		result = vec4(brass, r > 16.6 ? 0.9 : 1.0);
	}
	for (int k = 0; k < 8; k++) {
		float angle = 1.5708 + (float(k) + 0.5) * 0.7854;   // from the bottom, clockwise
		vec2 stud = floor(vec2(cos(angle), sin(angle)) * 16.0 + 0.5);
		vec2 off = abs(p - stud);
		bool on = fill > (float(k) + 0.5) / 8.0;
		if (off.x + off.y <= 1.0) {
			result = vec4(on ? vec3(0.96, 0.66, 0.24) : vec3(0.36, 0.26, 0.25), 1.0);
			if (off.x + off.y < 0.5 && on) result.rgb = vec3(1.0, 0.97, 0.84);
		} else if (max(off.x, off.y) <= 1.0) {
			result = vec4(0.16, 0.10, 0.12, 1.0);
		}
	}
	COLOR = vec4(result.rgb, result.a * COLOR.a);
}
