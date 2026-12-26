extends Node3D
## A shaded, walk-in apple court on the garden terrace south of the flower circle.
## One tree over a curved low retaining seat, incoming paving and a reachable bench.
const Stamp=preload("res://scripts/j9_asset_copse.gd")
# Real garden, seat and its curved low wall have moved out of the vehicle
# court. The pond terrace now belongs to the occupied kitchen, not a second seat.
const REST_SHIFT:=Vector2(.65,-15.10)
const SPACE:=Rect2(.55,2.85,6.22,6.48)
const TREE:=Vector2(1.93,20.14)+REST_SHIFT
const CHAIR:=Vector2(3.51,22.46)+REST_SHIFT
const CHAIR_YAW:=-2.10
const WALL_RADIUS:=.38
# Actual laid stones bend around the hard south-west bench end. The final
# slab stands in front of the seat, not inside the wall or through a backrest.
const APPROACH:Array[Vector2]=[Vector2(5.70,7.38),Vector2(5.55,6.67),Vector2(5.10,6.11),Vector2(4.52,5.60),Vector2(3.89,5.68),Vector2(3.40,6.15),Vector2(3.04,6.70)]
const CenterGarden=preload("res://scripts/j17_center_garden.gd")
var west:Node3D
var flower_court:Node3D
var seat:Node3D
var farm:Node
var land:Node3D
var open:=false
var _finger:=""
func _pt(p:Vector2,dy:=0.)->Vector3:return land.ground_position(p)+Vector3.UP*dy
func _slab(st:SurfaceTool,p:Vector2,rx:float,rz:float,h:float,yaw:float,seed_:float,c:Color,base:=0.)->void:
 var rim:Array[Vector2]=[]
 for n in 7:
  var a:=TAU*n/7.+seed_*.19
  var r:=1.+.11*sin(seed_+2.*a)+.077*cos(seed_*.4-3.*a)
  rim.append(p+Vector2(rx*r*cos(a),rz*r*sin(a)).rotated(yaw))
 var y:float=land.height_at(p.x,p.y)+base
 for n in rim.size():
  var a:=rim[n];var b:=rim[(n+1)%rim.size()]
  var pa:=Vector3(a.x,y+h+.012*sin(seed_+n),a.y);var pb:=Vector3(b.x,y+h+.012*sin(seed_+(n+1)%7),b.y)
  st.set_color(c)
  for v:Vector3 in [Vector3(p.x,y+h+.008,p.y),pa,pb]:st.add_vertex(v)
  st.set_color(c.darkened(.14))
  var ab:=Vector3(a.x,y-.03,a.y);var bb:=Vector3(b.x,y-.03,b.y)
  for v:Vector3 in [pa,ab,bb,pa,bb,pb]:st.add_vertex(v)
