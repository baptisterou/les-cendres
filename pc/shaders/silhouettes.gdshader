shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "commun.gdshaderinc"
// Arbres lointains : une image tournée vers l'œil, éclairée comme un volume.
uniform sampler2D planche : source_color, filter_linear_mipmap, repeat_disable;
uniform float portee = 150.0;
varying vec2 rond;
varying vec3 dx;
varying vec3 dz;
varying float var;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 v = CAMERA_POSITION_WORLD - o;
	vec3 e = o - g_oeil;
	float vu = step(portee * portee, dot(e, e));
	float haut = length(MODEL_MATRIX[1].xyz);
	float larg = length(MODEL_MATRIX[0].xyz);
	v = normalize(v + 1e-4);
	v.y = clamp(v.y, -0.65, 0.93);        // vues d'avion, les cimes se couchent vers l'œil et la forêt reste pleine
	v = normalize(v);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), v));
	vec3 y = cross(v, x);
	vec3 p = o + (x * VERTEX.x * larg + y * VERTEX.y * haut) * vu;
	if (vu < 0.5) p = vec3(0.0, -900.0, 0.0);
	float r = fract(sin(dot(floor(o.xz * 3.0), vec2(12.99, 78.23))) * 43758.5);
	var = r;
	float sens = r > 0.5 ? 1.0 : -1.0;
	UV = (INSTANCE_CUSTOM.xy + vec2(0.5 + VERTEX.x * sens * 0.98, 0.99 - VERTEX.y * 0.98)) / vec2(4.0, 3.0);
	rond = vec2(VERTEX.x * 2.0, VERTEX.y * 2.0 - 1.0);
	dx = x; dz = v;
	NORMAL = v;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}
void fragment() {
	vec4 t = textureLod(planche, UV, max(0.0, textureQueryLod(planche, UV).y - 0.6));
	ALPHA = clamp((t.a - 0.30) * 4.0 + 0.2, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 a = t.rgb / max(t.a, 0.35) * mix(vec3(0.82, 0.90, 0.80), vec3(1.22, 1.08, 0.92), var);
	ALBEDO = a * mix(1.0, 0.72, g_mouille);
	ROUGHNESS = 0.9;
	float z = sqrt(max(0.05, 1.0 - min(dot(rond, rond) * 0.7, 0.95)));
	vec3 n = normalize(dx * rond.x * 0.8 + dz * z + vec3(0.0, 0.45 + rond.y * 0.35, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = 0.45 + 0.45 * smoothstep(-1.0, 0.6, rond.y);
	AO_LIGHT_AFFECT = 0.35;
	BACKLIGHT = a * vec3(0.35, 0.38, 0.16);
}
