extends SceneTree
## Run against a COPY of a real V1/V2 collected game save; never against the live user slot.
## With --verify-v1 expects V1; default expects V2. Compare binary pieces + printed certificate with frozen J7.
func _initialize()->void:call_deferred("verify")
func verify()->void:
 var farm:=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or slot==OS.get_user_data_dir() or not slot.is_absolute_path() or not flags.has("--save-dir="+slot):quit(2);return
 if not FileAccess.file_exists(slot.path_join("farm.json")) or not farm.load_game(false,false):quit(3);return
 var cv:Dictionary=farm.lapidary.collection_view()
 if cv.receipts.size()!=1 or cv.collectibles.size()!=1:quit(4);return
 var row:Dictionary=cv.receipts.front();var data:Dictionary=farm.lapidary.collection_item(row.id)
 var ids:Array=data.pieces.keys();ids.sort()
 var sig:Array=[]
 var raw:=FileAccess.open(slot.path_join("verified-legacy-mesh.bin"),FileAccess.WRITE)
 if raw==null:quit(6);return
 for id:String in ids:
  var p:Dictionary=data.pieces[id]
  raw.store_var([str(id),p.vertices,p.indices,p.surfaces,p.volume])
  sig.append([id,p.vertices.size(),hash(p.vertices),hash(p.indices),hash(p.surfaces),snappedf(p.volume,1e-10)])
 raw.close()
 var detail:Dictionary={"wallet":farm.coins,"specimen":data.specimen,"pieces":sig,"certificate":data.receipt.certificate,"receipt":row}
 print("J7_ARCHIVE_FINGERPRINT ",JSON.stringify(detail))
 var expected:=1 if flags.has("--verify-v1") else 2
 quit(0 if data.specimen.version==expected else 5)
