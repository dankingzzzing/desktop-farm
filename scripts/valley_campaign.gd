extends RefCounted

const CHAPTERS=[
 {"title":"一封迟来的信","story":"把一篮蔬菜交给邻居，她会带来外婆留下的灌渠图和一车建材。","choices":[{"carrot":4,"wheat":3},{"cabbage":3,"tomato":3}],"stars":1,"coins":120,"xp":25,"wood":6,"stone":4,"perk":"水渠图纸 · 菜田可扩到十二畦，建成后可以开闸浇水"},
 {"title":"把炊烟请回来","story":"送一份热菜和一罐蜂蜜。石匠回来帮忙，溪谷的风车就能重新磨面。","choices":[{"egg_custard":1,"honey":1},{"tomato_pasta":1,"honey":1},{"pumpkin_soup":1,"honey":1},{"noodle_flake_soup":1,"honey":1}],"stars":1,"coins":170,"xp":35,"wood":5,"stone":5,"perk":"风车图纸 · 建成后可以磨面粉，并缩短烹饪收尾"},
 {"title":"溪谷的第一面旗","story":"春天的丰收祭有一个空席位。带一篮三星作物与两罐蜂蜜，手账就会为你留出一页参赛席位。","choices":[{"pumpkin":2,"honey":2},{"strawberry":3,"honey":2},{"corn":3,"honey":2}],"stars":3,"coins":230,"xp":45,"perk":"开启丰收祭 · 用料理和三位邻居争取每日名次"}
]
const FAVORITES=["egg_custard","pumpkin_soup","tomato_pasta","corn_pancake","honey_milk","pan_fish","pumpkin_mantou"]
const RIVALS=["榛果面包房","石桥小馆","溪湾花厨"]
const FESTIVAL_COINS=[190,110,65,22]
const FESTIVAL_XP=[34,26,18,10]
const FIRST_GOLD_BONUS:=230
const STAR_SCORE:=18
const THEME_BONUS:=12
const SPECIAL_BONUS:=9
var farm: Node

func setup(owner: Node) -> void:
 farm=owner
 var saved=owner.progress_data.get("valley_story",{})
 if not saved is Dictionary:saved={}
 for key in ["chapter","festival_day","best_rank"]:
  if not (saved.get(key) is int or saved.get(key) is float):
   saved[key]={"chapter":0,"festival_day":-1,"best_rank":4}[key]
 if int(saved["chapter"])<0 or int(saved["chapter"])>CHAPTERS.size():saved["chapter"]=0
 if int(saved["best_rank"])<1 or int(saved["best_rank"])>4:saved["best_rank"]=4
 if not saved.get("last",{}) is Dictionary:saved["last"]={}
 owner.progress_data["valley_story"]=saved

func state() -> Dictionary:
 return farm.progress_data["valley_story"]

func chapter() -> int:
 return int(state()["chapter"])

func irrigation() -> float:
 var legacy: int=farm.construction.operations.state()["legacy_restoration"]
 return 1.25 if legacy>=1 or chapter()>=1 and farm.construction.level("fields")>=2 else (1.20 if farm.construction.level("fields")>=2 else 1.0)

func cook_time() -> float:
 var legacy: int=farm.construction.operations.state()["legacy_restoration"]
 return .80 if legacy>=2 or chapter()>=2 and farm.construction.built("mill") else 1.0

func minimum(key: String,index: int) -> int:
 return 1 if key=="honey" else int(CHAPTERS[index]["stars"])

func can_finish(index: int,route: int) -> bool:
 if farm.paused or index!=chapter() or index<0 or index>=CHAPTERS.size():return false
 var routes: Array=CHAPTERS[index]["choices"]
 if route<0 or route>=routes.size():return false
 for key in routes[route]:
  if farm.lots.eligible(key,minimum(key,index))<int(routes[route][key]):return false
 return true

