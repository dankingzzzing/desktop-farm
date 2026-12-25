extends Node3D
## A shaded, walk-in apple court built on the empty grass bay beyond the workshop.
## One tree over a curved low retaining seat, incoming paving and a reachable bench.
const Stamp=preload("res://scripts/j9_asset_copse.gd")
# Bring the rest court inward without letting its stone wall obstruct the
# new pedestrian connection. The logistics group moves eight metres; this
# garden moves only 5.5 metres, preserving its quiet southern verge.
const REST_SHIFT:=Vector2(0.,-5.5)
const SPACE:=Rect2(Vector2(.02,18.12)+REST_SHIFT,Vector2(6.30,6.22))
const TREE:=Vector2(1.93,20.14)+REST_SHIFT
const CHAIR:=Vector2(3.51,22.46)+REST_SHIFT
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
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rand:=RandomNumberGenerator.new();rand.seed=18238
 var rocks:=[Color("969084"),Color("b1aa96"),Color("aaa38c"),Color("888778")]
 # Crescent orchard wall stays below the seat line; a broad mouth opens to road.
 for i in range(12):
  var a:float=deg_to_rad(111.+i*13.2)
  var p:=TREE+Vector2(cos(a)*1.52,sin(a)*1.23)
  _slab(st,p,.33,.29,.22+rand.randf()*.04,a,i,rocks[i%4])
  _slab(st,p+Vector2.from_angle(a)*.035,.34,.28,.115,a+.04,i+22,rocks[(i+2)%4],.203)
 # An irregular fan of fieldstone at street level, not a second parallel road.
 var pads:=[Vector2(6.05,22.70),Vector2(5.47,22.57),Vector2(4.94,22.45),Vector2(4.48,22.34),Vector2(4.18,21.99),Vector2(4.18,21.62),Vector2(4.47,21.35)]
 for i in pads.size():_slab(st,pads[i]+REST_SHIFT,.38,.265,.046,rand.randf_range(-.4,.4),48+i,rocks[(i+2)%4])
 st.generate_normals();var m:=MeshInstance3D.new();m.mesh=st.commit();m.name="CurvedDryStoneAndSetts";var mat:=StandardMaterial3D.new();mat.roughness=.94;mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;m.material_override=mat;add_child(m)
 # Set the high-pruned espalier behind, not between player and workshop door.
 # Use the same foliage material and light response as the existing kitchen orchard.
 var apple:Node3D=land.model("orchard_apple_tree",_pt(TREE),1.,-1.46,self)
 apple.scale=Vector3(.83,1.10,.89);apple.name="PrunedApple"
 var litter:Array[Transform3D]=[]
 for p:Vector2 in [Vector2(2.29,21.23),Vector2(2.82,21.76),Vector2(3.91,22.85),Vector2(4.65,22.62)]:
  litter.append(Stamp.at(_pt(p+REST_SHIFT,.033),Vector3.ONE*.46,rand.randf()*TAU))
 Stamp.place(self,"leaf_litter",litter)
 var beds:Array[Transform3D]=[];var flowers:Array[Transform3D]=[]
 for i in range(14):
  var a:=rand.randf_range(1.9,4.71);var r:=rand.randf_range(.83,1.12);var p:=TREE+Vector2(cos(a)*r,sin(a)*r*.8)
  if i%3==0:beds.append(Stamp.at(_pt(p),Vector3.ONE*rand.randf_range(.50,.74),a))
  else:flowers.append(Stamp.at(_pt(p),Vector3.ONE*rand.randf_range(.62,.85),a))
 Stamp.place(self,"woodland_fern",beds);Stamp.place(self,"woodland_flowers",flowers)
 seat=land.model("bench",_pt(CHAIR),.85,2.71,self);seat.name="OrchardBench"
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
 visible=open
func blocks(p:Vector2,previous:Vector2,r:float)->bool:
 if not open or not is_visible_in_tree():return false
 for spec:Array in [[TREE,.24],[CHAIR,.44]]:
  var origin:Vector2=spec[0]
  if origin.distance_to(p)<r+float(spec[1]) and origin.distance_squared_to(p)<origin.distance_squared_to(previous):return true
 return false
