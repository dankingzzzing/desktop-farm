extends SceneTree

# Isolated real ranch; no mocks. Player actions go through the shipping input
# handler. Placement in the fixture is derived from J18's actual pen geometry.
const Pose=preload("res://scripts/field_animal_pose.gd")
var farm:Node
var game:Node3D
var field:Node3D
var cam:Camera3D
var checks:=0
var failed:=0
var photos:=false

func _initialize()->void:
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func verify(ok:bool,label:String)->void:
 checks+=1
 if not ok:failed+=1;push_error(label)
 print("J18_ANIMAL ",ok," ",label)

func key(code:Key)->void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.physical_keycode=code
 event.pressed=true
 game._input(event)

func tick(n:int)->void:
 for i in n:field.step(Vector2.ZERO,1./60.)

func frame(actor:Node3D)->bool:
 for dist:float in [1.03,1.22,1.42]:
  for i in 16:
   var p:=Vector2(actor.position.x,actor.position.z)+Vector2.from_angle(float(i)*TAU/16.)*dist
   if not field._clear(p,Vector2(-60.,-50.)):continue
   field.position=Vector3(p.x,field.floor_height(p),p.y)
   field.velocity=Vector2.ZERO
   field._follow_y=field.position.y
   field.avatar.reset_feet()
   game._update_camera()
   var ray:=cam.global_position.direction_to(actor.position+Vector3.UP*actor.height*.55)
   game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
   field.first_person.pitch=-rad_to_deg(asin(ray.y))
   game._update_camera()
   field._update_prompt()
   if field._interactable.get("id",-9)==actor.animal_id and field.encounter.available(actor):return true
 return false

func photo(tag:String)->void:
 if not photos:return
 for i in 2:await process_frame
 await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image()
 verify(not im.is_empty() and im.save_jpg(farm.save_dir.path_join("j18_animal_"+tag+".jpg"),.91)==OK,"real frame "+tag)

func stand_pair(a:Node3D,b:Node3D)->bool:
 var bounds:Rect2=game.world.animal_bounds(a.habitat_key,maxf(a.radius,b.radius))
 for iz in range(1,10):
  for ix in range(1,10):
   var p:=bounds.position+bounds.size*Vector2(float(ix)/10.,float(iz)/10.)
   for i in 8:
    var gap:=Vector2.from_angle(TAU*float(i)/8.)*1.15
    if not bounds.has_point(p+gap) or not game.world.animal_point_clear(a.habitat_key,p,a.radius) or not game.world.animal_point_clear(b.habitat_key,p+gap,b.radius):continue
    if not game.world.animal_segment_clear(a.habitat_key,p,p+gap,.1):continue
    a.position=Vector3(p.x,game.world.animal_floor_height(a.habitat_key,p.x,p.y,a.life_scale)+.025,p.y)
    var q:=p+gap
    b.position=Vector3(q.x,game.world.animal_floor_height(b.habitat_key,q.x,q.y,b.life_scale)+.025,q.y)
    a.visual.rotation.y=atan2(gap.x,gap.y)-.22
    b.visual.rotation.y=atan2(-gap.x,-gap.y)+.22
    if a.spacing.clear(a.position,a.visual.rotation.y,.025) and b.spacing.clear(b.position,b.visual.rotation.y,.025):return true
 return false

func actor(row:Dictionary)->Node3D:return game.residents.get_node("Animal_%d"%int(row.id))

