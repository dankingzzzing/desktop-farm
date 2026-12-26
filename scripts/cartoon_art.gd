extends RefCounted

static var _cache: Dictionary={}
static var _regions: Dictionary={}
const RecipeIcons42 := preload("res://scripts/recipe_icons_42.gd")
const Food := preload("res://scripts/food_illustration.gd")
const CRAYON:=["cow","sheep","pig","rabbit","chicken","chick","duck","duckling","cat","dog","alpaca","goata","turtle","chicken_meat","duck_meat","berries"]
# This 1254px page does not follow a strict tile grid. Keep the dog and goat
# ears out of the alpaca portrait and the sheep out of the pig and chick tiles.
const ANIMAL_CUTS:={
 "cow":Rect2(0,0,311,313), "sheep":Rect2(322,0,321,337),
 "pig":Rect2(645,0,298,330), "rabbit":Rect2(946,0,308,338),
 "chicken":Rect2(0,338,314,295), "chick":Rect2(314,340,311,287),
 "duck":Rect2(627,336,313,281), "duckling":Rect2(941,339,313,283),
 "cat":Rect2(0,635,305,310), "dog":Rect2(306,634,345,314),
 "alpaca":Rect2(655,616,270,331), "goata":Rect2(926,622,328,308)
}
const GOODS:=["carrot","pumpkin","corn","wheat","cabbage","tomato","strawberry","milk","egg","duck_egg","wool","pork","chicken_meat","duck_meat","rabbit_meat","fish","treasure","truffle","heart","coin"]
const MEALS:=["veg_soup","pumpkin_soup","strawberry_milk","corn_pancake","pan_fish","pork_stew","chicken_pie","duck_stew","rabbit_pot"]
const EXTRA_MEALS=["tomato_eggs","baked_pumpkin","veggie_salad","corn_chowder","egg_custard","wheat_bread","strawberry_tart","honey_milk","honey_pancake","honey_roast_pork","cabbage_roll","fish_soup","tomato_pasta","truffle_omelet","rabbit_pie","honey"]
static func _tile(path: String,index: int) -> AtlasTexture:
 var sheet: Texture2D=load(path);var result=AtlasTexture.new();result.atlas=sheet
 if _regions.is_empty():_regions=JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/crayon/atlas_regions.json"))
 var box: Array=_regions[path.get_file()][index]
 result.region=Rect2(box[0],box[1],box[2],box[3]);result.filter_clip=true;return result
static func prewarm() -> void:
 for key in GOODS+MEALS+EXTRA_MEALS+["hodgepodge"]:texture(key)
static func news_illustration(index: int) -> Texture2D:
 if index>=12:return _tile("res://assets/ui/newspaper/town_characters.png",clampi(index-12,0,7))
 return _tile("res://assets/ui/newspaper/cozy_ink_atlas.png",index)
static func news_index(story: Dictionary) -> int:
 var title: String=story.get("title","")
 if "灰太狼" in title:return 17
 if "蜂蜜" in title or "蜜蜂" in title:return 18
 if "神兵" in title:return 14
 if "果宝" in title:return 15
 if "猪猪侠" in title:return 16
 if "熊大" in title or "熊二" in title:return 13
 if "慢羊羊" in title:return 12
 if "美羊羊" in title or "懒羊羊" in title:return 19
 return int(story.get("drawing",0))
