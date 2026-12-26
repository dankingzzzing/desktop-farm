extends "res://tests/j15_field_routes.gd"
## J17 reuses the numerical J15 mesh/rail/test fixtures but places every
## owner on the migrated half-metre horizontal offset of the actual save.
## A dedicated empty test slot is mandatory. No main-save access.
const Land:=preload("res://scripts/compact_land.gd")
const Roads:=preload("res://scripts/road_clearance.gd")
const Network:=preload("res://scripts/farm_pipe_network.gd")
const Migration:=preload("res://scripts/j15_layout_migration.gd")

func _initialize()->void:
 print("J17_FIELD_PID ",OS.get_process_id())
 create_timer(220.).timeout.connect(func():quit(90))
 call_deferred("run")

func contract()->void:
 var xs: Array[float]=[]
 var zs: Array[float]=[]
 var unique:={}
 var box:=Layout.FARM_RECT
 for section in 6:
  var parcel:=Layout.field_rect(section)
  box=box.merge(parcel)
  for index:int in Layout.field_plots(section):
   var canonical:=Layout.plot_center(index)
   check(not unique.has(canonical) and parcel.has_point(canonical) and Layout.field_for_plot(index)==section,"persistent crop identity %d lies in its actual parcel"%index)
   unique[canonical]=true
   if canonical.x not in xs:xs.append(canonical.x)
   if canonical.y not in zs:zs.append(canonical.y)
  for cell:String in ["1:0","3:0","5:0","1:4","3:4","5:4"]:
   var mapped:=Network.outlet_plot(section,cell)
   var p:=Grid._xz(section,Network.position(cell))
   var crop:=Layout.plot_center(mapped)
   check(is_equal_approx(p.x,crop.x) and is_equal_approx(absf(p.y-crop.y),Grid.PAD_OFFSET),"durable source graph outlet still maps to crop "+str(mapped))
 xs.sort();zs.sort()
 var precise:=xs.size()==6 and zs.size()==6
 if precise:
  for i in 6:
   precise=precise and is_equal_approx(xs[i],float([11.,14.,17.,22.,25.,28.][i])) and is_equal_approx(zs[i],float([-2.,1.,4.6,8.4,12.,15.][i]))
 check(unique.size()==36 and precise,"true six by six X/Z centre grid")
 check(box.size.is_equal_approx(Vector2(19.6,19.6)) and is_equal_approx(xs[5]-xs[0],zs[5]-zs[0]),"equal fence and crop envelope")
 var mirror:=box.get_center()
 for p:Vector2 in unique:
  var vertical:=false
  var horizontal:=false
  for q:Vector2 in unique:
   vertical=vertical or q.is_equal_approx(Vector2(2.*mirror.x-p.x,p.y))
   horizontal=horizontal or q.is_equal_approx(Vector2(p.x,2.*mirror.y-p.y))
  check(vertical and horizontal,"both reflection axes retain a bed")
 var distinct:=Routes.sections(Layout,{},[1,4])
 check(distinct.size()==2 and is_equal_approx(Routes.WIDTH,.80) and is_equal_approx(Routes.PIPE_CROSSING_WIDTH,1.24),"two individual courts, narrow real working lanes and intact buried cover")

func terrain()->void:
 var main:Dictionary=Land.data().main
 var patch:Dictionary=Land._field_extension(main.outline)
 var vertices:Array=patch.vertices
 var faces:Array=patch.triangles
 var outline:=PackedVector2Array()
 for v:Array in patch.outline:outline.append(Vector2(v[0],v[1]))
 var positive:=true
 var area:=0.
 for face:Array in faces:
  var a:=Vector2(vertices[face[0]][0],vertices[face[0]][1])
  var b:=Vector2(vertices[face[1]][0],vertices[face[1]][1])
  var c:=Vector2(vertices[face[2]][0],vertices[face[2]][1])
  var signed:float=(b-a).cross(c-a)*.5
  positive=positive and signed>0.
  area+=signed
 check(positive and faces.size()==10586 and absf(area-487.059)<.04,"watertight positive terrain triangles; no overlapping main surface")
 var mesh_node:MeshInstance3D=game.world.ground_root.find_child("FieldExtensionGround",false,false)
 check(is_instance_valid(mesh_node) and mesh_node.mesh.get_faces().size()==faces.size()*3,"actual Godot terrain uses this mesh, not merely land containment")
 var actual:=Geometry2D.triangulate_polygon(outline)
 check(not actual.is_empty(),"stitched outline including old north-bank seam is a simple polygon")
 var missing:=0
 # All physical bed corner points including the common 0.5 m shift, and the
 # two east utility structures' actual reserve footprints.
 for x_shift:float in [0.,.5]:
  for index in 36:
   var c:=Layout.plot_center(index)+Vector2(x_shift,0)
   for corner:Vector2 in [Vector2(-.85,-.81),Vector2(.85,-.81),Vector2(-.85,.81),Vector2(.85,.81)]:
    var sample:=c+corner
    if not Geometry2D.is_point_in_polygon(sample,outline):missing+=1
 for utility:Rect2 in [Rect2(31.35,-2.60,2.10,2.40),Rect2(31.35,12.0,2.30,2.40)]:
  for c:Vector2 in [utility.position,utility.end,Vector2(utility.position.x,utility.end.y),Vector2(utility.end.x,utility.position.y)]:
   if not Geometry2D.is_point_in_polygon(c,outline):missing+=1
 check(missing==0,"288 bed corners and eight east utility corners within actual contiguous desktop terrain")

