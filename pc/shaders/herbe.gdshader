shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "commun.gdshaderinc"
// Herbe : un tapis de touffes qui suit la caméra et se plante dans le relief, couchée par le vent et le souffle du drone.
uniform sampler2D planche : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform float cote = 90.0;
uniform float rayon = 44.0;
uniform float creux = 0.0;       // rayon intérieur laissé à l'autre tapis
uniform float haut = 1.0;
varying vec3 teinte;
varying float pied;

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;                      // place dans le tapis
	vec2 c = floor((g_oeil.xz - o.xz) / cote + 0.5) * cote + o.xz;
	vec2 id = floor(c * 7.0);
	float r1 = h2(id); float r2 = h2(id + 17.0); float r3 = h2(id + 41.0);
	c += (vec2(r1, r2) - 0.5) * cote * 0.016;
	vec4 mk = textureLod(g_masques, uv_monde(c), 0.0);
	vec3 n = normale_sol(c, 0.0);
	float y = relief(c);
	vec3 b = textureLod(bruit, c * 0.0021, 0.0).rgb;
	vec3 b2 = textureLod(bruit, c * 0.027, 0.0).rgb;
	float d = distance(c, g_oeil.xz);
	float ok = step(0.93, mk.a) * smoothstep(0.80, 0.90, n.y) * smoothstep(2.8, 5.0, y + b2.g * 2.0) * smoothstep(0.35, 0.1, mk.g);
	ok *= mix(1.0, step(r3, 0.30), smoothstep(0.35, 0.6, mk.r)) * mix(1.0, step(r3, 0.42), smoothstep(0.2, 0.6, mk.b));
	ok *= smoothstep(520.0, 380.0, y);
	float t = haut * (0.45 + 0.75 * b2.b + 0.35 * r3) * ok * smoothstep(rayon, rayon * 0.72, d) * smoothstep(creux, creux + 9.0, d + 0.01);
	if (t < 0.12 || abs(c.x) > DEMI || c.y > DEMI || c.y < -DEMI - NORD) t = 0.0;
	float a = r1 * 6.2831;
	mat2 R = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec3 v = VERTEX;
	v.xz = R * v.xz * (0.7 + 0.5 * r2);
	float k = v.y;
	vec3 p = vec3(c.x, y - 0.04, c.y) + v * vec3(1.0, 1.0, 1.0) * t;
	p.y -= (n.x * v.x + n.z * v.z) * t / max(n.y, 0.3);
	float w = g_temps * (1.3 + g_vent) + c.x * 0.22 + c.y * 0.16;
	float raf = textureLod(bruit, c * 0.006 - vec2(g_temps * 0.03 * (1.0 + g_vent), 0.0), 0.0).g;
	p.xz += k * k * t * (0.10 + g_vent * 0.6) * (0.3 + 1.4 * raf) * vec2(sin(w) * 0.6 + 0.8, 0.5 * cos(w * 0.83));
	vec3 e = p - g_drone.xyz;
	float f = g_drone.w * k * exp(-dot(e, e) * 0.10);
	p.xz += normalize(e.xz + 1e-3) * f * 0.8 * t;
	p.y -= f * 0.45 * t;
	// variété : herbe verte, herbe sèche, fleurs
	float sec = smoothstep(0.30, 0.80, b.r * 0.5 + b2.g * 0.35 + 0.08 + y * 0.0004);
	float fl = step(0.955, r2) * step(0.45, b2.r);
	vec2 cel = fl > 0.5 ? vec2(b.g > 0.5 ? 1.0 : 2.0, 13.0) : (r3 < sec * 0.75 ? vec2(4.0, 0.0) : vec2(3.0, 0.0));
	if (mk.r > 0.5 && r2 > 0.55) cel = vec2(2.0, 0.0);
	UV = (cel + 0.01 + UV * 0.98) / vec2(8.0, 16.0);
	teinte = mix(vec3(1.25, 1.25, 0.95), vec3(1.65, 1.40, 1.0), sec) * (0.75 + 0.45 * r1);
	pied = k;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	NORMAL = normalize(n + vec3(0.0, 0.6, 0.0));
}
void fragment() {
	vec4 t = texture(planche, UV);
	ALPHA = clamp((t.a - 0.34) / (fwidth(t.a) + 1e-3) + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = t.rgb * teinte * mix(1.0, 0.7, g_mouille);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = mix(0.8, 0.45, g_mouille);
	SPECULAR = 0.2;
	AO = 0.45 + 0.55 * pied;
	AO_LIGHT_AFFECT = 0.5;
	BACKLIGHT = t.rgb * vec3(0.55, 0.58, 0.25);
}
