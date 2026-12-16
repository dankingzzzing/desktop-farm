extends Node

const Coats=preload("res://scripts/coat_catalog.gd")
var hud: CanvasLayer
var dialog: PanelContainer
var title: Label
var note: Label
var name_edit: LineEdit
var accept_button: Button
var kind: String
var animal_id: int
var guide: PanelContainer
var cards: HBoxContainer
var guide_info: Label
var species: OptionButton
var preview: SubViewport
var preview_root: Node3D
var preview_animal: Node3D
var selected_type: String="cow"
var selected_coat: String="native"
var combination: OptionButton
var sample_seed: int=-1
var body: VBoxContainer
var encounter: VBoxContainer
var waiting: Node3D
var _record: Dictionary={}
var _quote: Dictionary={}
var _encounter_serial:=0

func setup(owner_hud: CanvasLayer) -> void:
 hud=owner_hud
 dialog=hud.panel(hud.root,Vector2(530,330));dialog.name="AnimalActionDialog"
 dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 dialog.offset_left=-265;dialog.offset_top=-165;dialog.offset_right=265;dialog.offset_bottom=165
 body=VBoxContainer.new();body.add_theme_constant_override("separation",18);dialog.add_child(body)
 title=hud.text(body,"给小伙伴起名字",24)
 note=hud.text(body,"",16,hud.MUTED);note.custom_minimum_size=Vector2(470,68);note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 name_edit=LineEdit.new();name_edit.max_length=12;name_edit.custom_minimum_size=Vector2(470,44);body.add_child(name_edit)
 name_edit.text_submitted.connect(func(_text):_accept())
 var buttons:=HBoxContainer.new();buttons.add_theme_constant_override("separation",12);body.add_child(buttons)
 hud.button(buttons,"再想想",hud.close_modals,"close",Vector2(220,44))
 accept_button=hud.button(buttons,"记住这个名字",_accept,"heart",Vector2(220,44))
 encounter=VBoxContainer.new()
 encounter.name="AnimalEncounter"
 encounter.add_theme_constant_override("separation",16)
 dialog.add_child(encounter)
 encounter.hide()
 dialog.hide()
 _build_guide()

func _dimensions(w: int,h: int) -> void:
 dialog.custom_minimum_size=Vector2(w,h)
 dialog.offset_left=-w*.5;dialog.offset_right=w*.5
 dialog.offset_top=-h*.5;dialog.offset_bottom=h*.5

func _choice(row: Node,id: String,label: String,icon_name: String,action: Callable,enabled:=true) -> Button:
 var b: Button=hud.button(row,label,action,icon_name,Vector2(180,50))
 b.name=id
 b.disabled=not enabled
 b.focus_mode=Control.FOCUS_ALL
 b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.add_theme_font_size_override("font_size",17)
 return b

func _row() -> HBoxContainer:
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",10)
 encounter.add_child(row)
 return row

func open_encounter(actor: Node3D,controller: RefCounted) -> void:
 hud.close_modals()
 for child in encounter.get_children():
  encounter.remove_child(child)
  child.queue_free()
 waiting=actor
 actor.field_attending=true
 kind="encounter"
 animal_id=actor.animal_id
 var data: Dictionary=actor.data
 var serial:=_encounter_serial
 var choose:=func(action: String):
  if kind!="encounter" or serial!=_encounter_serial or not dialog.visible:return
  hud.close_modals()
  if is_instance_valid(actor):controller.choose(actor,action)
  else:hud.show_toast("伙伴已不在身边，走近后再试")
 body.hide()
 encounter.show()
 var heading:=_row()
 hud.icon(heading,"animal_"+str(data.type),72)
 var labels:=VBoxContainer.new()
 labels.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 heading.add_child(labels)
 hud.text(labels,str(data.name),25)
 var stage: String="幼年" if Farm.is_baby(data) else "成年"
 hud.text(labels,"%s · %s     饱食 %d%%     亲密 %d"%[Farm.CATALOG[data.type].name,stage,int(data.hunger),int(data.bond)],16,hud.MUTED)
 var exit: Button=hud.button(heading,"",hud.close_modals,"close",Vector2(42,42))
 exit.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 exit.focus_mode=Control.FOCUS_ALL
 exit.tooltip_text="返回牧场  ·  Esc"
 var care:=_row()
 var pet:=_choice(care,"Pet","摸摸","heart",choose.bind("pet"))
 var full: bool=float(data.hunger)>=99.
 _choice(care,"Feed","已吃饱" if full else "喂食 · 牧草 −1" if Farm.feed>0 else "牧草不足","hay",choose.bind("feed"),not full and Farm.feed>0)
 var light: bool=data.type in controller.field.SMALL
 _choice(care,"Lift","抱起来" if light else "太重啦","paw",choose.bind("lift"),light)
 var playful:=_row()
 _choice(playful,"Slap","拍一下","",choose.bind("slap"))
 _choice(playful,"Kick","踢开让路","",choose.bind("kick"))
 if Farm.can_process_animal(data):
  var processing:=_choice(playful,"Process","送去加工…","basket",choose.bind("process"))
  processing.add_theme_color_override("font_color",Color("904423"))
  processing.tooltip_text="需另行确认，完成后伙伴将离开牧场"
 encounter.add_child(HSeparator.new())
 hud.text(encounter,"菜园投掷   ·   每次用掉一份仓库作物",17,hud.MUTED)
 var crops:=_row()
 for crop in controller.CROPS:
  var count: int=Farm.inventory.get(crop,0)
  var b:=_choice(crops,"Toss_"+crop,"%s ×%d"%[Farm.PRODUCTS[crop].name,count],crop,choose.bind(crop),count>0)
  b.tooltip_text="投出一份库存中价值较低的"+str(Farm.PRODUCTS[crop].name) if count>0 else "仓库暂无，先去菜园收获"
 hud.text(encounter,"右键轻放怀里的伙伴   ·   第三人称 Shift + 左键快速踢开",15,hud.MUTED)
 _dimensions(626,440)
 dialog.show()
 hud.present_panel(dialog)
 hud._modal_backdrop.show()
 pet.grab_focus()

