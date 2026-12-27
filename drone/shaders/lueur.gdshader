shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_add, depth_draw_never;
// Lumières pures : portes de course, cellules, halos, traînées.
uniform vec3 teinte : source_color = vec3(0.2, 1.0, 0.8);
uniform float force = 1.0;
uniform int genre = 0; // 0 uni, 1 halo rond, 2 anneau de porte, 3 traînée, 4 faisceau
uniform float phase = 0.0;
global uniform float g_temps;
varying vec4 coul;

void vertex() {
	coul = COLOR;
	if (genre == 1) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float a = 1.0;
	if (genre == 1) {
		float r = length(u);
		a = exp(-r * r * 5.0) * smoothstep(1.0, 0.7, r) + 0.7 * exp(-r * r * 60.0);
	} else if (genre == 2) {
		float d = max(abs(u.x), abs(u.y));
		float cad = smoothstep(0.86, 0.90, d) * smoothstep(1.0, 0.985, d);
		float coin = step(0.55, abs(u.x)) * step(0.55, abs(u.y));
		float bal = exp(-pow((fract(g_temps * 0.7 + phase) * 2.6 - 1.3 - u.y) * 7.0, 2.0));
		a = cad * (0.35 + 0.9 * coin) + 0.10 * bal + 0.05 * smoothstep(0.2, 0.95, d);
	} else if (genre == 3) {
		a = coul.a * (1.0 - abs(u.y)) ;
	} else if (genre == 4) {
		a = pow(1.0 - abs(u.x), 2.0) * smoothstep(0.0, 0.1, UV.y) * (1.0 - UV.y);
	}
	ALBEDO = teinte * force * a;
	ALPHA = clamp(a, 0.0, 1.0);
}
