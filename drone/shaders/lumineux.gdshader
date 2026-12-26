shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
#include "commun.gdshaderinc"
// Tubes de néon, ampoules et fenêtres allumées ; quelques-uns grésillent.
varying vec3 wp;
varying vec3 co;
varying vec3 vue_n;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float g = 1.0;
	float h = fract(INSTANCE_CUSTOM.w * 7.31);
	if (h < 0.10) {
		float t = floor(g_temps * 14.0) + h * 900.0;
		g = step(0.35, fract(sin(t * 12.9898) * 43758.5)) * 0.85 + 0.15;
		g = mix(1.0, g, step(0.6, fract(g_temps * 0.13 + h * 50.0)));
	}
	co = INSTANCE_CUSTOM.rgb * g;
	vue_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float f = 0.75 + 0.5 * abs(dot(normalize(vue_n), v));
	vec3 c = co / max(g_expo, 0.6) * f;
	ALBEDO = avec_brume(c, wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy) * g_expo;
}
