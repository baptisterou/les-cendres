shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// UV.x : matière (0 habit, 1 peau, 2 cheveux, 3 pantalon, 4 chaussures, 5 blanc, 6 or, 7 noir), UV.y : membre
// INSTANCE_CUSTOM : x graine, y marche, z assis, w surbrillance
varying vec3 teinte;
varying float lum;
vec3 lin(vec3 c) { return pow(c, vec3(1.55)); }
mat2 rot(float a) { return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); }
void vertex() {
	float g = INSTANCE_CUSTOM.x;
	float marche = INSTANCE_CUSTOM.y;
	float assis = INSTANCE_CUSTOM.z;
	float t = TIME * 9.0 + g * 40.0;
	int m = int(UV.x + 0.5);
	int mb = int(UV.y + 0.5);
	float s = sin(t);
	if (mb == 1 || mb == 2) {
		float a = (mb == 1 ? s : -s) * 0.65 * marche - 1.35 * assis;
		vec2 p = vec2(VERTEX.y - 0.46, VERTEX.z);
		p = rot(a) * p;
		VERTEX.y = p.x + 0.46;
		VERTEX.z = p.y;
		NORMAL.yz = rot(a) * NORMAL.yz;
	} else if (mb == 3 || mb == 4) {
		float bal = (mb == 3 ? -s : s) * 0.6 * marche;
		float jeu = assis * (-0.95 + 0.22 * sin(TIME * (2.0 + g * 2.0) + g * 30.0 + (mb == 3 ? 0.0 : 2.0)));
		float a = bal + jeu;
		vec2 p = vec2(VERTEX.y - 0.88, VERTEX.z);
		p = rot(a) * p;
		VERTEX.y = p.x + 0.88;
		VERTEX.z = p.y;
		NORMAL.yz = rot(a) * NORMAL.yz;
	}
	VERTEX.y += abs(cos(t)) * 0.045 * marche;
	float resp = sin(TIME * 2.0 + g * 50.0);
	if (VERTEX.y > 0.9) { VERTEX.x += resp * 0.008; VERTEX.z += sin(TIME * 1.3 + g * 20.0) * 0.012; }
	float gp = fract(g * 7.13);
	float gc = fract(g * 13.7);
	vec3 peau = gp < 0.35 ? vec3(0.98, 0.80, 0.68) : gp < 0.6 ? vec3(0.88, 0.66, 0.50) : gp < 0.8 ? vec3(0.66, 0.44, 0.31) : vec3(0.42, 0.27, 0.20);
	vec3 chev = gc < 0.3 ? vec3(0.16, 0.11, 0.11) : gc < 0.55 ? vec3(0.42, 0.25, 0.15) : gc < 0.75 ? vec3(0.88, 0.68, 0.36) : gc < 0.88 ? vec3(0.70, 0.30, 0.16) : vec3(0.80, 0.78, 0.80);
	vec3 pant = mix(vec3(0.17, 0.18, 0.28), vec3(0.42, 0.36, 0.36), fract(g * 3.1));
	vec3 c = COLOR.rgb;
	if (m == 1) c = peau;
	else if (m == 2) c = chev;
	else if (m == 3) c = pant;
	else if (m == 4) c = vec3(0.13, 0.10, 0.12);
	else if (m == 5) c = vec3(0.97, 0.95, 0.92);
	else if (m == 6) c = vec3(0.92, 0.72, 0.32);
	else if (m == 7) c = vec3(0.08, 0.07, 0.10);
	else if (m == 8) c = vec3(0.86, 0.85, 0.88);
	teinte = lin(c);
	lum = INSTANCE_CUSTOM.w;
}
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = teinte;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	EMISSION = vec3(1.0, 0.62, 0.5) * f * 0.14 + teinte * 0.10 + vec3(1.0, 0.25, 0.2) * lum * (0.25 + 0.2 * sin(TIME * 7.0));
}
