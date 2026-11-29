shader_type canvas_item;
uniform sampler2D screen_texture:hint_screen_texture,filter_linear;
uniform float film_time=0.;
void fragment(){
 vec2 uv=SCREEN_UV;
 vec3 paint=texture(screen_texture,uv).rgb;
 float grain=fract(sin(dot(floor(uv/SCREEN_PIXEL_SIZE)+floor(film_time*12.),vec2(12.9898,78.233)))*43758.5453)-.5;
 float vignette=1.-.13*pow(length((uv-.5)*vec2(1.,.7)),1.5);
 COLOR=vec4(paint*vignette+grain*.012,1.);
}
