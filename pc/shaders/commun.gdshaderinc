// Commun à toutes les matières : relief de la baie, pluie, variations.
global uniform float g_temps;
global uniform float g_mouille;      // 0 sec, 1 pluie battante
global uniform float g_vent;
global uniform vec3 g_rebond;        // lumière du soleil renvoyée par les murs et le sol
global uniform vec3 g_soleil_dir;
global uniform vec3 g_oeil;          // position de la caméra
global uniform vec4 g_drone;         // position, souffle des hélices
global uniform sampler2D g_hauteur : filter_linear, repeat_enable;
global uniform sampler2D g_normale : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_masques : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_biomes : source_color, filter_linear_mipmap, repeat_enable;   // teinte des cultures et des landes, force en alpha

const float DEMI = 3072.0;
const float PAS = 3.0;
const float NORD = 4416.0;                         // Corrèze prolonge la baie au nord
const vec2 MILIEU = vec2(0.0, -2208.0);
const vec2 MOITIE = vec2(3072.0, 5280.0);

// le monde se prolonge en miroir au-delà de ses bords
vec2 miroir(vec2 p) {
	vec2 q = mod(p - MILIEU + MOITIE, 4.0 * MOITIE);
	return min(q, 4.0 * MOITIE - q) - MOITIE + MILIEU;
}
vec2 uv_monde(vec2 p) {
	return clamp(((miroir(p) - MILIEU + MOITIE) / PAS + 0.5) / vec2(2048.0, 3520.0), vec2(0.00026, 0.00015), vec2(0.99974, 0.99985));
}
float relief(vec2 p) {
	// vers l'ouest et le sud, la terre plonge et laisse la mer ouverte
	float large = max(-p.x, p.y) - DEMI;
	return textureLod(g_hauteur, uv_monde(p), 0.0).r - max(0.0, large) * 0.45;
}
vec3 normale_sol(vec2 p, float lod) {
	vec2 q = mod(p - MILIEU + MOITIE, 4.0 * MOITIE);
	vec2 n = textureLod(g_normale, uv_monde(p), lod).rg * sign(2.0 * MOITIE - q);
	return vec3(n.x, sqrt(max(0.05, 1.0 - dot(n, n))), n.y);
}
float ondes(vec2 uv, float t) {      // ronds de pluie dans les flaques
	vec2 c = floor(uv);
	vec2 f = fract(uv) - 0.5;
	float h = fract(sin(dot(c, vec2(12.99, 78.23))) * 43758.5);
	float k = fract(t + h);
	float d = length(f - (vec2(fract(h * 17.0), fract(h * 31.0)) - 0.5) * 0.5);
	return sin((d - k * 0.45) * 60.0) * smoothstep(0.06, 0.0, abs(d - k * 0.45)) * (1.0 - k);
}
