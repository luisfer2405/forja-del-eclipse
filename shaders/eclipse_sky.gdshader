shader_type sky;

uniform float eclipse_amount : hint_range(0.0, 1.0) = 0.0;
uniform float sky_mix : hint_range(0.0, 1.0) = 0.0;

uniform vec4 day_top_color : source_color = vec4(0.24, 0.44, 0.56, 1.0);
uniform vec4 day_horizon_color : source_color = vec4(0.95, 0.72, 0.42, 1.0);
uniform vec4 day_ground_color : source_color = vec4(0.26, 0.19, 0.16, 1.0);

uniform vec4 dusk_horizon_color : source_color = vec4(0.76, 0.25, 0.24, 1.0);

uniform vec4 night_top_color : source_color = vec4(0.055, 0.043, 0.135, 1.0);
uniform vec4 night_horizon_color : source_color = vec4(0.24, 0.095, 0.26, 1.0);
uniform vec4 night_ground_color : source_color = vec4(0.045, 0.032, 0.075, 1.0);

uniform vec4 sun_color : source_color = vec4(1.0, 0.90, 0.58, 1.0);
uniform vec4 corona_color : source_color = vec4(1.0, 0.34, 0.18, 1.0);
uniform vec4 eclipse_rim_color : source_color = vec4(1.0, 0.86, 0.38, 1.0);
uniform vec4 sky_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float totality : hint_range(0.0, 1.0) = 0.0;

uniform vec3 eclipse_dir = vec3(0.0, 0.34, -0.94);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float t = clamp(max(eclipse_amount, sky_mix), 0.0, 1.0);
	float dusk_band = sin(t * PI); // peaks around 0.5 transition

	// Stepped stylized sky gradient
	float elev = clamp(dir.y, 0.0, 1.0);
	float grad_smooth = pow(elev, 0.58);
	float grad_step = floor(grad_smooth * 7.0) / 7.0;
	float grad = mix(grad_smooth, grad_step, 0.32);

	vec3 top_col = mix(day_top_color.rgb, night_top_color.rgb, t);
	vec3 hor_col = mix(day_horizon_color.rgb, night_horizon_color.rgb, t);
	hor_col = mix(hor_col, dusk_horizon_color.rgb, dusk_band * 0.65);
	vec3 gnd_col = mix(day_ground_color.rgb, night_ground_color.rgb, t);

	vec3 col = mix(hor_col, top_col, grad);

	// Art-Deco comic cloud ribbons
	if (dir.y > 0.02) {
		vec2 cloud_uv = dir.xz / (dir.y + 0.30);
		float wave1 = sin(cloud_uv.x * 1.45 + TIME * 0.025 + sin(cloud_uv.y * 1.8) * 0.8);
		float wave2 = cos(cloud_uv.y * 1.15 - TIME * 0.015 + cloud_uv.x * 0.4);
		float cloud_mask = smoothstep(0.46, 0.52, wave1 * wave2) * smoothstep(0.02, 0.24, dir.y) * (1.0 - smoothstep(0.55, 0.92, dir.y));
		vec3 day_cloud = vec3(0.98, 0.90, 0.74);
		vec3 night_cloud = vec3(0.32, 0.14, 0.36);
		vec3 cloud_col = mix(day_cloud, night_cloud, t);
		cloud_col = mix(cloud_col, vec3(0.94, 0.45, 0.28), dusk_band * 0.55);
		col = mix(col, cloud_col, cloud_mask * 0.45);
	}

	// Ground hemisphere
	if (dir.y < 0.0) {
		col = mix(hor_col * 0.7, gnd_col, clamp(-dir.y * 4.0, 0.0, 1.0));
	}

	// Crisp pinpoint starfield during dusk/eclipse (spherical coordinates, zero stretching!)
	if (t > 0.22 && dir.y > 0.05) {
		float az = atan(dir.x, dir.z);
		float el = asin(clamp(dir.y, -1.0, 1.0));
		vec2 st_uv = vec2(az * 24.0, el * 26.0);
		vec2 st_cell = floor(st_uv);
		vec2 st_local = fract(st_uv) - 0.5;
		float h = hash21(st_cell);
		if (h > 0.962) {
			vec2 jitter = (vec2(fract(h * 13.7), fract(h * 29.1)) - 0.5) * 0.55;
			float d = length(st_local - jitter);
			float star_r = mix(0.05, 0.12, fract(h * 41.3));
			float star_dot = smoothstep(star_r, star_r * 0.2, d);
			float twinkle = 0.65 + 0.35 * sin(TIME * 2.6 + h * 120.0);
			float star_alpha = star_dot * smoothstep(0.22, 0.72, t) * smoothstep(0.05, 0.20, dir.y) * twinkle;
			vec3 star_col = mix(vec3(0.84, 0.95, 1.0), vec3(1.0, 0.84, 0.52), fract(h * 17.3));
			col += star_col * star_alpha * 1.45;
		}
	}

	// Solar / Eclipse disc positioned above the street (-Z)
	vec3 body_dir = normalize(eclipse_dir);
	float ang = acos(clamp(dot(dir, body_dir), -1.0, 1.0));
	float disc_r = mix(0.105, 0.125, totality);

	// Outer corona & stylized flame rays
	float ray_angle = atan(dir.y - body_dir.y, dir.x - body_dir.x);
	float rays = 0.72 + 0.28 * sin(ray_angle * (12.0 + totality * 4.0) + TIME * 0.45) * cos(ray_angle * 7.0 - TIME * 0.3);
	float corona_halo = exp(-max(ang - disc_r, 0.0) * mix(9.5, 4.8, max(t, totality))) * rays;
	vec3 halo_col = mix(sun_color.rgb * 0.55, corona_color.rgb, max(t, totality * 0.85));
	col += halo_col * corona_halo * mix(0.65, 1.38, max(t, totality));

	// Bright brass/crimson rim right around eclipse ring
	float ring = smoothstep(disc_r + 0.036, disc_r + 0.004, ang) * smoothstep(disc_r - 0.012, disc_r + 0.002, ang);
	vec3 ring_col = mix(sun_color.rgb, eclipse_rim_color.rgb * (1.45 + totality * 0.35), max(t, totality));
	col += ring_col * ring * mix(0.4, 1.55, max(t, totality));

	// Solid sun (day) -> pitch-plum eclipse core (night / totality)
	float disc = smoothstep(disc_r + 0.005, disc_r - 0.005, ang);
	vec3 day_disc = sun_color.rgb * 1.25;
	vec3 night_disc = mix(vec3(0.055, 0.025, 0.085), vec3(0.02, 0.008, 0.035), totality);
	col = mix(col, mix(day_disc, night_disc, smoothstep(0.18, 0.72, max(t, totality))), disc);

	COLOR = col * sky_tint.rgb;
}