func open_rename(id: int) -> void:
 var a:=Farm.get_animal(id)
 if a.is_empty():return
 hud.close_modals();kind="rename";animal_id=id
 title.text="给小伙伴起名字";note.text="1–12 个字。名字会一直保留，宝宝长大后也不会变。"
 name_edit.show();name_edit.text=a["name"];accept_button.text="记住这个名字"
 dialog.show();hud.present_panel(dialog);hud._modal_backdrop.show();name_edit.grab_focus();name_edit.select_all()

func _processing_quote(a: Dictionary) -> Dictionary:
 var result: Dictionary=Farm.cultivation.animal_result(a,true)
 var product: String=Farm.PROCESSING[a.type].product
 var lot:={"qty":result.amount,"stars":result.stars,"variant":"plain","giant":false}
 return {"name":a.name,"product":product,"amount":result.amount,"stars":result.stars,
  "uncollected":int(a.get("ready",0)) if a.type in ["chicken","duck","cow"] else 0,
  "price":Farm.lots.value(product,[lot])}

func open_slaughter(id: int) -> void:
 var a:=Farm.get_animal(id)
 if not Farm.can_process_animal(a):return
 hud.close_modals();kind="slaughter";animal_id=id
 title.text="确认送去加工？"
 _record=a
 _quote=_processing_quote(a)
 note.text="%s 将离开牧场，得到 %d 份%s（今日报价 %d 金币）。完成后不能撤回；先入仓库，再由皮卡送货。"%[_quote.name,_quote.amount,Farm.PRODUCTS[_quote.product].name,_quote.price]
 if _quote.uncollected>0:
  note.text+=" 未收的%s会一起失去。"%("牛奶" if a.type=="cow" else "蛋")
 name_edit.hide();accept_button.text="确认加工并入库"
 dialog.show();hud.present_panel(dialog);hud._modal_backdrop.show()

func _accept() -> void:
 if not dialog.visible:return
 if kind=="rename":
  if not Farm.rename_animal(animal_id,name_edit.text):return
 elif kind=="slaughter":
  var a:=Farm.get_animal(animal_id)
  if not is_same(a,_record) or not Farm.can_process_animal(a) or _processing_quote(a)!=_quote:
   hud.close_modals()
   hud.show_toast("伙伴状态已变化，请重新确认加工信息")
   return
  var chosen:=animal_id
  hud.close_modals()
  Farm.slaughter(chosen)
  return
 elif kind=="transfer":Farm.transfer_chicken(animal_id)
 hud.close_modals()

func open_transfer(id: int) -> void:
 var a=Farm.get_animal(id);var quote=Farm.market.animal_quote(a)
 if quote<=0:return
 hud.close_modals();kind="transfer";animal_id=id
 title.text="让篮球鸡加入球队？"
 note.text="%s 将乘%s前往球队。转会费 %d 金币，扣除油费后净收 %d 金币，%.1f 秒后到账。确认后不能撤回。"%[a["name"],Farm.pickup.vehicle()["name"],quote,Farm.pickup.net(quote,1),Farm.pickup.seconds()]
 name_edit.hide();accept_button.text="确认转会";dialog.show();hud.present_panel(dialog);hud._modal_backdrop.show()

