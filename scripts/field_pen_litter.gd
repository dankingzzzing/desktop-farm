extends Node3D
## A swept patch in each pen, not one new inventory item per mesh.
## Visuals read the durable receipt. Collection can also happen via the existing ledger.
const Layout:=preload("res://scripts/ranch_layout.gd")
const Craft:=preload("res://scripts/mesh_craft.gd")
const MARKS:={"poultry":Vector2(1.66,4.06),"sheep":Vector2(-2.84,-3.48),
 "cattle":Vector2(-2.76,5.36),"pigs":Vector2(1.62,-1.39),"rabbits":Vector2(10.08,-15.06)}
var piles:Dictionary={}
var world:Node3D

func setup(land:Node3D)->void:
 world=land
 name="PenBedding"
 var template:=Node3D.new()
 var bed:=Craft.new()
 for i in 12:
  var ang:=i*2.4
  var stem:=Vector3(sin(ang)*.18,.027+.003*(i%3),cos(ang)*.165)
  var drift:=Vector3(cos(ang*.73)*.085,.009,sin(ang*.73)*.085)
  bed.rod(stem-drift,stem+drift,.008,"SplitStraw",Color("cfac68"),.004,5)
 bed.mount(template)
 var unit:=Node3D.new()
 var cust:=Craft.new()
 cust.egg(Vector3(0.,.067,0.),Vector3(.26,.136,.22),"BeddingClods",Color("604632"),Basis(Vector3.UP,.28),8)
 cust.egg(Vector3(.070,.036,.073),Vector3(.15,.078,.14),"BeddingClods",Color("604632"),Basis.IDENTITY,8)
 cust.rod(Vector3(-.08,.098,-.033),Vector3(.05,.112,.022),.009,"CaughtStraw",Color("b99a5d"),.006,5)
 cust.mount(unit)
 for pen:String in MARKS:
  var patch:=template.duplicate() as Node3D
  patch.name="Bedding_"+pen
  patch.position=land.ground_position(Vector2(MARKS[pen])+Layout.site_shift(pen))
  add_child(patch)
  for i in 2:
   var clod:=unit.duplicate() as Node3D
   clod.name="Clump"+str(i)
   clod.position=Vector3(-.095 if i==0 else .105,0.,.017 if i==0 else -.073)
   clod.rotation.y=.45 if i==0 else 2.34
   patch.add_child(clod)
  land.buildings.track(pen,patch)
  piles[pen]=patch
 unit.free()
 template.free()
 Farm.changed.connect(refresh)
 Farm.save_status_changed.connect(refresh)
 refresh()

func refresh()->void:
 for pen:String in piles:
  var n:int=Farm.compost.ready_in_pen(pen)
  var patch:Node3D=piles[pen]
  patch.visible=n>0
  patch.get_node("Clump0").visible=n>0
  patch.get_node("Clump1").visible=n>1
