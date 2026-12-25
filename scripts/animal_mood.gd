extends Sprite3D

static var showing:=0
static var active: Array[WeakRef]=[]
var remaining:=0.0
var duration:=2.8
var home_y:=0.0
var next_mood:=12.0
var phase:=0.0
var _above:=0.0
var _roof_ceiling:=-INF
var _home_rect:=Rect2()

func setup(parent: Node3D,above: float,seed_value: int) -> void:
 name="EmotionBubble";parent.add_child(self)
 billboard=BaseMaterial3D.BILLBOARD_ENABLED;no_depth_test=false;shaded=false
 pixel_size=.0042*clampf(above/.90,.65,1.20);home_y=above;_above=above;position.y=above;visible=false
 phase=seed_value*2.399;next_mood=10.+fmod(seed_value*7.3,28.)
 var record: Variant=parent.get("data")
 if record is Dictionary:
  var land: Node3D=parent.get("world")
  var type: String=record["type"];var layout=preload("res://scripts/ranch_layout.gd")
  var house: Node3D=land.pet_home_nodes.get(type)
  var d: Dictionary=layout.DUCK_HOME if type=="duck" else layout.PET_HOMES.get(type,{})
  if not house:
   var zone: String=layout.zone_for(type);house=land.shelter_nodes.get(zone);d=layout.SHELTERS.get(zone,{})
  if house and not d.is_empty():
   _roof_ceiling=land._geometry_bounds(house).end.y+.22
   _home_rect=layout.duck_rect(Rect2(-d.width*.5,0,d.width,d.depth)) if type=="duck" else Rect2(Vector2(d["position"])-Vector2(d["width"]*.5,0),Vector2(d["width"],d["depth"]))

func _anchor() -> void:
 var parent: Node3D=get_parent()
 home_y=maxf(_above,_roof_ceiling-parent.position.y) if _home_rect.has_point(Vector2(parent.position.x,parent.position.z)) else _above
 position.y=home_y

func show_mood(kind: String,priority: bool=false) -> void:
 active=active.filter(func(r):return is_instance_valid(r.get_ref()) and r.get_ref().remaining>0.)
 if remaining<=0 and showing>=4:
  if not priority:return
  if not active.is_empty():
   var old: Sprite3D=active.pop_front().get_ref()
   old.remaining=0.;old.visible=false;showing=maxi(0,showing-1)
 if remaining<=0:showing+=1;active.append(weakref(self))
 texture=load("res://assets/ui/mood_%s.svg"%kind)
 _anchor()
 remaining=duration;visible=true;modulate.a=0.

func tick(delta: float,content: bool,quiet: bool=false) -> void:
 if Farm.paused:return
 next_mood-=delta
 if remaining>0:
  _anchor()
  remaining=maxf(0.,remaining-delta)
  var t:=1.-remaining/duration
  modulate.a=smoothstep(0.,.13,t)*(1.-smoothstep(.73,1.,t))*.94
  position.y=home_y+t*.16
  if remaining<=0:visible=false;showing=maxi(0,showing-1)
 elif next_mood<=0:
  next_mood=24.+fmod(phase*7.7,20.)
  if content and not quiet:show_mood("happy" if sin(phase)>.0 else "heart");phase+=1.2

func _exit_tree() -> void:
 if remaining>0:showing=maxi(0,showing-1)

var _need_timer:=2.
func needs(delta: float,hunger: float,thirst: float) -> void:
 _need_timer-=delta
 if minf(hunger,thirst)>55.:return
 if _need_timer>0. or remaining>.15:return
 _need_timer=11.+fmod(phase,4.)
 show_mood("thirsty" if thirst<hunger else "hungry",true)
