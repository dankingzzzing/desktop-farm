extends Node3D

# Try directly across the forge approach after restoring built and paved plots.
# Retain all legacy fallback plots and their original orientation when blocked.
const Cleave=preload("res://scripts/lapidary_cleave.gd")
const Art = preload("res://scripts/lapidary_carpentry.gd")
const Jade=preload("res://scripts/lapidary_jade_recipe.gd")
const Rough = preload("res://scripts/lapidary_rough_v1.gd")
const Mineral = preload("res://scripts/lapidary_mineral_field_v1.gd")
const Study = preload("res://scripts/lapidary_mineral_study.gd")
const FreeSaw = preload("res://scripts/lapidary_free_saw_session.gd")
const Finishing = preload("res://scripts/lapidary_finish_session.gd")
const PieceArt := preload("res://scripts/lapidary_free_piece_art.gd")
const Tiers := preload("res://scripts/lapidary_workshop_tiers.gd")
const Footprint := preload("res://scripts/lapidary_workshop_footprint.gd")
const Hall := preload("res://scripts/lapidary_craft_hall.gd")
const FarmLayout := preload("res://scripts/ranch_layout.gd")
const Forecourt := preload("res://scripts/lapidary_workshop_forecourt.gd")
const Fitout := preload("res://scripts/lapidary_workshop_fitout.gd")
const AtelierJ7 := preload("res://scripts/lapidary_atelier_j7.gd")
const Plans := preload("res://scripts/lapidary_workshop_plans.gd")
const MarketIntake := preload("res://scripts/lapidary_market_intake.gd")
const Exchange := preload("res://scripts/lapidary_exchange_session.gd")
const STOCK_AT := Vector3(-.18,.978,.32)
const OAK_TOP := .8525
# World anchors are in hall-local metres. All existing compact homesteads keep legacy transforms.
const FRONT_DROP := -.0375
const GALLERY_SHIFT := Vector3(-1.56, -.0375, -2.95)
const POLISH_SHIFT := Vector3(1.12, -.0375, -3.005)
const RetailCase=preload("res://scripts/lapidary_retail_case.gd")
var retail_case:Node3D
var storage_stone:MeshInstance3D
var storage_tag:Label3D
var appraisal_tab:Node3D
const CANDIDATES := [Vector2(-4,19),Vector2(-8,18),Vector2(3,21),Vector2(10,23),Vector2(21,24),Vector2(31,13),Vector2(31,19)]
# The forge ramp apron ends at x=6.80. Leave an unclaimed safety verge
# at the existing path and align the centre of both entries at z=14.45.
const FORGE_FACING_AT := Vector2(4.15,FarmLayout.FORGE_CENTER.y)
const COMPACT_FACING_AT := Vector2(4.43,FarmLayout.FORGE_CENTER.y)
const FORGE_FACING_YAW := PI*.5
const FORGE_SITE_ID := 7 # Existing save slots 0–6 stay unchanged.
const COUNTER := Rect2(-1.97,-.92,3.94,1.36)
const LOT_COLORS := {"dew":Color("66d5c4"),"apricot":Color("ffb166"),"violet":Color("b78be3")}
var placed := false
var large_hall:=false
var _site_reserve:=Rect2()
var live_piece:Node3D
var cabinet_piece:Node3D
var wheel:Node3D
var inspection_light:SpotLight3D
var mineral_study:Node3D
var free_saw:Node3D
var finishing:Node3D
var plans:Node3D
var intake:Node3D
var settlement:Node3D
var collection_ready:=false
var _archive_stamp:=""
var workflow_step:="左侧料架选料"
var architecture:Node3D
var fitout:Node3D
var built_tier:=3
var pulse:Tween
var last_phase:=""
var land:Node3D
var _last_visual:Dictionary={}

