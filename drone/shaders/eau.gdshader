shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_mix, depth_draw_always;
#include "commun.gdshaderinc"
// Eau stagnante : rides, reflet par lancer de rayon dans l'image, souffle du drone.
uniform sampler2D ecran : hint_screen_texture, filter_linear, repeat_disable;
uniform highp sampler2D profondeur : hint_depth_texture, filter_nearest, repeat_disable;
uniform mediump sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform vec3 teinte_eau : source_color = vec3(0.05, 0.09, 0.08);
uniform bool reflets = true;
uniform float rond = 0.0;
uniform vec3 centre = vec3(0.0);
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float lin(vec2 uv, mat4 ip) {
	float z = textureLod(profondeur, uv, 0.0).r;
	vec4 p = ip * vec4(uv * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
	return -p.z / p.w;
}

void fragment() {
	if (rond > 0.5 && length(wp.xz - centre.xz) > rond) { discard; }
	vec2 q = wp.xz;
	vec2 g = texture(bruit, q * 0.11 + g_temps * vec2(0.011, 0.007)).rg - texture(bruit, q * 0.13 - g_temps * vec2(0.008, 0.012)).gr;
	g = g * 0.055;
	vec3 e = wp - g_drone.xyz;
	float de = length(e.xz);
	float souffle = g_drone.w * exp(-dot(e, e) * 0.045);
	g += normalize(e.xz + 1e-3) * sin(de * 7.0 - g_temps * 19.0) * souffle * 0.34;
	vec3 n = normalize(vec3(g.x, 1.0, g.y));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float fr = 0.03 + 0.97 * pow(1.0 - max(dot(n, v), 0.0), 4.5);
	vec3 r = reflect(-v, n);
	r.y = abs(r.y);
	vec4 a = volume_a(wp + r * 2.5);
	vec4 b = volume_a(wp + r * 9.0);
	vec3 ref = mix(a.rgb, b.rgb, 0.6) * 1.2;
	if (reflets) {
		vec3 vr = (VIEW_MATRIX * vec4(r, 0.0)).xyz;
		vec3 p = VERTEX;
		float pas = 0.35;
		float dith = fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.067, 0.0058))));
		p += vr * pas * dith;
		for (int i = 0; i < 14; i++) {
			p += vr * pas;
			vec4 c = PROJECTION_MATRIX * vec4(p, 1.0);
			vec2 uv = c.xy / c.w * 0.5 + 0.5;
			if (c.w < 0.0 || any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) { break; }
			float z = lin(uv, INV_PROJECTION_MATRIX);
			float dz = -p.z - z;
			if (dz > 0.0 && dz < pas * 1.6 + 0.4) {
				vec2 bord = smoothstep(vec2(0.0), vec2(0.12), uv) * smoothstep(vec2(1.0), vec2(0.88), uv);
				ref = mix(ref, textureLod(ecran, uv, 0.0).rgb / max(g_expo, 1e-3), bord.x * bord.y);
				break;
			}
			pas *= 1.32;
		}
	}
	vec3 l = volume_a(wp + vec3(0.0, 0.6, 0.0)).rgb;
	ref += soleil_coul * a.a * pow(max(dot(r, soleil_dir), 0.0), 500.0) * 8.0;
	vec3 c = teinte_eau * l * 2.2 * (1.0 - fr) + ref * fr;
	vec3 lp = g_phare_pos - wp;
	float dp = length(lp);
	c += g_phare.rgb * smoothstep(g_phare.w, 1.0, dot(-lp / dp, g_phare_dir)) * (teinte_eau * 1.5 + pow(max(dot(n, normalize(lp / dp + v)), 0.0), 220.0) * 3.0) / (1.0 + dp * dp * 0.035);
	ALBEDO = avec_brume(c, wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy) * g_expo;
	float fond = lin(SCREEN_UV, INV_PROJECTION_MATRIX) + VERTEX.z;
	ALPHA = clamp(0.55 + fond * 0.35 + fr * 0.4, 0.0, 0.97) * smoothstep(0.0, 0.06, fond);
}
