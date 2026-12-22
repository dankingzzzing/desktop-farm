extends SceneTree
## Shared collision dimensions + live field route. Always uses a disposable
## directory, and runs headless unless launched by the private QA harness.
const Foot=preload("res://scripts/lapidary_workshop_footprint.gd")
var radius:=.245
const Tier=preload("res://scripts/lapidary_workshop_tier.gd")
var shop_script:GDScript
const CANDIDATES:=[Vector2(-4,19),Vector2(-8,18),Vector2(3,21),Vector2(10,23),Vector2(21,24),Vector2(31,13),Vector2(31,19)]
var n:=0
var bad:=0
var farm:Node
var game:Node3D
var walk:Node3D
var shop:Node3D

func _initialize()->void:
 print("J5_FOOTPRINT_PID ",OS.get_process_id())
 create_timer(105.).timeout.connect(func():quit(91))
 call_deferred("run")

func ck(ok:bool,label:String)->bool:
 n+=1
 if not ok:
  bad+=1
  push_error("J5_FOOTPRINT_FAIL "+label)
 return ok

func eq(a:Rect2,b:Rect2)->bool:
 return a.position.distance_to(b.position)<.00002 and a.size.distance_to(b.size)<.00002

func near(a:Vector2,b:Vector2,r:float=.035)->bool:
 return a.distance_to(b)<r

func local(world:Vector3)->Vector2:
 var q:=shop.to_local(world)
 return Vector2(q.x,q.z)

func flat(local_xz:Vector2)->Vector2:
 var p:=shop.to_global(Vector3(local_xz.x,0.,local_xz.y))
 return Vector2(p.x,p.z)

func stand(local_xz:Vector2)->void:
 var p:=flat(local_xz)
 walk.position=Vector3(p.x,walk.floor_height(p),p.y)
 walk.airborne=false
 walk.velocity=Vector2.ZERO
 walk.avatar.reset_feet()

func move_to(target:Vector2,step_m:float=.063,limit:int=88)->void:
 var goal:=flat(target)
 for _i in limit:
  var origin:=Vector2(walk.position.x,walk.position.z)
  var delta:=goal-origin
  if delta.length()<.012:return
  walk._move_on_foot(delta.limit_length(step_m),1./60.)

func pure()->void:
 ck(shop_script.CANDIDATES==CANDIDATES,"exact seven original sites, original ordering")
 ck(Foot.COUNTER==Rect2(-1.97,-.92,3.94,1.36),"exact original counter clearance")
 for site:Vector2 in CANDIDATES:
  var area:=Foot.reservation(site)
  ck(eq(area,Rect2(site-Vector2(2.17,1.96),Vector2(4.34,3.10))) and eq(area,shop_script.reservation(site)),"native reservation unchanged "+str(site))
  for tier in range(1,6):
   var world:=Foot.world_rects(site,tier)
   var rects:=Foot.solid_rects(tier)
   var local_posts:=Foot.front_post_rects(tier)
   ck(world.size()==(1 if tier<4 else 3) and rects.size()==world.size() and local_posts.size()==world.size()-1,"blockers exact count "+str(tier))
   for i in world.size():
    var r:=rects[i]
    var mirror:=Rect2(site-r.end,r.size)
    ck(eq(world[i],mirror) and area.encloses(world[i]),"all solids stay inside same reserve")
    var clear:=not r.grow(radius).intersects(Rect2(-1.2,.73,2.4,.85))
    ck(clear,"protected aisle at real movement radius")
   if tier>=4:
    ck(absf(local_posts[0].get_center().x+local_posts[1].get_center().x)<.00001,"aligned mirrored post footprints")
    ck(local_posts[0].get_center().y==local_posts[1].get_center().y,"symmetric front cover")

