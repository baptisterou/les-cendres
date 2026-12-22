shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Couleur par sommet, grain peint en triplanaire, liseré de ciel. COLOR.a = 1 - lumière propre.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 lisere : source_color = vec3(1.0, 0.85, 0.7);
uniform float force_lisere = 0.35;
uniform float rugosite = 0.85;
uniform float brillance = 0.25;
uniform float echelle = 0.35;
varying vec3 mp;
varying vec3 mn;
void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.0));
	mp = VERTEX;
	mn = NORMAL;
}
void fragment() {
	vec3 w = abs(mn);
	w = w * w;
	w /= (w.x + w.y + w.z + 0.001);
	float g = texture(grain, mp.zy * echelle).r * w.x + texture(grain, mp.xz * echelle).r * w.y + texture(grain, mp.xy * echelle).r * w.z;
	vec3 c = COLOR.rgb;
	c *= 0.80 + 0.40 * g;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c;
	ROUGHNESS = rugosite;
	SPECULAR = brillance;
	EMISSION = COLOR.rgb * (1.0 - COLOR.a) * 1.6 + lisere * f * force_lisere;
}
