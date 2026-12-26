shader_type canvas_item;
// Image de la caméra embarquée : courbure d'objectif, vitesse, grain, parasites.
uniform sampler2D ecran : hint_screen_texture, filter_linear, repeat_disable;
uniform float vitesse = 0.0;    // 0..1
uniform float parasite = 0.0;   // 0..1
uniform float choc = 0.0;       // 0..1
uniform float flow = 0.0;       // 0..1
uniform float courbure = 0.06;
uniform float gris = 0.0;
uniform float t = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	vec2 c = uv - 0.5;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float r2 = dot(c, c);
	float k = courbure + choc * 0.18;
	uv = 0.5 + c * (1.0 - k * 0.5 + k * r2 * 2.0) ;
	if (parasite > 0.01) {
		float l = floor(uv.y * 90.0);
		float b = step(1.0 - parasite * 0.35, h(vec2(l, floor(t * 24.0))));
		uv.x += b * (h(vec2(l, t)) - 0.5) * 0.22 * parasite;
		uv.y += step(0.985, h(vec2(floor(t * 9.0), 3.0))) * parasite * 0.08;
	}
	float ca = 0.0012 + vitesse * 0.0045 + choc * 0.014 + parasite * 0.008;
	vec2 d = c * r2 * 4.0;
	vec3 col;
	col.r = textureLod(ecran, uv + d * ca, 0.0).r;
	col.g = textureLod(ecran, uv, 0.0).g;
	col.b = textureLod(ecran, uv - d * ca, 0.0).b;
	if (vitesse > 0.05) {
		vec3 s = col;
		float j = h(FRAGCOORD.xy + t) * 0.5;
		float f = vitesse * smoothstep(0.10, 0.50, r2) * 0.05;
		for (int i = 1; i <= 4; i++) { s += textureLod(ecran, uv - c * f * (float(i) + j) * 0.25, 0.0).rgb; }
		col = mix(col, s / 5.0, smoothstep(0.07, 0.26, r2));
	}
	float bruit = h(FRAGCOORD.xy + fract(t) * 91.0) - 0.5;
	col += bruit * (0.022 + parasite * 0.22);
	float g = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(g), max(parasite * 0.5, gris));
	float vig = smoothstep(0.62, 0.18, r2 * (1.0 + vitesse * 0.35));
	col *= mix(0.55, 1.0, vig);
	col += flow * smoothstep(0.17, 0.5, r2) * vec3(0.06, 0.42, 0.36) * (0.7 + 0.3 * sin(t * 6.0));
	col += choc * smoothstep(0.1, 0.5, r2) * vec3(0.7, 0.08, 0.04);
	COLOR = vec4(col, 1.0);
}
