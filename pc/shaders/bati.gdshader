shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "commun.gdshaderinc"
// Murs, sols, objets : deux matières qui se rongent, part de ciel calculée d'avance, pluie.
uniform sampler2DArray couleurs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray rugosites : filter_linear_mipmap, repeat_enable;   // rugosité mesurée des relevés, 0.5 = moyenne de la matière
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform sampler2D lumiere : filter_linear, repeat_disable, hint_default_white;
uniform float enduit = 0.0;    // 1 : chaque bâtiment tire sa couleur d'enduit au sort

global uniform sampler2D g_courant : filter_linear, repeat_disable;
global uniform float g_nuit;
uniform float glace = 0.0;   // le métal devient glace, là où la rouille ne l'a pas mangé
uniform float avance = 0.0;   // les chaussées passent devant le relief simplifié du lointain

varying vec3 wp;
varying vec3 wn;
varying vec3 wt;
varying vec4 teinte;
varying vec3 lum;
varying flat vec3 peint;

const vec3 CREPIS[10] = vec3[](vec3(0.85, 0.60, 0.34), vec3(0.75, 0.39, 0.21), vec3(0.60, 0.71, 0.60), vec3(0.85, 0.75, 0.54), vec3(0.45, 0.60, 0.71), vec3(0.79, 0.48, 0.45), vec3(0.67, 0.57, 0.30), vec3(0.57, 0.34, 0.25), vec3(0.89, 0.83, 0.71), vec3(0.34, 0.51, 0.45));
varying flat vec3 ids;
varying vec3 lp;
varying flat vec2 foyer;       // courant du quartier, graine du bâtiment

const float RUG[32] = float[](0.88, 0.90, 0.92, 0.55, 0.92, 0.28, 0.30, 0.55, 0.42, 0.85, 0.80, 0.42, 0.45, 0.95, 0.95, 0.98, 0.95, 0.92, 0.88, 0.95, 0.92, 0.35, 0.80, 0.45,
	0.80, 0.42, 0.75, 0.88, 0.92, 0.95, 0.60, 0.55);
const float MET[32] = float[](0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.25, 0.0, 0.55, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.6,
	0.0, 0.65, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);

