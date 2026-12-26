extends RefCounted

const SHEET := preload("res://assets/ui/crayon/recipe_icons_42.png")
const KEYS := ["pumpkin_mantou","carrot_noodles","garden_chow_mein","tomato_pasta","corn_pancake","veggie_buns","honey_pancake","strawberry_tart","moon_pie","noodle_flake_soup","griddle_corn_cake","duck_yolk_pastry","honey_pumpkin_cakes","forest_tea_cake","strawberry_bun","pumpkin_soup","strawberry_milk","corn_chowder","egg_custard","honey_milk","truffle_omelet","star_milk","bread_pudding","pan_fish","fish_soup","golden_fish_strips","corn_steamed_fish","pork_stew","honey_roast_pork","cabbage_roll","tomato_egg_pork","corn_chicken_soup","chicken_salad","fried_chicken","pumpkin_chicken","beef_stew","claypot_beef","pepper_steak","duck_stew","peking_duck","rabbit_pot","truffle_rabbit"]
static var _icons: Dictionary={}

static func has(key: String) -> bool:
 return key in KEYS

static func texture(key: String) -> Texture2D:
 if _icons.has(key):return _icons[key]
 var i:=KEYS.find(key)
 if i<0:return null
 var tile:=AtlasTexture.new()
 tile.atlas=SHEET
 tile.region=Rect2((i%7)*128,floori(float(i)/7.)*128,128,128)
 tile.filter_clip=true
 _icons[key]=tile
 return tile