func build(w:Node3D)->void:
 farm=w.get_node('/root/Farm');land=w;name="AppleRestCourt"
 west=Node3D.new();west.name="PondsideAppleCourt";add_child(west)
 flower_court=CenterGarden.new();add_child(flower_court);flower_court.build(w)
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rand:=RandomNumberGenerator.new();rand.seed=18238
 var rocks:=[Color("969084"),Color("b1aa96"),Color("aaa38c"),Color("888778")]
 # Crescent orchard wall stays below the seat line; a broad mouth opens to road.
 for i in range(12):
  var a:float=deg_to_rad(111.+i*13.2)
  var p:=_wall_centre(i)
  _slab(st,p,.33,.29,.22+rand.randf()*.04,a,i,rocks[i%4])
  _slab(st,p+Vector2.from_angle(a)*.035,.34,.28,.115,a+.04,i+22,rocks[(i+2)%4],.203)
 # An irregular fan of fieldstone at street level, not a second parallel road.
 for i in APPROACH.size():_slab(st,APPROACH[i],.36,.265,.046,rand.randf_range(-.4,.4),48+i,rocks[(i+2)%4])
 st.generate_normals();var m:=MeshInstance3D.new();m.mesh=st.commit();m.name="CurvedDryStoneAndSetts";var mat:=StandardMaterial3D.new();mat.roughness=.94;mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;m.material_override=mat;west.add_child(m)
 # Set the high-pruned espalier behind, not between player and workshop door.
 # Use the same foliage material and light response as the existing kitchen orchard.
 var apple:Node3D=land.model("orchard_apple_tree",_pt(TREE),1.,-1.46,west)
 apple.scale=Vector3(.83,1.10,.89);apple.name="PrunedApple"
 var litter:Array[Transform3D]=[]
 for p:Vector2 in [Vector2(2.29,21.23),Vector2(2.82,21.76),Vector2(3.91,22.85),Vector2(4.65,22.62)]:
  litter.append(Stamp.at(_pt(p+REST_SHIFT,.033),Vector3.ONE*.46,rand.randf()*TAU))
 Stamp.place(west,"leaf_litter",litter)
 var beds:Array[Transform3D]=[];var flowers:Array[Transform3D]=[]
 for i in range(14):
  var a:=rand.randf_range(1.9,4.71);var r:=rand.randf_range(.83,1.12);var p:=TREE+Vector2(cos(a)*r,sin(a)*r*.8)
  if i%3==0:beds.append(Stamp.at(_pt(p),Vector3.ONE*rand.randf_range(.50,.74),a))
  else:flowers.append(Stamp.at(_pt(p),Vector3.ONE*rand.randf_range(.62,.85),a))
 Stamp.place(west,"woodland_fern",beds);Stamp.place(west,"woodland_flowers",flowers)
 seat=land.model("bench",_pt(CHAIR),.85,CHAIR_YAW,west);seat.name="OrchardBench"
 farm.changed.connect(refresh);refresh.call_deferred()
func refresh()->void:
 var key:=str([farm.yard.cells.hash(),farm.progress_data.get("decor",[]).hash(),farm.progress_data.get(land.buildings.SAVE_KEY,{}).hash(),farm.progress_data.get(land.buildings.TURN_KEY,{}).hash()])
 if key==_finger:return
 _finger=key;open=not farm.yard.overlaps(SPACE)
 for row:Dictionary in farm.progress_data.get("decor",[]):
  var rr:float=farm.journey.DECOR.get(row.get("key",""),{}).get("radius",.4)
  if SPACE.grow(rr).has_point(Vector2(row.x,row.z)):open=false;break
 for id:String in land.buildings.sites:
  if land.buildings.footprint(id).intersects(SPACE):open=false;break
 west.visible=open
func wall_centres()->Array[Vector2]:
 return stone_wall_centres()
# The end block lives beside the trellis road's squared shoulder. Its
# actual mesh and movement guard use the same adjusted centre, retaining the
# continuous crescent and the old approach to the bench.
static func _wall_centre(i:int)->Vector2:
 var a:=deg_to_rad(111.+i*13.2)
 var offset:=Vector2(0.,.20) if i==11 else Vector2.ZERO
 return TREE+Vector2(cos(a)*1.52,sin(a)*1.23)+offset

static func stone_wall_centres()->Array[Vector2]:
 var out:Array[Vector2]=[]
 for i in 12:out.append(_wall_centre(i))
 return out

func blocks(p:Vector2,previous:Vector2,r:float)->bool:
 if not is_visible_in_tree():return false
 if is_instance_valid(flower_court) and flower_court.blocks(p,previous,r):return true
 if not open or not west.is_visible_in_tree():return false
 for origin:Vector2 in stone_wall_centres():
  if origin.distance_to(p)<r+WALL_RADIUS and origin.distance_squared_to(p)<origin.distance_squared_to(previous):return true
 if TREE.distance_to(p)<r+.24 and TREE.distance_squared_to(p)<TREE.distance_squared_to(previous):return true
 # Bench true 1.57m-wide authoring dimensions and yaw, not a tiny circular
 # keepout at the centre. Entry from the open front still permits E.
 var box:=Rect2(-.82,-.27,1.64,.59).grow(r)
 var a:Vector2=(p-CHAIR).rotated(CHAIR_YAW)
 var b:Vector2=(previous-CHAIR).rotated(CHAIR_YAW)
 if box.has_point(a) and not box.has_point(b):return true
 return false