vec3 decode(vec3 c) { c *= c; return c * c * 8.0; }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (avance > 0.0) {
		vec3 v = CAMERA_POSITION_WORLD - wp;
		float d = length(v);
		VERTEX += (inverse(MODEL_MATRIX) * vec4(v * avance * smoothstep(4.0, 220.0, d), 0.0)).xyz;
	}
	lp = VERTEX;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
	wt = MODEL_NORMAL_MATRIX * TANGENT;
	teinte = vec4(CUSTOM0.rgb * 1.3, CUSTOM0.a);
	ids = floor(CUSTOM1.rgb * 255.0 + 0.5);
	lum = COLOR.rgb;
	vec3 or = MODEL_MATRIX[3].xyz;
	foyer = vec2(textureLod(g_courant, or.xz / 6144.0 + 0.5, 0.0).r, fract(sin(dot(floor(or.xz), vec2(39.35, 11.13))) * 24634.63));
	peint = mix(vec3(0.8), CREPIS[int(fract(sin(dot(floor(or.xz), vec2(12.99, 78.23))) * 43758.5) * 9.999)], enduit);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < 0.0 && wp.y < -0.05) discard;   // sous la mer, rien ne passe dans le miroir de l'eau
	vec3 n0 = normalize(wn);
	vec3 t = normalize(wt - n0 * dot(wt, n0));
	vec3 b = -cross(n0, t);
	int ia = int(ids.x);
	int ib = int(ids.y);
	vec3 ca = texture(couleurs, vec3(UV, ids.x)).rgb;
	vec3 ra = texture(reliefs, vec3(UV, ids.x)).rgb;
	vec2 q = abs(n0.y) > 0.6 ? wp.xz : vec2(wp.x + wp.z * 0.83, wp.y);
	vec3 g1 = texture(bruit, q * 0.047).rgb;
	vec3 g2 = texture(bruit, q * 0.31 + 0.37).rgb;
	vec3 te = teinte.rgb;
	if (ia == 28) te *= peint * 1.25;
	ca *= te * (0.80 + 0.42 * g1.b);
	float rug = RUG[ia] * clamp(texture(rugosites, vec3(UV, ids.x)).r * 2.0, 0.45, 1.7);
	float met = MET[ia];
	if (teinte.a > 0.01) {
		vec2 uvb = UV * 0.83 + 0.31;
		vec3 cb = texture(couleurs, vec3(uvb, ids.y)).rgb;
		vec3 rb = texture(reliefs, vec3(uvb, ids.y)).rgb;
		float s = g1.r * 0.62 + g2.r * 0.30 + (rb.b - ra.b) * 0.10 + 0.04;
		float k = s - (1.0 - teinte.a) * 0.78 - 0.10;
		float m = smoothstep(0.0, 0.045, k);
		ca = mix(ca, cb, m) * (1.0 - 0.28 * smoothstep(0.06, 0.0, abs(k)));
		ra = mix(ra, rb, m);
		rug = mix(rug, RUG[ib] * clamp(texture(rugosites, vec3(uvb, ids.y)).r * 2.0, 0.45, 1.7), m);
		met = mix(met, MET[ib], m);
	}
	vec2 rn = ra.rg * 2.0 - 1.0;
	vec3 n = normalize(t * rn.x + b * rn.y + n0 * max(sqrt(max(0.0, 1.0 - dot(rn, rn))), 0.25));
	if (glace > 0.0) {
		float g = smoothstep(0.62, 0.50, g1.r * 0.6 + g2.r * 0.4) * (ia == 11 ? 1.0 : 0.0);
		ca = mix(ca, vec3(0.78, 0.86, 0.92), g);
		met = mix(met, 1.0, g);
		rug = mix(rug, 0.05 + 0.10 * g2.b, g);
		n = normalize(mix(n, n0, g * 0.97));
	}
	vec3 L = decode(ids.z > 0.5 ? textureLod(lumiere, UV2, 0.0).rgb : lum);
	float plein = mix(0.33, 1.0, n0.y * 0.5 + 0.5);
	float li = dot(L, vec3(0.3, 0.55, 0.15));
	float ciel = clamp(li / plein, 0.0, 1.0);
	// pluie : ce qui voit le ciel se mouille, les creux du sol gardent des flaques
	float dehors = smoothstep(0.55, 0.9, ciel);
	float mo = g_mouille * dehors;
	ca *= mix(1.0, 0.66, mo);
	rug = mix(rug, rug * 0.55, mo);
	if (n0.y > 0.85) {
		float eau = smoothstep(0.66, 0.73, g1.g * 0.75 + g2.g * 0.25 - ra.b * 0.06 + mo * 0.34);
		vec3 ne = vec3(0.0, 1.0, 0.0);
		if (mo > 0.2 && -VERTEX.z < 30.0) { float o = ondes(wp.xz * 3.1, g_temps * 1.8); ne = normalize(vec3(o * 0.12, 1.0, o * 0.09)); }
		n = normalize(mix(n, ne, eau * 0.94));
		ca *= mix(1.0, 0.5, eau);
		rug = mix(rug, 0.05, eau);
		met *= 1.0 - eau;
	}
	ALBEDO = ca;
	ROUGHNESS = clamp(rug, 0.04, 1.0);
	METALLIC = met;
	SPECULAR = 0.4;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = ciel;
	AO_LIGHT_AFFECT = 0.0;
	// le soleil renvoyé par les murs et le sol entre jusque dans les pièces
	EMISSION = ca * (1.0 - met) * g_rebond * L / (0.35 + 0.65 * li);
	// le courant est revenu : des pièces s'allument derrière les fenêtres
	if (foyer.x > 0.1 && g_nuit > 0.02) {
		vec3 c = vec3(floor(lp.x / 5.3 + 0.5), floor((lp.y - 0.85) / 3.15), floor(lp.z / 40.0 + 0.5));
		float h = fract(sin(dot(c, vec3(12.99, 78.23, 37.72)) + foyer.y * 91.7) * 43758.5);
		float on = step(h, 0.42) * smoothstep(0.30, 0.08, ciel) * smoothstep(0.1, 0.6, foyer.x);
		vec3 lampe = mix(vec3(1.0, 0.46, 0.15), vec3(1.0, 0.70, 0.38), fract(h * 37.0));
		EMISSION += ca * lampe * on * g_nuit * 0.6;
	}
}
