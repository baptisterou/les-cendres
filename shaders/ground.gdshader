// Sol de cendre : dunes, traces, éclats de verre qui scintillent.
shader_type canvas_item;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 low : source_color = vec4(0.22, 0.205, 0.195, 1.0);
uniform vec4 high : source_color = vec4(0.47, 0.44, 0.415, 1.0);
uniform vec4 moss : source_color = vec4(0.12, 0.42, 0.36, 1.0);
uniform vec2 center = vec2(1700.0);
uniform float moss_radius = 0.0;

varying vec2 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 p = world / 900.0;
	float n = texture(noise, p).r * 0.6 + texture(noise, p * 3.1 + 0.2).r * 0.3 + texture(noise, p * 9.0).r * 0.1;
	// Rides de vent sur les dunes.
	float ripple = sin((world.x * 0.7 + world.y * 0.25) * 0.045 + n * 9.0) * 0.5 + 0.5;
	vec3 col = mix(low.rgb, high.rgb, n * 0.85 + ripple * 0.12);
	// Éclats de verre.
	vec2 cell = floor(world / 14.0);
	float h = hash(cell);
	if (h > 0.997 && length(fract(world / 14.0) - 0.5) < 0.18) {
		col += vec3(0.5, 0.45, 0.4) * (0.5 + 0.5 * sin(TIME * 3.0 + h * 50.0));
	}
	// La Repousse autour du Foyer.
	float dm = length(world - center);
	float m = (1.0 - smoothstep(moss_radius * 0.6, moss_radius, dm)) * smoothstep(0.45, 0.7, texture(noise, p * 4.0).r);
	col = mix(col, moss.rgb * (0.7 + n * 0.6), m * 0.85);
	COLOR = vec4(col, 1.0);
}
