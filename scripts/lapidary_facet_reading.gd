extends RefCounted
## Optional workshop observations. Not serialized, not currency, not gemological certification.
const LegacyShape=preload("res://scripts/lapidary_rough_v1.gd")
const LegacyField=preload("res://scripts/lapidary_mineral_field_v1.gd")
const JadeShape=preload("res://scripts/lapidary_jade_rough_v2.gd")
const JadeField=preload("res://scripts/lapidary_jade_field_v2.gd")
const SAMPLES:=24

static func inspect(data:Dictionary,face:Dictionary,lot:String,seed:int)->Dictionary:
 if face.is_empty() or not data.has_all(["vertices","indices","surfaces"]):return {}
 var p:PackedVector3Array=data.vertices
 var ix:PackedInt32Array=data.indices
 var tags:PackedInt32Array=data.surfaces
 var n:Vector3=face.normal
 var d:float=face.offset_m
 var total:=0.
 var ids:=PackedInt32Array()
 var cum:=PackedFloat64Array()
 for i in tags.size():
  if tags[i]!=1:continue
  var a:=p[ix[i*3]];var b:=p[ix[i*3+1]];var c:=p[ix[i*3+2]]
  var cross:=(c-a).cross(b-a)
  if cross.length_squared()<1e-19 or cross.normalized().dot(n)<.9998:continue
  if maxf(absf(n.dot(a)-d),maxf(absf(n.dot(b)-d),absf(n.dot(c)-d)))>.000010:continue
  total+=cross.length();cum.append(total);ids.append(i)
 if ids.is_empty():return {}
 var jade:=int(data.get("geometry_version",1))==2 and lot=="dew"
 var shape:Dictionary=JadeShape.profile(seed,lot) if jade else LegacyShape.profile(seed,lot)
 if shape.is_empty():return {}
 var ext:Vector3=shape.extent
 var pigments:Array[Color]=[]
 var csum:=Vector3.ZERO
 var clarity:=0.;var cotton:=0.;var trace:=0.
 var cursor:=0
 for j in SAMPLES:
  var dst:=(j+.5)*total/SAMPLES
  while cursor<ids.size()-1 and cum[cursor]<dst:cursor+=1
  var k:=ids[cursor]*3
  var sr:=sqrt(fposmod(.33+.61803398875*j,1.));var r:=fposmod(.47+.41421356237*j,1.)
  var at:=p[ix[k]]*(1.-sr)+p[ix[k+1]]*(sr*(1.-r))+p[ix[k+2]]*(sr*r)
  var field:Dictionary
  if jade:field=JadeField.evaluate(seed,lot,at,ext,JadeShape.depth(shape,at))
  else:field=LegacyField.evaluate(seed,lot,at,ext,LegacyShape.depth(shape,at))
  var col:Color=field.color
  pigments.append(col)
  csum+=Vector3(col.r,col.g,col.b)
  clarity+=float(field.get("clarity",0.));cotton+=float(field.wisp)
  trace=maxf(trace,float(field.trace))
 csum/=SAMPLES
 var swatch:=Color(csum.x,csum.y,csum.z).linear_to_srgb()
 var tone:String
 if swatch.g>swatch.r*1.035 and swatch.g>swatch.b*1.03:tone="青绿"
 elif swatch.r>swatch.b*1.10 and swatch.g>swatch.b*1.07:tone="暖褐"
 elif swatch.b>swatch.g*1.045:tone="灰紫"
 else:tone="灰青"
 var translucency:="未测"
 if jade:
  clarity/=SAMPLES
  translucency="清透" if clarity>=.73 else ("柔润" if clarity>=.49 else "雾感")
 pigments.sort_custom(func(a:Color,b:Color)->bool:return a.get_luminance()<b.get_luminance())
 var swatches:=PackedStringArray()
 for k in [2,12,21]:swatches.append(pigments[k].linear_to_srgb().to_html(false))
 return {"swatches":swatches,"samples":SAMPLES,"swatch":swatch.to_html(false),"tone":tone,"clarity":translucency,
  "clarity_index":clarity if jade else -1.,"cotton_mean":cotton/SAMPLES,"trace_peak":trace,"face_key":str(face.key)}
