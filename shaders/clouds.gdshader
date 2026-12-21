// Ombres de nuages qui glissent sur la ville, calculées en coordonnées du monde.
shader_type canvas_item;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 cam = vec2(0.0);
uniform vec2 view = vec2(720.0, 1280.0);
uniform float strength = 0.22;
uniform vec2 wind = vec2(18.0, 7.0);

void fragment() {
	vec2 world = cam + (UV - 0.5) * view;
	vec2 p = (world + wind * TIME) / 2600.0;
	float n = texture(noise, p).r * 0.65 + texture(noise, p * 2.3 + 0.37).r * 0.35;
	float shadow = smoothstep(0.5, 0.68, n);
	// Bords chauds : un léger voile doré là où le soleil passe.
	float sun = smoothstep(0.45, 0.2, n);
	COLOR = mix(vec4(1.0, 0.86, 0.6, sun * 0.06), vec4(0.06, 0.08, 0.2, shadow * strength), shadow);
}