func build(world:Node3D)->void:
 name="LapidaryWorkshop"
 set_meta("batchable",false)
 land=world
 var choices:Array=CANDIDATES.duplicate()
 var preferred:int=int(Farm.progress_data.get("lapidary_site",-1))
 if preferred in range(CANDIDATES.size()):
  choices.erase(CANDIDATES[preferred]);choices.push_front(CANDIDATES[preferred])
 choices.push_front(COMPACT_FACING_AT)
 choices.push_front(FORGE_FACING_AT)
 for at:Vector2 in choices:
  var expanded:=at==FORGE_FACING_AT
  if not _vacant(world,at,expanded):continue
  var facing:=expanded or at==COMPACT_FACING_AT
  var rect:=Hall.reserve_at(at,FORGE_FACING_YAW) if expanded else reservation(at)
  position=world.ground_position(at);rotation.y=FORGE_FACING_YAW if facing else PI
  placed=true;large_hall=expanded;_site_reserve=rect
  if large_hall:
   # Keep a stable single level above existing soil; never flatten/rewrite
   # the player's ground. The front ramp ties to the real landscape.
   var floor_y:=position.y
   for x in 11:
    for z in 10:
     var p:=to_global(Vector3(lerpf(Hall.DECK.position.x,Hall.DECK.end.x,x/10.),0.,lerpf(Hall.DECK.position.y,Hall.DECK.end.y,z/9.)))
     floor_y=maxf(floor_y,world.walk_height_at(p.x,p.z))
   global_position.y=floor_y+.009
  Farm.progress_data["lapidary_site"]=FORGE_SITE_ID if facing else CANDIDATES.find(at)
  world.buildings.reserve_fixed(rect)
  break
 if not placed:hide();return
 Art.build(self,false,true,large_hall)
 if large_hall:
  for n in get_children():
   if n is Node3D:n.position.y+=FRONT_DROP
 _mount_live_tier(Farm.lapidary.workshop_tier())
 mineral_study=Study.new()
 add_child(mineral_study)
 mineral_study.install()
 free_saw=FreeSaw.new();add_child(free_saw);free_saw.install(self)
 finishing=Finishing.new();add_child(finishing);finishing.install(self)
 plans=Plans.new();add_child(plans);plans.install(self)
 inspection_light=preload("res://scripts/lapidary_inspection_lamp.gd").install(self)
 live_piece=Node3D.new();live_piece.name="CurrentStock";add_child(live_piece)
 cabinet_piece=Node3D.new();cabinet_piece.name="LastAppraisal";add_child(cabinet_piece)
 wheel=get_node("Wheel")
 intake=MarketIntake.new();add_child(intake);intake.install(self)
 settlement=Exchange.new();add_child(settlement);settlement.install(self)
 if large_hall:
  for n:Node3D in [mineral_study,free_saw,plans,live_piece,cabinet_piece,intake]:
   n.position.y+=FRONT_DROP
  # The six reference pieces are educational, not stock. Their old counter
  # origin now belongs to the real saw. Put their stand on the existing
  # green comparison felt under the loupe; its physical markers follow it.
  mineral_study.position+=Vector3(.92,.0875,.11)
  finishing.position=POLISH_SHIFT
  settlement.position=GALLERY_SHIFT
  # Entry points mark the customer's edge of each physical worktop, rather than
  # reusing the three overlapping J7 nameplates in the middle of the island.
  settlement.entry.position.x=.13
  finishing.entry.position.x=-.04
  preload("res://scripts/lapidary_hall_tools.gd").fit(self,POLISH_SHIFT+Finishing.OAK_AT,GALLERY_SHIFT+Exchange.OAK_AT)
  retail_case=RetailCase.mount(self,MarketIntake.OAK_AT+Vector3.UP*FRONT_DROP)
  _install_aisle_controls()
  # Flush to the true fascia (rear board z=-2.735; front lip z=.527).
  # Target and lettering remain coincident even when the desk moves.
  var tools=preload("res://scripts/lapidary_hall_tools.gd")
  tools.fascia(free_saw.entry,Vector3(.82,.797,.536),"切割")
  tools.fascia(finishing.entry,Vector3(-.04,.802,.278),"打磨")
  tools.fascia(appraisal_tab,Vector3(1.99,.7645,-2.727),"透光鉴定")
 if Farm.get("lapidary")!=null:
  Farm.lapidary.updated.connect(_sync)
  _sync()

static func reservation(at:Vector2)->Rect2:
 if at==FORGE_FACING_AT:return Hall.reserve_at(at,FORGE_FACING_YAW)
 return Footprint.reservation(at,FORGE_FACING_YAW if at==COMPACT_FACING_AT else PI)

func installed_reservation()->Rect2:return _site_reserve

func floor_height(point:Vector2,terrain:float)->float:
 if not large_hall or not _site_reserve.has_point(point):return terrain
 var loc:=to_local(Vector3(point.x,global_position.y,point.y))
 if Hall.DECK.has_point(Vector2(loc.x,loc.z)):return maxf(terrain,global_position.y)
 var blend:=Hall.ramp_distance(loc.x,loc.z)
 if blend<=0.:return terrain
 var tip:=to_global(Vector3(loc.x,0.,Hall.RAMP_END))
 var ground:float=land.walk_height_at(tip.x,tip.z)+.005
 return maxf(terrain,lerpf(ground,global_position.y,blend))

