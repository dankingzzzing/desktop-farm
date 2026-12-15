extends "res://scripts/news_comic.gd"

# The paper's sparrow visits the live farm. It borrows the print plate and its
# ink, never the paper's draw, economic effects or unread/claimed flags.
const Art=preload("res://scripts/cartoon_art.gd")
const FACE=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
const PERIOD:=145.
const READ_TIME:=6.8
const PREF:="mute_meadow_comics"
var _hud: CanvasLayer
var _game: Node
var _last:=0.
var _due:=0.
var _waiting:=false
var _recent: Dictionary={}
var _echo: Dictionary={}
var _reply: Dictionary={}
var _expires:=0.
var _age:=0.
var story: Dictionary={}

func setup(hud: CanvasLayer) -> void:
 _hud=hud
 _game=hud.get_parent()
 name="MeadowDispatch"
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 offset_left=-418
 offset_right=-26
 # Below the 94..134 fishing goal; above the tool strip (starts at 251).
 offset_top=143
 offset_bottom=241
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 z_index=36
 hide()
 if _game.get("_world_ready")==null:
  set_process(false)
  return
 _reset()
 Farm.harvested.connect(_harvest)
 Farm.farm_action.connect(_water)

func enabled() -> bool:
 return Farm.progress_data.get(PREF,false)!=true

func toggle() -> void:
 if enabled():Farm.progress_data[PREF]=true
 else:Farm.progress_data.erase(PREF)
 _reset()
 _hud._refresh_settings()

func _reset() -> void:
 hide()
 _last=Farm.active_seconds
 _due=_after(_last+20.)
 _waiting=false
 _echo={}
 _reply={}
 story={}
 _recent.clear()

# An independent, time-addressed draw: a reload or a jump over several slots
# never replays old misses. The first visit is possible on day one.
func _rng(slot: int) -> RandomNumberGenerator:
 var rng:=RandomNumberGenerator.new()
 rng.seed=Farm.market_seed+slot*37213+6079
 return rng

func _after(now: float) -> float:
 var slot:=floori(now/PERIOD)
 var at:=slot*PERIOD+_rng(slot).randf_range(32.,62.)
 if at<=now:at=(slot+1)*PERIOD+_rng(slot+1).randf_range(32.,62.)
 return at

func _blocked() -> bool:
 if not _game.get("_world_ready") or not _hud.dashboard.is_visible_in_tree() or Farm.paused or _game.desktop_mode:return true
 if DisplayServer.get_name()!="headless" and not get_window().has_focus():return true
 if _hud.modal_open() or _hud.field_walk_active or _hud.management_scroll.visible or _hud.view_strip.visible or _hud.detail.visible or _hud.toast.visible:return true
 if (_game.intro and _game.intro.active) or _game.moon_expedition.active or _game.forge_station.active:return true
 if _game.building_editor.active or _game.decorating.active or _game.fishing.stage!=_game.fishing.Stage.IDLE:return true
 if (_hud.kitchen_ui.steps and _hud.kitchen_ui.steps.visible) or _game.recipe_discovery.is_visible_in_tree():return true
 var field: Node=_game.field_control
 if field.resource_work.active() or is_instance_valid(field.held) or field.riding.busy() or _game.world.lake_harbor.field==field:return true
 return field.prompt.visible and field.prompt.get_global_rect().intersects(get_global_rect())

func _note(kind: String,icon: String,title: String,caption: String,tint: String,reply: String="",index: int=-1,product: String="") -> Dictionary:
 return {"kind":kind,"icon":icon,"title":title,"caption":caption,"tint":Color(tint),"reply":reply,"id":index,"product":product}

