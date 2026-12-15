extends RefCounted

# Only rebuild a section after a new row opens or an upgrade changes its appearance.
const Layout=preload("res://scripts/ranch_layout.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const Trim=preload("res://scripts/homestead_trim.gd")
const WOOD:=Color("80543a")
const SAND:=Color("d9b483")
const BRASS:=Color("c6954e")
const WATER:=Color("61b2be")
const STONE:=Color("897868")
const LEAF:=Color("579057")
var _stamps: Dictionary={}
var models: Dictionary={}
var _jewels: Dictionary={}

func refresh(garden: Node3D,section: int,level: int,opened: int) -> void:
 var choice: String=Farm.fields.specialty(section)
 var available:=clampi(opened-section*Layout.PLOTS_PER_FIELD,0,Layout.PLOTS_PER_FIELD)
 var stamp:=str([available,level,choice])
 if _stamps.get(section)==stamp:return
 _stamps[section]=stamp
 if models.has(section):
  var old: Node3D=models[section]
  old.hide()
  old.get_parent().remove_child(old)
  old.queue_free()
  models.erase(section)
 for i in Layout.field_plots(section):garden.soil_materials[i].set_shader_parameter("enriched",level>=4)
 if level<2 or available==0:return
 var group: Node3D=garden._sections[Layout.field_building(section)]
 var box:=Node3D.new()
 box.name="FieldCraft%d"%section
 group.add_child(box)
 models[section]=box
 var c:=Craft.new()
 var crystals:=Craft.new()
 var gem:=Color("85d1bd")
 var affinity: String=Farm.fields.affinity(section)
 if affinity!="":gem=Color(Farm.elements.TYPES[affinity].color)
 var first:=section*Layout.PLOTS_PER_FIELD
 for i in range(first,first+available):
  var base: Vector3=garden.world.ground_position(Layout.plot_center(i))
  _drip(c,base)
  if level>=3:_badge(c,base+Vector3(.78,.02,.78),choice=="quality")
  if level>=4:_walls(c,base)
  if level>=5:_crystal(c,crystals,base+Vector3(-.87,.12,-.87),gem)
 Trim._mount(box,c,"GardenBeds")
 if level>=5:
  var key:=gem.to_html()
  if not _jewels.has(key):
   var mat:=StandardMaterial3D.new()
   mat.albedo_color=gem
   mat.roughness=.28
   mat.emission_enabled=true
   mat.emission=gem
   mat.emission_energy_multiplier=.48
   _jewels[key]=mat
  crystals.mount(box,{"Crystal":_jewels[key]})

func _drip(c: Craft,p: Vector3) -> void:
 var a:=p+Vector3(-.856,.12,-.75)
 c.rod(a,a+Vector3.BACK*1.50,.031,"Pipe",WOOD)
 for offset in [.20,.75,1.30]:
  var cap: Vector3=a+Vector3.BACK*offset
  c.rod(cap,cap+Vector3.UP*.055,.051,"Brass",BRASS,.038)
  c.rod(cap+Vector3.UP*.055,cap+Vector3.UP*.069,.036,"Tap",WATER)

func _badge(c: Craft,p: Vector3,quality: bool) -> void:
 c.box(p+Vector3.UP*.17,Vector3(.04,.36,.046),"Pole",WOOD)
 var badge:=p+Vector3.UP*.345
 c.rod(badge,badge+Vector3.BACK*.046,.143,"Rim",SAND,.143,6)
 c.rod(badge+Vector3.BACK*.046,badge+Vector3.BACK*.057,.122,"Plaque",Color("436b5f"),.122,6)
 badge.z+=.067
 if quality:
  for i in 5:
   c.rod(badge,badge+Vector3.UP.rotated(Vector3.BACK,TAU*i/5.)*.104,.044,"Star",Color("ffce66"),.004,4)
 else:
  c.egg(badge,Vector3(.119,.127,.058),"Fruit",Color("f78754"),Basis.IDENTITY,8)
  c.egg(badge+Vector3(.028,.072,0),Vector3(.088,.041,.042),"Leaf",LEAF,Basis(Vector3.BACK,.48),6)

func _walls(c: Craft,p: Vector3) -> void:
 for side in [-1.,1.]:
  c.box(p+Vector3(side*.925,.054,0),Vector3(.077,.14,1.86),"Timber",SAND)
  c.box(p+Vector3(0,.054,side*.942),Vector3(1.86,.14,.071),"Timber",SAND)
  for end in [-1.,1.]:
   var corner:=p+Vector3(side*.92,.073,end*.94)
   c.box(corner,Vector3(.124,.167,.122),"Footing",STONE)
   c.box(corner+Vector3.UP*.088,Vector3(.101,.024,.103),"Brass",BRASS)

func _crystal(c: Craft,crystals: Craft,p: Vector3,tint: Color) -> void:
 c.rod(p,p+Vector3.UP*.114,.126,"Footing",STONE,.109,6)
 c.rod(p+Vector3.UP*.106,p+Vector3.UP*.141,.092,"Brass",BRASS,.121,6)
 for i in [-1.,0.,1.]:
  var axis:=Vector3.UP.rotated(Vector3.BACK,i*.54)
  var start:=p+Vector3(i*.04,.137,0)
  var shoulder: Vector3=start+axis*(.22 if i==0 else .133)
  crystals.rod(start,shoulder,.037,"Crystal",tint,.067,5)
  crystals.rod(shoulder,shoulder+axis*.081,.067,"Crystal",tint,.001,5)
