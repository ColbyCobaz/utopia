// The back wall of a cave: big rough facets, darker hollows between them, far-off spikes.
// It slides more slowly than the room, so it looks further away.
shader_type canvas_item;
#include "noise.gdshaderinc"

uniform vec4 tones[4] : source_color;   // dark to light
uniform vec2 view;
uniform vec2 size = vec2(320.0, 180.0);
varying vec2 px;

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

void fragment() {
	vec3 color = vec3(0.0);
	for (int layer = 0; layer < 2; layer++) {
		float slide = layer == 0 ? 0.55 : 0.28;
		vec2 p = floor(px - floor(view * slide)) + float(layer) * 300.0;
		vec2 bend = p + vec2(blobs(p * 0.03), blobs(p * 0.03 + 50.0)) * 26.0;
		vec2 here = facet(bend * vec2(0.022, 0.034) * (layer == 0 ? 1.5 : 1.0));
		vec2 above = facet((bend + vec2(2.0, -2.0)) * vec2(0.022, 0.034) * (layer == 0 ? 1.5 : 1.0));
		float light = 1.4 + (here.x - above.x) * 16.0 + (blobs(p * vec2(0.10, 0.22)) - 0.5) * 1.3 + (hash(p) - 0.5) * 0.08;
		light -= smoothstep(0.10, 0.0, here.y) * 1.3;
		float open = blobs(p * vec2(0.011, 0.016) + 7.0) * 0.7 + blobs(p * vec2(0.04, 0.05)) * 0.3;
		if (layer == 1 && open > 0.50) continue;   // a gap in the near wall: you see the far one
		if (layer == 1 && open > 0.475) light += 1.0;
		vec3 tone = tones[int(clamp(floor(light), 0.0, 3.0))].rgb;
		color = layer == 0 ? tone * 0.42 : tone * 0.80;
	}
	COLOR = vec4(color, 1.0);
}
