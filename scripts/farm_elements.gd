extends RefCounted

const SAVE_KEY:="expedition_element"
const MAX_CASTS:=3
const FIRE_DAMAGE:=2
const FIRE_REACH:=2.65
const TYPES:={
 "fire":{"name":"火","crop":"ember_pepper","skill":"炽火斩","color":"d87546","effect":"在对手停顿时造成 2 点伤害，距离比普通攻击更远。"},
 "water":{"name":"水","crop":"dew_mint","skill":"露水护盾","color":"56a9c0","effect":"挡住下一次命中。护盾被击破后可再次施放。"},
 "wind":{"name":"风","crop":"wind_bell","skill":"清风步","color":"a28bd0","effect":"向移动方向快速闪避，距离更长，可在普通闪避冷却时施放。"}
}
const COMBAT_ROUTES:=["bridge","escort","core"]
var farm: Node

func setup(owner: Node) -> void:
 farm=owner
 farm.progress_data[SAVE_KEY]=selected()

func selected() -> String:
 var value: Variant=farm.progress_data.get(SAVE_KEY,"")
 return value if value is String and TYPES.has(value) else ""

func charges(element: String) -> int:
 if not TYPES.has(element):return 0
 return clampi(int(farm.inventory.get(TYPES[element].crop,0)),0,MAX_CASTS)

func choose(element: String) -> bool:
 if element!="" and charges(element)==0:return false
 var previous:=selected()
 if element==previous:return true
 farm.progress_data[SAVE_KEY]=element
 if not farm.save_game():
  farm.progress_data[SAVE_KEY]=previous
  farm.message.emit("元素备战未保存，请重试。")
  return false
 farm.changed.emit()
 return true

func snapshot() -> Array:
 return [selected(),charges("fire"),charges("water"),charges("wind")]
