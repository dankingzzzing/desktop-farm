extends SceneTree
## K35: the production folio measured in actual window pixels at three sizes.
## Run on a private native desktop, with "-- --test --save-dir=<fresh directory>".
const Gem:=preload("res://scripts/lapidary_domain.gd")
var farm:Node
var desk:CanvasLayer
var station:Node3D
var passed:=0
var total:=0
var timed_out:=false
func _initialize()->void:
 create_timer(40.).timeout.connect(func():timed_out=true;quit(90))
 call_deferred("run")
func ck(ok:bool,label:String)->void:
 total+=1
 if ok:passed+=1
 else:printerr("FAIL ",label)
func steady()->void:
 for i in 6:await process_frame
func screen_box(c:Control)->Rect2:
 var l:=root.get_visible_rect().size
 var device:=Vector2(root.size)/l
 var xform:=c.get_global_transform_with_canvas()
 return Rect2((xform*Vector2.ZERO)*device,(xform.basis_xform(c.size))*device)
func run()->void:
 farm=root.get_node("Farm")
 var path:String=farm.save_dir
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+path) or not DirAccess.get_files_at(path).is_empty():
  printerr("Refused: fresh explicit test save required.");quit(3);return
 farm.set_process(false)
 root.mode=Window.MODE_WINDOWED
 station=Node3D.new();root.add_child(station)
 desk=load("res://scripts/lapidary_desk.gd").new();root.add_child(desk)
 var baseline:=Array(OS.get_cmdline_user_args()).has("--measure-k34")
 desk.open(station)
 var card:=desk.find_child("LapidaryFieldNotes",true,false) as Control
 var story:Label=desk._story
 var action:=desk.find_child("BuyStone",true,false) as Button
 for size:Vector2i in [Vector2i(1920,1080),Vector2i(900,600),Vector2i(1280,800),Vector2i(900,600)]:
  root.size=size
  await steady()
  var readout:=screen_box(card)
  var glyph_px:float=story.get_theme_font_size("font_size")*screen_box(story).size.y/story.size.y
  var title:=screen_box(action)
  print("FOLIO_MEASURE ",size," sheet=",readout," body_px=",glyph_px," action_h=",title.size.y)
  if baseline:continue
  ck(readout.size.x>=310 and readout.size.x<=393,"physical sheet 310..393px at "+str(size))
  ck(glyph_px>=15. and glyph_px<=18.,"physical body 15..18 px")
  ck(title.size.y>=34. and readout.encloses(title),"full primary button in the lit sheet")
  ck(readout.position.x>float(size.x)*.60 and readout.end.x<=float(size.x),"at least 60% horizontal world unobstructed")
 if baseline:
  print("RESULT K34 FOLIO measure only")
  desk.close();quit(0);return
 for key:String in Gem.LOT_ORDER:
  for face:String in Gem.FACES:
   var wallet:int=farm.coins
   desk.find_child("Lot"+key.capitalize(),true,false).pressed.emit()
   ck(story.text.contains(Gem.LOTS[key].seam),"a real outer seam can be read before purchase")
   var unseen:Array=Gem.LOTS[key][face]
   ck(not story.text.contains(unseen[2]) and not story.text.contains(unseen[3]),"no final pattern or classification in stock hint")
   desk.find_child("BuyStone",true,false).pressed.emit()
   desk.find_child("Face"+face.capitalize(),true,false).pressed.emit()
   ck(story.text.contains("顺") or story.text.contains("沿脉线") or story.text.contains("横过"),"cut direction has a geometric cue")
   ck(not story.text.contains(unseen[2]) and not story.text.contains(unseen[3]) and not story.text.contains(unseen[0]),"no result leaked at the knife")
   var b:=desk.find_child("CutStone",true,false) as Button
   b.grab_focus()
   # A tap on the actual focused control never commits anything or advances the meter.
   key_event(KEY_RIGHT,true)
   await process_frame
   key_event(KEY_RIGHT,false)
   ck(farm.lapidary.snapshot().phase=="rough" and is_zero_approx(desk._meter.value),"tapping resets without producing a cut")
   key_event(KEY_RIGHT,true)
   for i in 450:
    if farm.lapidary.snapshot().phase=="cut":break
    await process_frame
   key_event(KEY_RIGHT,false)
   ck(farm.lapidary.snapshot().phase=="cut" and farm.lapidary.snapshot().face==face,"held right arrow drives to chosen face")
   ck(story.text.contains(unseen[2]) and not story.text.contains(unseen[0]) and not story.text.contains(unseen[3]),"visible cut is readable but unsigned before appraisal")
   var identify:=desk.find_child("AppraiseStone",true,false) as Button
   identify.pressed.emit()
   var receipt:=desk.find_child("DeskReceipt",true,false) as Label
   ck(receipt.visible and receipt.text.contains(unseen[0]) and receipt.text.contains(unseen[3]),"signed certificate visible after commit")
   ck(not b.visible and not action.visible and desk._phase.text.begins_with("04"),"no next purchase on certificate page")
   ck(farm.coins==wallet-int(Gem.LOTS[key].cost),"screen and gestures do not debit twice")
   desk.find_child("Lot"+key.capitalize(),true,false).pressed.emit()
   ck(desk._phase.text.begins_with("01") and not receipt.visible,"explicitly turn back to the rack")
 print("RESULT K35 FOLIO ",passed,"/",total," pid=",OS.get_process_id())
 desk.close();quit(0 if total==passed else 1)
func key_event(k:Key,down:bool)->void:
 var ev:=InputEventKey.new()
 ev.keycode=k
 ev.pressed=down
 root.push_input(ev,true)
