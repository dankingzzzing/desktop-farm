extends RefCounted

# One catalogue is shared by the price board, pantry and printed commodity desk.
const GROUPS=[
 {"id":"vegetables","name":"蔬菜粮作","caption":"菜园与麦田","icon":"carrot","keys":["carrot","pumpkin","corn","wheat","flour","tomato","cabbage"]},
 {"id":"meat","name":"肉类水产","caption":"牧场与溪流","icon":"fish","keys":["beef","pork","chicken_meat","duck_meat","rabbit_meat","fish"]},
 {"id":"dairy","name":"蛋奶蜂蜜","caption":"每天的小收获","icon":"milk","keys":["egg","duck_egg","milk","goat_milk","honey"]},
 {"id":"fruit","name":"果物山珍","caption":"果香与林间风味","icon":"strawberry","keys":["strawberry","truffle","milk_tea_tree","bread_tree","starberry","moonpumpkin"]},
 {"id":"meals","name":"熟食料理","caption":"厨房出品","icon":"veg_soup","keys":["beef_stew","star_milk","moon_pie","bread_pudding","veg_soup","pumpkin_soup","strawberry_milk","corn_pancake","pan_fish","pork_stew","chicken_pie","duck_stew","rabbit_pot","tomato_eggs","baked_pumpkin","veggie_salad","corn_chowder","egg_custard","wheat_bread","mill_bread","strawberry_tart","honey_milk","honey_pancake","honey_roast_pork","cabbage_roll","fish_soup","tomato_pasta","truffle_omelet","rabbit_pie","pepper_steak","roast_beef","steamed_fish","crispy_fish","garden_stir_fry","griddle_corn_cake","claypot_beef","mortar_jam","hodgepodge"]},
 {"id":"goods","name":"牧场物产","caption":"柔软与惊喜","icon":"wool","keys":["wool","treasure","heart"]}
]
static func group_for(key: String) -> String:
 for catalog_group in GROUPS:
  if key in catalog_group["keys"]:return catalog_group["id"]
 return "goods"
static func group(id: String) -> Dictionary:
 for item in GROUPS:
  if item["id"]==id:return item
 return GROUPS[0]