func mount_maquette(parent:Node3D,tier:int)->void:
 if large_hall:
  Art.build(parent,false,true,true)
  for n in parent.get_children():
   if n is Node3D:n.position.y+=FRONT_DROP
  preload("res://scripts/lapidary_hall_tools.gd").fit(parent,POLISH_SHIFT+Finishing.OAK_AT,GALLERY_SHIFT+Exchange.OAK_AT)
  var body:=Node3D.new();body.name="HallPreview";parent.add_child(body)
  Hall.build(body,tier,null) # The tabletop model never queries farm height.
 else:
  Art.build(parent,tier==3,true)
  if tier!=3:Tiers.mount(parent,tier)
 if tier!=3:
  var furnishings:=Fitout.build(parent,tier)
  if large_hall:
   var cab:=furnishings.get_node_or_null("DisplayCabinet") as Node3D
   if is_instance_valid(cab):cab.position+=GALLERY_SHIFT+Vector3(.36,0,.36)
 AtelierJ7.build(parent,tier,false) # The miniature has no extra point light.

func _mount_live_tier(tier:int)->void:
 if is_instance_valid(architecture) and built_tier==tier:return
 for old in [architecture,fitout]:
  if is_instance_valid(old):
   remove_child(old);old.queue_free()
 built_tier=tier
 architecture=Node3D.new()
 architecture.name="WorkshopExterior"
 architecture.set_meta("workshop_tier",tier)
 add_child(architecture)
 if large_hall:
  Hall.build(architecture,built_tier,land)
 elif built_tier==3:Art.build(architecture,true,false)
 else:Tiers.mount(architecture,built_tier)
 # Ground-fit paving belongs to the installed compact site.
 if not large_hall and built_tier>=4:Forecourt.mount(architecture,land,built_tier)
 fitout=Fitout.build(self,built_tier) if built_tier!=3 else null
 if large_hall and is_instance_valid(fitout):
  var cab:=fitout.get_node_or_null("DisplayCabinet") as Node3D
  if is_instance_valid(cab):cab.position+=GALLERY_SHIFT+Vector3(.36,0,.36)
  var mark:=fitout.get_node_or_null("DisplayApproach") as Node3D
  if is_instance_valid(mark):mark.position+=GALLERY_SHIFT+Vector3(.36,0,.36)
 AtelierJ7.build(architecture,built_tier)
 AtelierJ7.bind_receivers(self,fitout)
 var field:=land.get_parent().get_node_or_null("FieldFarmer") if is_instance_valid(land.get_parent()) else null
 if is_instance_valid(field) and field.has_method("refresh_solids"):field.refresh_solids()

func can_stand_for_tier(tier:int,feet:Vector3,radius:float)->bool:
 var at:=Vector2(global_position.x,global_position.z)
 for rect in _collision_for_tier(at,tier):
  if rect.grow(radius).has_point(Vector2(feet.x,feet.z)):return false
 return true

func _vacant(w:Node3D,at:Vector2,expanded:=false)->bool:
 var area:=Hall.reserve_at(at,FORGE_FACING_YAW) if expanded else reservation(at)
 if Farm.yard.overlaps(area):return false
 for prop:Dictionary in Farm.progress_data.get("decor",[]):
  var margin:float=Farm.journey.DECOR.get(prop.get("key",""),{}).get("radius",.4)
  if area.grow(margin).has_point(Vector2(prop.x,prop.z)):return false
 for id in w.buildings.sites:
  for rect:Rect2 in w.buildings.sites[id].parts:
   if w.buildings.translated_rect(id,rect).intersects(area):return false
 for rect:Rect2 in w.buildings._obstacles:
  if area.intersects(rect):return false
 for rect:Rect2 in w.buildings.clearance_rects():
  if area.intersects(rect):return false
 var lo:=INF;var hi:=-INF
 for ix in 6:
  for iz in 5:
   var p:=area.position+area.size*Vector2(ix/5.,iz/4.)
   if w.buildings.yard_space(p,.17,false)!="":return false
   var h:float=w.walk_height_at(p.x,p.y);lo=minf(lo,h);hi=maxf(hi,h)
 return hi-lo<=.42

func approach_point()->Vector3:
 var p:=to_global(Vector3(0,0,1.48))
 p.y=floor_height(Vector2(p.x,p.z),land.walk_height_at(p.x,p.z))
 return p

func interaction_point()->Vector3:return to_global(Vector3(0,1.03,.49))

func saw_entry_point()->Vector3:
 return free_saw.entry_point() if is_instance_valid(free_saw) else Vector3.INF

func finish_entry_point()->Vector3:
 return finishing.entry_point() if is_instance_valid(finishing) else Vector3.INF

