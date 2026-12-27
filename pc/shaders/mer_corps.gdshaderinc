#include "commun.gdshaderinc"
// Mer, fleuve et lac : houle, transparence près du bord, écume.
uniform sampler2D vagues : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ecume : filter_linear_mipmap, repeat_enable;
uniform sampler2D profondeur : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float houle = 1.0;
uniform vec3 fond : source_color = vec3(0.012, 0.075, 0.095);
uniform vec3 clair : source_color = vec3(0.10, 0.34, 0.33);
uniform bool lac = false;
#ifdef PLAN
uniform sampler2D reflet : filter_linear, repeat_disable;   // le monde vu dans le miroir de l'eau (scripts/reflets.gd)
#endif
varying vec3 wp;
varying float crete;

const vec4 V[5] = { vec4(0.8, -0.6, 46.0, 0.42), vec4(0.55, -0.83, 27.0, 0.22), vec4(0.97, -0.2, 17.0, 0.13), vec4(0.3, -0.95, 9.5, 0.06), vec4(0.9, 0.4, 6.1, 0.035) };

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = distance(p, CAMERA_POSITION_WORLD);
	crete = 0.0;
	if (!lac) {
		// la houle meurt près du bord
		float creux = clamp(-relief(p.xz) / 9.0, 0.0, 1.0);
		float k = houle * creux * smoothstep(1500.0, 300.0, d) * (0.5 + g_vent);
		vec3 o = vec3(0.0);
		for (int i = 0; i < 5; i++) {
			float w = 6.28318 / V[i].z;
			float f = dot(V[i].xy, p.xz) * w - sqrt(9.81 * w) * g_temps;
			o += vec3(-V[i].x * sin(f) * 0.8, cos(f), -V[i].y * sin(f) * 0.8) * V[i].w;
		}
		p += o * k;
		crete = o.y * k;
	}
	wp = p;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float d = length(VERTEX);
	float l = smoothstep(40.0, 1400.0, d);
	float t = g_temps;
	float f = 0.55 + g_vent * 0.9;
	vec3 a = texture(vagues, wp.xz * 0.071 + vec2(0.021, -0.013) * t).rgb;
	vec3 b = texture(vagues, wp.zx * vec2(0.023, -0.023) + vec2(-0.008, 0.006) * t).rgb;
	vec3 c = texture(vagues, wp.xz * 0.0047 + vec2(0.0015, -0.001) * t).rgb;
	vec2 n = ((a.rg - 0.5) * (1.0 - l) + (b.rg - 0.5) * (1.0 - 0.6 * l) + (c.rg - 0.5) * 0.7) * f * (lac ? 0.45 : 1.0);
	if (g_mouille > 0.3 && d < 40.0) n += vec2(ondes(wp.xz * 2.1, t * 1.7), ondes(wp.zx * 2.3 + 7.0, t * 1.9)) * 0.10 * g_mouille;
	vec3 nn = normalize(vec3(n.x, 1.0, n.y));
	vec3 nv = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	// épaisseur d'eau traversée
	vec2 uv = SCREEN_UV + nn.xz * clamp(6.0 / d, 0.0, 0.04);
	float z = textureLod(profondeur, uv, 0.0).r;
	vec4 q = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, z, 1.0);
	float ep = VERTEX.z - q.z / q.w;
	if (ep < 0.0) {
		uv = SCREEN_UV;
		z = textureLod(profondeur, uv, 0.0).r;
		q = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, z, 1.0);
		ep = max(0.0, VERTEX.z - q.z / q.w);
	}
	vec3 abso = exp(-ep * vec3(0.42, 0.13, 0.10));
	vec3 dessous = textureLod(ecran, uv, 0.0).rgb * abso;
	vec3 eau = mix(clair, fond, 1.0 - exp(-ep * 0.10));
	float opaque = 1.0 - abso.g;
	// écume : au bord, et sur les crêtes par grand vent
	float bord = lac ? 0.0 : smoothstep(1.7 + sin(t * 0.7 + wp.x * 0.05) * 0.5, 0.0, ep);
	float vague = lac ? 0.0 : smoothstep(0.55, 0.95, sin(relief(wp.xz) * 1.5 - t * 0.75 + b.b * 4.0)) * smoothstep(3.4, 0.4, -relief(wp.xz)) * step(relief(wp.xz), 0.4);
	float cr = smoothstep(0.45, 1.1, crete) * g_vent;
	float e = texture(ecume, wp.xz * 0.13 + nn.xz * 0.4 + t * 0.01).r * 0.6 + texture(ecume, wp.zx * 0.41 - t * 0.02).r * 0.5;
	float ec = clamp((max(max(bord, vague * 0.8), cr) * 1.5 - 0.35 + e * 0.6) * max(max(bord, vague), cr), 0.0, 1.0) * (1.0 - l);
	float vue = pow(1.0 - max(dot(nv, VIEW), 0.0), 5.0);
	ALBEDO = mix(eau * opaque, vec3(0.78, 0.82, 0.82), ec);
	EMISSION = dessous * (1.0 - vue) * (1.0 - ec) * (1.0 - opaque * 0.4);
	// la lumière traverse les vagues face au soleil
	NORMAL = normalize(mix(nv, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), l * 0.35));
	ROUGHNESS = mix(mix(0.06, 0.24, l), 0.8, ec);
#ifdef PLAN
	// reflet planaire : la même image, retournée, que la houle étire vers le spectateur
	vec2 ur = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + vec2(nn.x * 0.035, nn.z * 0.09) * clamp(30.0 / d, 0.12, 1.0);
	vec3 rf = textureLod(reflet, clamp(ur, vec2(0.002), vec2(0.998)), 0.0).rgb;
	float fr = 0.02 + 0.98 * vue;
	EMISSION += rf * fr * (1.0 - ec) + rf * 0.45 * ec + rf * ALBEDO * 0.5 * (1.0 - ec);
#endif
	SPECULAR = 0.5;
	METALLIC = 0.0;
}
