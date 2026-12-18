extends SceneTree

var total:=0
var failures:=0
var farm: Node
var yard: RefCounted

func _initialize() -> void:
 create_timer(30.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(condition: bool,label: String) -> void:
 total+=1
 if not condition:
  failures+=1
  printerr("YARD_FAIL ",label)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  quit(2)
  return
 farm.new_farm()
 farm.paused=true
 yard=farm.yard
 yard.check_space=func(p: Vector2,_r: float,_road: bool):return "water" if p.x<0. else ""
 var journey: RefCounted=farm.journey
 check(yard.cells.is_empty() and yard.review().rank==0 and not yard.visitor().open,"fresh state")
 var line: Dictionary={}
 for i in range(5):line[Vector2i(i,0)]="stone"
 var broken:=line.duplicate()
 broken[Vector2i(-1,0)]="stone"
 check(yard.pave(broken).has("error") and farm.coins==100 and yard.cells.is_empty(),"blocked stroke leaves every cell unchanged")
 check(yard.quote(line).cost==10 and yard.cells.is_empty(),"quote does not spend")
 var purchase: Dictionary=yard.pave(line)
 check(farm.coins==90 and purchase.before.size()==5 and yard.review().path==5,"five tiles")
 check(yard.pave(line).before.is_empty() and farm.coins==90,"same material never charged twice")
 var change: Dictionary=yard.pave({Vector2i.ZERO:"brick"})
 check(change.cost==4 and farm.coins==86,"pay only price difference")
 check(yard.pave(change.before).cost==-4 and farm.coins==90,"undo refit")
 check(yard.pave({Vector2i(2,0):""}).cost==-2 and yard.review().path==2,"disconnected segments do not add up")
 check(yard.pave(line).cost==2,"reconnect")
 check(yard.overlaps(Rect2(-.5,-.3,.2,.2)) and not yard.overlaps(Rect2(6,6,1,1)),"footprint intersection")
 check(not journey.place("tree",Vector2(2,2)),"level gate")
 check(journey.place("flowers",Vector2(2,2)) and farm.coins==72,"buy")
 check(not journey.place("fern",Vector2(2,2)) and farm.coins==72,"overlap")
 check(journey.place("fern",Vector2(3,3)) and yard.review().rank==1,"two kinds attract guests")
 check(journey.place("fern",Vector2(4,4),PI,2) and farm.coins==60 and farm.progress_data.decor[1].yaw==PI,"free move and rotate")
 check(not journey.place("tree",Vector2(5,5),0.,2),"cannot exchange a cheap item for a tree")
 check(yard.host()!="" and farm.coins==60,"missing goods")
 farm.lots.add("carrot",1,{"stars":5})
 farm.lots.add("carrot",1)
 var v: Dictionary=yard.visitor()
 var wood: int=farm.construction.stock("wood")
 check(yard.host()=="" and farm.coins==60+v.coins and farm.construction.stock("wood")==wood+1,"visit payout")
 check(farm.inventory.carrot==1 and farm.inventory_lots.carrot[0].stars==5,"lowest quality first")
 check(yard.host()!="" and yard.state().visits==1,"no double collection")
 check(farm.load_game(false) and yard.cells.size()==5 and yard.visitor().done and farm.progress_data.decor.size()==2,"reload daily lock and road")
 farm.day+=1
 check(yard.visitor().key=="tomato" and not yard.visitor().done,"next guest")
 farm.coins=3000
 check(yard.renovate("house","sage")!="" and farm.coins==3000,"building prerequisite")
 for id in yard.FINISHES:farm.construction.data().levels[id]=3
 check(yard.renovate("house","sage")=="" and farm.coins==2890,"first renovation")
 check(yard.renovate("house","dusk")=="" and farm.coins==2605,"second renovation")
 check(yard.renovate("house","rose")!="" and farm.coins==2605,"max tier")
 check(yard.renovate("house","rose",true)=="" and farm.coins==2605,"free recolour")
 check(farm.load_game(false) and yard.finish("house").color=="rose" and yard.finish("house").tier==2,"permanent finish")
 farm.coins=0
 check(yard.pave({Vector2i(1,2):"stone"}).has("error") and yard.cells.size()==5,"insufficient funds")
 check(journey.remove_decor(1) and not journey.remove_decor(1) and farm.coins==18 and not yard.visitor().open,"refund once and re-evaluate rank")
 farm.coins=1000
 farm.lots.add("tomato",1)
 check(journey.place("lamp",Vector2(0,2)),"place lamp")
 var before: Dictionary=farm.save_snapshot().duplicate(true)
 var prev_dir: String=farm.save_dir
 farm.save_dir=prev_dir.path_join("does-not-exist")
 check(yard.pave(purchase.before).has("error") and yard.cells.size()==5,"road save failure")
 check(not journey.remove_decor(2) and not journey.place("fern",Vector2(2,6),0.,2) and not journey.place("fern",Vector2(1,7)),"decoration save failures")
 check(yard.renovate("fields","sage")!="" and yard.renovate("house","sage",true)!="","finish save failures")
 check(yard.host()!="","guest save failure")
 farm.save_dir=prev_dir
 var after: Dictionary=farm.save_snapshot()
 for k in ["coins","inventory","inventory_lots","progress_data"]:check(after[k]==before[k],"rollback "+k)
 farm.progress_data.yard={"roads":[null,[0,1,"bad"],[1,1,"brick"],[1,1,"brick"]],"finishes":{"house":{"tier":85,"color":"bad"}}}
 farm.progress_data.decor=[{"id":1},{"id":2,"key":"bad"},{"key":"fern","x":1,"z":2}]
 yard.setup(farm)
 check(yard.cells.size()==1 and yard.finish("house").tier==2 and yard.finish("house").color=="sage","sanitize malformed yard")
 check(farm.progress_data.decor.size()==1 and farm.progress_data.decor[0].yaw==0.,"sanitize legacy props")
 farm.progress_data.erase("yard")
 yard.setup(farm)
 check(yard.cells.is_empty() and yard.state().finishes.is_empty() and farm.progress_data.decor.size()==1,"legacy save")
 farm.coins=10000
 var route:=preload("res://scripts/yard_route.gd").new()
 var wall: Dictionary={Vector2i(1,0):true}
 yard.check_space=func(at: Vector2,_r: float,_road: bool):return "wall" if wall.has(yard.cell(at)) else ""
 route.begin(Vector2i.ZERO,true)
 var detour: Dictionary=route.connect_to(yard,Vector2i(2,0),"stone")
 check(detour.size()==5 and route.error=="" and not detour.has(Vector2i(1,0)),"path bends around an obstacle")
 wall[Vector2i(2,0)]=true
 check(yard.pave(detour).has("error") and yard.cells.is_empty(),"commit rechecks the cached preview")
 route.begin(Vector2i.ZERO,true)
 route.connect_to(yard,Vector2i(2,0),"stone")
 check(route.error!="","blocked endpoint")
 for dir in route.DIRECTIONS:wall[dir]=true
 route.begin(Vector2i.ZERO,true)
 route.connect_to(yard,Vector2i(4,0),"stone")
 check(route.error!="","unreachable goal")
 wall.clear()
 var full: Dictionary={}
 for z in 16:
  for x in 24:full[Vector2i(x-12,z-8)]="brick"
 check(yard.pave(full).cost==2304 and yard.review().path==384,"maximum connected network")
 check(yard.pave({Vector2i(30,0):"timber"}).has("error") and farm.coins==7696,"reject extra cell")
 check(farm.load_game(false) and yard.cells.size()==384 and yard.review().path==384,"large map survives save")
 var seeds: int=farm.seeds
 var feed: int=farm.feed
 farm.save_dir=prev_dir.path_join("does-not-exist")
 farm.buy_decoration("lanterns")
 farm.buy_supply("seed")
 farm.buy_supply("feed")
 check(farm.coins==7696 and not farm.decorations.lanterns and farm.seeds==seeds and farm.feed==feed,"legacy shop rollback")
 farm.save_dir=prev_dir
 _plans()
 _custom()
 _themes()
 print("YARD_ECONOMY ",total-failures,"/",total)
 quit(int(failures>0))

func _plans() -> void:
 farm.new_farm()
 farm.paused=true
 yard=farm.yard
 var anchor:=Vector2i.ZERO
 var plots=preload("res://scripts/yard_plans.gd")
 yard.check_space=func(p: Vector2,_radius: float,_road: bool):return "water" if p.x<-.8 else ""
 check(yard.build_plan("walk",anchor,0).has("error") and yard.cells.is_empty(),"last few cells blocked")
 yard.check_space=func(_p: Vector2,_radius: float,road: bool):return "" if road else "fixed obstacle"
 check(yard.build_plan("walk",anchor,0).has("error") and farm.coins==100 and farm.progress_data.decor.is_empty(),"prop obstruction leaves road empty")
 yard.check_space=func(_p: Vector2,_radius: float,_road: bool):return ""
 farm.coins=39
 check(yard.build_plan("walk",anchor,1).has("error") and farm.coins==39,"combined price is required")
 farm.coins=100
 var previous: String=farm.save_dir
 farm.save_dir=previous.path_join("missing")
 var id: int=farm.progress_data.next_decor
 check(yard.build_plan("walk",anchor,1).has("error") and farm.coins==100 and yard.cells.is_empty() and farm.progress_data.decor.is_empty() and farm.progress_data.next_decor==id,"plan rollback")
 farm.save_dir=previous
 check(yard.build_plan("walk",anchor,1).cost==40 and farm.coins==60 and yard.cells.has(Vector2i(0,2)),"rotated blueprint")
 check(yard.visitor().open and yard.review().path==5 and yard.review().variety==2,"starter qualifies")
 check(yard.build_plan("walk",anchor,1).has("error") and farm.coins==60,"no double stamp")
 check(farm.load_game(false) and farm.progress_data.decor.size()==2 and yard.cells.size()==5,"combined persistence")
 farm.coins=5000
 check(yard.build_plan("seat",Vector2i(12,0),0).has("error"),"respect level requirement")
 check(yard.build_plan("square",Vector2i(25,0),0).has("error"),"respect album requirement")
 farm.progress_data.xp=800
 yard.nursery.state().album.iris=14
 for key in plots.DESIGNS:
  for turn in 4:
   var plot: Dictionary=plots.layout(yard,key,Vector2i(20,20),turn)
   var clear:=true
   var positions: Array=[]
   for item in plot.items:
    var point:=Vector2(item.x,item.z)
    var r: float=farm.journey.DECOR[item.key].radius
    for tile in plot.paths:
     if Rect2(yard.center(tile)-Vector2.ONE*yard.TILE*.5,Vector2.ONE*yard.TILE).grow(r).has_point(point):clear=false
    for other in positions:
     if point.distance_to(other.point)<r+other.r+.08:clear=false
    positions.append({"point":point,"r":r})
   check(clear,"internal layout %s / %d"%[key,turn])
 check(not yard.build_plan("seat",Vector2i(12,0),3).has("error"),"tea garden")
 check(not yard.build_plan("square",Vector2i(25,0),2).has("error"),"fountain square")
 check(yard.review().path==20 and farm.progress_data.decor.size()==19,"plaza connected with a clear centre")
 farm.construction.data().levels.house=3
 var money: int=farm.coins
 check(yard.renovate("house","honey")!="" and farm.coins==money,"preview-only colour cannot be bought")
 check(yard.renovate("house","rose")=="","normal finish remains available")
 for day in range(1,8):
  farm.day=day
  var guest: Dictionary=yard.visitor()
  farm.lots.add(guest.key,guest.amount)
  check(yard.host()=="" and yard.host()!="" and yard.state().visits==day,"daily visit "+str(day))
  check((yard.color_reason("honey")=="")==(day>=3) and (yard.color_reason("wisteria")=="")==(day>=7),"dye milestones "+str(day))
  money=farm.coins
  check((yard.renovate("house","wisteria",true)=="")==(day>=7) and farm.coins==money,"gated free repaint "+str(day))
 check(farm.load_game(false) and yard.state().visits==7 and yard.finish("house").color=="wisteria","visitor reward persists")

func _custom() -> void:
 farm.new_farm()
 farm.paused=true
 yard=farm.yard
 yard.check_space=func(_p: Vector2,_radius: float,_road: bool):return ""
 var plans=preload("res://scripts/yard_plans.gd")
 var start:=Vector2i(-3,-3)
 var end:=Vector2i(3,3)
 check(yard.save_plan("garden1",start,end)!="","empty selection")
 check(yard.build_plan("garden1",start,0).has("error"),"empty slot")
 check(yard.build_plan("walk",Vector2i.ZERO,1).cost==40,"garden source")
 check(yard.save_plan("garden1",end,start)=="" and farm.coins==60,"reversed rectangle is free")
 check(yard.save_plan("garden2",start,Vector2i(12,0))!="","oversize selection")
 check(farm.load_game(false) and yard.state().plans.size()==1,"plan survives reload")
 var plot: Dictionary=plans.layout(yard,"garden1",Vector2i.ZERO,1)
 check(plot.paths.has(Vector2i(-2,0)) and plot.paths.size()==5 and plot.items.size()==2 and plot.cost==40,"rotate paths and copy both props")
 check(is_equal_approx(absf(plot.items[0].yaw),PI),"preserve original plus new angle")
 var previous: String=farm.save_dir
 farm.save_dir=previous.path_join("missing")
 check(yard.delete_plan("garden1")!="" and yard.state().plans.has("garden1"),"failed deletion preserves layout")
 check(yard.save_plan("garden1",Vector2i.ZERO,Vector2i.ZERO)!="" and yard.state().plans.garden1.items.size()==2,"failed overwrite preserves slot")
 farm.save_dir=previous
 check(yard.build_plan("garden1",Vector2i.ZERO,0).has("error") and farm.coins==60,"copy respects original")
 check(yard.build_plan("garden1",Vector2i(10,10),1).cost==40 and farm.coins==20 and farm.progress_data.decor[2].id!=farm.progress_data.decor[0].id,"copy issues distinct IDs")
 check(yard.build_plan("garden1",Vector2i(20,10),2).has("error") and farm.coins==20,"copy requires funds")
 check(yard.save_plan("garden2",Vector2i.ZERO,Vector2i.ZERO)=="" and yard.build_plan("garden2",Vector2i(20,10),2).cost==2,"road-only blueprint")
 var loc: Dictionary=farm.progress_data.decor[1]
 var tile: Vector2i=yard.cell(Vector2(loc.x,loc.z))
 check(yard.save_plan("garden3",tile,tile)=="" and yard.build_plan("garden3",Vector2i(30,10),3).cost==12,"prop-only blueprint")
 farm.coins=900
 check(farm.journey.place("glasshouse",Vector2(30,30)) and yard.save_plan("garden4",Vector2i(39,39),Vector2i(41,41))!="","exclude production facilities")
 for bad in [null,{},{"tiles":[[0,0,"stone"],[0,0,"stone"]],"items":[]},{"tiles":[],"items":[["glasshouse",0,0,0]]},
   {"tiles":[[0,0,"stone"]],"items":[["lamp",0,0,0]]},{"tiles":[],"items":[["lamp",0,0,0],["lamp",0,0,1]]},
   {"tiles":[],"items":[["lamp",NAN,0,0]]},{"tiles":[[0,0,"fake"]],"items":[]}]:
  yard.state().plans.garden4=bad
  yard.setup(farm)
  check(yard.state().plans.size()==3 and not yard.state().plans.has("garden4"),"invalid slot discarded independently")

 check(yard.delete_plan("walk")!="" and yard.delete_plan("garden2")=="" and farm.load_game(false) and not yard.state().plans.has("garden2"),"remove only custom slot and persist")

func _themes() -> void:
 farm.new_farm()
 farm.paused=true
 yard=farm.yard
 yard.check_space=func(_p: Vector2,_radius: float,_road: bool):return ""
 farm.progress_data.xp=850
 farm.coins=4000
 farm.construction.data().levels.house=3
 yard.nursery.state().album.iris=14
 check(yard.claim_color("nothing")!="" and yard.claim_color("willow")!="","claim needs valid theme and real garden")
 check(yard.renovate("house","willow")!="" and farm.coins==4000,"locked dye cannot be purchased")
 check(yard.build_plan("walk",Vector2i.ZERO,0).cost==40,"starter garden")
 check(farm.journey.place("lamp",Vector2(12,12)) and not yard.theme_progress("willow").ready,"distant lamp cannot satisfy a flower path")
 check(farm.journey.place("lamp",Vector2(0.,2.)) and yard.theme_progress("willow").ready,"best real center selected")
 var previous: String=farm.save_dir
 farm.save_dir=previous.path_join("missing")
 check(yard.claim_color("willow")!="" and yard.state().colors.is_empty(),"failed claim rollback")
 farm.save_dir=previous
 check(yard.claim_color("willow")=="" and yard.claim_color("willow")!="","claim once")
 check(farm.journey.remove_decor(4) and not yard.theme_progress("willow").ready and yard.color_reason("willow")=="","redesign after claiming")
 check(yard.renovate("house","willow")=="","reward usable")
 check(yard.build_plan("seat",Vector2i(16,0),0).cost>0 and yard.claim_color("teal")=="","tea garden")
 check(yard.build_plan("square",Vector2i(-16,0),1).cost>0 and yard.claim_color("midnight")=="","rotated night plaza")
 var road: Dictionary={}
 for i in 6:road[Vector2i(i-3,31)]="brick"
 check(yard.pave(road).cost==36,"market road")
 for entry in [["cart",0,21],["watch",-2,21],["barrel",2,21],["crate",1,19],["crate",-1,19]]:
  check(farm.journey.place(entry[0],Vector2(entry[1],entry[2])),"market "+entry[0])
 check(yard.claim_color("clay")=="" and farm.load_game(false) and yard.state().colors.size()==4 and yard.finish("house").color=="willow","all themes saved")
 yard.state().colors=["clay","clay",null,"fake"]
 yard.setup(farm)
 check(yard.state().colors==["clay"],"deduplicate saved dyes")
