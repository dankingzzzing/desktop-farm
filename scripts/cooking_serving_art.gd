extends RefCounted

const Worktop := preload("res://scripts/cooking_worktop.gd")
const BROTH := {
 "beef_stew":Color("a54b28"),"fish_soup":Color("cb6134"),"veg_soup":Color("d9ab59"),
 "pumpkin_soup":Color("e8882e"),"corn_chowder":Color("f5cf73"),"honey_milk":Color("f6db9d"),
 "claypot_beef":Color("ad492c"),"pork_stew":Color("b56938"),"duck_stew":Color("bd7641"),
 "rabbit_pot":Color("cf8b4f"),"star_milk":Color("a279c7"),"strawberry_milk":Color("ed8c94"),
}

static func _start() -> SurfaceTool:
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 return surface

# A continuous rolled lip, unlike four bars intersecting at the corners.
# The flat liner is still at serving_floor, with all edges outside the drop area.
static func tray(table: Worktop,at: Vector3,method: String,floor_y: float) -> void:
 var iron:=method=="griddle"
 var fry:=method=="fry"
 var base:=Color("405053") if iron else (Color("ac7042") if fry else Color("4d727b"))
 var liner:=Color("495455") if iron else (Color("fff0cb") if fry else Color("ecd6a7"))
 var top:=.18 if iron else .31
 var pan:=table.holder(at)
 var surface:=_start()
 var half:=Vector2(1.52,1.22)
 var profile:=[Vector2(.12,0),Vector2(.061,.01),Vector2(.035,.06),Vector2(0,top-.034),
  Vector2(.003,top),Vector2(.022,top+.009),Vector2(.065,top+.005),
  Vector2(.084,top-.022),Vector2(.126,floor_y+.014),Vector2(.138,floor_y)]
 var colors:=[base.darkened(.21),base.darkened(.12),base,base.lightened(.09),base.lightened(.32),
  base.lightened(.58),base.lightened(.32),base.darkened(.07),liner.darkened(.22),liner.darkened(.13)]
 var ring:=table.food_ring(Vector3.ZERO,Vector2.ZERO,16)
 for i in profile.size():
  var next:=table._board_ring(half,profile[i].x,profile[i].y)
  table._band(surface,ring,next,colors[i])
  ring=next
 surface.set_smooth_group(1)
 table._band(surface,ring,table.food_ring(Vector3.UP*floor_y,Vector2.ZERO,16),liner)
 if not iron:
  for side in [-1,1]:
   for n in 9:
    var line:=Vector3((n-4)*.264,floor_y+.002,side*.974)
    table.food_dot(surface,line,Vector2(.088,.012),liner.darkened(.20),0.,.001)
 table._finish_craft(pan,surface,.51 if iron else .39)
 for side in [-1,1]:
  if fry:
   for i in 12:
    var band:=table.box(pan,Vector3((i-5.5)*.231,.177,side*1.205),Vector3(.046,.247,.041),Color("e0b471"))
    band.rotation.x=side*.14
  else:
   # Low side grips with two brass fasteners, never across the food.
   var attach:=Vector3(side*1.548,top-.072,0)
   table.box(pan,attach,Vector3(.205,.077,.64),base.darkened(.18))
   table.box(pan,attach+Vector3(side*.057,.023,0),Vector3(.152,.079,.61),Color("ad6842"))
   for edge in [-1,1]:
    table.cylinder(pan,attach+Vector3(side*.057,.066,edge*.19),.028,.032,.012,Color("e4b56c"))

