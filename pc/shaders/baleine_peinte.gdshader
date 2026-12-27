shader_type spatial;
render_mode depth_draw_never, cull_disabled, diffuse_burley;
// Une baleine peinte au rouleau : corps, ventre strié, nageoire, queue, œil ; coulures et usure du mur.
uniform sampler2D bruit : repeat_enable;
global uniform float g_nuit;
float el(vec2 p, vec2 c, vec2 r) { vec2 q = (p - c) / r; return (length(q) - 1.0) * min(r.x, r.y); }
float seg(vec2 p, vec2 a, vec2 b, float r0, float r1) { vec2 d = b - a; float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); return length(p - a - d * t) - mix(r0, r1, t); }
float fond(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, (0.5 - UV.y));
	float n = texture(bruit, UV * vec2(3.0, 1.5)).r; float n2 = texture(bruit, UV * vec2(14.0, 7.0)).g;
	p += (n - 0.5) * 0.012;
	float x = p.x;
	float corps = el(p, vec2(-0.30, 0.02), vec2(0.52, 0.25));
	corps = fond(corps, seg(p, vec2(0.0, 0.04), vec2(0.62, 0.10), 0.17, 0.035), 0.12);
	float q = min(seg(p, vec2(0.60, 0.10), vec2(0.86, 0.32), 0.05, 0.012), seg(p, vec2(0.60, 0.10), vec2(0.90, -0.06), 0.045, 0.010));
	corps = fond(corps, q, 0.05);
	float nag = seg(p, vec2(-0.32, -0.12), vec2(-0.05, -0.40), 0.075, 0.012);
	float a = smoothstep(0.006, -0.006, min(corps, nag));
	float ventre = smoothstep(-0.02, -0.06, p.y + 0.10 * (x + 0.3)) * smoothstep(0.15, 0.0, x) * step(corps, -0.012);
	float str = smoothstep(0.35, 0.5, abs(fract((p.y * 1.0 + x * 0.12) * 26.0) - 0.5) * 2.0);
	vec3 c = mix(vec3(0.05, 0.20, 0.34), vec3(0.09, 0.42, 0.56), clamp(p.y * 2.2 + 0.5 + (n - 0.5) * 0.8, 0.0, 1.0));
	c = mix(c, vec3(0.86, 0.88, 0.82), ventre * mix(0.35, 1.0, str));
	c = mix(c, vec3(0.045, 0.16, 0.28), smoothstep(0.006, -0.006, nag) * step(corps, 0.0) * 0.85);
	float o = length(p - vec2(-0.60, 0.015));
	c = mix(c, vec3(0.95), smoothstep(0.030, 0.026, o)); c = mix(c, vec3(0.02), smoothstep(0.019, 0.015, o));
	float point = smoothstep(0.30, 0.22, length(fract(p * 17.0) - 0.5)) * step(0.62, texture(bruit, floor(p * 17.0) * 0.137).b) * step(corps, -0.02) * (1.0 - ventre);
	c = mix(c, vec3(0.80, 0.93, 0.92), point);
	// coulures sous le trait
	float col = step(0.72, texture(bruit, vec2(UV.x * 9.0, 0.3)).r); float bas = smoothstep(0.10 * n2 + 0.02, 0.0, corps) * step(p.y, 0.0);
	a = max(a, col * bas * 0.7);
	a *= smoothstep(0.20, 0.34, n2 * 0.7 + n * 0.45);
	ALBEDO = c; ALPHA = a * 0.94 * smoothstep(0.55, 0.95, COLOR.a); ROUGHNESS = 0.8;
	EMISSION = c * g_nuit * 0.010;
}
