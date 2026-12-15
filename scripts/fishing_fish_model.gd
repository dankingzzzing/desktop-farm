extends Node3D

const SCENES:={
 "tetra":preload("res://assets/fishing/tetra_cc0.glb"),
 "goldfish":preload("res://assets/fishing/goldfish_cc0.glb"),
 "koi":preload("res://assets/fishing/koi_cc0.glb"),
 "catfish":preload("res://assets/fishing/catfish_cc0.glb"),
 "flowerhorn":preload("res://assets/fishing/flowerhorn_cc0.glb"),
 "betta":preload("res://assets/fishing/betta_cc0.glb"),
 "piranha":preload("res://assets/fishing/piranha_cc0.glb")
}

var animator: AnimationPlayer
var swim: StringName
var thrash: StringName

func setup(spec: Dictionary,body_length: float) -> void:
 var scene: PackedScene=SCENES[spec["model"]]
 var body:=scene.instantiate() as Node3D
 add_child(body)
 var bounds:=AABB()
 var has_bounds:=false
 var tint: Color=spec["tint"]
 for child in body.find_children("*","MeshInstance3D",true,false):
  var part:=child as MeshInstance3D
  var local_bounds: AABB=(global_transform.affine_inverse()*part.global_transform)*part.get_aabb()
  bounds=bounds.merge(local_bounds) if has_bounds else local_bounds
  has_bounds=true
  if part.mesh==null:continue
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for surface in part.mesh.get_surface_count():
   var original:=part.mesh.surface_get_material(surface) as StandardMaterial3D
   if not original:continue
   var name_key:=original.resource_name.to_lower()
   if name_key.contains("eye") or name_key.contains("teeth"):continue
   var painted:=original.duplicate() as StandardMaterial3D
   painted.roughness=.48
   painted.cull_mode=BaseMaterial3D.CULL_DISABLED
   if name_key.contains("fin"):
    painted.albedo_color=original.albedo_color.lerp(tint.lightened(.17),.65)
   elif name_key.contains("light"):
    painted.albedo_color=original.albedo_color.lerp(tint.lightened(.37),.54)
   elif name_key.contains("dark"):
    painted.albedo_color=tint.darkened(.60)
   else:
    painted.albedo_color=tint.darkened(.25)
   part.set_surface_override_material(surface,painted)
 var model_scale:=body_length/maxf(.01,bounds.size.z)
 var shape: Vector2=spec["shape"]
 body.scale=Vector3(shape.x,shape.y,1.)*model_scale
 body.position=-bounds.get_center()*body.scale
 for child in body.find_children("*","AnimationPlayer",true,false):
  animator=child
  for name_key in animator.get_animation_list():
   if String(name_key).ends_with("Swimming_Normal"):swim=name_key
   if String(name_key).ends_with("Out_Of_Water"):thrash=name_key
  if not swim.is_empty():break

func move(out_of_water: bool,speed: float) -> void:
 if not animator:return
 var clip:=thrash if out_of_water and not thrash.is_empty() else swim
 if clip.is_empty():return
 if animator.assigned_animation!=clip or not animator.is_playing():
  animator.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
  animator.play(clip,.12)
 animator.speed_scale=speed
