shader_type sky;
render_mode use_half_res_pass;
// Ciel : diffusion de la lumière dans l'air, nuages en volume, lune et étoiles.
uniform vec3 soleil = vec3(0.4, 0.5, 0.3);
uniform vec3 lune = vec3(-0.4, 0.6, 0.3);
uniform float couverture = 0.45;
uniform float epaisseur = 1.0;
uniform float voile = 0.0;          // ciel gris uniforme
uniform float temps = 0.0;
uniform vec3 coul_soleil = vec3(1.0);   // lumière qui touche les nuages
uniform float eclair = 0.0;
uniform float qualite = 1.0;
uniform float trame = 0.0;
uniform sampler3D bruit : filter_linear, repeat_enable;

const float RT = 6371000.0;
const vec3 BR = vec3(5.8e-6, 13.5e-6, 33.1e-6);
const float BM = 6.0e-6;

vec2 sphere(vec3 o, vec3 d, float r) {
	float b = dot(o, d), c = dot(o, o) - r * r, e = b * b - c;
	if (e < 0.0) return vec2(-1.0);
	e = sqrt(e);
	return vec2(-b - e, -b + e);
}
vec3 air(vec3 d, vec3 s, float force) {
	d.y = max(d.y, 0.0);
	d.y = sqrt(d.y * d.y + 0.0022);
	d = normalize(d);
	vec3 o = vec3(0.0, RT + 80.0, 0.0);
	float L = sphere(o, d, RT + 60000.0).y;
	float ds = L / 12.0;
	float mu = dot(d, s);
	float pr = 0.0597 * (1.0 + mu * mu);
	float g = 0.78;
	float pm = 0.1194 * ((1.0 - g * g) * (1.0 + mu * mu)) / ((2.0 + g * g) * pow(1.0 + g * g - 2.0 * g * mu, 1.5));
	vec3 R = vec3(0.0), M = vec3(0.0);
	float odr = 0.0, odm = 0.0;
	for (int i = 0; i < 12; i++) {
		vec3 p = o + d * (float(i) + 0.5) * ds;
		float h = length(p) - RT;
		float hr = exp(-h / 8000.0) * ds, hm = exp(-h / 1200.0) * ds;
		odr += hr; odm += hm;
		float ls = sphere(p, s, RT + 60000.0).y / 5.0;
		float lr = 0.0, lm = 0.0;
		float ombre = 1.0;
		for (int j = 0; j < 5; j++) {
			vec3 q = p + s * (float(j) + 0.5) * ls;
			float hq = length(q) - RT;
			if (hq < 0.0) ombre *= 0.25;
			hq = max(hq, 0.0);
			lr += exp(-hq / 8000.0) * ls; lm += exp(-hq / 1200.0) * ls;
		}
		vec3 t = exp(-(BR * (odr + lr) + BM * 1.1 * (odm + lm) + vec3(0.65e-6, 1.9e-6, 0.085e-6) * (odr + lr)));
		R += t * hr * ombre; M += t * hm * ombre;
	}
	vec3 c = (R * BR * pr + M * BM * pm) * force;
	c.g = min(c.g, 0.515 * (c.r + c.b));          // sans quoi l'horizon verdit
	return c;
}
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }

float densite(vec3 p, bool fin) {
	float h = (p.y - 1100.0) / 1500.0;
	if (h < 0.0 || h > 1.0) return 0.0;
	vec3 q = p + vec3(temps * 9.0, 0.0, temps * 4.0);
	float base = texture(bruit, q.xzy * 0.000085).r;
	float grand = texture(bruit, q.xzy * vec3(0.000016, 0.000016, 0.0)).r;
	float c = couverture + (grand - 0.5) * 0.75;
	float prof = smoothstep(0.0, 0.14, h) * smoothstep(1.0, 0.35, h);
	float d = smoothstep(1.0 - c * 0.95, 1.30 - c * 0.75, base * 0.62 + 0.42 * prof * base + 0.18 * prof);
	if (fin && d > 0.0) d -= (1.0 - d) * texture(bruit, q.xzy * 0.0009).g * 0.42;
	return max(d, 0.0) * prof;
}
vec4 nuages(vec3 d, vec2 px) {
	if (d.y < 0.015) return vec4(0.0, 0.0, 0.0, 1.0);
	float t0 = 1100.0 / d.y, t1 = 2600.0 / d.y;
	t1 = min(t1, t0 + 9000.0);
	int n = AT_CUBEMAP_PASS ? 10 : int(34.0 * qualite);
	float ds = (t1 - t0) / float(n);
	float grain = AT_CUBEMAP_PASS ? 0.5 : fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715))) + trame);
	vec3 s = soleil.y > -0.07 ? soleil : lune;
	float mu = dot(d, s);
	float phase = mix(0.35, 0.25 + 1.4 * pow(max(mu, 0.0), 6.0) + 3.0 * pow(max(mu, 0.0), 60.0), 0.75);
	float T = 1.0;
	vec3 L = vec3(0.0);
	vec3 amb = air(normalize(vec3(0.2, 1.0, 0.2)), soleil, 22.0) * 0.62 + air(normalize(vec3(-s.x, 0.25, -s.z)), soleil, 22.0) * 0.35 + vec3(0.0025, 0.0035, 0.006) + eclair * vec3(0.7, 0.8, 1.2);
	for (int i = 0; i < n; i++) {
		vec3 p = d * (t0 + (float(i) + grain) * ds);
		float r = densite(p, true);
		if (r > 0.01) {
			float od = 0.0;
			float pas = 90.0;
			for (int j = 0; j < 4; j++) { od += densite(p + s * pas * (float(j) + 0.6), false) * pas; pas *= 1.7; }
			float lum = max(exp(-od * 0.0052), 0.32 * exp(-od * 0.0013));
			float poudre = 1.0 - 0.6 * exp(-r * 6.0);
			float h = (p.y - 1100.0) / 1500.0;
			vec3 c = coul_soleil * lum * phase * poudre + amb * (0.45 + 0.75 * h);
			float a = 1.0 - exp(-r * ds * 0.010 * epaisseur);
			L += T * a * c;
			T *= 1.0 - a;
			if (T < 0.02) break;
		}
	}
	float loin = smoothstep(0.015, 0.16, d.y);
	return vec4(L * loin, mix(1.0, T, loin));
}

