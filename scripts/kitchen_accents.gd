extends RefCounted

# A finishing ingredient is an extra real unit, not a replacement for the base.
# Labels refer to taste or texture only; pantry quantities, shipping and the
# stored product remain the same as for a complete, named recipe.
const NOTES := {
 "veg_soup":{"corn":"甜玉米","milk":"奶香"},
 "pumpkin_soup":{"corn":"金粒","honey":"蜜香"},
 "veggie_salad":{"carrot":"甜脆","egg":"蛋香"},
 "tomato_eggs":{"corn":"甜玉米","truffle":"松露"},
 "corn_chowder":{"pumpkin":"南瓜","carrot":"甜根"},
 "pan_fish":{"corn":"金粒","tomato":"番茄"},
 "baked_pumpkin":{"milk":"奶香","starberry":"星莓"},
 "mortar_jam":{"starberry":"双莓","moonpumpkin":"月牙"},
}

static func note(key: String,accent: String) -> String:
 return str(NOTES.get(key,{}).get(accent,""))

static func extra(key: String,base: Dictionary,items: Dictionary) -> String:
 if not NOTES.has(key) or items.size()!=base.size()+1:return ""
 for id in base:
  if items.get(id)!=base[id]:return ""
 for id in NOTES[key]:
  if not base.has(id) and items.get(id)==1:return id
 return ""