func world_fixture()->void:
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=9999
 farm.muted=true
 farm.weather="sun"
 farm.weather_mode="sun"
 farm.minute=735.
 var first:Dictionary=farm.lapidary.snapshot()
 first["workshop"]=Tier.tier_record(1)
 farm.lapidary.setup(farm,first)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 if not game.field_control.active:game.toggle_field_mode()
 walk=game.field_control
 shop=game.world.lapidary_workshop
 if not ck(is_instance_valid(shop) and shop.placed,"placed on real land"):return
 var origin:Vector3=shop.global_position
 var site:int=int(farm.progress_data.get("lapidary_site",-1))
 if not ck(site>=0 and site<=shop_script.FORGE_SITE_ID,"chosen position is a valid old or facing-forge site"):return
 var at:=Vector2(origin.x,origin.z)
 var expected_site:Vector2=shop_script.FORGE_FACING_AT if site==shop_script.FORGE_SITE_ID else CANDIDATES[site]
 ck(at.is_equal_approx(expected_site),"absolute chosen candidate matches save preference")
 var starting:=walk.position
 for tier in range(1,6):
  if tier>1:
   var keep:=walk.position
   var balance:int=farm.coins
   var quoted:Dictionary=farm.lapidary.workshop_upgrades()
   if not ck(farm.lapidary.workshop_upgrade(tier-1),"actual upgrade "+str(tier)):return
   await process_frame
   ck(walk.position.is_equal_approx(keep) and shop.global_position.is_equal_approx(origin),"actual upgrade never moves walker or station")
   ck(farm.coins==balance-int(quoted.price),"upgrade charged exactly the quoted action once")
  ck(farm.lapidary.workshop_tier()==tier and farm.progress_data.lapidary_site==site,"native selected tier and position "+str(tier))
  _check_blockers(tier,at)
  _check_forecourt(tier)
  _check_walk(tier)
  if tier in [1,3,5]:
   await _check_camera(Vector2i(1280,800),tier)
   await _check_camera(Vector2i(900,600),tier)
 ck(starting.is_finite(),"starting feet from intact main world")
 _occupied_sites(site)
 # Use the actual atomic upgrade slot to prove old/new fields survive restore.
 ck(farm.load_game(false,false) and farm.lapidary.workshop_tier()==5 and farm.progress_data.lapidary_site==site,"V reloaded at same saved site")
 var legacy:Dictionary=farm._save_data()
 legacy.lapidary.erase("workshop")
 ck(farm._write_save(legacy,farm.SaveSlot.MAIN,true) and farm.load_game(false,false),"original-shaped legacy slot reloads")
 ck(farm.lapidary.workshop_tier()==3 and farm.progress_data.lapidary_site==site and shop.global_position.is_equal_approx(origin),"legacy defaults to original III without relocating site")
 print("J5_SITE at=",at," local_spawn=",local(walk.position)," preferred=",site)

func _check_forecourt(tier:int)->void:
 var court:=shop.find_child("LapidaryForecourt",true,false) as Node3D
 if tier<4:
  ck(not is_instance_valid(court),"lower tier has no forecourt overrides")
  return
 if not ck(is_instance_valid(court) and court.visible,"upper tier physically has a forecourt"):return
 ck(court.find_children("*","CollisionObject3D",true,false).is_empty(),"stone and moss add no collision objects")
 var march:=court.get_node_or_null("QuarziticThreshold") as MeshInstance3D
 if not ck(is_instance_valid(march), "actual low threshold stone mesh"):return
 var bounds:=Foot.reservation(Vector2(shop.global_position.x,shop.global_position.z),shop.global_rotation.y)
 var nodes:Array[Node]=court.find_children("*","MeshInstance3D",true,false)
 var rises:=Vector2(INF,-INF)
 for node in nodes:
  var mesh:=node as MeshInstance3D
  var stone:=mesh==march
  if not ck(mesh.mesh.get_surface_count()==1,"small batched terrain overlay"):continue
  var arrays:Array=mesh.mesh.surface_get_arrays(0)
  var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var conforms:=vertices.size()>30 and vertices.size()<1400
  for p in vertices:
   var world:=mesh.to_global(p)
   var rise:=world.y-float(game.world.walk_height_at(world.x,world.z))
   conforms=conforms and bounds.has_point(Vector2(world.x,world.z)) and rise>=.0035 and rise<(.015 if stone else .029)
   if stone:rises=Vector2(minf(rises.x,rise),maxf(rises.y,rise))
  ck(conforms,"every visible overlay vertex follows real terrain within original reserved ground")
 print("J5_FORECOURT ",tier," meshes=",nodes.size()," stone_relief_mm=",rises*1000.)

func _check_blockers(tier:int,at:Vector2)->void:
 var expected:=Foot.world_rects(at,tier,shop.global_rotation.y)
 var actual:Array=shop.solid_rects()
 ck(actual.size()==expected.size(),"actual station advertises exact authored blockers")
 if actual.size()!=expected.size():return
 for i in expected.size():
  var r:=expected[i]
  ck(eq(r,actual[i]),"station collider mirrors source "+str(i))
  var wanted:=r.grow(radius)
  var entries:=0
  for solid:Dictionary in walk.solids:
   if eq(solid.rect,wanted):entries+=1
  ck(entries==1,"FieldControl has one collider (expanded exactly once) "+str(i))
 var posts:=Foot.front_post_rects(tier)
 for j in posts.size():
  var marker:="J5FrontPostLeft" if j==0 else "J5FrontPostRight"
  var model:=shop.find_child(marker,true,false) as MeshInstance3D
  if not ck(is_instance_valid(model) and model.visible,marker+" actual grounded structure"):continue
  var aabb:=model.get_aabb()
  var lower:=Vector2(INF,INF)
  var upper:=Vector2(-INF,-INF)
  for i in 8:
   var q:=local(model.to_global(aabb.get_endpoint(i)))
   lower=lower.min(q)
   upper=upper.max(q)
  ck(eq(Rect2(lower,upper-lower),posts[j]),marker+" actual mesh world bounds equal shared rectangle")

