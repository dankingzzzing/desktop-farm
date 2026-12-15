extends SceneTree

var checked:=0
var failures:=0

func _initialize() -> void:
 call_deferred("run")

func check(ok: bool,description: String) -> void:
 checked+=1
 if not ok:
  failures+=1
  push_error(description)

func run() -> void:
 var farm:=root.get_node("Farm")
 if not farm.test_mode or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2)
  return
 print("DISH_COUNTER_PID ",OS.get_process_id())
 for tier in [2,3]:
  farm.new_farm(false)
  farm.construction.data().levels.kitchen=tier
  var mail=farm.dish_mail
  var id: String=mail.FEAST_ID if tier==3 else mail.BULK_ID
  check(mail.open_bulk(farm) and mail.accept(farm,id),"actual counter order can be accepted at tier "+str(tier))
  var order: Dictionary=mail.order(id)
  var original:=order.duplicate(true)
  check(mail.progress(farm).contains("备齐即可装车") and not mail.progress(farm).contains("剩余"),"counter order has no misleading deadline")
  farm.day+=7
  mail.sync(farm)
  check(mail.order(id)==original and mail.progress(farm).contains("备齐即可装车"),"counter order remains accepted after crossing its internal fallback date")
  check(mail.minutes_left(farm,order)>0,"counter eligibility does not depend on the old calendar placeholder")
 var mail=farm.dish_mail
 var direct: Dictionary={"id":"dish-fixture","recipe":"veg_soup","quantity":1,"stars":1,"deadline":farm.day+1,"state":"accepted"}
 mail.data={"orders":{"dish-fixture":direct}}
 check(mail.progress(farm).contains("剩余") and mail.time_left_text(farm,direct).contains("分钟"),"ordinary mail preserves its genuine countdown")
 var durations: Array[float]=[]
 for tier in [1,2,3]:
  farm.new_farm(false)
  farm.construction.data().levels.kitchen=tier
  var key:="veg_soup"
  farm.recipe_book[key]={"best_stars":1}
  farm.recipe_mastery[key]=100
  for ingredient in farm.kitchen.RECIPES[key].ingredients:farm.lots.add(ingredient,20)
  var expected:=float(farm.market.cooking_preview(key,2).seconds)
  durations.append(expected)
  check(farm.kitchen.start(farm,key,2) and is_equal_approx(farm.kitchen_data.duration,expected),"actual auto cooking matches tier estimate")
  farm.kitchen.tick(farm,100.)
  var receipt: Dictionary=farm.kitchen.submit_manual_result(farm,farm.kitchen.begin_manual(farm,key,2),{"done":95,"flavor":90,"handling":85,"plate":85})
  check(receipt.get("accepted",false) and is_equal_approx(farm.kitchen_data.duration,farm.kitchen.estimate_duration(farm,key,2,true)),"manual route keeps the original separate finish time")
 check(is_equal_approx(durations[1],durations[0]*.85) and is_equal_approx(durations[2],durations[0]*.70),"visible time changes at each real tier")
 print("DISH_COUNTER ",checked-failures,"/",checked)
 quit(int(failures>0))
