shader_type spatial;
uniform sampler2D chop: filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    VERTEX.y+=.14*sin(dot(p.xz,vec2(.36,.53))+TIME*1.6)+.23*sin(p.z*.53+TIME*1.2)+.11*sin(p.x*.8-TIME);
}
void fragment(){
    vec3 a=texture(chop,p.xz*vec2(.018,.064)+vec2(.011,.024)*TIME).rgb;
    vec3 b=texture(chop,p.zx*vec2(.126,.062)+vec2(-.022,.016)*TIME).rgb;
    vec2 n=vec2(a.r-b.g,b.r-a.g);
    NORMAL_MAP=vec3(.5+n*.42,1.);
    ROUGHNESS=.19;
    ALBEDO=vec3(.014,.055,.062)*(.6+a.r)+.27*smoothstep(.72,.81,b.r*.6+a.r*.4);
    SPECULAR=.86;
    if(!OUTPUT_IS_SRGB){
        ROUGHNESS=.31;
        SPECULAR=.46;
    }
}