func _check_walk(tier:int)->void:
 stand(Foot.FRONT_LOCAL)
 ck(shop.is_near(walk.position),"legacy walk-up point still accepted")
 move_to(Foot.VISIT_LOCAL)
 ck(near(local(walk.position),Foot.VISIT_LOCAL) and shop.is_near(walk.position),"walked into covered front area without touching collision (IV/V)")
 if tier>=4:
  var y:=shop.to_local(walk.position).y
  var contact:=_overhead(Foot.VISIT_LOCAL,y)
  ck(is_finite(contact) and contact-y>=1.90,"actual roof geometrically over inner aisle, ≥1.90m headroom")
 move_to(Vector2(1.17,Foot.VISIT_LOCAL.y))
 ck(near(local(walk.position),Vector2(1.17,Foot.VISIT_LOCAL.y)),"side travel to appraisal bay")
 move_to(Foot.VISIT_LOCAL)
 move_to(Vector2(0.,.2))
 var stop:=local(walk.position)
 ck(stop.y>=Foot.COUNTER.end.y+radius-.024 and stop.y<.84,"real collision stops at old worktop, cannot cross")
 move_to(Vector2(0.,1.87))
 ck(near(local(walk.position),Vector2(0.,1.87)),"walk back out through same open front")
 for post:Rect2 in Foot.front_post_rects(tier):
  var center:=post.get_center()
  stand(center+Vector2(0.,.46))
  move_to(center-Vector2(0.,.12))
  var halt:=local(walk.position)
  ck(halt.y>=post.end.y+radius-.024 and halt.y<post.end.y+radius+.105,"walker cannot pass through real front post "+str(center.x))
  # If a revision spawns a collider around an existing character, the normal
  # previous-inside collision rule permits outward egress without teleport.
  stand(center)
  move_to(center+Vector2(0.,.50))
  ck(near(local(walk.position),center+Vector2(0.,.50)),"existing occupant may step out; never shoved/relocated")

func _overhead(xz:Vector2,feet:float)->float:
 var answer:=INF
 var from:=Vector3(xz.x,feet+.17,xz.y)
 for node in shop.find_children("*","MeshInstance3D",true,false):
  var shape:=node as MeshInstance3D
  if not shape.is_visible_in_tree() or not shape.mesh:continue
  var inv:=shop.global_transform.affine_inverse()*shape.global_transform
  var b:=inv*shape.get_aabb()
  if xz.x<b.position.x or xz.x>b.end.x or xz.y<b.position.z or xz.y>b.end.z:continue
  var tris:=shape.mesh.get_faces()
  for i in range(0,tris.size(),3):
   var land:Variant=Geometry3D.ray_intersects_triangle(from,Vector3.UP,inv*tris[i],inv*tris[i+1],inv*tris[i+2])
   if land is Vector3:
    answer=minf(answer,land.y)
 return answer

func _check_camera(size_:Vector2i,tier:int)->void:
 root.size=size_
 await process_frame
 stand(Foot.VISIT_LOCAL)
 var before:=walk.position
 var previous:=root.get_camera_3d()
 walk.interact()
 if not ck(walk.lapidary_desk.is_open(),str(size_)+" E still opens old desk tier "+str(tier)):return
 await process_frame
 var lens:=root.get_camera_3d()
 var aim:=shop.to_global(Vector3(-.18,.99,.32))
 var frame:=root.get_visible_rect()
 ck(lens!=previous and not lens.is_position_behind(aim) and frame.has_point(lens.unproject_position(aim)),str(size_)+" stock point visible from actual old desk lens")
 walk.lapidary_desk.close()
 ck(root.get_camera_3d()==previous and walk.position.is_equal_approx(before),str(size_)+" closing restores exact feet and lens")

func _occupied_sites(site:int)->void:
 var props:Array=farm.progress_data.get("decor",[]).duplicate(true)
 var blocked:=props.duplicate(true)
 for a:Vector2 in CANDIDATES+[shop_script.FORGE_FACING_AT]:blocked.append({"key":"crate","x":a.x,"z":a.y})
 farm.progress_data["decor"]=blocked
 var probe:=shop_script.new() as Node3D
 game.world.add_child(probe)
 for a:Vector2 in CANDIDATES+[shop_script.FORGE_FACING_AT]:ck(not probe._vacant(game.world,a),"decor protects exact candidate "+str(a))
 var rect_n:int=game.world.buildings._obstacles.size()
 probe.build(game.world)
 ck(not probe.placed and not probe.visible and probe.solid_rects().is_empty(),"all occupied: hidden shop with NO phantom collision")
 ck(farm.progress_data.lapidary_site==site and farm.progress_data.decor==blocked and game.world.buildings._obstacles.size()==rect_n,"all occupied: no clearing scenery, overwriting site or adding blockers")
 probe.free()
 farm.progress_data["decor"]=props

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 shop_script=load("res://scripts/lapidary_workshop.gd")
 var walk_script:GDScript=load("res://scripts/field_control.gd")
 if not shop_script.can_instantiate() or not walk_script.can_instantiate():quit(5);return
 radius=float(walk_script.RADIUS)
 pure()
 if not args.has("--pure-footprint"):await world_fixture()
 print("J5_FOOTPRINT_RESULT ",n-bad,"/",n," pure=",args.has("--pure-footprint"))
 quit(1 if bad else 0)