# Distinguish these seeds from tomatoes and generic supply bags, even in a
# small picker. The local, fixed grain never consumes a farm random roll.
const BOTANICAL_PLATES:={
 "ember_pepper":"""
  <path fill="#e96632" stroke="#843a27" d="M9 84Q34 74 43 46C49 21 64 17 76 27S85 56 67 70Q43 91 9 84Z"/>
  <path fill="#bd382c" stroke="none" d="M15 84Q69 78 79 33Q90 51 66 70Q39 88 15 84"/>
  <path fill="#ffad42" stroke="none" d="M17 82Q49 61 48 46Q52 29 64 32Q56 35 57 48Q47 71 17 82"/>
  <path fill="#73a854" stroke="#435332" d="M52 28Q63 17 71 22Q74 10 89 7L92 13Q78 15 77 25Q86 27 85 42L76 34L71 41L66 30Z"/>
  <path fill="none" stroke="#ffe8a9" d="M53 46Q54 40 59 36M47 58L49 55M81 14L87 11"/>
  <path fill="none" stroke="#8b3723" stroke-width="1.4" d="M59 69L65 63M64 68L69 62M71 61L75 56"/>
 """,
 "dew_mint":"""
  <path stroke="#34573e" fill="#86bb72" d="M45 78Q26 75 17 59L21 58L12 50L16 48L8 36L20 37L18 33L31 38L31 34Q52 42 45 78Z"/>
  <path fill="#60b98b" d="M45 65Q33 40 50 23L52 27L57 16L60 20L71 8L74 23L78 19L77 32L82 31Q82 49 45 65Z"/>
  <path fill="#44a08a" d="M45 77Q57 55 70 56L70 60L79 55L78 59L93 58L84 70L89 70L80 77L84 79Q61 91 45 77Z"/>
  <path stroke="#315e49" stroke-width="2.3" fill="none" d="M32 93Q43 83 48 58L68 21M45 74L20 45M45 77L80 64M53 49L50 37M53 49L69 42M59 37L69 32M34 61L23 58M34 61L34 50M61 72L73 76"/>
  <path stroke="#286578" stroke-width="1.9" fill="#81d8e1" d="M69 41Q52 60 68 61Q83 60 69 41ZM26 18Q14 31 25 32Q36 31 26 18Z"/>
  <path fill="none" stroke="#f2ffed" stroke-width="3.2" d="M66 51L65 55M24 25L24 27"/>
 """,
 "wind_bell":"""
  <path fill="#8aaf54" d="M38 91Q33 66 10 61Q11 84 38 91ZM42 90Q54 63 81 66Q64 89 42 90Z"/>
  <path stroke="#486b46" stroke-width="3.7" d="M39 91C41 47 20 20 52 12Q71 7 74 28M35 57Q34 34 54 35M33 40Q18 35 18 31" fill="none"/>
  <path stroke="#556b3b" stroke-width="1.8" d="M22 70L35 87M47 86L68 72" fill="none"/>
  <path stroke="#604979" fill="#b899ec" d="M72 21C88 20 83 37 93 44L83 44L79 51L71 45L61 47Q67 41 64 33Q62 24 72 21Z"/>
  <path stroke="#604979" fill="#ccacf0" d="M21 24Q31 23 34 36L25 37L22 44L14 41L6 43Q12 25 21 24Z"/>
  <path stroke="#604979" fill="#926fd5" d="M48 37C64 33 59 51 70 57L61 59L56 66L47 61L36 64Q42 57 40 50Q38 40 48 37Z"/>
  <path fill="none" stroke="#e4d6ff" stroke-width="4" d="M70 28Q73 29 71 37M47 45L47 53M18 33L21 29"/>
  <path stroke="#9d5a39" stroke-width="1.7" fill="#f4c461" d="M78 51a3.6 3.6 0 1 1-1 1ZM55 66a3.6 3.6 0 1 1-1 1ZM21 44a3 3 0 1 1-1 1Z"/>
 """
}
static func _botanical_plate(key: String) -> Texture2D:
 var sheet:=Image.new()
 var svg: String='<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100" stroke="#495f3e" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round">'+BOTANICAL_PLATES[key]+'</svg>'
 if sheet.load_svg_from_string(svg,2.)!=OK:return texture({"ember_pepper":"tomato","dew_mint":"leaf","wind_bell":"fantasy_seed"}[key])
 var grain:=RandomNumberGenerator.new()
 grain.seed=key.hash()
 for y in sheet.get_height():
  for x in sheet.get_width():
   var ink:=sheet.get_pixel(x,y)
   if ink.a<.9:continue
   var tone:=grain.randf_range(-.16,.24)
   sheet.set_pixel(x,y,ink.lightened(tone) if tone>0. else ink.darkened(-tone))
 sheet.fix_alpha_edges()
 sheet.generate_mipmaps()
 return ImageTexture.create_from_image(sheet)
