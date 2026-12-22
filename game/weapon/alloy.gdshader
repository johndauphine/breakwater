shader_type spatial;
render_mode specular_schlick_ggx, diffuse_burley;

uniform sampler2D workshop : repeat_enable, filter_linear_mipmap;
uniform sampler2D stamps : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 faces;
varying vec4 swatch;

void vertex() {
	local = VERTEX;
	faces = NORMAL;
	swatch = COLOR;
}
vec4 sample_stock(vec3 p, vec3 w) {
	return texture(workshop, p.yz, 0.04) * w.x
		+ texture(workshop, p.xz, 0.04) * w.y
		+ texture(workshop, p.xy, 0.04) * w.z;
}
void fragment() {
	int kind = int(swatch.a * 10.0 + 0.5);
	vec3 a = abs(faces);
	a = a * a * a * a;
	vec3 w = a / max(0.0001, a.x + a.y + a.z);
	vec4 detail = sample_stock(local * 9.6, w);
	vec4 dust = sample_stock(local * 3.7 + 0.748, w);
	vec3 base = pow(swatch.rgb, vec3(2.18));
	bool metal = kind <= 1;
	bool textile = kind == 4 || kind == 6;
	float edge = smoothstep(0.02,0.8, UV.x);
	float polished = edge * smoothstep(0.47,0.82,detail.g * 0.62 + dust.g * 0.38 + detail.r * 0.25);
	float scars = smoothstep(0.034,0.34,max(detail.b, dust.b));
	float patina = 0.61 * (detail.g - 0.5) + 0.43 * (dust.g - 0.5);
	float pores = detail.r - 0.5;
	float weave = detail.a - 0.5;
	float roughness = metal ? (kind==0 ? 0.47 : 0.33) : 0.65;
	float metalness = metal ? (kind==0 ? 0.56 : 0.82) : 0.02;
	float height = pores * 0.28 + patina * 0.23 - scars * 0.17;
	if (metal) {
		float chips = smoothstep(0.57,0.724,detail.g*0.46 + dust.g*0.45 + detail.r*0.16);
		float raw = clamp(scars * 0.14 + polished * (0.21 + chips*0.33), 0.0, 1.0);
		base = mix(base, vec3(0.37, 0.38, 0.37), raw);
		base += vec3(0.096,0.064,0.038) * smoothstep(0.53,0.79,dust.g) * detail.g;
		base *= 0.83 + 0.16*chips;
		roughness += (dust.g - 0.5) * 0.41 - raw * 0.12;
		metalness = mix(metalness,0.96,raw);
	} else if (textile) {
		if (kind == 6) {
			vec4 mask = sample_stock(local * 1.07 + 0.23, w);
			float zone = mask.g + 0.15 * (dust.g-0.5);
			base = mix(base, vec3(0.062, 0.066, 0.046), smoothstep(0.38,0.4,zone));
			base = mix(base, vec3(0.035, 0.034, 0.029), smoothstep(0.58,0.595,zone));
			base = mix(base, vec3(0.235, 0.205, 0.14), smoothstep(0.68,0.687,dust.g) * 0.58);
		}
		base *= 1.0 + weave * 0.71 + 0.16 * (dust.a - 0.5);
		roughness = 0.86;
		height = weave * 0.41 + pores * 0.32 + patina * 0.48;
	} else if (kind == 5) {
		base *= 1.0 + patina * 1.5 + weave*0.23;
		height = pores * 0.36 + (detail.g - 0.5) * 0.62;
		roughness = 0.78;
	} else if (kind == 7) {
		vec4 ink = texture(stamps, UV2);
		if (ink.a < 0.36) { discard; }
		base = (OUTPUT_IS_SRGB ? pow(ink.rgb, vec3(2.2)) : ink.rgb) * 0.48;
		roughness = 0.64;
	} else {
		base *= 1.0 + 0.35 * polished;
		height *= 0.43;
	}
	// Bump gradient in the screen tangent plane. The bump frequency is baked in object space.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a1 = cross(dy, NORMAL);
	vec3 a2 = cross(NORMAL, dx);
	float determinant = dot(dx, a1);
	vec3 slope = sign(determinant) * (dFdx(height) * a1 + dFdy(height) * a2);
	NORMAL = normalize(NORMAL - (0.000168 / max(0.0000000005, abs(determinant))) * slope);
	ALBEDO = clamp(base * (1.0 + patina + pores * 0.26) * mix(0.43,1.0,UV.y), vec3(0.0),vec3(1.0));
	if (OUTPUT_IS_SRGB) {
		ALBEDO = pow(ALBEDO,vec3(0.495));
		float rim = 1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
		vec3 bounce = vec3(0.055,0.078,0.103) * rim * rim * (metal ? 1.0 : 0.22);
		EMISSION = (ALBEDO * (metal ? 0.23 : 0.167) + bounce) * UV.y;
		roughness += 0.059;
	} else {
		float rim = 1.0-clamp(dot(NORMAL,VIEW),0.,1.);
		EMISSION = (ALBEDO*vec3(.12,.15,.18) + vec3(.015,.023,.032)*rim*rim)*UV.y;
	}
	METALLIC = metalness;
	// Broaden specular highlights on curved bevels below the pixel footprint.
	vec3 gradient = fwidth(NORMAL);
	float variance = min(dot(gradient,gradient)*0.14,0.12);
	roughness = clamp(roughness + patina * 0.39 + pores * 0.10,0.334,0.96);
	ROUGHNESS = sqrt(min(1.0,roughness*roughness + variance));
	SPECULAR = textile || kind==5 ? 0.18 : 0.42;
	AO = UV.y;
	AO_LIGHT_AFFECT = 0.53;
}