func plan_entry_point()->Vector3:
 return plans.entry_point() if is_instance_valid(plans) else Vector3.INF

func intake_entry_point()->Vector3:
 return intake.entry_point() if is_instance_valid(intake) else Vector3.INF

func settlement_entry_point()->Vector3:
 return settlement.entry_point() if is_instance_valid(settlement) else Vector3.INF

func archive_target_bounds()->AABB:
 if not collection_ready or not is_instance_valid(settlement):return AABB()
 var displayed:MeshInstance3D=settlement.archive_mesh()
 if not is_instance_valid(displayed) or not displayed.is_visible_in_tree():return AABB()
 # Both the portable lower shelf and the permanent gallery use the shown object's
 # transformed bounds. The player aims at the stone, not a hidden shelf marker.
 var box:=displayed.global_transform*displayed.get_aabb()
 return box.grow(.022) if box.has_volume() else AABB()

func archive_entry_point()->Vector3:
 var box:=archive_target_bounds()
 return box.get_center() if box.has_volume() else Vector3.INF

func active_lapidary_station()->Node3D:
 if is_instance_valid(intake) and intake.is_open():return intake
 if is_instance_valid(settlement) and settlement.is_open():return settlement
 if is_instance_valid(plans) and plans.is_open():return plans
 if is_instance_valid(finishing) and finishing.is_open():return finishing
 if is_instance_valid(free_saw) and free_saw.is_open():return free_saw
 return null

func inspection_point()->Vector3:return to_global(Vector3(1.05,1.05,.37))

func _install_aisle_controls()->void:
 # Storage is a ledger-backed rack, not a second raw piece or a second shop.
 storage_stone=MeshInstance3D.new();storage_stone.name="RegisteredRawRack";add_child(storage_stone)
 storage_tag=Label3D.new();storage_tag.name="RawWarehouseTag";add_child(storage_tag)
 storage_tag.position=Vector3(-2.39,1.035,-2.69);storage_tag.font_size=40;storage_tag.pixel_size=.0017
 storage_tag.modulate=Color("f5e2bb");storage_tag.outline_size=5
 appraisal_tab=Node3D.new();appraisal_tab.name="LoupeAppraisalEntry";add_child(appraisal_tab)
 appraisal_tab.position=Vector3(1.99,.951,-2.67)
 var panel:=MeshInstance3D.new();var slab:=BoxMesh.new();slab.size=Vector3(.30,.105,.045)
 panel.mesh=slab;var lacquer:=StandardMaterial3D.new();lacquer.albedo_color=Color("496863");panel.material_override=lacquer
 appraisal_tab.add_child(panel)
 var label:=Label3D.new();label.text="透光鉴定";label.font_size=32;label.pixel_size=.00165
 label.position.z=.025;label.modulate=Color("ffefd0");appraisal_tab.add_child(label)
func storage_entry_point()->Vector3:return storage_tag.global_position if is_instance_valid(storage_tag) else Vector3.INF
func appraisal_entry_point()->Vector3:return appraisal_tab.global_position if is_instance_valid(appraisal_tab) else Vector3.INF
func storage_note()->String:
 var r:Dictionary=Farm.lapidary.snapshot()
 var item:Dictionary=r.get("specimen",{})
 if item.is_empty() or r.get("phase","empty")=="empty":return "原石仓 · 当前没有待加工原石；前台看料并购买后入账。"
 # Disk stores cuts, not generated child meshes. Replay only on explicit E.
 var pieces:Dictionary={}
 if not r.get("saw",{}).get("history",[]).is_empty():
  pieces=Farm.lapidary.saw_view().get("pieces",{})
 return "原石仓 · %s · 种号 %s · %s"%[str({"dew":"溪露翡翠","apricot":"杏辉原石","violet":"紫影原石"}.get(r.get("lot",""),r.get("lot",""))),str(item.get("seed","—")),("保管切件 %d"%pieces.size()) if not pieces.is_empty() else "整料在册"]
func is_near(feet:Vector3)->bool:
 if not placed or not is_visible_in_tree():return false
 var p:=to_local(feet)
 if large_hall and absf(p.x)<2.95 and p.z>=-2.56 and p.z<=-1.34 and absf(p.y)<.52:return true
 return absf(p.x)<=1.95 and p.z>=.57 and p.z<=1.96 and absf(p.y)<.52

func solid_rects()->Array[Rect2]:
 var result:Array[Rect2]=[]
 if placed:result=_collision_for_tier(Vector2(global_position.x,global_position.z),built_tier)
 return result

