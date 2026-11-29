extends Control
# A nine-second prologue resolves into a held, animated manga title page.
const CUTS=[0.,1.65,3.20,4.95,6.65,9.0]
const SCENES=[0,1,4,5,7]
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
 current_layer.visible=elapsed<9.;previous_layer.visible=shot>0 and alpha<1. and elapsed<9.
 if current_layer.visible:current_layer.seek_scene(SCENES[shot],progress,elapsed);current_layer.modulate.a=1. if shot==0 else alpha
 if previous_layer.visible:previous_layer.seek_scene(SCENES[shot-1],1.,CUTS[shot])
 manga.visible=elapsed>=7.10
 if manga.visible:manga.modulate.a=smoothstep(7.10,8.68,elapsed);manga.seek(elapsed,smoothstep(7.10,9.,elapsed))
 caption.visible=elapsed<6.65
 caption.text=["一封旧信，把我们带回溪谷。","沿着旧水渠，找回溪谷的生机。","带上第一篮收成。","让炊烟和笑声，一起回来。",""][shot]
 caption.modulate.a=smoothstep(0.,.2,progress)*(1.-smoothstep(.82,1.,progress))
