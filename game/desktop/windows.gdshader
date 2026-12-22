shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D panorama : filter_linear_mipmap, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    // Align the sky reflection with the HDR environment. Slight differences
    // in the angle of each pane break up a single continuous reflection.
    float pane=floor((p.x+1.57)/1.26);
    float angle=fract(sin(pane*23.17)*931.7)-.5;
    vec2 streak=texture(weather,p.xy*vec2(.87,.046)).rg;
    vec2 salt=texture(weather,p.xy*.42).gb;
    vec3 d=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
    d=normalize(d+vec3(angle*.046,(salt.g-.5)*.021+angle*.016,0.));
    vec2 uv=vec2(atan(d.x,-d.z)/TAU+.717,.5-max(.01,asin(clamp(d.y,-1.,1.)))/PI);
    vec3 sky=textureLod(panorama,uv,1.7).rgb;
    sky=sky/(1.+sky)*vec3(.35,.50,.59);
    float silt=smoothstep(.49,.91,.61*streak.r+.39*salt.g);
    float apron=1.-smoothstep(5.14,5.48,p.y+.17*(salt.r-.5));
    float reflection=smoothstep(.044,.23,d.y)*(.78+angle*.23);
    float glancing=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    ALBEDO=mix(vec3(.009,.019,.028),vec3(.096,.10,.099),(.54*silt+.21*apron));
    ROUGHNESS=.14+.22*silt+.13*apron;
    METALLIC=.38;
    EMISSION=sky*(.074+reflection*.47+glancing*.24)*(1.-.5*silt)*smoothstep(3.,5.,p.y);
}
