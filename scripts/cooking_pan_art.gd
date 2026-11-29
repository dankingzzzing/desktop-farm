extends RefCounted

# All pan parts share the same transform, including the handle and contents.
static func draw_pan(canvas: CanvasItem, center: Vector2, tilt: float, depth: float, broth: bool, temperature: float, phase: float) -> void:
 canvas.draw_set_transform(center,tilt,Vector2(1.,.50))
 canvas.draw_line(Vector2(64,4),Vector2(91,9),Color("353835"),14.,true)
 canvas.draw_line(Vector2(87,8),Vector2(141,17),Color("654332"),21.,true)
 canvas.draw_line(Vector2(89,4),Vector2(140,13),Color("b17a50"),11.,true)
 canvas.draw_circle(Vector2(141,16),8.,Color("805336"),true,-1.,true)
 canvas.draw_circle(Vector2(139,15),3.,Color("49332a"),true,-1.,true)

 canvas.draw_circle(Vector2(0,depth),74,Color("3d3935"),true,-1.,true)
 canvas.draw_circle(Vector2(0,depth*.74),76,Color("62534a"),true,-1.,true)
 canvas.draw_arc(Vector2(0,depth*.74),71,.27,2.7,36,Color("867265"),5.,true)
 canvas.draw_circle(Vector2.ZERO,78,Color("3b3732"),true,-1.,true)
 canvas.draw_circle(Vector2.ZERO,73,Color("8b7b6d"),true,-1.,true)
 canvas.draw_circle(Vector2.ZERO,66,Color("4e4540"),true,-1.,true)
 canvas.draw_circle(Vector2(0,3),61,Color("76594a"),true,-1.,true)
 canvas.draw_arc(Vector2.ZERO,74,3.34,5.56,36,Color("e1c9a9"),3.,true)
 canvas.draw_arc(Vector2.ZERO,69,.22,2.56,36,Color("a89582"),2.,true)
 for y in [-7.,7.]:
  canvas.draw_circle(Vector2(64,y),3.4,Color("d9bf9b"),true,-1.,true)

 if broth:
  _draw_broth(canvas,temperature,phase)
 else:
  canvas.draw_arc(Vector2.ZERO,52,3.5,5.6,24,Color("957461"),3.,true)
  canvas.draw_arc(Vector2(0,4),44,.22,2.3,24,Color("60483d"),3.,true)
 canvas.draw_set_transform(Vector2.ZERO)

static func _draw_broth(canvas: CanvasItem, temperature: float, phase: float) -> void:
 canvas.draw_circle(Vector2(0,7),57,Color("a65935"),true,-1.,true)
 canvas.draw_circle(Vector2(0,4),53,Color("da9651"),true,-1.,true)
 canvas.draw_arc(Vector2(0,4),49,3.45,5.6,30,Color("f5c47b"),3.,true)
 canvas.draw_arc(Vector2(0,5),39,.22,2.14,24,Color("c37a40"),3.,true)
 var bubbles:=clampi(floori((temperature-36.)/8.),0,7)
 for i in bubbles:
  var progress:=fposmod(phase*(.8+temperature*.014)+i*.37,1.)
  var point:=Vector2.from_angle(i*2.399)*(16.+float(i%3)*11.)
  canvas.draw_arc(point,2.5+progress*6.,0.,TAU,14,Color(1.,.86,.59,(1.-progress)*.9),2.,true)
