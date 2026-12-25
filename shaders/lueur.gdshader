shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Voiles de lumière : rayons, halos, souffles. COLOR = teinte et force ; UV fond vers les bords.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 defile = vec2(0.0, 0.0);
uniform vec2 maille = vec2(1.0, 0.25);
uniform float voile = 0.0;     // 0 : lumière lisse, 1 : traversée de volutes
uniform float force = 1.0;
uniform float rond = 0.0;      // 1 : halo rond
varying vec3 mp;
void vertex() { mp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 b = UV * (1.0 - UV) * 4.0;
	float k = smoothstep(0.0, 1.0, b.x) * smoothstep(0.0, 0.8, b.y);
	k = mix(k, pow(clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0), 1.8), rond);
	float n = texture(grain, mp.xy * maille * 0.3 + defile * TIME).r;
	k *= mix(1.0, smoothstep(0.35, 0.8, n) * 1.6, voile);
	ALBEDO = COLOR.rgb * k * COLOR.a * force;
}