func _candidates() -> Array[Dictionary]:
 var pool: Array[Dictionary]=[]
 var driest:=-1
 var moisture:=35.
 for i in Farm.plots.size():
  var plot: Dictionary=Farm.plots[i]
  var key:=str(plot.crop)
  if key.is_empty() or not Farm.construction.plot_open(i):continue
  var food:=str(Farm.PRODUCTS[key].name)
  if float(plot.progress)>=1.:
   pool.append(_note("plot",key,"菜篮子，接一下！",food+"熟了，趁现在去收吧。","d9e7bb","沙沙，翻到收成这一页。",i,key))
  elif plot.get("pests",false):
   pool.append(_note("pests",key,"谁咬了一个小月牙？",food+"叶间藏着虫，去看看吧。","ffe0ad"))
  elif plot.get("weeds",false):
   pool.append(_note("weeds",key,"多了一位绿邻居",food+"旁边长出了杂草。","d8e9cf"))
  if float(plot.progress)<1. and float(plot.get("moisture",100.))<moisture and Farm.weather!="rain":
   moisture=float(plot.moisture)
   driest=i
 if driest>=0:
  var crop:=str(Farm.plots[driest].crop)
  pool.append(_note("water","water","一畦菜举起了小杯子","%s这畦有点干，浇点水吧。"%Farm.PRODUCTS[crop].name,"cee4df","咕嘟，喝饱了！",driest,crop))
 for a in Farm.animals:
  if a.type in ["pig","rabbit","cat","dog"] or Farm.is_baby(a) or int(a.ready)<=0:continue
  var key:=str(Farm.CATALOG[a.type].product)
  pool.append(_note("animal","animal_"+str(a.type),"咚咚，谁在敲篮子？",str(Farm.PRODUCTS[key].name)+"备好啦，点「收获」就好。","ffe3ba","这份心意，收到了！",int(a.id),key))
 for key in ["0","1"]:
  var n:=int(Farm.apiary_data.get(key,{}).get("ready",0))
  if n>0:pool.append(_note("apiary","honey","嗡，封罐啦！","%d 号蜂箱有 %d 罐蜜可采。"%[int(key)+1,n],"ffdf9e","一小罐里，装了多少朵花？",int(key),"honey"))
 if Farm.yard.nursery.phase()==3:
  pool.append(_note("flowers","leaf","花房来了一阵香","花开了，按 G 到花房收花。","f0dbdc"))
 if Farm.weather=="rain":
  pool.append(_note("rain","rain","滴答，报纸折成小伞","雨天，蜂箱采蜜会慢些。" if Farm.minute>=360. and Farm.minute<1200. else "夜雨落在蜂箱上，蜂群歇了。","cce3ea"))
 elif Farm.is_night():
  pool.append(_note("night","moon","轻一点，月亮在听","蜂群歇了，清晨六点再采蜜。","dcdcf0"))
 # Only report a current, printed raw-good bid on something the player owns.
 # No calls to price()/sync() and no inferred price direction from a headline.
 var days: Array=Farm.market_data.get("days",[])
 if not days.is_empty() and int(days.back().day)==Farm.day:
  var today: Dictionary=days.back()
  for key in today.get("event",{}).get("effects",{}):
   if not Farm.PRODUCTS.has(key) or Farm.kitchen.RECIPES.has(key) or int(Farm.inventory.get(key,0))<1:continue
   var bid:=int(today.get("prices",{}).get(key,0))
   if bid>0:
    pool.append(_note("market",key,"报社捎来一张报价单","%s今日收购价：%d 金币。"%[Farm.PRODUCTS[key].name,bid],"f5dabf"))
 return pool

func _choose(at: float) -> Dictionary:
 # Draw a subject first: a field of 36 carrots shouldn't crowd out the bees.
 var topics: Dictionary={}
 for entry in _candidates():
  if at<float(_recent.get(entry.kind,0.)):continue
  if not topics.has(entry.kind):topics[entry.kind]=[]
  topics[entry.kind].append(entry)
 if topics.is_empty():return {}
 var rng:=_rng(floori(at/PERIOD)+11003)
 var keys:=topics.keys()
 var choices: Array=topics[keys[rng.randi_range(0,keys.size()-1)]]
 return choices[rng.randi_range(0,choices.size()-1)]

func _water(kind: String,index: int) -> void:
 if kind!="water" or _echo.get("kind")!="water" or index!=_echo.id or not enabled() or Farm.active_seconds>_expires:return
 var plot: Dictionary=Farm.plots[index]
 if plot.crop!=_echo.product or not plot.watered:return
 _answered("water","%s这畦已经浇好啦。"%Farm.PRODUCTS[plot.crop].name)

