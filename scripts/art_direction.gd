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
