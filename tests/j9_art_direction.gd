extends SceneTree
const Art = preload("res://scripts/art_direction.gd")
var checks:=0
var failed:=0
func check(value:bool,label:String)->void:
 checks+=1
 if not value:
  failed+=1
  push_error(label)
func _initialize()->void:
 for family in Art.FAMILY_COLORS:
  var prev:float=-1.
  for i in 3:
   var m:StandardMaterial3D=Art.family_material(family,i)
   var c:Color=Art.family_color(family,i)
   check(c.get_luminance()>prev,"ordered value "+family)
   check(m.roughness>0. and m.roughness<=1.,"roughness "+family)
   check(m.metallic>=.75 if family in ["iron","brass"] else m.metallic==0.,"metal "+family)
   check(m.albedo_color.is_equal_approx(c) if family!="glass" else m.albedo_color.a<.25,"palette "+family)
   prev=c.get_luminance()
  var a:StandardMaterial3D=Art.family_material(family,1)
  var b:StandardMaterial3D=Art.family_material(family,1)
  check(a!=b,"no shared mutation "+family)
 check(Art.family_material("glass",1).transparency==BaseMaterial3D.TRANSPARENCY_ALPHA,"actual transparent glass")
 print("RESULT J9_ART_DIRECTION ",checks-failed,"/",checks)
 quit(int(failed>0))