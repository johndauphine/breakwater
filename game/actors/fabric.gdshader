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
	// Keep the silhouette independent of the fine normal detail. In particular,
	// a front-facing fragment must never feed a negative base into pow().
	vec3 geometric = NORMAL;
	float grazing = 1.0 - clamp(dot(VIEW, geometric), 0.0, 1.0);
	float edge = grazing * grazing * grazing;
	vec3 world_normal = mat3(INV_VIEW_MATRIX) * geometric;
	float top = clamp(0.45 + 0.55 * world_normal.y, 0.0, 1.0);
	float band = 0.0;
	float glass = 0.0;
	if (part == 0) {
		vec3 orm = texture(packed_map, UV).rgb;
		col *= texture(albedo_map, UV).rgb;
		#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
			NORMAL_MAP = texture(normal_map, UV).rgb;
			NORMAL_MAP_DEPTH = 0.92;
		#else
			// Only the cloth mesh has UVs and tangents. Assigning NORMAL_MAP
			// enables a shared tangent-space transform even on the rigid kit.
			vec2 xy = texture(normal_map, UV).rg * 2.0 - 1.0;
			float z = sqrt(max(0.0, 1.0 - dot(xy, xy)));
			vec3 mapped = geometric * z + TANGENT * xy.x + BINORMAL * xy.y;
			float len2 = dot(mapped, mapped);
			if (len2 > 0.0001 && len2 < 4.0) {
				NORMAL = normalize(mix(geometric, mapped * inversesqrt(len2), 0.78));
			}
			SPECULAR = 0.30;
		#endif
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
	float sky_edge = max(.0, -world_normal.x*.59 + world_normal.y*.77 - world_normal.z*.22);
	if (OUTPUT_IS_SRGB) {
		EMISSION = col * vec3(0.76,0.90,1.0) * (0.21 + top*0.42 + edge*0.37);
		EMISSION += vec3(.32,.292,.216) * (.38+sky_edge) * pow(edge,.65);
		EMISSION += col * (.12+top*.18);
		EMISSION += band * vec3(0.34,0.054,0.003);
	} else {
		// In linear HDR, keep gentle sky fill and a narrow sun-facing edge.
		EMISSION = col * vec3(.48,.58,.7) * (.30 + top*.43);
		EMISSION += vec3(.14,.105,.066) * (.09+sky_edge) * edge;
		EMISSION += band * vec3(.32,.033,.002);
	}
	ROUGHNESS = mix(ROUGHNESS, 0.108, glass);
	METALLIC = mix(METALLIC, 0.85, glass);
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	float horizon = smoothstep(-0.16, 0.12, reflected.y);
	vec3 visor = OUTPUT_IS_SRGB ? vec3(.096,.126,.138) : vec3(.016,.038,.052);
	EMISSION += glass * visor * (0.28 + horizon);
}

