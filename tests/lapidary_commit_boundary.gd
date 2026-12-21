extends SceneTree
## Isolated desk/ledger contract: a view preview is free; only a durable
## transaction may publish a new phase or certificate. No player slot is read.
const Rules := preload("res://scripts/lapidary_domain.gd")

class Witness extends Node3D:
 var painted: Array = []
 var last_stroke:=0.0
 var furthest:=0.0
 func set_cut_stroke(_face:String,progress:float) -> void:
  last_stroke=progress
  furthest=maxf(furthest,progress)
 func preview_desk(lot: String, face: String, phase: String) -> void:
  painted.append([lot,face,phase])
 func end_desk_preview() -> void:
  pass

var farm: Node
var desk: CanvasLayer
var station: Witness
var slot := ""
var receipts := 0
var count := 0
var failed := 0
var watch := false

func _initialize() -> void:
 create_timer(45.0).timeout.connect(func():quit(90))
 call_deferred("_run")

func verify(condition: bool, label: String) -> void:
 count += 1
 if not condition:
  failed += 1
  printerr("COMMIT_BOUNDARY_FAIL ", label)

func ledger() -> Dictionary:
 var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot.path_join("farm.json")))
 return value if value is Dictionary else {}

func view(id: String) -> Control:
 return desk.find_child(id,true,false) as Control

func press(id: String) -> void:
 var b := view(id) as Button
 verify(is_instance_valid(b),id+" exists")
 if b: b.pressed.emit()


func cut_key(down:bool) -> void:
 var event:=InputEventKey.new()
 event.keycode=KEY_RIGHT
 event.physical_keycode=KEY_RIGHT
 event.pressed=down
 root.push_input(event,true)

func hold_cut(seconds:float=1.25) -> void:
 var button:=view("CutStone") as Button
 button.grab_focus()
 await process_frame
 cut_key(true)
 await create_timer(seconds).timeout
 cut_key(false)
 await process_frame

func verify_view(phase: String) -> void:
 verify((view("BuyStone").is_visible_in_tree())==(phase=="empty"),"buy visibility "+phase)
 verify((view("CutStone").is_visible_in_tree())==(phase=="rough"),"cut visibility "+phase)
 verify((view("AppraiseStone").is_visible_in_tree())==(phase=="cut"),"appraise visibility "+phase)
 verify(not station.painted.is_empty() and station.painted.back()[2]==phase,"3D preview reflects committed phase: "+phase)

func lock_slot(enable: bool) -> void:
 var d := slot.path_join("farm.writing")
 var f := d.path_join("writer")
 if enable:
  verify(DirAccess.make_dir_absolute(d)==OK,"create isolated writer lock")
  var writer:=FileAccess.open(f,FileAccess.WRITE)
  verify(writer!=null,"open isolated lock marker")
  if writer:
   writer.store_string("test-only competing writer")
   writer.close()
 else:
  verify(DirAccess.remove_absolute(f)==OK,"clear isolated marker")
  verify(DirAccess.remove_absolute(d)==OK,"clear isolated lock")

func unchanged(phase: String, button: String, blocked_by: String) -> void:
 var before: Dictionary = farm.lapidary.snapshot()
 var balance: int = farm.coins
 var disk := ledger()
 var before_receipts := receipts
 if blocked_by=="lock":lock_slot(true)
 if blocked_by=="pause":farm.paused=true
 if button=="CutStone":await hold_cut()
 else:press(button)
 verify_view(phase)
 verify(farm.lapidary.snapshot()==before and farm.coins==balance,"rejected live state "+blocked_by+"/"+phase)
 verify(ledger()==disk,"rejected disk state "+blocked_by+"/"+phase)
 verify(receipts==before_receipts,"rejected calls issue no certificate/update "+blocked_by+"/"+phase)
 if blocked_by=="lock":lock_slot(false)
 if blocked_by=="pause":farm.paused=false
 desk.close()
 desk.open(station)
 verify_view(phase)

func guard_post_write() -> void:
 if not watch:return
 var d: Dictionary = farm.lapidary.snapshot()
 var persisted := ledger()
 verify(persisted.lapidary==JSON.parse_string(JSON.stringify(d)) and int(persisted.coins)==farm.coins,"signals never publish stale snapshot after durable write")
 # This deliberately re-enters at a moment where appraise/cut/buy would
 # otherwise be legal. No second action can be committed by a subscriber.
 if d.phase=="rough":verify(not farm.lapidary.cut("across"),"subscriber cannot cut while buy is publishing")
 elif d.phase=="cut":verify(not farm.lapidary.appraise(),"subscriber cannot certify while cut is publishing")
 else:verify(not farm.lapidary.buy("apricot"),"subscriber cannot repurchase while certificate is publishing")

