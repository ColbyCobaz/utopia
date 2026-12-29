// Lights you: the sun from the upper right, the color of the dusty air all round, plus every lantern, portal and glowing thing nearby. Light falls in steps, so it
// still looks like pixel art.
shader_type canvas_item;

uniform sampler2D cells : filter_nearest, repeat_disable;
uniform vec2 size = vec2(320.0, 180.0);
uniform vec4 fog = vec4(0.1, 0.2, 0.25, 1.0);

uniform sampler2D facing : filter_nearest, repeat_disable;
uniform vec2 corner;
uniform float flash = 0.0;
uniform float shade = 1.0;
uniform vec4 lights[16];
uniform vec4 light_colors[16];
uniform int light_count = 0;

int cell(vec2 at) {
	return int(texelFetch(cells, ivec2(clamp(at, vec2(0.0), size - 1.0)), 0).r * 255.0 + 0.5);
}

float steps(float amount, float count) {
	return floor(amount * count + 0.5) / count;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 one = TEXTURE_PIXEL_SIZE;
	vec2 at = corner + floor(UV / one);
	float up = step(0.5, texture(TEXTURE, UV - vec2(0.0, one.y)).a);
	float down = step(0.5, texture(TEXTURE, UV + vec2(0.0, one.y)).a);
	float left = step(0.5, texture(TEXTURE, UV - vec2(one.x, 0.0)).a);
	float right = step(0.5, texture(TEXTURE, UV + vec2(one.x, 0.0)).a);
	if (base.a < 0.5) {
		// A thin dark edge, so you stand out from the ruins.
		float edge = max(max(up, down), max(left, right));
		COLOR = vec4(0.030, 0.045, 0.095, edge * 0.90);
	} else {
		vec4 way = texture(facing, UV);
		vec3 normal = vec3(way.rg * 2.0 - 1.0, 0.0);
		normal.z = sqrt(max(1.0 - dot(normal.xy, normal.xy), 0.0));
		vec3 color = base.rgb;
		vec3 light = (vec3(0.60, 0.59, 0.64) + fog.rgb * (0.26 - 0.10 * normal.y)) * mix(0.75, 1.0, shade);
		float key = max(dot(normal, vec3(0.52, -0.66, 0.54)), 0.0);
		light += vec3(0.58, 0.50, 0.38) * steps(key, 4.0) * mix(0.35, 1.0, shade);
		vec3 shine = vec3(0.0);
		for (int k = 1; k < light_count; k++) {   // 0 is your own light
			vec2 to = lights[k].xy - at;
			float far = length(to);
			float fade = max(1.0 - far / (lights[k].z * 1.15), 0.0);
			float turned = max(dot(normal, normalize(vec3(to, 7.0))), 0.0);
			float amount = steps(fade * turned, 6.0) * lights[k].w;
			light += light_colors[k].rgb * amount * 0.8;
			shine += light_colors[k].rgb * amount * max(dot(normal.xy, to / max(far, 1.0)), 0.0) * 0.5;
		}
		// Never washed out: the last step (finish) lights you up as well.
		float close = 0.0;
		for (int k = 1; k < light_count; k++) close += max(1.0 - length(lights[k].xy - at) / lights[k].z, 0.0) * lights[k].w;
		float calm = 1.0 / (1.0 + 0.95 * min(close, 1.2));
		color *= min(light, vec3(1.22, 1.20, 1.18)) * calm;
		// Light catching the very edge of you.
		float rim = max(1.0 - up, 1.0 - right) * step(0.0, normal.x - normal.y);
		color += vec3(0.20, 0.22, 0.20) * rim * shade * calm;
		color += shine * (1.0 - up * down * left * right) * 0.7 * calm;
		color = mix(color, base.rgb * 1.08, way.b);
		if (cell(at) == 3) {
			color = mix(color * vec3(0.55, 0.85, 1.0), vec3(0.14, 0.38, 0.52), 0.34 * (1.0 - way.b * 0.7));
		}
		COLOR = vec4(mix(color, vec3(1.0), flash), 1.0);
	}
}
