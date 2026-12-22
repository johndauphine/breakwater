shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx;
uniform sampler2D base : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D rust : filter_linear_mipmap;
uniform sampler2D grit : filter_linear_mipmap_anisotropic;
uniform sampler2D scars : filter_linear_mipmap;
varying vec3 ws;
varying vec3 local;
void vertex(){
    ws=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    local=VERTEX;
}
void fragment(){
    vec2 uv=vec2(ws.x*.81+ws.z*.63,-ws.y);
    vec3 chips=texture(grit,uv*.46).rgb;
    vec3 dirt=texture(grit,uv*.151).rgb;
    vec3 f=texture(rust,UV).rgb;
    vec3 c=texture(base,UV).rgb;
    vec3 nm=texture(detail_n,UV).rgb;
    float fade=1.-smoothstep(-.04,.42,ws.y+dirt.r*.23-.17);
    float grime=smoothstep(.27,.64,texture(grit,uv*vec2(.943,.052)).r*.7+dirt.g*.3);
    float paint=smoothstep(.75,.76,ws.y)*smoothstep(-.944,-.928,-ws.y);
    if(ws.z<8. && ws.z>0.)paint=0.;
    else if(ws.z< -1.)paint*=.62;
    float stripe=step(.46,fract((ws.x+ws.z*.33-ws.y*.68)*1.98));
    vec3 pigment=mix(vec3(.104,.115,.123),vec3(.87,.576,.165),stripe);
    float weather=smoothstep(.38,.58,dirt.g*.54+chips.g*.41+chips.b*.24);
    float spalling=smoothstep(.50,.67,chips.g*.58+chips.b*.42);
    vec3 pits=texture(scars,vec2(ws.x*.51+ws.z*.15,ws.y*.58+floor(ws.z)*.31)).rgb;
    c=mix(c,pigment,paint*weather*.87);
    c*=.88+dirt.g*.29-.24*grime-.31*spalling;
    c*=mix(vec3(1.),vec3(.38,.38,.31),fade);
    c*=.48+pits.r*.64;
    c*=.83+.37*chips.b;
    nm.xy+=(chips.gb-.5)*(.077+.16*spalling)+(pits.gb-.5)*.72;
    NORMAL_MAP=nm;
    NORMAL_MAP_DEPTH=1.15;
    ROUGHNESS=clamp(.5+f.g*.42-.14*paint-.19*fade,.28,.94);
    AO=f.r;
    SPECULAR=.26;
    ALBEDO=c;
}
