extends HBoxContainer

# One pressed page for each behaviour actually seen. No progress counter,
# automatic spotting or resource rewards: the player chooses when to draw.
const SAVE_KEY:="valley_sketches"
const Plate=preload("res://scripts/field_sketch_art.gd")
const Sights=preload("res://scripts/field_sketch_sights.gd")
const SPECIES:={"deer_forest":"林鹿","goata":"野山羊","horse":"林间马","turtle":"溪龟"}
const VERSES:={
 "deer_forest":{
  "pass":["林间一瞥","我才画好半边耳朵，就忍不住抬头再看一眼。"],
  "graze":["草尖上的一餐","铅笔顺着鹿背往下走，最后一笔，停在草尖。"],
  "drink":["两只鹿","一只在岸上，一只在我画的水里。它们碰了碰鼻尖。"],
  "rest":["一弯小山","把四条细腿藏好，鹿就成了一座小山。"]},
 "goata":{
  "pass":["岩坡的住客","先画弯角，再画脚下那点儿站得稳的地方。"],
  "graze":["一口青绿","我把最绿的那几笔留给了它嘴边的草。"],
  "drink":["溪边停步","小角朝水面一点。画到这里，我才想起自己也有点渴。"],
  "rest":["留白","山羊歇下了。旁边的空地，就留给风好了。"]},
 "horse":{
  "pass":["没带缰绳","今天不赶路。站在这儿看马，也挺好。"],
  "graze":["低低的鬃毛","鬃毛垂进草丛，差一点就把两种线条画在了一起。"],
  "drink":["长长一口","这一页要横过来，才装得下伸向溪水的长脖子。"],
  "rest":["歇脚","我把马蹄画得很轻，像是这样就不会吵醒它。"]},
 "turtle":{
  "pass":["慢慢游","背甲下面有一双小桨，划过水面，不急着去哪儿。"],
  "bask":["石头上还有石头","多看了一会儿，上面那块竟然有脚。"],
  "shoreward":["朝岸边去","我猜它挑好了岸边的石头，先给它空出一块。"],
  "return":["回水里去","它朝池心走。我顺着它的方向，多画了几圈水纹。"]}
}
const HABIT:={"pass":"随笔","graze":"吃草","drink":"饮水","rest":"小憩","bask":"晒背","shoreward":"上岸","return":"回水"}
const HINTS:={
 "empty":"晴天在池塘边多站一会儿。岸边的石头，有时候会自己爬上来。",
 "turtle":"晴天留意池边的石头；雨落下来，溪龟就往水里走。",
 "woods":"林子里的鹿、马和山羊会去溪边喝水，雨天和夜里更容易碰见它们休息。"
}

var _hud: CanvasLayer
var _sheets: VBoxContainer
var _picture: Control
var _heading: Label
var _caption: Label
var _stamp: Label
var _hint: Label
var _scroll: ScrollContainer

func build(hud: CanvasLayer) -> void:
 _hud=hud
 name="ValleySketchbook"
 size_flags_vertical=Control.SIZE_EXPAND_FILL
 add_theme_constant_override("separation",22)
 var spine:=VBoxContainer.new()
 spine.custom_minimum_size.x=292
 spine.add_theme_constant_override("separation",12)
 add_child(spine)
 hud.text(spine,"沿途拾页",22)
 _scroll=ScrollContainer.new()
 _scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 _scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 spine.add_child(_scroll)
 _sheets=VBoxContainer.new()
 _sheets.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _sheets.add_theme_constant_override("separation",8)
 _scroll.add_child(_sheets)
 _hint=hud.text(spine,"",16,Color("59654d"))
 _hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var paper: PanelContainer=hud.panel(self)
 paper.add_theme_stylebox_override("panel",hud.style(Color("fffbeb"),16,Color("daceb0")))
 paper.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var page:=VBoxContainer.new()
 page.add_theme_constant_override("separation",9)
 paper.add_child(page)
 _picture=Plate.new()
 _picture.custom_minimum_size.y=265
 _picture.size_flags_vertical=Control.SIZE_EXPAND_FILL
 page.add_child(_picture)
 _stamp=hud.text(page,"",16,Color("506a40"))
 _stamp.name="SketchStamp"
 _heading=hud.text(page,"",25)
 _heading.name="SketchHeading"
 _caption=hud.text(page,"",18)
 _caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _caption.custom_minimum_size.y=52
 hide()

