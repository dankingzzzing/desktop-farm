extends RefCounted
## Decorative, surface-modeled rune disk for the abyss creature. Angles are in its local XY plane.
## Center comes from the +30 model's StreamRuneAnchor, so it follows the blade without spinning the blade.
const OCHRE := Color("775522")
const BRONZE := Color("ae7828")
const AMBER := Color("d99530")
const GOLD := Color("edbb59")
const CREAM := Color("ffda88")

class RuneDrive extends Node3D:
 var elapsed := 0.0
 var outer: Node3D
 var inner: Node3D
 func pose(t: float) -> void:
  elapsed=t
  outer.rotation.z=fposmod(0.12+t*0.35+PI,TAU)-PI
  inner.rotation.z=fposmod(-0.29-t*0.56+PI,TAU)-PI
 func _process(delta: float) -> void:
  pose(elapsed+delta)

class Engraving:
 var p := PackedVector3Array()
 var col := PackedColorArray()
 func tri(a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color) -> void:
  p.append(a)
  p.append(b)
  p.append(c)
  col.append(ca)
  col.append(cb)
  col.append(cc)
 func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,ca:Color,cb:Color) -> void:
  tri(a,b,c,ca,ca,cb)
  tri(a,c,d,ca,cb,cb)
 func finish(parent:Node3D,label:String) -> void:
  var arrays := []
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=p
  arrays[Mesh.ARRAY_COLOR]=col
  var model:=ArrayMesh.new()
  model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  var m:=StandardMaterial3D.new()
  m.vertex_color_use_as_albedo=true
  m.vertex_color_is_srgb=true
  m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  m.cull_mode=BaseMaterial3D.CULL_DISABLED
  var instance:=MeshInstance3D.new()
  instance.name=label
  instance.mesh=model
  instance.material_override=m
  instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  instance.set_meta("forge_decoration",true)
  instance.set_meta("forge_fit_ignore",true)
  instance.set_meta("forge_visual_only",true)
  parent.add_child(instance)

static func build(root:Node3D,level:int) -> void:
 if level!=30:
  return
 var anchor:Node3D=root if root.name=="StreamRuneAnchor" else root.find_child("StreamRuneAnchor",true,false) as Node3D
 if anchor==null or anchor.has_node("StreamRuneClock"):
  return
 var radius:=clampf(float(anchor.get_meta("stream_rune_radius",.42)),.24,.73)
 var finial:=RuneDrive.new()
 finial.name="StreamRuneClock"
 finial.scale.y=clampf(float(anchor.get_meta("stream_rune_height_ratio",.82)),.74,1.07)
 anchor.add_child(finial)
 finial.outer=_rotor(finial,"StreamRuneDisk",-.007)
 finial.inner=_rotor(finial,"StreamRuneCounterBand",.008)
 _outer(finial.outer,radius)
 _inner(finial.inner,radius)
 finial.pose(0.0)

static func _rotor(p:Node3D,label:String,z:float) -> Node3D:
 var n:=Node3D.new()
 n.name=label
 n.position.z=z
 n.set_meta("forge_decoration",true)
 n.set_meta("forge_fit_ignore",true)
 p.add_child(n)
 return n

static func _pt(r:float,a:float,z:float) -> Vector3:
 return Vector3(r*cos(a),r*sin(a),z)

static func _arc(out:Engraving,r:float,a:float,b:float,wide:float,edge:float,z:float,dark:Color,bright:Color) -> void:
 var count:=maxi(5,ceili((b-a)*22.0))
 for k in count:
  var t0:=float(k)/count
  var t1:=float(k+1)/count
  var a0:=lerpf(a,b,t0)
  var a1:=lerpf(a,b,t1)
  var w0:=wide*lerpf(edge,1.0,smoothstep(0.0,.25,minf(t0,1.0-t0)))
  var w1:=wide*lerpf(edge,1.0,smoothstep(0.0,.25,minf(t1,1.0-t1)))
  var crest:=bright.lerp(CREAM,.39*smoothstep(.1,.78,t0))
  var o0:=_pt(r+w0,a0,z)
  var o1:=_pt(r+w1,a1,z)
  var c0:=_pt(r+w0*.19,a0,z+wide*.31)
  var c1:=_pt(r+w1*.19,a1,z+wide*.31)
  var i0:=_pt(r-w0,a0,z)
  var i1:=_pt(r-w1,a1,z)
  out.quad(o0,o1,c1,c0,dark,crest)
  out.quad(c0,c1,i1,i0,crest,dark.lightened(.22))

