extends RefCounted
## Replay routing is explicit: never regenerate an older receipt with the newest recipe.
const V2=preload("res://scripts/lapidary_jade_rough_v2.gd")
const V3=preload("res://scripts/lapidary_jade_rough_v3.gd")
const F2=preload("res://scripts/lapidary_jade_field_v2.gd")
const F3=preload("res://scripts/lapidary_jade_field_v3.gd")
static func profile(seed:int,lot:String,v:int)->Dictionary:
 if v==3:return V3.profile(seed,lot)
 return V2.profile(seed,lot) if v==2 else {}
static func mesh(shape:Dictionary)->ArrayMesh:return V2.mesh(shape)
static func depth(shape:Dictionary,p:Vector3)->float:return V3.depth(shape,p) if shape.version==3 else V2.depth(shape,p)
static func normal(shape:Dictionary,p:Vector3)->Vector3:return V3.smooth_normal(shape.recipe,p) if shape.version==3 else V2.smooth_normal(shape.recipe,p)
static func material(shape:Dictionary,mode:int,mesh_depth:bool=false)->ShaderMaterial:
 if shape.version==3:return F3.material(shape.seed,shape.lot,shape.extent,mode,mesh_depth)
 return F2.material(shape.seed,shape.lot,shape.extent,mode,mesh_depth)
static func sample(shape:Dictionary,p:Vector3)->Dictionary:
 var thick:=depth(shape,p)
 if shape.version==3:return F3.evaluate(shape.seed,shape.lot,p,shape.extent,thick)
 return F2.evaluate(shape.seed,shape.lot,p,shape.extent,thick)
