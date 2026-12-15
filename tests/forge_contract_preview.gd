extends SceneTree

const Guild := preload("res://scripts/forge_guild.gd")
const NORMAL := {"kind":"shield","hits":5,"grade":2,"exam":-1,"due":5}
const EXAM := {"kind":"shield","hits":5,"grade":2,"exam":0,"due":5,"opened_ms":70,"quenches":1}
const GOOD := {"kind":"shield","hits":5,"grade":2,"begun":70,"quenches":1}
var checks:=0
var failures:=0

class DummyFarm extends Node:
 var day:=5
 var progress_data: Dictionary={}

class DummyStation extends CanvasLayer:
 func _line(parent: Node,copy: String,point_size: int,tint: Color) -> Label:
  var value:=Label.new()
  value.text=copy
  value.add_theme_font_size_override("font_size",point_size)
  value.add_theme_color_override("font_color",tint)
  parent.add_child(value)
  return value

func _initialize() -> void:
 call_deferred("_start")

func check(condition: bool,copy: String) -> void:
 checks+=1
 if not condition:
  failures+=1
  push_error(copy)

func passes(rows: Array[Dictionary]) -> bool:
 if rows.is_empty():return false
 return rows.all(func(row: Dictionary):return bool(row.ok))

func _start() -> void:
 var normal:=Guild.contract_checks(NORMAL,GOOD)
 check(normal.size()==3 and passes(normal),"basic commissions only check existing required fields")
 var exam:=Guild.contract_checks(EXAM,GOOD)
 check(exam.size()==5 and passes(exam),"exam satisfies all five game checks")
 check(Guild.contract_checks({},GOOD).is_empty(),"no active contract cannot qualify")
 for field in ["kind","hits","grade","begun","quenches"]:
  var work:=GOOD.duplicate()
  work[field]="sword" if field=="kind" else int(GOOD[field])-1
  var expected: Dictionary={"kind":"kind","hits":"level","grade":"grade","begun":"fresh","quenches":"exam_step"}
  var missing:=Guild.contract_checks(EXAM,work).filter(func(row: Dictionary):return not bool(row.ok))
  check(missing.size()==1 and missing[0].id==expected[field],"checks should report the exact blocking field: "+field)
 var demo:=DummyFarm.new()
 var guild:=Guild.new()
 guild.setup(demo)
 check(not guild.eligible(demo,GOOD),"no order should not grant eligibility")
 var raw:=NORMAL.duplicate()
 guild.data(demo).contract=raw
 var before:=demo.progress_data.duplicate(true)
 check(guild.eligible(demo,GOOD),"real normal hand-in uses preview requirements")
 check(demo.progress_data==before,"preview and eligibility must not mutate progress")
 demo.day=6
 check(not guild.eligible(demo,GOOD),"expired day still prevents delivery")
 demo.day=5
 var timed:=EXAM.duplicate()
 timed.deadline_ms=int(Time.get_unix_time_from_system()*1000.)+30000
 guild.data(demo).contract=timed
 check(guild.eligible(demo,GOOD),"active exam can be qualified")
 timed.deadline_ms=1
 check(not guild.eligible(demo,GOOD),"expired timed exam still prevents delivery")
 demo.free()

 var factory:Script=load("res://scripts/forge_ledger.gd")
 if not factory or not factory.can_instantiate():
  check(false,"production ledger cannot load")
  _exit()
  return
 var station:=DummyStation.new()
 root.add_child(station)
 var ledger:ColorRect=factory.new()
 station.add_child(ledger)
 ledger.set("station",station)
 var body:=VBoxContainer.new()
 ledger.add_child(body)
 ledger.set("body",body)
 check(not bool(ledger.call("_contract_preview",EXAM,GOOD,false)),"good but unfinished is not ready to deliver")
 var status:=body.get_node_or_null("ForgeContractChecklist") as Label
 check(status!=null and status.text.contains("尚未收工"),"unfinished state is visible")
 for child in body.get_children():child.free()
 var low:=GOOD.duplicate()
 low.grade=1
 check(not bool(ledger.call("_contract_preview",EXAM,low,true)),"bad result does not enable delivery")
 var grade:=body.find_child("ForgeContractCheck_grade",true,false) as Label
 check(grade!=null and grade.text.contains("待补") and grade.text.contains("C / B"),"specific current/target grade is shown")
 for child in body.get_children():child.free()
 check(bool(ledger.call("_contract_preview",EXAM,GOOD,true)),"finished and qualified row enables delivery")
 status=body.get_node_or_null("ForgeContractChecklist") as Label
 check(status!=null and status.text.contains("本件已达标"),"finished status is visible")
 station.free()
 _exit()

func _exit() -> void:
 print("FORGE PREVIEW checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)
