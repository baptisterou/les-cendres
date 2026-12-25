shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque;
uniform vec4 teinte : source_color = vec4(0.4, 1.0, 0.6, 0.6);
void fragment() {
	float l = 0.55 + 0.45 * clamp(dot(NORMAL, normalize(vec3(0.4, 0.8, 0.5))), 0.0, 1.0);
	ALBEDO = mix(pow(COLOR.rgb, vec3(1.55)), teinte.rgb, 0.55) * l * 1.3;
	ALPHA = teinte.a;
}
