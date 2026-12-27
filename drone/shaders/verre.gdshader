shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_mix, depth_draw_never;
#include "commun.gdshaderinc"
// Vitres entières (à briser) et éclats.
uniform float vie = 1.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn) * sign(dot(wn, v));
	vec3 r = reflect(-v, n);
	vec4 a = volume_a(wp + r * 4.0);
	float fr = 0.06 + 0.8 * pow(1.0 - max(dot(n, v), 0.0), 3.0);
	float raie = smoothstep(0.90, 1.0, sin((UV.x + UV.y * 0.6) * 7.0 + 0.6)) * 0.12;
	vec3 c = a.rgb * 2.0 + soleil_coul * a.a * pow(max(dot(r, soleil_dir), 0.0), 90.0) * 5.0 + horizon * 0.10;
	ALBEDO = (c + lampes_mobiles(wp, n, v, 2.0) * 0.3) * g_expo;
	ALPHA = clamp(fr + raie + 0.05, 0.0, 0.9) * vie;
}
