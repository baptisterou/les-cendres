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
uniform int filtre = 0;

// Images à débloquer : la caméra change de pellicule, la scène reste lisible.
vec3 pellicule(vec3 c, vec2 uv, vec2 px) {
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	if (filtre == 1) { return vec3(smoothstep(0.03, 1.20, g)) * vec3(1.02, 1.0, 0.96); }
	if (filtre == 2) {
		vec3 s = mix(vec3(g), c, 0.75) * vec3(1.14, 1.0, 0.74) + vec3(0.05, 0.025, 0.0);
		return s * (0.97 + 0.03 * sin(t * 47.0));
	}
	if (filtre == 3) { return (mix(vec3(g), c, 1.25) + vec3(0.03, 0.0, 0.06)) * (0.93 + 0.07 * sin(px.y * 1.6)); }
	if (filtre == 4) { return vec3(0.12, 0.92, 0.32) * pow(g, 1.05) * (0.94 + 0.06 * sin(px.y * 1.2)); }
	if (filtre == 5) {
		vec3 a = mix(vec3(0.03, 0.0, 0.20), vec3(0.75, 0.05, 0.45), smoothstep(0.0, 0.55, g));
		a = mix(a, vec3(1.0, 0.50, 0.05), smoothstep(0.45, 0.85, g));
		return mix(a, vec3(1.0, 0.98, 0.78), smoothstep(0.82, 1.05, g));
	}
	if (filtre == 6) {
		vec3 s = mix(c * vec3(0.84, 1.0, 1.10), c * vec3(1.14, 1.0, 0.82), smoothstep(0.15, 0.7, g));
		return s * step(0.095, uv.y) * step(uv.y, 0.905);
	}
	if (filtre == 7) { return clamp(mix(vec3(g), c, 1.7) + (vec3(0.9, 0.1, 0.8) - 0.4) * (0.5 - g) * 0.35, 0.0, 1.0); }
	return c;
}

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	vec2 c = uv - 0.5;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float r2 = dot(c, c);
	float k = courbure + choc * 0.18;
	uv = 0.5 + c * (1.0 - k + k * r2 * 2.0) ;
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
	if (filtre > 0) { col = pellicule(col, UV, FRAGCOORD.xy); }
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
