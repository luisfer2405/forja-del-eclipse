shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 albedo_color : source_color = vec4(0.85, 0.72, 0.45, 1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_texture = false;

uniform vec4 shadow_tint : source_color = vec4(0.24, 0.14, 0.34, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.84, 0.46, 1.0);
uniform float rim_amount : hint_range(0.0, 2.0) = 0.72;
uniform float rim_width : hint_range(0.05, 0.9) = 0.32;

uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 16.0) = 0.0;

uniform float metallic_hint : hint_range(0.0, 1.0) = 0.0;
uniform float shadow_threshold : hint_range(-0.5, 0.8) = 0.08;
uniform float mid_threshold : hint_range(0.0, 0.95) = 0.56;
uniform float band_softness : hint_range(0.005, 0.25) = 0.035;
uniform float halftone_strength : hint_range(0.0, 0.5) = 0.12;
uniform float halftone_scale : hint_range(1.0, 24.0) = 6.5;

uniform vec4 grading_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float saturation : hint_range(0.4, 1.6) = 1.05;
uniform float rim_power : hint_range(0.3, 2.0) = 0.65;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float halftone_pattern(vec2 frag_xy) {
	// Rotated 45-degree comic print dot screen
	float c = 0.70710678;
	vec2 r = vec2(frag_xy.x * c - frag_xy.y * c, frag_xy.x * c + frag_xy.y * c);
	vec2 cell = fract(r / halftone_scale) - 0.5;
	return 1.0 - smoothstep(0.18, 0.32, length(cell));
}

void fragment() {
	vec3 base = albedo_color.rgb;
	if (use_texture) {
		base *= texture(albedo_tex, UV).rgb;
	}
	float lum = dot(base, vec3(0.299, 0.587, 0.114));
	base = mix(vec3(lum), base, saturation) * grading_tint.rgb;
	ALBEDO = clamp(base, vec3(0.0), vec3(1.0));
	ROUGHNESS = mix(0.85, 0.24, metallic_hint);
	METALLIC = metallic_hint * 0.38;
	SPECULAR = mix(0.25, 0.90, metallic_hint);
	EMISSION = emission_color.rgb * emission_energy;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float atten = ATTENUATION;

	// Crisp comic shadow & midtone steps
	float lit_val = ndl * mix(0.55, 1.0, atten);
	float band1 = smoothstep(shadow_threshold - band_softness, shadow_threshold + band_softness, lit_val);
	float band2 = smoothstep(mid_threshold - band_softness, mid_threshold + band_softness, ndl) * step(0.15, atten);

	float ht = halftone_pattern(FRAGCOORD.xy);
	float halftone_mask = (1.0 - band1) * ht * halftone_strength;

	vec3 light_norm = LIGHT_COLOR / PI;

	if (LIGHT_IS_DIRECTIONAL) {
		// 3-step cel shading with violet-tinted comic shadow base
		vec3 shadow_col = shadow_tint.rgb * 0.65;
		vec3 mid_col = mix(shadow_col, vec3(0.76, 0.72, 0.72), 0.76);
		vec3 high_col = vec3(0.96, 0.92, 0.86);
		vec3 shade = mix(shadow_col, mid_col, band1);
		shade = mix(shade, high_col, band2 * 0.82);
		shade -= vec3(halftone_mask);
		DIFFUSE_LIGHT += max(shade, vec3(0.05)) * light_norm * mix(0.72, 1.0, atten);

		// Golden Fresnel rim highlight on lit edge
		float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float rim_raw = (1.0 - ndv) * pow(clamp(ndl * 0.6 + 0.5, 0.0, 1.0), rim_power);
		float rim_step = smoothstep(1.0 - rim_width - 0.04, 1.0 - rim_width + 0.04, rim_raw);
		SPECULAR_LIGHT += rim_color.rgb * rim_step * rim_amount * atten * (LIGHT_COLOR * 0.24);
	} else {
		// Point/spot lights (alchemy lanterns, furnace glow, warning beacon): punchy 2-band cel pools
		float local_lit = smoothstep(0.05, 0.16, ndl) * smoothstep(0.02, 0.22, atten);
		float local_mid = smoothstep(0.45, 0.58, ndl) * smoothstep(0.20, 0.45, atten);
		float pool = mix(local_lit * 0.58, 0.94, local_mid);
		DIFFUSE_LIGHT += vec3(pool) * light_norm * 0.95;
	}

	// Hard stylized comic specular band (especially snappy on brass & copper)
	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);
	float spec_thresh = mix(0.955, 0.865, metallic_hint);
	float spec_step = smoothstep(spec_thresh - 0.018, spec_thresh + 0.018, ndh);
	float spec_strength = mix(0.18, 0.92, metallic_hint);
	vec3 spec_tint = mix(vec3(1.0, 0.96, 0.88), ALBEDO * 0.65 + vec3(0.55, 0.46, 0.25), metallic_hint);
	SPECULAR_LIGHT += spec_tint * spec_step * spec_strength * atten * band1 * (LIGHT_COLOR * 0.45);
}
