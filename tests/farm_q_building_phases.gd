extends SceneTree
## Production scene and real purchases. No image-only mocks, forced art levels,
## or opening the player's save. Standalone forge has no building upgrade.
const L=preload("res://scripts/ranch_layout.gd")
const TYPES={"cattle":"cow","sheep":"sheep","pigs":"pig","rabbits":"rabbit","meadow":"alpaca","poultry":"chicken"}
const SHELTER_PARTS=["RoundedThreshold","SoftCanopy","RoofCrown"]
var farm:Node
var game:Node3D
var world:Node3D
var sites:Node3D
var rules:RefCounted
var checks:=0
var fails:=0
var shelter_sizes:Dictionary={}
var briefs:Dictionary={}

func _initialize()->void:
 print("Q_BUILDING_PHASES_PID ",OS.get_process_id())
 create_timer(145.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,note:String)->bool:
 checks+=1
 if not ok:
  fails+=1
  push_error(note)
 return ok

func find(parent:Node,key:String)->Node:
 return parent.find_child(key,true,false) if is_instance_valid(parent) else null

func variant(id:String)->Node3D:
 return sites.sites[id].variants

func rescan()->void:
 sites.refresh()
 if game.field_control.active:game.field_control.refresh_homestead_bounds()

func shape(node:Node3D)->Dictionary:
 if node==null:return {}
 var pieces:Array[Node]=node.find_children("*","MeshInstance3D",true,false)
 if node is MeshInstance3D:pieces.push_front(node)
 var triangles:=0
 var collapsed:=0
 var hashes:Array[int]=[]
 var limits:=AABB()
 var first:=true
 for m:Node in pieces:
  if not m.is_visible_in_tree() or m.mesh==null:continue
  var part:=m.mesh as Mesh
  var vertices:=part.get_faces()
  var local:Transform3D=node.global_transform.affine_inverse()*m.global_transform
  var bounds:=local*part.get_aabb()
  limits=bounds if first else limits.merge(bounds)
  first=false
  triangles+=vertices.size()/3
  for i in range(0,vertices.size(),3):
   if (vertices[i+1]-vertices[i]).cross(vertices[i+2]-vertices[i]).length_squared()<1e-19:collapsed+=1
  hashes.append(hash([vertices,local]))
 return {"tris":triangles,"bad":collapsed,"shape":hash(hashes),"bounds":limits}

func actual_mesh(node:Node,key:String)->Dictionary:
 var part:=find(node,key) as Node3D
 if not check(is_instance_valid(part) and part.is_visible_in_tree(),"shipping part visible: "+key):return {}
 var info:=shape(part)
 check(info.get("tris",0)>12 and info.get("bad",-1)==0 and part.find_children("*","CollisionObject3D",true,false).is_empty() and not (part is CollisionObject3D),"bounded, non-degenerate, decorative faces: %s (%s)"%[key,info])
 return info

func build(id:String,tier:int)->bool:
 var level:int=rules.level(id)
 var cash:int=farm.coins
 var capacity:int=rules.operations.capacity()
 if not check(level==tier-1 and rules.start(id) and rules.active_job().get("target")==tier,"begin actual paid construction %s %d: %s"%[id,tier,rules.get_block_reason(id)]):return false
 if rules.awaiting_materials() and not check(rules.deliver_materials(),"first cabin materials delivered via real rule"):return false
 var duration:float=rules.active_job().duration
 for sample in [.18,.37,.19]:
  rules.tick(duration*sample)
  rescan()
  check(rules.level(id)==level and farm.coins<cash and rules.operations.capacity()==capacity,"preview/ongoing work does not grant a new tier: "+id)
  if id=="house" and tier==3:
   var annex:=find(variant(id),"WorkshopAnnex")
   var pct:float=rules.progress()
   check(find(annex,"QWorkshopFoundation")!=null,"workshop foundation visible in each built phase")
   check((find(annex,"QWorkshopSashFrame")!=null)==(pct>=.30),"workshop glass frame does not jump in before its phase")
   check((find(annex,"QWorkshopWoodcraftFace")!=null)==(pct>=.66),"workshop closure only mounts face at the late phase")
 rules.tick(duration)
 rescan()
 return check(rules.level(id)==tier and rules.active_job().is_empty(),"finish reversible test copy construction: "+id)

