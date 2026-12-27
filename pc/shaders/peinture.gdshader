shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Peinture de drone : deux couleurs, un motif, un vernis, des éraflures.
uniform vec3 a : source_color = vec3(0.1);
uniform vec3 b : source_color = vec3(0.8);
uniform int motif = 0;
varying vec3 p;
varying vec3 n0;
float h2(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 q) {
	vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { p = VERTEX * vec3(1.0, 1.0, 2.0) * 9.0; n0 = NORMAL; }
void fragment() {
	vec2 u = p.xz; float m = 0.0; float rug = 0.32; float met = 0.25;
	float g = bruit(u * 6.0) * 0.6 + bruit(u * 17.0) * 0.4;
	if (motif == 1) m = step(0.5, fract(p.z * 2.4));
	else if (motif == 2) m = mod(floor(p.x * 3.0) + floor(p.z * 3.0), 2.0);
	else if (motif == 3) { vec2 c = floor(u * 5.0); vec2 f = fract(u * 5.0) - 0.5 - (vec2(h2(c), h2(c + 7.0)) - 0.5) * 0.6; m = smoothstep(0.10 * h2(c + 3.0) + 0.02, 0.0, length(f)) * step(0.45, h2(c + 11.0)); }
	else if (motif == 4) m = step(0.0, sin(p.z * 9.0 + sin(p.x * 7.0) * 1.6));
	else if (motif == 5) { m = smoothstep(0.42, 0.60, g); rug = mix(0.35, 0.9, m); }
	else if (motif == 6) m = step(0.5, bruit(u * 2.6 + 3.0));
	else if (motif == 7) { vec2 f = abs(fract(u * vec2(3.0, 1.7) + 0.25 * step(0.5, fract(p.z))) - 0.5); m = step(min(f.x, f.y), 0.06); }
	else if (motif == 8) { float d = length((u - vec2(0.0, -0.35)) * vec2(2.4, 1.0)); m = step(d, 0.55) * step(0.10, abs(d - 0.38) + 0.06 * step(0.0, u.y)); m = max(m, step(0.86, fract(p.z * 1.2)) * step(0.4, h2(floor(u * 9.0)))); }
	else m = step(abs(p.x), 0.045);
	vec3 c = mix(a, b, m);
	float er = smoothstep(0.70, 0.78, bruit(u * vec2(40.0, 5.0)) * 0.7 + g * 0.35);
	ALBEDO = mix(c, vec3(0.42), er * 0.5);
	ROUGHNESS = mix(rug, 0.6, er);
	METALLIC = met;
	CLEARCOAT = 0.7;
	CLEARCOAT_ROUGHNESS = 0.15;
}
