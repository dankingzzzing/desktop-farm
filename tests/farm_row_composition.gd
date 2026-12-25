extends SceneTree

const Layout=preload("res://scripts/ranch_layout.gd")
const Catalog=preload("res://scripts/crop_catalog.gd")
const Art=preload("res://scripts/crop_meshes.gd")
const COUNTS:={"carrot":9,"pumpkin":3,"wheat":48,"corn":6,"tomato":6,"cabbage":8,"strawberry":9,"milk_tea_tree":1,"bread_tree":1,"starberry":4,"moonpumpkin":3,"ember_pepper":6,"dew_mint":9,"wind_bell":6}
var checks:=0
var fails:=0

func check(ok:bool,label:String) -> void:
 checks+=1
 if not ok:
  fails+=1
  push_error(label)

func _initialize() -> void:
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("_run")

func _actual_projections(garden:Node3D,species:String,giant:bool,index:int,detailed:bool) -> Vector3:
 var parts:=Art.parts(species,detailed,giant,3)
 var poses:Array=garden._planting(index,species,1.,giant)
 var center:=Layout.plot_center(index)
 var left_tip:=-INF
 var right_tip:=INF
 var extents:=Vector2.ZERO
 for part:Dictionary in parts:
  var mesh:Mesh=part.mesh
  var points:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  var mat:StandardMaterial3D=mesh.surface_get_material(0)
  var name:String=part.get("key",mat.resource_name if mat else "")
  for j in poses.size():
   var pose:Transform3D=poses[j]
   var plant:=pose.origin
   if species=="carrot" and name in ["MAT_Carrot_petiole","MAT_Carrot_pinna","MAT_Carrot_terminal"]:
    var phase:=.5+.5*sin(plant.x*8.3+plant.z*4.7+j*1.7)
    var collar:=Vector3.UP*.185
    var fan:=Basis(Vector3.FORWARD,(phase-.5)*.49).scaled_local(Vector3(1.04+phase*.31,1.08-phase*.18,1.19-phase*.17))
    pose*=Transform3D(fan,collar-fan*collar)
   pose*=part.transform
   # Project actual leaves and fruit, not outer box corners or just stems.
   for point:Vector3 in pose*points:
    var dx:=point.x-center.x
    var dz:=point.z-center.y
    extents.x=maxf(extents.x,absf(dx))
    extents.y=maxf(extents.y,absf(dz))
    if plant.x<center.x:left_tip=maxf(left_tip,dx)
    else:right_tip=minf(right_tip,dx)
 return Vector3(extents.x,extents.y,right_tip-left_tip)

func check_clearance(garden:Node3D) -> void:
 var largest:=Vector2.ZERO
 var tightest:={}
 for species:String in Catalog.DATA:
  var outer:=Vector2.ZERO
  var middle:=INF
  for index:int in [1,9,Layout.MAX_PLOTS-1]:
   for giant:bool in [false,true]:
    if giant and not species in ["pumpkin","moonpumpkin","corn","tomato","strawberry"]:continue
    for detail:bool in [false,true]:
     var projection:=_actual_projections(garden,species,giant,index,detail)
     outer=outer.max(Vector2(projection.x,projection.y))
     middle=minf(middle,projection.z)
  largest=largest.max(outer)
  if species in ["corn","tomato","ember_pepper"]:
   tightest[species]=snappedf(middle,.001)
   check(middle>.16,species+" mature paired canopies preserve a visible strip, including giants; width "+str(middle))
  # External plot centers are at least 2.40 m apart in x, 2.42 in z.
  # The middle 0.4 m remains open even if similarly wide neighbours face it.
  check(outer.x<1. and outer.y<1.01,species+" mature plants leave external paths; half extent "+str(outer))
 print("FARM_ROW_CANOPY extents=",largest," minimum center gaps=",tightest)


func _soil_top_at(faces:PackedVector3Array,p:Vector3) -> float:
 var from:=Vector3(p.x,p.y+3.,p.z)
 var highest:=-INF
 for i in range(0,faces.size(),3):
  var hit:Variant=Geometry3D.ray_intersects_triangle(from,Vector3.DOWN,faces[i],faces[i+1],faces[i+2])
  if hit!=null:highest=maxf(highest,hit.y)
 return highest

