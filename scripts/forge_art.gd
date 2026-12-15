extends RefCounted

const SHEET := preload("res://assets/ui/forge_icons.png")
const Craft := preload("res://scripts/craft_icons.gd")
const ICONS := ["anvil","heat","quench","hammer","steady","crit","chip","shatter","iron","wheat","honey","fish","moon",
 "pumpkin","tomato","corn","strawberry","moonpumpkin","return","sell","scrap","lock","buff","star"]
static var _cache: Dictionary = {}

static func icon(key: String) -> Texture2D:
 if Craft.WEAPONS.has(key):return Craft.weapon(key)
 if not _cache.has(key):
  var index:=maxi(0,ICONS.find(key))
  var tile:=AtlasTexture.new()
  tile.atlas=SHEET
  @warning_ignore("integer_division")
  tile.region=Rect2(index%6*64,index/6*64,64,64)
  tile.filter_clip=true
  _cache[key]=tile
 return _cache[key]
