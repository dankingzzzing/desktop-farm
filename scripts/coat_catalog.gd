extends RefCounted

# Coats are cosmetic. These values never change hunger, health or production.
const IDS := ["native","honey","slate","pied","moon"]
const NAMES := ["原生毛色","蜂蜜奶油","雾蓝灰","花斑锦色","月光银"]
const RARITIES := ["常见","少见","稀有","珍稀","典藏"]
const CHANCES := [60,25,10,4,1]
const COLORS := [Color("91a47f"),Color("c8aa6d"),Color("789eb4"),Color("bc8bad"),Color("b8a8d5")]
const ALTERNATES := {"alpaca":"dark","milk_goat":"dark","rabbit":"brown","cat":"grey","dog":"husky"}
const PALETTES := {
 "honey":[["f2d3a2","b9849e","fff0d3","82b8b2","bf9cd0","548a9d"],["e7bb98","95b8af","fff0cf","b3a0d0","e1a5af","5b9d91"],["f3deac","b69bd0","fff3d6","86b9cd","d79992","6c8ea9"]],
 "slate":[["a9c8d8","d9a4b6","fff0d6","9c91c7","dfba82","67a99c"],["a7c8bf","9f9bc8","f4e7cd","d995a5","9ab9d9","a17a9d"],["b2b4d4","83b3b6","fff0d3","d898ac","b7ce91","668fbc"]],
 "pied":[["f0d8ae","9abdb7","fff0dc","c88da5","a09dce","698fa4"],["a8c6cf","ddac88","fff0d9","ad9ec9","d897ac","669f88"],["dec1d3","9dc0a3","fff0d5","dba985","8eaecb","9a78ac"]],
 "moon":[["c4c9e5","92bdb8","fff1d8","d69ab5","a7c89b","5e9ea1"],["e0c9e6","94b6cb","fff1d6","a4c5ae","dca6bd","638eaf"],["c5ded1","b9a1cb","fff3dd","93b8d5","d5a5a2","a880af"]]
}

static func palette(a: Dictionary) -> Array[Color]:
 var key: String=a.get("coat_id","native")
 if key=="native":key=String(a.get("variant",""))
 if not PALETTES.has(key):return []
 var random:=RandomNumberGenerator.new();random.seed=int(a.get("coat_seed",1))*3571+31
 var options: Array=PALETTES[key]
 var picked: Array=options[random.randi_range(0,options.size()-1)]
 var result: Array[Color]=[]
 for value in picked:result.append(Color(value))
 if int(a.get("coat_palette_version",2))<2:
  if random.randf()<.5:
   var previous:=result[3];result[3]=result[4];result[4]=previous
  return result
 # Independently compose small roles across the curated palette family. The
 # warm/cool body and patch still have deliberate value separation.
 for slot in [1,3,4,5]:
  var source: Array=options[random.randi_range(0,options.size()-1)]
  result[slot]=Color(source[slot])
 if random.randf()<.4:
  var temporary:=result[3];result[3]=result[4];result[4]=temporary
 var hue_step: float=[-.022,0.,.020][random.randi_range(0,2)]
 for slot in [0,1,3,4]:
  var c: Color=result[slot];result[slot]=Color.from_hsv(wrapf(c.h+hue_step,0.,1.),c.s,c.v)
 return result

static func combination_name(a: Dictionary) -> String:
 var names: Array=["奶糖","薄荷","莓果","蓝铃","蜜桃","杏仁","丁香","海盐"]
 var seed_value:=int(a.get("coat_seed",1))
 return names[posmod(seed_value,8)]+" × "+names[posmod(int(seed_value/11.0)+3,8)]

static func apply_visual(node: Node,a: Dictionary) -> void:
 var colors:=palette(a)
 for mesh in node.find_children("*","MeshInstance3D",true,false):
  mesh.set_instance_shader_parameter("coat_finish",float(a.get("coat_finish",.22)))
  mesh.set_instance_shader_parameter("coat_seed",float(posmod(int(a.get("coat_seed",1)),997)))
  if colors.size()!=6:continue
  for i in 6:mesh.set_instance_shader_parameter(["palette_body","palette_patch","palette_face","palette_accent","palette_beak","palette_eye"][i],colors[i])

static func roll(a: Dictionary) -> void:
 var draw := randi_range(1,100)
 var coat_index := 0
 var cumulative := 0
 for i in CHANCES.size():
  cumulative += CHANCES[i]
  if draw <= cumulative:coat_index=i;break
 a["coat_id"]=IDS[coat_index]
 a["variant"] = (String(ALTERNATES.get(a["type"],"")) if randf()<.45 else "") if coat_index==0 else IDS[coat_index]
 a["coat_seed"]=randi_range(1,999999)
 a["coat_finish"]=randf()
 a["coat_palette_version"]=2

static func ensure(a: Dictionary) -> void:
 # Schema 1–4 animals keep their authored texture, identity and markings.
 if not a.has("coat_id"):a["coat_id"]="native"
 if not a.has("coat_seed"):a["coat_seed"]=posmod(int(a["id"])*7919,999999)+1
 if not a.has("coat_finish"):a["coat_finish"]=.22
 if not a.has("coat_palette_version"):a["coat_palette_version"]=1
 a["coat_finish"]=clampf(float(a["coat_finish"]),0.,1.)

static func index(a: Dictionary) -> int:
 return maxi(0,IDS.find(a.get("coat_id","native")))

static func finish_name(value: float) -> String:
 if value<.15:return "柔亮"
 if value<.38:return "细绒"
 if value<.70:return "蓬松"
 return "斑驳"

static func describe(a: Dictionary) -> String:
 var i:=index(a)
 return "%s · %s · %s\n%s %.4f · 纹样 #%06d"%[NAMES[i],RARITIES[i],combination_name(a),finish_name(a.get("coat_finish",.22)),a.get("coat_finish",.22),int(a.get("coat_seed",1))]

static func visual_key(a: Dictionary) -> String:
 return "%s/%s/%s/%d/%.4f"%[a["type"],a.get("variant",""),bool(a.get("baby",false)) or a["type"]=="chick",int(a.get("coat_seed",0)),float(a.get("coat_finish",0.))]
