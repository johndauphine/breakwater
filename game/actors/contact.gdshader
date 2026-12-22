shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform vec3 left_boot;
uniform vec3 right_boot;
uniform vec3 torso;
varying vec2 deck;

void vertex() {
	deck=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

float occlusion(vec3 joint,float size,float drop) {
	float h=max(0.,joint.y-.105);
	vec2 offset=(deck-joint.xz)/(size+.5*min(h,.45));
	return exp(-dot(offset,offset))/(1.+h*drop);
}

void fragment() {
	float foot=occlusion(left_boot,.154,11.)+occlusion(right_boot,.154,11.);
	float body=occlusion(torso,.427,1.9);
	ALBEDO=vec3(.041,.043,.045);
	ALPHA=min(.83,.72*foot+.62*body);
}
