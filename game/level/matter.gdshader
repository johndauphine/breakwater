shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D shadow_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.);
uniform float tile = 3.;
uniform int kind = 0;
uniform float wet = 1.;
varying vec3 p;
varying vec2 tc;
varying vec3 wn;
void vertex() {
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    vec3 n=abs(wn);
    if(n.y>.71){
        tc=p.xz*vec2(sign(wn.y),1.);
        TANGENT=(vec4(sign(wn.y),0.,0.,0.)*MODEL_MATRIX).xyz;
        BINORMAL=(vec4(0.,0.,1.,0.)*MODEL_MATRIX).xyz;
    }else{
        vec3 right=normalize(cross(vec3(0.,1.,0.),wn));
        tc=vec2(dot(right,p),-p.y);
        TANGENT=(vec4(right,0.)*MODEL_MATRIX).xyz;
        BINORMAL=(vec4(0.,-1.,0.,0.)*MODEL_MATRIX).xyz;
    }
    tc/=tile;
}
float stripe(float d, float w){
    return 1.-smoothstep(w-fwidth(d),w+fwidth(d)+.001,abs(d));
}
void fragment(){
    vec3 albedo=texture(color_tex,tc).rgb;
    vec3 orm=texture(orm_tex,tc).rgb;
    vec3 normal_map=texture(nrm_tex,tc).xyz;
    vec3 macro=texture(noise_tex,(p.xz+p.yy*.31)*.046).rgb;
    float tone=dot(albedo,vec3(.29,.62,.09));
    vec3 col=mix(albedo,vec3(tone),.48)*tint.rgb;
    vec3 heated=vec3(0.);
    float rough=orm.g;
    float nscale=1.12;
    if(kind==1){
        // Rain pools in worn low spots, leaving aggregate, lines and wheel tracks visible.
        vec3 detail=texture(noise_tex,p.xz*.132).rgb;
        vec3 grit=texture(noise_tex,p.xz*.93).rgb;
        float pools=macro.r*.59+macro.g*.18+detail.r*.17+grit.r*.06;
        float water=smoothstep(.55,.589,pools-tone*.095)*wet;
        float damp=smoothstep(.327,.57,pools)*wet;
        float road=abs(p.x+.6);
        float tracks=abs(mod(p.x+.67,2.)-1.);
        float oils=(1.-smoothstep(.07,.26,tracks+.04*macro.g))*.13*(1.-smoothstep(2.5,4.,road));
        col*=(.61+.42*macro.b-oils)*(1.-.43*damp);
        col*=.81+detail.g*.39;
        col*=.96+.05*grit.g;
        float lane=stripe(road-3.57,.063);
        lane+=stripe(road-3.81,.04)*step(.8,mod(p.z,1.65));
        lane+=stripe(road-14.2,.07);
        float white=stripe(p.x+.6,.06)*step(3.2,mod(p.z,6.3));
        white+=stripe(abs(mod(p.z+1.,5.)-2.5)-2.42,.047)*step(4.8,road)*step(road,11.);
        float chevrons=step(4.2,road)*step(road,6.55)*step(13.5,p.z)*step(p.z,19.);
        lane+=chevrons*stripe(mod(p.z-road*.78,1.)-.5,.12);
        float wear=smoothstep(.47,.68,(grit.b*.5+detail.g*.34+tone*.95));
        col=mix(col,vec3(.78,.55,.21)*(.49+tone*.88),clamp(lane,0.,1.)*wear);
        col=mix(col,vec3(.48,.49,.46)*(.4+tone*1.65),clamp(white,0.,1.)*wear);
        vec2 occuv=p.xz/80.+.5;
        float occ=textureLod(shadow_tex,occuv,1.).r*.45+textureLod(shadow_tex,occuv,3.).r*.36+textureLod(shadow_tex,occuv,5.).r*.19;
        col*=mix(.041,1.,pow(occ,2.85));
        col*=mix(.68,1.,smoothstep(.64,1.,occ+grit.g*.1));
        float soot=1.-smoothstep(.35,2.3,distance(p.xz,vec2(-10.5,14.2))+detail.g*.53);
        col*=1.-soot*.84;
        // A shallow slick catches the fire outside the charred patch.
        vec2 fire=vec2(-10.42,14.38);
        float slick=1.-smoothstep(2.2,4.3,distance(p.xz,fire+vec2(.82,.73))+2.*(detail.r-.5)+.56*(grit.r-.5));
        water=max(water,slick*.84)*(1.-soot);
        vec2 sight=normalize(fire-CAMERA_POSITION_WORLD.xz);
        float travel=dot(fire-p.xz,sight);
        float width=length((fire-p.xz)-sight*travel);
        float reach=clamp(distance(fire,CAMERA_POSITION_WORLD.xz)/max(.5,CAMERA_POSITION_WORLD.y),.35,10.);
        float dropoff=exp(-max(travel,0.)*(.12+1.2/reach))*smoothstep(-.55,.26,travel);
        float jitter=(grit.g-.5)*.91+(detail.g-.5)*.69+(normal_map.x-.5)*.84;
        float reflection=(1.-smoothstep(.04,1.01,width+jitter))*dropoff;
        float flicker=.94+.12*sin(TIME*9.5)+.21*sin(TIME*17.7+grit.r)+detail.r*.29;
        float heat=flicker*(soot*.29+reflection*(grit.r*.65+water*1.49+.17));
        heated=mix(vec3(1.,.29,.041),vec3(1.,.74,.36),smoothstep(.58,1.42,heat))*heat;
        rough=mix(clamp(orm.g*.85+.04,.56,.85),.33,damp);
        rough=mix(rough,.151+grit.g*.076,water);
        if(!OUTPUT_IS_SRGB) {
            // Broaden the low sun's glint on wet asphalt.
            rough=max(rough,.188+grit.g*.071);
        }
        nscale=mix(1.42,.055,water);
        normal_map.xy+=(texture(noise_tex,p.xz*.35+TIME*vec2(-.008,.001)).rg-.5)*.22*water;
    }else if(kind==2 || kind==3){
        vec2 wall=vec2((p.x+p.z)*.085,p.y*.046);
        vec3 runoff=texture(noise_tex,wall*vec2(3.7,.4)).rgb;
        float base=1.-smoothstep(-.09,1.96,p.y+macro.r*.65);
        float stain=smoothstep(.46,.82,runoff.r*.4+runoff.g*.36+macro.r*.31);
        float streak=texture(noise_tex,wall*vec2(10.,.57)).r;
        float rough_edges=texture(noise_tex,tc*.66).b;
        col*=1.05-stain*.58-base*.46-.31*smoothstep(.55,.78,streak*.67+rough_edges*.33);
        col*=.79+.26*macro.b;
        col*=mix(vec3(1.),vec3(.68,.75,.49),base*runoff.g);
        if(kind==3){
            float band=step(.72,p.y)*step(p.y,1.07);
            col=mix(col,vec3(.58,.14,.025)*(.4+tone*1.6),band*smoothstep(.25,.52,runoff.b+tone*.16));
        }
        rough=clamp(orm.g*.9,.55,.91)-.19*base;
    }else{
        col=mix(vec3(tone),albedo,.08)*tint.rgb;
        col*=.8+.4*macro.r;
        rough=clamp(orm.g*.83,.29,.72);
    }
    SPECULAR=kind==1?(OUTPUT_IS_SRGB?.33:.3):.39;
    EMISSION=heated;
    ALBEDO=col;
    ROUGHNESS=rough;
    METALLIC=(kind==0) ? .36 : 0.;
    NORMAL_MAP=normal_map;
    NORMAL_MAP_DEPTH=nscale;
    AO=orm.r;
}