func _valid(note: Variant) -> bool:
 if not note is Dictionary:return false
 if not note.get("rain") is bool:return false
 if note.has("scene"):
  if note.has("species") or note.has("habit") or not note.scene is String or not Sights.LEAVES.has(note.scene):return false
  if note.rain!=(note.scene=="boat"):return false
  if note.scene=="wings" and not note.get("blue") is bool:return false
 else:
  if not note.get("species") is String or not note.get("habit") is String:return false
  if not VERSES.get(note.species,{}).has(note.habit):return false
 for key in ["day","minute"]:
  if not (note.get(key) is int or note.get(key) is float):return false
  if not is_finite(float(note[key])) or float(note[key])!=floorf(note[key]):return false
 return note.day>=1 and note.minute>=0 and note.minute<1440

func _id(note: Dictionary) -> String:
 return note.scene if note.has("scene") else note.species+"/"+note.habit

func _title(note: Dictionary) -> String:
 return Sights.LEAVES[note.scene][0] if note.has("scene") else SPECIES[note.species]

func _verse(note: Dictionary) -> Array:
 return Sights.LEAVES[note.scene].slice(1) if note.has("scene") else VERSES[note.species][note.habit]

func _valid_entries(entries: Variant) -> bool:
 if not entries is Array or entries.size()>16+Sights.LEAVES.size():return false
 var seen: Dictionary={}
 for note in entries:
  if not _valid(note):return false
  var id:=_id(note)
  if seen.has(id):return false
  seen[id]=true
 return true

func open_pages() -> void:
 for child in _sheets.get_children():
  _sheets.remove_child(child)
  child.queue_free()
 var latest: Dictionary={}
 var entries: Variant=Farm.progress_data.get(SAVE_KEY,[])
 if _valid_entries(entries):
  for i in range(entries.size()-1,-1,-1):
   var note: Variant=entries[i]
   if latest.is_empty():latest=note
   var subject: String="光景  ·  "+_title(note) if note.has("scene") else "%s  ·  %s"%[_title(note),HABIT[note.habit]]
   var label: String="%s\n第 %d 天    %02d:%02d"%[subject,int(note.day),int(note.minute)/60,int(note.minute)%60]
   var tab: Button=_hud.button(_sheets,label,_turn.bind(note),"",Vector2(250,72))
   tab.name="SketchLeaf%d"%i
   tab.toggle_mode=true
   tab.set_meta("sketch",note)
   tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 if latest.is_empty():
  _hud.text(_sheets,"一页空白，一支铅笔。" if _valid_entries(entries) else "旧画页暂时无法读出，已保留原件。",16)
  var instructions: Label=_hud.text(_sheets,"步行时按 N 留下一笔。通过右上角视角按钮选择第一人称，把景物放在画面中央。\n\n晴日去花间找蝶，下雨到北湖看船，入夜去屋后的林子等萤火。",16)
  instructions.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _scroll.scroll_vertical=0
 _turn(latest)

