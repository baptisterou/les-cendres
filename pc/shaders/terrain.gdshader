shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "commun.gdshaderinc"
// Relief : herbe, feuilles mortes, roche, éboulis, sable et asphalte, selon la pente, l'altitude et les masques.
uniform sampler2DArray couleurs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;

uniform float enfonce = 0.0;
varying vec3 wp;
varying float loin;

void vertex() {
	// maille : INSTANCE_CUSTOM = pas du carreau, distance de fonte, taille
	vec4 k = INSTANCE_CUSTOM;
	vec2 o = MODEL_MATRIX[3].xz;
	vec2 g = VERTEX.xz * k.x;
	vec2 p = o + g;
	float d = distance(p, CAMERA_POSITION_WORLD.xz);
	float m = smoothstep(k.y * 0.72, k.y * 0.96, d);
	vec2 imp = fract(VERTEX.xz * 0.5) * 2.0;      // sommets impairs : glissent vers la maille du dessus
	p -= imp * k.x * m;
	wp = vec3(p.x, relief(p) - enfonce * k.x, p.y);   // ombres : plus la maille est grossière, plus elle s'enfonce
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	NORMAL = normale_sol(p, 0.0);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

vec4 matiere(vec2 uv, float id, float l, out vec2 n) {
	vec3 c = texture(couleurs, vec3(uv, id)).rgb;
	vec3 r = texture(reliefs, vec3(uv, id)).rgb;
	// deuxième échelle au loin, pour casser la répétition
	vec3 c2 = texture(couleurs, vec3(uv * 0.13 + 0.37, id)).rgb;
	c = mix(c, c2, 0.25 + 0.5 * l);
	n = (r.rg * 2.0 - 1.0) * (1.0 - 0.8 * l);
	return vec4(c, r.b);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < 0.0 && wp.y < -0.05) discard;   // sous la mer, rien ne passe dans le miroir de l'eau
	vec4 mk = texture(g_masques, uv_monde(wp.xz));
	if (mk.a < 0.5 && abs(wp.x) < DEMI && wp.z < DEMI && wp.z > -DEMI - NORD) discard;
	float d = length(VERTEX);
	float l = smoothstep(20.0, 260.0, d);
	vec3 n0 = normale_sol(wp.xz, clamp(log2(d / 700.0), 0.0, 4.0));
	vec3 b1 = texture(bruit, wp.xz * 0.0021).rgb;
	vec3 b2 = texture(bruit, wp.xz * 0.027).rgb;
	vec3 b3 = texture(bruit, wp.xz * 0.19).rgb;
	float va = b1.r * 0.5 + b2.g * 0.35 + b3.r * 0.15;
	float pente = 1.0 - n0.y;
	vec2 nh; vec2 nf; vec2 nr = vec2(0.0); vec2 ng;
	vec4 herbe = matiere(wp.xz * 0.36, 14.0, l, nh);
	vec4 feuille = matiere(wp.xz * 0.47, 13.0, l, nf);
	vec4 terre = matiere(wp.xz * 0.33, 16.0, l, ng);
	// l'herbe de fin d'été : verte dans les creux, dorée sur les pentes
	float sec = smoothstep(0.42, 0.90, va + wp.y * 0.0004 + pente * 0.5) * mix(0.35, 1.0, smoothstep(-3600.0, -2700.0, wp.z));   // Corrèze reste verte
	vec3 ch = herbe.rgb * mix(vec3(1.22, 1.42, 0.90), vec3(2.05, 1.85, 1.08), sec);
	ch = mix(ch, ch * vec3(0.80, 0.95, 0.85), mk.r * 0.6);
	// les pays : cultures en rangs, lavandes, landes, marais... chacun teinte son herbe
	vec4 pays = texture(g_biomes, uv_monde(wp.xz));
	ch = mix(ch, pays.rgb * (0.40 + 0.42 * herbe.a), pays.a);
	vec3 c = ch;
	float h = herbe.a;
	vec2 n = nh;
	float rug = 0.95;
	float f = smoothstep(0.35, 0.65, mk.r * 0.75 + (b2.r - 0.5) * 0.8 + (feuille.a - herbe.a) * 0.25);
	c = mix(c, feuille.rgb * vec3(0.95, 0.85, 0.75), f); n = mix(n, nf, f);
	// terre et cailloux affleurent
	float t = smoothstep(0.62, 0.86, b2.b * 0.6 + b3.g * 0.35 + pente * 0.9 + (terre.a - herbe.a) * 0.12);
	c = mix(c, terre.rgb * vec3(0.92, 0.80, 0.64), t * 0.85); n = mix(n, ng, t);
	// sable de la plage et des rives
	float s = smoothstep(4.6, 2.2, wp.y + (b2.g - 0.5) * 2.4) * smoothstep(0.35, 0.1, pente) * (1.0 - mk.b * 0.9);
	vec3 sable = mix(vec3(0.60, 0.50, 0.36), vec3(0.72, 0.63, 0.48), b3.b) * (0.86 + 0.2 * terre.a);
	float mouil = smoothstep(1.3, 0.35, wp.y);
	sable *= mix(1.0, 0.48, mouil);
	vec2 rides = vec2(sin(wp.x * 7.0 + b3.r * 9.0 + wp.z * 3.0), 0.0) * 0.10 * (1.0 - l);
	c = mix(c, sable, s); n = mix(n, rides, s); rug = mix(rug, mix(0.9, 0.25, mouil), s);
	// roche
	float r = smoothstep(0.17, 0.30, pente + (b2.r - 0.5) * 0.14 + smoothstep(330.0, 560.0, wp.y) * 0.16);
	if (r > 0.01) {
		vec3 w = pow(abs(n0), vec3(4.0));
		w /= w.x + w.y + w.z;
		vec2 na; vec2 nb; vec2 nc;
		vec4 ra = matiere(wp.zy * vec2(0.11, 0.14), 18.0, l * 0.7, na);
		vec4 rb = matiere(wp.xy * vec2(0.11, 0.14), 18.0, l * 0.7, nb);
		vec4 rc = matiere(wp.xz * 0.12, 18.0, l * 0.7, nc);
		vec4 ro = ra * w.x + rb * w.z + rc * w.y;
		float strate = 0.82 + 0.3 * texture(bruit, vec2(wp.y * 0.021 + b2.g * 0.2, wp.x * 0.0007)).r;
		vec3 cr = ro.rgb * strate * mix(vec3(1.28, 1.14, 0.98), vec3(1.05, 1.04, 1.06), b1.g) * 1.12;
		r = clamp(r + (ro.a - 0.5) * r * (1.0 - r) * 3.0, 0.0, 1.0);
		c = mix(c, cr, r); n = mix(n, (na * w.x + nb * w.z + nc * w.y) * 1.3, r); rug = mix(rug, 0.82, r);
	}
	// bords de route et cours de ville : gravier, puis dalles fendues d'herbe
	float g = smoothstep(0.25, 0.8, mk.g + (b3.r - 0.5) * 0.5);
	c = mix(c, terre.rgb * vec3(0.95, 0.90, 0.82), g * 0.85); n = mix(n, ng, g);
	if (mk.b > 0.02) {
		vec2 ns;
		vec4 so = matiere(wp.xz * 0.25, 1.0, l, ns);
		float v = smoothstep(0.35, 0.75, mk.b * 1.15 - (b2.r * 0.75 + b3.g * 0.25 - 0.36) * 1.1);
		c = mix(c, so.rgb * vec3(1.0, 0.96, 0.90), v); n = mix(n, ns, v); rug = mix(rug, 0.85, v);
	}
	// la forêt vue de loin fonce le sol
	float cime = smoothstep(150.0, 900.0, d) * smoothstep(0.30, 0.7, mk.r);
	c = mix(c, vec3(0.060, 0.105, 0.036) * (0.70 + 0.65 * b2.g) * mix(vec3(1.0), vec3(1.5, 1.25, 0.7), smoothstep(0.55, 0.9, b1.r)), cime * 0.9);
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.80);
	c *= 0.80 + 0.36 * b1.b;
	float eau = g_mouille * smoothstep(0.1, 0.02, pente);
	c *= mix(1.0, 0.62, g_mouille);
	rug = mix(rug, 0.32, eau * smoothstep(0.45, 0.7, b3.g + 0.25 * b2.b));
	ALBEDO = c;
	ROUGHNESS = rug;
	SPECULAR = 0.35;
	vec3 nn = normalize(vec3(n0.x + n.x * 0.9, n0.y, n0.z + n.y * 0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	AO = 0.75 + 0.25 * h;
}
