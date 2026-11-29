extends Control

signal finished(score: int)
const LIMIT := 7.0
const TARGETS := [0.32,0.62,0.42,0.70,0.36,0.56]
const Art=preload("res://scripts/cartoon_art.gd")
const CUT_SOUND=preload("res://assets/audio/harvest_soft.wav")
var elapsed := 0.0
var cuts := 0
var total := 0
var flash := 0.0
var feedback := ""
var ingredient := ""
var hit_position := 0.0
var last_points := 0
var wood:=StyleBoxFlat.new()
var sound: AudioStreamPlayer

func _ready() -> void:
 wood.bg_color=Color("deb887")
 wood.border_color=Color("a77a53")
 wood.set_border_width_all(2)
 wood.set_corner_radius_all(14)
 wood.shadow_color=Color("a5785160")
 wood.shadow_size=4
 wood.shadow_offset=Vector2(0,3)
 custom_minimum_size=Vector2(510,220)
 size_flags_horizontal=Control.SIZE_EXPAND_FILL
 mouse_filter=Control.MOUSE_FILTER_STOP
 sound=AudioStreamPlayer.new()
 sound.stream=CUT_SOUND
 sound.volume_db=-9.0
 add_child(sound)

func _process(delta: float) -> void:
 if Farm.paused or not get_window().has_focus():return
 elapsed+=delta
 flash=maxf(0.,flash-delta*4.)
 if elapsed>=LIMIT:_finish()
 queue_redraw()

func pointer() -> float:
 return pingpong(elapsed*1.55,1.)

func strike() -> void:
 if Farm.paused or not is_processing() or cuts>=6 or flash>.40:return
 var error:=absf(pointer()-TARGETS[cuts])
 var points:=100 if error<=0.055 else (70 if error<=0.11 else (40 if error<=0.19 else 0))
 last_points=points
 total+=points
 cuts+=1
 feedback="%s +%d 分"%[{100:"完美",70:"良好",40:"普通",0:"失误"}[points],points]
 hit_position=pointer()
 flash=1.
 if not Farm.muted:sound.play()
 if cuts==6:_finish()
 queue_redraw()

func _gui_input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  accept_event()
  if event.pressed:strike()

func _finish() -> void:
 set_process(false)
 finished.emit(roundi(total/6.0))

func _draw() -> void:
 var font:=get_theme_default_font()
 var board:=Rect2(22,37,size.x-44,154)
 # Raised butcher block over a checked kitchen towel.
 draw_rect(Rect2(14,45,size.x-28,154),Color("a6b697"))
 for x in range(16,int(size.x)-15,16):
  draw_rect(Rect2(x,45,7,154),Color("d8dfbd"))
 for y in range(50,199,16):
  draw_rect(Rect2(14,y,size.x-28,7),Color("edf0d085"))
 draw_rect(Rect2(30,53,size.x-60,142),Color("855332"))
 draw_style_box(wood,board)
 draw_circle(Vector2(board.end.x-17,board.get_center().y),6,Color("9a6a46"),true,-1.,true)
 draw_arc(Vector2(board.end.x-17,board.get_center().y),7.,0.,TAU,16,Color("f1cda2"),2.,true)
 draw_rect(board.grow(-7),Color("f3d0a0"),false,2.)
 for y in [63.,89.,115.,141.,167.]:
  draw_line(Vector2(36,y),Vector2(size.x-49,y),Color("c69b69"),1.)
 var track:=board.grow(-26)
 var showing_cut:=cuts>0 and flash>.40
 var target_index:=mini(cuts-1 if showing_cut else cuts,5)
 var target: float=track.position.x+track.size.x*TARGETS[target_index]
 var hit_x:=track.position.x+track.size.x*hit_position
 var x:=hit_x if showing_cut else track.position.x+track.size.x*pointer()
 draw_rect(Rect2(target-track.size.x*.055,43,track.size.x*.11,140),Color("aacb78c0"))
 draw_line(Vector2(target,43),Vector2(target,182),Color("51763c"),3.)
 # A continuous ruler ties the moving blade to its scoring lane.
 draw_line(Vector2(track.position.x,173),Vector2(track.end.x,173),Color("825638"),2.)
 for tick in 21:
  var mark:=track.position.x+track.size.x*tick/20.
  draw_line(Vector2(mark,173),Vector2(mark,177+(4 if tick%5==0 else 0)),Color("825638"),2.)
 draw_colored_polygon(PackedVector2Array([Vector2(target-6,168),Vector2(target+6,168),Vector2(target,160)]),Color("526a37"))
 var art: Texture2D=Art.texture(ingredient)
 if art:
  var food:=Rect2(target-42.,54,84,84)
  if showing_cut and hit_x>food.position.x and hit_x<food.end.x:
   var left_width:=hit_x-food.position.x
   var texture_size:=art.get_size()
   var split:=texture_size.x*left_width/food.size.x
   var spread:=2.+(1.-flash)*12.
   draw_texture_rect_region(art,Rect2(food.position.x-spread,54,left_width,84),Rect2(0,0,split,texture_size.y))
   draw_texture_rect_region(art,Rect2(hit_x+spread,54,food.size.x-left_width,84),Rect2(split,0,texture_size.x-split,texture_size.y))
  else:
   draw_texture_rect(art,food,false)
 var tip:=Vector2(x,140+flash*19. if showing_cut else 140.)
 if showing_cut:
  draw_line(Vector2(hit_x,85),Vector2(hit_x,169),Color(1.,.94,.67,flash),5.)
 draw_colored_polygon(PackedVector2Array([tip,tip-Vector2(0,52),tip+Vector2(19,-51),tip+Vector2(19,-12),tip+Vector2(9,-3)]),Color("cad0c7"))
 draw_line(tip-Vector2(0,51),tip,Color("f9f8ec"),2.,true)
 draw_line(tip+Vector2(9,-52),tip+Vector2(9,-72),Color("6a4430"),13.,true)
 draw_circle(tip+Vector2(9,-63),2,Color("dfb27e"),true,-1.,true)
 var line:="%d / 6 刀    %.1f 秒    %s"%[cuts,maxf(0.,LIMIT-elapsed),feedback]
 draw_string(font,Vector2(23,24),line,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("445338") if cuts==0 or last_points>=70 else (Color("8b622c") if last_points>0 else Color("a64d38")))