func close() -> void:
 dialog.hide();guide.hide()
 _encounter_serial+=1
 if is_instance_valid(waiting):waiting.field_attending=false
 waiting=null
 _record={}
 _quote={}
 encounter.hide()
 body.show()
 _dimensions(530,330)
 if preview:preview.render_target_update_mode=SubViewport.UPDATE_DISABLED

func is_open() -> bool:return dialog.visible or guide.visible

func _build_guide() -> void:
 guide=hud.panel(hud.root,Vector2(970,670));guide.name="CoatEncyclopedia"
 guide.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 guide.offset_left=-485;guide.offset_right=485;guide.offset_top=-335;guide.offset_bottom=335
 var v:=VBoxContainer.new();v.add_theme_constant_override("separation",14);guide.add_child(v)
 var heading:=HBoxContainer.new();v.add_child(heading)
 var label: Label=hud.text(heading,"异色手帐",27);label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hud.button(heading,"",hud.close_modals,"close",Vector2(36,36))
 hud.text(v,"领养概率：原生 60% · 奶油 25% · 雾蓝 10% · 花斑 4% · 月光 1%",15,hud.MUTED)
 species=OptionButton.new();species.custom_minimum_size=Vector2(300,42);v.add_child(species)
 for type in Farm.CATALOG:
  if type=="goata":continue
  species.add_item(Farm.CATALOG[type]["name"]);species.set_item_metadata(species.item_count-1,type)
 species.item_selected.connect(func(i):selected_type=species.get_item_metadata(i);selected_coat="native";sample_seed=-1;_refresh_guide())
 combination=OptionButton.new();combination.custom_minimum_size=Vector2(860,38);v.add_child(combination)
 combination.item_selected.connect(func(i):sample_seed=int(combination.get_item_metadata(i));_refresh_preview())
 var content:=HBoxContainer.new();content.add_theme_constant_override("separation",22);content.size_flags_vertical=Control.SIZE_EXPAND_FILL;v.add_child(content)
 var display:=SubViewportContainer.new();display.custom_minimum_size=Vector2(310,300);display.stretch=true;display.mouse_filter=Control.MOUSE_FILTER_IGNORE;content.add_child(display)
 preview=SubViewport.new();preview.size=Vector2i(310,300);preview.transparent_bg=true;preview.own_world_3d=true;preview.render_target_update_mode=SubViewport.UPDATE_DISABLED;preview.msaa_3d=Viewport.MSAA_2X;display.add_child(preview)
 preview_root=Node3D.new();preview.add_child(preview_root)
 var camera:=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=2.55;camera.position=Vector3(2.5,1.8,3.2);preview_root.add_child(camera);camera.look_at(Vector3(0,.75,0))
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45,-35,0);sun.light_energy=1.25;preview_root.add_child(sun)
 var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-22,140,0);fill.light_energy=.70;preview_root.add_child(fill)
 guide_info=hud.text(content,"",18);guide_info.custom_minimum_size=Vector2(520,290);guide_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 cards=HBoxContainer.new();cards.add_theme_constant_override("separation",10);v.add_child(cards)
 hud.text(v,"外观参数只影响毛色与纹理，不影响动物的照料、亲密或产出。",14,hud.MUTED)
 guide.hide()

func open_guide() -> void:
 hud.close_modals();guide.show();hud._modal_backdrop.show();_refresh_guide()

func _refresh_guide() -> void:
 for i in species.item_count:
  if species.get_item_metadata(i)==selected_type:species.select(i)
 for child in cards.get_children():cards.remove_child(child);child.queue_free()
 for i in Coats.IDS.size():
  var id: String=Coats.IDS[i]
  var key:=selected_type+"/"+id
  var found: bool=Farm.discovered_coats.has(key)
  var card: Button=hud.button(cards,Coats.NAMES[i]+(" ✓" if found else " · 未遇见"),func():selected_coat=id;sample_seed=-1;_refresh_guide(),"",Vector2(169,58))
  card.add_theme_color_override("font_color",Coats.COLORS[i].darkened(.24))
  if selected_coat==id:card.add_theme_stylebox_override("normal",hud.style(Color("e1eacf"),12))
 var entry: Dictionary=Farm.discovered_coats.get(selected_type+"/"+selected_coat,{})
 var sample: Dictionary={}
 for a in Farm.animals:
  if a["type"]==selected_type and a["coat_id"]==selected_coat:sample=a;break
 var index:=Coats.IDS.find(selected_coat)
 guide_info.text="%s · %s\n%s · 出现概率 %d%%\n\n"%[Farm.CATALOG[selected_type]["name"],Coats.NAMES[index],Coats.RARITIES[index],Coats.CHANCES[index]]
 if entry.is_empty():guide_info.text+="还没有遇到这种毛色。\n每只朋友都有自己的撞色组合。
