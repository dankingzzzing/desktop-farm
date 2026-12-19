extends RefCounted
## Visual silhouettes only; no growth timers, harvest loot, or mutation reads.
## Dimensions are model metres, then the actual garden applies its plant pose.
const Craft=preload("res://scripts/mesh_craft.gd")
# height, half-width of broadest blade, spread, architecture, stem, leaf
const FORMS:={
 "carrot":[.19,.013,.088,"fork","6c863d","84a851"],
 "pumpkin":[.145,.047,.138,"paired","6c8942","8ca65a"],
 "wheat":[.25,.013,.088,"grass","768b45","99a75d"],
 "corn":[.34,.026,.130,"whorl","587b3d","7da04e"],
 "tomato":[.21,.021,.118,"paired","657f40","8ea451"],
 "cabbage":[.129,.038,.097,"rosette","66875d","89ab79"],
 "strawberry":[.103,.031,.111,"trefoil","698740","81a254"],
 "milk_tea_tree":[.227,.035,.116,"tree","7c7851","a3af69"],
 "bread_tree":[.248,.050,.130,"tree","877951","79a56b"],
 "starberry":[.181,.037,.142,"rosette","637b78","84a9a9"],
 "moonpumpkin":[.131,.050,.151,"paired","6b855e","8ba478"],
 "ember_pepper":[.222,.023,.102,"paired","655f3e","86a257"],
 "dew_mint":[.123,.037,.118,"rosette","437f62","8bcbac"],
 "wind_bell":[.259,.019,.117,"fork","5f8158","97ae78"]}

static func blade(c:RefCounted,root:Vector3,dir:Vector3,outreach:float,high:float,width:float,key:String,color:Color) -> void:
 var tip:=root+dir*outreach+Vector3.UP*high
 var elbow:=root+dir*outreach*.53+Vector3.UP*(high+.021)
 c.leaf(root,elbow,tip,width,key,color)

static func build(key:String,detailed:bool) -> Array:
 if not FORMS.has(key):return []
 var form:Array=FORMS[key]
 var h:float=form[0]
 var width:float=form[1]
 var spread:float=form[2]
 var habit:String=form[3]
 var stalk:=Color(form[4] as String)
 var leaf_color:=Color(form[5] as String)
 var label:="MAT_Emerging_"+key
 var c=Craft.new()
 var head:=Vector3(.009,h*.51,0.)
 c.rod(Vector3(0.,-.014,0.),head,.009 if habit=="tree" else .006,label+"_axis",stalk,.0035,7 if detailed else 5)
 match habit:
  "grass","whorl":
   # Grasses emerge pointed and upright, not as a pair of broad cotyledons.
   for j in (3 if detailed else 2):
    var dir:=Vector3(cos(j*2.4),0.,sin(j*2.4))
    blade(c,Vector3.UP*(.016+j*h*.071),dir,spread*(.57+j*.20),h*(.76-j*.13),width,label+"_blade",leaf_color)
  "rosette","trefoil":
   # Low, radially rooted crowns: broad cabbage is rounder than mint.
   var count:=4 if detailed and habit=="rosette" else 3
   for j in count:
    var dir:=Vector3(cos(TAU*j/count),0.,sin(TAU*j/count))
    blade(c,head*.69,dir,spread,h*(.30+j*.054),width,label+"_blade",leaf_color)
  "tree":
   # Taller woody axes with successive leaves, not a scaled adult crown.
   for j in (3 if detailed else 2):
    var dir:=Vector3(cos(j*2.4),0.,sin(j*2.4))
    blade(c,head+Vector3.UP*j*.028,dir,spread*(1.-j*.16),h*.27,width,label+"_blade",leaf_color)
  _:
   # An opposing cotyledon pair. Carrot and bell use a much finer profile.
   for side:float in [-1.,1.]:
    blade(c,head,Vector3(side,0.,side*.17).normalized(),spread,h*.30,width,label+"_blade",leaf_color)
   if detailed:
    blade(c,head,Vector3.BACK,spread*.46,h*.64,width*.64,label+"_blade",leaf_color)
 return c.surfaces()
