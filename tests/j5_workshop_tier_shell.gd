extends SceneTree
## Inspect actual authored meshes in local metres after the native pi-facing
## rotation. Never run the farm or modify a save while testing the exterior.
const Tiers=preload("res://scripts/lapidary_workshop_tiers.gd")
const Art=preload("res://scripts/lapidary_carpentry.gd")
const F=preload("res://scripts/lapidary_workshop_footprint.gd")
var checks:=0
var fails:=0

func _initialize()->void:
 print("J5_SHELL_PID ",OS.get_process_id())
 create_timer(35.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label_:String)->void:
 checks+=1
 if not ok:
  fails+=1
  push_error(label_)

func closest(rig:Node3D,from_local:Vector3,to_local:Vector3,opaque_only:bool=true)->Dictionary:
 var from:=rig.to_global(from_local)
 var to:=rig.to_global(to_local)
 var dist:=INF
 var result:={}
 for m:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
  if not m.is_visible_in_tree() or m.mesh==null:continue
  if opaque_only and "Glass" in str(m.name):continue
  var tr:=m.global_transform
  if not (tr*m.get_aabb()).grow(.0001).intersects_segment(from,to):continue
  var points:=m.mesh.get_faces()
  for i in range(0,points.size(),3):
   var p:Variant=Geometry3D.segment_intersects_triangle(from,to,tr*points[i],tr*points[i+1],tr*points[i+2])
   if not p is Vector3:continue
   var d:=from.distance_squared_to(p)
   if d<dist:
    dist=d;result={"name":str(m.name),"point":rig.to_local(p)}
 return result

func present(node:Node3D,key:String)->bool:
 return is_instance_valid(node.get_node_or_null(key))

func test_posts(container:Node3D,tier:int)->void:
 var rects:=F.front_post_rects(tier)
 for i in rects.size():
  var key:="J5FrontPostLeft" if i==0 else "J5FrontPostRight"
  var m:=container.get_node_or_null(key) as MeshInstance3D
  if not is_instance_valid(m):
   check(false,"upper column mesh exists");continue
  var box:=(container.global_transform.affine_inverse()*m.global_transform)*m.get_aabb()
  var mesh_rect:=Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z))
  check(mesh_rect.position.distance_to(rects[i].position)<.00002 and mesh_rect.size.distance_to(rects[i].size)<.00002,"same authored post XZ as field collision, "+key)
  var a:=rects[i].get_center()
  var ray:=closest(container,Vector3(a.x,1.31,a.y+.19),Vector3(a.x,1.31,a.y-.19))
  check(ray.get("name","")==key,"field solid is visibly supported by actual full-height geometry")

func expected_profile(points:Array[Vector2],x:float)->float:
 for i in points.size()-1:
  if x>=points[i].x and x<=points[i+1].x:
   return lerpf(points[i].y,points[i+1].y,inverse_lerp(points[i].x,points[i+1].x,x))
 return NAN

func test_connected_roof(shell:Node3D,tier:int)->void:
 # Independent profile oracle; intersect production triangle faces, not
 # measured AABBs. Two-sided seam rays catch mirrored pitches and open gaps.
 var profile:Array[Vector2]=[Vector2(-2.128,2.071),Vector2(-.21,2.728),Vector2(2.103,2.111)]
 var depths:Array[float]=[-.81,.07,.83]
 if tier==5:
  profile=[Vector2(-2.130,2.369),Vector2(-1.723,2.820),Vector2(-1.178,3.183),Vector2(-.56,3.454),
    Vector2(0,3.558),Vector2(.56,3.454),Vector2(1.178,3.183),Vector2(1.723,2.820),Vector2(2.130,2.369)]
  depths=[-.91,.41,1.26]
 var positions:Array[float]=[profile[0].x+.018,profile[-1].x-.018]
 for i in profile.size()-1:positions.append((profile[i].x+profile[i+1].x)*.5)
 for i in range(1,profile.size()-1):
  for nudge:float in [-.002,-.00004,.00004,.002]:positions.append(profile[i].x+nudge)
 for z:float in depths:
  for x:float in positions:
   var y:=expected_profile(profile,x)
   var roof:=closest(shell,Vector3(x,4.10,z),Vector3(x,y-.18,z),false)
   var p:Vector3=roof.get("point",Vector3.INF)
   var label_:String=roof.get("name","")
   check(p.is_finite() and absf(p.y-y)<.155 and (label_.begins_with("Roof") or label_ in ["VaultRibs","J5VaultGlass"]),
     "continuous roof panel follows intended profile at "+str([tier,x,z,y,p,label_]))
 if tier==5:
  var glass:=closest(shell,Vector3(.225,4.08,.386),Vector3(.225,3.31,.386),false)
  check(glass.get("name","")=="J5VaultGlass","the continuous convex roof includes real transparent center panel, not a hole")
  for x:float in [-1.45,-.84,.25,1.44]:
   var y:=expected_profile(profile,x)
   var rib:=closest(shell,Vector3(x,y-.18,1.04),Vector3(x,y+.062,1.04),false)
   var p:Vector3=rib.get("point",Vector3.INF)
   check(rib.get("name","")=="VaultInnerRibs" and absf(p.y-(y-.130))<.015,"real lower wood arch under its matching roof segment")

