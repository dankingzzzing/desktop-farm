extends VBoxContainer

# An uncommitted shopping list lives for one visit only. No ticket or inventory
# is touched by browsing, undoing a pick, or closing the card.
signal applied(selection: Dictionary,method: String)
signal dismissed

const Rules:=preload("res://scripts/cooking_methods.gd")
const Craft:=preload("res://scripts/craft_icons.gd")
var original: Dictionary
var original_method: String
var selected: Dictionary
var method: String
var cookware: Dictionary={}
var foods: Dictionary={}
var count: Label
var note: Label
var confirm: Button
var reset: Button

func setup(hud: CanvasLayer,items: Dictionary,tool: String) -> void:
 original=items.duplicate()
 original_method=tool
 selected=original.duplicate()
 method=tool
 var ui: Node=hud.kitchen_ui
 add_theme_constant_override("separation",10)
 var title:=HBoxContainer.new()
 add_child(title)
 Craft.picture(title,Craft.cookware(tool),36)
 var caption: Label=hud.text(title,"加菜换锅",24,ui.INK)
 caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hud.text(title,"创意练习  ·  烹调暂停  ·  不扣库存",17,ui.NOTE)
 var shelf:=_grid()
 for id in Rules.ORDER:
  var b: Button=ui._skin(hud.button(shelf,Rules.TOOLS[id].tool,_choose.bind(id),"",Vector2(166,46)))
  b.name="CookingTool_"+id
  b.icon=Craft.cookware(id)
  b.add_theme_constant_override("icon_max_width",28)
  b.toggle_mode=true
  b.tooltip_text=Rules.TOOLS[id].hint
  cookware[id]=b
 count=hud.text(self,"",18,ui.LEAF)
 var pantry:=_grid()
 for id in Farm.kitchen.INGREDIENTS:
  var b: Button=ui._skin(hud.button(pantry,"",_pick.bind(id),id,Vector2(166,43)))
  b.name="CookingAdd_"+id
  b.toggle_mode=true
  foods[id]=b
 reset=ui._skin(hud.button(pantry,"撤回新食材",_reset,"",Vector2(166,43)),"tab")
 note=hud.text(self,"",18,ui.INK)
 note.add_theme_stylebox_override("normal",ui._paper(ui.GRAIN,ui.EDGE,14.,10.))
 var actions:=HBoxContainer.new()
 add_child(actions)
 var back: Button=ui._skin(hud.button(actions,"原样返回 · Esc",dismissed.emit,"",Vector2(190,46)))
 back.name="CookingKeepPot"
 confirm=ui._skin(hud.button(actions,"",apply,"",Vector2(0,46)),"primary")
 confirm.name="CookingApplyRemix"
 confirm.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _sync()

func _grid() -> GridContainer:
 var grid:=GridContainer.new()
 grid.columns=5
 grid.add_theme_constant_override("h_separation",8)
 grid.add_theme_constant_override("v_separation",6)
 add_child(grid)
 return grid

func _choose(id: String) -> void:
 method=id
 _sync()

func _pick(id: String) -> void:
 if original.has(id):return
 if selected.has(id):selected.erase(id)
 elif selected.size()<6:selected[id]=1
 _sync()

func _reset() -> void:
 selected=original.duplicate()
 _sync()

func _sync() -> void:
 var switching:=method!=original_method
 var added:=selected.size()-original.size()
 for id in cookware: cookware[id].set_pressed_no_signal(id==method)
 for id in foods:
  var b: Button=foods[id]
  var fixed:=original.has(id)
  var fresh:=selected.has(id) and not fixed
  b.text=Farm.PRODUCTS[id]["name"]+("  ×%d"%original[id] if fixed else ("  +1" if fresh else ""))
  b.disabled=fixed or (not fresh and selected.size()>=6)
  b.set_pressed_no_signal(fresh)
 count.text="食材   %d / 6      ·      已选 %d 种，本次新增 %d 种"%[selected.size(),original.size(),added]
 reset.disabled=added==0
 note.text="换到%s：保留食材和切配，清空火候与调味，从新锅开始。"%Rules.TOOLS[method].tool if switching else "只加菜：保留火候和调味。新食材先放在托盘，拖入锅中或按 A 下料。"
 note.add_theme_color_override("font_color",Color("96451f") if switching else Color("29483e"))
 confirm.text="换锅重做  ·  Enter" if switching else ("加到托盘  ·  Enter" if added>0 else "请选择新食材或厨具")
 confirm.disabled=not switching and added==0

func apply() -> void:
 if not confirm.disabled:applied.emit(selected.duplicate(),method)
