extends RefCounted
## Three shallow, open-front sleeping alcoves and three flush drying boards.
## These align with the existing six ground slots: no child creates a bed,
## collision, route, animation, inventory item, or save flag.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Trim:=preload("res://scripts/homestead_trim.gd")
const Layout:=preload("res://scripts/ranch_layout.gd")
const ELM:=Color("bd9065")
const WILLOW:=Color("efca95")
const SAGE:=Color("7d9582")
const DARK:=Color("765640")
static var _mesh:Mesh

static func fit(anchor:Node3D)->void:
	if _mesh==null:
		var c:=Craft.new()
		var slots:Array=Layout.REST_SLOTS.rabbits
		for i in range(3):
			var back:Vector2=slots[i]
			var front:Vector2=slots[i+3]
			_niche(c,back,i==2)
			_board(c,front)
		var tmp:=Node3D.new()
		Trim._mount(tmp,c,"WillowSleepArcade")
		_mesh=(tmp.get_child(0) as MeshInstance3D).mesh
		tmp.free()
	var part:=MeshInstance3D.new()
	part.name="WillowSleepArcade"
	part.mesh=_mesh
	anchor.add_child(part)

static func _point(angle:float,centre:float,z:float,thick:float=0.)->Vector3:
	return Vector3(centre+cos(angle)*(.586+thick),.397+sin(angle)*(.544+thick),z)

static func _niche(c:Craft,slot:Vector2,wet_bay:bool)->void:
	var x:=slot.x
	var z0:=slot.y-.53 if not wet_bay else slot.y-.015
	var z1:=slot.y+.235 if not wet_bay else slot.y+.385
	var bottom:=float(Layout.SHELTERS.rabbits.floor)
	# A bent timber tunnel open toward the yard; three real depths: rim,
	# shaped lining and back panelling. Omit a front gate or vertical dividers.
	for i in 10:
		var a0:=PI*float(i)/10.
		var a1:=PI*float(i+1)/10.
		var inside:=ELM.darkened(.09+float(i%2)*.021)
		var outside:=SAGE.lightened(float(i%3)*.031)
		Trim._quad(c,_point(a0,x,z0),_point(a1,x,z0),_point(a1,x,z1),_point(a0,x,z1),inside)
		Trim._quad(c,_point(a0,x,z0,.052),_point(a1,x,z0,.052),_point(a1,x,z1,.052),_point(a0,x,z1,.052),outside)
		Trim._quad(c,_point(a0,x,z1,.052),_point(a1,x,z1,.052),_point(a1,x,z1),_point(a0,x,z1),WILLOW)
		var lip_a:=_point(a0,x,z1+.011,.029)
		var lip_b:=_point(a1,x,z1+.011,.029)
		c.rod(lip_a,lip_b,.036,"BentWillow",WILLOW,.036,6)
	for sign_x:float in [-1.,1.]:
		c.box(Vector3(x+sign_x*.612,(.397+bottom)*.5,(z1+z0)*.5),Vector3(.053,.397-bottom,z1-z0),"Cheeks",ELM)
		c.rod(Vector3(x+sign_x*.611,bottom,z1+.009),Vector3(x+sign_x*.611,.397,z1+.009),.035,"BentWillow",WILLOW,.035,6)
	# The last bay is an open drinks arcade, not a box wrapped around the
	# real rear-right trough and its tap. Its open back starts beyond the
	# surveyed trough (z=.20..60), including the maximum 36 mm rim.
	if wet_bay:return
	# Vary plank height to follow the arch instead of painting a dark opening.
	for j in 7:
		var dx:=(j-3)*.150
		var top:=.387+.49*sqrt(maxf(0.,1.-pow((absf(dx)+.072)/.585,2.)))
		c.box(Vector3(x+dx,(top+bottom)*.5,z0+.002),Vector3(.144,top-bottom,.040),"Plank%d"%int(j%2),DARK.lightened(.06*(j%2)))
	# A shallow sill only at the back, never across the sleeping entrance.
	c.box(Vector3(x,bottom+.022,z0+.082),Vector3(1.10,.041,.112),"BackSill",ELM)

static func _board(c:Craft,slot:Vector2)->void:
	# The second runtime litter layer is 14 mm above the authored floor.
	# Cap the thin board ~6 mm above the straw, not inside it.
	var y:=float(Layout.SHELTERS.rabbits.floor)+.018
	var z:=slot.y+.42
	for j in 4:
		var half:=.51-.013*absf(j-1.5)
		c.box(Vector3(slot.x,y,z+(j-1.5)*.066),Vector3(half*2,.008,.062),"DryBoard%d"%int(j%2),ELM.lightened(.075+.055*(j%2)))
	for sign_x:float in [-1.,1.]:
		c.box(Vector3(slot.x+sign_x*.473,y+.002,z),Vector3(.033,.004,.265),"InsetPin",WILLOW)
