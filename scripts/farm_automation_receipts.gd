extends RefCounted
## UI-only projection: at most one successful work receipt per field and
## worker kind in this session. Not part of the save or scheduling model.
const Layout := preload("res://scripts/ranch_layout.gd")
const KINDS := ["water","harvest","sow","care"]
const BEDS_PER_ROW := 3
const MAX_PICK_BATCH := 2

var _by_section: Dictionary = {}
var _sequence := 0

func clear() -> void:
	_by_section.clear()
	_sequence = 0

func latest(section: int, kind: String) -> Dictionary:
	var kinds: Dictionary = _by_section.get(section,{})
	var receipt: Dictionary = kinds.get(kind,{})
	return receipt.duplicate(true)

func publish(kind: String, plots: Array[int], day: int, minute: float,
		product: String="", amount: int=0, seeds_spent: int=0, resolved: Array[String]=[]) -> void:
	if not kind in KINDS or plots.is_empty() or plots.size()>Layout.PLOTS_PER_FIELD or not is_finite(minute):return
	var section := Layout.field_for_plot(plots[0])
	if section<0 or section>=Layout.FIELD_SECTIONS.size():return
	var unique: Dictionary = {}
	for index: int in plots:
		if Layout.field_for_plot(index)!=section or unique.has(index):return
		if kind!="water" and floori(float(index)/BEDS_PER_ROW)!=floori(float(plots[0])/BEDS_PER_ROW):return
		unique[index] = true
	match kind:
		"water","care":
			if not product.is_empty() or amount!=0 or seeds_spent!=0:return
			if kind=="care" and plots.size()!=1:return
		"harvest":
			if plots.size()>MAX_PICK_BATCH or product.is_empty() or amount<=0 or seeds_spent!=0:return
		"sow":
			if plots.size()>MAX_PICK_BATCH or product.is_empty() or amount!=0 or seeds_spent<=0:return
	# Only report what the committed job actually removed. Receipts are transient.
	if kind=="care":
		if resolved.is_empty() or resolved.size()>2:return
		for hazard in resolved:
			if hazard not in ["weed","pest"] or resolved.count(hazard)!=1:return
	elif not resolved.is_empty():return
	_sequence += 1
	var section_receipts: Dictionary = _by_section.get_or_add(section,{})
	section_receipts[kind] = {"section":section,"kind":kind,"plots":plots.duplicate(),
		"count":plots.size(),"day":day,"minute":clampi(floori(minute),0,1439),"sequence":_sequence,
		"product":product,"amount":amount,"seeds_spent":seeds_spent}
	if kind=="care":section_receipts[kind]["resolved"]=resolved.duplicate()
