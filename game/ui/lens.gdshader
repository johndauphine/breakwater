shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame:hint_screen_texture,filter_linear,repeat_disable;
uniform float dim = .0;
uniform float trauma = .0;
uniform float low = .0;
uniform float quality=1.;
uniform bool desktop=false;
void fragment(){
    vec2 p=UV-.5;
    vec2 uv=SCREEN_UV;
    vec2 px=SCREEN_PIXEL_SIZE;
    float v=dot(p,p)*1.85;
    float grain=fract(52.982*fract(dot(FRAGCOORD.xy+vec2(fract(TIME)*45.),vec2(.06711056,.00583715))));
    vec3 film=textureLod(frame,uv,0.).rgb;
    if(quality>.5) {
        vec2 sx=px*vec2(.62,.62);
        vec3 surrounding=(textureLod(frame,uv+sx,0.).rgb+textureLod(frame,uv-sx,0.).rgb+
            textureLod(frame,uv+vec2(-sx.x,sx.y),0.).rgb+textureLod(frame,uv+vec2(sx.x,-sx.y),0.).rgb)*.25;
        vec3 difference=film-surrounding;
        if(desktop) {
            film+=clamp(difference*.28,vec3(-.029),vec3(.029));
        }else{
            film-=difference*smoothstep(.055,.59,length(difference))*.38;
            film.r=mix(film.r,textureLod(frame,uv-px*p*v*1.63,0.).r,.5);
            film.b=mix(film.b,textureLod(frame,uv+px*p*v*1.23,0.).b,.46);
            film+=max(surrounding-.62,vec3(0.))*.09;
        }
        if(quality>1.5 && !desktop) {
            // Short scattering radius in bright areas without blurring the reticle.
            vec2 spread=px*vec2(4.6,2.8);
            vec2 other=px*vec2(-2.8,4.6);
            vec3 glare=max(textureLod(frame,uv+spread,0.).rgb-.67,vec3(0.))+
                max(textureLod(frame,uv-spread,0.).rgb-.67,vec3(0.))+
                max(textureLod(frame,uv+other,0.).rgb-.67,vec3(0.))+
                max(textureLod(frame,uv-other,0.).rgb-.67,vec3(0.));
            film+=glare*(1.-film)*.113;
        }
    }
    float lum=dot(film,vec3(.2126,.7152,.0722));
    float lift=smoothstep(.0,.33,lum)*(1.-smoothstep(.27,.53,lum));
    film=mix(vec3(lum),film,.94);
    film+=lift*vec3(-.022,.002,.011);
    film+=(smoothstep(.43,.92,lum))*vec3(.018,.004,-.023);
    film=film*vec3(.991,1.008,1.012)+vec3(.006,.012,.014);
    film=mix(film,film*film*(3.-2.*film),.124);
    if(desktop) {
        // Preserve detail in backlit equipment and the gaps between crates.
        film+=vec3(.031,.037,.045)*(1.-smoothstep(.04,.32,lum));
    }
    float vis=pow(v,1.43)*.41+smoothstep(.12,.98,v)*low*.52;
    vis+=.28*(1.-smoothstep(.0,.153,UV.y))+.15*smoothstep(.82,1.,UV.y);
    float dir=(1.-smoothstep(.23,.91,UV.x))*.88+.36*smoothstep(.57,1.,UV.y);
    float density=clamp(vis+dir*dim+trauma*.36,0.,.964);
    vec3 m=mix(vec3(.018,.042,.047),vec3(.55,.014,.006),clamp(trauma*v*1.7+low*v,0.,1.));
    COLOR=vec4(mix(film,m,density)+.019*(grain-.5),1.);
}
