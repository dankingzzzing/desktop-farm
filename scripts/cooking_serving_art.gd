extends RefCounted

const Worktop := preload("res://scripts/cooking_worktop.gd")
const Slice := preload("res://scripts/cooking_slice_mesh.gd")
const Contact := preload("res://scripts/model_contact.gd")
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

# Keep the player's actual cut surfaces in a single draggable portion. One
# scale per ingredient keeps a small offcut smaller than its neighbouring half.
static func cut_group(table: Worktop,item: String,slices: Array) -> Node3D:
 var group:=table.holder(Vector3.ZERO)
 var columns:=ceili(sqrt(float(slices.size())))
 var rows:=ceili(slices.size()/float(columns))
 var cell:=minf(1.16/columns,.94/rows)
 var diameter:=.01
 var sizes: Array[AABB]=[]
 for faces in slices:
  var slice:=Slice.serve(table,faces,item,0.)
  slice.reparent(group,false)
  var extent:=Contact.bounds(slice)
  diameter=maxf(diameter,maxf(extent.size.x,extent.size.z))
  sizes.append(extent)
 var unit:=cell*.94/diameter
 for i in slices.size():
  var piece:=group.get_child(i) as Node3D
  var row:=floori(i/float(columns))
  var count:=mini(columns,slices.size()-row*columns)
  var center:=sizes[i].get_center()
  center.y=sizes[i].position.y
  piece.scale=Vector3.ONE*unit
  piece.rotation.y=sin(i*2.31)*.19
  piece.position=Vector3(i%columns-(count-1)*.5,0.,row-(rows-1)*.5+sin(i*3.7)*.075)*cell-piece.basis*center
 group.rotation.y=-.19
 return group

# Cache each material once. Table paints are shared, whereas cut shaders are
# already unique. Only the food changes colour, not its tray or the pantry.
static func paints(piece: Node3D) -> Array[Dictionary]:
 var result: Array[Dictionary]=[]
 for mesh: MeshInstance3D in piece.find_children("*","MeshInstance3D",true,false):
  var shader:=mesh.material_override as ShaderMaterial
  if shader and shader.shader==Slice.PRODUCE:
   result.append({"shader":shader})
   continue
  var paint:=mesh.material_override as StandardMaterial3D
  if paint==null:continue
  paint=paint.duplicate()
  mesh.material_override=paint
  result.append({"paint":paint,"raw":paint.albedo_color,"roughness":paint.roughness})
 return result

static func apply_finish(coatings: Array,item: String,finish: Dictionary) -> void:
 for entry in coatings:
  if entry.has("shader"):
   var shader: ShaderMaterial=entry.shader
   shader.set_shader_parameter("toast",finish.toast)
   shader.set_shader_parameter("glaze",finish.glaze)
   shader.set_shader_parameter("charred",finish.charred)
   continue
  var raw: Color=entry.raw
  var color:=raw.lerp(_cooked_color(item,raw),finish.toast)
  entry.paint.albedo_color=color.lerp(Color("352922"),finish.charred)
  entry.paint.roughness=clampf(entry.roughness+finish.toast*.15+finish.charred*.12-finish.glaze*.32,.18,.92)

static func _cooked_color(item: String,raw: Color) -> Color:
 match item:
  "cabbage":return raw.lerp(Color("637247"),.68)
  "tomato","strawberry","starberry":return raw.darkened(.30).lerp(Color("af4833"),.42)
  "carrot","pumpkin","moonpumpkin":return raw.lerp(Color("d76b25"),.63)
  "milk","milk_tea_tree","honey","flour","wheat","corn","bread_tree":return raw.lerp(Color("c48344"),.64)
  _:return raw.lerp(Color("934c36"),.78)

# A stitched table setting below the existing plate; no new pick targets.
static func setting(table: Worktop,dish: Vector3) -> void:
 var mat:=table.holder(dish-Vector3.UP*.010)
 mat.name="HarvestLinen"
 var surface:=_start()
 var linen:=Color("eed6a8")
 var edge:=Color("b27950")
 var thread:=Color("faf0cd")
 var radius:=Vector2(1.96,1.88)
 var ring:=table.food_ring(Vector3.ZERO,radius,120,.018,20)
 for layer in [1.,.975,.939,.928,.865,0.]:
  var next:=table.food_ring(Vector3.UP*.003,radius*layer,120,.018*layer,20)
  var tone:=edge if layer in [1.,.928] else (thread if layer in [.975,.865] else linen)
  table._band(surface,ring,next,tone)
  ring=next
 for n in 40:
  var a:=TAU*(n+.5)/40.
  var p:=Vector2.from_angle(a)*radius*.959
  table.food_dot(surface,Vector3(p.x,.003,p.y),Vector2(.063,.011),edge,a+PI*.5,.0015)
 table._finish_craft(mat,surface,.94)
 _spoon(table)

# A honeywood spoon on a folded, striped napkin. One vertex-colour batch.
static func _spoon(table: Worktop) -> void:
 var napkin:=table.holder(Vector3(-3.72,.161,.50))
 napkin.rotation.y=-.11
 var surface:=_start()
 var flax:=Color("4e807b")
 var half:=Vector2(.438,1.13)
 var ring:=table._board_ring(half,.018,0.)
 for layer: Vector2 in [Vector2(0.,.028),Vector2(.032,.051),Vector2(.052,.055)]:
  var next:=table._board_ring(half,layer.x,layer.y)
  table._band(surface,ring,next,flax.lightened(layer.y*1.6))
  ring=next
 table._band(surface,ring,table.food_ring(Vector3.UP*.055,Vector2.ZERO,16),flax)
 for side in [-1.,1.]:
  for offset in [.87,.98]:
   table.food_dot(surface,Vector3(0,.055,offset*side),Vector2(.385,.022),Color("e2d3a3"),0.,.003)
 var honey:=Color("b06838")
 var handle:=Vector3(.01,.116,.374)
 ring=table.food_ring(handle-Vector3.UP*.058,Vector2.ZERO,20)
 for layer: Vector3 in [Vector3(.064,-.034,.614),Vector3(.071,.019,.634),Vector3(.056,.041,.625),Vector3(0.,.042,0.)]:
  var next:=table.food_ring(handle+Vector3.UP*layer.y,Vector2(layer.x,layer.z),20)
  table._band(surface,ring,next,honey.lightened(layer.y*3.))
  ring=next
 var bowl:=Vector3(.01,.061,-.501)
 ring=table.food_ring(bowl,Vector2.ZERO,24)
 for layer: Vector2 in [Vector2(.63,.015),Vector2(1.,.128),Vector2(.94,.145),Vector2(.85,.143),Vector2(.46,.052),Vector2(0.,.047)]:
  var next:=table.food_ring(bowl+Vector3.UP*layer.y,Vector2(.243,.316)*layer.x,24)
  table._band(surface,ring,next,honey.lightened(.26) if layer.y>.13 else honey.darkened(.16))
  ring=next
 for i in 3:
  table.food_dot(surface,Vector3(.01,.158,.665+.057*i),Vector2(.061,.011),Color("efc282"),0.,.004)
 table._finish_craft(napkin,surface,.67)
