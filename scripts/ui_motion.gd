extends RefCounted

# Only change the ink on HUD paper. Keep the live button rectangles and
# font raster scale fixed, including on the very first frame of a rapid switch.
static func paper(control: Control) -> void:
 if control.has_meta("paper_fade"):
  var previous: Tween=control.get_meta("paper_fade")
  if previous and previous.is_valid():previous.kill()
 control.modulate.a=.72
 var fade:=control.create_tween()
 control.set_meta("paper_fade",fade)
 fade.tween_property(control,"modulate:a",1.,.125).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func reveal(control: Control) -> void:
 if control.has_meta("reveal_tween"):
  var previous: Tween=control.get_meta("reveal_tween")
  if previous and previous.is_valid():previous.kill()
 control.pivot_offset=control.size*.5;control.modulate.a=0.;control.scale=Vector2.ONE*.985
 var tween=control.create_tween().set_parallel(true);control.set_meta("reveal_tween",tween)
 tween.tween_property(control,"modulate:a",1.,.18)
 tween.tween_property(control,"scale",Vector2.ONE,.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
static func hover(button: Button,inside: bool) -> void:
 if button.has_meta("fixed_hit_area") or (inside and button.disabled):return
 if button.has_meta("hover_tween"):
  var previous: Tween=button.get_meta("hover_tween")
  if previous and previous.is_valid():previous.kill()
 button.pivot_offset=button.size*.5
 var tween=button.create_tween();button.set_meta("hover_tween",tween)
 tween.tween_property(button,"scale",Vector2.ONE*(1.012 if inside else 1.),.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
