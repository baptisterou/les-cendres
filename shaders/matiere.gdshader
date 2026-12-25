shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, ambient_light_disabled;
// Matière commune : couleur par sommet peinte, relief de pinceau, lumière de ciel et de sol, liseré, reflets.
// COLOR.a = 1 - lumière propre. UV.x = souplesse au vent, UV.y = ombre douce cuite.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 lisere : source_color = vec3(1.0, 0.85, 0.7);
uniform vec3 amb_ciel : source_color = vec3(0.6, 0.7, 0.9);
uniform vec3 amb_sol : source_color = vec3(0.5, 0.35, 0.35);
uniform vec3 ref_haut : source_color = vec3(0.6, 0.8, 1.0);
uniform vec3 ref_bas : source_color = vec3(1.0, 0.7, 0.5);
uniform float force_lisere = 0.30;
uniform float rugosite = 0.85;
uniform float brillance = 0.25;
uniform float reflet = 0.0;
uniform float echelle = 0.35;
uniform float relief = 0.55;
uniform float caustique = 0.0;
uniform float vent = 0.0;
varying vec3 mp;
varying vec3 mn;
varying float ao;
void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.0));
	vec3 g = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = UV.x * vent;
	VERTEX.x += s * (sin(TIME * 1.7 + g.x * 0.7 + g.y * 0.5) * 0.6 + sin(TIME * 3.1 + g.x * 1.9) * 0.2);
	VERTEX.z += s * sin(TIME * 1.3 + g.x * 1.1) * 0.35;
	mp = g;
	mn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ao = UV.y;
}
void fragment() {
	// une seule projection, celle de la face
	vec3 w = abs(mn);
	float x = step(w.y, w.x) * step(w.z, w.x);
	float y = (1.0 - x) * step(w.z, w.y);
	vec2 p = mix(mix(mp.xy, mp.xz, y), mp.zy, x) * echelle;
	float h = texture(grain, p).r;
	float l = texture(grain, p * 0.17 + 0.37).r;
	vec3 c = COLOR.rgb;
	c *= 0.86 + 0.28 * h;
	c = mix(c, c * mix(vec3(0.86, 0.90, 1.08), vec3(1.14, 1.07, 0.92), l), 0.8);
	vec3 n = mn;
	if (relief > 0.0) {
		float hx = texture(grain, p + vec2(0.012, 0.0)).r - h;
		float hy = texture(grain, p + vec2(0.0, 0.012)).r - h;
		vec3 t = mix(mix(vec3(hx, hy, 0.0), vec3(hx, 0.0, hy), y), vec3(0.0, hy, hx), x);
		n = normalize(mn - t * relief * 3.2);
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 a = mix(amb_sol, amb_ciel, smoothstep(-0.7, 0.8, n.y));
	a = mix(a, vec3(dot(a, vec3(0.3, 0.5, 0.2))), 0.30) * 1.18 * ao;
	vec3 e = c * a + COLOR.rgb * (1.0 - COLOR.a) * 1.7;
	e += lisere * f * force_lisere * ao;
	if (reflet > 0.0) {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		vec3 env = mix(ref_bas, ref_haut, smoothstep(-0.25, 0.55, r.y));
		env += smoothstep(0.80, 0.90, dot(r, normalize(vec3(-0.5, 0.65, 0.6)))) * 0.9;
		e += env * reflet * (0.12 + 0.88 * f) * COLOR.a;
	}
	if (caustique > 0.0) {
		vec2 q = mp.xz * vec2(0.055, 0.10) + mp.y * vec2(0.03, 0.045);
		float k = texture(grain, q + TIME * vec2(0.013, 0.009)).r;
		float k2 = texture(grain, q * 1.31 - TIME * vec2(0.011, 0.015)).r;
		e += amb_ciel * c * pow(1.0 - abs(k - k2), 14.0) * caustique * (0.10 + 0.90 * clamp(n.y + 0.1, 0.0, 1.0)) * 2.4;
	}
	ALBEDO = c * mix(0.72, 1.0, ao);
	ROUGHNESS = rugosite;
	SPECULAR = brillance;
	EMISSION = e;
}
