shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "commun.gdshaderinc"
// Feuillages des arbres : normales de houppier, lumière au travers des feuilles, vent, teinte propre à chaque arbre.
uniform sampler2D planche : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float portee = 0.0;      // au-delà, la silhouette prend le relais
varying vec4 teinte;
varying float ao;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	if (portee > 0.0) {
		vec3 e = o - g_oeil;
		if (dot(e, e) > portee * portee) { VERTEX = vec3(0.0, -400.0, 0.0); }
	}
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = CUSTOM0.a;
	float h = clamp((p.y - o.y) * 0.08, 0.0, 1.4);
	float a = g_temps * (0.9 + g_vent * 0.8) + o.x * 0.13 + o.z * 0.17;
	p.xz += h * h * (0.05 + g_vent * 0.32) * vec2(sin(a) + 0.35 * sin(a * 2.3), 0.6 * cos(a * 0.81));
	float b = g_temps * (2.2 + g_vent * 3.0) + p.x * 1.7 + p.z * 1.3 + p.y;
	p += k * (0.05 + g_vent * 0.16) * vec3(sin(b), 0.6 * sin(b * 1.3), cos(b * 0.9));
	vec3 d = p - g_drone.xyz;
	float f = g_drone.w * k * exp(-dot(d, d) * 0.16);
	p += normalize(d + 1e-3) * f * (0.7 + 0.35 * sin(g_temps * 31.0 + p.x * 9.0));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	float r = fract(sin(dot(floor(o.xz * 3.0), vec2(12.99, 78.23))) * 43758.5);
	teinte = vec4(CUSTOM0.rgb * 1.3 * mix(vec3(0.82, 0.90, 0.80), vec3(1.22, 1.08, 0.92), r), k);
	vec3 l = COLOR.rgb;
	l *= l; l = l * l * 8.0;
	ao = clamp(dot(l, vec3(0.3, 0.55, 0.15)) / 0.55, 0.0, 1.0);
	ao = 0.25 + 0.75 * ao;
}

void fragment() {
	vec4 t = texture(planche, UV);
	float net = fwidth(t.a) + 1e-3;
	ALPHA = clamp((t.a - 0.36) / net + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 a = t.rgb * teinte.rgb * 1.15;
	ALBEDO = a * mix(1.0, 0.72, g_mouille);
	ROUGHNESS = mix(0.72, 0.42, g_mouille);
	SPECULAR = 0.22;
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
	BACKLIGHT = a * vec3(0.75, 0.80, 0.35);
}
