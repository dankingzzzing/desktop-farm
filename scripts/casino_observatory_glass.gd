extends RefCounted
## Fixed cut-glass pendants on the existing two tilted armillary rings.
## One opaque draw; no fake transparent sorting, pulsing, added light or shadows.

static func hang(wing: Node3D, y: float) -> void:
	var surf:=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.27
	mat.metallic=.14
	mat.emission_enabled=true
	mat.emission=Color("efbf81")
	mat.emission_energy_multiplier=.16
	surf.set_material(mat)
	for tier in 2:
		var center:=Vector3(0,y+.29+tier*.55,0)
		var tip:=Basis(Vector3.BACK,-.11 if tier else .17)
		var radius:=2.18-tier*.47
		for j in 16:
			var a:float=TAU*j/16.
			var radial:=Vector3(cos(a),0,sin(a))
			var tangent:=Vector3(-sin(a),0,cos(a))
			var mount:Vector3=center+tip*(radial*radius)
			# Odd panels are short slivers; alternating long/short pendants leave
			# open gaps in the silhouette rather than a solid cylinder of light.
			var drop:=.56 if j%2==0 else .32
			if tier==1:drop*=.63
			var width:=.17 if j%2==0 else .108
			_prism(surf,mount,tangent,radial,width,drop,(j+tier)%3)
	surf.index()
	var mesh:=MeshInstance3D.new()
	mesh.name="ArmillaryPrismFringe"
	mesh.mesh=surf.commit()
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wing.add_child(mesh)

static func _prism(s:SurfaceTool, at:Vector3, t:Vector3, r:Vector3, width:float, length:float, dye:int)->void:
	# Glass thickness is indicated by actual bevels and facet values. It remains
	# an economical opaque stylisation, not a claim of physical transmission.
	var ring:=PackedVector3Array()
	var foot:=PackedVector3Array()
	for k in 6:
		var a:=TAU*(float(k)+.5)/6.
		var outer:Vector3=t*cos(a)*width*.65+r*sin(a)*width*.48
		ring.append(at+outer+Vector3.DOWN*length*.18)
		foot.append(at+outer*.78+Vector3.DOWN*length*.72)
	var base:=Color(["edb369","f3d5a1","a4cad2"][dye])
	for k in 6:
		var next:=(k+1)%6
		var c:=base.lerp(Color("fff4d2"),[.16,.67,.20,.48,.06,.32][k])
		var outer:Vector3=((ring[k]+ring[next])*.5-at)
		outer.y=0.
		_face(s,at+Vector3.DOWN*.012,ring[k],ring[next],outer+Vector3.UP*.03,c.lightened(.09))
		_face(s,ring[k],foot[k],foot[next],outer,c)
		_face(s,ring[k],foot[next],ring[next],outer,c)
		_face(s,foot[k],at+Vector3.DOWN*length,foot[next],outer+Vector3.DOWN*.015,c.darkened(.10))

static func _face(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,out:Vector3,col:Color)->void:
	var n:=(c-a).cross(b-a).normalized()
	var forward:=n.dot(out)>0.
	var normal:=n if forward else -n
	for p:Vector3 in [a,b if forward else c,c if forward else b]:
		s.set_normal(normal);s.set_color(col.srgb_to_linear());s.add_vertex(p)