func check_cabbage_rest(garden:Node3D) -> void:
 for j:int in [1,9,Layout.MAX_PLOTS-1]:
  var soil:=PackedVector3Array()
  var planted_bed:Node3D=garden._soil_beds[j]
  if planted_bed is MeshInstance3D and planted_bed.mesh:
   soil.append_array(planted_bed.global_transform*planted_bed.mesh.get_faces())
  for source:MeshInstance3D in planted_bed.find_children("*","MeshInstance3D",true,false):
   soil.append_array(source.global_transform*source.mesh.get_faces())
  check(soil.size()>0 and soil.size()%3==0,"actual soil root has triangles")
  var got_sprouts:=true
  for authored:Transform3D in garden._planting(j,"cabbage",.1,false):
   var pose:Transform3D=garden.beds[j].global_transform*authored
   var surface:=_soil_top_at(soil,pose.origin)
   got_sprouts=got_sprouts and is_finite(surface) and absf(pose.origin.y-surface)<.015
  check(got_sprouts,"cabbage sprouts keep their own surface anchor in bed "+str(j))
  var previous_height:=0.
  for stage in 3:
   var growth:float=[.35,.62,1.][stage]
   var parts:=Art.parts("cabbage",true,false,stage+1)
   var required_foot:float=[.055,.09,.12][stage]
   # The reworked early rosette is flat, not a shrunken mature ball.
   var required_above:float=[.043,.092,.18][stage]
   var smallest_foot:=INF
   var shallowest:=INF
   var deepest:=0.
   var shortest:=INF
   var all_contact:=true
   for authored:Transform3D in garden._planting(j,"cabbage",growth,false):
    var pose:Transform3D=garden.beds[j].global_transform*authored
    var bed_top:=_soil_top_at(soil,pose.origin)
    all_contact=all_contact and is_finite(bed_top)
    var min_x:=INF
    var max_x:=-INF
    var low:=INF
    var high:=-INF
    for part:Dictionary in parts:
     var faces:PackedVector3Array=(pose*part.transform)*part.mesh.get_faces()
     # Measure polygon intersections with the actual soil level at the crown.
     # The spherical heart skimming the dirt alone is not a convincing seat.
     for k in range(0,faces.size(),3):
      var v:=faces[k]
      var u:=faces[k+1]
      var w:=faces[k+2]
      low=minf(low,minf(v.y,minf(u.y,w.y)))
      high=maxf(high,maxf(v.y,maxf(u.y,w.y)))
      for edge:Vector2i in [Vector2i(0,1),Vector2i(1,2),Vector2i(2,0)]:
       var a:=faces[k+edge.x]
       var b:=faces[k+edge.y]
       if (a.y<=bed_top)==(b.y<=bed_top):continue
       var cut_x:=lerpf(a.x,b.x,(bed_top-a.y)/(b.y-a.y))
       min_x=minf(min_x,cut_x)
       max_x=maxf(max_x,cut_x)
    smallest_foot=minf(smallest_foot,maxf(max_x-min_x,0.))
    shallowest=minf(shallowest,bed_top-low)
    deepest=maxf(deepest,bed_top-low)
    shortest=minf(shortest,high-bed_top)
   check(all_contact and is_finite(smallest_foot) and is_finite(shallowest) and is_finite(deepest) and is_finite(shortest) and smallest_foot>required_foot and shallowest>.014 and deepest<.086 and shortest>maxf(required_above,previous_height+.033),
    "cabbage bed %d stage %.2f grounded width %.3f m, no floating or burying the head"%[j,growth,smallest_foot])
   previous_height=shortest
   print("CABBAGE_SOIL_SEAT bed=",j," stage=",growth," min_contact_m=",snappedf(smallest_foot,.001)," soil_overlap_m=",Vector2(shallowest,deepest)," shortest_m=",shortest)

func _run() -> void:
 var farm:=root.get_node("Farm")
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or not ("--save-dir="+slot in OS.get_cmdline_user_args()) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game:Node=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 var garden:Node3D=game.world.garden
 var guard:Dictionary={"coins":farm.coins,"seeds":farm.seeds,"plots":farm.plots.duplicate(true)}
 for species:String in Catalog.DATA:
  for i:int in [1,9,Layout.MAX_PLOTS-1]:
   var full:Array=garden._planting(i,species,1.,false)
   var early:Array=garden._planting(i,species,.36,false)
   check(full.size()==COUNTS[species] and early.size()==full.size(),species+" expected design density")
   check(full==garden._planting(i,species,1.,false),species+" stable")
   var axis:=Layout.plot_center(i)
   var valid:=true
   for j in full.size():
    var a:Transform3D=full[j]
    var b:Transform3D=early[j]
    var relative:=Vector2(a.origin.x,a.origin.z)-axis
    valid=valid and a.is_finite() and a.basis.determinant()>0. and absf(relative.x)<.66 and absf(relative.y)<.64
    valid=valid and is_equal_approx(a.origin.x,b.origin.x) and is_equal_approx(a.origin.z,b.origin.z)
    valid=valid and a.basis.orthonormalized().is_equal_approx(b.basis.orthonormalized())
    if species in ["corn","tomato","ember_pepper"]:valid=valid and absf(relative.x)>.41
   check(valid,species+" stays inside tile, central aisles, orientation unchanged over growth")
   if species in ["pumpkin","moonpumpkin"]:
    var giant:Array=garden._planting(i,species,1.,true)
    check(giant.size()==1 and giant[0]==full[0],species+" giant crown retains main vine anchor")
 # Production render path (not just the placement helper) gives near/far
 # identical plant counts; density never changes with display distance.
 var i:=1
 for species:String in Catalog.DATA:
  farm.plots[i].merge({"crop":species,"progress":.8,"giant":false,"variant":"plain"},true)
  garden.refresh()
  var near:Node=garden.beds[i].get_node_or_null("CropDetailNear")
  var far:Node=garden.beds[i].get_node_or_null("CropDetailFar")
  check(near!=null and far!=null and near.get_child_count()>0 and far.get_child_count()>0 and near.get_child(0).multimesh.instance_count==COUNTS[species] and far.get_child(0).multimesh.instance_count==COUNTS[species],species+" both detail meshes use actual display plant count")
 check_clearance(garden)
 check_cabbage_rest(garden)
 farm.plots[i]=guard.plots[i]
 check(farm.coins==guard.coins and farm.seeds==guard.seeds,"plant pictures do not consume coins or seeds")
 print("FARM_ROW_COMPOSITION ",checks-fails,"/",checks," PID=",OS.get_process_id())
 game.queue_free();await process_frame;await process_frame;quit(int(fails>0))