// Draws the world's cells: wind-worn sandstone, sand, wet sand, water and glass. The sun is
// up and to the right: edges facing it are bright, and the rock is dark deep inside, so
// where you can walk is always clear against the dim air behind.
shader_type canvas_item;
#include "noise.gdshaderinc"

uniform sampler2D cells : filter_nearest, repeat_disable;
uniform vec2 origin;
uniform vec2 size = vec2(320.0, 180.0);
uniform vec4 fog = vec4(0.1, 0.2, 0.25, 1.0);
uniform vec4 stones[4] : source_color;   // dark to light
uniform vec4 sands[4] : source_color;
uniform vec4 sunlit : source_color;      // edges the sun catches
uniform vec4 inside_color : source_color;   // deep in the rock
uniform vec4 earth[2] : source_color;       // soft rock you can blast
uniform float carved = 0.42;                // 0 = all cut blocks, 1 = natural rock
uniform vec4 moss[4] : source_color;        // dark to light
uniform float mossy = 0.0;                  // how much of it there is
uniform float drifts = 1.0;                 // how much sand has blown on top of things
uniform vec4 veils[8];
uniform int veil_count = 0;
uniform vec4 lights[16];      // x, y, radius, strength
uniform vec4 light_colors[16];
uniform int light_count = 0;

const int REACH = 9;
varying vec2 px;

void vertex() {
	px = VERTEX;
}

int mat(ivec2 c) {
	for (int k = 0; k < veil_count; k++) {
		vec4 v = veils[k];
		// The way out carries on past the edge of the screen.
		vec2 lo = v.xy - vec2(v.x < 1.0 ? 9.0 : 0.0, v.y < 1.0 ? 9.0 : 0.0);
		vec2 hi = v.xy + v.zw + vec2(v.x + v.z >= size.x ? 9.0 : 0.0, v.y + v.w >= size.y ? 9.0 : 0.0);
		if (float(c.x) >= lo.x && float(c.y) >= lo.y && float(c.x) < hi.x && float(c.y) < hi.y) {
			return 0;
		}
	}
	if (c.x < 0 || c.y < 0 || c.x >= int(size.x) || c.y >= int(size.y)) {
		return 1;
	}
	return int(texelFetch(cells, c, 0).r * 255.0 + 0.5);
}

// Stone, or soft rock you can blast.
bool rocky(ivec2 c) {
	int m = mat(c);
	return m == 1 || m == 7;
}

bool hard(int m) {
	return m == 1 || m == 6 || m == 7 || m == 8 || m == 16;
}

vec3 lamplight(vec2 at, vec2 normal, float wrap) {
	vec3 sum = vec3(0.0);
	for (int k = 0; k < light_count; k++) {
		vec2 to = lights[k].xy - at;
		float far = length(to);
		float fade = max(1.0 - far / lights[k].z, 0.0);
		float facing = wrap + (1.0 - wrap) * max(dot(normal, to / max(far, 0.5)), 0.0);
		sum += light_colors[k].rgb * fade * fade * facing * lights[k].w;
	}
	return sum;
}

