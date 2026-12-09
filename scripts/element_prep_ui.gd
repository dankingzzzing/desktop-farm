extends VBoxContainer

var _choice: OptionButton
var _details: Label
var _state: Array=[]

func build(hud: CanvasLayer) -> void:
 add_theme_constant_override("separation",5)
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",9)
 add_child(row)
 var title: Label=hud.text(row,"远征元素",16)
 title.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 _choice=OptionButton.new()
 _choice.name="ExpeditionElement"
 _choice.custom_minimum_size=Vector2(212,35)
 _choice.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 _choice.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 row.add_child(_choice)
 _choice.add_item("不携带元素")
 _choice.set_item_metadata(0,"")
 for key in Farm.elements.TYPES:
  _choice.add_item(Farm.elements.TYPES[key].skill)
  _choice.set_item_metadata(_choice.item_count-1,key)
 _choice.item_selected.connect(func(index: int):
  if not Farm.elements.choose(_choice.get_item_metadata(index)):
   _state.clear()
   refresh())
 _details=hud.text(self,"",14,Color("5c715e"))
 _details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 refresh()

func refresh() -> void:
 var unlocked: bool=Farm.fields.is_open(Farm.fields.EXTENSION)
 var state: Array=Farm.elements.snapshot()
 state.append(unlocked)
 if state==_state:return
 _state=state
 var chosen: String=state[0]
 var uses: int=Farm.elements.charges(chosen)
 var selected:=0
 for index in range(1,_choice.item_count):
  var element: String=_choice.get_item_metadata(index)
  var spec: Dictionary=Farm.elements.TYPES[element]
  var stock: int=Farm.elements.charges(element)
  _choice.set_item_text(index,"%s · %s（%d 次）"%[spec.name,spec.skill,stock])
  _choice.get_popup().set_item_tooltip(index,"%s · %s"%[Farm.PRODUCTS[spec.crop].name,spec.effect])
  _choice.set_item_disabled(index,stock==0)
  if element==chosen:selected=index
 _choice.select(selected)
 if not unlocked and chosen=="":
  _details.text="开垦扩建田后，可以种植炽焰椒、露滴薄荷和风铃花。"
 elif uses>0:
  var spec: Dictionary=Farm.elements.TYPES[chosen]
  _details.text="%s远征中按 Q，胜利后按实际施放次数结算%s。"%[spec.effect,Farm.PRODUCTS[spec.crop].name]
 else:
  _details.text="每份元素作物可施放一次，每场最多 %d 次。"%Farm.elements.MAX_CASTS