static func _diamond(out:Engraving,r:float,a:float,h:float,w:float,z:float,gold:Color) -> void:
 var n:=Vector2(cos(a),sin(a))
 var t:=Vector2(-n.y,n.x)
 var q:=n*r
 var v0:=q+n*h
 var v1:=q+t*w
 var v2:=q-n*h*.88
 var v3:=q-t*w
 var center:=Vector3(q.x,q.y,z+w*.44)
 var corners:=PackedVector3Array([Vector3(v0.x,v0.y,z),Vector3(v1.x,v1.y,z),Vector3(v2.x,v2.y,z),Vector3(v3.x,v3.y,z)])
 for k in 4:
  out.tri(corners[k],corners[(k+1)%4],center,gold.darkened(.19 if k<=1 else .04),gold,CREAM)

static func _segment(out:Engraving,a:Vector2,b:Vector2,h:float,z:float) -> void:
 if a.distance_squared_to(b)<.000001:
  return
 var side:Vector2=(b-a).orthogonal().normalized()*h
 var a0:=Vector3(a.x-side.x,a.y-side.y,z)
 var b0:=Vector3(b.x-side.x,b.y-side.y,z)
 var a1:=Vector3(a.x+side.x,a.y+side.y,z)
 var b1:=Vector3(b.x+side.x,b.y+side.y,z)
 var a2:=Vector3(a.x,a.y,z+h*.38)
 var b2:=Vector3(b.x,b.y,z+h*.38)
 out.quad(a0,b0,b2,a2,BRONZE,GOLD)
 out.quad(a2,b2,b1,a1,CREAM,AMBER)

static func _glyph(out:Engraving,r:float,a:float,glyph:int,size:float) -> void:
 # Abstract markings assembled from fin splits, hook bends and diamond-null silhouettes.
 # Deliberately neither text glyphs nor a borrowed rune alphabet.
 var marks:Array[PackedVector2Array]=[]
 match glyph%6:
  0:
   marks=[PackedVector2Array([Vector2(-.75,-.61),Vector2(.40,-.79),Vector2(.65,-.27),Vector2(-.06,.17),Vector2(.61,.68)]),PackedVector2Array([Vector2(-.67,.53),Vector2(-.35,.34)])]
  1:
   marks=[PackedVector2Array([Vector2(-.73,-.54),Vector2(-.33,.56),Vector2(.32,.82),Vector2(.68,.28)]),PackedVector2Array([Vector2(-.36,.29),Vector2(.00,-.62),Vector2(.60,-.72)])]
  2:
   marks=[PackedVector2Array([Vector2(-.77,-.32),Vector2(-.10,.65),Vector2(.32,.51),Vector2(.65,-.25),Vector2(.15,-.70),Vector2(-.43,-.59)]),PackedVector2Array([Vector2(-.12,.16),Vector2(.06,-.18)])]
  3:
   marks=[PackedVector2Array([Vector2(-.74,.41),Vector2(-.07,.71),Vector2(.70,.60)]),PackedVector2Array([Vector2(-.45,-.56),Vector2(-.12,-.39),Vector2(.61,-.64)]),PackedVector2Array([Vector2(.07,.43),Vector2(-.38,-.21),Vector2(.53,-.25)])]
  4:
   marks=[PackedVector2Array([Vector2(-.56,-.56),Vector2(-.61,.49),Vector2(.09,.74),Vector2(.63,.32),Vector2(.09,-.02)]),PackedVector2Array([Vector2(.63,-.56),Vector2(.26,-.43),Vector2(-.13,-.10)])]
  _:
   marks=[PackedVector2Array([Vector2(-.75,.13),Vector2(-.27,.72),Vector2(.45,.65),Vector2(.33,.06),Vector2(-.34,-.64),Vector2(.61,-.62)]),PackedVector2Array([Vector2(.63,.27),Vector2(.73,-.12)])]
 var normal:=Vector2(cos(a),sin(a))
 var tangent:=Vector2(normal.y,-normal.x)
 var center:=normal*r
 for strokes:PackedVector2Array in marks:
  for k in strokes.size()-1:
   var v:=strokes[k]*size
   var next:=strokes[k+1]*size
   _segment(out,center+tangent*v.x+normal*v.y,center+tangent*next.x+normal*next.y,size*.077,.012)

