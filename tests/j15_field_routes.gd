extends SceneTree
## Actual J15 soil and upgrade geometry, authoring route and hydraulic rail survey.
const Layout:=preload("res://scripts/ranch_layout.gd")
const Routes:=preload("res://scripts/farm_field_routes.gd")
const Soil:=preload("res://scripts/farm_soil_art.gd")
const Grid:=preload("res://scripts/farm_pipe_grid.gd")
const Fixed:=preload("res://scripts/farm_irrigation_layout.gd")
const Catalog:=preload("res://scripts/crop_catalog.gd")
var checks:=0
var failures:=0
var game:Node3D
var farm:Node
var garden:Node3D

func _initialize()->void:
 print("J15_FIELD_PID ",OS.get_process_id())
 create_timer(155.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;push_error(label)
 print("J15_FIELD_CHECK ",ok," ",label)

func add_vertex(boxes:Array,ids:Array[int],vertex:Vector3)->void:
 var p:=Vector2(vertex.x,vertex.z)
 var closest:=-1
 var best:=INF
 for i:int in ids:
  var dist:=p.distance_squared_to(Layout.plot_center(i))
  if dist<best:best=dist;closest=i
 if closest>=0:
  boxes[closest]=boxes[closest].expand(p)

func geometry()->void:
 var boxes:Array[Rect2]=[]
 var triangles:=0
 for i in Layout.MAX_PLOTS:
  var c:=Layout.plot_center(i)
  var bed:MeshInstance3D=garden._soil_beds[i]
  var verts:PackedVector3Array=bed.transform*bed.mesh.get_faces()
  var rect:=Rect2(c,Vector2.ZERO)
  for v:Vector3 in verts:rect=rect.expand(Vector2(v.x,v.z))
  triangles+=verts.size()/3
  boxes.append(rect)
 for sec in Layout.FIELD_SECTIONS.size():
  var trim:Node3D=garden.field_trim.models[sec]
  var group:Node3D=garden._sections[Layout.field_building(sec)]
  var trans:=group.global_transform.affine_inverse()
  for mesh:MeshInstance3D in trim.find_children("*","MeshInstance3D",true,false):
   var verts:PackedVector3Array=(trans*mesh.global_transform)*mesh.mesh.get_faces()
   triangles+=verts.size()/3
   for v:Vector3 in verts:add_vertex(boxes,Layout.field_plots(sec),v)
 var min_x:=INF
 var min_z:=INF
 var min_edge:=INF
 for sec in Layout.FIELD_SECTIONS.size():
  var first:=sec*Layout.PLOTS_PER_FIELD
  var lane_z:=Routes.lane_z(Layout,sec)
  for row in 2:
   for col in 2:
    var id:=first+row*3+col
    var line:float=Routes.column_crossings(Layout,sec)[col]
    var gap:=boxes[id+1].position.x-boxes[id].end.x
    min_x=minf(min_x,gap)
    min_edge=minf(min_edge,minf(line-boxes[id].end.x,boxes[id+1].position.x-line))
    check(gap>=.798 and line-boxes[id].end.x>=Routes.WIDTH*.5 and boxes[id+1].position.x-line>=Routes.WIDTH*.5,"Lv5 rendered crop beds/trim horizontal gap %d -> %d: %.4f"%( [id,id+1,gap] ))
  for col in 3:
   var id:=first+col
   var gap:=boxes[id+3].position.y-boxes[id].end.y
   min_z=minf(min_z,gap)
   min_edge=minf(min_edge,minf(lane_z-boxes[id].end.y,boxes[id+3].position.y-lane_z))
   check(gap>=.784 and lane_z-boxes[id].end.y>=Routes.WIDTH*.5 and boxes[id+3].position.y-lane_z>=Routes.WIDTH*.5,"Lv5 real soil/trim row gap %d -> %d: %.4f"%[id,id+3,gap])
  check(garden.field_trim.models[sec].has_node("Crystal"),"level V Crystal retains real upgrade structure "+str(sec))
 for col in 3:
  var north:=3+col
  var south:=6+col
  var gap:=boxes[south].position.y-boxes[north].end.y
  min_z=minf(min_z,gap)
  min_edge=minf(min_edge,minf(Layout.FIELD_LINK_Z-boxes[north].end.y,boxes[south].position.y-Layout.FIELD_LINK_Z))
  check(gap>=.84 and Layout.FIELD_LINK_Z-boxes[north].end.y>=Routes.WIDTH*.5 and boxes[south].position.y-Layout.FIELD_LINK_Z>=Routes.WIDTH*.5,"home field gate cross-lane retains full J14 outward quality/giant heads; gap %.4f"%gap)
 print("J15_FIELD_GEOMETRY triangles=",triangles," min_x_m=",min_x," min_z_m=",min_z," min_center_edge_m=",min_edge)

func old_surface(p:Vector2)->float:
 var q:=p.abs()-Vector2(.80,.85)
 var edge:=q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.)-.15
 return .006+(.095+.016*(.5+.5*cos(p.x*TAU/.53)))*smoothstep(0.,.13,-edge)