func inspect_shelter(id:String,tier:int)->void:
 var parent:=variant("coop" if id=="poultry" else "barns")
 var skin:=find(parent,"QExterior_"+id)
 if not check(is_instance_valid(skin) and skin.is_visible_in_tree(),"real upgrade outer shell visible: %s %d"%[id,tier]):return
 for i in SHELTER_PARTS.size():
  var piece:Node=find(skin,SHELTER_PARTS[i])
  check(is_instance_valid(piece)==(tier>i),"%s stage_%d appearance is gated by real build completion"%[id,i+1])
  if is_instance_valid(piece):actual_mesh(skin,SHELTER_PARTS[i])
 var model:=shape(skin)
 if shelter_sizes.has(id):
  check(model.tris>shelter_sizes[id].tris and model.shape!=shelter_sizes[id].shape,"adds built geometry, not colour alone: %s %d"%[id,tier])
 shelter_sizes[id]=model
 var type:String=TYPES[id]
 var radius:float=float(farm.CATALOG[type].radius)*L.animal_scale(type)
 var cover:Node3D=world.rain_shelters
 var target:Vector3=cover.target(type,0,radius)
 var original:Rect2=cover.covers[id].rect
 check(original.has_point(Vector2(target.x,target.z)-world.buildings.horizontal(id)) and cover.safely_covered(type,target,radius),"actual rest anchor still sheltered & reachable for "+type)
 var data:Dictionary=L.SHELTERS[id]
 var front:Vector2=data.position+Vector2(0.,float(data.depth)-.25)+world.buildings.horizontal(id)
 check(world.animal_point_clear(type,front,radius),"doorway clear for "+type)

func inspect_warehouse(tier:int)->void:
 var parent:=variant("warehouse")
 check(rules.operations.capacity()==[0,8,24,40][tier],"only stockyard's real level controls storage")
 check((find(parent,"OpenStockyard")!=null)==(tier==0),"outside receiving yard only before start")
 if tier==0:return
 check((find(parent,"TimberCratePortal")!=null)==(tier==1) and (find(parent,"CurvedLoadingPortal")!=null)==(tier>=2) and (find(parent,"SortingCornerWindows")!=null)==(tier==3),"warehouse grades unlock their actual structures, not a different paint")
 var exterior:=actual_mesh(parent,"ThreeGradeWarehouseRoof")
 var roof:Node=find(parent,"ThreeGradeWarehouseRoof")
 if is_instance_valid(roof):check(roof.get_meta("freight_roof_grade",0)==tier,"shared operating warehouse owns just one physical roof for this grade")
 if not exterior.is_empty() and not briefs.get("warehouse",{}).is_empty():check(exterior.shape!=briefs.warehouse.shape and exterior.bounds!=briefs.warehouse.bounds,"successive actual roof envelopes differ in silhouette")
 briefs.warehouse=exterior
 check(find(parent,"DispatchBay")!=null and (find(parent,"SortingAnnex")!=null)==(tier>=3),"warehouse dispatch and sorting rooms have distinct real tiers")
 var work:Node3D=sites.workstations.models.packing
 if not check(work.is_visible_in_tree(),"real packing bench on this grade"):return
 var p:Vector3=work.global_position
 check(sites.hit(p+Vector3(-.277,2.,0),Vector3.DOWN).get("id")=="packing","shipping station survives new carpentry and can be picked")

func move_shelter()->void:
 var layout:RefCounted=world.buildings
 var wing:=find(variant("barns"),"QExterior_cattle") as Node3D
 if not check(is_instance_valid(wing),"cow shelter tier III exists before a real move"):return
 var original_position:=wing.global_position
 var radius:float=float(farm.CATALOG.cow.radius)*L.animal_scale("cow")
 var old_cover:Vector3=world.rain_shelters.target("cow",0,radius)
 var old_area:Rect2=layout.footprint("cattle")
 var destination:=Vector2.INF
 for x in range(-24,33,2):
  for z in range(-26,29,2):
   if layout.check("cattle",Vector2(x,z),game.residents).has("shift"):
    destination=Vector2(x,z)
    break
  if destination.is_finite():break
 if not check(destination.is_finite() and layout.commit("cattle",destination,game).has("shift"),"a certified F9 move succeeds in a disposable farm"):return
 rescan()
 var p:=find(variant("barns"),"QExterior_cattle") as Node3D
 var shift:Vector3=layout.displacement("cattle")
 var rest:Vector3=world.rain_shelters.target("cow",0,radius)
 check(is_instance_valid(p) and p.global_position.is_equal_approx(original_position+shift),"F9 animal exterior moves with the structure exactly once")
 check(layout.footprint("cattle").position.is_equal_approx(old_area.position+destination) and layout.footprint("cattle").size==old_area.size,"actual cow shelter occupancy extent unchanged")
 check(Vector2(rest.x-old_cover.x,rest.z-old_cover.z).is_equal_approx(destination) and world.rain_shelters.safely_covered("cow",rest,radius),"rain/sleep target remains usable at new site, not anchored to old art")
 check(layout.commit("cattle",Vector2.ZERO,game).has("shift"),"restore authored F9 anchor")

