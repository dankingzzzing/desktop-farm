extends RefCounted

# One catalogue is shared by the price board, pantry and printed commodity desk.
const GROUPS=[
 {"id":"vegetables","name":"蔬菜粮作","caption":"菜园与麦田","icon":"carrot","keys":["carrot","pumpkin","corn","wheat","flour","tomato","cabbage"]},
 {"id":"meat","name":"肉类水产","caption":"牧场与溪流","icon":"fish","keys":["beef","pork","chicken_meat","duck_meat","rabbit_meat","fish"]},
 {"id":"dairy","name":"蛋奶蜂蜜","caption":"每天的小收获","icon":"milk","keys":["egg","duck_egg","milk","goat_milk","honey"]},
 {"id":"fruit","name":"果物山珍","caption":"果香与林间风味","icon":"strawberry","keys":["strawberry","truffle","milk_tea_tree","bread_tree","starberry","moonpumpkin"]},
 {"id":"meals","name":"熟食料理","caption":"厨房出品","icon":"pumpkin_soup","keys":["pumpkin_mantou","carrot_noodles","garden_chow_mein","tomato_pasta","corn_pancake","veggie_buns","honey_pancake","strawberry_tart","moon_pie","noodle_flake_soup","griddle_corn_cake","duck_yolk_pastry","honey_pumpkin_cakes","forest_tea_cake","strawberry_bun","pumpkin_soup","strawberry_milk","corn_chowder","egg_custard","honey_milk","truffle_omelet","star_milk","bread_pudding","pan_fish","fish_soup","golden_fish_strips","corn_steamed_fish","pork_stew","honey_roast_pork","cabbage_roll","tomato_egg_pork","corn_chicken_soup","chicken_salad","fried_chicken","pumpkin_chicken","beef_stew","claypot_beef","pepper_steak","duck_stew","peking_duck","rabbit_pot","truffle_rabbit","hodgepodge","veg_soup","chicken_pie","tomato_eggs","baked_pumpkin","veggie_salad","wheat_bread","mill_bread","rabbit_pie","roast_beef","steamed_fish","crispy_fish","garden_stir_fry","mortar_jam"]},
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
