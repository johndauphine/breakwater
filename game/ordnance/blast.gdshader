shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float phase;
uniform float fuel;
void vertex() {
    // Face the camera while the host simulates buoyancy and wind in world space.
    MODELVIEW_MATRIX=VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
    vec2 xy=UV-vec2(.5);
    vec2 uv=xy*.35+vec2(phase+age*.026,age*.124);
    vec3 n=texture(cloud,uv).rgb;
    vec3 n2=texture(cloud,uv*1.72+vec2(-age*.034,age*.085)+.064*n.rg).rgb;
    float detail=dot(n,vec3(.31,.31,.08))+dot(n2,vec3(.15,.12,.03));
    float kernel=1.-length(xy)*2.08;
    float thick=kernel+(detail-.53)*.89;
    float fire=(1.-smoothstep(.04,.48+fuel*.34,age))*(.31+thick*.86);
    vec3 cool=mix(vec3(.55,.48,.39),vec3(.186,.16,.14),fuel*.8+age*.17)*(detail*.91+.42);
    vec3 warm=mix(vec3(.95,.21,.035),vec3(1.,.83,.28),smoothstep(.22,.78,fire));
    vec3 hot=mix(warm,vec3(1.,1.,.91),smoothstep(.59,.96,fire));
    ALBEDO=mix(cool,hot,smoothstep(.03,.43,fire));
    if(!OUTPUT_IS_SRGB)ALBEDO=ALBEDO*ALBEDO*(.8+6.*smoothstep(.08,.95,fire));
    ALPHA=smoothstep(-.06,.41,thick)*smoothstep(.0,.17,kernel)*(1.-smoothstep(.53,1.91,age))*.84;
}
