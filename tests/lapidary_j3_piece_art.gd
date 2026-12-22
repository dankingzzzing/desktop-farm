extends SceneTree
const Art=preload("res://scripts/lapidary_free_piece_art.gd")
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const Rough=preload("res://scripts/lapidary_rough_v1.gd")
const LOTS:=["dew","apricot","violet"]
const AXES:=[Vector3(.33,.19,1.),Vector3(1.,-.16,.18),Vector3(-.42,1.,-.22)]
var checks:=0
var failures:=0
var max_depth_error:=0.
var max_area_error:=0.
var max_build_ms:=0.
var max_triangles:=0

func _initialize()->void:
 call_deferred("_run")

func check(condition:bool,entry:String)->void:
 if condition:
  checks+=1
 else:
  failures+=1
  printerr(entry)

func _area(v:PackedVector3Array,ix:PackedInt32Array)->float:
 var area:=0.
 for i in range(0,ix.size(),3):
  area+=(v[ix[i+2]]-v[ix[i]]).cross(v[ix[i+1]]-v[ix[i]]).length()*.5
 return area

func _bounds(v:PackedVector3Array)->AABB:
 var box:=AABB(v[0],Vector3.ZERO)
 for p in v:box=box.expand(p)
 return box

func _check_piece(piece:Dictionary,seed:int,lot:String,profile:Dictionary,label:String)->void:
 var before:=Time.get_ticks_usec()
 var output:=Art.mesh(piece,seed,lot)
 max_build_ms=maxf(max_build_ms,float(Time.get_ticks_usec()-before)/1000.)
 var positions:PackedVector3Array=piece.vertices
 var triangles:PackedInt32Array=piece.indices
 var tags:PackedInt32Array=piece.surfaces
 var source_types:=[PackedInt32Array(),PackedInt32Array()]
 for i in tags.size():
  for j in 3:source_types[tags[i]].append(triangles[i*3+j])
 var extent:=_bounds(positions)
 var actual:=output.get_aabb()
 check(extent.position.distance_to(actual.position)<2e-6 and extent.end.distance_to(actual.end)<2e-6,label+" same physical extent")
 var num:=0
 for i in 2:
  if not source_types[i].is_empty():num+=1
 check(output.get_surface_count()==num,label+" only actual tagged surfaces")
 var total_triangles:=0
 for surface in output.get_surface_count():
  var tag:=1 if output.surface_get_name(surface)=="SawnSection" else 0
  var arrays:=output.surface_get_arrays(surface)
  var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var uv2:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
  var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
  var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
  var m:=output.surface_get_material(surface) as ShaderMaterial
  total_triangles+=indices.size()/3
  var normal_ok:=true
  var depth_error:=0.
  var interior_depth:=0.
  for j in range(0,indices.size(),3):
   var a:=v[indices[j]]
   var winding:=(v[indices[j+2]]-a).cross(v[indices[j+1]]-a)
   # Very narrow physically legal clipped faces need a finite normal,
   # but quantized vertex buffers can lose preferred normals on tiny tris.
   if winding.length_squared()>1e-14:
    normal_ok=normal_ok and winding.normalized().dot(normals[indices[j]])>.999
  for j in v.size():
   var d:=maxf(0.,Rough.depth(profile,v[j])) if tag==1 else 0.
   interior_depth=maxf(interior_depth,uv2[j].x)
   depth_error=maxf(depth_error,absf(d-uv2[j].x))
  var source_area:=_area(positions,source_types[tag])
  var area_error:=absf(source_area-_area(v,indices))
  max_depth_error=maxf(max_depth_error,depth_error)
  max_area_error=maxf(max_area_error,area_error)
  check(area_error<.000003,label+" no topology/area added by tessellation tag %d" % tag)
  check(normal_ok,label+" original clockwise normals tag %d" % tag)
  check(depth_error<.000003,label+" original parent body depth tag %d" % tag)
  check(m!=null and m.get_shader_parameter("surface_mode")==tag and
   m.get_shader_parameter("use_mesh_depth")==bool(tag),label+" rind vs actual section material tag %d" % tag)
  if tag==1:
   check(interior_depth>.003,label+" section actually samples beneath rind")
 max_triangles=maxi(max_triangles,total_triangles)

func _run()->void:
 check(Art.mesh({},123,"dew").get_surface_count()==0,"invalid shape renders no invented piece")
 for lot:String in LOTS:
  var seed:=194521+LOTS.find(lot)*15011
  var piece:=Cut.root(seed,lot)
  var profile:=Rough.profile(seed,lot)
  _check_piece(piece,seed,lot,profile,lot+" parent")
  for index in AXES.size():
   var axis:Vector3=AXES[index].normalized()
   var high:=-INF
   var low:=INF
   for p:Vector3 in piece.vertices:
    high=maxf(high,axis.dot(p))
    low=minf(low,axis.dot(p))
   var cut:=Cut.split(piece,axis,lerpf(low,high,.48))
   check(not cut.is_empty(),lot+" section sample %d legal" % index)
   if cut.is_empty():break
   for side:String in ["negative","positive"]:
    _check_piece(cut[side],seed,lot,profile,lot+" cut %d %s" % [index,side])
   piece=cut.positive if cut.positive.volume>cut.negative.volume else cut.negative
 print("J3_ART PID=%d passed=%d failed=%d max_depth_error_m=%.9f max_area_error_m2=%.9f max_generated_triangles=%d max_cpu_build_ms=%.3f" %
  [OS.get_process_id(),checks,failures,max_depth_error,max_area_error,max_triangles,max_build_ms])
 quit(0 if failures==0 else 1)