func _collision_for_tier(at:Vector2,tier:int)->Array[Rect2]:
 if not large_hall:return Footprint.world_rects(at,tier,global_rotation.y)
 var result:Array[Rect2]=[Footprint.aligned_rect(at,Footprint.COUNTER,global_rotation.y)]
 for rect:Rect2 in Hall.wall_rects():
  result.append(Footprint.aligned_rect(at,rect,global_rotation.y))
 return result

func _sync()->void:
 _mount_live_tier(Farm.lapidary.workshop_tier())
 var stored:Dictionary=Farm.lapidary.snapshot()
 if is_instance_valid(retail_case):RetailCase.sync(retail_case,Farm.lapidary.stock_view("dew"))
 update_piece(stored)
 if is_instance_valid(settlement):
  var stamp:=PackedStringArray([str(fitout.get_instance_id()) if is_instance_valid(fitout) else "portable"])
  # Archive records and their IDs are immutable; a saw/finish checkpoint does not
  # require replaying the collected pieces or invalidating the current shelf.
  for row:Dictionary in stored.get("portfolio",{}).get("records",[]):
   stamp.append(str(row.id)+":"+str(row.disposition))
  var key:="|".join(stamp)
  if _archive_stamp!=key:
   _archive_stamp=key
   settlement.mark_ready(true)

func update_piece(raw_receipt:Dictionary)->void:
 if not is_instance_valid(live_piece):return
 # The raw snapshot is detached already; only isolate fields retained for display.
 var receipt:=raw_receipt.duplicate()
 var saw:Dictionary=receipt.get("saw",{})
 var finish:Dictionary=receipt.get("finish",{})
 var portfolio:Dictionary=receipt.get("portfolio",{})
 collection_ready=false
 for row:Dictionary in portfolio.get("records",[]):
  if row.get("disposition","")=="collect":
   collection_ready=true
   break
 var finished_steps:int=finish.get("history",[]).size()
 receipt.erase("saw")
 receipt.erase("finish")
 receipt.erase("portfolio")
 if finished_steps>0:receipt["finished_steps"]=finished_steps
 if not saw.get("history",[]).is_empty():
  receipt["saw_piece"]=str(saw.get("selected",""))
 var eligible:bool=receipt.get("phase","")=="rough" and int(receipt.get("specimen",{}).get("version",-1)) in [1,2,3,4,5]
 var active_finish:bool=finished_steps>0 or not finish.get("draft",{}).is_empty()
 workflow_step=_workflow_tip(str(receipt.get("phase","")),eligible,saw,finish)
 if is_instance_valid(free_saw):free_saw.mark_owned(eligible and not active_finish)
 if is_instance_valid(finishing):finishing.mark_ready(eligible and not saw.get("history",[]).is_empty() and saw.get("draft",{}).is_empty())
 if is_instance_valid(appraisal_tab):appraisal_tab.visible=finishing._available
 if is_instance_valid(storage_tag):storage_tag.text="原石仓  ·  "+("空" if receipt.get("phase","empty")=="empty" else "在册")
 if receipt==_last_visual:return
 var previous_lot:=str(_last_visual.get("lot",""))
 var state:=str(receipt.get("phase","empty"));var lot:=str(receipt.get("lot",""))
 var face:=str(receipt.get("face",""))
 var play:=state=="cut" and last_phase=="rough" and previous_lot==lot and is_instance_valid(desk_lens) and is_inside_tree() and DisplayServer.accessibility_should_reduce_animation()!=1
 finish_cut_preview()
 _clear_cut_tool()
 _last_visual=receipt.duplicate(true)
 for parent:Node3D in [live_piece,cabinet_piece]:
  for child in parent.get_children():parent.remove_child(child);child.queue_free()
 var specimen:Dictionary=receipt.get("specimen",{})
 var seed:=_specimen_seed(specimen)
 if state=="rough":
  if receipt.has("saw_piece"):
   var view:Dictionary=Farm.lapidary.finish_view() if finished_steps>0 else Farm.lapidary.saw_view()
   var shard:=MeshInstance3D.new()
   shard.name="SelectedFreeCutPiece"
   shard.mesh=PieceArt.mesh(view.get("active",{}),seed,lot,view.get("facet",{}))
   var box:=shard.get_aabb()
   shard.position=Vector3(Cleave.ROUGH.x,Cleave.ROUGH.y-.10-box.position.y,Cleave.ROUGH.z)
   if large_hall and int(specimen.get("version",1))==5:
    shard.position=_rest_on_real_saw(box)
   live_piece.add_child(shard)
  else:_mount_stock(live_piece,lot,seed,true,int(specimen.get("version",1)))
 elif state=="cut":
  Cleave.mount_cut(live_piece,lot,face,true,seed)
  Cleave.pose(live_piece,face,0. if play else 1.)
 # The inventory observation keeps a reference to the exact mesh of the current
 # physical stone, not a regenerated asset, a fake count or a grantable duplicate.
 if is_instance_valid(storage_stone):
  storage_stone.mesh=null;storage_stone.material_override=null
  if state=="rough" and live_piece.get_child_count()>0:
   var src:=live_piece.get_child(0) as MeshInstance3D
   if is_instance_valid(src) and src.mesh!=null:
    storage_stone.mesh=src.mesh;storage_stone.material_override=src.material_override
    var bound:=storage_stone.get_aabb()
    storage_stone.position=Vector3(-2.27-bound.get_center().x,.855-bound.position.y,-3.04-bound.get_center().z)
 var last:Dictionary=receipt.get("last",{})
 if not last.is_empty():
  var archived:Dictionary=receipt.get("specimens",{}).get(last.lot,{}).get(last.face,{})
  Cleave.mount_last(cabinet_piece,str(last.lot),str(last.face),_specimen_seed(archived))
 if play:
  pulse=create_tween()
  pulse.tween_method(_pose_cut.bind(face),0.,1.,Cleave.DURATION)
  pulse.tween_callback(finish_cut_preview)
 last_phase=state

