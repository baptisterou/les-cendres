shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_mix, depth_draw_never;
#include "commun.gdshaderinc"
// Graffitis, taches, vitres sales, enseignes.
uniform mediump sampler2D planche : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 wp;
varying vec4 teinte;
varying vec3 lum;
varying vec3 wn;
varying float jour;

void vertex() {
	wp = VERTEX;
	wn = NORMAL;
	teinte = vec4(CUSTOM0.rgb * 1.3, CUSTOM0.a);
	lum = decode(COLOR.rgb);
	jour = CUSTOM1.r;
}

void fragment() {
	vec4 t = texture(planche, UV);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 a = t.rgb * teinte.rgb;
	vec3 c = a * (lum + lampes_mobiles(wp, wn * sign(dot(wn, v)), v, 0.3));
	c = mix(c, t.rgb * teinte.rgb * jour * 9.0, step(0.01, jour));
	ALBEDO = avec_brume(c, wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy) * g_expo;
	ALPHA = t.a * teinte.a;
}