void sky() {
	vec3 d = EYEDIR;
	if (AT_HALF_RES_PASS) {
		vec4 c = nuages(d, FRAGCOORD.xy);
		COLOR = c.rgb; ALPHA = 1.0 - c.a;
	} else {
		vec3 c = air(d, soleil, 22.0);
		c += air(d, lune, 0.055 * clamp(-soleil.y * 6.0, 0.0, 1.0));
		float nuit = smoothstep(0.02, -0.18, soleil.y);
		vec4 n = AT_CUBEMAP_PASS ? nuages(d, FRAGCOORD.xy) : vec4(HALF_RES_COLOR.rgb, 1.0 - HALF_RES_COLOR.a);
		if (!AT_CUBEMAP_PASS) {
			float ms = dot(d, soleil);
			c += coul_soleil * smoothstep(0.99996, 0.999985, ms) * 60.0 * smoothstep(-0.02, 0.0, d.y);
			c += coul_soleil * (pow(max(ms, 0.0), 900.0) * 0.8 + pow(max(ms, 0.0), 90.0) * 0.06);
			// lune : disque avec ses mers
			float ml = dot(d, lune);
			vec3 x = normalize(cross(lune, vec3(0.0, 1.0, 0.0)));
			vec3 y = cross(x, lune);
			vec2 q = vec2(dot(d, x), dot(d, y)) / 0.017;
			float r = length(q);
			if (r < 1.0 && ml > 0.0) {
				float mer = texture(bruit, vec3(q * 0.16 + 0.3, 0.5)).r * 0.75 + texture(bruit, vec3(q * 0.6, 0.2)).r * 0.25;
				c += vec3(0.95, 0.93, 0.86) * mix(0.35, 1.0, smoothstep(0.35, 0.62, mer)) * smoothstep(1.0, 0.95, r) * (0.05 + 0.75 * nuit) * sqrt(max(0.0, 1.0 - r * r * 0.6));
			}
			c += vec3(0.5, 0.6, 0.8) * (exp((ml - 1.0) * 900.0) * 0.05 + exp((ml - 1.0) * 60.0) * 0.012) * nuit;
			// étoiles et Voie lactée, qui tournent autour du pôle
			float a = temps * 0.0006;
			vec3 e = d;
			e.yz = mat2(vec2(0.74, 0.67), vec2(-0.67, 0.74)) * e.yz;
			e.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * e.xz;
			vec3 g = e * 210.0;
			vec3 id = floor(g);
			float h = hash(id);
			float st = step(0.9905, h) * smoothstep(0.42, 0.0, length(fract(g) - 0.5));
			float sc = 0.65 + 0.35 * sin(temps * 3.0 * (h * 40.0 - 38.0) + h * 900.0);
			vec3 cs = mix(vec3(1.0, 0.78, 0.58), vec3(0.66, 0.80, 1.0), fract(h * 731.0));
			float vl = exp(-pow(dot(e, normalize(vec3(0.5, 0.35, 0.8))) * 4.2, 2.0));
			float poussiere = texture(bruit, e * 1.3).r;
			c += (st * cs * (0.25 + 3.2 * pow(fract(h * 5231.0), 6.0)) * sc + vl * vec3(0.016, 0.018, 0.026) * smoothstep(0.35, 0.75, poussiere)) * nuit * smoothstep(0.0, 0.18, d.y);
		}
		c = c * n.a + n.rgb;
		vec3 gris = (air(vec3(0.0, 1.0, 0.0), soleil, 22.0) * vec3(1.6, 1.25, 0.9) + coul_soleil * 0.16 + eclair * vec3(0.5, 0.6, 0.9)) * (0.55 + 0.45 * max(d.y, 0.0));
		c = mix(c, gris, voile);
		// sous l'horizon : la mer et la terre, vues de très loin
		c *= mix(1.0, 0.45, smoothstep(0.0, -0.12, d.y));
		COLOR = max(c, vec3(0.0));
	}
}