func _workflow_tip(phase:String,eligible:bool,saw:Dictionary,finish:Dictionary)->String:
 if phase=="empty":return "左侧实体料架选料"
 if not eligible:return "原手记查看旧工件"
 if finish.get("certified",false):return "已鉴定 · 右侧办理收藏或出售"
 if not saw.get("draft",{}).is_empty():return "自由切割工位继续本刀"
 if not saw.get("history",[]).is_empty():return "已切件 · 到磨抛鉴定工位"
 return "已买原石 · 到自由切割工位"

func _specimen_seed(specimen:Dictionary)->int:
 return int(specimen.get("seed",-1))

func _mount_stock(parent:Node3D,lot:String,seed:int,on_saw:bool,version:int=1)->void:
 if seed<0:
  Art.stock(parent,Cleave.ROUGH if on_saw else STOCK_AT,Color("8e8270"),false,lot)
  return
 var profile:=Jade.profile(seed,lot,version) if version>=2 else Rough.profile(seed,lot)
 var shell:=MeshInstance3D.new()
 shell.name="RoughSpecimen"
 shell.mesh=Jade.mesh(profile) if version>=2 else Rough.mesh(profile)
 shell.material_override=Jade.material(profile,0) if version>=2 else Mineral.material(seed,lot,profile.extent,0)
 var bounds:AABB=profile.aabb
 parent.add_child(shell)
 if on_saw and large_hall and version==5 and parent==live_piece:
  shell.position=_rest_on_real_saw(shell.get_aabb())
  shell.set_meta("specimen_seed",seed);shell.set_meta("specimen_id",str(_last_visual.get("specimen",{}).get("id","")))
 else:shell.position=Cleave.specimen_rough_origin(profile) if on_saw else Vector3(STOCK_AT.x,OAK_TOP-bounds.position.y,STOCK_AT.z)

func _rest_on_real_saw(bounds:AABB)->Vector3:
 # Local to CurrentStock, whose Y offset already accounts for FRONT_DROP.
 # Centroid in X/Z, lowest triangle in Y; does not change the piece's frame,
 # identity, geometry or receipt. Old fixed cleave views are unaffected.
 var mount:Vector3=FreeSaw.OAK_AT
 var h:float=preload("res://scripts/lapidary_free_saw_rig.gd").DECK_TOP
 return mount+Vector3(-bounds.get_center().x,h-bounds.position.y,-bounds.get_center().z)
func _pose_cut(t:float,face:String)->void:
 if is_instance_valid(live_piece):Cleave.pose(live_piece,face,t)

func has_active_cut_preview()->bool:return pulse!=null and pulse.is_valid()

func finish_cut_preview()->void:
 if pulse:pulse.kill();pulse=null
 if is_instance_valid(live_piece) and _last_visual.get("phase","")=="cut":
  Cleave.pose(live_piece,str(_last_visual.face),1.)

var cut_tool:Node3D
var tool_face:=""
var stroke_progress:=0.
func _clear_cut_tool()->void:
 if is_instance_valid(cut_tool):
  cut_tool.get_parent().remove_child(cut_tool);cut_tool.queue_free();cut_tool=null
 stroke_progress=0.;tool_face=""
 if is_instance_valid(wheel):wheel.rotation.x=0.

