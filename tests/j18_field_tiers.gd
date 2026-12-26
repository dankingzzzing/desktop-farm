extends SceneTree
## Actual gameplay fixture with both construction and plot upgrade tracks.
## The only writable save is a deliberately empty absolute test directory.
const Layout=preload("res://scripts/ranch_layout.gd")
const Tiers=preload("res://scripts/field_tier_info.gd")
const Road=preload("res://scripts/road_clearance.gd")
const Migration=preload("res://scripts/j15_layout_migration.gd")
var farm:Node
var game:Node3D
var checks:=0
var failures:=0

func _initialize()->void:
 print("J18_FIELD_PID ",OS.get_process_id())
 create_timer(220.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 print("J18_FIELD_CHECK ",ok," ",label)

func empty_bed(index:int)->Dictionary:
 var p:Dictionary={"crop":"","progress":0.,"watered":false}
 farm.cultivation.upgrade(p,index)
 return p

func measure(n:Node3D)->Dictionary:
 var local_bounds:=AABB()
 var count:=0
 for child in n.find_children("*","MeshInstance3D",true,false):
  var mesh:=child as MeshInstance3D
  var t:=n.global_transform.affine_inverse()*mesh.global_transform
  var bounds:=t*mesh.mesh.get_aabb()
  local_bounds=bounds if count==0 else local_bounds.merge(bounds)
  count+=mesh.mesh.get_faces().size()/3
 return {"bounds":local_bounds,"tris":count}

func run()->void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true
 farm.weather_mode="sun"
 farm.weather="sun"
 for tier in 4:
  farm.construction.data().levels.fields=tier
  var expected:int=[3,6,12,12][tier]
  check(farm.plots.size()==12 and Tiers.total_beds(farm)==expected,"construction tier %d has %d usable beds (12 storage slots)"%[tier,expected])
  check(Tiers.open_beds(farm,0)==mini(6,expected) and Tiers.open_beds(farm,1)==maxi(0,expected-6),"correct usable count in each original section")
 check(Tiers.opening_change(0).contains("3→6") and Tiers.opening_change(1).contains("6→12") and Tiers.opening_change(2).contains("仍为 12") and Tiers.opening_change(2).contains("6→12"),"separate land and water-scope upgrade text")
 # Stage fixture: real gate/plot records, no insertion or reordering of the
 # original 12 identities; first 2 sections are already built.
 for i in farm.plots.size():farm.plots[i]=empty_bed(i)
 for section in range(2,6):
  var next_count: int=(section+1)*6
  while farm.plots.size()<next_count:farm.plots.append(empty_bed(farm.plots.size()))
  farm.gates[Layout.FIELD_SECTIONS[section].gate]=true
  check(Tiers.total_beds(farm)==next_count,"four independent +6 land records, capacity "+str(next_count))
 farm.gates["field_link"]=true
 farm.gates["farm"]=true
 farm.fields.setup(farm)
 farm.progress_data.xp=9999
 farm.coins=20000
 farm.seeds=300
 # Check actual linked-gate watering with the authoritative operation.
 for i in 12:farm._seed_plot(i,"carrot",0)
 farm.construction.data().levels.fields=2
 check(farm.construction.operations.irrigate("north"),"installed north sluice accepts a real watering action")
 check(farm.plots.slice(0,6).all(func(p):return p.watered) and farm.plots.slice(6,12).all(func(p):return not p.watered),"dual canal waters only six, never the other six")
 farm.construction.operations.state()["flows"].clear()
 for i in 12:
  farm.plots[i].moisture=0.
  farm.plots[i].watered=false
 farm.construction.data().levels.fields=3
 check(farm.construction.operations.irrigate("south"),"connected sluice accepts a second actual action")
 check(farm.plots.slice(0,12).all(func(p):return p.watered),"linked canal waters all twelve with one switch")
 # Actual purchased changes in the sixth field; three old sowings must not
 # be retroactively resampled when the player buys the future-sowing buffs.
 var sec:=5
 var first:=sec*6
 for i in 3:
  check(farm.plant_plot(first+i,["carrot","wheat","ember_pepper"][i]),"old real sowing "+str(i))
 check(farm.fields.status(sec).reserve==0,"unupgraded growing beds have no ready reserve")
 var initial_coins:int=farm.coins
 var crop_before:Array=farm.plots.slice(first,first+3).duplicate(true)
 check(farm.fields.upgrade(sec) and farm.coins==initial_coins-farm.fields.RESERVOIR_COST,"purchase actual Lv2 once")
 for i in 3:check(farm._water_plot(first+i),"benefiting water action "+str(i))
 check(farm.fields.status(sec).reserve==3,"exactly 3 real reserves ready")
 check(farm.fields.upgrade(sec,"giant") and not farm.fields.upgrade(sec,"quality"),"exclusive actual specialization upgrade")
 farm.lots.add("wheat",6)
 check(farm.fields.upgrade(sec,"soil"),"actual fertile soil purchase")
 for key in ["ember_pepper","dew_mint","wind_bell"]:farm.lots.add(key,1)
 check(farm.fields.upgrade(sec,"conduit"),"actual elemental ridge purchase")
 check(farm.coins==initial_coins-farm.fields.RESERVOIR_COST-farm.fields.SPECIALTY_COST-farm.fields.SOIL_COST-farm.fields.CONDUIT_COST,"all upgrades debit their actual coins exactly once")
 check(Tiers.total_beds(farm)==36 and farm.plots.size()==36,"upgrades never resize the 36 stable plots")
 for i in 3:
  var p:Dictionary=farm.plots[first+i]
  check(p.soil_growth==crop_before[i].soil_growth and p.element_yield==crop_before[i].element_yield and p.field_specialty==crop_before[i].field_specialty and p.seed_roll==crop_before[i].seed_roll,"old crop snapshots unchanged")
  check(farm.plant_plot(first+3+i,["carrot","wheat","ember_pepper"][i]),"new real sowing "+str(i))
  var latest:Dictionary=farm.plots[first+3+i]
  check(is_equal_approx(latest.soil_growth,1.2) and latest.field_specialty=="giant" and latest.element_yield==0 if i<2 else is_equal_approx(latest.soil_growth,1.2) and latest.field_specialty=="giant" and latest.element_yield==2,"new crops acquire the correct growth, branch and elemental boost")
 # Distinct complete scene stages across the six sections. Five of them
 # are authored fixtures; section five is the actual purchased field.
 for section in 5:
  var level:int=[1,2,3,3,4][section]
  var specialty:String=["","","quality","giant","quality"][section]
  if level>1:farm.fields.state().upgrades[str(section)]={"level":level,"specialty":specialty}
  else:farm.fields.state().upgrades.erase(str(section))
  for i in 3:
   var index:=section*6+i
   farm.plots[index]=empty_bed(index)
   farm._seed_plot(index,["carrot","wheat","pumpkin"][i],0)
   farm.plots[index].progress=[.18,.55,.86][i]
  if level>=2:
   farm._water_plot(section*6)
 # Verify the real placed scenery after J17's legacy half-metre offset.
 var offsets:Dictionary={}
 for id:String in Migration.FIELD_OWNERS:offsets[id]=[.5,0.,0.]
 farm.progress_data[Migration.SAVE_KEY]=offsets
 farm.progress_data[Migration.KEY]=Migration.VERSION
 check(farm.save_game() and farm.load_game(false,false),"save/reload the real tier and field records")
 check(Tiers.total_beds(farm)==36 and farm.fields.level(5)==5 and farm.fields.specialty(5)=="giant" and farm.fields.status(5).reserve==3,"saved layout, capacity, specialization and reserves")
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 var garden:Node3D=game.world.garden
 for id:String in Migration.FIELD_OWNERS:
  check(game.world.buildings.horizontal(id).is_equal_approx(Vector2(.5,0.)),"legacy displaced field owner "+id)
 var all_points:={}
 for i in 36:
  var center:=Layout.plot_center(i)
  check(not all_points.has(center) and farm.construction.plot_open(i),"distinct still usable plot "+str(i))
  all_points[center]=true
 var stats:Array[Dictionary]=[]
 for section in 6:
  var station:Node3D=garden._field_tier_stations[section]
  stats.append(measure(station))
  check(station.visible==(farm.fields.level(section)>=2),"landmark belongs to bought tier "+str(section))
  if section==0:continue
  var info:Dictionary=stats[-1]
  var b: AABB=info.bounds
  check(b.position.x>=-.212 and b.end.x<=.212 and b.position.z>=-.222 and b.end.z<=.222,"compact true model bounds "+str(section)+" "+str(b))
  check(info.tris>180 and info.tris<9000 and b.end.y>.49,"real modeled furniture geometry "+str(section))
  var wb:=station.global_transform*b
  var rect:=Rect2(wb.position.x,wb.position.z,wb.size.x,wb.size.z)
  check(not Road.intersects(rect,0.,true),"furniture not occupying actual public or private paths "+str(section))
  var ready:int=int(farm.fields.status(section).reserve)
  check(station.get_meta("ready_reserves",-1)==ready and station._gauges.size()==6,"visible ledger equals crops' actual reserve "+str(section))
  for ii in 6:check(station._gauges[ii].material_override==(station._active_mat if ii<ready else station._empty_mat),"ceramic marker reflects exact reserve")
 check(stats[1].bounds.end.y<stats[2].bounds.end.y and stats[2].bounds.end.y<stats[3].bounds.end.y and stats[5].bounds.end.y>stats[3].bounds.end.y,"three visible silhouettes and taller highest crested tier")
 check(stats[4].tris>stats[2].tris and stats[5].tris>stats[3].tris,"soil foundation and mineral shapes add real structural surfaces")
 check(garden.soil_materials[24].get_shader_parameter("enriched") and not garden.soil_materials[12].get_shader_parameter("enriched"),"soil preview comes from actual level")
 var high:Node3D=garden._field_tier_stations[5]
 var existing:Node3D=garden._reservoirs[5]
 garden.display_reservoir(5,true)
 check(not existing.visible and high.visible,"paid custom supply hides the decorative pot; real ready-reserve indicators stay")
 garden.display_reservoir(5,false)
 check(existing.visible,"original vessel available without own supply")
 var old_shape:Node3D=high._shape
 farm.plots[first].reserve=farm.cultivation.RESERVE_USED
 garden._refresh_fields()
 check(high._shape==old_shape and high.get_meta("ready_reserves")==2,"actual spent reserve refreshes only gauges, not static meshes")
 var ui:Node=game.hud.field_ui
 ui.open_fields(5)
 check(ui.field_total.text.contains("36 / 36") and ui.field_title.text.contains("Lv.5") and ui.field_detail.text.contains("6/6") and ui.field_upgrade_hint.text.contains("满级") and ui.field_upgrade_hint.text.contains("不增加畦数"),"shipped normal field UI displays both true tracks")
 game.hud.close_modals()
 game.hud.buildings.open("fields")
 check(game.hud.buildings.benefit.text.contains("36/36") and game.hud.buildings.benefit.text.contains("满级"),"shipped construction UI separately shows real capacity")
 game.hud.close_modals()
 print("J18_FIELD_RESULT ",checks," checks, failures=",failures)
 game.queue_free();await process_frame;await process_frame
 quit(int(failures>0))
