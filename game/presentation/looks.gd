extends RefCounted

# Graphics choices offered in Settings. DEFAULTS is the Keep's own look.
# The rest come from The Unwritten Path.
const HEIGHTS := [144, 180, 240, 270, 360, 480, 540, 720, 900, 1080, 0]
const STYLES := {"keep": "Keep", "painted": "Painted", "classic": "Classic", "modern": "Modern", "van_gogh": "Van Gogh"}
const ARTS := {
	"keep": "Keep Grain", "off": "Off", "soft": "Soft Painted", "dreamy": "Dreamy", "brushwork": "Brushwork",
	"near72": "Near 72p", "near_paint": "Near Paint", "close_grain": "Close Grain",
	"seamless": "Seamless Grain", "fixed": "Fixed Grain",
}
const RENDERS := {
	"native": "Native", "average2": "2x Average", "grain2": "2x Grain", "paint2": "2x Paint",
	"average4": "4x Average", "grain4": "4x Grain", "paint4": "4x Paint",
}
const BLENDS := [0.25, 0.5, 0.75, 1.0]
const DEFAULTS := {"height": 180, "style": "keep", "art": "keep", "render": "native", "blend": 0.5}

const CANVAS := {"soft": 1, "dreamy": 2, "brushwork": 3, "near72": 4}
const GRAIN := {"off": 1, "near_paint": 2, "close_grain": 3, "seamless": 4, "fixed": 5}

# Material half of a look. WorldView handles the picture half.
static func apply_materials(prefs: Dictionary) -> void:
	preload("res://game/art/pigments.gd").use_style("keep" if prefs.style == "van_gogh" else prefs.style)
	RenderingServer.global_shader_parameter_set("surface_strokes", prefs.style == "van_gogh")
	RenderingServer.global_shader_parameter_set("surface_grain", GRAIN.get(prefs.art, 0))

static func scale(render: String) -> int:
	return 1 if render == "native" else int(render.right(1))