func run()->void:
 var farm:=root.get_node("Farm")
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 var tiers_h:=PackedFloat32Array()
 var origin:=Vector3(-4.2,.33,9.455)
 for tier in range(1,6):
  var station:=Node3D.new()
  root.add_child(station)
  station.position=origin
  station.rotation.y=PI
  var shell:=Tiers.mount(station,tier)
  Art.build(station,tier==3,tier==3)
  var box:=Tiers.local_aabb(station if tier==3 else shell)
  var tris:=0
  var meshes:=0
  for m:MeshInstance3D in (station if tier==3 else shell).find_children("*","MeshInstance3D",true,false):
   if m.mesh==null:continue
   tris+=m.mesh.get_faces().size()/3;meshes+=1
  print("J5_SHELL_TIER ",tier," mesh=",meshes," tris=",tris," aabb=",box)
  check(shell.get_meta("workshop_tier")==tier,"explicit tier marker")
  if tier!=3:
   check(box.position.x>=-2.1701 and box.end.x<=2.1701 and box.position.z>=-1.1401 and box.end.z<=1.9601,"whole authored mesh inside original checked reservation")
   check(meshes<=21 and tris<9000,"per-tier shell mesh budget")
  if tier==3:
   check(is_instance_valid(station.get_node_or_null("HoneyOak")),"legacy native oak stays under old tools")
  else:
   check(not present(station,"RidgeTile"),"custom tiers do not stack the legacy shell")
  match tier:
   1:
    check(present(shell,"RoofTimber") and present(shell,"RackingSlats"),"one low timber roof and open slat wall")
   2:
    check(present(shell,"RoofClay") and present(shell,"StoneKneeWall"),"gable terracotta canopy and masonry knee walls")
   3:
    check(shell.get_child_count()==0 and present(station,"RidgeTile") and present(station,"Wheel"),"legacy III preserved without overlay")
   4:
    check(present(shell,"RoofPatina") and present(shell,"J5Clerestory") and present(shell,"J5ClerestoryGlass"),"stepped roof and actual glazed clerestory")
   5:
    check(present(shell,"RoofCopper") and present(shell,"VaultRibs") and present(shell,"J5GalleryFan"),"convex copper roof and structural fan")
  tiers_h.append(box.end.y)
  if tier in [2,5]:test_connected_roof(shell,tier)
  for x:float in [-.63,0.,.63]:
   for y:float in [.38,.98,1.65]:
    check(closest(station,Vector3(x,y,1.89),Vector3(x,y,.559)).is_empty(),"same central walk-up does not cross walls or roof")
  if tier>=4:
   test_posts(shell,tier)
   for x:float in [-.83,0.,.83]:
    var over:=closest(shell,Vector3(x,4.1,1.12),Vector3(x,1.75,1.12),false)
    check(str(over.get("name","")).begins_with("Roof") or over.get("name","") in ["VaultRibs","StandingSeams","J5VaultGlass"],"walkable front aisle genuinely has roof above it")
   for x:float in [-1.06,0.,1.14]:
    var aimed:=closest(shell,Vector3(x,1.62,1.22),Vector3(x,1.035,.25))
    check(aimed.is_empty(),"first-person tool sightline not occluded")
   if tier==4:
    var open:=closest(shell,Vector3(-.876,2.966,.452),Vector3(-.876,2.966,.133),false)
    check(open.get("name","")=="J5ClerestoryGlass","real glazed window lies in stepped open wall, not a patch on solid wall")
  station.queue_free();await process_frame
 for i in range(1,tiers_h.size()):
  check(tiers_h[i]-tiers_h[i-1]>.11,"staged superstructure measurably taller, not recolor: "+str(i+1))
 check(DirAccess.get_files_at(slot).is_empty(),"isolated fixture did not write saves")
 print("RESULT J5_TIER_SHELL ",checks-fails,"/",checks," heights=",tiers_h)
 quit(int(fails>0))