身体、花纹、脸颊和小五官会分别搭配。
继续照料和收获，迎接新朋友。"
 else:
  guide_info.text+="已遇见 %d 位\n最佳外观值 %.4f · 最近纹样 #%06d\n\n"%[entry["count"],entry["best"],int(entry["last_seed"])]
  if not sample.is_empty():guide_info.text+="正在陪伴：%s\n%s"%[sample["name"],Coats.describe(sample)]
  else:guide_info.text+="已记录在手帐中，记录会永久保留。"
 combination.clear()
 var known: Array=Farm.coat_samples.get(selected_type+"/"+selected_coat,[])
 for row in known:
  combination.add_item("已遇见 · %s · 纹样 #%06d"%[row["name"],int(row["seed"])]);combination.set_item_metadata(combination.item_count-1,int(row["seed"]))
 if selected_coat=="native":
  combination.add_item("原生基础毛色");combination.set_item_metadata(combination.item_count-1,137)
  if Coats.ALTERNATES.has(selected_type):combination.add_item("原生毛色 · 自然变体");combination.set_item_metadata(combination.item_count-1,8066)
 else:
  for i in 12:
   combination.add_item("配色样本 %02d · %s"%[i+1,Coats.combination_name({"coat_seed":137+i*7919,"coat_id":selected_coat})]);combination.set_item_metadata(combination.item_count-1,137+i*7919)
 if sample_seed<0:sample_seed=int(combination.get_item_metadata(0))
 for i in combination.item_count:
  if int(combination.get_item_metadata(i))==sample_seed:combination.select(i)
 guide_info.text+="\n\n原生保留自然花色；切换异色类别可看 12 种搭配。" if selected_coat=="native" else "\n\n可切换已遇见纹样或 12 种配色样本；样本预览不计为解锁。"
 _refresh_preview()

func _refresh_preview() -> void:
 var sample: Dictionary={"coat_seed":sample_seed,"coat_finish":.22,"coat_palette_version":2}
 if selected_coat=="native" and sample_seed==8066:sample["variant"]=Coats.ALTERNATES.get(selected_type,"")
 for row in Farm.coat_samples.get(selected_type+"/"+selected_coat,[]):
  if int(row["seed"])==sample_seed:
   sample["coat_finish"]=row["finish"];sample["variant"]=row.get("variant","");sample["coat_palette_version"]=int(row.get("palette_version",1))
 for a in Farm.animals:
  if a["type"]==selected_type and int(a["coat_seed"])==sample_seed:sample=a.duplicate(true);break
 _show_preview(sample)

func _show_preview(sample: Dictionary) -> void:
 if preview_animal:preview_root.remove_child(preview_animal);preview_animal.queue_free()
 var model_key: String=Farm.animal_model(selected_type)
 preview_animal=load("res://assets/animals/%s.glb"%model_key).instantiate();preview_root.add_child(preview_animal)
 var variant: String=sample.get("variant","") if selected_coat=="native" else selected_coat
 hud.get_parent().world.adapt_animal_materials(preview_animal,model_key,variant)
 var appearance:=sample.duplicate(true)
 appearance["coat_id"]=selected_coat;appearance["variant"]=variant
 if not appearance.has("coat_seed"):appearance["coat_seed"]=int(entry_seed())
 Coats.apply_visual(preview_animal,appearance)
 var box:=AABB();var first:=true
 for mesh in preview_animal.find_children("*","MeshInstance3D",true,false):
  var b: AABB=mesh.mesh.get_aabb();box=b if first else box.merge(b);first=false
 var scale_value:=1.45/maxf(.01,box.size.y)
 preview_animal.scale*=scale_value;preview_animal.position=-Vector3(box.get_center().x,box.position.y,box.get_center().z)*scale_value
 var player: AnimationPlayer=preview_animal.find_child("AnimationPlayer",true,false)
 if player:player.play("Idle")
 preview.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func entry_seed() -> int:
 var entry: Dictionary=Farm.discovered_coats.get(selected_type+"/"+selected_coat,{})
 return int(entry.get("last_seed",137+Coats.IDS.find(selected_coat)*719))

func _process(delta: float) -> void:
 if guide.visible and preview_animal:preview_animal.rotation.y+=delta*.23
