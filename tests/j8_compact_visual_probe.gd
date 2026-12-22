extends "res://tests/j8_compact_yard_review.gd"
func capture_compact()->void:
 # The inherited route freezes its simulation for mechanically repeatable shipping.
 # Let the normal presentation tick settle before judging what a person sees.
 var previous:=game.is_processing()
 game.set_process(true)
 for i in 5:await process_frame
 game.set_process(previous)
 var counts:Dictionary={};var spots:Dictionary={}
 var examined:=0;var entire_off:=0;var seen:=0
 for n:GeometryInstance3D in game.world.find_children("*","GeometryInstance3D",true,false):
  if not n.is_visible_in_tree():continue
  seen+=1
  var boxes:Array[AABB]=[]
  if n is MultiMeshInstance3D and n.multimesh!=null and n.multimesh.mesh!=null and n.multimesh.transform_format==MultiMesh.TRANSFORM_3D:
   var mm:MultiMesh=n.multimesh
   var total:int=mm.instance_count if mm.visible_instance_count<0 else mm.visible_instance_count
   for j in range(total):boxes.append(n.global_transform*mm.get_instance_transform(j)*mm.mesh.get_aabb())
  else:boxes.append(n.global_transform*n.get_aabb())
  for b:AABB in boxes:
   if b.size.x<.20 or b.size.z<.20:continue
   examined+=1
   var any_ground:=false
   for ix in 5:
    for iz in 5:
     if Land.contains(Vector2(b.position.x+b.size.x*ix/4.,b.position.z+b.size.z*iz/4.)):
      any_ground=true;break
    if any_ground:break
   if any_ground:continue
   entire_off+=1
   var group:=str(game.world.get_path_to(n)).get_slice("/",0)
   counts[group]=int(counts.get(group,0))+1
   if not spots.has(group):spots[group]=[str(game.world.get_path_to(n)),b.position,b.size]
 print("J89_F8_OFFLAND nodes=",seen," sampled=",examined," candidates=",entire_off," groups=",counts," sample=",spots)
 await super.capture_compact()
