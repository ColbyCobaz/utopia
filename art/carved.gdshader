// Old carved stone and wood that stands behind you: takes the color it's drawn in, adds
// grain and wear, and lights it with the lamps nearby.
shader_type canvas_item;
#include "noise.gdshaderinc"

uniform vec4 fog = vec4(0.8, 0.7, 0.5, 1.0);
uniform vec4 lights[16];
uniform vec4 light_colors[16];
uniform int light_count = 0;
varying vec2 px;

void vertex() {
	px = VERTEX;
}

void fragment() {
	vec2 p = floor(px);
	float grit = hash(p);
	vec3 light = vec3(0.40) + fog.rgb * 0.45;
	for (int k = 0; k < light_count; k++) {
		float fade = max(1.0 - length(lights[k].xy - p) / lights[k].z, 0.0);
		light += light_colors[k].rgb * fade * fade * lights[k].w * 0.85;
	}
	// Worn in patches with clean edges, not grain by grain.
	float wear = blobs(p * 0.09) * 0.65 + blobs(p * vec2(0.05, 0.16) + 20.0) * 0.35 + (grit - 0.5) * 0.03;
	COLOR.rgb *= light * (0.80 + 0.13 * floor(wear * 4.0));
}
