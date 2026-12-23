extends SceneTree

var checks:=0
var fails:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  fails+=1
  push_error(label)
func _run()->void:
 create_timer(15.).timeout.connect(func():quit(90))
 var impact:Script=load("res://scripts/forge_impact_fx.gd")
 if not impact or not impact.can_instantiate():
  push_error("Production FX script cannot load")
  quit(2)
  return
 root.get_node("Farm").muted=false
 var fx=impact.new()
 root.add_child(fx)
 await process_frame
 if fx._fans.is_empty():
  push_error("Production FX failed initialization")
  quit(2)
  return
 for fast in [false,true]:
  fx.stop()
  var prior_mark:int=fx._surface._mark_i
  var prior_piece:int=fx._surface._piece_i
  fx.play("chip",60,fast)
  var fan:Dictionary=fx._fans[fx._index]
  ck(fan.flash.amount==2 and not fan.streak.emitting,"hold emits two sparks and no streak, fast="+str(fast))
  ck(fx._surface._mark_i==prior_mark and fx._surface._piece_i==prior_piece,"hold no physical surface marks/debris, fast="+str(fast))
  ck(fx._lamp.light_energy<.2,"hold weak flash, fast="+str(fast))
  ck(fx.audio.pitch_scale>=.71 and fx.audio.pitch_scale<=.77 and is_equal_approx(fx.audio.volume_db,-10.2),"hold damped audio pitch/gain, fast="+str(fast))
  ck(fx.audio.stream==fx._sound.BANK["steady"+("_rush" if fast else "" )],"hold uses intact metal not obsolete crack, fast="+str(fast))
  fx.stop()
  fx.play("steady",60,fast)
  fan=fx._fans[fx._index]
  ck(fan.flash.amount>2 and fan.streak.emitting,"normal visible feedback, fast="+str(fast))
  fx.stop()
  fx.play("crit",60,fast)
  ck(fx._lamp.light_energy>=2.0,"great success brighter, fast="+str(fast))
  fx.stop()
 fx.queue_free()
 fx=null
 impact=null
 await process_frame
 await create_timer(.4).timeout
 print("FORGE_FEEDBACK checks=",checks," failures=",fails)
 quit(0 if fails==0 else 1)
