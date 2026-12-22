extends SceneTree
const Atelier=preload("res://scripts/lapidary_atelier_j7.gd")
const Fit=preload("res://scripts/lapidary_workshop_fitout.gd")
const Foot=preload("res://scripts/lapidary_workshop_footprint.gd")
const Markers:=[Vector3(-1.431,1.046,.472),Vector3(.82,1.055,.45),Vector3(.46,1.054,.45),Vector3(1.185,1.054,.45),Vector3(-.155,1.547,-.329)]
var checks:=0
var failures:=0

func test_(valid:bool,label:String)->void:
 checks+=1
 if not valid:failures+=1;printerr("J7_ATELIER_FAIL ",label)

func hit(m:MeshInstance3D,a:Vector3,b:Vector3)->bool:
 var vertices:=m.mesh.get_faces()
 for i in range(0,vertices.size(),3):
  if Geometry3D.segment_intersects_triangle(a,b,vertices[i],vertices[i+1],vertices[i+2])!=null:return true
 return false

func _initialize()->void:
 call_deferred("go")

func go()->void:
 for tier in range(1,6):
  var h:=Node3D.new()
  root.add_child(h)
  var shape:=Foot.solid_rects(tier)
  var start:=Time.get_ticks_usec()
  var r:=Atelier.build(h,tier)
  var elapsed:=Time.get_ticks_usec()-start
  test_(Atelier.build(h,tier)==r and h.get_child_count()==1,"no duplicate mount")
  var lights:=r.find_children("*","Light3D",true,false)
  test_(lights.size()==1 and lights[0].light_cull_mask==Atelier.DECOR_LIGHT and not lights[0].shadow_enabled,"single restricted light")
  test_(r.find_children("*","CollisionObject3D",true,false).is_empty() and Foot.solid_rects(tier)==shape,"unchanged movement and interaction volume")
  var pieces:=r.find_children("*","MeshInstance3D",true,false)
  var triangles:=0
  var bounds:=AABB()
  for part:MeshInstance3D in pieces:
   triangles+=part.mesh.get_faces().size()/3
   var box:=part.get_aabb()
   bounds=bounds.merge(box) if bounds.has_volume() else box
   test_((part.layers & 1)!=0 and (part.layers & Atelier.DECOR_LIGHT)!=0 and not (part.layers & (1<<17)),"normal camera+private lamp; no specimen layer")
  test_(triangles<1900 and pieces.size()<=(8 if tier>=4 else 7),"small stationary art budget")
  test_(bounds.position.x>=-1.97 and bounds.end.x<=1.97 and bounds.position.z>=-.92 and bounds.end.z<.52 and bounds.end.y<2.03,"within old counter surface and below the existing front roof")
  for point:Vector3 in Markers:
   for dx:float in [-.16,0.,.16]:
    var eye:=Vector3(point.x+dx,1.62,1.25)
    var clear:=true
    for part:MeshInstance3D in pieces:
     if hit(part,eye,point):clear=false;break
    test_(clear,"no new triangle blocks real station: %d %s" % [tier,point])
  if tier==5:
   var fit:=Fit.build(h,5)
   var shelf:=Fit.display_shelf(fit)
   test_(shelf!=null and shelf.has_node("SlotA") and shelf.has_node("SlotB"),"existing shelf mounts")
   if "--integrated" in OS.get_cmdline_user_args():
    var glass:MeshInstance3D=fit.get_node_or_null("DisplayCabinet/SideGlass")
    test_(glass!=null and glass.material_override is StandardMaterial3D and glass.material_override.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA,"genuine fitted transparent sides")
    if glass!=null:
     var panes:=glass.mesh.get_faces()
     var left:=false;var right:=false
     for p:Vector3 in panes:
      if absf(p.x)<.49:test_(false,"no front glass over saved pieces");break
      if p.x<0.:left=true
      else:right=true
     test_(left and right,"physical glazed sides on both flanks")
  print("J7_ATELIER tier=",tier," meshes=",pieces.size()," tris=",triangles," bounds=",bounds," build_us=",elapsed)
  h.free()
 var m:=Atelier.cabinet_glass()
 test_(m.albedo_color.a<.3 and m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA,"clear side panes")
 print("J7_ATELIER_RESULT pid=",OS.get_process_id()," passed=",checks-failures,"/",checks)
 quit(int(failures>0))
