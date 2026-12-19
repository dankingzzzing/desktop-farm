extends RefCounted
## Production crop library. Geometry and presentation cache never affect Farm.
const Craft=preload("res://scripts/mesh_craft.gd")
const Emerging=preload("res://scripts/crop_emergence_art.gd")
const Classic=preload("res://scripts/crop_classic_art.gd")
const Stalk=preload("res://scripts/crop_stalk_art.gd")
const Fantasy=preload("res://scripts/crop_fantasy_art.gd")
const Elemental=preload("res://scripts/crop_elemental_art.gd")
const GIANTS=["corn","tomato","pumpkin","moonpumpkin","strawberry"]
static var _cache: Dictionary={}

static func supports(key:String) -> bool:
 return Emerging.FORMS.has(key)

static func shape_stage(progress:float) -> int:
 return 0 if progress<.25 else (1 if progress<.50 else (2 if progress<.75 else 3))

static func parts(key:String,detailed:bool=true,giant:bool=false,stage:int=3) -> Array:
 if not supports(key):return []
 var form:=clampi(stage,0,3)
 # All immature shapes are shared regardless of unrevealed/stored giant state.
 giant=giant and form==3 and key in GIANTS
 var cache_key:="%s/%s/%s/%d"%[key,detailed,giant,form]
 if _cache.has(cache_key):return _cache[cache_key]
 var result:Array
 if form==0:
  result=Emerging.build(key,detailed)
 else:
  match key:
   "carrot","cabbage","pumpkin","wheat","strawberry":
    result=Classic.build(key,detailed,giant,form)
   "corn","tomato":
    var c=Craft.new()
    if key=="corn":Stalk.corn(c,detailed,giant,form)
    else:Stalk.tomato(c,detailed,giant,form)
    result=c.surfaces()
   "milk_tea_tree","bread_tree","starberry","moonpumpkin":
    result=Fantasy.build(key,detailed,giant,form)
   "ember_pepper","dew_mint","wind_bell":
    result=Elemental.build(key,detailed,giant,form)
 _cache[cache_key]=result
 return result
