shader_type spatial;
render_mode specular_schlick_ggx;
// Moquette art déco : écailles en éventail, filets dorés.
uniform vec3 ca : source_color = vec3(0.48, 0.12, 0.2);
uniform vec3 cb : source_color = vec3(0.65, 0.23, 0.27);
uniform vec3 cc : source_color = vec3(0.88, 0.66, 0.29);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float quadrillage = 0.0;
varying vec3 mp;
void vertex() { mp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 eventail(vec2 p) {
	// distance au centre de l'écaille visible, identifiant pair / impair
	float best = 9.0;
	float id = 0.0;
	for (int j = 0; j < 3; j++) {
		float row = floor(p.y) + 1.0 - float(j);
		float dec = mod(row, 2.0) * 0.5;
		float cx = floor(p.x - dec + 0.5) + dec;
		vec2 c = vec2(cx, row * 0.5 * 2.0);
		float d = length((p - c) * vec2(1.0, 0.72));
		if (d < 0.72 && p.y <= c.y + 0.001) { if (best > 8.0) { best = d; id = mod(row, 2.0); } }
	}
	return vec2(best > 8.0 ? 0.72 : best, id);
}
void fragment() {
	vec2 p = mp.xz * 0.72;
	vec2 e = eventail(p);
	float r = e.x / 0.72;
	float aa = fwidth(r) * 1.2 + 0.002;
	vec3 c = mix(ca, cb, smoothstep(0.1, 1.0, r) * 0.75 + e.y * 0.18);
	float f = 0.0;
	f = max(f, 1.0 - smoothstep(0.03, 0.03 + aa, abs(r - 0.93)));
	f = max(f, 0.6 * (1.0 - smoothstep(0.018, 0.018 + aa, abs(r - 0.68))));
	f = max(f, 0.4 * (1.0 - smoothstep(0.015, 0.015 + aa, abs(r - 0.42))));
	c = mix(c, cc, f * 0.5);
	float g = texture(grain, mp.xz * 0.35).r;
	float g2 = texture(grain, mp.xz * 2.1).r;
	c *= 0.86 + 0.18 * g + 0.1 * g2;
	vec2 q = abs(fract(mp.xz) - 0.5);
	float l = smoothstep(0.47, 0.49, max(q.x, q.y)) * quadrillage;
	c *= 0.52;
	ALBEDO = c + l * 0.16;
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
}
