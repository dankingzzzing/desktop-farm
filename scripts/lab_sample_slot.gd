extends Button

var station: String
var equipment: String
var bench: Node

func _get_drag_data(_position: Vector2) -> Variant:
 if equipment=="" and not bench.can_move_sample(station):return null
 if equipment!="" and not bench.can_place_equipment(equipment):return null
 var preview:=PanelContainer.new()
 var label:=Label.new()
 label.text="样品瓶" if equipment=="" else text
 preview.add_child(label)
 set_drag_preview(preview)
 return {"bench":bench,"station":station,"equipment":equipment}

func _can_drop_data(_position: Vector2,data: Variant) -> bool:
 return equipment=="" and data is Dictionary and data.get("bench")==bench and data.get("station")!=station and bench.can_move_sample(data.get("station",""))

func _drop_data(_position: Vector2,_data: Variant) -> void:
 bench.move_sample(station)