func finish(index: int,route: int) -> bool:
 if not can_finish(index,route):return false
 var spec: Dictionary=CHAPTERS[index]
 var cargo: Dictionary=spec["choices"][route]
 var counts: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 var progress: Dictionary=farm.progress_data.duplicate(true)
 var coins: int=farm.coins
 var seeds: int=farm.seeds
 for key in cargo:farm.lots.take(key,int(cargo[key]),minimum(key,index))
 state()["chapter"]=index+1
 farm.coins+=int(spec["coins"])
 farm.construction.operations.grant_materials(int(spec.get("wood",0)),int(spec.get("stone",0)))
 var level_notice: String=farm.journey.award(int(spec["xp"]),false)
 if not farm.save_game():
  farm.inventory=counts
  farm.inventory_lots=lots
  farm.progress_data=progress
  farm.coins=coins
  farm.seeds=seeds
  farm.message.emit("篮子仍在仓库，保存后可以重新交付。")
  return false
 farm.changed.emit()
 if not level_notice.is_empty():farm.message.emit(level_notice)
 farm.message.emit("溪谷复兴 · "+String(spec["perk"]))
 return true

func favorite() -> String:
 return FAVORITES[posmod(farm.day+farm.market_seed,FAVORITES.size())]

func rival_scores() -> Array[int]:
 var variation:=posmod(farm.day*13+farm.market_seed,11)
 return [46+variation,61+variation,82+variation]

func rank_for(score: int) -> int:
 var rank:=1
 for rival_score in rival_scores():
  if rival_score>=score:rank+=1
 return rank

func preview(key: String) -> Dictionary:
 if not farm.kitchen.RECIPES.has(key):return {}
 var rows: Array=farm.lots.preview(key,1,1,"",true)
 if rows.is_empty():return {}
 var row: Dictionary=rows[0]
 var themed:=key==favorite()
 var star_points:=STAR_SCORE*int(row["stars"])
 var theme_points:=THEME_BONUS if themed else 0
 var special_points:=SPECIAL_BONUS if row["variant"]!="plain" else 0
 var score:=star_points+theme_points+special_points
 var rank:=rank_for(score)
 var crown:=FIRST_GOLD_BONUS if rank==1 and int(state()["best_rank"])>1 else 0
 return {"key":key,"score":score,"rank":rank,"stars":row["stars"],"themed":themed,
  "star_points":star_points,"theme_points":theme_points,"special_points":special_points,
  "coins":FESTIVAL_COINS[rank-1]+crown,"first_crown":crown,"xp":FESTIVAL_XP[rank-1]}

func can_enter() -> bool:
 return not farm.paused and chapter()==CHAPTERS.size() and int(state()["festival_day"])!=farm.day

func enter(key: String) -> bool:
 if not can_enter():return false
 var result:=preview(key)
 if result.is_empty():return false
 var before_stock: Dictionary=farm.inventory.duplicate(true)
 var before_lots: Dictionary=farm.inventory_lots.duplicate(true)
 var before_progress: Dictionary=farm.progress_data.duplicate(true)
 var before_coins: int=farm.coins
 var before_seeds: int=farm.seeds
 if farm.lots.take(key,1,1,"",true).is_empty():return false
 var rank:=int(result["rank"])
 state()["festival_day"]=farm.day
 state()["best_rank"]=mini(int(state()["best_rank"]),rank)
 result["day"]=farm.day
 state()["last"]=result
 farm.coins+=int(result.coins)
 var level_notice: String=farm.journey.award(int(result.xp),false)
 if not farm.save_game():
  farm.inventory=before_stock
  farm.inventory_lots=before_lots
  farm.progress_data=before_progress
  farm.coins=before_coins
  farm.seeds=before_seeds
  farm.message.emit("本次参赛未保存，料理仍在仓库，今日仍可参赛。")
  return false
 farm.changed.emit()
 if not level_notice.is_empty():farm.message.emit(level_notice)
 farm.message.emit("丰收祭 · 第 %d 名 · 奖金 %d 金币"%[rank,result.coins])
 return true