func _turn(note: Dictionary) -> void:
 if note.is_empty():
  _hint.text=HINTS.empty
  _stamp.text="溪谷写生     /     扉页"
  _heading.text="今天，往哪边走？"
  _caption.text="不必收集齐全。哪一刻想多看一眼，就把它留在这里。"
 else:
  var i:=int(note.minute)
  var when: String="雨夜" if note.rain else "夜里"
  if i>=360 and i<1230:when="雨天" if note.rain else "晴天"
  if note.get("scene")=="glow" and when=="晴天":when="暮色" if i>720 else "晨光"
  var subject:=_title(note)
  if not note.has("scene"):subject+=HABIT[note.habit]
  _stamp.text="第 %d 天    %02d:%02d    /    %s     ·     %s"%[int(note.day),i/60,i%60,when,subject]
  var verse:=_verse(note)
  _heading.text=verse[0]
  _caption.text=verse[1]
  if note.has("scene"):_hint.text=verse[2]
  else:_hint.text=HINTS.turtle if note.species=="turtle" else HINTS.woods
  for tab in _sheets.get_children():
   # Buttons are in newest-first order; keep focus stable while paging.
   tab.set_pressed_no_signal(tab.get_meta("sketch")==note)
 _picture.paint(note)

func try_sketch(game: Node3D) -> bool:
 if not game.qa_mode and not game.get_window().has_focus():return false
 if not game._world_ready or not _hud.root.visible or _hud.kitchen_ui.steps.visible:return false
 var field: Node3D=game.field_control
 if not field.first_person.can_walk() or field.airborne or field._pending.is_valid() or field.action_left>0.:return false
 if game.world.camera!=get_viewport().get_camera_3d():return false
 var sight:=_find(field)
 if sight.is_empty():
  _hud.show_toast("走近些再画 · "+Sights.clue())
  return true
 var entries: Variant=Farm.progress_data.get(SAVE_KEY,[])
 if not _valid_entries(entries):
  _hud.show_toast("旧画页暂时读不出来，先替你留着原样")
  return true
 for note in entries:
  if _id(note)==_id(sight):
   _hud.show_toast("这幅%s已在写生册里 · 按 F4 翻看"%_title(sight))
   return true
 var added: Array=entries.duplicate()
 added.append(sight.merged({"day":Farm.day,"minute":floori(Farm.minute),"rain":Farm.weather=="rain"}))
 var had_page:=Farm.progress_data.has(SAVE_KEY)
 var lots_before: Dictionary=Farm.inventory_lots.duplicate(true)
 Farm.progress_data[SAVE_KEY]=added
 if not Farm.save_game():
  Farm.inventory_lots=lots_before
  if had_page:Farm.progress_data[SAVE_KEY]=entries
  else:Farm.progress_data.erase(SAVE_KEY)
  _hud.show_toast("写生没有保存成功 · 检查磁盘空间后再试一次")
  return true
 _hud.show_toast("画下了%s ·「%s」   F4 翻看溪谷写生"%[_title(sight),_verse(sight)[0]])
 return true

# Resolve from the live animal and current camera only at an explicit press.
# Third person favours the nearest; walking view favours the centre of the lens.
func _find(field: Node3D) -> Dictionary:
 var details: Node3D=field.world.details
 var best:=INF
 var result: Dictionary={}
 for animal in details.wildlife.animals+details.turtles.animals:
  var actor: Node3D=animal.node
  if not actor.is_visible_in_tree() or animal.get("mounted",false):continue
  var species: String=animal.get("type","turtle")
  if not SPECIES.has(species):continue
  var height: float=animal.get("height",.20)
  var point:=actor.global_position+Vector3.UP*height*(.25 if animal.get("clip")=="RanchSleep" else .50)
  var rank:=Sights.rank(field,point,5.,best)
  if not is_finite(rank):continue
  var habit: String=animal.get("mode",animal.get("state",""))
  if animal.get("clip")=="RanchSleep":habit="rest"
  if not VERSES[species].has(habit):habit="pass"
  result={"species":species,"habit":habit}
  best=rank
 # Preserve animal priority from above. In C a deliberately centred
 # subject wins; allow a small tie band for the moving animal's pose.
 if not result.is_empty() and not field.first_person.active:return result
 var landscape:=Sights.look(field,best-.025)
 return landscape if not landscape.is_empty() else result
