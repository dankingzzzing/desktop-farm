extends "res://tests/lapidary_j8_hall_native.gd"
## Supplemental witnesses only, always after actual transaction/input via the
## ordinary in-game rig. Anchor the side lens to the seated, displayed stone.
func camera_on_material()->void:
 await super.camera_on_material()
 var s:MeshInstance3D=station_session.get("sample")
 var c:=bench.to_local(s.to_global(s.get_aabb().get_center()))
 await camera_witness("j9-rough-profile",c+Vector3(-.38,.10,.36),c,36.)
 await camera_witness("j9-rough-front",c+Vector3(.065,.11,.50),c,35.)

func camera_witness(marker:String,p:Vector3,t:Vector3,f:float,performance_:bool=false)->void:
 if marker in ["00-workshop","06-close-polished"] and Array(OS.get_cmdline_user_args()).has("--j9-art-only"):return
 await super.camera_witness(marker,p,t,f,performance_)
 if marker=="05-close-face":
  var a=saw.get("piece") as MeshInstance3D
  var b=saw.rig.get_node_or_null("CompanionCut") as MeshInstance3D
  if not is_instance_valid(a) or not is_instance_valid(b):return
  var bounds:AABB=(bench.global_transform.affine_inverse()*a.global_transform)*a.get_aabb()
  bounds=bounds.merge((bench.global_transform.affine_inverse()*b.global_transform)*b.get_aabb())
  var center:=bounds.get_center()
  await super.camera_witness("j9-two-retained",center+Vector3(.16,.49,.91),center,45.)
 if marker=="07-close-lit":
  await super.camera_witness("j9-lit-profile",t+Vector3(.24,.14,.43),t,40.)

func record(marker:String)->void:
 if not Array(OS.get_cmdline_user_args()).has("--j9-art-only") or marker.begins_with("j9-") or marker in ["01-intake","02-rind","04-mid-feed","05-close-face","05b-second-cut","07-close-daylight","07-close-lit","08-reload"]:
  await super.record(marker)
 if marker not in ["06-coarse","06-fine","06-polish"]:return
 # Between passes the player can lift the CURRENT stone onto the real inspection
 # rest using the physical lamp button. Do not substitute other material/state.
 var was_on:bool=bool(bench_finish.get("lamp"))
 if not was_on and not await finish_click("Lamp"):return
 var aim:Vector3=bench.to_local(bench_finish.rig.to_global(bench_finish.Rig.inspect_local(bench_finish.rig)))
 await super.camera_witness("j9-"+marker,aim+Vector3(.20,.14,.46),aim,41.)
 var mesh:MeshInstance3D=bench_finish.get("piece")
 var stage_no:Dictionary={"06-coarse":1,"06-fine":2,"06-polish":3}
 var idx:=(mesh.mesh as ArrayMesh).surface_find_by_name("FinishedFacet")
 var material:=mesh.mesh.surface_get_material(idx) as ShaderMaterial if idx>=0 else null
 check(material!=null and int(material.get_shader_parameter("finish_stage"))==int(stage_no[marker]),"witnessed real "+marker+" stage on selected material")
 await super.camera_witness("j9-arc-"+marker,aim+Vector3(-.06,.19,.46),aim,41.)
 if not was_on:await finish_click("Lamp")