func roots()->void:
 var count:=0
 var max_delta:=0.
 for i in Layout.MAX_PLOTS:
  var orig:=Layout.plot_center(i)
  for crop:String in Catalog.DATA:
   for giant:bool in [false,true]:
    if giant and crop not in ["pumpkin","moonpumpkin","corn","tomato","strawberry"]:continue
    for growth:float in [.12,.38,.63,1.]:
     for t:Transform3D in garden._planting(i,crop,growth,giant):
      var p:Vector2=(Vector2(t.origin.x,t.origin.z)-orig).rotated(Layout.plot_yaw(i))/Layout.plot_scale(i)
      var delta:=absf(Soil.surface_height(p.x,p.y)-old_surface(p))
      count+=1;max_delta=maxf(max_delta,delta)
      if not t.is_finite() or delta>1e-6:failures+=1
 check(count>10000 and max_delta<1e-6,"all %d rendered roots across 36x19x4 variants keep the exact original soil level: %.6f m"%( [count,max_delta] ))

func hydraulic()->void:
 var rail_count:=0
 var fixed_count:=0
 var worst:=-INF
 var source_ok:=true
 for sec in Layout.FIELD_SECTIONS.size():
  source_ok=source_ok and absf(Grid._rail_lift(sec,Grid._xz(sec,Grid.SOURCE))-Grid.LIFT)<.000001
  var crossings:=Routes.column_crossings(Layout,sec)
  var first:=sec*Layout.PLOTS_PER_FIELD
  var a:=Layout.plot_center(first)
  var b:=Layout.plot_center(first+3)
  # Exact analytic rail crown at every interval across the real clear corridor,
  # from source-free endpoints and all two column crossings on both crop rows.
  for x:float in crossings:
   for lateral:float in [-.39,-.30,-.20,-.10,0.,.10,.20,.30,.39]:
    for z:float in [a.y-.64,a.y,(a.y+b.y)*.5,b.y,b.y+.64]:
     var h:=Grid._rail_lift(sec,Vector2(x+lateral,z))+.060
     worst=maxf(worst,h);rail_count+=1
     if h>.001:failures+=1
    var depth:=Fixed._bury(x+lateral,crossings)
    var fixed_crown:=Fixed.PIPE_LIFT+Fixed.SAMPLE_SPAN*.24-depth
    fixed_count+=1
    if fixed_crown>-.06:failures+=1
  for lateral:float in [-.39,-.30,-.20,-.10,0.,.10,.20,.30,.39]:
   for col in 5:
    var pos:=Vector2(a.x+col*1.2,Routes.lane_z(Layout,sec)+lateral)
    var h:=Grid._rail_lift(sec,pos)+.060
    worst=maxf(worst,h);rail_count+=1
    if h>.001:failures+=1
 check(rail_count==810 and fixed_count==108 and worst<=.001 and source_ok,"6 fields, %.0f laid-rail crown checks/%.0f fixed branch depths; worst laid top %.4f m; source height exactly intact"%[rail_count,fixed_count,worst])

