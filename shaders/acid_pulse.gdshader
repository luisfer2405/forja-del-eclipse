shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 base_color : source_color = vec4(0.18, 0.14, 0.24, 1.0);
uniform vec4 glow_color : source_color = vec4(0.56, 1.0, 0.16, 1.0);
uniform vec4 vein_color : source_color = vec4(0.95, 0.16, 0.62, 1.0);
uniform float speed : hint_range(0.2, 12.0) = 3.0;
uniform float pulse_strength : hint_range(0.2, 5.0) = 1.95;
uniform float vein_scale : hint_range(1.0, 16.0) = 6.2;
uniform float rim_power : hint_range(0.5, 6.0) = 2.4;

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	float t = TIME * speed;
	vec3 p = v_local_pos * vein_scale;

	// Warped bioluminescent veins
	float warp = sin(p.y * 1.3 + t * 0.7) * cos(p.x * 1.1 - t * 0.5);
	float v1 = abs(sin(p.x + warp * 1.6 + p.z * 0.9 + t * 0.45));
	float v2 = abs(cos(p.y * 1.25 - warp * 1.4 - t * 0.6));
	float vein_mask = 1.0 - smoothstep(0.06, 0.22, v1 * v2);

	float pulse = 0.65 + 0.35 * sin(t + p.y * 0.8);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndv, rim_power);

	vec3 glow_mix = mix(glow_color.rgb, vein_color.rgb, clamp(v2 * 0.9, 0.0, 1.0));
	ALBEDO = mix(base_color.rgb, glow_color.rgb * 0.9, vein_mask * 0.45);
	EMISSION = glow_mix * (vein_mask * pulse * pulse_strength + rim * 1.15);
	ROUGHNESS = 0.35;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float step_lit = smoothstep(0.02, 0.14, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += mix(vec3(0.28, 0.18, 0.38), vec3(1.08), step_lit) * (LIGHT_COLOR / PI);
}
