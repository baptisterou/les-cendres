shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_add, depth_draw_never;
#include "commun.gdshaderinc"
// Poussières en suspension autour de la caméra : elles s'allument dans les rais de soleil et s'étirent avec la vitesse.
uniform vec3 vitesse = vec3(0.0);
uniform float boite = 14.0;
uniform float taille = 0.010;
uniform float neige = 0.0;
uniform float pluie = 0.0;   // seulement là où le ciel est ouvert
varying float ec;
varying vec3 li;

void vertex() {
	vec3 g = INSTANCE_CUSTOM.xyz;
	float t = g_temps;
	vec3 der = vec3(sin(t * 0.31 + g.x * 40.0), sin(t * 0.23 + g.y * 50.0) * 0.6, cos(t * 0.27 + g.z * 45.0)) * 0.45;
	der.y -= neige * t * (0.5 + g.x * 0.5);
	der.y -= pluie * t * (8.0 + g.x * 3.0);
	vec3 p = g * boite + der;
	p = mod(p - CAMERA_POSITION_WORLD + boite * 0.5, boite) - boite * 0.5 + CAMERA_POSITION_WORLD;
	vec3 dd = p - g_drone.xyz;
	p += normalize(dd + 1e-3) * exp(-dot(dd, dd) * 0.8) * g_drone.w * 0.8;
	vec4 v = volume_a(p);
	vec3 r = p - CAMERA_POSITION_WORLD;
	float d = length(r);
	float mu = max(dot(r / d, soleil_dir), 0.0);
	li = v.rgb * 0.5 + soleil_coul * v.a * (0.35 + 1.6 * mu * mu * mu);
	vec3 l = p - g_phare_pos;
	float dl = length(l);
	li += g_phare.rgb * smoothstep(g_phare.w, 1.0, dot(l / dl, g_phare_dir)) * 2.5 / (1.0 + dl * dl * 0.3);
	ec = smoothstep(0.15, 0.6, d) * smoothstep(boite * 0.5, boite * 0.3, d) * (0.4 + 0.6 * g.y);
	ec *= mix(1.0, smoothstep(0.15, 0.6, v.a) * 0.8, pluie);
	li = mix(li, li * 0.8 + v.rgb * 1.2 + 0.03, pluie);
	vec3 vv = (VIEW_MATRIX * vec4(vitesse + vec3(0.0, 14.0 * pluie, 0.0), 0.0)).xyz * 0.016;
	vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	float s = taille * (0.6 + 0.9 * g.z);
	vec2 dir = length(vv.xy) > 1e-4 ? normalize(vv.xy) : vec2(1.0, 0.0);
	float al = length(vv.xy);
	vec2 e = VERTEX.xy;
	c.xy += dir * e.x * (s + al * 0.5) + vec2(-dir.y, dir.x) * e.y * s;
	c.z += vv.z * e.x * 0.5;
	ec *= s / (s + al * 0.18);
	POSITION = PROJECTION_MATRIX * vec4(c, 1.0);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = li * ec * smoothstep(1.0, 0.1, r) * g_expo;
}
