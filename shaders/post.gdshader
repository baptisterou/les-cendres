// Étalonnage final : ombres froides, lumières chaudes, vignette, grain de film.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float vignette = 0.42;
uniform float grain = 0.035;
uniform float warmth = 1.0;
uniform float aberration = 0.0012;
uniform float saturation = 1.08;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	float r2 = dot(d, d);
	// Légère aberration chromatique sur les bords, comme une vieille optique.
	vec3 col;
	col.r = texture(screen_tex, uv + d * aberration * r2 * 8.0).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - d * aberration * r2 * 8.0).b;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 shadow_tint = vec3(0.86, 0.9, 1.08);
	vec3 light_tint = vec3(1.08, 1.0, 0.9);
	col *= mix(shadow_tint, light_tint, smoothstep(0.15, 0.7, lum) * warmth);
	// Contraste doux.
	col = mix(vec3(lum), col, saturation);
	col = (col - 0.5) * 1.06 + 0.5;
	float v = smoothstep(0.85, 0.2, r2 * 2.2 * vignette + 0.15);
	col *= mix(0.5, 1.0, v);
	col += (hash(uv * 1000.0 + fract(TIME * 7.0)) - 0.5) * grain;
	COLOR = vec4(col, 1.0);
}
