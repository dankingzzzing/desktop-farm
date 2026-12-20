extends Node

# One scene observer, never an animal timer. Stock and save data belong only to
# Farm.compost; this short additive motion merely acknowledges a committed unit.
const Layout=preload("res://scripts/ranch_layout.gd")
const NODE_NAME:="PenLitterMotion"
var roster:Node
var last_id:Dictionary={}

static func install(world:Node,animals:Node)->void:
 if world.has_node(NODE_NAME):return
 var observer:Node=load("res://scripts/animal_litter_pose.gd").new()
 observer.name=NODE_NAME
 observer.roster=animals
 world.add_child(observer)
 Farm.compost.manure_deposited.connect(observer.after_deposit)

static func eligible(actor:Node3D,pen:String)->bool:
 if not is_instance_valid(actor) or not actor.is_inside_tree() or not actor.is_visible_in_tree() or actor.is_queued_for_deletion():return false
 if actor.field_handled or actor.field_attending or actor._pet_time>0. or actor.state not in ["idle","walk"]:return false
 var row:Dictionary=actor.data
 var kind:=str(row.type)
 if actor.habitat_key!=kind or Layout.zone_for(kind)!=pen or Farm.is_baby(row):return false
 if minf(float(row.hunger),float(row.thirst))<45. or Farm.is_night() or Farm.weather=="rain":return false
 return is_instance_valid(actor.visual) and is_instance_valid(actor.animation)

func after_deposit(pen:String)->void:
 if not is_instance_valid(roster) or Farm.paused:return
 var candidates:Array[Node3D]=[]
 for animal:Node3D in roster.get_children():
  if eligible(animal,pen):candidates.append(animal)
 if candidates.is_empty():return
 # Prefer a resting stance, then rotate across eligible identities rather than
 # always marking the first animal. Never consume the simulation's RNG.
 var previous:=int(last_id.get(pen,-1))
 candidates.sort_custom(func(a,b):
  if a.state!=b.state:return a.state=="idle"
  var ax:bool=a.animal_id>previous
  var bx:bool=b.animal_id>previous
  return ax if ax!=bx else a.animal_id<b.animal_id)
 for actor in candidates:
  var rig:=actor.visual.find_child("*Skeleton*",true,false) as Skeleton3D
  if not is_instance_valid(rig) or rig.has_node("BriefLitterShift"):continue
  var shift:=WeightShift.new()
  shift.available=eligible
  if not shift.bind(actor,rig):
   shift.free()
   continue
  shift.name="BriefLitterShift"
  rig.add_child(shift)
  last_id[pen]=actor.animal_id
  break

class WeightShift extends SkeletonModifier3D:
 var actor:Node3D
 var channels:Array[Dictionary]=[]
 var age:=0.
 var duration:=1.
 var family:=""
 var pen:=""
 var available:Callable
 var was_walking:=false

 func bind(who:Node3D,rig:Skeleton3D)->bool:
  actor=who
  var kind:=str(who.data.type)
  pen=Layout.zone_for(kind)
  was_walking=who.state=="walk"
  # Sample the project's own animation channels, in the imported rig's
  # coordinate frame. Never rotate a nonexistent tail/wing/ear or move roots.
  match kind:
   "chicken":
    family="poultry";duration=.86
    _sample(rig,"Eat",["Head"],.51,.32)
    _sample(rig,"Run",["HipL","HipR","LegL","LegtR"],.29,.17)
   "rabbit":
    family="rabbit";duration=.95
    _sample(rig,"Jump",["Hip_L2","Hip_R2","Knee_L2","Knee_R2"],.20,.26)
    _sample(rig,"Eat",["Neck","Head"],.36,.15)
   "milk_goat":
    family="goat";duration=1.08
    _sample(rig,"Walk",["Tail0","Tail1","Tail2","backHip_L","backHip_R"],.28,.25)
    _sample(rig,"Eat",["Neck","Head"],.44,.19)
   "cow","sheep","pig":
    family=kind;duration=1.28 if kind=="cow" else (1.14 if kind=="sheep" else .94)
    _sample(rig,"Walk",["Hip_L2","Knee_L2","Hip_R2","Knee_R2"],.29 if kind=="cow" else .68,.20)
    _sample(rig,"Eat",["Spine2","Neck","Head"],.51 if kind=="pig" else .34,.26 if kind=="pig" else .18)
  return not channels.is_empty()

 func _sample(rig:Skeleton3D,clip_name:String,names:Array,phase:float,cap:float)->void:
  if not actor.animation.has_animation(clip_name):return
  var clip:Animation=actor.animation.get_animation(clip_name)
  for i in clip.get_track_count():
   if clip.track_get_type(i)!=Animation.TYPE_ROTATION_3D:continue
   var path:=clip.track_get_path(i)
   if path.get_subname_count()!=1:continue
   var label:=str(path.get_subname(0))
   var index:=rig.find_bone(label)
   if index<0 or label not in names:continue
   channels.append({"index":index,"goal":clip.rotation_track_interpolate(i,clip.length*phase),"cap":cap})

 func _process(delta:float)->void:
  if not is_instance_valid(actor) or not available.call(actor,pen) or (not was_walking and actor.state=="walk"):
   stop()
   return
  if not Farm.paused:age+=delta
  if age>=duration:stop()

 func stop()->void:
  active=false
  set_process(false)
  queue_free()

 func _process_modification_with_delta(_dt:float)->void:
  if not active or is_queued_for_deletion() or not is_instance_valid(actor) or actor.field_handled or actor.field_attending:return
  var t:=clampf(age/duration,0.,1.)
  var ease:=smoothstep(.03,.34,t)*(1.-smoothstep(.59,1.,t))
  var weight:=ease*(.37 if was_walking else .72)
  if weight<=.0001:return
  var rig:=get_skeleton()
  for ch in channels:
   var source:=rig.get_bone_pose_rotation(ch.index)
   var dest:Quaternion=ch.goal
   var gap:=source.angle_to(dest)
   if gap>.002:rig.set_bone_pose_rotation(ch.index,source.slerp(dest,minf(weight,ch.cap/gap)))