func set_cut_stroke(face:String,t:float)->void:
 if int(_last_visual.get("specimen",{}).get("version",1))>=2:return
 if not is_instance_valid(desk_lens) or _last_visual.get("phase","")!="rough" or face not in ["along","across"]:return
 var work:Dictionary=Farm.lapidary.snapshot().get("saw",{})
 if not work.get("draft",{}).is_empty() or not work.get("history",[]).is_empty():return
 if not is_instance_valid(cut_tool) or tool_face!=face:
  _clear_cut_tool()
  var specimen:Dictionary=_last_visual.get("specimen",{})
  cut_tool=Cleave.tool(self,face,_specimen_seed(specimen),str(_last_visual.lot))
  if large_hall:cut_tool.position.y+=FRONT_DROP
  tool_face=face
 stroke_progress=clampf(t,0.,1.)
 Cleave.stroke(cut_tool,face,stroke_progress)
 if is_instance_valid(wheel):
  wheel.rotation.x=0. if DisplayServer.accessibility_should_reduce_animation()==1 else stroke_progress*TAU*1.3

# Looking at the desk is distinct from committing a cut. The preview can
# show an unowned sample on the tray but never writes to the ledger.
var desk_lens:Camera3D
var return_lens:Camera3D
var sample:Node3D
var preview_key:=""
func preview_desk(lot:String,face:String,phase:String)->void:
 if not placed:return
 if not is_instance_valid(desk_lens):
  if is_instance_valid(mineral_study):mineral_study.hide()
  return_lens=get_viewport().get_camera_3d()
  desk_lens=Camera3D.new();desk_lens.name="BenchEye";desk_lens.near=.045;desk_lens.fov=53.
  if return_lens:desk_lens.cull_mask=return_lens.cull_mask
  add_child(desk_lens)
  desk_lens.look_at_from_position(to_global(Vector3(.40,1.65,2.23)),to_global(Vector3(.50,1.12,.03)))
  desk_lens.make_current()
 if not is_instance_valid(sample):sample=Node3D.new();sample.name="PreviewOnly";add_child(sample)
 if phase!="cut" and has_inspect_focus():set_inspect_focus(false)
 var stage:=phase if phase in ["rough","cut","archive"] else "whole"
 var saved_last:Dictionary=_last_visual.get("last",{})
 if stage=="archive" and (saved_last.get("lot")!=lot or saved_last.get("face")!=face):stage="whole"
 if not has_inspect_focus() and desk_lens.get_meta("desk_scene_view","")!=stage:
  desk_lens.set_meta("desk_scene_view",stage)
  if stage=="archive":
   _frame_engraving()
  else:
   var off:=Vector3.ZERO
   if stage=="rough":off=Vector3(-.82,0,0)
   elif stage=="cut":off=Vector3(.15,0,0)
   var setback:=Vector3(0,.10,.50) if stage=="cut" else Vector3.ZERO
   desk_lens.fov=58. if stage=="cut" else 53.
   desk_lens.look_at_from_position(to_global(Vector3(.40,1.65,2.23)+off+setback),to_global(Vector3(.50,1.12,.03)+off))
 if stage=="whole":_frame_stock()
 if not get_viewport().size_changed.is_connected(_frame_engraving):get_viewport().size_changed.connect(_frame_engraving)
 if not get_viewport().size_changed.is_connected(_frame_stock):get_viewport().size_changed.connect(_frame_stock)
 var candidate:Dictionary=Farm.lapidary.preview_specimen(lot) if phase=="empty" else {}
 var seed:=_specimen_seed(candidate)
 var key:="%s/%s/%s/%d"%[lot,face,phase,seed]
 if key==preview_key:return
 preview_key=key
 for c in sample.get_children():sample.remove_child(c);c.queue_free()
 if large_hall:sample.position.y=FRONT_DROP
 if phase=="empty":_mount_stock(sample,lot,seed,false)
 if phase=="rough":set_cut_stroke(face,0.)
# A leaning-over-the-tray view of the actual sample. All lots use the exact
# same lens, distance and light; a dearer stone is not made larger or brighter.
func _frame_stock()->void:
 if not is_instance_valid(desk_lens) or desk_lens.get_meta("desk_scene_view","")!="whole":return
 var extent:=get_viewport().get_visible_rect().size
 if extent.y<=0.:return
 var physical_scale:=maxf(.01,float(get_window().size.x)/extent.x)
 var panel:=minf(400./physical_scale,extent.x*.36)
 var distance:=.96
 var fov_y:=38.
 var offset:=panel/extent.x*distance*tan(deg_to_rad(fov_y)*.5)*extent.x/extent.y
 var center:=Vector3(-.18,1.02,.32)
 var aim:=center+Vector3.RIGHT*offset
 desk_lens.fov=fov_y
 desk_lens.look_at_from_position(to_global(aim+Vector3(0,.50,.84).normalized()*distance),to_global(aim))
