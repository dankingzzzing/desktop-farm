extends "res://tests/j18_view_lock.gd"
## Actual built geometry, not just layout constants. Use an isolated test slot.
const J19Layout=preload("res://scripts/ranch_layout.gd")
const J19Verge=preload("res://scripts/j10_creek_verge.gd")
const J19Roads=preload("res://scripts/road_clearance.gd")
const J19Ground=preload("res://scripts/field_junction_cover.gd")
const J19Slip=preload("res://scripts/j19_duck_slipway.gd")
const J19Stream=preload("res://scripts/valley_stream.gd")
var view_dir:=""
var pics:=false

func _photo(filename:String)->void:
 if not pics:return
 await RenderingServer.frame_post_draw
 var err:=root.get_texture().get_image().save_webp(view_dir.path_join(filename),false,.95)
 check(err==OK,"ordinary player viewport saved: "+filename)

func _mesh_height(faces:PackedVector3Array,p:Vector2)->float:
 var hit_h:=-INF
 var ray:=Vector3(p.x,3.,p.y)
 for i:int in range(0,faces.size(),3):
  var hit:Variant=Geometry3D.ray_intersects_triangle(ray,Vector3.DOWN,faces[i],faces[i+1],faces[i+2])
  if hit!=null:hit_h=maxf(hit_h,hit.y)
 return hit_h

func _duck_check(w:Node3D)->void:
 var mesh:=w.get_node_or_null("DuckhouseShoreWalk") as MeshInstance3D
 if not check(is_instance_valid(mesh) and mesh.mesh!=null,"visible gangway is a real game mesh"):return
 var faces:PackedVector3Array=mesh.mesh.get_faces()
 var xf:=mesh.global_transform
 for j:int in faces.size():faces[j]=xf*faces[j]
 var model_gap:=INF;var foot_error:=0.;var dry:=0;var hits:=0;var monotone:=true
 var previous:float=w.duck_slipway.levels[0]
 for i:int in J19Slip.BOARDS:
  var z:=lerpf(J19Slip.start_z(),J19Slip.end_z(),(i+.5)/J19Slip.BOARDS)
  var expected:float=w.duck_slipway.surface(z)
  monotone=monotone and expected<=previous+.00002;previous=expected
  for ratio:float in [-.96,-.72,-.38,0.,.38,.72,.96]:
   var p:=J19Layout.duck_world(Vector2(J19Slip.half_width(z)*ratio,z))
   var y:=_mesh_height(faces,p)
   var land:=J19Ground.height_at(J19Ground._points(w,p),p)
   if not is_finite(y) or not is_finite(land):continue
   hits+=1;model_gap=minf(model_gap,y-land)
   foot_error=maxf(foot_error,maxf(absf(y-w.animal_floor_height("duck",p.x,p.y,1.)),absf(y-w.animal_floor_height("duck",p.x,p.y,.70))))
   if J19Stream.sample(p).x>.01:dry+=1
 check(hits==J19Slip.BOARDS*7 and dry>0,"actual deck and ground hit at every cross section")
 check(model_gap>=.025,"all drawn planks clear actual terrain; minimum %.3f m"%model_gap)
 check(foot_error<.003,"adult and juvenile share the drawn deck; max error %.5f m"%foot_error)
 check(monotone,"continuous graded deck descends into water")
 var previous_height:float=w.duck_slipway.surface(J19Slip.end_z())
 var max_step:=0.
 for j:int in 24:
  var q:=J19Layout.duck_world(Vector2(0.,J19Slip.end_z()+.45*(j+1)/24.))
  var current:float=w.animal_floor_height("duck",q.x,q.y)
  max_step=maxf(max_step,absf(current-previous_height));previous_height=current
 check(max_step<.035,"continuous entry into flotation; %.4f m max foot step"%max_step)
 var lip:=J19Layout.duck_world(Vector2(0.,J19Slip.end_z()))
 check(absf(w.duck_slipway.surface(J19Slip.end_z())-J19Stream.sample(lip).y)<.06,"lip reaches the actual water surface")
 var crossing:=0
 for j:int in 35:
  var q:=J19Layout.duck_world(Vector2(0.,lerpf(J19Slip.start_z()+.02,J19Slip.end_z()+.02,float(j)/34.)))
  if w.animal_point_clear("duck",q,.22):crossing+=1
 check(crossing==35,"duck can traverse the whole centerline at live navigation radius")
 var middle:=J19Layout.duck_world(Vector2(0.,lerpf(J19Slip.start_z(),J19Slip.end_z(),.72)))
 check(not w.duck_waterways.swimming(middle),"standing on the deck does not fold swimming legs")

