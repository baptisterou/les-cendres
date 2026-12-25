shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, cull_disabled;
// Ciel peint : dégradé, astre, nuages étirés, étoiles, croissant, rayons.
uniform vec3 haut : source_color;
uniform vec3 milieu : source_color;
uniform vec3 bas : source_color;
uniform vec3 halo : source_color;
uniform float etoiles = 0.0;
uniform float nuages = 1.0;
uniform float rayons = 0.0;
uniform float disque_soleil = 1.0;
uniform vec2 soleil = vec2(0.72, 0.42);
uniform vec2 lune = vec2(0.3, 0.8);
uniform float taille_lune = 0.05;
uniform float vis_lune = 1.0;
uniform float ratio = 0.5;
uniform float defile = 0.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 u = vec2(UV.x, 1.0 - UV.y);
	vec3 c = mix(bas, milieu, smoothstep(0.08, 0.5, u.y));
	c = mix(c, haut, smoothstep(0.42, 1.0, u.y));
	vec2 a = vec2(ratio, 1.0);
	float d = length((u - soleil) * a);
	c += halo * (0.60 * exp(-d * 4.0) + smoothstep(0.052, 0.046, d) * 0.9 * disque_soleil) * (1.0 - etoiles);
	float n = texture(grain, vec2(u.x * ratio * 0.7 + TIME * 0.002, u.y * 2.2 + defile * 0.02)).r;
	float n2 = texture(grain, vec2(u.x * ratio * 1.6 - TIME * 0.003, u.y * 4.5 + defile * 0.035)).r;
	float nu = smoothstep(0.5, 0.85, n * 0.65 + n2 * 0.4) * nuages;
	c = mix(c, mix(c, halo, 0.6) + 0.06, nu * 0.55 * (1.0 - etoiles * 0.7));
	// rayons venus d'en haut
	vec2 r = (u - vec2(0.62, 1.25)) * a;
	float an = atan(r.x, -r.y);
	float ra = texture(grain, vec2(an * 0.9 + TIME * 0.006, 0.3)).r * texture(grain, vec2(an * 2.1 - TIME * 0.009, 0.7)).r;
	c += halo * smoothstep(0.16, 0.42, ra) * rayons * smoothstep(1.7, 0.3, length(r)) * 0.55;
	vec2 g = (u + vec2(0.0, defile * 0.004)) * a * 34.0;
	vec2 id = floor(g);
	float q = h(id);
	vec2 o = vec2(h(id + 3.1), h(id + 7.7)) * 0.7 + 0.15;
	float s = smoothstep(0.11 * q, 0.0, length(fract(g) - o)) * step(0.5, q);
	c += vec3(0.95, 0.95, 1.0) * s * etoiles * (0.7 + 0.5 * sin(TIME * (1.0 + q * 3.0) + q * 40.0));
	vec2 m = (u - lune) * a / taille_lune;
	float disque = smoothstep(1.0, 0.96, length(m));
	float creux = smoothstep(0.86, 0.90, length(m - vec2(-0.12, 0.34)));
	vec3 cl = vec3(1.0, 0.96, 0.84);
	c = mix(c, cl, disque * creux * vis_lune);
	c += cl * 0.24 * exp(-length(m) * 0.9) * vis_lune;
	ALBEDO = c;
}
