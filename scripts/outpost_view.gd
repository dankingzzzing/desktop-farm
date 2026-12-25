extends Node3D

const Layout=preload("res://scripts/ranch_layout.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const Art=preload("res://scripts/ranch_fence_art.gd")
const Props=preload("res://scripts/boundary_work_props.gd")
var world: Node3D
var sites: Dictionary={}

func setup(host: Node3D) -> void:
 world=host
 name="OutlyingPastures"
 for id in Layout.OUTPOSTS:
  var spec: Dictionary=Layout.OUTPOSTS[id]
  var rect: Rect2=spec.rect
  var root:=Node3D.new()
  root.name=id
  add_child(root)
  world.buildings.track(id,root)
  var point:=Layout.outpost_service(id)
  var base:=Node3D.new()
  base.name="PastureCare_"+id
  root.add_child(base);base.position=world.ground_position(point)
  var chest:=Props.pasture(base,Color(spec.color))
  var brush:=Node3D.new()
  brush.name="Uncleared_"+id
  root.add_child(brush)
  for n in 3:
   var spot:=rect.position+Vector2(1.2+n*1.95,1.15+float(n%2)*2.42)
   world.model("forest_stump" if n==0 else "rock_%d"%n,world.ground_position(spot),.63 if n==0 else .48,n*.75,brush)
   world.model("woodland_fern",world.ground_position(spot+Vector2(.40,.34)),1.1,n*.64,brush)
  var developed:=Node3D.new()
  developed.name="Developed_"+id
  root.add_child(developed)
  var shelter: Node3D=world.model("shelter_meadow",world.ground_position(spec.shelter),1.,0.,developed)
  shelter.name="Shelter_"+id
  world.shelter_nodes[id]=shelter
  var straw:=Vector2(rect.end.x-.57,rect.position.y+.72)
  world.model("hay_bundle",world.ground_position(straw),.54,.33,developed)
  _fence(developed,rect,float(spec.gate_z),Color(spec.color),id)
  sites[id]={"fixture":chest,"brush":brush,"developed":developed}
 refresh()

func developed_root(id: String) -> Node3D:
 return sites[id].developed

func service_position(id: String) -> Vector3:
 return sites[id].fixture.global_position

func refresh() -> void:
 for id in sites:
  var site: Dictionary=sites[id]
  var open: bool=Farm.outposts.is_developed(id)
  site.brush.visible=not open
  site.developed.visible=open


func pick(origin: Vector3,direction: Vector3,from: Vector3=Vector3.INF) -> String:
 if not is_visible_in_tree():return ""
 var nearest:=INF
 var chosen:=""
 for id in sites:
  var point:=service_position(id)
  if from.is_finite() and Vector2(from.x-point.x,from.z-point.z).length_squared()>2.15*2.15:continue
  var hit: Variant=Props.bounds(point,Props.PASTURE_HALF).intersects_ray(origin,direction)
  if hit==null:continue
  var distance:=origin.distance_squared_to(hit)
  if distance<nearest:nearest=distance;chosen=id
 return chosen

func _fence(parent: Node3D,rect: Rect2,gate: float,trim: Color,id:String) -> void:
 var craft=Craft.new()
 var north_east:=Vector2(rect.end.x,rect.position.y)
 var south_west:=Vector2(rect.position.x,rect.end.y)
 var half:=Layout.OUTPOST_GATE_WIDTH*.5
 var x:=Layout.gate_x(id,rect)
 var first:=Vector2(x,gate-half)
 var last:=Vector2(x,gate+half)
 var segments:=[[rect.position,north_east],[rect.end,south_west]]
 if Layout.gate_east(id):segments.append_array([[rect.position,south_west],[north_east,first],[last,rect.end]])
 else:segments.append_array([[north_east,rect.end],[rect.position,first],[last,south_west]])
 var used:={}
 var wood:=Color("b6a081")
 for segment in segments:
  var a: Vector2=segment[0]
  var b: Vector2=segment[1]
  var count:=maxi(1,ceili(a.distance_to(b)/1.55))
  for n in count+1:
   var p:=a.lerp(b,float(n)/count)
   var start: Vector3=world.ground_position(p)
   if not used.has(p):
    used[p]=true
    Art.timber_span(craft,start,start+Vector3.UP*.72,.0455,.0455,false,wood.darkened(.12))
   if n==count:continue
   var end: Vector3=world.ground_position(a.lerp(b,float(n+1)/count))
   for h in [.26,.53]:
    Art.timber_span(craft,start+Vector3.UP*h,end+Vector3.UP*h,.031,.031,true,wood)
 for p in [first,last]:
  var base:Vector3=world.ground_position(p)
  Art.timber_span(craft,base+Vector3.UP*.68,base+Vector3.UP*.80,.061,.061,false,trim)
 craft.mount(parent)