func run()->void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not flags.has("--save-dir="+slot) or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty():quit(2);return
 pics=flags.has("--shots");view_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pics and (DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(view_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=750.
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control;walk=field.first_person
 var b:Node3D=field.world.creek_crossing
 _duck_check(field.world)
 await settle()
 if not check(b.owner_clear and b.seat_clear and b.seat.is_visible_in_tree(),"established farm has both bridge and its independent bench"):quit(1);return
 var seat:Node3D=b.seat
 var away:=Vector2(seat.global_basis.z.x,seat.global_basis.z.z).normalized()
 var clearance:=INF;var bank:=INF
 for i:int in 17:
  for j:int in 5:
   var v:=seat.to_global(Vector3(lerpf(-.925,.925,i/16.),0.,lerpf(-.315,.28,j/4.)))
   var q:=Vector2(v.x,v.z)
   clearance=minf(clearance,J19Roads.edge_for(q,J19Roads.public_sections()))
   bank=minf(bank,J19Stream.sample(q).x)
 check(clearance>=field.RADIUS+.03,"whole oriented bench leaves a player radius outside the paved road: %.3f m"%clearance)
 check(bank>.30,"bench footprint is on dry firm bank: %.3f m"%bank)
 var front:=J19Verge.SEAT_POINT+away*.80
 check(J19Stream.sample(front).x>.20 and field._clear(front,front),"front interaction stance is dry and clear")
 check(b.blocks_seat(J19Verge.SEAT_POINT,front,field.RADIUS,-INF),"solid bench has real character contact")
 check(not b.blocks_seat(front,J19Verge.SEAT_POINT,field.RADIUS,-INF),"can step away from chair without getting trapped")
 var ray_count:=0
 await physics_frame
 for i:int in 23:
  var at:Vector2=b.centre+b.axis*lerpf(-b.REACH+.03,b.REACH-.03,i/22.)
  var ray:=PhysicsRayQueryParameters3D.create(Vector3(at.x,4.,at.y),Vector3(at.x,-3.,at.y),1)
  var hit:=b.get_world_3d().direct_space_state.intersect_ray(ray)
  if hit.get("collider")==b.body:ray_count+=1
 check(ray_count==23,"all 23 real physics rays hit the bridge deck")
 choose(game.PlayView.FIRST);await settle()
 camera=field.world.camera
 # Left bank profile: ordinary first person, not a debug render target.
 var duck_stand:=J19Layout.duck_world(Vector2(2.65,1.40))
 stand(Vector3(duck_stand.x,0.,duck_stand.y))
 var focus_z:=lerpf(J19Slip.start_z(),J19Slip.end_z(),.56)
 var duck_focus:=J19Layout.duck_world(Vector2(0.,focus_z))
 aim(Vector3(duck_focus.x,field.world.duck_slipway.surface(focus_z),duck_focus.y))
 await _photo("j19-duck-shore-first-person.webp")
 var old_center:=Vector2(-20.55,-6.13)
 var walking:=0
 var route:Array[Vector2]=[Vector2(-20.81,-7.42),old_center,Vector2(-20.34,-5.36)]
 for side:int in 2:
  if side==1:route.reverse()
  var prev:=route[0]
  for part:int in route.size()-1:
   for j:int in 13:
    var p:=route[part].lerp(route[part+1],(j+1)/13.)
    if field._clear(p,prev,field.floor_height(prev)):walking+=1
    prev=p
 check(walking==52,"old chair site and bridge approach are walkable in both directions")
 stand(Vector3(front.x,0.,front.y));aim(seat.to_global(Vector3(0.,.60,.03)))
 check(field._interactable.get("id",0)==field.rest.CREEK_SEAT_ID,"player can point at relocated seat from dry land")
 await _photo("j19-creek-seat-approach.webp")
 key(KEY_E);await settle(3);check(field.rest.active(),"E starts actual seated interaction")
 for i:int in 60:field.step(Vector2.ZERO,1./60.)
 await _photo("j19-creek-seat-view.webp")
 key(KEY_E);await settle(4)
 for i:int in 60:field.step(Vector2.ZERO,1./60.)
 check(not field.rest.active() and game.selected_view==game.PlayView.FIRST,"stand returns to first person without moving into stream")
 # A pre-existing player-owned item in the picnic pocket must not hide the span.
 var owner:bool=b.owner_clear;var active:bool=b.seat_clear
 b._reserve(Rect2(J19Verge.SEAT_POINT-Vector2.ONE*.04,Vector2.ONE*.08))
 check(b.owner_clear and not b.seat_clear,"legacy furniture in new seat pocket cannot disable a bridge")
 b.owner_clear=owner;b.seat_clear=active;b._layers()
 print("J19_CREEK_RESULT ",n-fail,"/",n)
 quit(0 if fail==0 else 1)
