extends SceneTree
## Read isolated copies. One binary fingerprint for all geometry/normals/optical
## attributes, plus the same game's certificate, wallet and seed receipt.
func _initialize()->void:call_deferred("verify")
func verify()->void:
 var farm:=root.get_node("Farm");var args:=Array(OS.get_cmdline_user_args());var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not farm.load_game(false,false):quit(2);return
 var v:Dictionary=farm.lapidary.collection_view()
 if v.collectibles.size()!=1:quit(3);return
 var d:Dictionary=farm.lapidary.collection_item(v.receipts[0].id)
 var expected:=int(args[-1].trim_prefix("--expected="));var ids:Array=d.pieces.keys();ids.sort()
 if d.specimen.version!=expected:quit(4);return
 var raw:=FileAccess.open(slot.path_join("fingerprint.bin"),FileAccess.WRITE);var art=load("res://scripts/lapidary_free_piece_art.gd")
 for id:String in ids:
  var p:Dictionary=d.pieces[id]
  raw.store_var([id,p.vertices,p.indices,p.surfaces,p.volume])
  var mesh:ArrayMesh=art.mesh(p,d.specimen.seed,d.lot,d.facet if id==d.selected else {})
  for k in mesh.get_surface_count():
   raw.store_var([mesh.surface_get_name(k),mesh.surface_get_arrays(k)])
   var mat:=mesh.surface_get_material(k) as ShaderMaterial
   if mat and mat.shader:raw.store_var(mat.shader.resource_path)
 raw.close()
 var payload:=JSON.stringify({"pieces":ids,"wallet":farm.coins,"id":d.specimen,"certificate":d.receipt.certificate,"receipt":v.receipts[0]})
 print("J10_ARCHIVE ",expected," mesh=",FileAccess.get_sha256(slot.path_join("fingerprint.bin"))," ledger=",payload.sha256_text())
 quit(0)
