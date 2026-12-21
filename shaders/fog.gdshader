// Brume de cendre qui dérive en deux couches.
shader_type canvas_item;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(0.75, 0.7, 0.66, 1.0);
uniform float density = 0.22;
uniform vec2 drift = vec2(0.012, 0.02);
uniform float scale = 1.4;
uniform vec2 offset = vec2(0.0);

void fragment() {
	vec2 uv = SCREEN_UV * vec2(1.0, 2.2) * scale + offset;
	float a = texture(noise, uv * 0.6 + TIME * drift).r;
	float b = texture(noise, uv * 1.3 - TIME * drift * 1.7 + 0.37).r;
	float f = smoothstep(0.35, 0.95, a * 0.65 + b * 0.5);
	COLOR = vec4(tint.rgb, f * density);
}
