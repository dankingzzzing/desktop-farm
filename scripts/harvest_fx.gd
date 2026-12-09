extends Control

const Cartoon=preload("res://scripts/cartoon_art.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
var game: Node3D
var particles: Array[Dictionary]=[]
var pool: Array[TextureRect]=[]
var delivered_icons=0
var launched_icons=0
var warehouse_pulse=0.
var stock_badge: TextureRect
func setup(owner_game: Node3D):
 game=owner_game;name="HarvestIntoWarehouse";mouse_filter=Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);z_index=50
 Cartoon.prewarm()
 stock_badge=_icon();stock_badge.texture=Cartoon.texture("warehouse");stock_badge.size=Vector2(38,38);stock_badge.hide()
 for i in 24:var icon=_icon();icon.hide();pool.append(icon)
func _icon() -> TextureRect:
 var n=TextureRect.new();n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;add_child(n);return n
func _local_point(p: Vector3) -> Vector2:return get_global_transform().affine_inverse()*game.world.camera.unproject_position(p)
func _destination() -> Vector2:
 var p: Vector3=game.world.ground_position(Layout.WAREHOUSE+Vector2(0,3.40))+game.world.buildings.displacement("warehouse")+Vector3(0,1.4,0);var screen=_local_point(p)
 if not game.world.camera.is_position_behind(p) and Rect2(Vector2(32,32),size-Vector2(64,64)).has_point(screen):return screen
 var target=Vector2(size.x-88,100);stock_badge.position=target-stock_badge.size*.5;stock_badge.show();return target
func launch(item: Dictionary):
 var source=Vector3.ZERO
 match String(item["source"]):
  "animal":
   var actor: Node3D=game.residents.get_node_or_null("Animal_%d"%item["id"])
   if not actor:return
   source=actor.position+Vector3(0,actor.height*.75,0)
  "plot":source=game.world.plot_position(int(item["id"]))+Vector3(0,.55,0)
  "nest":
   source=game.world.ground_position(Layout.DUCK_HOME["position"]+Vector2(0,.7)) if item["type"]=="duck" else game.world.ground_position(Layout.SHELTERS["poultry"]["position"]+Vector2(0,.5))+game.world.buildings.displacement("poultry")
   source.y+=.65
  "kitchen":source=game.world.ground_position(preload("res://scripts/garden_kitchen.gd").POSITION)+Vector3(0,1.6,0)
  "apiary":source=game.world.ground_position(Vector2(14.40+int(item["id"])*.94,-6.25-int(item["id"])*.12))+Vector3.UP*.85
  "fishing":source=item["position"]
  _:return
 if game.world.camera.is_position_behind(source):return
 var start=_local_point(source).clamp(Vector2(35,35),size-Vector2(35,35));var key: String=item["product"]
 var apparent:=clampf(102./sqrt(maxf(3.2,game.world.camera.size)),27.,57.)
 var extent:=apparent*clampf(size.y/800.,.78,1.15)
 _burst(key,start,_destination(),mini(int(item["amount"]),3),true,extent)
 var label=Label.new();label.text="+%d %s"%[item["amount"],Farm.PRODUCTS[key]["name"]]
 if int(item.get("stars",1))>1:label.text+=" · "+"★".repeat(int(item["stars"]))
 if item.get("giant",false):label.text+=" 巨果"
 if int(item.get("xp",0))>0:label.text+=" · +%d 经验"%item["xp"]
 label.add_theme_font_size_override("font_size",19);label.add_theme_color_override("font_color",Color("fff5c9"));label.add_theme_color_override("font_outline_color",Color("526b48"));label.add_theme_constant_override("outline_size",4);label.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(label)
 var label_size:=label.get_combined_minimum_size()
 label.position=(start-Vector2(label_size.x*.5,extent*.64+label_size.y)).clamp(Vector2(20,20),size-label_size-Vector2(20,20))
 var tween=label.create_tween().set_parallel(true);tween.tween_property(label,"position:y",label.position.y-55,.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT);tween.tween_property(label,"modulate:a",0.,.3).set_delay(.6);tween.chain().tween_callback(label.queue_free)
func _burst(key: String,start: Vector2,destination: Vector2,number: int,follow: bool=false,extent: float=48.):
 for i in number:
  if particles.size()>=48:break
  var icon: TextureRect=pool.pop_back() if not pool.is_empty() else _icon();icon.texture=Cartoon.texture(key);icon.size=Vector2.ONE*extent;icon.pivot_offset=icon.size*.5;icon.scale=Vector2.ONE;icon.modulate=Color.WHITE;icon.position=start-icon.size*.5;icon.visible=i==0
  var side: float=(i-(number-1)*.5)*extent*.44
  var rise:=clampf(extent*2.1,44.,114.)
  particles.append({"node":icon,"age":-i*.06,"start":start,"control1":start+Vector2(side,-rise),"control2":destination+Vector2(side,-rise*.70),"dest":destination,"follow":follow,"rise":rise,"side":side});launched_icons+=1
func _process(delta: float):
 # Interface feedback continues while the simulation is paused, just like
 # buttons and shop confirmations. One cubic curve has no mid-flight hold.
 warehouse_pulse=maxf(0.,warehouse_pulse-delta)
 if particles.is_empty():
  if warehouse_pulse<=0.:stock_badge.hide()
  return
 var destination=_destination()
 for i in range(particles.size()-1,-1,-1):
  var p=particles[i];p["age"]+=delta;var icon: TextureRect=p["node"];var age: float=p["age"];icon.visible=age>=0.
  if age<0.:continue
  var t=clampf(age/.88,0.,1.)
  if p["follow"]:p["dest"]=Vector2(p["dest"]).lerp(destination,1.-exp(-delta*18.));p["control2"]=p["dest"]+Vector2(p["side"],-p["rise"]*.70)
  var one=1.-t;var point: Vector2=one*one*one*p["start"]+3.*one*one*t*p["control1"]+3.*one*t*t*p["control2"]+t*t*t*p["dest"]
  icon.position=point-icon.size*.5;icon.scale=Vector2.ONE*(lerpf(.65,1.08,smoothstep(0.,.18,t))*(1.-smoothstep(.5,1.,t)*.60));icon.modulate.a=1.-smoothstep(.86,1.,t)
  if t>=1.:icon.hide();pool.append(icon);particles.remove_at(i);delivered_icons+=1;warehouse_pulse=.22
func payment(_value: int):
 var p: Vector3=game.world.ground_position(Layout.PICKUP)+Vector3.UP;var start=_local_point(p).clamp(Vector2(45,80),size-Vector2(45,80))
 _burst("coin",start,get_global_transform().affine_inverse()*game.hud.money.get_global_rect().get_center(),4)
func welcome(type: String):
 var start=size*.5+Vector2(0,20);_burst("animal_"+type,start,start+Vector2(0,-100),1);_burst("heart",start,start+Vector2(95,-105),3)
