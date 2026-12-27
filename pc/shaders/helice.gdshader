shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform vec3 led : source_color;
uniform float regime = 0.0;
void fragment() {
	vec2 u = UV * 2.0 - 1.0; float r = length(u); float a = atan(u.y, u.x);
	float p = pow(0.5 + 0.5 * cos(a * 3.0), mix(26.0, 1.2, clamp(regime * 1.6, 0.0, 1.0)));
	float d = smoothstep(1.0, 0.94, r) * smoothstep(0.08, 0.14, r);
	float bout = smoothstep(0.88, 0.96, r) * smoothstep(1.0, 0.97, r);
	ALBEDO = mix(vec3(0.05), led * 0.9, bout * 0.7);
	ALPHA = d * p * mix(0.85, 0.22, clamp(regime * 1.6, 0.0, 1.0)) + bout * 0.22;
}
