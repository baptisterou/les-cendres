// Obscurité qui recouvre le monde, percée par le Foyer et la lanterne du Veilleur.
shader_type canvas_item;

uniform vec2 foyer = vec2(0.0);
uniform float foyer_radius = 300.0;
uniform vec2 lantern = vec2(0.0);
uniform float lantern_radius = 140.0;
uniform vec2 fox = vec2(-9999.0);
uniform float fox_radius = 0.0;
uniform float darkness = 0.72;
uniform vec4 night_color : source_color = vec4(0.03, 0.03, 0.06, 1.0);
uniform float flicker = 1.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float df = length(world - foyer) / (foyer_radius * flicker);
	float dl = length(world - lantern) / lantern_radius;
	float lit = max(1.0 - smoothstep(0.55, 1.35, df), (1.0 - smoothstep(0.2, 1.0, dl)) * 0.75);
	if (fox_radius > 1.0) {
		float dx = length(world - fox) / fox_radius;
		lit = max(lit, (1.0 - smoothstep(0.1, 1.0, dx)) * 0.85);
	}
	COLOR = vec4(night_color.rgb, darkness * (1.0 - lit));
}
