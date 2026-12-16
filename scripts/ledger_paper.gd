extends RefCounted

# Common paper, margins and states across the daybook, worksites and packing desk.
const INK:=Color("304f43")
const MUTED:=Color("596c5d")
const HERB:=Color("365f4c")
const RUST:=Color("8c5232")
const PAGE:=Color("fffdf3")
const LINEN:=Color("f3efde")
const LEAF:=Color("e5efdc")

static func sheet(fill: Color,pad_x: int=14,pad_y: int=10,radius: int=11) -> StyleBoxFlat:
 var box:=StyleBoxFlat.new()
 box.bg_color=fill
 box.set_corner_radius_all(radius)
 box.content_margin_left=pad_x
 box.content_margin_right=pad_x
 box.content_margin_top=pad_y
 box.content_margin_bottom=pad_y
 return box

static func group(parent: Control,fill: Color=LINEN,pad_x: int=12,pad_y: int=8) -> PanelContainer:
 var card:=PanelContainer.new()
 card.add_theme_stylebox_override("panel",sheet(fill,pad_x,pad_y))
 parent.add_child(card)
 return card

static func button(control: Button,primary: bool=false) -> Button:
 control.focus_mode=Control.FOCUS_ALL
 control.add_theme_font_size_override("font_size",17)
 control.add_theme_stylebox_override("normal",sheet(HERB if primary else Color.TRANSPARENT,12,7))
 control.add_theme_stylebox_override("hover",sheet(Color("25493b") if primary else Color("e0e8cf"),12,7))
 control.add_theme_stylebox_override("pressed",sheet(HERB,12,7))
 control.add_theme_stylebox_override("hover_pressed",sheet(HERB,12,7))
 control.add_theme_stylebox_override("disabled",sheet(Color("e9e9dc"),12,7))
 control.add_theme_color_override("font_color",PAGE if primary else INK)
 control.add_theme_color_override("font_hover_color",PAGE if primary else INK)
 control.add_theme_color_override("font_focus_color",PAGE if primary else INK)
 control.add_theme_color_override("font_pressed_color",PAGE)
 control.add_theme_color_override("font_hover_pressed_color",PAGE)
 control.add_theme_color_override("font_disabled_color",MUTED)
 var focus:=sheet(Color.TRANSPARENT,0,0)
 focus.border_color=Color("b8792c")
 focus.set_border_width_all(2)
 control.add_theme_stylebox_override("focus",focus)
 return control

static func meter() -> ProgressBar:
 var bar:=ProgressBar.new()
 bar.show_percentage=false
 bar.custom_minimum_size.y=8
 bar.add_theme_stylebox_override("background",sheet(Color("e3e3d1"),0,0,4))
 bar.add_theme_stylebox_override("fill",sheet(Color("73985d"),0,0,4))
 return bar
