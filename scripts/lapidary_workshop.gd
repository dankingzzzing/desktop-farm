extends Node3D

# West of the south gate: place only AFTER restored buildings and decorations
# have been indexed. Never flatten old terrain, delete a road, or move a save.
const Art = preload("res://scripts/lapidary_carpentry.gd")
const CANDIDATES := [Vector2(-4,19),Vector2(-8,18),Vector2(3,21),Vector2(10,23),Vector2(21,24),Vector2(31,13),Vector2(31,19)]
const COUNTER := Rect2(-1.97,-.92,3.94,1.36)
const LOT_COLORS := {"dew":Color("66d5c4"),"apricot":Color("ffb166"),"violet":Color("b78be3")}
var placed := false
var live_piece:Node3D
var cabinet_piece:Node3D
var wheel:Node3D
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
 for at:Vector2 in choices:
  if not _vacant(world,at):continue
  var rect:=reservation(at)
  position=world.ground_position(at);rotation.y=PI
  placed=true;Farm.progress_data["lapidary_site"]=CANDIDATES.find(at)
  world.buildings.reserve_fixed(rect)
  break
 if not placed:hide();return
 Art.build(self)
 live_piece=Node3D.new();live_piece.name="CurrentStock";add_child(live_piece)
 cabinet_piece=Node3D.new();cabinet_piece.name="LastAppraisal";add_child(cabinet_piece)
 wheel=get_node("Wheel")
 if Farm.get("lapidary")!=null:
  Farm.lapidary.updated.connect(_sync)
  _sync()

static func reservation(at:Vector2)->Rect2:
 return Rect2(at-Vector2(2.17,1.96),Vector2(4.34,3.10))

func _vacant(w:Node3D,at:Vector2)->bool:
 var area:=reservation(at)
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
 p.y=land.walk_height_at(p.x,p.z)
 return p

func interaction_point()->Vector3:return to_global(Vector3(0,1.03,.49))

func inspection_point()->Vector3:return to_global(Vector3(1.05,1.05,.37))

func is_near(feet:Vector3)->bool:
 if not placed or not is_visible_in_tree():return false
 var p:=to_local(feet)
 return absf(p.x)<=1.95 and p.z>=.57 and p.z<=1.96 and absf(p.y)<.52

func solid_rects()->Array[Rect2]:
 var result:Array[Rect2]=[]
 if placed:
  var at:=Vector2(position.x,position.z)
  result.append(Rect2(at-COUNTER.end,COUNTER.size))
 return result

func _sync()->void:update_piece(Farm.lapidary.snapshot())

func update_piece(receipt:Dictionary)->void:
 if not is_instance_valid(live_piece) or receipt==_last_visual:return
 _last_visual=receipt.duplicate(true)
 for parent:Node3D in [live_piece,cabinet_piece]:
  for child in parent.get_children():parent.remove_child(child);child.queue_free()
 var state:=str(receipt.get("phase","empty"));var lot:=str(receipt.get("lot",""))
 if state=="rough":Art.stock(live_piece,Vector3(-.82,.94,.30),Color("8e8270"),false,lot)
 elif state=="cut":Art.stock(live_piece,Vector3(.98,1.03,.26),LOT_COLORS.get(lot,Color("90b6a7")),true,lot,str(receipt.get("face","")))
 var last:Dictionary=receipt.get("last",{})
 if not last.is_empty():
  Art.stock(cabinet_piece,Vector3(1.32,1.48,-.60),LOT_COLORS.get(last.get("lot"),Color("90b6a7")),true,str(last.get("lot","")),str(last.get("face","")))
 if state=="cut" and last_phase=="rough" and is_inside_tree():
  if pulse:pulse.kill()
  wheel.rotation.x=0.
  pulse=create_tween();pulse.tween_property(wheel,"rotation:x",TAU*1.3,.66).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
 last_phase=state

# Looking at the desk is distinct from committing a cut. The preview can
# show an unowned sample on the tray but never writes to the ledger.
var desk_lens:Camera3D
var return_lens:Camera3D
var sample:Node3D
var preview_key:=""
func preview_desk(lot:String,face:String,phase:String)->void:
 if not placed:return
 if not is_instance_valid(desk_lens):
  return_lens=get_viewport().get_camera_3d()
  desk_lens=Camera3D.new();desk_lens.name="BenchEye";desk_lens.near=.045;desk_lens.fov=53.
  if return_lens:desk_lens.cull_mask=return_lens.cull_mask
  add_child(desk_lens)
  desk_lens.look_at_from_position(to_global(Vector3(.40,1.65,2.23)),to_global(Vector3(.50,1.12,.03)))
  desk_lens.make_current()
 if not is_instance_valid(sample):sample=Node3D.new();sample.name="PreviewOnly";add_child(sample)
 var key:=lot+face+phase
 if key==preview_key:return
 preview_key=key
 for c in sample.get_children():sample.remove_child(c);c.queue_free()
 if phase=="empty":
  Art.stock(sample,Vector3(-.18,.978,.32),Color("8e8270"),false,lot)
 if phase=="rough":
  var p=preload("res://scripts/mesh_craft.gd").new()
  var v:=Vector3(.14,0,0) if face=="along" else Vector3(0,0,.096)
  p.rod(Vector3(-.82,1.072,.30)-v,Vector3(-.82,1.072,.30)+v,.009,"ChalkGuide",Color("f1dab2"),-1.,7)
  p.mount(sample)
func end_desk_preview()->void:
 if is_instance_valid(desk_lens):
  if get_viewport().get_camera_3d()==desk_lens and is_instance_valid(return_lens):return_lens.make_current()
  desk_lens.queue_free();desk_lens=null
 if is_instance_valid(sample):sample.queue_free();sample=null
 return_lens=null;preview_key=""
func directions()->String:
 if not placed:return "南面草地的候选位置均被旧建筑或庭院占用；这里不会挪动你的布置。清出空地后重新进入农场再查看。"
 var at:=Vector2(position.x,position.z)
 var hint: String= ["沿皮卡旁的路向南，走出农场入口后向右看。","走出南门后沿西侧草地走，工坊在牧场南边。","走出南门后稍向东，在草地上找青绿色屋顶。","向南经过铸剑工坊，继续到南面开阔草地。","在南原牧场以南的草地，寻找青绿色屋顶。","沿东侧田地南边缘往东，到南原牧场东侧。","越过南原牧场，在东南侧草地寻找青绿色屋顶。"][CANDIDATES.find(at)]
 return hint+" 在开放的工作台正面按 E 看料、切石与鉴定；已有标本留在陈列架。"
