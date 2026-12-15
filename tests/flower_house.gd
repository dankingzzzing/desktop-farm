extends SceneTree

var farm: Node
var house: RefCounted
var total:=0
var failed:=0

func _initialize() -> void:
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 total+=1
 if not ok:
  failed+=1
  printerr("FLOWER_FAIL ",label)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  quit(2)
  return
 farm.coins=1600
 farm.seeds=40
 var journey: RefCounted=farm.journey
 farm.yard.check_space=func(_p: Vector2,_r: float,_road: bool):return ""
 house=farm.yard.nursery
 check(house.sow("daisy")!="" and house.upgrade()!="","no flowers without building")
 check(not journey.place("garland",Vector2(2,3)) and not journey.place("fountain",Vector2(3,5)),"collection locks")
 check(journey.place("glasshouse",Vector2(4,4)) and farm.coins==1455,"foundation")
 check(not journey.place("glasshouse",Vector2(0,1)) and house.parcel().id==1,"single house")
 check(house.upgrade()!="" and house.sow("poppy")!="" and house.sow("bad")!="","locked varieties")
 farm.seeds=0
 check(house.sow("daisy")!="" and house.phase()==0,"no seeds")
 farm.seeds=30
 var save: String=farm.save_dir
 farm.save_dir=save.path_join("missing")
 check(house.sow("daisy")!="" and house.phase()==0 and farm.seeds==30,"sowing rollback")
 farm.save_dir=save
 check(house.sow("daisy")=="" and farm.seeds==29 and house.phase()==1,"seedling")
 check(house.sow("daisy")!="" and not journey.remove_decor(1),"cannot overwrite the batch or refund a busy house")
 farm.paused=true
 farm.advance(300.)
 check(house.remaining()==90,"editor pauses growth")
 farm.paused=false
 farm.active_seconds+=48.
 house.tick()
 check(house.phase()==2 and house.harvest()!="","buds cannot be sold")
 check(journey.place("glasshouse",Vector2(9,3),1.5,1) and house.parcel().x==9 and house.remaining()==42 and farm.coins==1455,"free move in progress")
 check(farm.load_game(false) and house.remaining()==42 and house.state().flower=="daisy" and house.parcel().yaw==1.5,"resume after move")
 house.resume_after(-12.)
 check(house.remaining()==42,"ignore negative clock jumps")
 house.resume_after(20.)
 check(house.remaining()==22 and house.phase()==2,"partial offline growth")
 house.resume_after(28800.)
 check(house.phase()==3 and farm.coins==1455 and house.total()==0 and farm.seeds==29,"offline limited to current batch without auto-sale")
 house.resume_after(30.)
 check(house.remaining()==0 and farm.active_seconds==48.,"offline does not advance world clock")
 check(farm.load_game(false) and house.remaining()==42,"manual restore skips offline growth")
 farm.active_seconds+=42.
 house.tick()
 check(house.phase()==3 and house.remaining()==0,"in bloom")
 farm.save_dir=save.path_join("missing")
 check(house.harvest()!="" and farm.coins==1455 and house.phase()==3 and house.total()==0,"harvest rollback")
 farm.save_dir=save
 check(house.harvest()=="" and farm.coins==1471 and house.total()==1 and house.harvest()!="","one payment")
 check(house.sow("daisy")=="","replant")
 farm.active_seconds+=90.
 check(house.harvest()=="" and house.total()==2,"upgrade milestone")
 farm.save_dir=save.path_join("missing")
 check(house.upgrade()!="" and house.state().level==1 and farm.coins==1487,"upgrade rollback")
 farm.save_dir=save
 check(house.upgrade()=="" and house.state().level==2 and farm.coins==1267,"second level")
 for i in 3:
  check(house.sow("poppy")=="","poppy "+str(i))
  farm.active_seconds+=160.
  check(house.harvest()=="","sell poppies")
 check(house.total()==8 and house.state().album.poppy==6,"two bouquets at level two")
 check(journey.place("garland",Vector2(3,3)) and not journey.place("fountain",Vector2(0,0)),"first unlock")
 check(house.upgrade()=="" and house.state().level==3 and house.upgrade()!="","third level cap")
 for i in 2:
  check(house.sow("iris")=="","sow iris")
  farm.active_seconds+=260.
  check(house.harvest()=="","sell iris")
 check(house.total()==14 and journey.place("fountain",Vector2(0,0)),"second unlock")
 var money: int=farm.coins
 check(journey.remove_decor(1) and farm.coins==money+145 and house.parcel().is_empty(),"pack idle house")
 check(journey.place("glasshouse",Vector2(4,7)) and house.state().level==3 and farm.coins==money,"rebuild without losing upgrades or generating money")
 check(farm.load_game(false) and house.total()==14 and house.state().level==3,"album and building restored")
 var snap: Dictionary=farm.save_snapshot()
 snap.progress_data.yard.nursery={"level":8,"ready":"invalid","flower":"missing","album":[1]}
 snap.progress_data.decor.append(house.parcel().duplicate())
 check(farm._write_save(snap,"farm.json") and farm.load_game(false) and house.phase()==0 and house.total()==0 and farm.progress_data.decor.size()==3,"malformed and duplicate data")
 print("FLOWER_HOUSE ",total-failed,"/",total)
 quit(int(failed>0))
