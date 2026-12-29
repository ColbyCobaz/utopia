// The last touch: the light. Where there is none everything sinks into deep blue; close to
// a lamp colors burn, and right at it they turn white. In between, the light falls in a few
// flat steps with crisp edges. There are dots only where two steps meet.
shader_type canvas_item;
#include "noise.gdshaderinc"
uniform vec2 view;                         // where the screen is in the room
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float glow = 0.55;
uniform float edges = 0.5;
// The light in the air: worked out in native/sand.c, one dot for every 2 x 2 pixels.
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform vec2 light_corner;                 // where the screen's corner is in it, in pixels
uniform vec2 light_size = vec2(384.0, 244.0);
uniform vec3 dark = vec3(0.4);             // how bright it is where no light gets to

uniform vec3 night : source_color = vec3(0.045, 0.070, 0.135);   // the darkest it ever gets
uniform float power = 1.05;                // how strong lamps are
uniform float relief = 0.4;                // how much bumps catch the light
uniform float haze = 0.02;                // how well you see light in the air
uniform float steps = 5.0;                 // fewer = bigger patches of light
uniform float dotted = 0.0;               // how wide the dotted edges are (0 = none)
uniform float rich = 1.08;                 // how strong colors are

// 0 to 1, in the pattern that makes even dots.
float dots(vec2 at) {
	ivec2 p = ivec2(mod(at, 4.0));
	int x = p.x ^ p.y;
	return (float(((x & 1) << 3) | ((p.y & 1) << 2) | (x & 2) | ((p.y & 2) >> 1)) + 0.5) / 16.0;
}

float grey_at(vec2 uv) { return dot(texture(screen, uv).rgb, vec3(0.3, 0.59, 0.11)); }
float light_at(vec2 at) { return dot(texture(light_map, at / light_size).rgb, vec3(0.34)); }

vec3 bright(vec2 uv) {
	vec3 c = texture(screen, uv).rgb;
	float most = max(c.r, max(c.g, c.b));
	return c * smoothstep(0.97, 1.0, most) * smoothstep(0.80, 0.95, dot(c, vec3(0.34, 0.33, 0.33)));
}

void fragment() {
	vec3 color = texture(screen, SCREEN_UV).rgb;
	vec2 at = SCREEN_UV / SCREEN_PIXEL_SIZE;
	vec3 shine = texture(light_map, (at + light_corner) / light_size).rgb * 2.0;
	// Paint gets a shape: what's lighter counts as higher, and the side of a bump that faces
	// the lamp is a step brighter than the side that doesn't. Only real edges count, not grain.
	vec2 px = SCREEN_PIXEL_SIZE, m = at + light_corner;
	float l = grey_at(SCREEN_UV - vec2(px.x, 0.0)) + grey_at(SCREEN_UV - vec2(px.x * 2.0, 0.0)), r = grey_at(SCREEN_UV + vec2(px.x, 0.0)) + grey_at(SCREEN_UV + vec2(px.x * 2.0, 0.0));
	float u = grey_at(SCREEN_UV - vec2(0.0, px.y)) + grey_at(SCREEN_UV - vec2(0.0, px.y * 2.0)), d = grey_at(SCREEN_UV + vec2(0.0, px.y)) + grey_at(SCREEN_UV + vec2(0.0, px.y * 2.0));
	vec2 slope = vec2(r - l, d - u) * 0.5;
	vec2 toward = vec2(light_at(m + vec2(6.0, 0.0)) - light_at(m - vec2(6.0, 0.0)), light_at(m + vec2(0.0, 6.0)) - light_at(m - vec2(0.0, 6.0)));
	float facing = -dot(slope, toward / (length(toward) + 0.03));
	facing = sign(facing) * smoothstep(0.045, 0.14, abs(facing)) * relief;
	float level = max(shine.r, max(shine.g, shine.b));
	float high = sqrt(level) * steps + 0.35;
	// Edges that wobble a little, instead of perfect rings.
	// Where the light is the same all over there are no edges, so nothing to break up.
	float uneven = smoothstep(0.015, 0.07, length(toward));
	vec2 spot = floor(at) + view;
	high += ((blobs(spot * 0.11) - 0.5) * 0.30) * min(high * 0.4, 1.0) * uneven;
	high += facing * 0.9 * min(high * 0.5, 1.0);
	float flat_part = floor(high), rest = high - flat_part;
	float stepped = (flat_part + uneven * step(1.0 - dotted, rest + dotted * (dots(spot) - 1.0))) / steps;
	shine *= stepped * stepped / max(level, 0.001);
	// Light turns bluer as it gets weaker.
	shine *= mix(vec3(0.62, 0.92, 1.12), vec3(1.04, 1.0, 0.94), smoothstep(0.05, 0.75, stepped));
	float grey = dot(color, vec3(0.3, 0.59, 0.11));
	// In the dark you mostly see shapes, not colors.
	// Sand and rust stay warm even there.
	float warm = clamp((color.r - color.b) * 2.2, 0.0, 1.0);
	vec3 shadow = mix(vec3(grey), color, 0.9) * mix(dark, vec3(1.12, 0.92, 0.84) * dot(dark, vec3(0.34)), warm * 0.85);
	color = shadow + color * min(shine * power, vec3(1.12));
	color = night * (1.0 - color * 0.8) * 0.5 + color;
	color += shine * haze;             // the air near a lamp
	// Only pale things in pale light burn to white: lava, fire and you keep your colors.
	float hot = min(shine.r, min(shine.g, shine.b)) * max(color.r, max(color.g, color.b));
	color = mix(color, vec3(1.0, 1.0, 0.94), smoothstep(0.7, 1.8, hot) * smoothstep(0.60, 0.95, grey) * 0.5);
	color = max(mix(vec3(dot(color, vec3(0.3, 0.59, 0.11))), color, rich), vec3(0.0));
	vec3 sum = vec3(0.0);
	for (int ring = 1; ring <= 3; ring++) {
		float far = float(ring) * float(ring) * 1.2;
		for (int k = 0; k < 8; k++) {
			float turn = (float(k) + float(ring) * 0.5) * 0.7854;
			sum += bright(SCREEN_UV + vec2(cos(turn), sin(turn)) * far * SCREEN_PIXEL_SIZE) / float(ring);
		}
	}
	color += sum / 14.7 * glow;
	vec2 off = (SCREEN_UV - 0.5) * vec2(1.05, 1.0);
	color *= mix(vec3(1.0), vec3(0.30, 0.38, 0.55), edges * smoothstep(0.34, 0.80, length(off)));
	// Shades that are nearly the same become the same: flat, clean patches.
	float most = max(color.r, max(color.g, color.b));
	float even = floor(sqrt(most) * 26.0 + 0.5) / 26.0;
	color *= even * even / max(most, 0.0001);
	COLOR = vec4(color, 1.0);
}