void fragment() {
	ivec2 c = ivec2(floor(px));
	int m = mat(c);
	vec2 w = vec2(c) + origin;
	vec3 day = mix(vec3(0.92, 0.90, 0.94), fog.rgb * 1.6, 0.45);   // daylight, colored by the dust
	float grit = hash(w);
	vec4 result = vec4(0.0);
	if (m == 1 || m == 7) {
		bool soft = m == 7;
		float slant = float(REACH);
		int up = REACH, down = REACH, left = REACH, right = REACH;
		for (int k = REACH - 1; k >= 1; k--) {
			if (!rocky(c - ivec2(0, k))) up = k;
			if (!rocky(c + ivec2(0, k))) down = k;
			if (!rocky(c - ivec2(k, 0))) left = k;
			if (!rocky(c + ivec2(k, 0))) right = k;
			if (!rocky(c + ivec2(k, k)) || !rocky(c + ivec2(-k, k)) || !rocky(c + ivec2(k, -k)) || !rocky(c - ivec2(k, k))) slant = float(k) * 1.4;
		}
		bool corner = (up == 1 || down == 1) && (left == 1 || right == 1);
		bool chipped = up > 2 && (left == 1 || right == 1 || down == 1) && grit < 0.22;
		if (!corner && !chipped) {
			float edge = min(slant, float(min(min(up, down), min(left, right))));
			float inside = clamp((edge - 1.0) / float(REACH - 1), 0.0, 1.0);
			// Layers of old seabed, wavy, in four flat shades with a little grain.
			float sway = blobs(w * vec2(0.021, 0.013)) * 11.0;
			float band = blobs(vec2(w.x * 0.018, (w.y + sway) * 0.24)) * 0.55 + blobs(w * vec2(0.10, 0.16) + 5.0) * 0.28 + (grit - 0.5) * 0.20;
			int tone = int(clamp(floor(band * 6.0 - 0.7), 0.0, 3.0));
			vec3 rock = stones[tone].rgb;
			// Cut blocks, except where the wind has rubbed them smooth.
			float course = floor((w.y + 3.0) / 14.0);
			float across = w.x + hash(vec2(course, 7.0)) * 60.0;
			bool worn = soft || blobs(w * 0.030 + 9.0) < carved;
			bool seam_y = mod(w.y + 3.0, 14.0) < 1.0;
			bool seam_x = mod(across, 31.0) < 1.0;
			if ((seam_x || seam_y) && !worn) rock *= 0.62;
			else if (mod(w.y + 3.0, 14.0) < 2.0 && !worn) rock *= 1.14;
			if (soft) {
				// Crumbly earth: lumps with dark cracks running between them.
				float lump = blobs(w * 0.16 + 3.0), seam = abs(blobs(w * vec2(0.09, 0.12) + 40.0) - 0.5);
				rock = mix(earth[0].rgb, earth[1].rgb, clamp(floor((lump * 0.8 + grit * 0.45) * 4.0) / 4.0, 0.0, 1.0));
				if (seam < 0.022) rock *= 0.45;
				if (grit > 0.985) rock = sands[2].rgb * 0.8;
			}
			vec2 normal = vec2(float(left < right ? -1 : right < left ? 1 : 0) * float(REACH - min(left, right)),
				float(up < down ? -1 : down < up ? 1 : 0) * float(REACH - min(up, down)));
			normal = length(normal) > 0.0 ? normalize(normal) : vec2(0.0, -1.0);
			float facing = dot(normal, vec2(0.50, -0.86));
			vec3 light = day * (0.74 + 0.30 * facing);
			light += lamplight(vec2(c), normal, 0.35) * 0.80;
			vec3 color = rock * light;
			color = mix(color, inside_color.rgb * (0.62 + 0.16 * float(tone)) * ((seam_x || seam_y) && !worn ? 0.78 : 1.0), smoothstep(0.05, 0.85, inside) * (soft ? 0.55 : 1.0));
			// Deep in it lie big old blocks, or beds of stone with things caught in them.
			if (inside > 0.55 && !soft) {
				float deep = smoothstep(0.55, 1.0, inside);
				vec2 big = worn ? vec2(0.0) : vec2(floor((w.x + mod(floor(w.y / 28.0), 2.0) * 31.0) / 62.0), floor(w.y / 28.0));
				float shade = worn ? floor(blobs(vec2(w.x * 0.022, (w.y + sway * 1.6) * 0.085)) * 5.0) / 5.0 : hash(big + 3.0);
				color += stones[1].rgb * day * 0.17 * (shade - 0.30) * deep;
				if (worn) {
					// Pebbles, bones and shells.
					vec2 cell = floor(w / 17.0);
					vec2 at = mod(w, 17.0) - vec2(5.0 + 7.0 * hash(cell), 5.0 + 7.0 * hash(cell + 9.0));
					float kind = hash(cell + 21.0), far = length(at * vec2(1.0, 1.5));
					float r = 2.0 + 3.0 * hash(cell + 33.0);
					if (kind > 0.80 && far < r) color += stones[2].rgb * day * (at.y < -r * 0.25 ? 0.24 : 0.11) * deep;
					else if (kind < 0.05 && far < 5.5 && mod(far + atan(at.y, at.x) * 0.48, 2.6) < 1.1) color += stones[3].rgb * day * 0.20 * deep;
				} else if (hash(big + 11.0) > 0.93) {
					// Now and then a block has their sign on it.
					vec2 at = vec2(mod(w.x + mod(floor(w.y / 28.0), 2.0) * 31.0, 62.0) - 31.0, mod(w.y, 28.0) - 14.0);
					float r = length(at);
					if (abs(r - 8.0) < 0.8 || abs(r - 4.5) < 0.7 || r < 1.2) color += stones[2].rgb * day * 0.22 * deep;
				}
			}
			// Built floors have a lip of paving, and built ceilings a row of teeth.
			if (!worn && !soft && up >= 2 && up <= 5 && min(left, right) > 1) {
				bool joint = mod(w.x + hash(vec2(floor(w.y / 40.0), 2.0)) * 30.0, 16.0) < 1.0;
				if (up <= 4) color = mix(color, stones[2].rgb * light * (up == 2 ? 0.95 : 0.74), joint ? 0.0 : 0.55);
				else color *= 0.50;
			} else if (!worn && !soft && down >= 1 && down <= 4 && up > 6 && min(left, right) > 2) {
				if (down == 4) color *= 0.55;
				else if (mod(w.x, 6.0) < 3.0) color = mix(color, stones[1].rgb * light, 0.55);
			}
			if (up == 1) color = mix(color, sunlit.rgb * day, 0.80);
			else if (right == 1) color = mix(color, sunlit.rgb * day, 0.42);
			else if (left == 1 || down == 1) color *= 0.72;
			// Blown sand lying on top.
			float drift = blobs(vec2(w.x * 0.06, 20.0)) * 5.2 - 1.6 + grit * 0.9;
			if (float(up) <= drift && up > 0) color = mix(sands[2].rgb, sands[3].rgb, up == 1 ? 0.8 : grit * 0.4) * day * drifts + color * (1.0 - drifts);
			// Moss: a thick coat on top of things that runs down their sides in tongues.
			float lush = blobs(vec2(w.x * 0.035, floor(w.y / 30.0) * 9.0 + 70.0)) + mossy * 0.75 - 0.72;
			float coat = lush > 0.0 && !soft ? 1.5 + lush * 7.0 + (blobs(vec2(w.x * 0.30, 60.0)) - 0.4) * 7.0 : 0.0;
			float creep = lush > 0.1 ? (blobs(w * vec2(0.3, 0.10) + 80.0) - 0.45) * 8.0 * mossy : 0.0;
			float under = max(up < REACH ? coat - float(up) : -1.0, min(left, right) < REACH ? creep - float(min(left, right)) : -1.0);
			if (coat > 0.0 && under >= 0.0) {
				float clump = blobs(w * vec2(0.34, 0.5) + 11.0) * 0.7 + grit * 0.3;
				int leaf = int(clamp(floor(clump * 3.2 + (up == 1 ? 1.2 : up == 2 ? 0.5 : -0.4)), 0.0, 3.0));
				color = moss[leaf].rgb * (0.80 + 0.35 * step(1.0, under));
				color += color * lamplight(vec2(c), vec2(0.0, -1.0), 0.5) * 0.7;
			}
			result = vec4(color, 1.0);
		} else {
			m = 0;
		}
	} else if (m == 2 || m == 4) {
		int depth = 8;
		for (int k = 7; k >= 1; k--) {
			int over = mat(c - ivec2(0, k));
			if (over != 2 && over != 4 && over != 1) depth = k;
		}
		float deep = float(depth - 1) / 7.0;
		float ripple = blobs(vec2(w.x * 0.07, w.y * 0.32 + blobs(w * 0.05) * 3.0));
		// Every grain has a shade of its own.
		int tone = int(clamp(floor(grit * 1.5 + ripple * 2.3 - deep * 0.6), 0.0, 3.0));
		vec3 color = sands[tone].rgb;
		if (depth == 1) color = mix(color, sands[3].rgb, 0.55);
		vec3 light = mix(day, vec3(0.94, 0.80, 0.70), 0.6) * mix(1.05, 0.62, deep);   // sand keeps some of the day's warmth
		light += lamplight(vec2(c), vec2(0.0, -1.0), 0.6) * mix(0.50, 0.26, deep);
		if (depth == 1) light *= 1.08;
		if (m == 4) color *= vec3(0.60, 0.53, 0.54);
		color *= light;
		// Now and then a grain catches the light.
		if (grit > 0.994) color += sands[3].rgb * light * (0.5 + 0.5 * sin(TIME * 2.0 + w.x * 1.7 + w.y));
		if (m == 4 && grit > 0.93) color += 0.20;
		result = vec4(color, 1.0);
	} else if (m == 3) {
		int depth = 24;
		for (int k = 23; k >= 1; k--) {
			if (mat(c - ivec2(0, k)) == 0) depth = k;
		}
		float deep = float(depth) / 24.0;
		float t = floor(TIME * 8.0) / 8.0;
		float light = blobs(vec2(w.x * 0.13 + t * 0.5, w.y * 0.22 - t * 0.35)) * blobs(vec2(w.x * 0.11 - t * 0.45, w.y * 0.19));
		vec3 color = mix(vec3(0.27, 0.60, 0.60), vec3(0.09, 0.28, 0.37), deep) * (0.9 + 0.2 * floor(grit * 3.0) / 2.0);
		color += vec3(0.12, 0.30, 0.28) * smoothstep(0.34, 0.5, light) * (1.0 - deep * 0.7);
		float alpha = mix(0.72, 0.86, deep);
		if (depth == 1) {
			// A bright line on top of a pool; drops in the air are just pale blue.
			bool pool = mat(c + ivec2(0, 1)) != 0;
			color = pool ? vec3(0.80, 0.96, 0.90) : mix(vec3(0.30, 0.66, 0.70), vec3(0.55, 0.86, 0.88), grit);
			alpha = pool ? 0.95 : 0.85;
		}
		color += color * lamplight(vec2(c), vec2(0.0, -1.0), 0.7) * 0.5;
		result = vec4(color, alpha);
	}
	if (m == 6) {
		// Glass: you see through it, with bright edges and slanting glints.
		int up = 5, side = 5, down = 5;
		for (int k = 4; k >= 1; k--) {
			if (mat(c - ivec2(0, k)) != 6) up = k;
			if (mat(c + ivec2(0, k)) != 6) down = k;
			if (mat(c + ivec2(k, 0)) != 6 || mat(c - ivec2(k, 0)) != 6) side = k;
		}
		vec3 color = mix(vec3(0.42, 0.72, 0.66), vec3(0.62, 0.80, 0.62), blobs(w * 0.08));
		float alpha = 0.42;
		float glint = mod(w.x + w.y, 23.0);
		if (glint < 3.0 || (glint > 5.0 && glint < 6.0)) { color += 0.22; alpha = 0.6; }
		if (up == 1) { color = vec3(0.90, 1.0, 0.92); alpha = 0.95; }
		else if (down == 1) { color = vec3(0.22, 0.46, 0.46); alpha = 0.85; }
		else if (side == 1) { color = vec3(0.70, 0.94, 0.86); alpha = 0.8; }
		if (grit > 0.965) { color = vec3(1.0); alpha = 0.75; }  // tiny bubbles
		color += color * lamplight(vec2(c), vec2(0.0, -1.0), 0.6) * 0.5;
		result = vec4(color, alpha);
	}
	float beat = floor(TIME * 12.0);
	if (m == 8) {
		// Planks, bound with bronze.
		bool gap = mod(w.y, 5.0) < 1.0;
		float grain = blobs(vec2(w.x * 0.10, floor(w.y / 5.0) * 7.0 + w.y * 0.7));
		vec3 color = mix(vec3(0.27, 0.16, 0.12), vec3(0.52, 0.34, 0.21), floor(grain * 4.0) / 4.0 + grit * 0.15) * day;
		if (gap) color *= 0.5;
		if (mat(c - ivec2(0, 1)) != 8) color *= 1.35;
		result = vec4(color, 1.0);
	} else if (m == 9) {
		float t = floor(TIME * 6.0) / 6.0;
		float sheen = blobs(vec2(w.x * 0.08 + t * 0.25, w.y * 0.22));
		vec3 color = mix(vec3(0.085, 0.060, 0.115), vec3(0.17, 0.12, 0.20), sheen);
		color += vec3(0.16, 0.07, 0.20) * step(0.68, sheen) + vec3(0.02, 0.10, 0.10) * step(sheen, 0.25);
		if (mat(c - ivec2(0, 1)) == 0) color = vec3(0.52, 0.42, 0.60);
		result = vec4(color, 0.95);
	} else if (m == 10) {
		float lick = hash(w + beat * 3.7);
		vec3 color = lick > 0.72 ? vec3(1.0, 0.95, 0.62) : lick > 0.36 ? vec3(1.0, 0.66, 0.20) : vec3(0.92, 0.32, 0.10);
		result = vec4(color, 0.95);
	} else if (m == 11) {
		float t = floor(TIME * 7.0) / 7.0;
		float flow = blobs(vec2(w.x * 0.075 + t * 0.10, w.y * 0.13 - t * 0.05)) * 0.7 + blobs(w * 0.24 + t * 0.3) * 0.3;
		vec3 color = flow > 0.62 ? vec3(1.0, 0.86, 0.42) : flow > 0.48 ? vec3(1.0, 0.56, 0.16) : flow > 0.34 ? vec3(0.88, 0.28, 0.08) : vec3(0.52, 0.13, 0.08);
		if (mat(c - ivec2(0, 1)) == 0) color = vec3(1.0, 0.82, 0.42);
		result = vec4(color, 1.0);
	} else if (m == 12) {
		float t = floor(TIME * 10.0) / 10.0;
		float wisp = blobs(vec2(w.x * 0.10 + sin(w.y * 0.08 + t) * 0.6, w.y * 0.09 + t * 0.9));
		float wisp2 = blobs(vec2(w.x * 0.17 - t * 0.2, w.y * 0.15 + t * 1.4) + 30.0);
		vec3 color = mix(vec3(0.27, 0.22, 0.66), vec3(0.50, 0.74, 1.0), smoothstep(0.35, 0.75, wisp * 0.6 + wisp2 * 0.4));
		if (hash(w + floor(TIME * 3.0)) > 0.985) color = vec3(1.0);
		if (mat(c + ivec2(0, 1)) == 0 || mat(c - ivec2(0, 1)) == 0) color = vec3(0.80, 0.86, 1.0);
		result = vec4(color, 0.80);
	} else if (m == 13) {
		result = vec4(vec3(0.80, 0.86, 0.88) * day, 0.16 + 0.22 * hash(w + floor(TIME * 8.0)));
	} else if (m == 14) {
		// Leaves catch the light on top; here and there one glows.
		bool top = mat(c - ivec2(0, 1)) != 14;
		vec3 color = mix(vec3(0.10, 0.22, 0.16), vec3(0.30, 0.50, 0.28), floor(grit * 3.0) / 3.0);
		if (top) color = vec3(0.48, 0.68, 0.36);
		if (hash(w + 5.0) > 0.985) color = vec3(0.72, 1.0, 0.86);
		color *= day;
		result = vec4(color, 1.0);
	} else if (m == 15) {
		result = vec4(mix(vec3(1.0, 0.55, 0.18), vec3(1.0, 0.94, 0.70), hash(w + beat)), 1.0);
	} else if (m == 16) {
		// Obsidian: black glass in sharp flat facets, still hot where lava lies under it.
		float facet = hash(vec2(floor((w.x + w.y * 0.7) / 6.0), floor((w.x * 0.5 - w.y) / 4.0)));
		vec3 color = facet > 0.72 ? vec3(0.30, 0.25, 0.42) : facet > 0.36 ? vec3(0.17, 0.14, 0.26) : vec3(0.10, 0.08, 0.17);
		if (grit > 0.975) color = vec3(0.62, 0.56, 0.80);
		if (!hard(mat(c - ivec2(0, 1)))) color = vec3(0.60, 0.54, 0.78);
		float heat = 0.0;
		for (int k = 1; k <= 2; k++) if (mat(c + ivec2(0, k)) == 11) heat = max(heat, 1.2 - float(k) * 0.45);
		color = mix(color, vec3(0.85, 0.26, 0.10), heat * (0.45 + 0.30 * step(0.6, facet)));
		color += color * lamplight(vec2(c), vec2(0.0, -1.0), 0.5) * 0.4;
		result = vec4(color, 1.0);
	}
	if (m == 0) {
		// Soft shade where stone overhangs.
		float shade = 0.0;
		for (int k = 1; k <= 7; k++) {
			float left_over = 1.0 - float(k) / 8.0;
			if (rocky(c - ivec2(0, k))) shade = max(shade, 0.42 * left_over);
			if (k <= 4 && (rocky(c - ivec2(k, 0)) || rocky(c + ivec2(k, 0)))) shade = max(shade, 0.24 * left_over);
		}
		result = vec4(0.03, 0.05, 0.11, shade * 0.9);
		// Broken rock hanging under ledges and crusted on walls. Only for looks:
		// you pass right through it.
		int hang = int(floor(blobs(vec2(w.x * 0.34, floor(w.y / 24.0) * 5.0)) * 5.6 - 1.0));
		int crust = int(floor(blobs(vec2(floor(w.x / 24.0) * 5.0, w.y * 0.23)) * 4.4 - 1.2));
		for (int k = 1; k <= 6; k++) {
			bool under = k <= hang && mat(c - ivec2(0, k)) == 1;
			bool beside = k <= crust && (mat(c - ivec2(k, 0)) == 1 || mat(c + ivec2(k, 0)) == 1) && mat(c + ivec2(0, 3)) != 1;
			if (under || beside) {
				vec3 rock = stones[int(clamp(floor(grit * 2.6), 0.0, 1.0))].rgb * day * (0.62 - 0.05 * float(k));
				rock += rock * lamplight(vec2(c), vec2(0.0, 1.0), 0.5) * 0.6;
				if (mossy > 0.0 && blobs(w * vec2(0.09, 0.05) + 33.0) < mossy * 0.75) rock = moss[int(clamp(floor(grit * 2.7), 0.0, 2.0))].rgb * (0.9 - 0.06 * float(k));
				result = vec4(rock, 1.0);
				break;
			}
		}
	}
	COLOR = result;
}
