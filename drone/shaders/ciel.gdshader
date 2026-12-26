shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;
global uniform float g_expo;
global uniform float g_temps;
uniform vec3 zenith;
uniform vec3 horizon;
uniform vec3 sol;
uniform vec3 lueur;
uniform vec3 soleil_dir;
uniform vec3 soleil_coul;
uniform vec4 nuages = vec4(0.5, 0.9, 0.35, 1.0); // couverture, netteté, ombre, étoiles à 0
uniform float etoiles = 0.0;
uniform float disque = 1.0;
uniform mediump sampler2D bruit : filter_linear_mipmap, repeat_enable;
varying vec3 dir;

void vertex() {
	dir = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = -POSITION.w * 0.999999;
}

void fragment() {
	vec3 d = normalize(dir);
	float h = d.y;
	float s = max(dot(d, soleil_dir), 0.0);
	vec3 c = mix(horizon, zenith, pow(max(h, 0.0), 0.55));
	c = mix(c, sol + horizon * 0.35, smoothstep(0.0, -0.25, h));
	c += lueur * (pow(s, 6.0) * 0.35 + pow(s, 48.0) * 0.8);
	if (h > 0.0) {
		vec2 u = d.xz / (h + 0.12);
		float n = texture(bruit, u * 0.055 + g_temps * 0.0006).r * 0.6 + texture(bruit, u * 0.17 - g_temps * 0.0010).r * 0.28 + texture(bruit, u * 0.6).r * 0.12;
		float o = texture(bruit, (u + soleil_dir.xz * 0.35) * 0.055 + g_temps * 0.0006).r;
		float m = smoothstep(1.0 - nuages.x, 1.0 - nuages.x + 0.38 / nuages.y, n) * smoothstep(0.0, 0.16, h);
		vec3 clair = horizon * 1.05 + soleil_coul * (0.10 + 0.32 * pow(s, 5.0));
		vec3 sombre = mix(horizon, zenith, 0.55) * (1.0 - nuages.z);
		c = mix(c, mix(clair, sombre, smoothstep(0.35, 0.75, o)), m * 0.92);
		vec2 e = d.xz / (1.0 + h) * 190.0;
		vec2 ce = floor(e);
		float r = fract(sin(dot(ce, vec2(127.1, 311.7))) * 43758.5);
		float et = step(0.985, r) * smoothstep(0.5, 0.0, length(fract(e) - 0.5)) * (0.6 + 0.4 * sin(g_temps * 3.0 + r * 900.0));
		c += vec3(0.8, 0.9, 1.0) * et * etoiles * (1.0 - m) * smoothstep(0.02, 0.3, h);
		c += soleil_coul * disque * smoothstep(0.99945, 0.9997, s) * 9.0 * (1.0 - m * 0.9);
	}
	ALBEDO = c * g_expo * 1.7;
}
