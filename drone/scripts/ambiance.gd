class_name Ambiance
## Réglages d'image : ton, halo, adaptation de l'œil.

static var clarte := 1.0   # réglage propre à chaque carte

static func cree(infos: Dictionary) -> Environment:
	clarte = infos.get("clarte", 1.0)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.0
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.glow_strength = 1.0
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.3
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.adjustment_enabled = true
	e.adjustment_contrast = infos.get("contraste", 1.03)
	e.adjustment_saturation = infos.get("saturation", 1.12)
	return e

## L'œil s'ouvre dans le noir et se ferme au soleil.
static func exposition(l: Color) -> float:
	var m := l.r * 0.3 + l.g * 0.55 + l.b * 0.15 + l.a * 0.5
	return clampf(0.80 / pow(m + 0.02, 0.55) / (1.0 + 0.20 * maxf(0.0, m - 1.0)), 0.28, 5.0) * clarte      # le plein soleil ne doit pas brûler les façades

static func force_phare(l: Color) -> float:
	var m := l.r * 0.3 + l.g * 0.55 + l.b * 0.15 + l.a * 0.3
	return 0.5 * clampf(1.0 - m / 0.20, 0.0, 1.0)