func walk_forge()->void:
 var shop:Node3D=world.forge_workshop
 var field:Node3D=game.field_control
 if not field.active:game.toggle_field_mode()
 var first:Vector3=shop.to_global(Vector3(0.,0.,4.36))
 var p:=Vector2(first.x,first.z)
 field.position=Vector3(p.x,field.floor_height(p),p.y);field.velocity=Vector2.ZERO;field.airborne=false
 var ahead:Vector3=shop.global_basis*Vector3(0.,0.,-1.)
 for i in 61:field._move_on_foot(Vector2(ahead.x,ahead.z)*.055,1./60.)
 check(shop.can_use_from(field.position) and field._nearest_interaction().get("kind")=="forge","walk through the actual forge ramp and get E at anvil, not scenery")
 shop.update_walk_view(field.position,true)
 check(not shop._roof.visible,"inside: original walk strips the roof")
 var draft:Dictionary=farm.smithy.draft(farm).duplicate(true)
 var money:int=farm.coins
 field.interact()
 check(game.forge_station.active and shop.camera.is_current() and farm.smithy.draft(farm)==draft and farm.coins==money,"real E opens forge with no charge or draft mutation")
 if game.forge_station.active:game.forge_station.leave()
 shop.update_walk_view(first,false)
 check(not game.forge_station.active and shop._roof.visible and world.camera.is_current(),"exit restores roof and current camera")

func run()->void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.dir_exists_absolute(slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  push_error("Explicitly select a private empty --test --save-dir")
  quit(2);return
 farm.new_farm()
 farm.muted=true;farm.minute=690.
 farm.campaign.state().chapter=3
 farm.coins=9000
 rules=farm.construction
 rules.operations.grant_materials(500,500)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 if not check(is_instance_valid(game) and game.get_script()!=null,"production scene compiles with a live main controller"):
  quit(2);return
 while not game._world_ready:await process_frame
 game.set_process(false)
 world=game.world;sites=world.homestead
 inspect_warehouse(0)
 for zone:String in TYPES:
  check(find(variant("coop" if zone=="poultry" else "barns"),"QExterior_"+zone)==null,"no built shelter dressing in unbuilt plan: "+zone)
 for tier in range(1,4):
  if tier<=2 and not build("fields",tier):break
  if tier>1 and not build("warehouse",tier):break
  if not build("house",tier):break
  if tier==1 and not build("warehouse",tier):break
  inspect_warehouse(tier)
  if not build("barns",tier) or not build("coop",tier):break
  for zone:String in TYPES:inspect_shelter(zone,tier)
  check((find(variant("house"),"QCoveredWorkPorch")!=null)==(tier>=2),"house II adds a real covered work porch")
  if tier==3:
   for id:String in ["QWorkshopFoundation","QWorkshopSashFrame","QWorkshopBuiltRoof","QWorkshopWoodcraftFace","QAnnexWorkbench"]:actual_mesh(variant("house"),id)
  else:check(find(variant("house"),"WorkshopAnnex")==null,"attached workshop is not present at an earlier house tier")
 check(farm.save_game() and farm.load_game(false,false) and rules.level("warehouse")==3 and rules.level("house")==3 and rules.level("barns")==3 and rules.level("coop")==3,"isolated durable settings restore all three paid levels")
 rescan()
 move_shelter()
 walk_forge()
 print("Q_BUILDING_PHASES_RESULT ",checks-fails,"/",checks)
 game.queue_free();await process_frame;await process_frame
 quit(int(fails>0))
