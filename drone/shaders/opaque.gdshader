shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
#include "commun.gdshaderinc"
// Murs, sols, objets : deux matières qui se rongent, lumière calculée d'avance.
uniform mediump sampler2DArray couleurs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform mediump sampler2DArray reliefs : filter_linear_mipmap, repeat_enable, hint_normal;
uniform mediump sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform highp sampler2D lumiere : filter_linear, repeat_disable;
uniform mediump sampler2D direction : filter_linear, repeat_disable;
uniform float mouille = 0.0;

varying vec3 wp;
varying vec3 wn;
varying vec3 wt;
varying vec4 teinte;   // teinte, part de B
varying vec4 lum;      // lumière par sommet
varying vec3 dirv;
varying flat vec3 ids; // matière A, matière B, 1 si lightmap

void vertex() {
	wp = VERTEX;
	wn = NORMAL;
	wt = TANGENT;
	teinte = vec4(CUSTOM0.rgb * 1.3, CUSTOM0.a);
	ids = floor(CUSTOM1.rgb * 255.0 + 0.5);
	lum = COLOR;
	dirv = CUSTOM2.rgb * 2.0 - 1.0;
}

void fragment() {
	vec3 n0 = normalize(wn);
	vec3 t = normalize(wt - n0 * dot(wt, n0));
	vec3 b = -cross(n0, t);
	vec3 ca = texture(couleurs, vec3(UV, ids.x)).rgb;
	vec3 ra = texture(reliefs, vec3(UV, ids.x)).rgb;
	// variations à grande échelle, lues dans le monde
	vec2 q = abs(n0.y) > 0.6 ? wp.xz : vec2(wp.x + wp.z * 0.83, wp.y);
	vec3 g1 = texture(bruit, q * 0.047).rgb;
	vec3 g2 = texture(bruit, q * 0.31 + 0.37).rgb;
	ca *= teinte.rgb * (0.80 + 0.42 * g1.b);
	float hauteur = ra.b;
	if (teinte.a > 0.01) {
		vec2 uvb = UV * 0.83 + 0.31;
		vec3 cb = texture(couleurs, vec3(uvb, ids.y)).rgb;
		vec3 rb = texture(reliefs, vec3(uvb, ids.y)).rgb;
		float s = g1.r * 0.62 + g2.r * 0.30 + (rb.b - ra.b) * 0.10 + 0.04;
		float m = smoothstep(0.0, 0.045, s - (1.0 - teinte.a) * 0.78 - 0.10);
		// bord soulevé : une ligne sombre sous l'écaille
		float bord = smoothstep(0.06, 0.0, abs(s - (1.0 - teinte.a) * 0.78 - 0.10));
		ca = mix(ca, cb, m) * (1.0 - 0.28 * bord);
		ra = mix(ra, rb, m);
	}
	vec2 rn = ra.rg * 2.0 - 1.0;
	float nz = sqrt(max(0.0, 1.0 - dot(rn, rn)));
	vec3 n = normalize(t * rn.x + b * rn.y + n0 * max(nz, 0.25));
	vec3 L;
	vec3 dd;
	if (ids.z > 0.5) {
		L = decode(textureLod(lumiere, UV2, 0.0).rgb);
		dd = textureLod(direction, UV2, 0.0).rgb * 2.0 - 1.0;
	} else {
		L = decode(lum.rgb);
		dd = dirv;
	}
	L *= clamp((0.5 + dot(n, dd) * 0.75) / max(0.25, 0.5 + dot(n0, dd) * 0.75), 0.25, 1.9);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 c = ca * L;
	float brillant = 0.10 + 0.25 * step(9.5, ids.x) * step(ids.x, 12.5);
	// flaques : reflet lu dans le volume de lumière
	float eau = 0.0;
	if (n0.y > 0.85) {
		eau = smoothstep(0.60, 0.68, g1.g * 0.75 + g2.g * 0.25 - ra.b * 0.06 + mouille);
		vec3 ne = normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.94));
		vec3 r = reflect(-v, ne);
		vec4 w = volume_a(wp + r * 3.5);
		vec4 w2 = volume_a(wp + r * 10.0);
		float fr = 0.05 + 0.95 * pow(1.0 - max(dot(ne, v), 0.0), 4.0);
		vec3 ref = mix(w.rgb, w2.rgb, 0.6) * 1.6 + soleil_coul * w.a * pow(max(dot(r, soleil_dir), 0.0), 300.0) * 6.0;
		c = mix(c, c * 0.42 + ref * fr, eau);
		brillant = mix(brillant, 1.4, eau);
		n = normalize(mix(n, ne, eau));
	}
	c += ca * lampes_mobiles(wp, n, v, brillant);
	ALBEDO = avec_brume(c, wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy) * g_expo;
}
