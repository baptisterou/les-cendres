shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "commun.gdshaderinc"
// Feuillage, herbes, grilles, rideaux : découpe nette, vent et souffle du drone.
uniform sampler2D planche : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float ciel = -1.0;
varying vec3 wp;
varying vec4 teinte;
varying float jour;
varying float ao;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = CUSTOM0.a;
	if (k > 0.004) {
		float a = g_temps * (1.2 + g_vent) + p.x * 0.31 + p.z * 0.23;
		p.xz += k * (0.4 + g_vent * 1.8) * vec2(sin(a) + 0.4 * sin(a * 2.7 + p.y), 0.7 * cos(a * 0.83)) * 0.075;
		vec3 d = p - g_drone.xyz;
		float f = g_drone.w * k * exp(-dot(d, d) * 0.16);
		p += normalize(vec3(d.x, -0.35, d.z) + 1e-3) * f * (0.75 + 0.35 * sin(g_temps * 31.0 + p.x * 9.0));
	}
	wp = p;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	teinte = vec4(CUSTOM0.rgb * 1.3, k);
	jour = CUSTOM1.r;
	vec3 l = COLOR.rgb;
	l *= l; l = l * l * 8.0;
	ao = clamp(dot(l, vec3(0.3, 0.55, 0.15)) / 0.65, 0.0, 1.0);
}

void fragment() {
	vec4 t = texture(planche, UV);
	float net = fwidth(t.a) + 1e-3;
	ALPHA = clamp((t.a - 0.42) / net + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 a = t.rgb * teinte.rgb * 0.92;
	ALBEDO = a * mix(1.0, 0.7, g_mouille * ao);
	ROUGHNESS = mix(0.75, 0.45, g_mouille * ao);
	SPECULAR = 0.25;
	AO = ao;
	BACKLIGHT = a * 0.55 * step(0.004, teinte.a);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	EMISSION = a * jour * 4.0;
}
