// What's behind you in a cave. Farthest first: glowing dust, the halls beyond (painted by
// depths.gd) in two layers, and then the wall right behind you with great holes broken in it.
// The farther away something is, the more slowly it slides past and the more it fades.
shader_type canvas_item;
#include "noise.gdshaderinc"

uniform sampler2D far_halls : filter_nearest, repeat_enable;
uniform sampler2D mid_halls : filter_nearest, repeat_enable;
uniform vec4 tones[4] : source_color;   // the wall, dark to light
uniform vec4 fog = vec4(0.1, 0.2, 0.25, 1.0);
uniform vec4 falling : source_color = vec4(0.5, 0.8, 0.9, 1.0);   // what runs down back there
uniform float cut = 0.5;                // 1 = a wall somebody built, 0 = rock
uniform float broken = 0.5;             // how much of it is gone
uniform vec2 view;
uniform vec2 size = vec2(320.0, 180.0); // the room
uniform float place = 0.0;              // which part of the halls this room looks out on
varying vec2 px;

const vec2 PAINTED = vec2(760.0, 420.0);

void vertex() {
	px = VERTEX;
}

vec2 facet(vec2 p) {
	vec2 cell = floor(p);
	float near = 9.0, second = 9.0;
	for (int y = -1; y <= 1; y++)
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = length(c + vec2(hash(c), hash(c + 17.0)) - p);
			if (d < near) { second = near; near = d; }
			else second = min(second, d);
		}
	return vec2(near, second - near);
}

// One layer of halls. at is in its own pixels, counted from its bottom left.
vec4 hall(sampler2D paint, vec2 at, vec3 air, float deep, float t) {
	at.y = clamp(at.y, 0.0, PAINTED.y - 1.0);
	vec2 uv = (at + 0.5) / PAINTED;
	vec4 here = textureLod(paint, uv, 0.0);
	if (here.a < 0.5) return vec4(0.0);
	if (here.b > 0.9 && here.r < 0.1) {
		float strand = hash(vec2(at.x, 3.0));
		float run = hash(vec2(at.x, floor((at.y - t * (60.0 + 50.0 * strand)) / 6.0)));
		if (strand < 0.22) return vec4(0.0);
		return vec4(mix(air, falling.rgb, (0.16 + 0.34 * run) * (1.0 - deep * 0.4)), 1.0);
	}
	if (here.r > 0.9 && here.g < 0.1) {
		float beat = 0.75 + 0.25 * sin(t * 1.3 + floor(at.x / 40.0));
		return vec4(mix(air, vec3(1.0, 0.42, 0.16), 0.55 * beat * (0.6 + 0.4 * hash(at))), 1.0);
	}
	float grain = blobs(at * 0.11 + deep * 50.0) * 0.55 + blobs(vec2(at.x * 0.025, at.y * 0.24)) * 0.45;
	float grey = here.r * 2.0 * (0.84 + 0.36 * floor(grain * 4.0) / 4.0);
	// The sides that face the light have a thin bright line.
	float over = 1.0 - textureLod(paint, uv - vec2(0.0, 1.0) / PAINTED, 0.0).a;
	float beside = 1.0 - textureLod(paint, uv + vec2(1.0, 0.0) / PAINTED, 0.0).a;
	vec3 color = air * mix(0.32, 0.60, deep) * grey;
	color += air * (0.55 * over + 0.30 * beside) * step(0.3, hash(at + 9.0)) * mix(1.0, 0.6, deep);
	// Dust lies thickest at the bottom.
	return vec4(mix(color, air, smoothstep(PAINTED.y - 130.0, PAINTED.y, at.y) * mix(0.30, 0.55, deep)), 1.0);
}

void fragment() {
	vec2 p = floor(px);
	float t = floor(TIME * 20.0) / 20.0;
	vec2 screen = (p - view) / vec2(320.0, 180.0);
	// The air back there, with slow banks of dust in it.
	float sheet = blobs(vec2(p.x * 0.010 + t * 0.03, p.y * 0.045)) * 0.6 + blobs(vec2(p.x * 0.026 - t * 0.05, p.y * 0.12)) * 0.4;
	vec3 air = fog.rgb * (0.98 + 0.42 * floor(sheet * 5.0) / 5.0) * (0.80 + 0.35 * smoothstep(0.0, 1.0, screen.y));
	vec3 color = air;
	for (int layer = 0; layer < 2; layer++) {
		float slide = layer == 0 ? 0.74 : 0.46;   // how much of your movement it follows
		vec2 from_low = vec2(view.x, view.y - (size.y - 180.0)) * (1.0 - slide);
		vec2 at = floor(p - view + from_low + vec2(place * (layer == 0 ? 1.0 : 1.7), PAINTED.y - 180.0));
		vec4 seen = layer == 0 ? hall(far_halls, at, air, 1.0, t) : hall(mid_halls, at, air, 0.0, t);
		color = mix(color, seen.rgb, seen.a);
	}
	// The wall. A built one breaks along its blocks.
	vec2 q = floor(p - floor(view * 0.16)) + place;
	float row = floor(q.y / 11.0);
	float across = q.x + mod(row, 2.0) * 11.0;
	vec2 block = vec2(floor(across / 22.0), row);
	vec2 spot = mix(q, block * vec2(22.0, 11.0) + vec2(11.0, 5.0), step(0.5, cut));
	float gap = blobs(spot * vec2(0.0105, 0.0135) + 7.0) * 0.72 + blobs(spot * vec2(0.034, 0.045) + 30.0) * 0.28;
	float edge = gap - (1.0 - broken);
	if (cut < 0.5) edge += (blobs(q * 0.16) - 0.5) * 0.06;
	if (edge < 0.0) {
		float light;
		if (cut >= 0.5) {
			// Old blocks: every one a shade of its own, with worn corners.
			vec2 in_block = vec2(mod(across, 22.0), mod(q.y, 11.0));
			light = 0.55 + hash(block) * 1.1 + (blobs(q * vec2(0.10, 0.16)) - 0.5) * 1.3;
			if (in_block.x < 1.0 || in_block.y < 1.0) light -= 1.1;
			else if (in_block.y < 2.0 || in_block.x > 20.0) light += 0.55;
			// Bands of carving.
			float band = mod(row, 9.0);
			if (band == 4.0) {
				float k = mod(q.x, 14.0), h = in_block.y;
				if (abs(length(vec2(k - 7.0, h - 5.5)) - 3.0) < 0.7 || k < 1.0) light -= 0.9;
				else light += 0.35;
			}
		} else {
			vec2 bend = q + vec2(blobs(q * 0.04), blobs(q * 0.04 + 50.0)) * 12.0;
			vec2 here = facet(bend * vec2(0.030, 0.040));
			vec2 above = facet((bend + vec2(2.0, -2.0)) * vec2(0.030, 0.040));
			light = 1.2 + (here.x - above.x) * 13.0 + (blobs(q * vec2(0.10, 0.18)) - 0.5) * 1.1;
			light -= smoothstep(0.08, 0.0, here.y) * 1.3;
		}
		light += (hash(q) - 0.5) * 0.10;
		// The broken edge catches the light from behind.
		if (edge > -0.022) light += cut >= 0.5 ? 0.5 : 1.1;
		color = tones[int(clamp(floor(light), 0.0, 3.0))].rgb * 0.80;
	} else {
		// Shade just inside the hole.
		color *= 0.72 + 0.28 * smoothstep(0.0, 0.06, edge);
	}
	COLOR = vec4(color, 1.0);
}
