// Lumière calculée d'avance, phare du drone, brume éclairée : commun à toutes les matières.
global uniform float g_expo;
global uniform float g_temps;
global uniform vec4 g_drone;      // position, souffle des hélices
global uniform vec3 g_phare_pos;
global uniform vec3 g_phare_dir;
global uniform vec4 g_phare;      // couleur, demi-angle (cosinus)
global uniform vec3 g_balise_pos;
global uniform vec4 g_balise;     // couleur, portée

uniform highp sampler3D volume : filter_linear, repeat_disable, hint_default_black;
uniform vec3 vol_min = vec3(0.0);
uniform vec3 vol_taille = vec3(1.0);
uniform vec3 soleil_dir = vec3(0.4, 0.5, 0.7);
uniform vec3 soleil_coul = vec3(4.0, 3.4, 2.6);
uniform vec3 horizon = vec3(0.8);
uniform vec2 brume = vec2(0.012, 1.0); // densité, éclat des rais
uniform int pas_brume = 5;

vec3 decode(vec3 c) { c *= c; return c * c * 8.0; }

vec4 volume_a(vec3 p) {
	vec3 q = (p - vol_min) / vol_taille;
	vec4 v = textureLod(volume, clamp(q, vec3(0.002), vec3(0.998)), 0.0);
	return vec4(decode(v.rgb), v.a);
}

float dedans(vec3 p) {
	vec3 q = abs((p - vol_min) / vol_taille - 0.5);
	return 1.0 - smoothstep(0.46, 0.5, max(q.x, max(q.y, q.z)));
}

vec3 lampes_mobiles(vec3 wp, vec3 n, vec3 v, float brillant) {
	vec3 l = g_phare_pos - wp;
	float d = length(l);
	l /= d + 1e-4;
	float cone = smoothstep(g_phare.w, mix(g_phare.w, 1.0, 0.85), dot(-l, g_phare_dir));
	cone = 0.14 + 0.86 * cone;   // le halo de la lampe éclaire aussi les bords
	float nl = max(dot(n, l), 0.0);
	float s = pow(max(dot(n, normalize(l + v)), 0.0), 40.0) * brillant;
	vec3 r = g_phare.rgb * cone * (nl + s * 2.0) / (1.0 + d * d * 0.022);
	r += vec3(0.115, 0.132, 0.150) * (0.35 + 0.65 * abs(dot(n, v))) / g_expo;   // jamais de noir complet : on doit pouvoir piloter
	vec3 b = g_balise_pos - wp;
	float e = length(b);
	float f = clamp(1.0 - e / g_balise.w, 0.0, 1.0);
	r += g_balise.rgb * f * f * (0.3 + 0.7 * max(dot(n, b / (e + 1e-4)), 0.0)) / (0.4 + e * e * 0.25);
	return r;
}

// brume : on avance sur le rayon en lisant la lumière qui flotte dans l'air
vec3 avec_brume(vec3 c, vec3 wp, vec3 cam, vec2 px) {
	vec3 r = wp - cam;
	float d = length(r);
	vec3 dir = r / (d + 1e-4);
	float t = 1.0 - exp(-d * brume.x);
	float mu = max(dot(dir, soleil_dir), 0.0);
	float phase = 0.10 + 0.55 * mu * mu * mu + 0.9 * pow(mu, 24.0);
	float port = min(d, 75.0);
	float grain = fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715))));
	vec3 s = vec3(0.0);
	float poids = 0.0;
	for (int i = 0; i < pas_brume; i++) {
		float u = (float(i) + grain) / float(pas_brume);
		u = u * (0.35 + 0.65 * u);
		vec3 p = cam + dir * port * u;
		vec4 v = volume_a(p);
		float w = 0.35 + u;
		s += (v.rgb * 0.8 + soleil_coul * v.a * phase * brume.y) * w;
		poids += w;
	}
	s /= poids;
	vec3 loin = horizon * (0.75 + 0.9 * pow(mu, 5.0));
	s = mix(s, loin, smoothstep(60.0, 190.0, d));
	return mix(c, s, t);
}
