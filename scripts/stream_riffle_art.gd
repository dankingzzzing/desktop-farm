extends RefCounted
## Local badges of gravel on the existing shallow hydraulic shelves.
## All models are decorative. Bed, surface, obstacles, and RNG are untouched.
const Stream := preload("res://scripts/valley_stream.gd")
const Layout := preload("res://scripts/ranch_layout.gd")
const Craft := preload("res://scripts/mesh_craft.gd")
const Trim := preload("res://scripts/homestead_trim.gd")
const ASSET := "res://assets/environment/stream_pebble_cluster_cc0.glb"
const RIFFLES := [Vector2i(40,1),Vector2i(79,-1),Vector2i(110,1)]
const BED_COVER := .115

static func sampled(world: Node3D) -> Array[Transform3D]:
 var result: Array[Transform3D]=[]
 var rows: Array=Stream.data().samples
 var rng:=RandomNumberGenerator.new()
 rng.seed=650728
 for band:Vector2i in RIFFLES:
  var a:Dictionary=rows[band.x]
  var c:Dictionary=rows[band.x+1]
  var centre:=Vector2(float(a.x),float(a.z))
  var tangent:Vector2=centre.direction_to(Vector2(float(c.x),float(c.z)))
  var shoulder:=Vector2(tangent.y,-tangent.x)*float(band.y)
  # A low, sideways fan, tapered toward both ends. Never fill the thalweg.
  for i in 9:
   if (i+band.x)%4==1:continue
   var phase:=float(i-4)/4.
   var start:=centre+tangent*(phase*.84+rng.randf_range(-.082,.082))
   var width:=float(a.width)
   var target_edge:=-.32+.085*phase*phase+rng.randf_range(-.071,.061)
   var scale:=rng.randf_range(.64,.88)*(1.-.24*absf(phase))
   for retry in 3:
    var target:=target_edge-.032*float(retry)
    var at:=start+shoulder*(width+target)
    for correction in 4:
     at+=shoulder*clampf(target-Stream.sample(at).x,-.14,.14)
    var channel:=Stream.sample(at)
    var bed:float=world.height_at(at.x,at.y)
    # The asset is at most 6.1 cm high at unit scale. Leave enough water
    # above every cluster and never draw from the independent pond band.
    if channel.x>=-.13 or channel.x<=-.47 or channel.y-bed<BED_COVER or channel.y-bed>.49:
     continue
    if Layout.pond_distance(at)<1. or at.distance_to(Vector2(-17.66,-2.17))<1.65:
     continue
    var up:Vector3=world.meadow_normal(at.x,at.y)
    var current:=Vector3(tangent.x,0.,tangent.y)
    current=(current-up*current.dot(up)).normalized()
    var turn:=Basis(current.cross(up).normalized(),up,-current).rotated(up,rng.randf_range(-.47,.47))
    turn=turn.scaled_local(Vector3(scale,scale*.68,scale*1.07))
    result.append(Transform3D(turn,Vector3(at.x,bed-.018,at.y)))
    break
 return result

static func _mesh_part(node:Node3D,t:Transform3D,kit:RefCounted) -> void:
 var pose:Transform3D=t*node.transform
 if node is MeshInstance3D and node.mesh!=null:
  var material:=node.mesh.surface_get_material(0) as StandardMaterial3D
  # The source has pale placeholder paint. In water it reads as a row of
  # white beads, so give the actual authored stones muted wet earth tones.
  var tone:=absf(sin(pose.origin.x*1793.+pose.origin.z*1217.+pose.origin.y*197.))
  var color:=Color("59665e").lerp(Color("83755f"),tone)
  if material:color=color.lerp(material.albedo_color,.065)
  kit.add(node.mesh,pose,color.to_html(),color)
 for child in node.get_children():
  if child is Node3D:_mesh_part(child,pose,kit)

static func mount(world:Node3D) -> MultiMeshInstance3D:
 var poses:=sampled(world)
 var res:=load(ASSET) as PackedScene
 if poses.is_empty() or not is_instance_valid(res):return null
 var source:=res.instantiate() as Node3D
 var kit:=Craft.new()
 _mesh_part(source,Transform3D.IDENTITY,kit)
 source.free()
 if kit.groups.is_empty():return null
 var holder:=Node3D.new()
 Trim._mount(holder,kit,"WetPebbleCluster")
 var combined:Mesh=(holder.get_child(0) as MeshInstance3D).mesh
 var wet_finish:=combined.surface_get_material(0) as StandardMaterial3D
 wet_finish.roughness=.96
 holder.free()
 var node:MultiMeshInstance3D=world._instances(poses,combined,null,false)
 node.name="ChannelRifflePebbles"
 return node
