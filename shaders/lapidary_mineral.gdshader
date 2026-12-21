shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// A sawn rock is opaque and sits inside its own host. No screen texture, alpha,
// emission, timer or second pass. The deeper pigment shifts slightly with view;
// the weathered contact and diagnostic surface inclusions stay put.
uniform int lithology = 0;
uniform bool lengthwise = true;
uniform vec3 plane_u;
uniform vec3 plane_v;
uniform vec2 half_span;
uniform int surface_kind = 0; // 0 slice face, 1 outer shell, 2 anatomical inclusion, 3 external mark
uniform float inclusion_bias = 0.0;
uniform float offcut = 0.0;
uniform vec4 country : source_color;
uniform vec4 weathered : source_color;
uniform vec4 depths : source_color;
uniform vec4 body : source_color;
uniform vec4 veil : source_color;
varying vec3 stone;
varying vec3 camera_u;
varying vec3 camera_v;

void vertex() {
    stone = VERTEX;
    camera_u = normalize(mat3(MODELVIEW_MATRIX) * plane_u);
    camera_v = normalize(mat3(MODELVIEW_MATRIX) * plane_v);
}

// Hash integer lattice coordinates themselves. Adding floating corner offsets
// before sin()*large constants breaks corner continuity on real GPUs.
float site(ivec2 cell) {
    uint v = uint(cell.x)*1597334677u ^ uint(cell.y)*3812015801u;
    v ^= v >> 16u; v *= 2246822519u; v ^= v >> 13u;
    return float(v & 16777215u)/16777215.0;
}
float noise2(vec2 p) {
    ivec2 i = ivec2(floor(p));
    vec2 f = fract(p), t = f*f*(3.0-2.0*f);
    return mix(mix(site(i),site(i+ivec2(1,0)),t.x),
               mix(site(i+ivec2(0,1)),site(i+ivec2(1,1)),t.x),t.y);
}
// Only the honey crosscut needs irregular crystal cleavage cells. Place
// centres asymmetrically and mute most grains, instead of a lattice of stars.
vec2 crystal_cells(vec2 p) {
    ivec2 cell = ivec2(floor(p));
    vec2 f=fract(p);
    float first=8.0, second=8.0, pigment=0.0;
    for (int y=-1; y<=1; y++) {
        for (int x=-1; x<=1; x++) {
            ivec2 ij=cell+ivec2(x,y);
            vec2 d=vec2(float(x),float(y))+.12+.76*vec2(site(ij),site(ij+ivec2(17,7)))-f;
            float dd=dot(d,d);
            if (dd<first) {second=first; first=dd; pigment=site(ij+ivec2(3,21));}
            else {second=min(second,dd);}
        }
    }
    return vec2(sqrt(second)-sqrt(first),pigment);
}
void fragment() {
    vec2 p = vec2(dot(stone,plane_u),dot(stone,plane_v))/max(half_span,vec2(0.025));
    vec2 viewshift = 0.058*vec2(dot(VIEW,camera_u),dot(VIEW,camera_v));
    vec2 q = p + vec2(1.7*float(lithology),lengthwise?0.90:4.45);
    float crag = noise2(q*3.7);
    float grain = noise2((q + crag*.04)*32.0);
    float tooth = noise2((q + crag*.12)*13.3);
    vec3 rind = mix(country.rgb*0.76,weathered.rgb*0.80,0.21+0.49*crag+0.18*grain);
    // Exterior marks never sample the polished interior.
    if (surface_kind==1 || surface_kind==3) {
        // Blend two projections in stone space, never the chosen cut plane.
        // The same physical rind therefore survives selecting, buying and cutting.
        vec2 g=vec2(stone.x+.44*stone.y,stone.z-.67*stone.y)*30.0 + float(lithology)*3.7;
        float base=noise2(g*.67), fleck=noise2(g*3.8), grit=noise2(g*12.3);
        float bed=smoothstep(.53,.79,noise2(vec2(g.x*.45,g.y*2.5+base)));
        float weather=.10+.31*base+.12*fleck;
        if (lithology==1) {weather+=.17*bed;}
        if (lithology==2) {weather+=.075*smoothstep(.61,.85,fleck);}
        vec3 skin=mix(country.rgb*.74,weathered.rgb*.76,weather);
        ALBEDO=skin*(.71+.15*grit+.22*fleck);
        if (surface_kind==3) {
            // Faint natural ridges, not coloured cords forecasting the cut.
            float exposed_trace=smoothstep(.31,.67,.65*base+.35*fleck);
            ALBEDO = mix(ALBEDO, mix(weathered.rgb,body.rgb,.25),.04+.24*exposed_trace);
        }
        ROUGHNESS = .77+.19*grit;
        SPECULAR = .23;
    } else {
        vec2 h = q + viewshift;
        float deep = noise2(h*2.15);
        float cloud = noise2(h*5.6 + vec2(1.8*deep,-1.2*deep));
        float haze = noise2(q*8.2 + 1.3*crag);
        // A noisy, off-centre host boundary traverses all old submeshes
        // continuously. This replaces two hard concentric jewellery rims.
        float wall = length((p-vec2(.026,-.035))*vec2(1.01,.95)) + .12*(crag-.5) + .070*(tooth-.5);
        float edgepos = .725 + .048*sin(p.y*5.3 + .65) + .032*sin(p.x*7.0 - .2);
        float exposed = 1.0-smoothstep(edgepos-.024,edgepos+.055,wall);
        float transition = 1.0-smoothstep(edgepos+.035,edgepos+.17,wall);
        float tone, plume, polish;
        if (lithology==0) {
            // A mossy cloud system in the long cut; denser pooled lenses across it.
            float river = abs(p.y-.25*p.x + .29*(deep-.46)+.13*(cloud-.5));
            float eye = length((p-vec2(-.07,.045))*vec2(.95,1.42)) + .19*(cloud-.55);
            float field = lengthwise ? (1.0-smoothstep(.025,.26,river)) : (1.0-smoothstep(.08,.39,eye));
            tone = clamp(.25+.64*cloud+.24*deep-.45*field,.0,1.0);
            plume = smoothstep(.32,.78,.57*deep+.43*haze) * (.62-.24*field);
            polish = .34+.09*tooth;
        } else if (lithology==1) {
            // Rough brown host punctuated by honey bedding or by angular pockets.
            vec2 g = h + vec2(.11*deep,.20*(cloud-.5));
            float drift = (g.y-.20*g.x)*14.0+2.4*deep;
            float bed = smoothstep(.32,.82,.50+.29*sin(drift)+.18*sin(drift*1.83+.8));
            vec2 fragment_cell = vec2(0.0);
            if (!lengthwise) { fragment_cell=crystal_cells(vec2(g.x+.18*g.y,g.y)*vec2(5.8,4.3)); }
            float chip = smoothstep(.085,.29,fragment_cell.x)*smoothstep(.59,.91,fragment_cell.y);
            float pattern = lengthwise ? bed : chip;
            tone = clamp(.12+.51*cloud+.28*pattern,.0,1.0);
            plume = lengthwise ? (.12+.32*bed)*haze : .30*chip;
            polish = lengthwise ? .43+.14*tooth : .50-.19*chip+.08*grain;
        } else {
            // Purple growth sectors diverge at oblique angles; not repeated decals.
            float plane;
            if (lengthwise) {
                float s = p.y-.38*p.x+.095*(deep-.5);
                float stem = 1.0-smoothstep(.013,.112,abs(s));
                float branch = 1.0-smoothstep(.014,.14,abs(p.y+.20*p.x-.18+ .12*(cloud-.5)));
                float pale = 1.0-smoothstep(.022,.145,abs(s-.16-.04*p.x));
                plane = pale;
                tone=clamp(.24+.44*deep+.15*cloud-.31*stem-.18*branch*smoothstep(-.31,.24,p.x),0.0,1.0);
                plume=(.12+.30*pale)*smoothstep(.26,.77,haze);
            } else {
                // Two offset irregular domains with angular edges: no repeated
                // bars, no symmetric icon filling the sawn interior.
                vec2 a=p-vec2(-.26,.12);
                vec2 b=p-vec2(.28,-.045);
                float da=max(abs(a.x+.20*a.y)*.95,abs(a.y-.36*a.x)*1.34)+.09*(cloud-.47);
                float db=max(abs(b.x-.44*b.y)*1.27,abs(b.y+.25*b.x)*1.51)+.11*(deep-.53);
                float d=min(da,db);
                float pocket=1.0-smoothstep(.14,.32,d);
                float wispmargin=1.0-smoothstep(.012,.057,abs(d-.28));
                plane=wispmargin;
                tone=clamp(.42+.32*deep+.16*cloud-.42*pocket,0.0,1.0);
                plume=(.17+.24*wispmargin)*(.45+.55*haze);
            }
            polish = .29+.13*tooth+.03*(1.0-plane);
        }
        vec3 flesh = mix(depths.rgb,body.rgb,tone);
        flesh = mix(flesh,veil.rgb,plume);
        // Existing diagnostic seams blend into their parent material, losing
        // their old sticker-like continuous contour in patches.
        if (surface_kind==2) {
            float seam = smoothstep(.37,.77,.55*haze+.45*crag);
            if (lithology==2 && !lengthwise) { seam *= .48; }
            flesh = mix(flesh, inclusion_bias>0.0 ? veil.rgb : depths.rgb, seam*abs(inclusion_bias));
        }
        vec3 crust = mix(rind,weathered.rgb,(.14+.55*tooth)*transition);
        ALBEDO = mix(crust, flesh*(1.0-.09*offcut), exposed);
        ROUGHNESS = mix(.77+.12*grain,polish + .035*offcut,exposed);
        SPECULAR = mix(.24,.49,exposed);
    }
}
