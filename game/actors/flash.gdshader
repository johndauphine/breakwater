shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

void vertex() {
	vec3 x = INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz);
	vec3 y = INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz);
	vec3 z = INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x,0.),vec4(y,0.),vec4(z,0.),MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	float r = length(p);
	float a = atan(p.y,p.x + 0.000001)+TIME*17.;
	float irregular = sin(a*6.0)*0.31+sin(a*13.0+1.21)*0.16+sin(a*31.0)*0.12;
	float plume = 1.-smoothstep(.01,.44,r*(1.1+irregular));
	float glow = pow(max(1.-r,0.), 3.1);
	float hotspot = 1.-smoothstep(.01,.16,r);
	if (OUTPUT_IS_SRGB) {
		ALBEDO = vec3(1.0,0.42,0.054) * (glow*.65+plume) + vec3(1.0,1.0,.74) * hotspot;
	} else {
		// Only the hot core and jets should cross the HDR bloom threshold.
		ALBEDO = vec3(1.0,.31,.038) * (glow*.64+plume*2.25)
			+ vec3(8.4,6.3,3.1) * hotspot;
	}
	ALPHA = clamp(glow + plume + hotspot, 0.,1.);
}
