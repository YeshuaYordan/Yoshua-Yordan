shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// Cartoon sea: deep blue far out, light blue near the beach, white foam at the shore.
// The shore formula must match scripts/map.gd shore_z().

uniform vec4 deep_color : source_color = vec4(0.08, 0.42, 0.85, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.25, 0.78, 0.95, 1.0);
uniform vec4 foam_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec3 world_pos;

float shore_z(float x) {
	return sin(x * 0.12) * 2.5 + sin(x * 0.31 + 1.0) * 0.8;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(world_pos.x * 0.45 + TIME * 1.2) * 0.05 + cos(world_pos.z * 0.38 + TIME * 0.9) * 0.05;
}

void fragment() {
	// negative = water: the sea, or Crocodile Lake (center 23,11 radius 8, as in map.gd)
	float d_sea = world_pos.z - shore_z(world_pos.x);
	float d_lake = distance(world_pos.xz, vec2(23.0, 11.0)) - 8.0;
	float d = min(d_sea, d_lake);
	float shallow = smoothstep(-9.0, -1.0, min(d_sea, d_lake * 2.2));   // the small lake gets deep faster
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, shallow);

	// soft moving light patches on the surface
	float p = sin(world_pos.x * 0.9 + TIME * 0.7) * sin(world_pos.z * 0.8 - TIME * 0.6)
			+ sin((world_pos.x + world_pos.z) * 0.5 + TIME * 0.5) * 0.5;
	col += vec3(0.06) * smoothstep(0.9, 1.4, p);

	// foam band along the beach, gently moving in and out
	float band = smoothstep(-2.4, -1.2, d + sin(TIME * 1.5 + world_pos.x * 0.2) * 0.35);
	float stripes = 0.55 + 0.45 * sin(d * 5.0 - TIME * 2.5);
	col = mix(col, foam_color.rgb, clamp(band * stripes, 0.0, 1.0) * 0.85);

	ALBEDO = col;
	ALPHA = mix(0.88, 0.6, shallow);
	ROUGHNESS = 0.15;
	SPECULAR = 0.4;
}
