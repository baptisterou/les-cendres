shader_type spatial;
render_mode cull_back, diffuse_burley;
// Les faubourgs vus de loin : une boîte par bâtiment, sa couleur d'enduit, ses fenêtres, son toit.
global uniform sampler2D g_courant : filter_linear, repeat_disable;
global uniform float g_nuit;
const vec3 CREPIS[10] = vec3[](vec3(0.85, 0.60, 0.34), vec3(0.75, 0.39, 0.21), vec3(0.60, 0.71, 0.60), vec3(0.85, 0.75, 0.54), vec3(0.45, 0.60, 0.71), vec3(0.79, 0.48, 0.45), vec3(0.67, 0.57, 0.30), vec3(0.57, 0.34, 0.25), vec3(0.89, 0.83, 0.71), vec3(0.34, 0.51, 0.45));
varying flat vec3 coul;
varying flat vec3 infos;      // sorte, courant, graine
varying vec3 lp;
varying vec3 ln;

void vertex() {
	vec2 o = INSTANCE_CUSTOM.xy;
	float g = fract(sin(dot(floor(o), vec2(12.99, 78.23))) * 43758.5);
	float s = INSTANCE_CUSTOM.z;
	coul = s < 0.5 ? CREPIS[int(g * 9.999)] * 0.62 : s < 1.5 ? mix(vec3(0.34, 0.24, 0.19), vec3(0.42, 0.42, 0.40), g) : vec3(0.50, 0.49, 0.46);
	infos = vec3(s, textureLod(g_courant, o / 6144.0 + 0.5, 0.0).r, fract(sin(dot(floor(o), vec2(39.35, 11.13))) * 24634.63));
	lp = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	ln = NORMAL;
}

void fragment() {
	vec3 c = coul;
	vec3 e = vec3(0.0);
	if (ln.y > 0.5) {
		c = infos.x < 0.5 ? mix(vec3(0.36, 0.17, 0.12), vec3(0.28, 0.24, 0.22), step(0.6, infos.z)) : vec3(0.26, 0.25, 0.24);
	} else if (infos.x != 1.0) {
		vec2 q = vec2(abs(ln.x) > 0.5 ? lp.z : lp.x, lp.y) / vec2(2.7, 3.05);
		vec2 f = fract(q);
		float w = step(0.28, f.x) * step(f.x, 0.72) * step(0.30, f.y) * step(f.y, 0.80);
		c = mix(c, vec3(0.035, 0.04, 0.05), w);
		float h = fract(sin(dot(floor(q) + infos.z * 31.0, vec2(17.3, 53.7))) * 4375.85);
		e = vec3(1.0, 0.66, 0.36) * w * step(h, 0.42) * step(infos.z, 0.42 + 0.3) * infos.y * g_nuit * 1.6;
	}
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	EMISSION = e;
}
