shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;
#include "commun.gdshaderinc"
// Fresques, affiches, enseignes, taches et vitres sales.
uniform sampler2D planche : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec4 teinte;
varying float jour;
varying float ao;
varying vec3 rebond;

void vertex() {
	teinte = vec4(CUSTOM0.rgb * 1.3, CUSTOM0.a);
	jour = CUSTOM1.r;
	vec3 l = COLOR.rgb;
	l *= l; l = l * l * 8.0;
	float li = dot(l, vec3(0.3, 0.55, 0.15));
	ao = clamp(li / 0.65, 0.0, 1.0);
	rebond = g_rebond * l / (0.35 + 0.65 * li);
}

void fragment() {
	vec4 t = texture(planche, UV);
	vec3 a = t.rgb * teinte.rgb;
	ALBEDO = a;
	ALPHA = t.a * teinte.a;
	// les vitres occupent la case (3 à 5, 4) de la planche : elles brillent
	bool vitre = UV.y > 0.25 && UV.y < 0.3125 && UV.x > 0.375 && UV.x < 0.75;
	ROUGHNESS = vitre ? 0.08 : 0.8;
	SPECULAR = vitre ? 0.6 : 0.3;
	if (vitre) ALPHA *= 0.62;
	AO = ao;
	EMISSION = a * jour * 5.0 + a * rebond;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
