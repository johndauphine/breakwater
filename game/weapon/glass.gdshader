shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float focus : hint_range(0,1) = 0.0;
uniform float aspect = 1.777778;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	vec2 screen = (SCREEN_UV - 0.5) * vec2(aspect, 1.0);
	vec4 dirt = texture(grain, UV * 0.29);
	float border = max(abs(uv.x), abs(uv.y));
	float tint = smoothstep(0.6,1.3,border);
	float smudge = smoothstep(0.57,0.91,dirt.g);
	float highlight = pow(max(0.0, 0.5 + uv.y * 0.5),5.0);
	float pixel = 1.0 / VIEWPORT_SIZE.y;
	float radius = length(screen);
	float dot_light = 1.0 - smoothstep(0.0012,0.0014 + pixel, radius);
	float aura = 1.0 - smoothstep(0.0,0.005,radius);
	float circle = 1.0 - smoothstep(0.00012,0.0004 + pixel, abs(radius-0.014));
	circle *= smoothstep(0.002,0.005,min(abs(screen.x), abs(screen.y)));
	float mark = (dot_light + 0.42 * circle + 0.36 * aura) * smoothstep(0.75,1.0,focus);
	vec3 reflection = mix(vec3(0.019,0.081,0.074),vec3(0.16,0.32,0.43),highlight + 0.32 * tint);
	vec3 ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.0)).xyz;
	float prism = 0.36 * (1.0-focus) * smoothstep(-0.25,1.12,uv.x*0.52+0.45-uv.y*0.58 + ray.y*0.4);
	vec3 sky = mix(vec3(0.48,0.76,0.93),vec3(0.75,0.62,0.56),smoothstep(-0.38,0.47,ray.x));
	ALBEDO = reflection + vec3(4.2,0.092,0.012) * mark + vec3(0.19) * (smudge * 0.14 + dirt.b) + sky*prism;
	ALPHA = clamp(0.082 + tint * 0.44 + highlight * 0.12 + smudge * 0.09 + mark * 1.8 + prism, 0.0, 1.0);
}

