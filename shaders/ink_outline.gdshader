shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

uniform vec4 outline_color : source_color = vec4(0.078, 0.059, 0.102, 1.0); // #140f1a
uniform float outline_thickness : hint_range(0.0, 0.12) = 0.018;
uniform float distance_scale : hint_range(0.0, 0.02) = 0.0022;
uniform float max_thickness : hint_range(0.01, 0.18) = 0.055;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float cam_dist = length(world_pos - CAMERA_POSITION_WORLD);
	float width = clamp(outline_thickness + cam_dist * distance_scale, outline_thickness * 0.6, max_thickness);
	vec3 n = normalize(NORMAL);
	VERTEX += n * width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
