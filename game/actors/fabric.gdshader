shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D packed_map : filter_linear_mipmap;
uniform int part = 0;

void fragment() {
	vec3 col = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		col = mix(12.92 * col, 1.055 * pow(max(col, vec3(0.0)), vec3(1.0/2.4)) - 0.055, step(vec3(0.0031308), col));
	}
	vec3 world_normal = mat3(INV_VIEW_MATRIX) * NORMAL;
	float top = clamp(0.45 + 0.55 * world_normal.y, 0.0, 1.0);
	float edge = pow(1.0 - max(dot(VIEW,NORMAL), 0.0), 3.0);
	float band = 0.0;
	float glass = 0.0;
	if (part == 0) {
		vec3 orm = texture(packed_map, UV).rgb;
		col *= texture(albedo_map, UV).rgb;
		NORMAL_MAP = texture(normal_map, UV).rgb;
		NORMAL_MAP_DEPTH = 0.92;
		ROUGHNESS = clamp(orm.g, 0.46, 0.91);
		METALLIC = orm.b * 0.18;
		col *= vec3(1.04, 1.085, 1.09);
	} else {
		band = smoothstep(0.38, 0.53, col.r - col.g);
		glass = step(col.r*1.65 + 0.005, col.b);
		METALLIC = part == 2 ? 0.53 : 0.18;
		ROUGHNESS = part == 2 ? 0.43 : 0.62;
	}
	ALBEDO = col;
	// Cool reflected skylight keeps black equipment legible in backlight.
	EMISSION = col * vec3(0.76,0.90,1.0) * (0.21 + top*0.42 + edge*0.37);
	float sky_edge = max(.0, -world_normal.x*.59 + world_normal.y*.77 - world_normal.z*.22);
    EMISSION += vec3(.32,.292,.216) * (.38+sky_edge) * pow(edge,.65);
    EMISSION += col * (.12+top*.18);
    EMISSION += band * vec3(0.34,0.054,0.003);
	ROUGHNESS = mix(ROUGHNESS, 0.108, glass);
	METALLIC = mix(METALLIC, 0.85, glass);
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	float horizon = smoothstep(-0.16, 0.12, reflected.y);
	EMISSION += glass * vec3(.096,.126,.138) * (0.28 + horizon);
}

