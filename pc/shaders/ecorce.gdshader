shader_type spatial;
#include "commun.gdshaderinc"
// Troncs et branches des arbres proches.
uniform sampler2DArray couleurs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float portee = 0.0;
varying vec4 teinte;
varying flat vec2 ids;
varying vec3 wp;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 e = o - g_oeil;
	if (portee > 0.0 && dot(e, e) > portee * portee) VERTEX = vec3(0.0, -400.0, 0.0);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp((p.y - o.y) * 0.08, 0.0, 1.4);
	float a = g_temps * (0.9 + g_vent * 0.8) + o.x * 0.13 + o.z * 0.17;
	p.xz += h * h * (0.05 + g_vent * 0.32) * vec2(sin(a) + 0.35 * sin(a * 2.3), 0.6 * cos(a * 0.81));
	wp = p;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	teinte = vec4(CUSTOM0.rgb * 1.3, CUSTOM0.a);
	ids = floor(CUSTOM1.rg * 255.0 + 0.5);
}
void fragment() {
	vec3 c = texture(couleurs, vec3(UV, ids.x)).rgb;
	vec3 m = texture(couleurs, vec3(UV * 0.8, ids.y)).rgb;
	float k = smoothstep(0.55, 0.75, teinte.a * 0.6 + 0.35 * sin(wp.y * 1.7 + wp.x * 0.9) * 0.5 + 0.25 * m.g);
	ALBEDO = mix(c * teinte.rgb, m * 0.8, k * 0.8) * mix(1.0, 0.65, g_mouille);
	ROUGHNESS = mix(0.95, 0.5, g_mouille);
	SPECULAR = 0.2;
	AO = 0.7;
}
