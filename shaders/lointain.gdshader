shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;
// Le lointain est rendu à part, en petit : agrandi ici, il devient naturellement flou, comme sur une photo.
uniform sampler2D image : source_color, filter_linear, repeat_disable;
uniform float flou = 1.0;
void fragment() {
	vec2 p = flou / vec2(textureSize(image, 0));
	vec3 c = texture(image, UV).rgb * 0.24;
	for (int i = 0; i < 4; i++) {
		vec2 d = vec2(float(i % 2) * 2.0 - 1.0, float(i / 2) * 2.0 - 1.0);
		c += texture(image, UV + d * p).rgb * 0.11;
		c += texture(image, UV + vec2(d.x + d.y, d.x - d.y) * p * 1.1).rgb * 0.08;
	}
	ALBEDO = c;
}
