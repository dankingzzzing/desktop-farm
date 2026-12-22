extends RefCounted
## Quiet idle tooling shares the live wheel/light positions; the working rig
## takes its place whilst occupied. No alternate motor, skill or stock records.
const Craft=preload("res://scripts/mesh_craft.gd")
const Rig=preload("res://scripts/lapidary_finish_rig.gd")
const HONEY=Color("a48762")
const FELT=Color("375a55")
const BRASS=Color("be9e65")
const INK=Color("4a5853")
static func node(host:Node3D,key:String,at:Vector3)->Node3D:
 var obj:=Node3D.new();obj.name=key;host.add_child(obj);obj.position=at;return obj
static func slab(c,p:Vector3,s:Vector3,key:String,t:Color)->void:
 var mesh:=BoxMesh.new();mesh.size=s
 c.add(mesh,Transform3D(Basis.IDENTITY,p),key,t)
static func fit(host:Node3D,finish:Vector3,exchange:Vector3)->void:
 var group:=node(host,"IdleFinishingTools",finish);var c=Craft.new()
 var wheel:=Vector3(Rig.PROCESS_POINT.x,0,Rig.PROCESS_POINT.z)
 slab(c,wheel+Vector3(0,.035,0),Vector3(.369,.07,.34),"Wood",HONEY)
 c.rod(wheel+Vector3.UP*.064,wheel+Vector3.UP*.103,.157,"Enamel",FELT,-1.,16)
 c.rod(wheel+Vector3.UP*.103,wheel+Vector3.UP*.113,.134,"Lap",Color("a4aa95"),-1.,18)
 var rest:=Vector3(Rig.INSPECT_POINT.x+Rig.HALL_APPRAISAL_OFFSET,0,Rig.INSPECT_POINT.z)
 c.rod(rest,rest+Vector3.UP*.068,.132,"Wood",HONEY,-1.,12)
 c.rod(rest+Vector3.UP*.068,rest+Vector3.UP*.084,.121,"Enamel",FELT,-1.,16)
 var a:=rest+Vector3(.136,0,-.11);var b:=a+Vector3(0,.30,0);var e:=b+Vector3(-.10,.045,.065)
 c.rod(a,b,.011,"Brass",BRASS,-1.,7);c.rod(b,e,.011,"Brass",BRASS,-1.,7)
 c.rod(e,e+Vector3(-.035,-.049,.035),.026,"Enamel",FELT,.068,9)
 c.mount(group)
 group=node(host,"IdleExchangeTools",exchange);c=Craft.new()
 slab(c,Vector3(0,.021,.075),Vector3(.49,.042,.32),"Felt",FELT)
 slab(c,Vector3(-.085,.058,.073),Vector3(.218,.034,.187),"Pages",Color("d8cab1"))
 slab(c,Vector3(-.085,.082,.073),Vector3(.225,.016,.194),"Cover",HONEY)
 c.rod(Vector3(.077,.067,.012),Vector3(.150,.067,.147),.008,"Brass",BRASS,-1.,6)
 c.mount(group)
