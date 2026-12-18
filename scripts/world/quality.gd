class_name Quality
extends RefCounted
## Scenery quality tiers, so the world runs smoothly on modest tablets.
## "auto" starts at Balanced on phones, tablets and web, High elsewhere.
## Each tier trims what costs most on a tablet GPU: dense meadow instances and
## how far they draw, forest density, the shadow map and which props cast
## shadows, how far faces keep their eyes and mouths, how far people are
## drawn at all, MSAA, and the 3D resolution (the UI always stays sharp).

const TIERS := {
	"high": {
		"cover_density": 1.0, "cover_range": 34.0, "forest_density": 1.0,
		"shadow_distance": 40.0, "shadow_size": 4096, "msaa": Viewport.MSAA_2X,
		"render_scale": 1.0, "mist": 1.0, "face_range": 22.0, "small_shadows": true, "lod_threshold": 1.0, "character_range": 0.0,
	},
	"medium": {
		"cover_density": 0.55, "cover_range": 23.0, "forest_density": 0.65,
		"shadow_distance": 22.0, "shadow_size": 2048, "msaa": Viewport.MSAA_DISABLED,
		"render_scale": 0.85, "mist": 0.6, "face_range": 15.0, "small_shadows": false, "lod_threshold": 2.5, "character_range": 46.0,
	},
	"low": {
		"cover_density": 0.3, "cover_range": 20.0, "forest_density": 0.5,
		"shadow_distance": 16.0, "shadow_size": 1024, "msaa": Viewport.MSAA_DISABLED,
		"render_scale": 0.7, "mist": 0.3, "face_range": 11.0, "small_shadows": false, "lod_threshold": 5.0, "character_range": 35.0,
	},
}


## The tier in effect: the setting, or the device's default for "auto".
static func tier() -> String:
	var chosen := str(Settings.get_value("scenery_quality"))
	if TIERS.has(chosen):
		return chosen
	return "medium" if OS.has_feature("mobile") or OS.has_feature("web") else "high"


static func value(key: String) -> Variant:
	return TIERS[tier()][key]


static func adaptive() -> bool:
	return Settings.get_value("scenery_quality") == "auto" and (OS.has_feature("mobile") or OS.has_feature("web"))


## Tablet panels often have more than four million pixels. Limit the
## number shaded per frame even when the browser reports a high pixel ratio.
static func render_scale(size: Vector2i, chosen: String, pressure: int) -> float:
	var scale: float = TIERS[chosen].render_scale
	if chosen == "high" or size.x <= 0 or size.y <= 0:
		return scale
	var pixels := 1280000.0 if chosen == "medium" else 740000.0
	if pressure == 1:
		scale = 0.73
		pixels = 900000.0
	elif pressure >= 2:
		scale = 0.63
		pixels = 620000.0
	return clampf(sqrt(pixels / size.x / size.y), 0.35, scale)


## Applies the tier's screen-wide costs (MSAA, 3D resolution, shadow map).
## Scenery density takes effect the next time the world is built.
static func apply_viewport(viewport: Viewport, pressure := 0) -> void:
	viewport.msaa_3d = value("msaa")
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = render_scale(viewport.get_window().size, tier(), pressure)
	viewport.mesh_lod_threshold = value("lod_threshold") if pressure == 0 else 5.0
	RenderingServer.directional_shadow_atlas_set_size(int(value("shadow_size")) if pressure == 0 else 1024, true)
