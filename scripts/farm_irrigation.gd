extends RefCounted
## Optional field infrastructure, separate from livestock troughs and crop
## watering. Procurement and valve operation publish only after a slot write.
const Layout := preload("res://scripts/ranch_layout.gd")
const COST := 80

var farm: Node
var _sections: Dictionary = {}
var _writing:=false

func setup(owner: Node,saved: Variant=null) -> void:
 farm=owner
 _sections.clear()
 _writing=false
 var sections: Variant=saved.get("sections") if saved is Dictionary else null
 if not sections is Dictionary:return
 for section in Layout.FIELD_SECTIONS.size():
  if not farm.fields.is_open(section):continue
  var key:=str(section)
  var state: Variant=sections.get(key)
  if not state is Dictionary:continue
  var installed: Variant=state.get("installed",false)
  if not installed is bool or not installed:continue
  var opened: Variant=state.get("open",false)
  # An old/malformed flag never starts water. Do keep a valid installation.
  _sections[key]={"installed":true,"open":opened is bool and opened}

func settings() -> Dictionary:
 return {"sections":_sections.duplicate(true)}

func blocks_auto_water(section: int) -> bool:
 var state: Dictionary=_sections.get(str(section),{})
 return not state.is_empty() and not state.open

func status(section: int) -> Dictionary:
 var field_open: bool=farm!=null and farm.fields.is_open(section)
 var state: Dictionary=_sections.get(str(section),{}) if field_open else {}
 var installed:=not state.is_empty()
 var opened:=installed and bool(state.open)
 var can_afford: bool=field_open and farm.coins>=COST
 var blocked:=_operation_block(field_open)
 var code:=blocked
 if code.is_empty():
  if installed:code="valve_open" if opened else "valve_closed"
  else:code="unbuilt" if can_afford else "afford"
 var reason: String={
  "field_locked":"先开垦这块田区",
  "paused":"已暂停，暂时不能操作灌溉支管",
  "save_blocked":"存档不可写 · 未更改灌溉支管",
  "busy":"正在保存支管",
  "afford":"安装支管需要 %d 金币"%COST,
  "unbuilt":"未安装支管 · 仍可用自动浇水车",
  "valve_open":"阀门已开 · 启用自动浇灌后按需供水",
  "valve_closed":"阀门已关 · 本区暂不自动浇灌",
 }.get(code,"")
 return {"section":section,"field_open":field_open,"installed":installed,"open":opened,"cost":COST,
  "can_build":blocked.is_empty() and not installed and can_afford,
  "can_toggle":blocked.is_empty() and installed,"code":code,"reason":reason}

func _operation_block(field_open: bool) -> String:
 if not field_open:return "field_locked"
 if farm.paused:return "paused"
 if farm.save_blocked():return "save_blocked"
 if _writing:return "busy"
 return ""

func build(section: int) -> bool:
 if not status(section).can_build:return false
 var draft:=_sections.duplicate(true)
 # One explicit first open; installation alone never replaces a closed valve.
 draft[str(section)]={"installed":true,"open":false}
 return _commit(section,draft,farm.coins-COST)

func set_valve(section: int, opened: bool) -> bool:
 var current:=status(section)
 if not current.can_toggle:return false
 if current.open==opened:return true
 var draft:=_sections.duplicate(true)
 draft[str(section)]["open"]=opened
 return _commit(section,draft,farm.coins)

func _commit(section: int,next: Dictionary,next_coins: int) -> bool:
 _writing=true
 var saved: bool=farm._write_irrigation_settings({"sections":next},next_coins)
 if saved:
  _sections=next
  farm.coins=next_coins
 _writing=false
 farm.save_status_changed.emit()
 if saved:
  farm.irrigation_changed.emit(section)
  farm.changed.emit()
 return saved
