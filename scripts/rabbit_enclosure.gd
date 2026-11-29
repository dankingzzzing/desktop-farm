extends Node3D

# Fence and gate use the same measured endpoints and material. This avoids the
# imported gate's offset pivot leaving a visible gap beside the fence post.
const Layout=preload("res://scripts/ranch_layout.gd")
var world: Node3D
var _parts: Array[MeshInstance3D]=[]
func setup(land: Node3D):
 world=land;name="AlignedRabbitEnclosure"
 var r: Rect2=Layout.ZONES["rabbits"]["rect"];var gate_z=float(Layout.ZONES["rabbits"]["gate_z"]);var half=.70
 var timber=world.material("rabbit_fence_timber",Color("ac946a"));var wire=world.material("rabbit_fence_wire",Color("596955"))
 var runs=[[r.position,Vector2(r.end.x,r.position.y)],[Vector2(r.end.x,r.position.y),r.end],[r.end,Vector2(r.position.x,r.end.y)],[r.position,Vector2(r.position.x,gate_z-half)],[Vector2(r.position.x,gate_z+half),Vector2(r.position.x,r.end.y)]]
 var posts={}
 for run in runs:
  var length: float=run[0].distance_to(run[1]);var count=maxi(1,ceili(length/1.10))
  for i in count:
   var a: Vector2=run[0].lerp(run[1],i/float(count));var b: Vector2=run[0].lerp(run[1],(i+1)/float(count))
   for end in [a,b]:
    if not posts.has(end):posts[end]=true;_box(world.ground_position(end)+Vector3(0,.29,0),Vector3(.075,.58,.075),timber,self)
   _panel(world.ground_position(a),world.ground_position(b),timber,wire,self)
 _merge(self)
 world.gates._gate("rabbits",Vector2(r.position.x,gate_z),half*2.,.58,1.)
 world.dressing_clearance.append(Rect2(Vector2(r.position.x-.08,gate_z-.78),Vector2(.16,1.56)))
func _panel(a: Vector3,b: Vector3,timber: Material,wire: Material,parent: Node3D):
 var delta=b-a;var direction=delta.normalized()
 for h in [.12,.48]:
  var rail=_box((a+b)*.5+Vector3(0,h,0),Vector3(delta.length(),.045,.045),timber,parent);rail.basis=Basis(Quaternion(Vector3.RIGHT,direction))
 for h in [.19,.29,.39]:
  var line=_box((a+b)*.5+Vector3(0,h,0),Vector3(delta.length(),.009,.009),wire,parent);line.basis=Basis(Quaternion(Vector3.RIGHT,direction))
 var count=maxi(1,ceili(delta.length()/.16))
 for i in range(1,count):_box(a.lerp(b,i/float(count))+Vector3(0,.30,0),Vector3(.009,.36,.009),wire,parent)
func _box(p: Vector3,s: Vector3,mat: Material,parent: Node3D) -> MeshInstance3D:
 var mesh=BoxMesh.new();mesh.size=s;var n=MeshInstance3D.new();n.mesh=mesh;n.material_override=mat;n.position=p;parent.add_child(n);_parts.append(n);return n
func _merge(parent: Node3D):
 var groups={}
 for n in _parts:
  var key=n.material_override.get_instance_id()
  if not groups.has(key):groups[key]={"tool":SurfaceTool.new(),"mat":n.material_override};groups[key]["tool"].begin(Mesh.PRIMITIVE_TRIANGLES)
  groups[key]["tool"].append_from(n.mesh,0,n.transform)
 for key in groups:
  var n=MeshInstance3D.new();n.mesh=groups[key]["tool"].commit();n.material_override=groups[key]["mat"];parent.add_child(n)
 for n in _parts:n.get_parent().remove_child(n);n.queue_free()
 _parts.clear()