static func _band(out:Engraving,r:float) -> void:
 # A real raised annulus behind the engraved markings, visibly deeper than a wire halo.
 for k in 144:
  var a:=TAU*float(k)/144.
  var b:=TAU*float(k+1)/144.
  var glow:=.48+.36*sin(a+1.1)
  var tone:=OCHRE.lerp(BRONZE,glow)
  var hm:=AMBER.lerp(GOLD,.16+glow*.30)
  var outer_a:=_pt(r*.984,a,0.)
  var outer_b:=_pt(r*.984,b,0.)
  var shoulder_a:=_pt(r*.962,a,.009)
  var shoulder_b:=_pt(r*.962,b,.009)
  var inner_a:=_pt(r*.753,a,0.)
  var inner_b:=_pt(r*.753,b,0.)
  var face_a:=_pt(r*.782,a,.009)
  var face_b:=_pt(r*.782,b,.009)
  out.quad(outer_a,outer_b,shoulder_b,shoulder_a,tone,hm)
  out.quad(shoulder_a,shoulder_b,face_b,face_a,tone,tone.darkened(.32))
  out.quad(face_a,face_b,inner_b,inner_a,hm,tone)
  out.quad(_pt(r*.984,a,-.014),_pt(r*.984,b,-.014),outer_b,outer_a,OCHRE.darkened(.31),BRONZE)
  out.quad(_pt(r*.753,a,-.014),_pt(r*.753,b,-.014),inner_b,inner_a,OCHRE.darkened(.31),BRONZE)

static func _ray(out:Engraving,r:float,a:float,longer:bool) -> void:
 var wing:=.066 if longer else .030
 var tip:=1.108 if longer else 1.046
 var center:=_pt(r*.964,a,.004)
 var left:=_pt(r*.951,a-wing,.003)
 var right:=_pt(r*.951,a+wing,.003)
 var point:=_pt(r*tip,a,.004)
 out.tri(left,point,center,BRONZE,GOLD,AMBER)
 out.tri(center,point,right,GOLD,CREAM,BRONZE)

static func _outer(node:Node3D,r:float) -> void:
 var ring:=Engraving.new()
 _band(ring,r)
 _arc(ring,r*.977,-.012,TAU+.012,r*.012,1.,.011,BRONZE,GOLD)
 _arc(ring,r*.769,-.012,TAU+.012,r*.007,1.,.011,BRONZE,CREAM)
 for i in 12:
  var a:=TAU*float(i)/12.0
  _ray(ring,r,a,i%3==0)
  _segment(ring,Vector2.from_angle(a)*(r*.787),Vector2.from_angle(a)*(r*.953),r*.0022,.012)
  _glyph(ring,r*.869,a+TAU/24.,i,r*.073)
  _diamond(ring,r*.980,a,r*.016,r*.009,.013,GOLD if i%3==0 else AMBER)
 ring.finish(node,"StreamRuneEngravedRaisedAnnulus")

static func _inner(node:Node3D,r:float) -> void:
 var ring:=Engraving.new()
 for i in 6:
  var a:=TAU*(float(i)+.5)/6.0
  _arc(ring,r*.725,a+.056,a+TAU/6.0-.053,r*.007,.20,0.0,OCHRE,AMBER)
  _arc(ring,r*.681,a+.232,a+TAU/6.0-.236,r*.0050,.11,.001,BRONZE,GOLD)
  _diamond(ring,r*.718,a+.005,r*.019,r*.012,.002,GOLD)
  if i%2==0:
   _diamond(ring,r*.671,a+.536,r*.014,r*.016,.003,CREAM)
 ring.finish(node,"StreamRuneCounterpointInnerRails")
