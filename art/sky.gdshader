// The far dark of the cavern: sheets of dust, lit from a break in the roof.
shader_type canvas_item;
#include "noise.gdshaderinc"
#include "air.gdshaderinc"

uniform vec4 fog = vec4(0.8, 0.7, 0.5, 1.0);
uniform vec4 sun : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float drift = 0.0;
varying vec2 px;

void vertex() {
	px = VERTEX;
}

void fragment() {
	vec2 p = floor(px);
	vec3 color = air(fog.rgb, p / vec2(320.0, 180.0));
	// Long torn sheets of dust, all going the same way.
	float sheet = blobs(vec2((p.x + floor(drift * 0.8)) * 0.012, p.y * 0.055 + p.x * 0.004)) * 0.6 + blobs(vec2((p.x + floor(drift * 1.6)) * 0.03, p.y * 0.15 + p.x * 0.012)) * 0.4;
	sheet = floor(sheet * 4.0) / 4.0;   // thin clouds, in flat shapes
	// Daylight fanning down from the break, in a few soft rays.
	vec2 from = p - vec2(212.0, -46.0);
	float turn = from.x / max(from.y, 1.0);
	float rays = 0.25 * smoothstep(0.42, 0.75, blobs(vec2(turn * 9.0 + 4.0, drift * 0.02)));
	color += fog.rgb * sun.rgb * rays * exp(-length(from) * 0.011) * smoothstep(0.95, 0.1, abs(turn)) * 0.75;
	color *= 0.88 + 0.20 * sheet;
	float tall = floor(p.y / 14.0 + blobs(p * vec2(0.03, 0.1)) * 1.2) / 12.0;   // the sky gets lighter toward the ground, in bands
	color = fog.rgb * (0.62 + 0.42 * tall) * (0.90 + 0.18 * sheet);
	// Stars, some of them twinkling, and a thin moon.
	float star = hash(p + 3.0);
	if (star > 0.9965 && p.y < 130.0) {
		float shine = 0.35 + 0.65 * hash(p + 40.0);
		shine *= 0.75 + 0.25 * sin(TIME * (1.0 + hash(p) * 2.0) + p.x);
		color += vec3(0.75, 0.88, 1.0) * shine * (1.0 - p.y / 150.0) * 1.3;
	}
	float moon = length(p - vec2(268.0, 36.0));
	if (moon < 13.0) {
		float lit = length(p - vec2(263.0, 33.0));
		color = lit > 11.0 ? vec3(1.25, 1.35, 1.35) : mix(color, vec3(0.30, 0.38, 0.55), 0.35);
	}
	color += vec3(0.30, 0.42, 0.62) * 0.35 * floor(max(1.0 - moon / 60.0, 0.0) * 5.0) / 5.0;
	COLOR = vec4(color, 1.0);
}
