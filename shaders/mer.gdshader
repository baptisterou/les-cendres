shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 creux : source_color = vec3(0.05, 0.32, 0.42);
uniform vec3 crete : source_color = vec3(0.35, 0.80, 0.78);
varying vec3 mp;
float v(vec2 p, float t) {
	return sin(p.x * 0.55 + t) * 0.22 + sin(p.x * 0.21 - p.y * 0.4 + t * 0.7) * 0.32 + sin(p.y * 0.8 + t * 1.3) * 0.12;
}
void vertex() {
	mp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += v(mp.xz, TIME * 1.4);
}
void fragment() {
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	NORMAL = n.z < 0.0 ? -n : n;
	float k = v(mp.xz, TIME * 1.4);
	ALBEDO = mix(creux, crete, smoothstep(-0.4, 0.6, k)) + smoothstep(0.42, 0.5, k) * 0.35;
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
}
