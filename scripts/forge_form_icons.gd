extends RefCounted
## Generated image cells correspond to the same approved meshes as live previews.
const Rules := preload("res://scripts/forge_progress.gd")
const Craft := preload("res://scripts/craft_icons.gd")
const PIXELS := preload("res://assets/ui/official_weapon_forms.res")
const CELL := 176
const COLUMNS := 9
static var _sheet:ImageTexture
static var _cells:Dictionary={}

static func texture(record:Dictionary)->Texture2D:
 var id:=str(record.get("id",record.get("family","")))
 if not record.has("hits") or not Rules.is_formal_series(id):return Craft.weapon(id)
 var level:int=Farm.smithy.visual_milestone({"id":id,"hits":int(record.hits)})
 if not id in Rules.INDEPENDENT and level<9:id="iron"
 var key:=id+":"+str(level)
 var index:=int(INDEX.get(key,-1))
 if index<0:return Craft.weapon(id)
 if _cells.has(key):return _cells[key]
 if _sheet==null:_sheet=ImageTexture.create_from_image(PIXELS)
 var view:=AtlasTexture.new()
 view.atlas=_sheet
 view.region=Rect2((index%COLUMNS)*CELL,floori(float(index)/COLUMNS)*CELL,CELL,CELL)
 view.filter_clip=true
 _cells[key]=view
 return view
const INDEX := {"carrot_rapier:12": 4,"carrot_rapier:15": 5,"carrot_rapier:18": 6,"carrot_rapier:21": 7,"carrot_rapier:24": 8,"carrot_rapier:27": 9,"carrot_rapier:30": 10,"carrot_rapier:9": 3,"egg_blade:12": 36,"egg_blade:15": 37,"egg_blade:18": 38,"egg_blade:21": 39,"egg_blade:24": 40,"egg_blade:27": 41,"egg_blade:30": 42,"egg_blade:9": 35,"ember_pepper_blade:12": 12,"ember_pepper_blade:15": 13,"ember_pepper_blade:18": 14,"ember_pepper_blade:21": 15,"ember_pepper_blade:24": 16,"ember_pepper_blade:27": 17,"ember_pepper_blade:30": 18,"ember_pepper_blade:9": 11,"iron:0": 0,"iron:3": 1,"iron:6": 2,"milk_blade:12": 52,"milk_blade:15": 53,"milk_blade:18": 54,"milk_blade:21": 55,"milk_blade:24": 56,"milk_blade:27": 57,"milk_blade:30": 58,"milk_blade:9": 51,"milk_tea_blade:12": 28,"milk_tea_blade:15": 29,"milk_tea_blade:18": 30,"milk_tea_blade:21": 31,"milk_tea_blade:24": 32,"milk_tea_blade:27": 33,"milk_tea_blade:30": 34,"milk_tea_blade:9": 27,"pumpkin_blade:12": 20,"pumpkin_blade:15": 21,"pumpkin_blade:18": 22,"pumpkin_blade:21": 23,"pumpkin_blade:24": 24,"pumpkin_blade:27": 25,"pumpkin_blade:30": 26,"pumpkin_blade:9": 19,"streamfish_blade:0": 70,"streamfish_blade:12": 74,"streamfish_blade:15": 75,"streamfish_blade:18": 76,"streamfish_blade:21": 77,"streamfish_blade:24": 78,"streamfish_blade:27": 79,"streamfish_blade:3": 71,"streamfish_blade:30": 80,"streamfish_blade:6": 72,"streamfish_blade:9": 73,"wool_blade:12": 44,"wool_blade:15": 45,"wool_blade:18": 46,"wool_blade:21": 47,"wool_blade:24": 48,"wool_blade:27": 49,"wool_blade:30": 50,"wool_blade:9": 43,"world_tree_blade:0": 59,"world_tree_blade:12": 63,"world_tree_blade:15": 64,"world_tree_blade:18": 65,"world_tree_blade:21": 66,"world_tree_blade:24": 67,"world_tree_blade:27": 68,"world_tree_blade:3": 60,"world_tree_blade:30": 69,"world_tree_blade:6": 61,"world_tree_blade:9": 62}
