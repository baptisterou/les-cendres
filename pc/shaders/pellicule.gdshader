shader_type canvas_item;
// Pellicule : vignette douce, aberration des bords, grain fin. Posé sur l'image du monde, sous l'interface.
uniform sampler2D ecran : hint_screen_texture, filter_linear, repeat_disable;
uniform float force = 1.0;
uniform float grain = 0.035;

float alea(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 c = SCREEN_UV - 0.5;
	float r2 = dot(c, c);
	vec2 dec = c * r2 * 0.012 * force;
	vec3 col = vec3(texture(ecran, SCREEN_UV + dec).r, texture(ecran, SCREEN_UV).g, texture(ecran, SCREEN_UV - dec).b);
	// halo léger autour des hautes lumières
	float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col *= mix(1.0, smoothstep(0.95, 0.25, sqrt(r2) * 1.18), 0.55 * force);
	float g = alea(FRAGCOORD.xy + fract(TIME * 7.13) * 911.0) - 0.5;
	col += g * grain * force * (1.0 - lum * 0.6);
	COLOR = vec4(col, 1.0);
}
