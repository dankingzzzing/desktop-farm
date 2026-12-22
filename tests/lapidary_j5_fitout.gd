extends SceneTree
const Fit=preload("res://scripts/lapidary_workshop_fitout.gd")
const HEROES:=["HandSortingCradle","CaliperAndTrays","","PrecisionLayoutBench","DisplayCabinet"]
var passed:=0
var failed:=0

func _initialize()->void:
 call_deferred("_run")

func check(condition:bool,name_:String)->void:
 if condition:passed+=1
 else:
  failed+=1
  printerr(name_)

func _cast(from:Vector3,to:Vector3,furniture:Node3D)->Vector3:
 var nearest:=INF
 var at:=Vector3.INF
 for part:MeshInstance3D in furniture.find_children("*","MeshInstance3D",true,false):
  var points:=part.mesh.get_faces()
  for i in range(0,points.size(),3):
   var a:=part.to_global(points[i])
   var b:=part.to_global(points[i+1])
   var c:=part.to_global(points[i+2])
   var hit:Variant=Geometry3D.segment_intersects_triangle(from,to,a,b,c)
   if hit!=null and from.distance_squared_to(hit)<nearest:
    nearest=from.distance_squared_to(hit)
    at=hit
 return at

func _probe(tier:int)->Vector3:
 var workshop:=Node3D.new()
 root.add_child(workshop)
 workshop.position=Vector3(14.,.2,-20.)
 workshop.rotation.y=PI
 var fit:=Fit.build(workshop,tier)
 var expected:String=HEROES[tier-1]
 var meshes:=fit.find_children("*","MeshInstance3D",true,false)
 check(fit.find_children("*","CollisionObject3D",true,false).is_empty(),"tier %d stays in old collision reservation" % tier)
 check(fit.find_children("*","Light3D",true,false).is_empty(),"tier %d doesn't interfere with optical laws or station lamps" % tier)
 if tier==3:
  check(meshes.is_empty() and fit.get_child_count()==0,"tier III old visuals completely intact")
  workshop.free()
  return Vector3.ZERO
 check(fit.has_node(expected) and meshes.size()>=4,"tier %d real original furniture silhouette" % tier)
 var box:=AABB()
 var vertices:=0
 var tris:=0
 for item:MeshInstance3D in meshes:
  var local:=workshop.global_transform.affine_inverse()*item.global_transform
  var b:=local*item.get_aabb()
  box=box.merge(b) if box.has_volume() else b
  for k in item.mesh.get_surface_count():
   var data:=item.mesh.surface_get_arrays(k)
   var p:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
   var ix:Variant=data[Mesh.ARRAY_INDEX]
   vertices+=p.size()
   tris+=int((ix.size() if ix is PackedInt32Array and not ix.is_empty() else p.size())/3)
 check(box.position.x> -1.97 and box.end.x<1.97 and box.position.z> -.92 and box.end.z< -.292,
  "tier %d physical props measured fully behind controls inside existing counter" % tier)
 check(box.position.y> .849 and box.end.y<2.03,"tier %d mounted on rear counter/rear wall" % tier)
 check(meshes.size()<=10 and tris<3600,"tier %d restrained material/geometry budget" % tier)
 print("J5_FITOUT tier=%d meshes=%d triangles=%d vertices=%d bounds=%s" % [tier,meshes.size(),tris,vertices,box])
 if tier==5:
  _cabinet(fit,workshop)
 else:
  check(Fit.display_shelf(fit)==null and Fit.display_interaction(fit)==null,"tier %d no false collection interaction" % tier)
 workshop.free()
 return box.size

func _cabinet(fit:Node3D,room:Node3D)->void:
 var shelf:=Fit.display_shelf(fit)
 var pick:=Fit.display_interaction(fit)
 var approach:=fit.get_node_or_null("DisplayApproach") as Marker3D
 check(shelf!=null and pick!=null and approach!=null,"gallery anchors valid and distinct")
 if shelf==null or pick==null or approach==null:return
 var left:=shelf.get_node_or_null("SlotA") as Marker3D
 var right:=shelf.get_node_or_null("SlotB") as Marker3D
 var step:=room.to_local(approach.global_position)
 check(step.z>=.72 and step.z<=1.48 and absf(step.x)<=1.20,"walkable first-person approach under room canopy")
 var eye:=approach.global_position+Vector3.UP*1.42
 check(Vector2(eye.x-pick.global_position.x,eye.z-pick.global_position.z).length()<1.38 and
  _cast(eye,pick.global_position,fit)==Vector3.INF,"clear physical ray to gallery pick anchor")
 check(left!=null and right!=null and left.global_position.distance_to(right.global_position)>.48,
  "cabinet offers actual independent shelf slot mounts")
 for slot:Marker3D in [shelf,left,right]:
  if slot==null:continue
  var hit:=_cast(slot.global_position+Vector3.UP*.032,slot.global_position-Vector3.UP*.016,fit)
  check(hit!=Vector3.INF and absf(hit.y-slot.global_position.y)<.00005,"mount sits on the actual felt deck: "+str(slot.name))

func _run()->void:
 var dimensions:Array[Vector3]=[]
 for tier in range(1,6):
  var tag:=_probe(tier)
  if tier!=3:
   for old in dimensions:
    check(old.distance_to(tag)>.05,"non-recolor structure footprint separation")
   dimensions.append(tag)
 print("J5_FITOUT_RESULT PID=%d passed=%d failed=%d" % [OS.get_process_id(),passed,failed])
 quit(0 if failed==0 else 1)
