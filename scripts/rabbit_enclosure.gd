extends Node3D

# Same surveyed boundary, same sloped threshold, new timber-and-diamond mesh.
const Layout=preload("res://scripts/ranch_layout.gd")
const Art=preload("res://scripts/ranch_fence_art.gd")
var world: Node3D

func setup(land: Node3D) -> void:
 world=land
 name="AlignedRabbitEnclosure"
 var data:Dictionary=Layout.ZONES["rabbits"]
 var r:Rect2=data.rect
 var gate_z:=float(data.gate_z)
 var half:=float(data.gate_width)*.5
 var panels:Mesh=Art.panel("rabbits",.55)
 var runs:=[[r.position,Vector2(r.end.x,r.position.y)],[Vector2(r.end.x,r.position.y),r.end],[r.end,Vector2(r.position.x,r.end.y)],[r.position,Vector2(r.position.x,gate_z-half)],[Vector2(r.position.x,gate_z+half),Vector2(r.position.x,r.end.y)]]
 var posts:Array[Transform3D]=[]
 var fence:Array[Transform3D]=[]
 var seen:Dictionary={}
 for run in runs:
  var distance:float=run[0].distance_to(run[1])
  var count:=maxi(1,ceili(distance/1.10))
  for i in count:
   var a:Vector2=run[0].lerp(run[1],i/float(count))
   var b:Vector2=run[0].lerp(run[1],(i+1)/float(count))
   for end:Vector2 in [a,b]:
    if seen.has(end):continue
    seen[end]=true
    posts.append(Transform3D(Basis.from_scale(Vector3(.0375,.58,.0375)),world.ground_position(end)))
   var start:Vector3=world.ground_position(a)
   var delta:Vector3=world.ground_position(b)-start
   var side:=Vector3(-delta.z,0,delta.x).normalized()
   fence.append(Transform3D(Basis(delta,Vector3.UP,side),start+delta*.5))
 var post_node:MultiMeshInstance3D=world._instances(posts,Art.timber(true),world._fence_material())
 post_node.reparent(self)
 post_node.name="WillowRoundPosts"
 var panel_node:MultiMeshInstance3D=world._instances(fence,panels,null)
 panel_node.reparent(self)
 panel_node.name="RabbitDiamondMesh"
 world.gates._gate("rabbits",Vector2(r.position.x,gate_z),half*2.,.58,1.)
 world.dressing_clearance.append(Rect2(Vector2(r.position.x-.08,gate_z-.78),Vector2(.16,1.56)))
