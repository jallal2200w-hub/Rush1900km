shader_type spatial;
render_mode cull_back;
// UV.x runs across the road (0..1), UV.y is the distance along it in metres.

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float road_width = 16.0;
uniform float lanes = 4.0;
uniform vec3 asphalt : source_color = vec3(0.17, 0.17, 0.19);
uniform vec3 paint : source_color = vec3(0.85, 0.84, 0.80);
uniform vec3 edge_paint : source_color = vec3(0.95, 0.66, 0.12);

float line(float distance_m, float half_width) {
	float soft = fwidth(distance_m) + 0.001;
	return 1.0 - smoothstep(half_width - soft, half_width + soft, abs(distance_m));
}

void fragment() {
	float x = UV.x * road_width;
	vec2 world = vec2(x, UV.y);
	float noise = texture(grain, world * 0.11).r;
	float patches = texture(grain, world * 0.013).r;
	vec3 color = asphalt * (0.75 + noise * 0.4 + patches * 0.15);

	float margin = 0.7;
	float edges = max(line(x - margin, 0.1), line(x - (road_width - margin), 0.1));
	float lane_width = (road_width - 2.0 * margin) / max(lanes, 1.0);
	float dividers = 0.0;
	float dash = step(fract(UV.y / 12.0), 0.5);
	for (float i = 1.0; i < lanes - 0.5; i += 1.0) {
		dividers = max(dividers, line(x - margin - i * lane_width, 0.08) * dash);
	}
	color = mix(color, paint, dividers);
	color = mix(color, edge_paint, edges);
	ALBEDO = color;
	ROUGHNESS = 0.82;
	SPECULAR = 0.35;
}
