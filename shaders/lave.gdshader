shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Lave : croûte sombre qui dérive, coeur incandescent dans les fentes.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 coule = vec2(0.02, 0.0);
uniform float vagues = 1.0;
uniform float profond = 0.0;   // 1 : s'assombrit sous la surface
varying float creux;
uniform float eclat = 1.0;
varying vec3 mp;
void vertex() {
	vec3 g = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(g.x * 0.9 + TIME * 1.1) * 0.10 + sin(g.x * 0.37 - TIME * 0.7 + g.z) * 0.16) * vagues;
	mp = g;
	creux = -min(VERTEX.y, 0.0);
}
void fragment() {
	vec2 p = vec2(mp.x, mp.y * 0.8 + mp.z) * 0.045;
	float a = texture(grain, p + coule * TIME).r;
	float b = texture(grain, p * 1.9 - coule.yx * TIME * 0.7 + a * 0.16).r;
	float k = abs(a - 0.5) * 2.2 + abs(b - 0.5) * 1.1;
	float feu = 1.0 - smoothstep(0.02, 0.85, k);
	vec3 c = mix(vec3(0.34, 0.04, 0.04), vec3(0.90, 0.17, 0.03), smoothstep(0.0, 0.5, feu));
	c = mix(c, vec3(1.0, 0.62, 0.12), smoothstep(0.45, 0.95, feu));
	c = mix(c, vec3(1.0, 0.95, 0.62), smoothstep(0.92, 1.0, feu) * 0.7);
	c = mix(c, vec3(0.30, 0.03, 0.03), profond * smoothstep(0.2, 4.5, creux) * 0.92);
	c = mix(vec3(0.42, 0.06, 0.05), c, eclat);
	ALBEDO = c * (0.95 + feu * 0.25);
}