func _run() -> void:
 farm=root.get_node("Farm")
 slot=farm.save_dir
 if not farm.test_mode or not slot.get_file().begins_with("k35-lapidary-domain-") or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  printerr("Refusing to write outside a fresh explicit K35 test slot.")
  quit(2)
  return
 farm.set_process(false)
 # Actual serialized K34 schema, with two earlier records and one rough stone.
 var fixture: Dictionary=farm.save_snapshot()
 var k34={"phase":"rough","lot":"violet","face":"","album":{"dew":{"along":true},"apricot":{"across":true}},"last":{"lot":"apricot","face":"across"}}
 fixture.lapidary=k34.duplicate(true)
 fixture.coins=37
 var fp:=FileAccess.open(slot.path_join("farm.json"),FileAccess.WRITE)
 fp.store_string(JSON.stringify(fixture));fp.close()
 verify(farm.load_game() and farm.lapidary.snapshot()==k34 and farm.coins==37,"reopen legacy populated K34 ledger")
 farm.lapidary.updated.connect(func():receipts+=1)
 farm.save_status_changed.connect(guard_post_write)
 station=Witness.new(); root.add_child(station)
 desk=load("res://scripts/lapidary_desk.gd").new(); root.add_child(desk);desk.open(station)
 verify_view("rough")
 verify(not str(desk.get("_story").text).contains(Rules.LOTS.violet.along[3]) and not str(desk.get("_story").text).contains(Rules.LOTS.violet.across[3]),"rough stone has clues, no exact certificate grade")
 press("FaceAcross")
 verify(receipts==0 and ledger().lapidary==k34 and farm.lapidary.snapshot()==k34,"cut-direction preview does not modify K34 receipt")
 await unchanged("rough","CutStone","lock")
 await unchanged("rough","CutStone","pause")
 press("FaceAcross")
 # There is no synthetic button shortcut; a tap must not cut or publish.
 press("CutStone");await hold_cut(0.05)
 verify(station.furthest>0. and station.last_stroke==0. and farm.lapidary.snapshot()==k34 and receipts==0,"press signal does nothing, short real stroke moves then resets without cutting")
 # Mouse uses the actual hit rectangle, independently of keyboard focus.
 var center:Vector2=view("CutStone").get_global_rect().get_center()
 var move:=InputEventMouseMotion.new()
 move.position=center;move.global_position=center
 root.push_input(move,true)
 var click:=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_LEFT;click.position=center;click.global_position=center;click.pressed=true
 station.furthest=0.
 root.push_input(click,true)
 await create_timer(.14).timeout
 var up:=click.duplicate() as InputEventMouseButton
 up.pressed=false;root.push_input(up,true)
 await process_frame
 verify(station.furthest>0. and station.last_stroke==0. and farm.lapidary.snapshot()==k34 and receipts==0,"pointer stroke drives blade; early release recovers without changing K34 receipt")
 # A partially traversed stroke must not survive closing/reopening the desk.
 (view("CutStone") as Button).grab_focus()
 await process_frame
 cut_key(true)
 await create_timer(0.25).timeout
 desk.close()
 cut_key(false)
 desk.open(station)
 await create_timer(1.1).timeout
 verify(farm.lapidary.snapshot()==k34 and receipts==0,"leaving a partly cut stone cannot commit in background")
 # A fresh incomplete hold must not complete from a hidden stale remainder.
 await hold_cut(0.68)
 verify(farm.lapidary.snapshot()==k34 and receipts==0,"short fresh stroke does not inherit old progress")
 watch=true
 await hold_cut()
 watch=false
 verify_view("cut")
 verify(receipts==1 and farm.lapidary.snapshot().face=="across" and farm.coins==37,"one free cut to chosen face")
 var cut:Dictionary=farm.lapidary.snapshot()
 verify(farm.load_game() and farm.lapidary.snapshot()==cut and ledger().lapidary==cut,"reload exact cut")
 await unchanged("cut","AppraiseStone","lock")
 await unchanged("cut","AppraiseStone","pause")
 watch=true;press("AppraiseStone");watch=false
 verify_view("archive")
 verify(view("LotDew").is_visible_in_tree() and not view("BuyStone").is_visible_in_tree(),"certificate replaces shop; cannot re-buy on stale focus")
 verify((view("DeskReceipt") as Label).text.contains(Rules.LOTS.violet.across[0]),"certificate name only after saved appraisal")
 press("LotDew")
 verify_view("empty")
 verify(receipts==2 and farm.lapidary.snapshot().last=={"lot":"violet","face":"across"} and farm.coins==37,"exactly one newly certified K34 specimen")
 var album: Dictionary=farm.lapidary.snapshot().album
 verify(album=={"dew":{"along":true},"apricot":{"across":true},"violet":{"across":true}},"all K34 and K35 album entries retained")
 press("LotDew")
 await unchanged("empty","BuyStone","lock")
 await unchanged("empty","BuyStone","pause")
 watch=true;press("BuyStone");watch=false
 verify_view("rough")
 verify(receipts==3 and farm.coins==29 and ledger().lapidary.lot=="dew","buy uses original price once")
 verify(not farm.lapidary.buy("dew") and receipts==3 and farm.coins==29,"replayed buy cannot double debit")
 desk.close();desk.queue_free();station.queue_free()
 print("LAPIDARY_COMMIT_BOUNDARY ",count-failed,"/",count)
 quit(1 if failed else 0)