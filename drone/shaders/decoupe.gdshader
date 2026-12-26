shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "commun.gdshaderinc"
// Feuillage, grilles, rideaux : découpe nette, vent et souffle du drone.
uniform mediump sampler2D planche : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 wp;
varying vec3 teinte;
varying vec3 lum;
varying vec3 wn;
varying float jour;

void vertex() {
	vec3 p = VERTEX;
	float k = CUSTOM0.a;
	if (k > 0.004) {
		float a = g_temps * 1.6 + p.x * 0.31 + p.z * 0.23;
		p.xz += k * vec2(sin(a) + 0.4 * sin(a * 2.7 + p.y), 0.7 * cos(a * 0.83)) * 0.055;
		vec3 d = p - g_drone.xyz;
		float f = g_drone.w * k * exp(-dot(d, d) * 0.16);
		p += normalize(vec3(d.x, -0.35, d.z) + 1e-3) * f * (0.75 + 0.35 * sin(g_temps * 31.0 + p.x * 9.0));
	}
	VERTEX = p;
	wp = p;
	wn = NORMAL;
	teinte = CUSTOM0.rgb * 1.3;
	lum = decode(COLOR.rgb);
	jour = CUSTOM1.r;
}

void fragment() {
	vec4 t = texture(planche, UV);
	// on garde l'épaisseur des feuilles au loin
	float net = fwidth(t.a) + 1e-3;
	ALPHA = clamp((t.a - 0.42) / net + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 a = t.rgb * teinte;
	a = mix(vec3(dot(a, vec3(0.3, 0.55, 0.15))), a, 0.82) * 0.86;
	float contre = pow(max(dot(-v, soleil_dir), 0.0), 4.0);
	vec3 c = a * lum * (1.0 + contre * 0.7);
	c += a * lampes_mobiles(wp, normalize(v + wn * 0.3), v, 0.05);
	c = mix(c, t.rgb * 5.0, jour);
	ALBEDO = avec_brume(c, wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy) * g_expo;
}