func approaches()->void:
 var offsets:Dictionary={}
 for id:String in Migration.FIELD_OWNERS:offsets[id]=game.world.buildings.horizontal(id)
 var work:=Routes.sections(Layout,offsets,[0,1,2,3,4,5])
 var all:=Roads.field_sections(offsets,[0,1,2,3,4,5])
 check(all.size()>work.size()+6,"external gate-to-gate and nursery approaches are actually generated")
 var actor:Node3D=game.field_control
 var blocked:=0
 var tested:=0
 for r:Array in all.slice(work.size()):
  var line:Array=r[0]
  for span in line.size()-1:
   var a:Vector2=line[span]
   var b:Vector2=line[span+1]
   var axis:=a.direction_to(b)
   var steps:=ceili(a.distance_to(b)/.065)
   if steps<=1:continue
   for i in range(0,steps+1):
    var p:=a.lerp(b,float(i)/steps)
    for lateral:float in [-.12,0.,.12]:
     var q:=p+axis.orthogonal()*lateral
     tested+=1
     if not actor._clear(q,q-axis*.085,actor.floor_height(q)) or not actor._clear(q,q+axis*.085,actor.floor_height(q)):
      blocked+=1
      if blocked<10:print("J17 approach blocked ",q)
 var d:=Vector2(.5,0)
 var common:Dictionary={}
 for id:String in Migration.FIELD_OWNERS:common[id]=d
 check(tested>750 and blocked==0,"actual first-person bidirectional approach samples: %d, blocked: %d"%[tested,blocked])
 check(absf(Roads.edge_for(Vector2(20.,9.9),all)+Routes.LINK_WIDTH*.5)<.035,"1.00m dedicated central circulation inside the existing 2.40m physical aisle")
 var moved:=common.duplicate()
 moved["field_sun"]=Vector2(2.25,1.5)
 var displaced:=Roads.field_sections(moved,[0,1,2,3,4,5])
 check(displaced.size()<all.size(),"moved field retains local lanes but drops unsafe external corridor")

# Check physical boundary ownership, not just the route image. Both starting
# plots deliberately move as a compound, but interact as separate courts.
func enclosures()->void:
 var actor:Node3D=game.field_control
 var gates:Node3D=game.world.gates
 var identities:Array[String]=[]
 for sec in 6:
  var id:=Layout.field_gate(sec)
  var owner:=Layout.field_building(sec)
  var shift:Vector2=game.world.buildings.horizontal(owner)
  var rect:=Layout.field_rect(sec)
  rect.position+=shift
  check(actor.pens.has(id) and Rect2(actor.pens[id]).is_equal_approx(rect),"collision rectangle matches the visible enclosure "+id)
  check(id not in identities,"independent entrance identity "+id)
  identities.append(id)
  var entries:Array=gates.entries.filter(func(g:Dictionary)->bool:return g.zone==id)
  check(entries.size()==1,"exactly one gate-"+id)
  if entries.size()!=1:continue
  var gate:Dictionary=entries[0]
  var p:Vector2=Layout.field_gate_point(sec)+shift
  var expected:Vector2=Vector2(gate.centre.x,gate.centre.z)
  check(gate.building==owner and gate.section==sec and expected.is_equal_approx(p),"actual gate matches court position and preserved F9 "+id)
  var outside:Vector2=p-Vector2(.42,0.)
  var opened:float=gate.open
  gate.open=0.;gates._pose(gate)
  check(not actor._gate_clear(id,p) and not actor._clear(p,outside,actor.floor_height(p)),"shut gate physically bars entry "+id)
  gate.open=1.;gates._pose(gate)
  check(actor._gate_clear(id,p) and actor._clear(p,outside,actor.floor_height(p)),"open gate physically admits player "+id)
  for other:Dictionary in gates.entries:
   if other.zone!=id:check(not actor._gate_clear(other.zone,p),"no gate alias beside "+id+"/"+other.zone)
  gate.open=opened;gates._pose(gate)
 var first:Rect2=actor.pens["farm"];var second:Rect2=actor.pens["field_link"]
 var cross_x:float=first.get_center().x
 check(is_equal_approx(second.position.y-first.end.y,1.40) and not first.intersects(second),"real independent starter enclosures")
 for pair:Array in [[Vector2(cross_x,first.end.y),Vector2(cross_x,first.end.y+.43)],[Vector2(cross_x,second.position.y),Vector2(cross_x,second.position.y-.43)]]:
  var edge:Vector2=pair[0];var from:Vector2=pair[1]
  check(not actor._clear(edge,from,actor.floor_height(edge)),"solid boundary blocks old unfenced internal shortcut")
 var mid:Vector2=Vector2(cross_x,(first.end.y+second.position.y)*.5)
 check(actor._clear(mid,mid-Vector2(.08,0.),actor.floor_height(mid)),"clear external path between two starter sections")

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
 var offsets:Dictionary={}
 for id:String in Migration.FIELD_OWNERS:offsets[id]=[.5,0.,0.]
 farm.progress_data[Migration.SAVE_KEY]=offsets
 farm.progress_data[Migration.KEY]=Migration.VERSION
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);garden=game.world.garden
 for id:String in Migration.FIELD_OWNERS:check(game.world.buildings.horizontal(id).is_equal_approx(Vector2(.5,0.)),"restored common physical shift "+id)
 contract()
 terrain()
 geometry()
 roots()
 hydraulic()
 pumps()
 paths()
 approaches()
 enclosures()
 check(farm.coins==8000 and farm.seeds==80 and farm.save_game() and farm.load_game(false,false) and farm.plots.size()==Layout.MAX_PLOTS and farm.coins==8000 and farm.seeds==80 and farm.fields.level(5)==5,"actual save/reload preserves plot count and levels, seed stock and economy")
 print("J17_SQUARE_RESULT ",checks," claims, failures=",failures)
 game.queue_free();await process_frame;await process_frame
 quit(int(failures>0))
