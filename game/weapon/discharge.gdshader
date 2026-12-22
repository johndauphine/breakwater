shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;
uniform float phase = 0.0;
uniform float seed = 0.0;
uniform float power = 1.0;
varying vec2 direction;

void vertex() {
	vec4 source = MODELVIEW_MATRIX[3];
	float scale = length(MODELVIEW_MATRIX[0].xyz);
	direction = -MODELVIEW_MATRIX[2].xy / scale;
	POSITION = PROJECTION_MATRIX * (source + vec4(VERTEX.xy * scale, 0.0, 0.0));
}

void fragment() {
	vec2 v = (UV - 0.5) * vec2(2.0, -2.0);
	vec2 wind = direction * phase * 0.44 + vec2(phase*0.11,phase*0.4);
	vec2 p = v - wind;
	float r = length(p);
	float angle = atan(p.y, p.x + 0.00001);
	vec2 swirl = vec2(seed * 0.072, seed * 0.119 + phase * -0.21);
	float cloud = texture(vapor, p * 0.63 + swirl).g;
	float noise = texture(vapor, p * 1.84 - swirl * 0.51).g;
	float grain = cloud * 0.68 + noise * 0.32;
	float life = 1.0 - smoothstep(0.018, 0.145, phase);
	float radius = 0.13 + 0.42 * min(phase,0.13) + (cloud-0.5) * 0.12;
	float lobes = pow(max(0.0,cos(3.0 * angle + seed * 23.6 + grain * 2.0)), 3.0);
	float reach = radius * (0.91 + 1.44 * lobes) * power;
	float blast = (1.0 - smoothstep(0.02,reach + 0.01,r)) * life;
	float shell = 0.37 * (1.0 - smoothstep(0.0,0.33,r)) * life * smoothstep(0.37,0.69,grain);
	float glare = exp(-r * 5.3) * life;
	float smoke = (1.0-smoothstep(0.0,0.27 + phase * 0.52,r)) * smoothstep(0.26,0.69,grain);
	smoke *= 0.42 * (1.0 - smoothstep(0.07,1.0,phase));
	float streak = pow(max(0.0,cos(9.0*angle+seed*20.0+sin(angle*5.0+seed*7.0))),98.0);
	streak *= smoothstep(0.36,0.68,noise) * (1.0 - smoothstep(0.02,0.19,phase));
	streak *= (1.0 - smoothstep(0.14,0.42,r)) * smoothstep(0.10,0.21,r);
	float edge = 1.0 - smoothstep(0.79,1.0,length(v));
	float burn = clamp(blast * 1.46 + shell + 0.36*glare + streak*0.71,0.0,1.0);
	vec3 fire = mix(vec3(1.5,0.44,0.055),vec3(2.25,1.82,1.12),smoothstep(0.12,0.81,blast*1.37 + streak));
	ALBEDO = mix(vec3(0.59,0.6,0.59),fire,clamp(burn*6.9,0.0,1.0));
	ALPHA = edge * clamp(smoke + burn,0.0,1.0);
}

