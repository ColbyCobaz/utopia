// Softens everything drawn so far, so far away things look out of focus.
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float size = 1.2;

void fragment() {
	vec2 s = SCREEN_PIXEL_SIZE * size;
	vec3 sum = texture(screen, SCREEN_UV).rgb * 2.0;
	for (int k = 0; k < 8; k++) {
		float turn = float(k) * 0.7854;
		sum += texture(screen, SCREEN_UV + vec2(cos(turn), sin(turn)) * s).rgb;
	}
	COLOR = vec4(sum / 10.0, 1.0);
}
