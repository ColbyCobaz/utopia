// The air round one of the Sand Mother's tears. Same pull as your violet portal, but
// stretched along the rip and rougher. The rip itself is drawn by rift.gd: this only
// bends what's round it.
shader_type canvas_item;
#include "noise.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float open = 1.0;
uniform float soon = 0.0;          // 1 when she's about to come through
uniform vec2 along = vec2(1.0, 0.0);
varying vec2 px;

void vertex() {
	px = VERTEX;
}

void fragment() {
	vec2 p = floor(px);
	float t = floor(TIME * 24.0) / 24.0;
	vec2 across = vec2(-along.y, along.x);
	// How far outside the rip we are, in pixels, more or less.
	vec2 q = vec2(dot(p, along), dot(p, across));
	q.x = sign(q.x) * max(abs(q.x) - 17.0 * open, 0.0);
	float r = length(q);
	float size = 6.0 * open;
	float reach = (27.0 + 3.0 * sin(t * 6.0)) * open;
	if (r > reach || r < size) discard;
	float near = 1.0 - (r - size) / max(reach - size, 0.1);
	float twist = near * near * (0.75 + 0.45 * soon);
	vec2 bent = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist))) * p * (1.0 + near * near * (0.40 + 0.25 * soon));
	vec3 color = texture(screen, SCREEN_UV + (floor(bent + 0.5) - p) * SCREEN_PIXEL_SIZE).rgb;
	color *= 1.0 - 0.40 * near * near;
	float turn = atan(p.y, p.x);
	float thread = blobs(vec2(turn * 2.546 + 8.0 + log(r + 1.0) * 5.0 + t * 4.0, log(r + 1.0) * 5.0 + t * (2.0 + soon * 3.0)));
	color += vec3(0.62, 0.36, 1.0) * smoothstep(0.58, 0.85, thread) * near * near * 0.34;
	color += vec3(0.40, 0.20, 0.85) * near * near * near * 0.12;
	COLOR = vec4(color, 1.0);
}
