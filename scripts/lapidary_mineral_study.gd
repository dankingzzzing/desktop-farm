extends Node3D

## Six unowned reference minerals. This stand does not read or write Farm state.
const Models=preload("res://scripts/lapidary_optical_samples.gd")
const Stand=preload("res://scripts/lapidary_optical_stand.gd")
const NAMES:=["翡翠","紫水晶","玛瑙","石英","蜜蜡","绿松石"]
const SEEDS:=[395281,102943,773607,509167,836201,288411]
const FLOOR_AT:=Vector3(.21,.8525,0.)
const REACH:=1.36
const BUTTON_HALF:=Vector3(.053,.038,.042)
const ACTIONS:=["sample","light"]

var stand:Node3D
var active_sample:Node3D
var current_kind:=0
var backlit:=false
var _samples:Dictionary={}
var _label:Label3D

func install()->void:
 name="MineralStudy"
 stand=Stand.install(self,FLOOR_AT)
 _label=Label3D.new()
 _label.name="SampleName"
 _label.font=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
 _label.font_size=32
 _label.pixel_size=.0011
 _label.outline_size=0
 _label.modulate=Color("e9dfbd")
 _label.position=Vector3(0,.065,.181)
 stand.add_child(_label)
 _show_sample()

func _show_sample()->void:
 if is_instance_valid(active_sample):active_sample.hide()
 if not _samples.has(current_kind):
  # Keep the same optical response at all times; only incident lamp light changes.
  var model:=Models.node(current_kind,SEEDS[current_kind],true)
  model.name="StudySample%d"%current_kind
  add_child(model)
  model.global_position=Stand.sample_anchor(stand)
  # Keep the ordinary world-camera layer while adding a private lamp channel.
  for visible_part:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
   visible_part.layers|=Stand.SPECIMEN_LIGHT_LAYER
  _samples[current_kind]=model
 active_sample=_samples[current_kind]
 active_sample.show()
 _label.text=NAMES[current_kind]

func action_point(action:String)->Vector3:
 if not is_instance_valid(stand):return Vector3.INF
 if action=="sample":return Stand.sample_point(stand)
 if action=="light":return Stand.switch_point(stand)
 return Vector3.INF

func trace(eye:Vector3,direction:Vector3,feet:Vector3)->Dictionary:
 if not is_instance_valid(stand) or not is_visible_in_tree():return {}
 var local_eye:=stand.to_local(eye)
 var local_ray:=stand.global_basis.inverse()*direction
 # The profile, strip light and two controls are only open toward the player.
 if local_eye.z<.32 or local_ray.z>=0.:return {}
 var result:Dictionary={}
 var nearest:=INF
 for action:String in ACTIONS:
  var point:=action_point(action)
  if Vector2(feet.x-point.x,feet.z-point.z).length_squared()>REACH*REACH:continue
  var center:=stand.to_local(point)
  var hit:Variant=AABB(center-BUTTON_HALF,BUTTON_HALF*2.).intersects_ray(local_eye,local_ray)
  if hit==null:continue
  var depth:=eye.distance_to(stand.to_global(hit))
  if depth<.001 or depth>=nearest:continue
  nearest=depth
  var verb:="换样" if action=="sample" else ("关闭背光" if backlit else "开启背光")
  result={"kind":"lapidary_optics","id":action,"point":point,"distance":depth,"reach":REACH,
   "label":"%s · %s"%[verb,NAMES[current_kind]]}
 return result

## Calling code uses the same reach/prompt/aim gates as other walking actions.
func activate(action:String)->bool:
 if not is_instance_valid(stand) or not is_instance_valid(active_sample):return false
 match action:
  "sample":
   current_kind=(current_kind+1)%NAMES.size()
   _show_sample()
  "light":
   backlit=not backlit
   Stand.set_lit(stand,backlit)
  _:return false
 return true