func _harvest(item: Dictionary) -> void:
 if _echo.is_empty() or Farm.active_seconds>_expires or not enabled():return
 if item.get("product")!=_echo.product:return
 # A nest clears *every* ready bird of one species, without individual IDs.
 if item.get("source")=="nest":
  var bird: Dictionary=Farm.get_animal(_echo.id)
  if _echo.kind!="animal" or _echo.product not in ["egg","duck_egg"] or bird.get("type","")!=item.get("type"):return
 elif item.get("source")!=_echo.kind or item.get("id")!=_echo.id:return
 var n:=int(item.get("amount",0))
 if n<1:return
 _answered(_echo.product,"%s × %d 已收下。"%[Farm.PRODUCTS[_echo.product].name,n])

func _answered(icon: String,caption: String) -> void:
 _reply=_note("reply",icon,_echo.reply,caption,"f6dfaa")
 _echo={}
 _expires=Farm.active_seconds+24.
 hide()

func _show_card(entry: Dictionary) -> void:
 _age=0.
 story=entry
 sequel=entry.kind=="reply"
 # A long menu can defer today's strip right up to the next draw. Leave
 # room for an answer and its full reading time rather than playing both.
 if _due<Farm.active_seconds+105.:_due=_after(Farm.active_seconds+105.)
 if not sequel:
  _recent[entry.kind]=Farm.active_seconds+PERIOD*3.5
  _echo=entry if not entry.reply.is_empty() else {}
  _expires=Farm.active_seconds+70.
 modulate.a=0.
 show()
 queue_redraw()

func _process(delta: float) -> void:
 var now: float=Farm.active_seconds
 if now<_last or now-_last>45.:
  _reset()
  return
 _last=now
 if now>=_due:
  _due=_after(now)
  _waiting=true
 if now>_expires and (not _echo.is_empty() or not _reply.is_empty()):
  _echo={}
  _reply={}
 if not _waiting and _reply.is_empty() and not visible:return
 if not enabled():
  _reset()
  return
 if _blocked():
  if visible:hide()
  return
 if not _reply.is_empty():
  _show_card(_reply)
  _reply={}
 elif _waiting and not visible:
  _waiting=false
  var entry:=_choose(now)
  if not entry.is_empty():_show_card(entry)
 if not visible:return
 _age+=delta
 modulate.a=clampf(minf(_age/.28,(READ_TIME-_age)/.42),0.,1.)
 if _age>=READ_TIME:hide()

func _caption(value: String,at: Vector2,points: int,ink: Color) -> void:
 while points>12 and FACE.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>213:points-=1
 draw_string(FACE,at,value,HORIZONTAL_ALIGNMENT_LEFT,213,points,ink)

func _draw() -> void:
 if story.is_empty():return
 # Uneven ink, half-tone on the outside. The second panel opens towards the
 # reader; our paper runner winks only when a real harvest answers the call.
 draw_set_transform(Vector2(2,3))
 var frame:=PackedVector2Array([Vector2(1,3),Vector2(383,0),Vector2(387,91),Vector2(3,93)])
 draw_colored_polygon(frame,Color("43332d55"))
 draw_set_transform(Vector2.ZERO)
 _plate(frame,story.tint,2.2)
 for x in 9:
  for y in 9:draw_circle(Vector2(307+x*9+4*(y%2),9+y*9),1.4,Color("a370474f"),true,-1.,true)
 draw_set_transform(Vector2(3,3))
 _bird()
 draw_set_transform(Vector2.ZERO)
 _plate([Vector2(92,13),Vector2(319,10),Vector2(323,80),Vector2(91,82),Vector2(92,54),Vector2(78,41),Vector2(93,42)],PAPER,1.7)
 _caption(story.title,Vector2(100,39),19,RUST)
 _caption(story.caption,Vector2(100,66),16,INK)
 var art:=Art.texture(story.icon)
 draw_texture_rect(art,Art.aspect_fit(art,Rect2(324,21,58,58)),false)
 _stroke([Vector2(333,19),Vector2(330,13)])
 _stroke([Vector2(341,17),Vector2(340,9)])
