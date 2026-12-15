extends MultiMeshInstance3D

var world: Node3D
var animals: Array[Dictionary]=[]

func setup(land: Node3D,actors: Array[Dictionary]) -> void:
 world=land;animals=actors;name="ForestContactShadows"
 var mesh:=PlaneMesh.new();mesh.size=Vector2.ONE
 multimesh=MultiMesh.new();multimesh.transform_format=MultiMesh.TRANSFORM_3D;multimesh.mesh=mesh;multimesh.instance_count=animals.size()
 var mat:=ShaderMaterial.new();mat.shader=load("res://shaders/forest_contact.gdshader");material_override=mat
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _process(0)

func _process(_delta: float) -> void:
 for i in animals.size():
  var a: Dictionary=animals[i];var p: Vector3=a["node"].position
  var forward:=Vector3(sin(a["facing"]),0,cos(a["facing"]))
  p-=forward*.08;p.y=world.height_at(p.x,p.z)+.015
  var normal: Vector3=world.meadow_normal(p.x,p.z)
  var shadow_basis:=Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,a["facing"])
  shadow_basis=shadow_basis.scaled(Vector3(float(a["radius"])*1.8,1.,(float(a["radius"])+float(a["half_length"]))*1.55))
  multimesh.set_instance_transform(i,Transform3D(shadow_basis,p))
