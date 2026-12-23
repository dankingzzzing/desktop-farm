extends SceneTree
## Contract checks supplement, never replace normal first-person visual QA.
const Carpentry=preload("res://scripts/lapidary_carpentry.gd")
const Saw=preload("res://scripts/lapidary_free_saw_rig.gd")
const Domain=preload("res://scripts/lapidary_domain.gd")
var checks:=0
var failures:=0
func expect(ok:bool,msg:String)->bool:
 checks+=1
 if not ok:failures+=1;printerr("J10_WORKSHOP_CHECK_FAIL ",msg)
 return ok
func _initialize()->void:call_deferred("run")
func run()->void:
 var f=root.get_node("Farm");var d:String=f.save_dir
 if not f.test_mode or not d.is_absolute_path() or d==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+d) or not DirAccess.get_files_at(d).is_empty():quit(2);return
 var host:=Node3D.new();root.add_child(host)
 Carpentry.build(host,false,true,true)
 var blade:=host.get_node("Wheel/AbrasiveStone") as MeshInstance3D
 expect(absf(blade.global_position.x-.22)<=.18,"idle wheel physically occupies the real machining zone, not retail")
 expect(absf(blade.mesh.get_aabb().size.x-.005)<.001,"true thin zinc/steel-looking J9 disk retained")
 expect(host.has_node("IdleSawHousing"),"machine casing is individually stowed only when its own rig occupies that seat")
 var rig:=Saw.mount(host)
 var idx:=rig.get_node_or_null("IndexedTurntable") as Node3D
 if expect(is_instance_valid(idx),"physical rotary stage on the active machine"):
  var previous:=idx.basis
  Saw.set_pose(rig,Vector3(1,0,1).normalized(),0,.15,true)
  expect(not idx.basis.is_equal_approx(previous),"turntable indexes with the selected real plane")
  var top:=idx.find_child("TurntableTop",true,false) as MeshInstance3D
  if expect(is_instance_valid(top),"actual solid rotary stage top"):
   var b:=top.global_transform*top.get_aabb()
   expect(absf(b.end.y-Saw.DECK_TOP)<.0006,"rotary stage retains .055 m support contact")
 expect(is_instance_valid(rig.find_child("CoolantFeed",true,false)) and is_instance_valid(rig.find_child("WetReturn",true,false)),"physical supply, catch and drain at workstation")
 expect(is_instance_valid(rig.find_child("GuardSkin",true,false)),"shield has a solid upper arc, not just a see-through cage")
 # Check the real carriage, fixed bar, both rendered rails and flexible line,
 # not flags in the presentation layer.
 var head:=rig.get_node("BladeHead") as Node3D;var rail:=rig.get_node("PlaneTrack") as Node3D
 var home:=head.transform;var track_home:=rail.transform
 Saw.set_receiving_park(rig,.38)
 expect(Vector2(head.position.x,head.position.z).distance_to(Vector2(home.origin.x,home.origin.z))<.0005 and head.position.y>=home.origin.y+.114,"lift clears work before lateral travel")
 Saw.set_receiving_park(rig,1.)
 var parked:=head.transform
 expect(parked.origin.x<-.28 and parked.origin.z<-.20 and head.get_node("Blade").is_visible_in_tree(),"real guarded blade parks behind/left; not hidden")
 expect(not rail.transform.is_equal_approx(track_home),"guide and shroud travel with blade into receiving berth")
 Saw.set_receiving_park(rig,.83);Saw.set_receiving_park(rig,1.)
 expect(parked.is_equal_approx(head.transform),"repeating the reveal does not drift")
 Saw.set_receiving_park(rig,0.)
 expect(head.transform.is_equal_approx(home) and rail.transform.is_equal_approx(track_home),"cancel returns exact longitudinal position and angle")
 var Retail=preload("res://scripts/lapidary_retail_case.gd")
 var q:Dictionary=f.lapidary.stock_view("dew");var ledger:Dictionary=f.lapidary.snapshot()
 var stand:Node3D=Retail.mount(host,Vector3(-1.386,.815,.073))
 Retail.sync(stand,q)
 var sample:=stand.get_node("OfferedSpecimen") as MeshInstance3D
 expect(not str(q.id).is_empty() and sample.visible and sample.get_meta("specimen_id","")==q.id and sample.get_meta("specimen_seed",0)==q.seed,"display uses authoritative offer ID and seed")
 expect(absf(sample.position.y+sample.mesh.get_aabb().position.y-Retail.PIVOT.y)<.0005,"actual raw mesh rests on plinth")
 var tag:=stand.get_node("TicketStand/Quote") as Label3D
 expect(str(q.price) in tag.text and "未鉴定" in tag.text,"real price, no pre-purchase grade")
 var shape:=sample.mesh
 Retail.sync(stand,q);expect(sample.mesh==shape,"unchanged ledger must not regenerate specimen")
 var lamp:=stand.get_node("CabinetLamp") as SpotLight3D
 expect(sample.layers&lamp.light_cull_mask and (lamp.light_cull_mask&1)==0,"warm task light only hits actual sample")
 var no_offer:=q.duplicate();no_offer.id="";no_offer.seed=-1
 Retail.sync(stand,no_offer)
 expect(not sample.visible and sample.mesh==null and not ("未鉴定" in tag.text),"no phantom stock or quote for an empty display")
 expect(f.lapidary.snapshot()==ledger,"rendering and stock lookup never debits or creates a receipt")
 preload("res://scripts/lapidary_hall_tools.gd").fit(host,Vector3(1.34,.815,-2.985),Vector3(-1.34,.815,-2.93))
 var scope:=host.get_node("OpticsInstrument/OpticsBarrel") as MeshInstance3D
 var scope_box:=scope.global_transform*scope.get_aabb()
 expect(scope_box.position.x>1.80 and scope_box.position.z<-2.985,"scope sits beside the real rear reading rest, behind the working face")
 rig.free();host.free()
 var old:=Node3D.new();root.add_child(old);Carpentry.build(old,false,true,false)
 expect(absf(old.get_node("Wheel").position.x+1.13)<.001 and not old.has_node("IdleSawHousing"),"compact legacy counter layout untouched")
 old.free()
 print("RESULT J10_WORKSHOP_ZONES ",checks-failures,"/",checks," PID ",OS.get_process_id())
 quit(int(failures>0))