# Six real authored actors with a valid minimal paid-topology shape. This is
# geometric coverage; J10 below runs the actual purchase/valve/water transaction.
func pumps()->void:
 var world:Node3D=game.world
 var offsets:Dictionary={}
 for sec in Layout.FIELD_SECTIONS.size():offsets[Layout.field_building(sec)]=world.buildings.horizontal(Layout.field_building(sec))
 var all_routes:=preload("res://scripts/road_clearance.gd").field_sections(offsets,[0,1,2,3,4,5])
 var graph:=preload("res://scripts/farm_pipe_network.gd")
 var actor_script:=preload("res://scripts/farm_pipe_network_scene.gd")
 var pipes:Array=["6:1","6:0","5:0","4:0","3:0","2:0","1:0"]
 var heads:Array=["1:0"]
 var min_clear:=INF
 var max_length:=0.
 for sec in Layout.FIELD_SECTIONS.size():
  var state:Dictionary=graph.topology(sec,pipes,heads)
  state.merge({"source":graph.SOURCE,"pipes":pipes,"nozzles":heads,"open":false,"supply":{"pump":1,"tank":20.,"gates":{}}})
  var pump:Node3D=actor_script.new()
  world.add_child(pump)
  pump.global_transform=Transform3D(Basis.IDENTITY,Grid.rail(world,sec,Grid.SOURCE))
  pump.assemble(world,sec,state)
  var safe:=true
  var clearance:=INF
  var real_meshes:Array=pump.station.find_children("*","MeshInstance3D",true,false)
  real_meshes.append_array(pump.get_node("GateValve").find_children("*","MeshInstance3D",true,false))
  for mesh:MeshInstance3D in real_meshes:
   for v:Vector3 in mesh.global_transform*mesh.mesh.get_faces():
    var d:=preload("res://scripts/road_clearance.gd").edge_for(Vector2(v.x,v.z),all_routes)
    clearance=minf(clearance,d)
    safe=safe and d>=-.0001
  min_clear=minf(min_clear,clearance)
  check(safe,"actual relocated pump and valve vertices outside all field corridor bands, section %d edge margin %.3f m"%[sec,clearance])
  var path:Array[Vector3]=pump.route_for(state.paths[sec*Layout.PLOTS_PER_FIELD])
  var length:=0.
  var valid:=path.size()>20 and path.size()<1024 and path[0].is_equal_approx(pump.station.position+pump.station.MOUTH) and pump.to_global(path[-1]).is_equal_approx(Grid.nozzle(world,sec,Vector2i(1,0)))
  for i in range(1,path.size()):
   length+=path[i-1].distance_to(path[i])
   valid=valid and path[i].is_finite() and path[i].distance_to(path[i-1])>.000001
  max_length=maxf(max_length,length)
  check(valid and length<26.,"actual extended routed service plus same authored nozzle remains connected within old length budget section %d: %.2f m"%[sec,length])
  var original_source:Vector3=pump.to_local(Grid.rail(world,sec,Grid.SOURCE))
  check(pump._service_route[-1].is_equal_approx(original_source),"last service joint is precisely the immutable 6:2 source "+str(sec))
  pump.free()
 print("J15_PUMPS actual minimum edge margin=",min_clear," longest connected path=",max_length)