func end_desk_preview()->void:
 if is_instance_valid(inspection_light):inspection_light.hide()
 finish_cut_preview()
 _clear_cut_tool()
 if is_instance_valid(desk_lens):
  if get_viewport().get_camera_3d()==desk_lens and is_instance_valid(return_lens):return_lens.make_current()
  desk_lens.queue_free();desk_lens=null
 if is_instance_valid(sample):sample.queue_free();sample=null
 return_lens=null;preview_key=""
 if is_instance_valid(mineral_study):mineral_study.show()
func directions()->String:
 if not placed:return "南面草地的候选位置均被旧建筑或庭院占用；这里不会挪动你的布置。清出空地后重新进入农场再查看。"
 var at:=Vector2(position.x,position.z)
 var hint: String= "铸剑工坊正对面，隔路相向" if at.is_equal_approx(FORGE_FACING_AT) or at.is_equal_approx(COMPACT_FACING_AT) else ["沿皮卡旁的路向南，走出农场入口后向右看。","走出南门后沿西侧草地走，工坊在牧场南边。","走出南门后稍向东，在草地上找青绿色屋顶。","向南经过铸剑工坊，继续到南面开阔草地。","在南原牧场以南的草地，寻找青绿色屋顶。","沿东侧田地南边缘往东，到南原牧场东侧。","越过南原牧场，在东南侧草地寻找青绿色屋顶。"][CANDIDATES.find(at)]
 return hint+" 按 E 可查看旧手记与旧标本。第一人称走到柜台，瞄准左侧实体料架选同一块原石，再到「自由切割」「磨抛鉴定」。鉴定后到右侧办理收藏或出售；五级展柜可近看已收藏件。观察台可免费切换研究样本与背光；工坊蓝图免费查看，长按确认才会升级。"

# Close reading is a camera pose, never a second stone or an appraisal. The
# choice does not survive closing the folio, nor consume coins or register a
# certificate. Resize against the actual folio edge rather than world axes.
func has_inspect_focus()->bool:
 return is_instance_valid(desk_lens) and desk_lens.has_meta("full_bench_pose")

func set_inspect_focus(active:bool)->void:
 if not is_instance_valid(desk_lens):return
 if not active:
  if is_instance_valid(inspection_light):inspection_light.hide()
  if has_inspect_focus():
   desk_lens.transform=desk_lens.get_meta("full_bench_pose")
   desk_lens.fov=float(desk_lens.get_meta("full_bench_fov"))
   desk_lens.remove_meta("full_bench_pose");desk_lens.remove_meta("full_bench_fov")
  return
 if _last_visual.get("phase","")!="cut" or not is_instance_valid(live_piece) or live_piece.get_child_count()==0:return
 if not has_inspect_focus():
  finish_cut_preview()
  desk_lens.set_meta("full_bench_pose",desk_lens.transform)
  desk_lens.set_meta("full_bench_fov",desk_lens.fov)
 if is_instance_valid(inspection_light):inspection_light.show()
 _frame_engraving()

func _frame_engraving()->void:
 if not is_instance_valid(desk_lens):return
 var archive:bool=desk_lens.get_meta("desk_scene_view","whole")=="archive"
 if not archive and not has_inspect_focus():return
 var extent:=get_viewport().get_visible_rect().size
 if extent.y<1.0:return
 var ratio:=extent.x/extent.y
 # Face normal is the same physical plane as the rind and engraving. View
 # from the open side of the lamp, not through its decorative mint glass.
 var holder:=cabinet_piece if archive else live_piece
 var slab:=holder.get_node_or_null("Slice") as Node3D
 if not is_instance_valid(slab):return
 var receipt:Dictionary=_last_visual.get("last",{}) if archive else _last_visual
 var face_center:=to_local(slab.to_global(Cleave.axis(receipt.get("face","")=="along")*Cleave.PLANE))
 var distance:=1.05 if archive else .89
 var fov_y:=36.
 var physical_scale:=maxf(.01,float(get_window().size.x)/extent.x)
 var panel_width:=minf(400./physical_scale,extent.x*.36)
 var bias:=panel_width/extent.x*distance*tan(deg_to_rad(fov_y)*.5)*ratio
 var aim:=face_center+Vector3.RIGHT*bias
 desk_lens.fov=fov_y
 desk_lens.look_at_from_position(to_global(aim+Cleave.SHOW_NORMAL.normalized()*distance),to_global(aim))
