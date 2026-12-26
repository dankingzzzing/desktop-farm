extends MeshInstance3D
## Weathered clay setts are laid *along* the inner rim of the public circuit.
## The sightline to the door and every path mouth stay open. All visible
## pieces share one opaque surface, do not cast shadows, and have no bodies.
const Plan=preload("res://scripts/j19_homestead_plan.gd")
const ARCS := [[13.,68.],[107.,122.],[154.,169.],[193.,248.],[292.,346.]]
const INNER := 2.15
const OUTER := 2.39
const PALETTE := [Color("a59478"),Color("b7a68b"),Color("baab90"),Color("9c9381")]
var pieces:Array[PackedVector2Array]=[]
var footprints:Array[Rect2]=[]
var land:Node3D
var palette_material:StandardMaterial3D
var _visible_bits:=PackedByteArray()
var active_pieces:=0

func setup(world:Node3D)->void:
 land=world;name="GardenRingSetts"
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 palette_material=StandardMaterial3D.new()
 palette_material.resource_name="Brushed warm limestone and clay"
 palette_material.roughness=.94
 palette_material.vertex_color_use_as_albedo=true;palette_material.vertex_color_is_srgb=true
 material_override=palette_material
 for arc:Array in ARCS:
  var start:=deg_to_rad(float(arc[0]));var sweep:=deg_to_rad(float(arc[1])-float(arc[0]))
  var count:=maxi(1,roundi(sweep*(INNER+OUTER)*.5/.39))
  for i in count:
   var a:=start+sweep*float(i)/count+.004
   var b:=start+sweep*float(i+1)/count-.004
   var inset:=.007*cos(2.1*pieces.size())
   _piece(PackedVector2Array([Plan.CENTER+Vector2.from_angle(a)*(INNER+inset),
    Plan.CENTER+Vector2.from_angle(a)*(OUTER+inset),
    Plan.CENTER+Vector2.from_angle(b)*(OUTER+inset),
    Plan.CENTER+Vector2.from_angle(b)*(INNER+inset)]))

func _piece(corners:PackedVector2Array)->void:
 var rect:=Rect2(corners[0],Vector2.ZERO)
 for q:Vector2 in corners:rect=rect.expand(q)
 pieces.append(corners);footprints.append(rect.grow(.012))

func _free(rect:Rect2)->bool:
 var farm:Node=land.get_node("/root/Farm")
 if farm.yard.overlaps(rect):return false
 for row:Dictionary in farm.progress_data.get("decor",[]):
  var radius:float=farm.journey.DECOR.get(row.get("key",""),{}).get("radius",.4)
  if rect.grow(radius+.04).has_point(Vector2(float(row.x),float(row.z))):return false
 for id:String in land.buildings.sites:
  if land.buildings.footprint(id).intersects(rect):return false
 return true

func sync_owner()->void:
 var mask:=PackedByteArray();mask.resize(pieces.size())
 for i in pieces.size():mask[i]=int(_free(footprints[i]))
 if mask==_visible_bits:return
 _visible_bits=mask;active_pieces=0
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in pieces.size():
  if mask[i]==0:continue
  active_pieces+=1
  var rim:=pieces[i];var center:=footprints[i].get_center()
  var outer:=PackedVector3Array();var top:=PackedVector3Array()
  for q in rim:
   var v:=q.lerp(center,.12)
   outer.append(Vector3(q.x,land.height_at(q.x,q.y)+.016,q.y))
   top.append(Vector3(v.x,land.height_at(v.x,v.y)+.034,v.y))
  var tone:Color=PALETTE[posmod(i*3+(i >> 2),PALETTE.size())]
  _tri(st,top[0],top[1],top[2],tone);_tri(st,top[0],top[2],top[3],tone)
  for k in 4:
   var j:=(k+1)%4
   _tri(st,outer[k],outer[j],top[j],tone.darkened(.10))
   _tri(st,outer[k],top[j],top[k],tone.darkened(.10))
 mesh=st.commit() if active_pieces>0 else null

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tone:Color)->void:
 var normal:=(c-a).cross(b-a).normalized()
 for p:Vector3 in [a,b,c]:
  st.set_color(tone);st.set_normal(normal);st.add_vertex(p)