# The liquid is part of the resting surface, never an extra draggable food.
# Keep the swirl and reflected highlights within the existing contact clearance.
static func broth(table: Worktop,at: Vector3,recipe: String,radius: float,floor_y: float) -> void:
 var tint: Color=BROTH.get(recipe,Color("cf9a57"))
 var surface:=_start()
 var fill:=table.holder(at+Vector3.UP*floor_y)
 var edge:=table.food_ring(Vector3.ZERO,Vector2.ONE*radius,48)
 table._band(surface,table.food_ring(Vector3.DOWN*.021,Vector2.ONE*radius,48),edge,tint.darkened(.22))
 var inset:=table.food_ring(Vector3.ZERO,Vector2.ONE*(radius-.045),48)
 table._band(surface,edge,inset,tint.darkened(.15))
 table._band(surface,inset,table.food_ring(Vector3.ZERO,Vector2.ZERO,48),tint)
 var cream:=recipe in ["star_milk","strawberry_milk","honey_milk","pumpkin_soup","corn_chowder"]
 var bright:=Color("fff0c3") if cream else tint.lightened(.55)
 var last_a:=Vector3.ZERO
 var last_b:=Vector3.ZERO
 var sweep:=9.25 if cream else 2.87
 for i in 65:
  var t:=i/64.
  var a:=t*sweep+.75
  var r:=radius*(lerpf(.19,.87,t) if cream else .88+.018*cos(7.*a))
  var width:=(.046 if cream else .018)*sin(t*PI)
  var outer:=Vector3(cos(a)*(r+width),.0017,sin(a)*(r+width))
  var inner:=Vector3(cos(a)*(r-width),.0017,sin(a)*(r-width))
  if i>0:
   surface.set_color(bright.srgb_to_linear())
   if i>1:
    for p in [last_a,outer,last_b]:surface.add_vertex(p)
   if i<64:
    for p in [last_b,outer,inner]:surface.add_vertex(p)
  last_a=outer
  last_b=inner
 for i in 12:
  var a:=2.4*i
  var p:=Vector3(cos(a),0.,sin(a))*radius*(.53+.34*absf(cos(i*1.3)))
  table.food_dot(surface,p,Vector2(.019+.012*(i%4),.016+.007*(i%3)),bright,a,.003)
 table._finish_craft(fill,surface,.35)

# Fluted pastry, honey wash and a crescent of exposed moon squash.
static func moon_pie(table: Worktop,at: Vector3,base_y: float,floor_y: float) -> void:
 var pastry:=table.holder(at+Vector3.UP*floor_y)
 var surface:=_start()
 var radii:=Vector2(.81,.65)
 var ring:=table.food_ring(Vector3.UP*(base_y-floor_y),Vector2.ZERO,64)
 var profile:=[Vector2(.92,base_y-floor_y),Vector2(.995,-.06),Vector2(1.03,-.018),
  Vector2(1.01,.007),Vector2(.92,.007),Vector2(.86,0),Vector2(.80,0),Vector2(0,0)]
 var colors:=[Color("a76037"),Color("cd803d"),Color("d7923b"),Color("eeba67"),Color("ffd483"),
  Color("bd682c"),Color("b66833"),Color("986070")]
 for i in profile.size():
  var next:=table.food_ring(Vector3.UP*profile[i].y,radii*profile[i].x,64,.032 if i<5 else 0.,16)
  table._band(surface,ring,next,colors[i])
  ring=next
 surface.set_color(Color("ffe49a").srgb_to_linear())
 for i in 22:
  var a:=PI*i/22.
  var b:=PI*(i+1)/22.
  var p:=Vector3(.13-.48*sin(a),.002,.34*cos(a))
  var q:=Vector3(.13-.48*sin(b),.002,.34*cos(b))
  var r:=Vector3(.13-.18*sin(a),.002,.34*cos(a))
  var s:=Vector3(.13-.18*sin(b),.002,.34*cos(b))
  if i>0:
   for v in [p,q,r]:surface.add_vertex(v)
  if i<21:
   for v in [r,q,s]:surface.add_vertex(v)
 for i in 3:
  var pos:=Vector3(.22+.09*i,0.,.135*sin(i*2.6))
  for angle in [0.,PI*.5]:
   table.food_dot(surface,pos,Vector2(.068,.018),Color("ffda8c"),angle,.003)
 table._finish_craft(pastry,surface,.55)

static func tomato_glaze(table: Worktop,at: Vector3,floor_y: float) -> void:
 var glaze:=table.holder(at+Vector3.UP*floor_y)
 var surface:=_start()
 # A rounded swipe of tomato juice follows the base of the dish.
 var rim:=table.food_ring(Vector3.ZERO,Vector2(.83,.63),48,.097,5,.20)
 var core:=table.food_ring(Vector3.UP*.002,Vector2(.68,.53),48,.11,5,.20)
 table._band(surface,rim,core,Color("e88443"))
 table._band(surface,core,table.food_ring(Vector3.UP*.002,Vector2.ZERO,48),Color("d65e36"))
 for i in 9:
  var a:=i*2.4
  var p:=Vector3(.93*cos(a),0.,.73*sin(a))
  table.food_dot(surface,p,Vector2(.052+.017*(i%3),.026),Color("dd7436"),a+1.5,.003)
 table._finish_craft(glaze,surface,.34)
