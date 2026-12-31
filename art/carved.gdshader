// Old carved stone and wood that stands behind you: takes the color it's drawn in, and adds
// grain, wear, cracks, chipped edges and lamplight, so big flat shapes look like stone.
shader_type canvas_item;
#include "noise.gdshaderinc"

uniform vec4 fog = vec4(0.8, 0.7, 0.5, 1.0);
uniform vec4 hue : source_color = vec4(0.5, 0.5, 0.5, 1.0);   // the stone of this room
uniform vec4 moss : source_color = vec4(0.1, 0.3, 0.2, 1.0);
uniform float mossy = 0.0;
uniform vec4 lights[16];
uniform vec4 light_colors[16];
uniform int light_count = 0;
varying vec2 px;

void vertex() {
	px = VERTEX;
}

#define solid(uv) step(0.5, textureLod(TEXTURE, uv, 0.0).a)

void fragment() {
	vec2 p = floor(px);
	vec2 one = TEXTURE_PIXEL_SIZE;
	float grit = hash(p);
	vec4 paint = COLOR;
	bool story = paint.a > 0.5 && paint.a < 0.97;
	if (story) paint.a = 1.0;
	// Only big things: a line of writing or a tiny figure has to stay sharp.
	float left = solid(UV - vec2(one.x, 0.0)), right = solid(UV + vec2(one.x, 0.0));
	float up = solid(UV - vec2(0.0, one.y)), down = solid(UV + vec2(0.0, one.y));
	float thick = solid(UV + vec2(-6.0, 0.0) * one) + solid(UV + vec2(6.0, 0.0) * one)
		+ solid(UV + vec2(0.0, -6.0) * one) + solid(UV + vec2(0.0, 6.0) * one);
	bool edge = left + right + up + down < 3.5;
	if (paint.a > 0.5 && thick > 1.5 && !story) {
		if (edge && blobs(p * 0.23 + 60.0) > 0.70) paint.a = 0.0;   // chips
		// Stone takes on the color of the place it stands in. Gold and cloth keep theirs.
		float grey = dot(paint.rgb, vec3(0.3, 0.59, 0.11));
		float most = max(paint.r, max(paint.g, paint.b)), least = min(paint.r, min(paint.g, paint.b));
		float plain = 1.0 - smoothstep(0.38, 0.60, (most - least) / max(most, 0.01));
		paint.rgb = mix(paint.rgb, hue.rgb * grey * 1.9, 0.42 * plain);
		// Cracks that wander and stop.
		float line = abs(blobs(p * vec2(0.055, 0.040) + vec2(blobs(p * 0.21) * 0.7, 12.0)) - 0.5);
		float here = blobs(p * 0.022 + 90.0);
		if (line < 0.010 && here > 0.52) paint.rgb *= 0.48;
		else if (line < 0.024 && here > 0.54) paint.rgb *= 1.12;
		// The side toward the light is worn pale, the other lies in shadow.
		if (right < 0.5 || up < 0.5) paint.rgb = paint.rgb * 1.45 + 0.025;
		else if (left < 0.5 || down < 0.5) paint.rgb *= 0.62;
		// Green creeps in where it's damp.
		float damp = blobs(p * vec2(0.05, 0.025) + 140.0) + mossy * 0.8 - 0.86 + (blobs(p * 0.3) - 0.5) * 0.26 + (grit - 0.5) * 0.05;
		if (damp > 0.0 && grey > 0.17) paint.rgb = mix(paint.rgb, moss.rgb * (0.7 + 0.5 * grit), 0.62);
	}
	vec3 light = vec3(0.40) + fog.rgb * 0.45;
	for (int k = 0; k < light_count; k++) {
		float fade = max(1.0 - length(lights[k].xy - p) / lights[k].z, 0.0);
		light += light_colors[k].rgb * fade * fade * lights[k].w * 0.85;
	}
	// Worn in patches with clean edges, not grain by grain.
	float wear = blobs(p * 0.09) * 0.65 + blobs(p * vec2(0.05, 0.16) + 20.0) * 0.35 + (grit - 0.5) * 0.03;
	COLOR = vec4(paint.rgb * light * (0.76 + 0.16 * floor(wear * 4.0)), paint.a);
}