static func texture(key: String) -> Texture2D:
 if RecipeIcons42.has(key):return RecipeIcons42.texture(key)
 var aliases={"app":"naiwa_story_icon","shop":"warehouse","basket":"warehouse","hay":"wheat","animal_milk_goat":"animal_goata","goat_milk":"milk","mill_bread":"wheat_bread"}
 key=aliases.get(key,key)
 if _cache.has(key):return _cache[key]
 if key in BOTANICAL_PLATES:
  _cache[key]=_botanical_plate(key);return _cache[key]
 if key in ["milk_tea_tree","bread_tree","starberry","moonpumpkin","beef","fantasy_seed"]:
  _cache[key]=_tile("res://assets/ui/crayon/fantasy_goods.png",["milk_tea_tree","bread_tree","starberry","moonpumpkin","beef","fantasy_seed"].find(key));return _cache[key]
 if key in ["beef_stew","star_milk","moon_pie","bread_pudding"]:return texture({"beef_stew":"pork_stew","star_milk":"strawberry_milk","moon_pie":"strawberry_tart","bread_pudding":"egg_custard"}[key])
 if key=="hodgepodge":_cache[key]=Food.failed_dish();return _cache[key]
 if key=="flour":_cache[key]=load("res://assets/ui/crayon/kitchen_flour.png");return _cache[key]
 if key in Food.COOKWARE_DISHES:_cache[key]=Food.cookware_dish(key);return _cache[key]
 if key in EXTRA_MEALS:_cache[key]=_tile("res://assets/ui/crayon/kitchen_extension.png",EXTRA_MEALS.find(key));return _cache[key]
 if key in GOODS:
  _cache[key]=_tile("res://assets/ui/crayon/harvest_items.png",GOODS.find(key));return _cache[key]
 if key in MEALS:
  _cache[key]=_tile("res://assets/ui/crayon/kitchen_meals.png",MEALS.find(key));return _cache[key]
 var animal_key:=key.trim_prefix("animal_")
 if key.begins_with("animal_") or key in ["chicken_meat","duck_meat"]:
  if CRAYON.has(animal_key):
   if _cache.has(key):return _cache[key]
   var sheet: Texture2D=load("res://assets/ui/crayon/animal_atlas.png")
   var tile_texture:=AtlasTexture.new();tile_texture.atlas=sheet;var tile:=Vector2(sheet.get_size())/4.;var index:=CRAYON.find(animal_key)
   tile_texture.region=Rect2(Vector2(index%4,int(index/4.0))*tile,tile)
   if sheet.get_size()==Vector2(1254,1254) and ANIMAL_CUTS.has(animal_key):tile_texture.region=ANIMAL_CUTS[animal_key]
   tile_texture.filter_clip=true;_cache[key]=tile_texture;return tile_texture
 if _cache.has(key):return _cache[key]
 var path: String="res://assets/ui/cartoon/%s.png"%key
 if not ResourceLoader.exists(path):
  path="res://assets/ui/%s.svg"%key
  if not ResourceLoader.exists(path):path="res://assets/ui/basket.svg"
 var result: Texture2D=load(path);_cache[key]=result;return result

static func aspect_fit(art: Texture2D,slot: Rect2) -> Rect2:
 var image_size:=Vector2(art.get_size())
 if image_size.x<=0. or image_size.y<=0.:return slot
 var fit:=image_size*minf(slot.size.x/image_size.x,slot.size.y/image_size.y)
 return Rect2(slot.get_center()-fit*.5,fit)

static func picture(parent: Node,key: String,extent: Vector2) -> TextureRect:
 var art:=TextureRect.new();art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;art.texture=texture(key)
 art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 art.custom_minimum_size=extent;art.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent.add_child(art);return art
