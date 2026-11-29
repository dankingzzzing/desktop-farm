shader_type canvas_item;
render_mode unshaded;
varying vec4 particle_colour;
void vertex(){particle_colour=COLOR;}
void fragment(){
 vec2 p=(UV-.5)*2.;float r=length(p);
 float band=exp(-pow((r-.72)*18.,2.));
 vec2 normal=p/max(r,.001);
 COLOR=vec4(normal*.5+.5,band,band*particle_colour.a);
}
