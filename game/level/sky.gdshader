shader_type sky;
uniform sampler2D pano : filter_linear, repeat_enable;
uniform float gain = 0.47;
uniform bool desktop = false;
uniform sampler2D terrain:repeat_enable,filter_linear_mipmap;
void sky() {
    vec3 d = EYEDIR;
    float az=atan(d.x,-d.z);
    float e=asin(clamp(d.y,-1.,1.));
    // Keep the bright part of the panorama on the bay, off the mission route.
    vec2 uv=vec2(az/TAU+0.717,0.5-max(-.001,e)/PI);
    vec3 c=texture(pano,uv).rgb*gain;
    vec3 radiance = c;
    float l=dot(c,vec3(.2126,.7152,.0722));
    c=mix(c,vec3(l),.14)*vec3(1.05,1.,1.02);
    c*=.86+(1.-smoothstep(-.1,.36,e))*.1;
    c=c/(1.+.57*c);
    c=pow(c,vec3(.58));
    c+=vec3(1.,.56,.21)*pow(max(dot(d,normalize(vec3(-.68,.19,-.71))),0.),18.)*.29;
    c=mix(c,vec3(.21,.215,.225),smoothstep(.0,.4,-e));
    if(desktop){
        vec3 sun=normalize(vec3(-.672,.309,-.672));
        float ca=clamp(dot(sun,d),0.,1.);
        float corona=pow(ca,13.)*.24+pow(ca,87.)*.55+pow(ca,862.)*1.65;
        float disc=1.-smoothstep(.0042,.006,distance(sun,d));
        vec3 light=radiance*vec3(.87,.95,1.08);
        c=light/(1.+.32*light)+vec3(.039,.073,.12);
        c+=vec3(1.,.62,.29)*(corona+disc*9.);
        c=mix(c,vec3(.072,.091,.108),smoothstep(.0,.26,-e));
    }
    float u=uv.x;
    vec3 crest=texture(terrain,vec2(u*2.,.23)).rgb;
    vec3 sub=texture(terrain,vec2(u*4.,.76)).rgb;
    float farline=.064+crest.r*.132+crest.g*.011+sub.b*.004;
    float nearline=.024+sub.r*.085+crest.r*.045+sub.g*.007;
    vec3 ridges=texture(terrain,vec2((u+e*.036)*6.,e*1.4)).rgb;
    if(desktop){
        // Broad slopes with smaller outcrops. Keep the frequencies periodic
        // so that the terrain wraps continuously behind the player.
        vec3 mass=textureLod(terrain,vec2(u,.466),2.).rgb;
        vec3 spur=textureLod(terrain,vec2(u*2.,.37),1.5).rgb;
        farline=.044+mass.r*.168+crest.r*.037+sub.b*.012;
        nearline=.019+spur.r*.102+sub.r*.021+crest.g*.009;
        nearline=min(nearline,farline-.009);
    }
    float optic=(.065-e*.45)*ridges.g+.058*sub.r;
    vec3 fjord=mix(vec3(.53,.627,.704),vec3(.89,.757,.63),pow(max(dot(d,normalize(vec3(-.68,.09,-.71))),0.),11.));
    vec3 hills=mix(c,fjord*(.89+optic),.79);
    c=mix(c,hills,1.-smoothstep(farline-.001,farline+.002,e));
    c=mix(c,fjord*(.68+ridges.r*.083+optic),1.-smoothstep(nearline-.001,nearline+.002,e));
    if(desktop){
        float behind = 1.-smoothstep(farline-.006,farline+.005,e);
        c=mix(c,c*c*vec3(.83,.89,.95),behind*.84);
        vec2 scree=texture(terrain,vec2(u*10.+e*.58,e*1.84)).gb;
        float light=dot(vec3(ridges.r,scree),vec3(.57,.31,.12));
        float peak=smoothstep(farline-.061,farline,e);
        float rock=smoothstep(.47,.77,light+.15*peak);
        c*=1.+behind*((light-.5)*.53-.045*peak);
        c+=behind*peak*rock*vec3(.138,.119,.112);
    }
    if(AT_CUBEMAP_PASS){c=min(c,vec3(3.));}
    COLOR=c;
}

