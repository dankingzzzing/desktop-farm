shader_type spatial;
// Quiet object-space oak for the working boards. Select grain by joinery
// orientation, rather than stretching one grain texture around every face.
uniform vec4 heart : source_color = vec4(.57,.40,.27,1.);
uniform vec4 sap : source_color = vec4(.72,.55,.40,1.);
varying vec3 p;
varying vec3 n;
void vertex(){ p=VERTEX; n=NORMAL; }
void fragment(){
 bool top=abs(n.y)>.65;
 bool upright=!top && p.y<.75 && p.y>.18 && abs(n.z)>.65;
 float across=top?p.z:(upright?p.x:p.y);
 float along=upright?p.y:p.x;
 float cell=floor((across+2.)/0.166);
 float phase=fract(sin(cell*18.17+.84)*97.8);
 float warp=sin(along*3.4+5.*phase)+.35*sin(along*7.1+phase*3.);
 float wide=sin(across*38.+.75*warp+3.5*phase);
 float fine=sin(across*126.+2.3*warp+6.1*phase);
 float lod=1.-smoothstep(.002,.017,fwidth(across));
 float val=clamp(.55+.23*(phase-.5)+.13*wide+.045*fine*lod,.15,.90);
 ALBEDO=mix(heart.rgb,sap.rgb,val);
 ROUGHNESS=(top?.61:.76)+.05*(1.-val); SPECULAR=.28;
}