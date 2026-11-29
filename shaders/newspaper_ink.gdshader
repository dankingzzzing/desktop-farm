shader_type canvas_item;
void fragment(){
 vec4 ink=texture(TEXTURE,UV)*COLOR;
 float grey=dot(ink.rgb,vec3(.299,.587,.114));
 // Treat the illustration as printed ink. White is transparent paper, so
 // there is no bright rectangular sticker around the drawing.
 COLOR=vec4(vec3(.12,.115,.105),clamp((.92-grey)/.85,0.,1.)*ink.a);
}
