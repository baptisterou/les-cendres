shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
#include "commun.gdshaderinc"
// Drones et objets qui bougent : éclairés par le volume de lumière de la carte.
uniform vec3 teinte : source_color = vec3(0.1);
uniform float metal = 0.3;
uniform float rugueux = 0.4;
uniform vec3 emission : source_color = vec3(0.0);
uniform float force = 0.0;
uniform float studio = 0.0;   // aperçu du hangar : éclairage de studio
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec4 a = volume_a(wp + n * 1.2);
	vec3 d = a.rgb * (0.75 + 0.25 * n.y) * 1.3 + soleil_coul * a.a * max(dot(n, soleil_dir), 0.0);
	vec3 r = reflect(-v, n);
	vec4 b = volume_a(wp + r * 3.0);
	float fr = mix(0.04, 0.6, metal) + 0.5 * pow(1.0 - max(dot(n, v), 0.0), 4.0);
	vec3 s = b.rgb * 1.6 + soleil_coul * b.a * pow(max(dot(r, soleil_dir), 0.0), mix(200.0, 12.0, rugueux)) * 1.5;
	vec3 c = teinte * d * (1.0 - metal * 0.6) + mix(vec3(1.0), teinte * 1.6 + 0.2, metal) * s * fr * (1.0 - rugueux * 0.6);
	c += teinte * lampes_mobiles(wp, n, v, 1.0);
	vec3 res = avec_brume(c, wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy) * g_expo;
	if (studio > 0.5) {
		float h = 0.35 + 0.65 * smoothstep(-0.3, 1.0, r.y);
		float bande = smoothstep(0.55, 0.75, r.y) * smoothstep(1.0, 0.8, abs(r.x) * 1.6);
		vec3 dif = vec3(1.0, 0.93, 0.85) * max(dot(n, normalize(vec3(0.6, 0.8, 0.5))), 0.0) * 1.7 + vec3(0.32, 0.42, 0.52) * (0.6 + 0.4 * n.y);
		res = teinte * dif * 1.5 + (vec3(0.8, 0.9, 1.0) * h * 0.35 + bande * 2.2) * fr * (1.0 - rugueux * 0.6) + vec3(0.2, 0.7, 0.8) * pow(1.0 - max(dot(n, v), 0.0), 3.0) * 0.35;
	}
	ALBEDO = res + emission * force;
}
