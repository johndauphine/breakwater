shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform bool floor_mark=false;
void fragment(){
    vec3 grime=texture(noise_tex,UV*.68).rgb;
    if(floor_mark){
        float edge=length(UV-.5)*2.;
        float soot=1.-smoothstep(.25,.83,edge+(grime.g-.52)*.46);
        ALPHA=.71*soot;
        ALBEDO=vec3(.047,.034,.022)+.088*grime.b;
    }else{
        float stripe=1.-smoothstep(.01,.045,min(abs(UV.y-.3),abs(UV.y-.7)));
        float d=grime.r*.38+grime.g*.4+grime.b*.22;
        ALBEDO=vec3(.075,.068,.061)+vec3(.21,.135,.068)*smoothstep(.38,.75,d)+stripe*.065;
        ROUGHNESS=clamp(.42+.47*d,.39,.89);
        METALLIC=.45;
        ALPHA=1.;
    }
}
