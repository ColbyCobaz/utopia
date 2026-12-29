// A painted background layer. The painting is grey: this turns it into stone, roughs it up
// pixel by pixel, lights its edges from the sun and fades it into the dust.
shader_type canvas_item;
#include "noise.gdshaderinc"
#include "air.gdshaderinc"

uniform vec4 fog = vec4(0.8, 0.7, 0.5, 1.0);
uniform vec4 ink : source_color = vec4(0.3, 0.2, 0.18, 1.0);
uniform vec4 sand : source_color = vec4(0.9, 0.7, 0.4, 1.0);
uniform vec4 sun : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float fade = 0.3;    // how far it has faded into the dust
uniform float rough = 0.4;   // how strong the stone grain is
varying vec2 px;

void vertex() {
	px = VERTEX;
}

void fragment() {
	vec2 p = floor(px);
	vec2 one = TEXTURE_PIXEL_SIZE;
	vec4 paint = texture(TEXTURE, UV);
	float t = floor(TIME * 20.0) / 20.0;
	vec3 haze = air(fog.rgb, SCREEN_UV) * vec3(0.50, 0.56, 0.66);   // darker than the sky, so you see their shapes
	float low = smoothstep(0.45, 1.0, SCREEN_UV.y);
	vec3 color;
	if (paint.b > 0.9 && paint.r < 0.1) {
		// Sand falling: thin streaks at different speeds.
		float strand = hash(vec2(p.x, 3.0));
		float run = hash(vec2(p.x, floor((p.y - t * (70.0 + 60.0 * strand)) / 5.0)));
		color = mix(haze, mix(sand.rgb, sun.rgb, run * 0.6), 0.85 - fade * 0.7);
		float edge = min(texture(TEXTURE, UV + vec2(2.0, 0.0) * one).b, texture(TEXTURE, UV - vec2(2.0, 0.0) * one).b);
		if (strand < 0.18 || (edge < 0.9 && run < 0.55)) paint.a = 0.0;
	} else {
		float grey = paint.r * 2.0;   // 1 = plain stone
		// Grain: blotches, bands of old seabed, then single pixels, in a few flat shades.
		float grain = blobs(p * 0.12) * 0.50 + blobs(vec2(p.x * 0.02, p.y * 0.26)) * 0.50 + 0.06;
		grey *= 1.0 + (floor(grain * 5.0) / 5.0 - 0.45) * rough;
		float over = 1.0 - texture(TEXTURE, UV - vec2(0.0, 1.0) * one).a;
		float beside = 1.0 - texture(TEXTURE, UV + vec2(1.0, 0.0) * one).a;
		color = ink.rgb * grey * mix(vec3(1.0), fog.rgb * 2.4, 0.5);
		color += sun.rgb * (0.15 * over + 0.07 * beside) * (0.45 + 0.55 * hash(p + 9.0));
		// Dust hangs thickest at the bottom.
		color = mix(color, haze, clamp(fade + low * (0.10 + 0.30 * fade), 0.0, 1.0));
	}
	COLOR = vec4(color, paint.a);
}
