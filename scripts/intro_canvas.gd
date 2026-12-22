extends Control
# A short memory of the valley resolves into a living landscape cover.
const CUTS=[0.,1.58,3.12,4.68,6.05]
const SCENES=[0,4,5,1]
var elapsed:=0.
var shot:=0
var progress:=0.
var previous_layer: Control
var current_layer: Control
var manga: Control
var caption: Label
func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 previous_layer=preload("res://scripts/intro_shot.gd").new();previous_layer.size=Vector2(1920,1080);add_child(previous_layer)
 current_layer=preload("res://scripts/intro_shot.gd").new();current_layer.size=Vector2(1920,1080);add_child(current_layer)
 manga=preload("res://scripts/intro_manga.gd").new();manga.size=Vector2(1920,1080);add_child(manga)
 caption=Label.new();caption.position=Vector2(430,964);caption.size=Vector2(1060,48);caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.add_theme_font_override("font",load("res://assets/ui/fonts/LXGWWenKaiScreen.ttf"));caption.add_theme_font_size_override("font_size",31);caption.add_theme_color_override("font_color",Color("fff6df"));caption.add_theme_color_override("font_outline_color",Color("40594a"));caption.add_theme_constant_override("outline_size",6);add_child(caption)
 seek(0.)
func seek(time: float) -> void:
 elapsed=maxf(0.,time);shot=SCENES.size()-1
 for i in SCENES.size():
  if elapsed<CUTS[i+1]:shot=i;break
 progress=clampf(inverse_lerp(CUTS[shot],CUTS[shot+1],elapsed),0.,1.)
 if not is_instance_valid(current_layer):return
 var alpha=smoothstep(0.,.52,elapsed-CUTS[shot])
 current_layer.visible=elapsed<CUTS[-1];previous_layer.visible=shot>0 and alpha<1. and elapsed<CUTS[-1]
 if current_layer.visible:current_layer.seek_scene(SCENES[shot],progress,elapsed);current_layer.modulate.a=1. if shot==0 else alpha
 if previous_layer.visible:previous_layer.seek_scene(SCENES[shot-1],1.,CUTS[shot])
 manga.visible=elapsed>=4.68
 if manga.visible:manga.modulate.a=smoothstep(4.68,5.9,elapsed);manga.seek(elapsed,smoothstep(4.68,6.05,elapsed))
 caption.visible=elapsed<4.68
 caption.text=["雾散了，山谷醒来。","田里等着第一篮收成。","窗下升起了炊烟。",""][shot]
 caption.modulate.a=smoothstep(0.,.2,progress)*(1.-smoothstep(.82,1.,progress))
