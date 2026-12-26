extends RefCounted

# Field fittings describe the bought upgrade, but are not extra water emitters.
# These little craft structures sit wholly on the existing tilled footprint;
# the hydraulic network owns all working nozzles and water receipts.
const Layout=preload("res://scripts/ranch_layout.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const Trim=preload("res://scripts/homestead_trim.gd")
const WOOD:=Color("79573d")
const SAND:=Color("bd966b")
const LIGHT:=Color("e6c79a")
const BRASS:=Color("c29b57")
const STONE:=Color("8b8775")
const GREEN:=Color("67846a")
const LINEN:=Color("e6dfbc")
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
  var old:Node3D=models[section]
  old.hide();old.get_parent().remove_child(old);old.queue_free()
  models.erase(section)
 for i in Layout.field_plots(section):garden.soil_materials[i].set_shader_parameter("enriched",level>=4)
 if level<2 or available==0:return
 var group:Node3D=garden._sections[Layout.field_building(section)]
 var box:=Node3D.new()
 box.name="FieldCraft%d"%section
 group.add_child(box)
 models[section]=box
 var base_craft:=Craft.new()
 var branch:=Craft.new()
 var crystals:=Craft.new()
 var gem:=Color("85d1bd")
 var affinity:String=Farm.fields.affinity(section)
 if affinity!="":gem=Color(Farm.elements.TYPES[affinity].color)
 var first:=section*Layout.PLOTS_PER_FIELD
 for i in range(first,first+available):
  var base:Vector3=garden.world.ground_position(Layout.plot_center(i))
  # Two rows share an outward head for the fixtures. Keep the centre picking
  # aisle, irrigation root positions and entire 2.4 m tile interval open.
  var sign_z:float=-1. if (i-first)<3 else 1.
  _reserve_edging(base_craft,base,sign_z,level)
  if level>=3:
   if choice=="quality":_quality(branch,base,sign_z)
   elif choice=="giant":_breeding(branch,base,sign_z)
  if level>=4:_walls(base_craft,base,sign_z)
  if level>=5:_mineral_inlay(base_craft,base,sign_z,gem)
  # One carefully composed channel stone per section, not 6 identical gems.
  # Crystal remains a semantic render node, not a competing water outlet.
  if level>=5 and i==first:_crystal(base_craft,crystals,base+Vector3(.64,.035,sign_z*.73),gem)
 Trim._mount(box,base_craft,"GardenBeds")
 if level>=3 and choice in ["quality","giant"]:
  Trim._mount(box,branch,"QualityBedDetails" if choice=="quality" else "GiantBedDetails")
 if level>=5:
  var key:=gem.to_html()
  if not _jewels.has(key):
   var mat:=StandardMaterial3D.new()
   mat.albedo_color=gem
   mat.roughness=.43
   mat.emission_enabled=true
   mat.emission=gem
   mat.emission_energy_multiplier=.22
   _jewels[key]=mat
  crystals.mount(box,{"Crystal":_jewels[key]})

func _reserve_edging(c: Craft,p:Vector3,side:float,level:int)->void:
 # A low wooden head-piece frames the reserve bed, snug against the sloped
 # shoulder. It has no brass spouts, fake tap or animated water.
 var z:=side*.805
 if level<4:
  c.box(p+Vector3(0,.049,z),Vector3(1.56,.092,.074),"ReserveTimber",WOOD)
  c.box(p+Vector3(0,.101,z),Vector3(1.52,.014,.069),"Cap",SAND)
 for x in [-.747,.747]:
  c.box(p+Vector3(x,.060,z),Vector3(.074,.122,.108),"Stake",WOOD)
  c.box(p+Vector3(x,.128,z),Vector3(.078,.015,.108),"EndGrain",LIGHT)
 for x in [-.50,.50]:
  c.box(p+Vector3(x,.059,z+side*.041),Vector3(.045,.068,.012),"Strap",BRASS)

func _quality(c:Craft,p:Vector3,side:float)->void:
 # A slender wooden grading rack on the *outer* shoulder, beyond the
 # mature crop canopy. Keep its horizontal scale, three distinct samples
 # and quiet craft finish without filling the crop's growing space.
 var q:=p+Vector3(-.31,.0,side*.884)
 for x in [-.30,.30]:
  c.box(q+Vector3(x,.064,0),Vector3(.063,.122,.024),"QualityFeet",WOOD)
  c.box(q+Vector3(x,.062,side*.009),Vector3(.069,.072,.008),"FootStrap",BRASS)
 c.box(q+Vector3(0,.164,0),Vector3(.69,.108,.016),"SampleBack",GREEN)
 for y in [.109,.220]:
  c.box(q+Vector3(0,y,0),Vector3(.72,.015,.021),"SampleCap",SAND)
 for x in [-.343,.343]:
  c.box(q+Vector3(x,.164,0),Vector3(.025,.100,.020),"SampleFrame",WOOD)
 # Three glazed ceramic sample tiles seat in the vertical board. Their
 # preview faces remain on the shoulder rather than among leaves and fruit.
 var glazes:=[Color("ae7155"),Color("d2a260"),Color("78938a")]
 var soils:=[Color("875d3a"),Color("6b4932"),Color("9c7555")]
 for i in 3:
  var a:=q+Vector3((i-1)*.21,.163,-side*.008)
  var inward:=Vector3.BACK*-side
  c.rod(a,a+inward*.0045,.041,"CeramicLip",LINEN,.040,10)
  c.rod(a+inward*.0045,a+inward*.0065,.035,"SampleGlaze%d"%i,glazes[i],.034,10)
  c.rod(a+inward*.0065,a+inward*.0080,.025,"EarthSample%d"%i,soils[i],.024,10)

func _breeding(c:Craft,p:Vector3,side:float)->void:
 # A compact lapped timber support, unlike the grading rest it is an upright
 # silhouette. It is deliberately contained along the edge, not a fence.
 var q:=p+Vector3(-.515,0.,side*.716)
 for x in [-.23,.23]:
  c.box(q+Vector3(x,.065,0),Vector3(.105,.13,.11),"StoneSeat",STONE)
  c.box(q+Vector3(x,.181,0),Vector3(.054,.25,.057),"BreedingUpright",WOOD)
  c.box(q+Vector3(x,.306,0),Vector3(.068,.028,.072),"Cap",SAND)
  c.rod(q+Vector3(x*.55,.07,-side*.062),q+Vector3(x,.234,0),.022,"DiagonalBrace",SAND,.022,5)
 c.box(q+Vector3(0,.219,0),Vector3(.43,.053,.056),"Crossbar",WOOD)
 c.box(q+Vector3(0,.256,0),Vector3(.39,.022,.042),"LashCover",LINEN)
 for x in [-.23,.23]:
  c.box(q+Vector3(x,.220,side*.034),Vector3(.069,.040,.010),"Bands",BRASS)

func _walls(c:Craft,p:Vector3,head:float)->void:
 # Layered retaining boards, half-lapped corners and discreet stone footings.
 # The outer edge does not exceed the original soil rectangle (±.893, ±.9m).
 # Gaps between members intentionally avoid coplanar surfaces.
 for side in [-1.,1.]:
  # The upgraded edging now includes a fitted, visibly layered stone
  # shoe beneath a retaining board and a broader chamfer-like coping.
  c.box(p+Vector3(side*.794,.028,0),Vector3(.022,.056,1.48),"MortaredShoe",STONE)
  c.box(p+Vector3(side*.758,.064,0),Vector3(.050,.122,1.50),"SideBoard",WOOD)
  c.box(p+Vector3(side*.758,.129,0),Vector3(.064,.021,1.52),"SideLip",SAND)
  for z in [-.53,0.,.53]:
   c.box(p+Vector3(side*.79,.103,z),Vector3(.017,.08,.047),"WeatheredPins",BRASS)
  c.box(p+Vector3(0,.054,(head*.805 if side==head else side*.767)),Vector3(1.48,.104,.046),"EndBoard",WOOD)
  c.box(p+Vector3(0,.112,(head*.805 if side==head else side*.767)),Vector3(1.49,.019,.060),"EndLip",SAND)
  for end in [-1.,1.]:
   # Reserve head stakes have already been installed at the head.
   var corner:=p+Vector3(side*.745,.050,end*.761)
   if end!=head:c.box(corner,Vector3(.078,.104,.097),"CornerFoot",STONE)

func _mineral_inlay(c:Craft,p:Vector3,side:float,tint:Color)->void:
 # Short fitted ceramic/stone inlays along the outer cap, matching the
 # bought crystal ridge. No water port or extra planting position.
 var z:=side*.805
 for x in [-.32,0.,.32]:
  c.box(p+Vector3(x,.134,z),Vector3(.16,.022,.058),"RidgeSocket",STONE)
  c.box(p+Vector3(x,.15,z),Vector3(.131,.011,.048),"RidgeInlay",tint.darkened(.16))

func _crystal(c:Craft,crystals:Craft,p:Vector3,tint:Color)->void:
 c.rod(p,p+Vector3.UP*.080,.115,"ChannelStone",STONE,.106,8)
 c.rod(p+Vector3.UP*.080,p+Vector3.UP*.098,.101,"ChannelRing",BRASS,.095,8)
 for i in [-1.,0.,1.]:
  var axis:=Vector3.UP.rotated(Vector3.BACK,i*.40)
  var start:=p+Vector3(i*.035,.100,0)
  var shoulder:Vector3=start+axis*(.134 if i==0 else .086)
  crystals.rod(start,shoulder,.029,"Crystal",tint,.040,5)
  crystals.rod(shoulder,shoulder+axis*.055,.040,"Crystal",tint,.002,5)