func run()->void:
 print("J18_ANIMAL_PID ",OS.get_process_id())
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  quit(2)
  return
 photos=OS.get_cmdline_user_args().has("--j18-animal-shots") and DisplayServer.get_name()!="headless"
 farm.new_farm(false)
 preload("res://tests/established_farm.gd").prepare(farm)
 var rabbit_a:Dictionary=farm.make_animal("rabbit")
 var rabbit_b:Dictionary=farm.make_animal("rabbit")
 var baby:Dictionary=farm._make_baby("rabbit",-1)
 var duck_row:Dictionary=farm.make_animal("duck")
 var chick_row:Dictionary=farm._make_baby("chick",-1)
 for row in [rabbit_a,rabbit_b,baby,duck_row,chick_row]:farm.animals.append(row)
 farm.weather_mode="sun";farm.weather="sun";farm.minute=700.
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 field=game.field_control;cam=game.world.camera
 for a in game.residents.get_children():a.set_process(false)
 var rabbit:=actor(rabbit_a)
 var peer:=actor(rabbit_b)
 var young:=actor(baby)
 var duck:=actor(duck_row)
 var chick:=actor(chick_row)
 young.data.parent_id=duck.animal_id
 var p:Node3D=young.family_follow.parent_actor()
 verify(is_instance_valid(p) and p.data.type=="rabbit","wrong explicit parent rejected; fallback is adult rabbit")
 rabbit.field_handled=true;peer.field_handled=true
 verify(young.family_follow.parent_actor()==null,"not following held parents or duck")
 rabbit.field_handled=false;peer.field_handled=false
 p=chick.family_follow.parent_actor()
 verify(is_instance_valid(p) and p.data.type=="chicken","chick recognizes poultry zone despite different habitat key")
 var waves:Dictionary={}
 for kind in ["chick","chicken","duck","rabbit"]:
  var peak:=0.
  var hash_sum:=0.
  for j in 121:
   var wig:=Pose.wriggle(float(j)/60.,kind)
   peak=maxf(peak,wig.length());hash_sum+=wig.length()*float(j)
   if j==120:verify(wig==Vector3.ZERO,kind+" fidget settles")
  verify(peak>.025 and peak<.115,kind+" visible bounded cradle response")
  waves[kind]=hash_sum
 verify(absf(waves.rabbit-waves.duck)>.01 and absf(waves.chicken-waves.chick)>.01,"species motion curves differ")

 # Test paired real rig glances without changing hunger/affection/production.
 field.position=Vector3(0.,0.,0.)
 var pair_clear:=stand_pair(rabbit,peer)
 verify(pair_clear,"actual clear rabbit pair")
 if pair_clear:
  for a in [rabbit,peer]:
   a.state="idle";a.state_time=4.;a._pet_time=0.;a.data.hunger=90.;a.data.thirst=90.;a._play("Idle")
   a.attention._cooldown=0.;a.attention._duration=0.;a.attention._startle_left=0.
  var r0:Dictionary=rabbit.data.duplicate(true)
  var seed0:int=rabbit._rng.state
  var pos0:Vector3=rabbit.position
  verify(rabbit.attention._try_social() and rabbit.attention.social_partner==peer and peer.attention.social_partner==rabbit,"mutual same-pen attention")
  rabbit.attention._tick(.48);peer.attention._tick(.48)
  verify(rabbit.attention._offset.length()>.05 and peer.attention._offset.length()>.05,"both live rigs look at one another")
  for i in 150:rabbit.attention._tick(.02);peer.attention._tick(.02)
  verify(rabbit.attention.social_partner==null and peer.attention.social_partner==null,"finite social window")
  verify(rabbit.data==r0 and rabbit._rng.state==seed0 and rabbit.position==pos0,"social does not mint resources or redirect navigation")

 # Enter only through the view button used in shipping UI.
 game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 verify(field.first_person.active,"explicit view button reaches first person")
 var aim:=frame(rabbit)
 verify(aim,"actual reticle finds rabbit in current enclosure")
 if aim:
  var record:Dictionary=rabbit.data.duplicate(true)
  var coins:int=farm.coins
  var inv:Dictionary=farm.inventory.duplicate(true)
  key(KEY_T)
  verify(game.hud.actions.is_open() and field.first_person.active,"T open encounter keeps first-person mode")
  key(KEY_ESCAPE)
  verify(not game.hud.actions.is_open() and field.first_person.active,"Esc closes encounter without view change")
  frame(rabbit)
  key(KEY_F)
  verify(field.held==rabbit and rabbit.field_handled,"F carries live resident")
  if field.held==rabbit:
   var live:=rabbit.get_instance_id()
   tick(29)
   await photo("rabbit_cradle")
   verify(field.held.get_instance_id()==live and field.first_person.active,"carry identity and viewpoint stable")
   key(KEY_F);tick(45)
   verify(field.held==null and not rabbit.field_handled and field.first_person.active,"actual safe release and locked view")
  verify(rabbit.data==record and farm.coins==coins and farm.inventory==inv,"carry/drop does not alter resources")
  if frame(rabbit) and field._interactable.kind=="pet":
   var bond:int=rabbit.data.bond
   key(KEY_E)
   verify(field.first_person.active and int(rabbit.data.bond)>=bond,"E pets same rabbit without switching viewpoint")
 var cow:Node3D
 for a in game.residents.get_children():
  if a.data.type=="cow":cow=a;break
 if is_instance_valid(cow):
  aim=frame(cow);verify(aim,"actual reticle finds cow")
  if aim:
   var record:Dictionary=cow.data.duplicate(true)
   var start:Vector3=cow.position
   key(KEY_F)
   verify(field.held==null,"adult cow cannot be lifted")
   var ev:=InputEventMouseButton.new()
   ev.button_index=MOUSE_BUTTON_LEFT;ev.shift_pressed=true;ev.pressed=true
   game._input(ev)
   verify(not field.arcs.is_empty(),"modified click requests grounded step-away")
   if not field.arcs.is_empty():
    verify(float(field.arcs[0].hop)==0. and field.arcs[0].reaction!="Jump","heavy animal never thrown")
    var max_rise:=0.
    for i in 70:
     tick(1)
     var y:float=game.world.animal_floor_height(cow.habitat_key,cow.position.x,cow.position.z,cow.life_scale)+.025
     max_rise=maxf(max_rise,absf(cow.position.y-y))
     if i==20:await photo("cow_step")
    verify(field.arcs.is_empty() and not cow.field_handled and max_rise<.012,"heavy reaction stays grounded and settles")
    verify(cow.data==record and field.first_person.active,"no damage or payout; viewpoint not steered")

 # Real water geometry: choose two clear swim points from the authored pond.
 var water=game.world.duck_waterways
 var center:Vector2=preload("res://scripts/ranch_layout.gd").POND_CENTRE
 var found:=false
 for i in 16:
  var p0:=center+Vector2.from_angle(float(i)*TAU/16.)*.7
  var p1:=p0+Vector2.from_angle(float(i)*TAU/16.)*.6
  if not water.swimming(p0,duck.radius) or not water.swimming(p1,duck.radius):continue
  if not game.world.animal_point_clear(duck.habitat_key,p0,duck.radius) or not game.world.animal_point_clear(duck.habitat_key,p1,duck.radius):continue
  if not game.world.animal_segment_clear(duck.habitat_key,p0,p1,duck.radius):continue
  duck.position=Vector3(p0.x,game.world.animal_floor_height(duck.habitat_key,p0.x,p0.y,duck.life_scale)+.025,p0.y)
  if not duck.spacing.allows(duck.position,duck.visual.rotation.y):continue
  var old:Vector3=duck.position
  var dest:=Vector3(p1.x,game.world.animal_floor_height(duck.habitat_key,p1.x,p1.y,duck.life_scale)+.025,p1.y)
  duck.visual.rotation.y=atan2(p1.x-p0.x,p1.y-p0.y)
  duck._facing=duck.visual.rotation.y
  duck.state="walk";duck.state_time=8.;duck._set_target(dest)
  for j in 65:duck._process(1./60.)
  var moved:=Vector2(duck.position.x,duck.position.z).distance_to(p0)
  if moved>.06:
   found=true
   verify(water.swimming(Vector2(duck.position.x,duck.position.z),duck.radius*.7),"live duck navigates actual deep water")
   var rig:=duck.visual.find_child("*Skeleton*",true,false) as Skeleton3D
   var swimming_pose:SkeletonModifier3D
   for item in rig.get_children():
    if item.get_script() and item.get_script().resource_path.ends_with("duck_locomotion.gd"):swimming_pose=item;break
   verify(is_instance_valid(swimming_pose),"actual duck paddling modifier retained")
   if is_instance_valid(swimming_pose):
    for j in 45:swimming_pose._process_modification_with_delta(1./60.)
    verify(swimming_pose.swim_blend>.8,"legs blend to swim pose on real rig")
   break
 verify(found,"real pond route moves duck without teleport")
 # Reload swaps animal data Dictionaries, even when IDs and rigs look identical.
 var keep_id:int=rabbit.animal_id
 var before_instance:int=rabbit.get_instance_id()
 verify(farm.save_game() and farm.load_game(false,false),"real hot reload during an active world")
 var live_rabbit:Node3D=game.residents.get_node_or_null("Animal_%d"%keep_id)
 if is_instance_valid(live_rabbit):
  verify(live_rabbit.get_instance_id()!=before_instance and is_same(live_rabbit.data,farm.get_animal(keep_id)),"unchanged-looking resident binds the new save row immediately")
  verify(not field.encounter.available(rabbit),"stale interaction target invalid after restore")
  if frame(live_rabbit):
   key(KEY_F);tick(5)
   verify(field.held==live_rabbit and field.first_person.active,"real F on reloaded live resident")
   key(KEY_F);tick(48)
   verify(field.held==null and not live_rabbit.field_handled,"reloaded animal safely returns to original mode")
  else:verify(false,"aim at live rabbit after actual reload")
 else:verify(false,"reloaded same ID reappears")
 game.queue_free()
 await process_frame
 await process_frame
 print("J18_ANIMAL checks=",checks," failures=",failed)
 quit(int(failed>0))
