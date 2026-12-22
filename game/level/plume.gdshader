shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D noise_map:repeat_enable,filter_linear_mipmap;
uniform int mode=0;
uniform float phase;
uniform float opacity=1.;
uniform vec3 hue=vec3(.25);
varying float eye_distance;
void vertex(){
    eye_distance=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
    MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
    vec2 uv=UV-vec2(.5);
    vec3 n=texture(noise_map,uv*.313+vec2(TIME*.023+phase,TIME*.056)).rgb;
    float r=length(uv)*2.;
    float shape=max(0.,1.-r);
    if(mode==1){
        float h=1.-UV.y;
        float t=TIME*(.45+.26*phase)+phase*21.;
        vec2 flow=vec2(uv.x+.11*h*h+.05*sin(t*12.+uv.y*10.)*h,uv.y);
        vec2 folds=texture(noise_map,vec2(.36,.15)*flow+vec2(phase,t*.35)).rg-.5;
        float tongues=texture(noise_map,flow*vec2(.54,.18)+.062*folds+vec2(phase,t*.47)).r-.5;
        float heat=.98-h-2.08*abs(flow.x+folds.x*h*.5)+(.37*folds.y+.72*tongues+.34*folds.x)*(.7+h);
        float flame=smoothstep(.03,.43,heat);
        ALBEDO=mix(vec3(1.,.24,.021),vec3(1.,.86,.22),flame);
        ALBEDO+=vec3(.28,.34,.68)*smoothstep(.31,.75,heat);
        ALPHA=smoothstep(-.073,.17,heat)*smoothstep(.0,.084,h)*(1.-smoothstep(.82,1.,h))*(1.-smoothstep(.34,.50,abs(uv.x)));
    }else if(mode==2){
        ALBEDO=hue;
        ALPHA=pow(shape,2.3)*(.54+.09*sin(TIME*11.+phase));
    }else if(mode==3){
        vec2 a=texture(noise_map,uv*vec2(.73,.21)+vec2(TIME*.092+phase,.2)).rg;
        float ribbon=length(vec2(uv.x,uv.y+.36*(a.x-.5)))*2.;
        ALBEDO=hue*(.84+.34*n.r);
        ALPHA=opacity*(1.-smoothstep(.26,1.,ribbon))*smoothstep(.32,.69,.65*n.r+.35*a.y)*smoothstep(3.,9.,eye_distance);
    }else{
        ALBEDO=hue*(.53+n.r*.88);
        ALPHA=opacity*shape*smoothstep(.18,.72,n.r*.63+n.g*.37+shape*.21)*.82;
    }
    if(!OUTPUT_IS_SRGB){
        // The desktop canvas receives linear HDR, including fire above white.
        ALBEDO=pow(max(ALBEDO,vec3(0.)),vec3(2.2));
        if(mode==1)ALBEDO*=vec3(4.6,2.31,.91);
        if(mode==2)ALBEDO*=1.33;
    }
}

