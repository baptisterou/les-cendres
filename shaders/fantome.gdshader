shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 teinte : source_color = vec3(0.55, 0.9, 1.0);
void fragment() {
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = teinte;
	ALPHA = 0.10 + 0.55 * f * f;
}
