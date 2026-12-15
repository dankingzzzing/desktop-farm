extends Control
var hud: CanvasLayer
var camera: Camera3D
var _bubble: StyleBoxFlat
var _track: StyleBoxFlat
var _fill: StyleBoxFlat
var targets: Array[Dictionary]=[]
var _font: Font=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
var _obstacle_controls: Array=[]
var _game: Node3D
func setup(owner_hud: CanvasLayer) -> void:
 hud=owner_hud;mouse_filter=Control.MOUSE_FILTER_IGNORE;name="LivingCropBubbles"
 _bubble=StyleBoxFlat.new();_bubble.bg_color=Color("fff9eaef");_bubble.set_corner_radius_all(10);_bubble.set_border_width_all(1);_bubble.border_color=Color("b9c9ad");_track=_pill(Color("e4e7da"));_fill=_pill(Color("8eaa78"))
func _process(_delta: float) -> void:
 if not camera:camera=hud.get_parent().world.camera
 var fishing: Node3D=hud.get_parent().fishing
 visible=not hud.field_walk_active and hud.dashboard.visible and (not fishing or fishing.stage==fishing.Stage.IDLE) and hud.get_parent().world.visible and camera.size<=19. and not hud._modal_backdrop.visible
 if visible:queue_redraw()
 else:targets.clear()