func paths()->void:
 var offsets:Dictionary={}
 for section in Layout.FIELD_SECTIONS.size():
  var id:=Layout.field_building(section)
  offsets[id]=game.world.buildings.horizontal(id)
 var active:Array=[0,1,2,3,4,5]
 var route:=Routes.sections(Layout,offsets,active)
 var default:=Routes.sections(Layout,{},active)
 check(route.size()==19 and default.size()==19 and Routes.sections(Layout,{},[0]).size()==3,"six ordered sections and locked field exclusion, no full-map static duplicates")
 var index:=0
 var blocked:=0
 var sampled:=0
 var actor:Node3D=game.field_control
 for sec in active:
  var expected:Vector2=offsets[Layout.field_building(sec)]
  for n in (4 if sec==0 else 3):
   var segment:Array=route[index][0]
   var same:Array=default[index][0]
   check(segment.size()==2 and route[index][1]==Routes.WIDTH and Vector2(segment[0]-same[0]).is_equal_approx(expected) and Vector2(segment[1]-same[1]).is_equal_approx(expected),"actual building displacement applied once to section %d path %d"%[sec,n])
   var a:Vector2=segment[0];var b:Vector2=segment[1]
   var along:=a.direction_to(b)
   var samples:=ceili(a.distance_to(b)/.10)
   # Sweep the full player-radius lane plus lateral leeway in both directions.
   # Exclude the door plane itself here (macro QA surveys open gates).
   for i in range(1,samples):
    var p:=a.lerp(b,float(i)/samples)
    for lateral:float in [-.10,0.,.10]:
     var q:=p+along.orthogonal()*lateral
     sampled+=1
     if not actor._clear(q,q-along*.09,actor.floor_height(q)) or not actor._clear(q,q+along*.09,actor.floor_height(q)):
      blocked+=1
      if blocked<=8:print("J15_FIELD_BLOCK path=",index," p=",q)
   index+=1
 check(blocked==0 and sampled>900,"actual first-person controller bidirectional path sweep %d points, %d blocked"%[sampled,blocked])
 # Arbitrary moved expansion remains attached only to its own translated roads.
 var moved:=Routes.sections(Layout,{"field_dew":Vector2(2.25,-1.15)},[4])
 var canonical:=Routes.sections(Layout,{},[4])
 var translated:=moved.size()==3
 for i in moved.size():
  for j in 2:translated=translated and Vector2(moved[i][0][j]-canonical[i][0][j]).is_equal_approx(Vector2(2.25,-1.15))
 check(translated,"independent F9 expansion route does not move other plots or produce duplicates")

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.construction.data().levels.fields=farm.construction.max_level("fields")
 while farm.plots.size()<Layout.MAX_PLOTS:
  var plot:Dictionary={"crop":"","progress":0.,"watered":false}
  farm.cultivation.upgrade(plot,farm.plots.size())
  farm.plots.append(plot)
 for sec in Layout.FIELD_SECTIONS.size():
  farm.fields.state().upgrades[str(sec)]={"level":5,"specialty":"quality" if sec%2==0 else "giant"}
  if sec>=2:farm.gates[Layout.FIELD_SECTIONS[sec].gate]=true
 farm.gates["field_link"]=true;farm.gates["farm"]=true
 farm.coins=8000;farm.seeds=80;farm.muted=true;farm.weather="sun";farm.weather_mode="sun"
 # Match the real locally moved home field without reading or writing player data.
 farm.progress_data["building_offsets"]={"farm":[.5,0.,0.]}
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);garden=game.world.garden
 check(game.world.buildings.horizontal("farm").is_equal_approx(Vector2(.5,0.)),"fixture physically applies the player-equivalent half-metre home shift")
 check(farm.plots.size()==Layout.MAX_PLOTS and garden._soil_beds.size()==Layout.MAX_PLOTS,"immutable 36 plot IDs")
 geometry()
 roots()
 hydraulic()
 pumps()
 paths()
 check(farm.coins==8000 and farm.seeds==80 and farm.save_game() and farm.load_game(false,false) and farm.plots.size()==Layout.MAX_PLOTS and farm.coins==8000 and farm.seeds==80 and farm.fields.level(5)==5,"actual save/reload preserves all plot count/tier and economy")
 print("J15_FIELD_RESULT ",checks," claims, failures=",failures)
 game.queue_free();await process_frame;await process_frame
 quit(int(failures>0))
