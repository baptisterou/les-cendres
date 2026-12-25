shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Couleur par sommet, grain léger, liseré chaud. COLOR.a = 1 - lumière propre.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 lisere : source_color = vec3(1.0, 0.62, 0.55);
uniform float force_lisere = 0.16;
uniform float rugosite = 0.45;
uniform float brillance = 0.5;
uniform float allume = 1.0;
varying vec3 mp;
varying vec3 mn;
void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(1.55));
	mp = VERTEX;
	mn = NORMAL;
}
void fragment() {
	vec3 w = abs(mn);
	w /= (w.x + w.y + w.z + 0.001);
	float g = texture(grain, mp.zy * 0.5).r * w.x + texture(grain, mp.xz * 0.5).r * w.y + texture(grain, mp.xy * 0.5).r * w.z;
	float e = 1.0 - COLOR.a;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = COLOR.rgb * (0.9 + 0.2 * g);
	ROUGHNESS = rugosite;
	SPECULAR = brillance;
	EMISSION = COLOR.rgb * e * 1.9 * allume + lisere * f * force_lisere;
}