func _draw() -> void:
 targets.clear()
 if _game==null:
  _game=hud.get_parent()
  for control in [hud.view_strip,hud.view_toggle,hud.management_toggle,hud.management_scroll,hud.tutorial,hud.care_dock,hud.side_tools]:
   if control:_obstacle_controls.append(control)
 if not camera or camera.size>19.:return
 var farmer: Node3D=hud.get_parent().field_control
 var inverse=get_global_transform_with_canvas().affine_inverse()
 var obstacles: Array[Rect2]=[]
 var markers: Array[Rect2]=[]
 for control in _obstacle_controls:
  if not control.is_visible_in_tree():continue
  obstacles.append((inverse*control.get_global_transform_with_canvas())*Rect2(Vector2.ZERO,control.size))
 for i in Farm.plots.size():
  var p: Dictionary=Farm.plots[i]
  if p["crop"]=="":continue
  var point: Vector3=_game.world.plot_position(i)
  point.y += Farm.CROP_DATA[p["crop"]]["height"]+.22
  if farmer and farmer.active and not farmer.can_reach(point,2.39):continue
  if camera.is_position_behind(point):continue
  var at=inverse*camera.unproject_position(point)
  if not Rect2(Vector2(18,105),hud.root.size-Vector2(110,230)).has_point(at):continue
  var actions: Array[String]=[]
  var ripe=float(p["progress"])>=1.
  if ripe:actions.append("harvest")
  else:
   if float(p.get("moisture",0.))<25.:actions.append("water")
   if p.get("weeds",false):actions.append("weed")
   if p.get("pests",false):actions.append("pest")
  if actions.is_empty() and camera.size>12.:continue
  var width=maxf(110.,actions.size()*34.+44.);var box=Rect2(at-Vector2(width*.5,30),Vector2(width,46))
  # Keep field controls clear of the fixed HUD, including the expanded view strip.
  for blocked in obstacles:
   if box.intersects(blocked.grow(4.)):box.position.y=blocked.end.y+7.
  if obstacles.any(func(blocked):return box.intersects(blocked)) or markers.any(func(marker):return box.intersects(marker.grow(2.))):continue
  draw_style_box(_bubble,box)
  markers.append(box)
  var bar=Rect2(box.position+Vector2(8,36),Vector2(width-16,5));draw_style_box(_track,bar)
  bar.size.x*=clampf(float(p["progress"]),0.,1.);draw_style_box(_fill,bar)
  draw_string(_font,box.position+Vector2(width-41.,27),str(int(p["progress"]*100))+"%",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("62765a"))
  for j in actions.size():
   var action: String=actions[j];var slot=Rect2(box.position+Vector2(6+j*34,3),Vector2(32,31))
   if action=="pest":
    var c=slot.get_center();draw_circle(c,5,Color("b89c69"));draw_line(c-Vector2(0,5),c+Vector2(0,5),Color("685947"),1.)
    for side in [-1,1]:
     for row in [-1,0,1]:draw_line(c+Vector2(side*3,row*3),c+Vector2(side*8,row*4),Color("827955"),1.)
   else:
    var icon: Texture2D=hud.Cartoon.texture({"water":"water","weed":"leaf","harvest":"basket"}[action])
    draw_texture_rect(icon,hud.Cartoon.aspect_fit(icon,slot.grow(-2)),false)
   targets.append({"rect":slot,"plot":i,"action":action})
 for animal in _game.residents.get_children():
  if animal.field_handled or int(animal.data.get("ready",0))<=0 or Farm.is_baby(animal.data):continue
  var product: String=Farm.CATALOG[animal.data["type"]].get("product","")
  if product not in ["milk","egg","duck_egg","wool"]:continue
  var point: Vector3=animal.global_position+Vector3.UP*(animal.height+.45)
  if farmer and farmer.active and not farmer.can_reach(point,2.39):continue
  if camera.is_position_behind(point):continue
  var at=inverse*camera.unproject_position(point)
  if not Rect2(Vector2(18,105),hud.root.size-Vector2(110,230)).has_point(at):continue
  var diameter:=clampf(72./sqrt(maxf(3.2,camera.size))*1.78,30.,49.)
  var point_anchor: Vector2=at-Vector2(0,diameter*.63)
  var box:=Rect2(point_anchor-Vector2.ONE*diameter*.5,Vector2.ONE*diameter)
  var blocked:=false
  for screen_box in obstacles:
   if box.intersects(screen_box.grow(5.)):blocked=true;break
  if blocked:continue
  for marker in markers:
   if box.intersects(marker.grow(4.)):box.position.y=marker.position.y-diameter-7.
  if box.position.y<93.:continue
  markers.append(box)
  var c:=box.get_center()
  draw_line(c+Vector2(0,diameter*.41),c+Vector2(0,diameter*.63),Color("fff6e6"),4.,true)
  draw_circle(c+Vector2(0,2.),diameter*.5+1.,Color(.25,.34,.23,.17),true,-1.,true)
  draw_circle(c,diameter*.5,Color("aec49b"),true,-1.,true)
  draw_circle(c,diameter*.5-1.3,Color("fff8e7"),true,-1.,true)
  var icon: Texture2D=hud.Cartoon.texture(product)
  draw_texture_rect(icon,hud.Cartoon.aspect_fit(icon,box.grow(-diameter*.17)),false)
  targets.append({"rect":box,"animal":animal.animal_id})
func _pill(color: Color) -> StyleBoxFlat:
 var s=StyleBoxFlat.new();s.bg_color=color;s.set_corner_radius_all(3);return s
func _input(event: InputEvent) -> void:
 # Captured clicks must reach the same aiming path as E.
 if hud.field_walk_active:return
 var fishing: Node3D=hud.get_parent().fishing
 if not is_visible_in_tree() or hud._modal_backdrop.visible or (fishing and fishing.stage!=fishing.Stage.IDLE):return
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  var mouse=get_global_transform_with_canvas().affine_inverse()*event.position
  for hit in targets:
   if hit["rect"].has_point(mouse):
    var farmer: Node3D=hud.get_parent().field_control
    if hit.has("animal"):
     if farmer and farmer.active:
      farmer.gather_animal(hit["animal"])
     else:Farm.collect(hit["animal"])
    elif farmer and farmer.active:farmer.tend(hit["plot"],hit["action"])
    else:Farm.tend_plot(hit["plot"],hit["action"])
    get_viewport().set_input_as_handled();return
