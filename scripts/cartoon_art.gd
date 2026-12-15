extends RefCounted

static var _cache: Dictionary={}
static var _regions: Dictionary={}
const Food := preload("res://scripts/food_illustration.gd")
const CRAYON:=["cow","sheep","pig","rabbit","chicken","chick","duck","duckling","cat","dog","alpaca","goata","turtle","chicken_meat","duck_meat","berries"]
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
static func texture(key: String) -> Texture2D:
 var aliases={"app":"naiwa_story_icon","shop":"warehouse","basket":"warehouse","hay":"wheat","animal_milk_goat":"animal_goata","goat_milk":"milk","ember_pepper":"tomato","dew_mint":"leaf","wind_bell":"fantasy_seed","mill_bread":"wheat_bread"}
 key=aliases.get(key,key)
 if _cache.has(key):return _cache[key]
 if key in ["milk_tea_tree","bread_tree","starberry","moonpumpkin","beef","fantasy_seed"]:
  _cache[key]=_tile("res://assets/ui/crayon/fantasy_goods.png",["milk_tea_tree","bread_tree","starberry","moonpumpkin","beef","fantasy_seed"].find(key));return _cache[key]
 if key in ["beef_stew","star_milk","moon_pie","bread_pudding"]:return texture({"beef_stew":"pork_stew","star_milk":"strawberry_milk","moon_pie":"strawberry_tart","bread_pudding":"egg_custard"}[key])
 if key=="hodgepodge":_cache[key]=Food.failed_dish();return _cache[key]
 if key=="flour":_cache[key]=Food.flour_sack();return _cache[key]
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
   tile_texture.region=Rect2(Vector2(index%4,int(index/4.0))*tile,tile);tile_texture.filter_clip=true;_cache[key]=tile_texture;return tile_texture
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
