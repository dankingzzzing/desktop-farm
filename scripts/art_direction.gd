extends RefCounted

# Shared sRGB palette. source_color shader uniforms handle linear conversion.
const LEAF_OAK := Color("6a8854")
const LEAF_OAK_LIGHT := Color("76935d")
const LEAF_BIRCH := Color("72905a")
const LEAF_BIRCH_LIGHT := Color("7c9963")
const LEAF_FIR := Color("64835b")
const LEAF_FIR_LIGHT := Color("708f64")
const BARK := Color("8c7557")
const BARK_LIGHT := Color("b9b08e")
const MEADOW_DARK := Color("667f55")
const MEADOW_LIGHT := Color("8fa16d")

# The clock is measured in game hours. Keep light, water and ambience in phase.
static func daylight(hour: float) -> float:
 return smoothstep(5.5,8.0,hour) * (1.0-smoothstep(17.0,21.0,hour))

static func leaves(label: String) -> Color:
 var light := "sunlit" in label
 if "birch" in label:return LEAF_BIRCH_LIGHT if light else LEAF_BIRCH
 if "fir" in label:return LEAF_FIR_LIGHT if light else LEAF_FIR
 return LEAF_OAK_LIGHT if light else LEAF_OAK

static func roughness(kind: int, fallback: float) -> float:
 match kind:
  1:return .90
  2:return .94
  3:return .98
  4:return .95
  5:return .98
  6:return .38
 return maxf(.80,fallback)

# J9 shared material families. Variant 0 = shadow, 1 = body, 2 = edge.
# Each call returns an owned material; callers may cache it, but never modify another prop's material.
const FAMILY_COLORS := {
 "oak": ["654637","92744f","bc9163"],
 "end_grain": ["896842","ba9c6e","c5a77b"],
 "stone": ["65675f","888879","aea791"],
 "tile": ["475956","526968","738477"],
 "iron": ["485254","687777","8d9896"],
 "brass": ["806441","ab8553","c4a36e"],
 "painted_pump": ["435f5b","607874","80958c"],
 "glass": ["c2d0c7","dfece4","edf4ee"],
 "leaf": ["506449","78925f","aeb477"],
 "soil": ["796954","9c8868","bcad8e"],
}
const FAMILY_ROUGHNESS := {"oak":.73,"end_grain":.79,"stone":.83,"tile":.76,"iron":.44,"brass":.37,"painted_pump":.57,"glass":.14,"leaf":.72,"soil":.88}
const FAMILY_METALLIC := {"iron":.88,"brass":.86}
const DAY_KEY := Color("fff1d0")
const DAY_FILL := Color("d3e1d8")
const DAWN_KEY := Color("ffddbb")
const DAWN_FILL := Color("bdd0df")
const HOUR_HAZE := Color("a3b6ae")
const DAWN_HAZE := Color("d8c7bd")
static func family_color(family: String, variant: int = 0) -> Color:
 var colors: Array = FAMILY_COLORS.get(family, FAMILY_COLORS["stone"])
 return Color(colors[clampi(variant,0,2)])

static func family_material(family: String, variant: int = 0) -> StandardMaterial3D:
 var mat := StandardMaterial3D.new()
 mat.resource_name = "J9_" + family + "_" + str(clampi(variant,0,2))
 mat.albedo_color = family_color(family,variant)
 mat.roughness = float(FAMILY_ROUGHNESS.get(family,.83))
 mat.metallic = float(FAMILY_METALLIC.get(family,0.))
 if family == "glass":
  mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.albedo_color.a = .16
  mat.cull_mode = BaseMaterial3D.CULL_DISABLED
  mat.metallic_specular = .68
 elif family == "leaf":
  mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
 return mat
