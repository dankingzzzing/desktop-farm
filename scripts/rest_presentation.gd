extends RefCounted

# Authored UV regions, not new face textures. Per-instance closure leaves awake
# neighbours untouched even when they share the same imported coat material.
const EYES:={
 "duck":[Vector4(.289,.872,.057,.048),Vector4(.681,.872,.057,.048)],
 "pig":[Vector4(.40625,.39258,.0358,.0318),Vector4(.58545,.39355,.0358,.0318)],
 "chicken":[Vector4(.42993,.46436,.030,.0225),Vector4(.57275,.46411,.030,.0225)],
 "chick":[Vector4(.10425,.78076,.039,.049),Vector4(.89307,.78467,.038,.049)],
 "rabbit":[Vector4(.24048,.38354,.044,.052),Vector4(.40527,.38281,.044,.052)],
 "cat":[Vector4(.28540,.16333,.026,.028),Vector4(.39941,.16382,.026,.028)],
 "dog":[Vector4(.26294,.55298,.0205,.028),Vector4(.26270,.70337,.0205,.028)],
 "alpaca":[Vector4(.671,.937,.019,.021),Vector4(.819,.937,.019,.021)]
}
static var _profiles: Dictionary={}
var actor: Node3D
var meshes: Array[MeshInstance3D]=[]
var base_y:=0.0
var lift:=0.0
var closure:=0.0
var _last_closure:=-1.

static func profile(type: String) -> AABB:
 if _profiles.is_empty():_profiles=JSON.parse_string(FileAccess.get_file_as_string("res://assets/animals/rest_profiles.json"))
 var data: Dictionary=_profiles[Farm.animal_model(type)]
 var low:=Vector3(data["low"][0],data["low"][1],data["low"][2])
 var high:=Vector3(data["high"][0],data["high"][1],data["high"][2])
 var height: float=Farm.CATALOG[type]["height"]*1.18*preload("res://scripts/ranch_layout.gd").animal_scale(type)
 return AABB(low*height,(high-low)*height)

static func yaw(type: String) -> float:return -PI*.5 if type=="cow" else PI*.5 if type=="chicken" else 0.0

static func footprint(type: String,p: Vector3) -> Rect2:
 var b:=profile(type)
 var turned:=Transform3D(Basis(Vector3.UP,yaw(type)),Vector3.ZERO)*b
 return Rect2(Vector2(p.x+turned.position.x,p.z+turned.position.z),Vector2(turned.size.x,turned.size.z))

func setup(animal: Node3D) -> void:
 actor=animal;base_y=actor.visual.position.y
 lift=-.018-profile(actor.data["type"]).position.y
 if actor.data["type"]=="duck" and Farm.is_baby(actor.data):lift= -.018-profile(actor.data["type"]).position.y*.50
 for node in actor.visual.find_children("*","MeshInstance3D",true,false):
  if node.skin!=null:meshes.append(node)

func tick(delta: float) -> void:
 var resting: bool=actor.state in ["sleep","rain_rest"]
 closure=move_toward(closure,1.0 if resting else 0.0,delta*4.0)
 if is_equal_approx(closure,_last_closure):return
 _last_closure=closure
 actor.visual.position.y=base_y+lift*closure
 for mesh in meshes:mesh.set_instance_shader_parameter("eye_closure",closure)
