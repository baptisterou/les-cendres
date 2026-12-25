shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
// Bulle de savon : bord irisé, coeur presque invisible, un reflet.
uniform float force = 1.0;
void fragment() {
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 iris = 0.5 + 0.5 * cos(6.283 * (f * 1.3 + vec3(0.0, 0.33, 0.67)) + TIME * 0.8 + NORMAL.y * 2.0);
	float r = smoothstep(0.93, 0.97, dot(NORMAL, normalize(vec3(-0.45, 0.55, 0.7))));
	ALBEDO = mix(vec3(0.75, 0.95, 1.0), iris, 0.45) + r;
	ALPHA = clamp(pow(f, 2.2) * 0.95 + 0.10 + r * 0.8, 0.0, 1.0) * force;
}
